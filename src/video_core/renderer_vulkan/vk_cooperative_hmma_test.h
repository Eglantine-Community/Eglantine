// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

namespace Vulkan {

class Device;

enum class CooperativeHmmaKind {
    None,
    /// 16x8x16 shape with a 16-bit accumulator (NVIDIA).
    F16,
    /// 8x8x16 shape with a 32-bit accumulator (Intel).
    F32,
};

/// Runs the HMMA.16816.F16 cooperative matrix lowering once on known matrices and compares every
/// lane's result, for each shape the device offers. Vulkan leaves the per-lane order of a
/// cooperative matrix's elements to the driver and the lowering relies on it, so a driver with
/// another order keeps the shader emulation.
[[nodiscard]] CooperativeHmmaKind TestCooperativeHmma(const Device& device);

} // namespace Vulkan
