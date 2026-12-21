// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <thread>
#include "common/logging.h"
#include "common/scope_exit.h"
#include "common/settings.h"
#include "common/thread.h"
#include "core/core.h"
#include "core/core_timing.h"
#include "core/debugger/debugger.h"
#include "core/debugger/det_log.h"
#include "core/det_mode.h"
#include "core/hle/kernel/k_process.h"
#include "core/hle/kernel/k_thread.h"
#include "core/hle/kernel/kernel.h"
#include "core/hle/kernel/physical_core.h"
#include "core/hle/kernel/svc.h"
#include "core/hle/nvn/bridge.h"
#include "core/hle/nvn/hle_running.h"
#include "core/savestate/enabled.h"

namespace Kernel {

namespace {
const bool g_idle_stats = std::getenv("EDEN_NX2_IDLE_STATS") != nullptr;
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

    interface->Initialize();

    const auto EnterContext = [&]() {
        std::scoped_lock lk{m_guard};

        if (m_is_interrupted) {
            return false;
        }

        m_arm_interface = interface;
        m_current_thread = thread;

        interface->LockThread(thread);

        return true;
    };

    const auto ExitContext = [&](Core::HaltReason hr) {
        if (system.DebuggerEnabled() ||
            (Core::SaveState::Enabled() && True(hr & Core::HaltReason::BreakLoop))) {
            interface->GetContext(thread->GetContext());
        }

        interface->UnlockThread(thread);

        std::scoped_lock lk{m_guard};

        m_arm_interface = nullptr;
        m_current_thread = nullptr;
    };

    while (true) {
        if (thread->HasDpc() && thread->IsTerminationRequested()) {
            thread->Exit(kernel);
        }

        if (thread->GetStepState() == StepState::StepPerformed) {
            system.GetDebugger().NotifyThreadStopped(thread);
            thread->RequestSuspend(kernel, SuspendType::Debug);
            return;
        }

        Core::HaltReason hr{};
        {
            if (!EnterContext()) {
                return;
            }

            if (thread->GetStepState() == StepState::StepPending) {
                hr = interface->StepThread(thread);

                if (True(hr & Core::HaltReason::StepThread)) {
                    thread->SetStepState(StepState::StepPerformed);
                }
            } else {
                const bool slice = Core::Det::g_slices_requested &&
                                   Core::Det::SliceTraceWanted(
                                       system.CoreTiming().GetGlobalTimeNs().count());
                const u64 cycles_before = slice ? system.CoreTiming().ExecutedCycles() : 0;
                const s64 downcount_before = system.CoreTiming().GetDowncount();
                hr = interface->RunThread(thread);
                if (slice) {
                    Kernel::Svc::ThreadContext context{};
                    interface->GetContext(context);
                    Core::Det::OnSlice(system, m_core_index, thread->GetThreadId(),
                                       system.CoreTiming().ExecutedCycles() - cycles_before,
                                       context.pc, context.lr, static_cast<u64>(hr),
                                       downcount_before);
                }
            }

            ExitContext(hr);
        }

        const bool step_completed = True(hr & Core::HaltReason::StepThread)
                                    && thread->GetStepState() == StepState::StepPerformed;
        const bool supervisor_call = !step_completed && True(hr & Core::HaltReason::SupervisorCall);
        const bool prefetch_abort = !step_completed && True(hr & Core::HaltReason::PrefetchAbort);
        const bool breakpoint = !step_completed && True(hr & Core::HaltReason::InstructionBreakpoint);
        const bool data_abort = !step_completed && True(hr & Core::HaltReason::DataAbort);
        const bool interrupt = !step_completed && True(hr & Core::HaltReason::BreakLoop);


        if (True(hr & Core::HaltReason::CodeCacheMiss)) {
            interface->ResolveCodeCacheMiss();
            return;
        }

        if (breakpoint || prefetch_abort || True(hr & Core::HaltReason::CodeGenerationFailure)) {
            if (breakpoint) {
                interface->RewindBreakpointInstruction();
                interface->GetContext(thread->GetContext());
            }
            if (system.DebuggerEnabled()) {
                system.GetDebugger().NotifyThreadStopped(thread);
            } else {
                interface->LogBacktrace(process);
            }
            if (prefetch_abort) {
                interface->ReportMemoryFault();
            }
            thread->RequestSuspend(kernel, SuspendType::Debug);
            return;
        }

        if (data_abort) {
            if (system.DebuggerEnabled()) {
                system.GetDebugger().NotifyThreadWatchpoint(thread, *interface->HaltedWatchpoint());
            }
            thread->RequestSuspend(kernel, SuspendType::Debug);
            return;
        }

        if (supervisor_call) {
            const u32 svc = interface->GetSvcNumber();
            if (svc >= Core::NvnHle::Thunk::SvcBase) {
                if (Core::NvnHle::Bridge::Handle(system, thread, *interface, svc)) {
                    return;
                }
            }
            Svc::Call(system, svc);
            return;
        }

        if (interrupt || m_is_single_core) {
            return;
        }
    }
}

void PhysicalCore::LoadContext(const KThread* thread) {
    auto* const process = thread->GetOwnerProcess();
    if (!process) {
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
        spin_us = 0;
        if (process != nullptr && process->IsSwitch2()) {
            spin_us = process->IsMkwDynamicFpsPatchApplied() && !Core::NvnHle::HleRunning() ? 20 : 100;
        }
#endif
    }
    const std::chrono::nanoseconds limit = std::chrono::microseconds{spin_us};
    const auto start = std::chrono::steady_clock::now();
    bool polled = false;
    std::chrono::steady_clock::rep interrupt_time{};
    if (limit.count() > 0) {
        if (m_idle_poll.count() <= 0 || m_idle_poll > limit) {
            m_idle_poll = limit;
        }
        polled = Common::WaitForFlag(m_is_interrupted, start + m_idle_poll);
    }
    if (!polled) {
        std::unique_lock lk{m_guard};
        m_on_interrupt.wait(lk, [this] { return m_is_interrupted.load(); });
        interrupt_time = m_interrupt_time.load(std::memory_order_relaxed);
    }
    const auto end = std::chrono::steady_clock::now();
    const auto poll = m_idle_poll;
    if (limit.count() > 0) {
        m_idle_poll = Common::NextPollWindow(m_idle_poll, end - start, limit);
    }

    if (!g_idle_stats) {
        return;
    }
    if (m_stats_start == std::chrono::steady_clock::time_point{}) {
        m_stats_start = end;
    }
    ++m_stats_idles;
    m_stats_poll_sum += std::min<std::chrono::nanoseconds>(poll, end - start);
    if (polled) {
        ++m_stats_polled;
    } else {
        const std::chrono::steady_clock::time_point interrupt{
            std::chrono::steady_clock::duration{interrupt_time}};
        m_stats_blocked_wakes.push_back(end - std::max(interrupt, start));
    }
    if (end - m_stats_start < std::chrono::seconds{10}) {
        return;
    }
    auto& wakes = m_stats_blocked_wakes;
    const auto percentile = [&wakes](size_t percent) {
        if (wakes.empty()) {
            return 0.0;
        }
        const auto it = wakes.begin() + (wakes.size() - 1) * percent / 100;
        std::nth_element(wakes.begin(), it, wakes.end());
        return std::chrono::duration<double, std::micro>{*it}.count();
    };
    const double p50 = percentile(50);
    const double p99 = percentile(99);
    LOG_INFO(Core_ARM,
             "Guest core {} idle over {:.1f} s: {} periods, {} woken while polling, {:.1f} us "
             "polled on average; {} blocked, woken {:.1f} us (p50) {:.1f} us (p99) after the "
             "interrupt; poll now {:.1f} us",
             m_core_index, std::chrono::duration<double>{end - m_stats_start}.count(),
             m_stats_idles, m_stats_polled,
             std::chrono::duration<double, std::micro>{m_stats_poll_sum}.count() /
                 static_cast<double>(m_stats_idles),
             wakes.size(), p50, p99,
             std::chrono::duration<double, std::micro>{m_idle_poll}.count());
    m_stats_start = end;
    m_stats_idles = 0;
    m_stats_polled = 0;
    m_stats_poll_sum = {};
    wakes.clear();
}

bool PhysicalCore::IsInterrupted() const {
    return m_is_interrupted;
}

void PhysicalCore::Interrupt() {
    if (m_is_single_core && Core::Det::ModeActive() && !Core::Det::OnCpuThread()) {
        Core::Det::OnHostInterrupt(m_core_index);
        return;
    }

    std::scoped_lock lk{m_guard};

    auto* arm_interface = m_arm_interface;
    auto* thread = m_current_thread;

    if (g_idle_stats) {
        m_interrupt_time.store(std::chrono::steady_clock::now().time_since_epoch().count(),
                               std::memory_order_relaxed);
    }

    m_is_interrupted = true;

    m_on_interrupt.notify_one();

    if (arm_interface == nullptr) {
        return;
    }

    arm_interface->SignalInterrupt(thread);
}

void PhysicalCore::ClearInterrupt() {
    std::scoped_lock lk{m_guard};
    m_is_interrupted = false;
}

}
