// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include "common/common_types.h"

namespace Kernel {

enum HitchGuestEvent : u16 {
    HitchWaitBegin = 1,
    HitchSignalEnter = 2,
    HitchSignalLocked = 3,
    HitchSelected = 4,
    HitchSignalResult = 5,
    HitchWaitEnd = 6,
    HitchEffectiveRunnable = 7,
    HitchCommittedSwitch = 8,
    HitchResumed = 9,
    HitchSvcReturn = 10,
    HitchConditionTransfer = 11,
    HitchSchedulerLock = 12,
    HitchGuestRunEnd = 13,
    HitchRunnableLost = 14,
    HitchKernelShutdown = 15,
    HitchFirstRun = 16,
    HitchMutexTransfer = 17,
    HitchSynchronizationSelected = 18,
};

enum class HitchWaitType : u64 {
    Other,
    Address,
    Mutex,
    Condition,
    Sleep,
    Synchronization,
    Nvn,
    Ipc,
    KernelMutex,
};

enum class HitchWaitEndReason : u64 {
    Signal = 1,
    Timer,
    Cancel,
    Termination,
    Stop,
    SignalError,
};

} // namespace Kernel
