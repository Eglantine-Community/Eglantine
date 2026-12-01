// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

namespace Core {
class System;
}

/// Turns the profile picker on the first time this install has more than one profile.
///
/// The decision is remembered, so turning the picker off later is never undone by adding another
/// profile.
void ApplyProfilePickerDefault(const Core::System& system);
