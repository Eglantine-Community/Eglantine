// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include "common/common_types.h"

namespace Common::HitchTrace {

// Initialize before starting producers and close after joining them.
void Initialize();
void Close();
bool Enabled();
void RegisterLane();
u64 NowNs();
u64 NewIdentity();

void Emit(u16 event, u64 a = 0, u64 b = 0, u64 c = 0, u64 d = 0, u64 e = 0, u64 f = 0,
          u64 g = 0, u64 h = 0);
void EmitAt(u64 ns, u16 event, u64 a = 0, u64 b = 0, u64 c = 0, u64 d = 0, u64 e = 0,
            u64 f = 0, u64 g = 0, u64 h = 0);
void RecordCadence(u64 numerator, u64 denominator);

} // namespace Common::HitchTrace
