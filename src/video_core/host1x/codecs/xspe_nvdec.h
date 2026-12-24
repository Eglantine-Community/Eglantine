// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include "common/common_types.h"

extern "C" {

u64 xspe_nvdec_h264_parameter_sets(void);
u8 xspe_nvdec_vp8_header(u32 key, u32 version, u32 first_part, u32 width, u32 height);

extern thread_local u8 xspe_nvdec_pic[0x300];
extern thread_local u8 xspe_nvdec_header[512];
}
