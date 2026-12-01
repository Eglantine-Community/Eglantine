// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <array>
#include <atomic>
#include <chrono>
#include <cstdlib>
#include <thread>
#include "common/logging.h"
#include "common/progress_counter.h"
#include "common/scope_exit.h"
#include "common/settings.h"
#include "core/core.h"
#include "core/debugger/debugger.h"
#include "core/hle/kernel/k_process.h"
#include "core/hle/kernel/k_thread.h"
#include "core/hle/kernel/kernel.h"
#include "core/hle/kernel/physical_core.h"
#include "core/hle/kernel/svc.h"
#include "core/hle/nvn/bridge.h"

namespace Kernel {
namespace {

enum class GuestTraceTarget { Disabled, CoreZero, Presenter, PresenterWorkers };

GuestTraceTarget GuestPhaseTarget() {
    static const GuestTraceTarget target = [] {
        const char* option = std::getenv("EDEN_NX2_GUEST_CPU_PHASE_TRACE");
        if (option && option[0] != '\0' && option[1] == '\0') {
            if (option[0] == '1') {
                return GuestTraceTarget::CoreZero;
            }
            if (option[0] == '2') {
                return GuestTraceTarget::Presenter;
            }
            if (option[0] == '3') {
                return GuestTraceTarget::PresenterWorkers;
            }
        }
        return GuestTraceTarget::Disabled;
    }();
    return target;
}

std::atomic<u64> presenting_guest_thread{};

// Keep identities observed signaling the presenter for the lifetime of a diagnostic process.
// This avoids following unrelated waiters or assuming guest thread IDs are stable across boots.
std::array<std::atomic<u64>, 16> presenter_signalers{};

bool TracePresenter(GuestTraceTarget target) {
    return target == GuestTraceTarget::Presenter || target == GuestTraceTarget::PresenterWorkers;
}

bool TracePresenterWorker(GuestTraceTarget target, u64 thread_id) {
    if (target != GuestTraceTarget::PresenterWorkers || thread_id == 0) {
        return false;
    }
    for (const auto& entry : presenter_signalers) {
        const u64 candidate = entry.load(std::memory_order_relaxed);
        if (candidate == thread_id) {
            return true;
        }
        if (candidate == 0) {
            return false;
        }
    }
    return false;
}

bool TraceGuestCore(std::size_t core_index) {
    return GuestPhaseTarget() == GuestTraceTarget::CoreZero && core_index == 0;
}

// Long SVC durations can include time spent running another fiber on the host core.
class GuestCorePhaseTrace {
public:
    GuestCorePhaseTrace(bool enabled, std::size_t core_index, u64 guest_thread_id, const char* name,
                        u32 detail = 0, const Core::ArmInterface* worker_interface = nullptr)
        : phase{name}, core{core_index}, thread_id{guest_thread_id}, code{detail},
          active{enabled}, guest_worker_interface{worker_interface} {
        if (active) {
            start = Clock::now();
        }
    }

    ~GuestCorePhaseTrace() {
        if (!active) {
            return;
        }
        const auto elapsed =
            std::chrono::duration_cast<std::chrono::microseconds>(Clock::now() - start);
        const auto minimum = TracePresenter(GuestPhaseTarget())
                                 ? std::chrono::milliseconds{5}
                                 : std::chrono::milliseconds{35};
        if (elapsed < minimum) {
            return;
        }
        if (guest_worker_interface) {
            // RunThread returned and this host core still owns the guest CPU context.
            Svc::ThreadContext context;
            guest_worker_interface->GetContext(context);
            LOG_INFO(Kernel,
                     "Switch 2 presenter worker guest slice core={} thread={} halt={:#x} "
                     "pc={:#x} lr={:#x} wall_us={}",
                     core, thread_id, code, context.pc, context.lr, elapsed.count());
        } else {
            LOG_INFO(Kernel, "Switch 2 guest core {} phase={} thread={} code={:#x} wall_us={}",
                     core, phase, thread_id, code, elapsed.count());
        }
    }

    void SetCode(u32 detail) {
        code = detail;
    }

private:
    using Clock = std::chrono::steady_clock;
    Clock::time_point start;
    const char* phase;
    std::size_t core;
    u64 thread_id;
    u32 code;
    bool active;
    const Core::ArmInterface* guest_worker_interface;
};

} // namespace

void NoteGuestPresentThread(KernelCore& kernel) {
    if (!TracePresenter(GuestPhaseTarget())) {
        return;
    }
    const auto* const current = kernel.GetCurrentEmuThread();
    if (current == nullptr) {
        return;
    }
    const u64 thread_id = current->GetThreadId();
    if (thread_id != presenting_guest_thread.exchange(thread_id, std::memory_order_relaxed)) {
        LOG_INFO(Kernel, "Switch 2 guest NVN presenter thread={}", thread_id);
    }
}

bool IsTracedGuestPresenter(u64 thread_id) {
    return thread_id != 0 && TracePresenter(GuestPhaseTarget()) &&
           presenting_guest_thread.load(std::memory_order_relaxed) == thread_id;
}

void NoteGuestPresenterSignaler(u64 thread_id) {
    if (GuestPhaseTarget() != GuestTraceTarget::PresenterWorkers || thread_id == 0) {
        return;
    }
    // Address-arbiter signals already hold the scheduler lock, which serializes writes here.
    for (auto& entry : presenter_signalers) {
        const u64 candidate = entry.load(std::memory_order_relaxed);
        if (candidate == thread_id) {
            return;
        }
        if (candidate == 0) {
            entry.store(thread_id, std::memory_order_relaxed);
            return;
        }
    }
}

PhysicalCore::PhysicalCore(KernelCore& kernel, std::size_t core_index)
    : m_core_index{core_index}
{
    m_is_single_core = !kernel.IsMulticore();
}
PhysicalCore::~PhysicalCore() = default;

void PhysicalCore::RunThread(KernelCore& kernel, Kernel::KThread* thread) {
    auto* process = thread->GetOwnerProcess();
    auto& system = kernel.System();
    auto* interface = process->GetArmInterface(m_core_index);
    const auto trace_target = GuestPhaseTarget();
    const bool trace_presenter = TracePresenter(trace_target) &&
                                 presenting_guest_thread.load(std::memory_order_relaxed) ==
                                     thread->GetThreadId();
    const bool trace_core = trace_target == GuestTraceTarget::CoreZero && m_core_index == 0;
    const bool trace_worker = trace_target == GuestTraceTarget::PresenterWorkers &&
                              TracePresenterWorker(trace_target, thread->GetThreadId()) &&
                              process->IsSwitch2();
    const bool trace = ((trace_core || trace_presenter) && process->IsSwitch2()) || trace_worker;
    const u64 trace_thread = trace ? thread->GetThreadId() : 0;

    {
        const GuestCorePhaseTrace phase{trace, m_core_index, trace_thread, "initialize"};
        interface->Initialize();
    }

    const auto EnterContext = [&]() {
        // Lock the core context.
        std::scoped_lock lk{m_guard};

        // Check if we are already interrupted. If we are, we can just stop immediately.
        if (m_is_interrupted) {
            return false;
        }

        // Mark that we are running.
        m_arm_interface = interface;
        m_current_thread = thread;

        // Acquire the lock on the thread parameters.
        // This allows us to force synchronization with Interrupt.
        interface->LockThread(thread);

        return true;
    };

    const auto ExitContext = [&]() {
        // Save the JIT context back to the thread so the debugger can
        // read the current register state. Debug halt paths (step,
        // breakpoint, watchpoint) return from RunThread without going
        // through the scheduler's Unload/SaveContext.
        if (system.DebuggerEnabled()) {
            interface->GetContext(thread->GetContext());
        }

        // Unlock the thread.
        interface->UnlockThread(thread);

        // Lock the core context.
        std::scoped_lock lk{m_guard};

        // On exit, we no longer are running.
        m_arm_interface = nullptr;
        m_current_thread = nullptr;
    };

    while (true) {
        // If the thread is scheduled for termination, exit.
        if (thread->HasDpc() && thread->IsTerminationRequested()) {
            thread->Exit(kernel);
        }

        // Notify the debugger and go to sleep if a step was performed
        // and this thread has been scheduled again.
        if (thread->GetStepState() == StepState::StepPerformed) {
            system.GetDebugger().NotifyThreadStopped(thread);
            thread->RequestSuspend(kernel, SuspendType::Debug);
            return;
        }

        // Otherwise, run the thread.
        Core::HaltReason hr{};
        {
            // If we were interrupted, exit immediately.
            {
                const GuestCorePhaseTrace phase{trace, m_core_index, trace_thread, "enter_context"};
                if (!EnterContext()) {
                    return;
                }
            }

            if (thread->GetStepState() == StepState::StepPending) {
                hr = interface->StepThread(thread);

                if (True(hr & Core::HaltReason::StepThread)) {
                    thread->SetStepState(StepState::StepPerformed);
                }
            } else {
                GuestCorePhaseTrace phase{trace, m_core_index, trace_thread, "run_guest", 0,
                                          trace_worker ? interface : nullptr};
                hr = interface->RunThread(thread);
                phase.SetCode(static_cast<u32>(hr));
            }

            const GuestCorePhaseTrace phase{trace, m_core_index, trace_thread, "exit_context"};
            ExitContext();
        }

        // Determine why we stopped.
        // If a step completed successfully, skip other halt reason handlers
        // the step takes priority (e.g. step may also set InstructionBreakpoint
        // if the next instruction happens to be a breakpoint).
        const bool step_completed = True(hr & Core::HaltReason::StepThread)
                                    && thread->GetStepState() == StepState::StepPerformed;
        const bool supervisor_call = !step_completed && True(hr & Core::HaltReason::SupervisorCall);
        const bool prefetch_abort = !step_completed && True(hr & Core::HaltReason::PrefetchAbort);
        const bool breakpoint = !step_completed && True(hr & Core::HaltReason::InstructionBreakpoint);
        const bool data_abort = !step_completed && True(hr & Core::HaltReason::DataAbort);
        const bool interrupt = !step_completed && True(hr & Core::HaltReason::BreakLoop);

        // Since scheduling may occur here, we cannot use any cached
        // state after returning from calls we make.

        // Notify the debugger and go to sleep if a breakpoint was hit,
        // or if the thread is unable to continue for any reason.
        if (breakpoint || prefetch_abort) {
            if (breakpoint) {
                interface->RewindBreakpointInstruction();
                // RewindBreakpointInstruction sets the JIT state to the
                // saved breakpoint context. Update the thread context to
                // match, since ExitContext already saved the post-execution
                // state.
                interface->GetContext(thread->GetContext());
            }
            if (system.DebuggerEnabled()) {
                system.GetDebugger().NotifyThreadStopped(thread);
            } else {
                interface->LogBacktrace(process);
            }
            thread->RequestSuspend(kernel, SuspendType::Debug);
            return;
        }

        // Notify the debugger and go to sleep on data abort.
        if (data_abort) {
            if (system.DebuggerEnabled()) {
                system.GetDebugger().NotifyThreadWatchpoint(thread, *interface->HaltedWatchpoint());
            }
            thread->RequestSuspend(kernel, SuspendType::Debug);
            return;
        }

        // Handle system calls.
        if (supervisor_call) {
            // Perform call.
            const u32 svc = interface->GetSvcNumber();
            const GuestCorePhaseTrace phase{trace, m_core_index, trace_thread, "svc", svc};
            // NVN bridge thunk SVCs (0x8000+) are handled on the host; anything else is a kernel SVC.
            if (svc >= Core::NvnHle::Thunk::SvcBase) {
                if (Core::NvnHle::Bridge::Handle(system, thread, *interface, svc)) {
                    return;
                }
            }
            Svc::Call(system, svc);
            return;
        }

        // Handle external interrupt sources.
        if (interrupt || m_is_single_core) {
            return;
        }
    }
}

void PhysicalCore::LoadContext(const KThread* thread) {
    auto* const process = thread->GetOwnerProcess();
    if (!process) {
        // Kernel threads do not run on emulated CPU cores.
        return;
    }

    auto* interface = process->GetArmInterface(m_core_index);
    if (interface) {
        interface->SetContext(thread->GetContext());
        interface->SetTpidrroEl0(GetInteger(thread->GetTlsAddress()));
        interface->SetWatchpointArray(&process->GetWatchpoints());
    }
}

void PhysicalCore::LoadSvcArguments(const KProcess& process, std::span<const uint64_t, 8> args) {
    process.GetArmInterface(m_core_index)->SetSvcArguments(args);
}

void PhysicalCore::SaveContext(KThread* thread) const {
    auto* const process = thread->GetOwnerProcess();
    if (!process) {
        // Kernel threads do not run on emulated CPU cores.
        return;
    }

    auto* interface = process->GetArmInterface(m_core_index);
    if (interface) {
        interface->GetContext(thread->GetContext());
    }
}

void PhysicalCore::SaveSvcArguments(KProcess& process, std::span<uint64_t, 8> args) const {
    process.GetArmInterface(m_core_index)->GetSvcArguments(args);
}

void PhysicalCore::CloneFpuStatus(KThread* dst) const {
    auto* process = dst->GetOwnerProcess();

    Svc::ThreadContext ctx{};
    process->GetArmInterface(m_core_index)->GetContext(ctx);

    dst->GetContext().fpcr = ctx.fpcr;
    dst->GetContext().fpsr = ctx.fpsr;
}

void PhysicalCore::LogBacktrace(KernelCore& kernel) {
    auto* process = GetCurrentProcessPointer(kernel);
    if (!process) {
        return;
    }

    auto* interface = process->GetArmInterface(m_core_index);
    if (interface) {
        interface->LogBacktrace(process);
    }
}

void PhysicalCore::Idle(KernelCore& kernel) {
    const KProcess* const application =
        TraceGuestCore(m_core_index) ? kernel.ApplicationProcess() : nullptr;
    const GuestCorePhaseTrace phase{application && application->IsSwitch2(), m_core_index, 0,
                                    "idle"};
    // Guest job systems hand work between cores many times per frame; blocking at once adds the
    // host's thread wake-up latency to every handoff. EDEN_NX2_IDLE_SPIN_US=<n>: poll for that
    // many microseconds before blocking. Switch 2 titles poll 100 us by default outside Android
    // (title 1's frames: 42 ms without, 35 ms with 50 us, 34 ms with 100 us, 36 ms with 300 us).
    static const long long spin_setting = [] {
        const char* text = std::getenv("EDEN_NX2_IDLE_SPIN_US");
        return text ? std::strtoll(text, nullptr, 10) : -1LL;
    }();
    long long spin_us = spin_setting;
    if (spin_us < 0) {
#ifdef __ANDROID__
        spin_us = 0;
#else
        const KProcess* process = kernel.ApplicationProcess();
        spin_us = process != nullptr && process->IsSwitch2() ? 100 : 0;
#endif
    }
    const auto spin = std::chrono::microseconds{spin_us};
    if (spin.count() > 0) {
        static constexpr bool idle_pause = true;
        const KProcess* process = kernel.ApplicationProcess();
        const bool pause = idle_pause && process != nullptr && process->IsSwitch2();
        const auto deadline = std::chrono::steady_clock::now() + spin;
        while (!m_is_interrupted.load(std::memory_order_acquire) &&
               std::chrono::steady_clock::now() < deadline) {
            if (pause) {
                Common::CpuRelax();
            } else {
                std::this_thread::yield();
            }
        }
    }
    std::unique_lock lk{m_guard};
    m_on_interrupt.wait(lk, [this] { return m_is_interrupted.load(); });
}

bool PhysicalCore::IsInterrupted() const {
    return m_is_interrupted;
}

void PhysicalCore::Interrupt() {
    // Lock core context.
    std::scoped_lock lk{m_guard};

    // Load members.
    auto* arm_interface = m_arm_interface;
    auto* thread = m_current_thread;

    // Add interrupt flag.
    m_is_interrupted = true;

    // Interrupt ourselves.
    m_on_interrupt.notify_one();

    // If there is no thread running, we are done.
    if (arm_interface == nullptr) {
        return;
    }

    // Interrupt the CPU.
    arm_interface->SignalInterrupt(thread);
}

void PhysicalCore::ClearInterrupt() {
    std::scoped_lock lk{m_guard};
    m_is_interrupted = false;
}

} // namespace Kernel
