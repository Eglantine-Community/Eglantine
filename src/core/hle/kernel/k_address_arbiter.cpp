// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2021 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "common/hitch_trace.h"
#include "core/arm/exclusive_monitor.h"
#include "core/core.h"
#include "core/hle/kernel/k_address_arbiter.h"
#include "core/hle/kernel/k_process.h"
#include "core/hle/kernel/k_scheduler.h"
#include "core/hle/kernel/k_scoped_scheduler_lock_and_sleep.h"
#include "core/hle/kernel/k_thread.h"
#include "core/hle/kernel/k_thread_queue.h"
#include "core/hle/kernel/k_typed_address.h"
#include "core/hle/kernel/kernel.h"
#include "core/hle/kernel/svc_results.h"
#include "core/memory.h"

namespace Kernel {

KAddressArbiter::KAddressArbiter(Core::System& system_)
    : system{system_}
{}
KAddressArbiter::~KAddressArbiter() = default;

namespace {

enum class AddressSignal : u64 { Signal = 1, IncrementIfEqual, ModifyByWaitingCountIfEqual };
enum class AddressWait : u64 { LessThan = 1, DecrementAndLessThan, Equal32, Equal64 };

class SignalTrace {
public:
    SignalTrace(KernelCore& kernel, AddressSignal op, u64 address, s32 count) {
        if (Common::HitchTrace::Enabled()) {
            auto& actor = GetCurrentThread(kernel);
            process = actor.GetHitchTraceProcessBirth();
            signaler = actor.GetHitchTraceBirth();
            call = actor.NextHitchTraceSignal();
            Common::HitchTrace::Emit(HitchSignalEnter, process, signaler, call,
                                     static_cast<u64>(op), address, static_cast<u64>(count));
        }
    }

    void Locked(KernelCore& kernel) const {
        if (call) {
            const auto& lock = KScheduler::GetHitchTraceLock(kernel);
            Common::HitchTrace::Emit(HitchSignalLocked, process, signaler, call,
                                     lock.GetHitchTraceBirth(), lock.GetHitchTraceGeneration());
        }
    }

    void Selected(const KThread& waiter) const {
        if (call) {
            Common::HitchTrace::Emit(HitchSelected, waiter.GetHitchTraceProcessBirth(),
                                     waiter.GetHitchTraceBirth(), waiter.GetPendingHitchTraceWait(),
                                     process, signaler, call);
        }
    }

    Result Finish(Result result, s32 targets) const {
        if (call) {
            Common::HitchTrace::Emit(HitchSignalResult, process, signaler, call,
                                     result.GetInnerValue(), static_cast<u64>(targets));
        }
        return result;
    }

private:
    u64 process{};
    u64 signaler{};
    u64 call{};
};

Result TraceAddressReturn(const KThread& thread) {
    const auto result = thread.GetWaitResult();
    if (const auto generation = thread.GetHitchTraceWaitGeneration(); generation != 0) {
        Common::HitchTrace::Emit(HitchSvcReturn, thread.GetHitchTraceProcessBirth(),
                                 thread.GetHitchTraceBirth(), generation, result.GetInnerValue(),
                                 static_cast<u64>(thread.GetCurrentCore()));
    }
    return result;
}

bool ReadFromUser(KernelCore& kernel, s32* out, KProcessAddress address) {
    *out = GetCurrentMemory(kernel).Read32(GetInteger(address));
    return true;
}

bool DecrementIfLessThan(KernelCore& kernel, s32* out, KProcessAddress address, s32 value) {
    auto& monitor = GetCurrentProcess(kernel).GetExclusiveMonitor();
    const auto current_core = kernel.CurrentPhysicalCoreIndex();

    // NOTE: If scheduler lock is not held here, interrupt disable is required.
    // KScopedInterruptDisable di;

    // TODO(bunnei): We should call CanAccessAtomic(..) here.

    s32 current_value{};

    while (true) {
        // Load the value from the address.
        current_value =
            static_cast<s32>(monitor.ExclusiveRead32(current_core, GetInteger(address)));

        // Compare it to the desired one.
        if (current_value < value) {
            // If less than, we want to try to decrement.
            const s32 decrement_value = current_value - 1;

            // Decrement and try to store.
            if (monitor.ExclusiveWrite32(current_core, GetInteger(address),
                                         static_cast<u32>(decrement_value))) {
                break;
            }

            // If we failed to store, try again.
        } else {
            // Otherwise, clear our exclusive hold and finish
            monitor.ClearExclusive(current_core);
            break;
        }
    }

    // We're done.
    *out = current_value;
    return true;
}

bool UpdateIfEqual(KernelCore& kernel, s32* out, KProcessAddress address, s32 value,
                   s32 new_value) {
    auto& monitor = GetCurrentProcess(kernel).GetExclusiveMonitor();
    const auto current_core = kernel.CurrentPhysicalCoreIndex();

    // NOTE: If scheduler lock is not held here, interrupt disable is required.
    // KScopedInterruptDisable di;

    // TODO(bunnei): We should call CanAccessAtomic(..) here.

    s32 current_value{};

    // Load the value from the address.
    while (true) {
        current_value =
            static_cast<s32>(monitor.ExclusiveRead32(current_core, GetInteger(address)));

        // Compare it to the desired one.
        if (current_value == value) {
            // If equal, we want to try to write the new value.

            // Try to store.
            if (monitor.ExclusiveWrite32(current_core, GetInteger(address),
                                         static_cast<u32>(new_value))) {
                break;
            }

            // If we failed to store, try again.
        } else {
            // Otherwise, clear our exclusive hold and finish.
            monitor.ClearExclusive(current_core);
            break;
        }
    }

    // We're done.
    *out = current_value;
    return true;
}

class ThreadQueueImplForKAddressArbiter final : public KThreadQueue {
public:
    explicit ThreadQueueImplForKAddressArbiter(KernelCore& kernel, KAddressArbiter::ThreadTree* t)
        : KThreadQueue(kernel), m_tree(t) {}

    void CancelWait(KernelCore& kernel, KThread* waiting_thread, Result wait_result, bool cancel_timer_task) override {
        // If the thread is waiting on an address arbiter, remove it from the tree.
        if (waiting_thread->IsWaitingForAddressArbiter()) {
            m_tree->erase(m_tree->iterator_to(*waiting_thread));
            waiting_thread->ClearAddressArbiter();
        }

        // Invoke the base cancel wait handler.
        KThreadQueue::CancelWait(kernel, waiting_thread, wait_result, cancel_timer_task);
    }

private:
    KAddressArbiter::ThreadTree* m_tree{};
};

} // namespace

Result KAddressArbiter::Signal(uint64_t addr, s32 count) {
    const SignalTrace trace{system.Kernel(), AddressSignal::Signal, addr, count};
    // Perform signaling.
    s32 num_waiters{};
    {
        KScopedSchedulerLock sl(system.Kernel());
        trace.Locked(system.Kernel());

        auto it = m_tree.nfind_key({addr, -1});
        while ((it != m_tree.end()) && (count <= 0 || num_waiters < count) &&
               (it->GetAddressArbiterKey() == addr)) {
            // End the thread's wait.
            KThread* target_thread = std::addressof(*it);
            trace.Selected(*target_thread);
            target_thread->EndWait(system.Kernel(), ResultSuccess);

            ASSERT(target_thread->IsWaitingForAddressArbiter());
            target_thread->ClearAddressArbiter();

            it = m_tree.erase(it);
            ++num_waiters;
        }
        return trace.Finish(ResultSuccess, num_waiters);
    }
}

Result KAddressArbiter::SignalAndIncrementIfEqual(uint64_t addr, s32 value, s32 count) {
    const SignalTrace trace{system.Kernel(), AddressSignal::IncrementIfEqual, addr, count};
    // Perform signaling.
    s32 num_waiters{};
    {
        KScopedSchedulerLock sl(system.Kernel());
        trace.Locked(system.Kernel());

        // Check the userspace value.
        s32 user_value{};
        R_UNLESS(UpdateIfEqual(system.Kernel(), std::addressof(user_value), addr, value, value + 1),
                 trace.Finish(ResultInvalidCurrentMemory, 0));
        R_UNLESS(user_value == value, trace.Finish(ResultInvalidState, 0));

        auto it = m_tree.nfind_key({addr, -1});
        while ((it != m_tree.end()) && (count <= 0 || num_waiters < count) &&
               (it->GetAddressArbiterKey() == addr)) {
            // End the thread's wait.
            KThread* target_thread = std::addressof(*it);
            trace.Selected(*target_thread);
            target_thread->EndWait(system.Kernel(), ResultSuccess);

            ASSERT(target_thread->IsWaitingForAddressArbiter());
            target_thread->ClearAddressArbiter();

            it = m_tree.erase(it);
            ++num_waiters;
        }
        return trace.Finish(ResultSuccess, num_waiters);
    }
}

Result KAddressArbiter::SignalAndModifyByWaitingCountIfEqual(uint64_t addr, s32 value, s32 count) {
    const SignalTrace trace{system.Kernel(), AddressSignal::ModifyByWaitingCountIfEqual, addr,
                            count};
    // Perform signaling.
    s32 num_waiters{};
    {
        KScopedSchedulerLock sl(system.Kernel());
        trace.Locked(system.Kernel());

        auto it = m_tree.nfind_key({addr, -1});
        // Determine the updated value.
        s32 new_value{};
        if (count <= 0) {
            if (it != m_tree.end() && it->GetAddressArbiterKey() == addr) {
                new_value = value - 2;
            } else {
                new_value = value + 1;
            }
        } else {
            if (it != m_tree.end() && it->GetAddressArbiterKey() == addr) {
                auto tmp_it = it;
                s32 tmp_num_waiters{};
                while (++tmp_it != m_tree.end() && tmp_it->GetAddressArbiterKey() == addr) {
                    if (tmp_num_waiters++ >= count) {
                        break;
                    }
                }

                if (tmp_num_waiters < count) {
                    new_value = value - 1;
                } else {
                    new_value = value;
                }
            } else {
                new_value = value + 1;
            }
        }

        // Check the userspace value.
        s32 user_value{};
        bool succeeded{};
        if (value != new_value) {
            succeeded = UpdateIfEqual(system.Kernel(), std::addressof(user_value), addr, value, new_value);
        } else {
            succeeded = ReadFromUser(system.Kernel(), std::addressof(user_value), addr);
        }

        R_UNLESS(succeeded, trace.Finish(ResultInvalidCurrentMemory, 0));
        R_UNLESS(user_value == value, trace.Finish(ResultInvalidState, 0));

        while ((it != m_tree.end()) && (count <= 0 || num_waiters < count) &&
               (it->GetAddressArbiterKey() == addr)) {
            // End the thread's wait.
            KThread* target_thread = std::addressof(*it);
            trace.Selected(*target_thread);
            target_thread->EndWait(system.Kernel(), ResultSuccess);

            ASSERT(target_thread->IsWaitingForAddressArbiter());
            target_thread->ClearAddressArbiter();

            it = m_tree.erase(it);
            ++num_waiters;
        }
        return trace.Finish(ResultSuccess, num_waiters);
    }
}

Result KAddressArbiter::WaitIfLessThan(uint64_t addr, s32 value, bool decrement, s64 timeout) {
    // Prepare to wait.
    KThread* cur_thread = GetCurrentThreadPointer(system.Kernel());
    KHardwareTimer* timer{};
    ThreadQueueImplForKAddressArbiter wait_queue(system.Kernel(), std::addressof(m_tree));

    {
        KScopedSchedulerLockAndSleep slp{system.Kernel(), std::addressof(timer), cur_thread, timeout};

        // Check that the thread isn't terminating.
        if (cur_thread->IsTerminationRequested()) {
            slp.CancelSleep();
            R_THROW(ResultTerminationRequested);
        }

        // Read the value from userspace.
        s32 user_value{};
        bool succeeded{};
        if (decrement) {
            succeeded = DecrementIfLessThan(system.Kernel(), std::addressof(user_value), addr, value);
        } else {
            succeeded = ReadFromUser(system.Kernel(), std::addressof(user_value), addr);
        }

        if (!succeeded) {
            slp.CancelSleep();
            R_THROW(ResultInvalidCurrentMemory);
        }

        // Check that the value is less than the specified one.
        if (user_value >= value) {
            slp.CancelSleep();
            R_THROW(ResultInvalidState);
        }

        // Check that the timeout is non-zero.
        if (timeout == 0) {
            slp.CancelSleep();
            R_THROW(ResultTimedOut);
        }

        // Set the arbiter.
        cur_thread->SetAddressArbiter(std::addressof(m_tree), addr);
        m_tree.insert(*cur_thread);

        // Wait for the thread to finish.
        wait_queue.SetHardwareTimer(timer);
        cur_thread->BeginWait(system.Kernel(), std::addressof(wait_queue), HitchWaitType::Address,
                              addr, static_cast<u64>(decrement ? AddressWait::DecrementAndLessThan
                                                               : AddressWait::LessThan),
                              static_cast<u64>(timeout));
        cur_thread->SetWaitReasonForDebugging(ThreadWaitReasonForDebugging::Arbitration);
    }

    // Get the result.
    return TraceAddressReturn(*cur_thread);
}

Result KAddressArbiter::WaitIfEqual(uint64_t addr, s64 value, s64 timeout, bool is_64_bit) {
    // Prepare to wait.
    KThread* cur_thread = GetCurrentThreadPointer(system.Kernel());
    KHardwareTimer* timer{};
    ThreadQueueImplForKAddressArbiter wait_queue(system.Kernel(), std::addressof(m_tree));

    {
        KScopedSchedulerLockAndSleep slp{system.Kernel(), std::addressof(timer), cur_thread, timeout};

        // Check that the thread isn't terminating.
        if (cur_thread->IsTerminationRequested()) {
            slp.CancelSleep();
            R_THROW(ResultTerminationRequested);
        }

        // Read the value from userspace.
        s64 user_value{};
        bool succeeded{};
        if (is_64_bit) {
            auto& memory = GetCurrentMemory(system.Kernel());
            succeeded = memory.IsValidVirtualAddressRange(addr, sizeof(s64));
            if (succeeded) {
                user_value = static_cast<s64>(memory.Read64(addr));
            }
        } else {
            s32 user_value32{};
            succeeded = ReadFromUser(system.Kernel(), std::addressof(user_value32), addr);
            user_value = user_value32;
        }
        if (!succeeded) {
            slp.CancelSleep();
            R_THROW(ResultInvalidCurrentMemory);
        }

        // Check that the value is equal.
        if (value != user_value) {
            slp.CancelSleep();
            R_THROW(ResultInvalidState);
        }

        // Check that the timeout is non-zero.
        if (timeout == 0) {
            slp.CancelSleep();
            R_THROW(ResultTimedOut);
        }

        // Set the arbiter.
        cur_thread->SetAddressArbiter(std::addressof(m_tree), addr);
        m_tree.insert(*cur_thread);

        // Wait for the thread to finish.
        wait_queue.SetHardwareTimer(timer);
        cur_thread->BeginWait(system.Kernel(), std::addressof(wait_queue), HitchWaitType::Address,
                              addr,
                              static_cast<u64>(is_64_bit ? AddressWait::Equal64
                                                         : AddressWait::Equal32),
                              static_cast<u64>(timeout));
        cur_thread->SetWaitReasonForDebugging(ThreadWaitReasonForDebugging::Arbitration);
    }

    // Get the result.
    return TraceAddressReturn(*cur_thread);
}

} // namespace Kernel
