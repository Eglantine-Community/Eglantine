// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <filesystem>

#include "common/common_types.h"
#include "common/uuid.h"

namespace Core::Cloud {

/// The folder the emulator keeps a title's account save in, for the savedata space on NAND.
/// Handles both the old `<space>/<user halves>/<title>` layout and the newer
/// `<space>/account/<uuid>/<title>/0` one.
[[nodiscard]] std::filesystem::path LocalSaveDirectory(const Common::UUID& user, u64 title_id);

} // namespace Core::Cloud
