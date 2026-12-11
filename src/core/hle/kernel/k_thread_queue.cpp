// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2021 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "core/hle/kernel/k_hardware_timer.h"
#include "core/hle/kernel/k_thread_queue.h"
#include "core/hle/kernel/kernel.h"
#include "core/hle/kernel/svc_results.h"

namespace Kernel {

void KThreadQueue::NotifyAvailable(KernelCore& kernel, KThread* waiting_thread, KSynchronizationObject* signaled_object, Result wait_result) {
    UNREACHABLE();
}

void KThreadQueue::EndWait(KernelCore& kernel, KThread* waiting_thread, Result wait_result) {
    if (waiting_thread->GetPendingHitchTraceWait() != 0) {
        waiting_thread->TraceHitchWaitEnd(kernel, wait_result, wait_result.IsSuccess()
                                                                ? HitchWaitEndReason::Signal
                                                                : HitchWaitEndReason::SignalError);
    }

    // Set the thread's wait result.
    waiting_thread->SetWaitResult(wait_result);

    // Set the thread as runnable.
    waiting_thread->SetState(kernel, ThreadState::Runnable);

    // Clear the thread's wait queue.
    waiting_thread->ClearWaitQueue();

    // Cancel the thread task.
    if (m_hardware_timer != nullptr) {
        m_hardware_timer->CancelTask(waiting_thread);
    }
}

void KThreadQueue::CancelWait(KernelCore& kernel, KThread* waiting_thread, Result wait_result, bool cancel_timer_task) {
    if (waiting_thread->GetPendingHitchTraceWait() != 0) {
        auto reason = HitchWaitEndReason::Cancel;
        if (wait_result == ResultTerminationRequested) {
            reason = HitchWaitEndReason::Termination;
        } else if (wait_result == ResultTimedOut && !cancel_timer_task) {
            reason = HitchWaitEndReason::Timer;
        } else if (kernel.IsShuttingDown()) {
            reason = HitchWaitEndReason::Stop;
        }
        waiting_thread->TraceHitchWaitEnd(kernel, wait_result, reason);
    }

    // Set the thread's wait result.
    waiting_thread->SetWaitResult(wait_result);

    // Set the thread as runnable.
    waiting_thread->SetState(kernel, ThreadState::Runnable);

    // Clear the thread's wait queue.
    waiting_thread->ClearWaitQueue();

    // Cancel the thread task.
    if (cancel_timer_task && m_hardware_timer != nullptr) {
        m_hardware_timer->CancelTask(waiting_thread);
    }
}

void KThreadQueueWithoutEndWait::EndWait(KernelCore& kernel, KThread* waiting_thread, Result wait_result) {
    UNREACHABLE();
}

} // namespace Kernel
