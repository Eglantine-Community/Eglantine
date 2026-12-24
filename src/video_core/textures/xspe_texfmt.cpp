// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <cstdlib>

#include "common/logging.h"
#include "video_core/textures/xspe_texfmt.h"

extern "C" void ctil_engine_trap(const char* engine, const char* what, const char* where) {
    LOG_CRITICAL(HW_GPU, "{} trapped: {} at {}", engine, what, where);
    std::abort();
}
