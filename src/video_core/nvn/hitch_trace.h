// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include "common/hitch_trace.h"

namespace VideoCommon::Nvn::Hitch {

using Common::HitchTrace::Enabled;
using Common::HitchTrace::EmitAt;
using Common::HitchTrace::NewIdentity;
using Common::HitchTrace::NowNs;
using Common::HitchTrace::RegisterLane;

enum Event : u16 {
    WaitBegin = 100,
    WaitCheck,
    WaitSleep,
    WaitSelected,
    WaitResumed,
    WaitRearm,
    WaitEnd,
    AcquireSlotCheck,
    WakeEnter,
    WakeLocked,
    PresentApi,
    PresentSinkEnter,
    PresentSinkLocked,
    PresentSequence,
    PresentDepthBegin,
    PresentDepthEnd,
    PresentPaceBegin,
    PresentPaceEnd,
    ReplayStateEnter,
    ReplayStateLocked,
    ReplayPushed,
    ReplayNotifyBegin,
    ReplayNotifyEnd,
    QueueAccepted,
    QueueRejected,
    QueueDependency,
    FlightSubmitted,
    GpuObserved,
    GpuObservationFailed,
    WritebackBegin,
    WritebackEnd,
    ReplayCallback,
    RecorderCallback,
    RecorderPrefix,
    RecorderFinishReady,
    RecorderObserver,
    PresentApiResult,
    SyncCheck,
    PoolRetireCheck,
    ReplayPark,
    ReplayUnpark,
    ReplayFenceUpdate,
    ReplayEventUpdate,
    ReplayEventDependency,
    QueueFinishCheck,
    QueueSubmitResult,
    QueueCoalesced,
    AcquireStart,
    ReplayPop,
    CompletionDispatch,
    QueueFinishPredicate,
    SparseBindResult,
    SparseWaitBegin,
    SparseWaitEnd,
    SparseObserved,
    SparseDependency,
    PoolImportBegin,
    PoolImportEnd,
    PoolLockEnter,
    PoolLockAcquired,
    PresentPaceConfig,
    PipelineDemand,
    TextureWork,
    PresentPush = 200,
    PresentNotifyBegin,
    PresentNotifyEnd,
    PresentUnlockBegin,
    PresentUnlockEnd,
    PresentWaitEnter,
    PresentWaitReturn,
    PresentPop,
    PresentCopyEnter,
    PresentAcquireBegin,
    PresentAcquireEnd,
    PresentBlitBegin,
    PresentBlitResult,
    PresentWsiBegin,
    PresentWsiResult,
    PresentSurfaceLost,
    PresentSwapchainCreated,
    PresentDrainBegin,
    PresentDrainEnd,
    PresentCopyEnd,
};

using Common::HitchTrace::Emit;

inline u64 NewId() {
    return Enabled() ? NewIdentity() : 0;
}

inline void EmitWorkSpan(Event event, u64 start, u64 recorder, u64 sequence, u64 kind, u64 object,
                         u64 detail, u64 result = 0) {
    if (start == 0) {
        return;
    }
    const u64 end = NowNs();
    if (end - start >= 1'000'000) {
        EmitAt(end, event, recorder, sequence, start, kind, object, detail, result);
    }
}

enum class WaitReason : u64 { Other, GpuFence, QueueFinish, PresentDepth, AcquireSlot, PoolRetire };
enum class WakeSource : u64 { None, Prefix, QueueFinish, CpuEvent, Shutdown, Timer, Cancel, Stop };
enum class WaitEndReason : u64 { Satisfied, Deadline, Shutdown, Termination, Hook };

} // namespace VideoCommon::Nvn::Hitch
