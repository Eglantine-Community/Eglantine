// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <array>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "shader_recompiler/shader_info.h"
#include "video_core/engines/engine_upload.h"
#include "video_core/engines/maxwell_dma.h"
#include "video_core/nx2_compute_writes.h"

namespace {

using Tegra::Engines::MaxwellDMA;
using Tegra::Engines::Upload::Registers;
using Tegra::Engines::Upload::UploadedRange;

constexpr u32 Launch = 0x300 / sizeof(u32);
constexpr u32 Semaphore = 0x240 / sizeof(u32);
constexpr u32 OffsetIn = 0x400 / sizeof(u32);
constexpr u32 OffsetOut = 0x408 / sizeof(u32);
constexpr u32 PitchOut = 0x414 / sizeof(u32);
constexpr u32 LineLength = 0x418 / sizeof(u32);
constexpr u32 LineCount = 0x41C / sizeof(u32);

}

TEST_CASE("MaxwellDMA launch writes place a single-line copy and semaphore", "[video_core][placed_writes]") {
    std::array<u32, MaxwellDMA::RegisterCount> registers{};
    registers[Launch] = 1U << 3;
    registers[Semaphore + 1] = 0x9000;
    registers[Semaphore + 2] = 7;
    registers[OffsetIn + 1] = 0x2000;
    registers[OffsetOut + 1] = 0x400;
    registers[LineLength] = 0x100;
    registers[LineCount] = 1;
    const auto writes = MaxwellDMA::WritesOfLaunch(registers);
    CHECK(writes.destination.address == 0x400);
    CHECK(writes.destination.size == 0x200);
    CHECK(writes.semaphore.address == 0x9000);
    CHECK(writes.semaphore.size == sizeof(u32));
}

TEST_CASE("MaxwellDMA launch writes place multi-line pitch destinations and four-word semaphores",
          "[video_core][placed_writes]") {
    std::array<u32, MaxwellDMA::RegisterCount> registers{};
    registers[Launch] = (2U << 3) | (1U << 7) | (1U << 8) | (1U << 9);
    registers[Semaphore + 1] = 0x12000;
    registers[OffsetOut + 1] = 0x4000;
    registers[PitchOut] = 0x100;
    registers[LineLength] = 0x80;
    registers[LineCount] = 3;
    const auto writes = MaxwellDMA::WritesOfLaunch(registers);
    CHECK(writes.destination.address == 0x4000);
    CHECK(writes.destination.size == 0x280);
    CHECK(writes.semaphore.address == 0x12000);
    CHECK(writes.semaphore.size == 4 * sizeof(u32));
}

TEST_CASE("UploadedRange covers linear lines and ignores empty uploads", "[video_core][placed_writes]") {
    Registers registers{};
    registers.line_length_in = 0x80;
    registers.line_count = 2;
    registers.dest.address_high = 0;
    registers.dest.address_low = 0x4000;
    registers.dest.pitch = 0x100;
    const auto linear = UploadedRange(registers, true);
    CHECK(linear.address == 0x4000);
    CHECK(linear.size == 0x180);

    registers.line_count = 0;
    const auto empty = UploadedRange(registers, true);
    CHECK(empty.size == 0);
}

TEST_CASE("Compute write schemas publish, invalidate and reject mapping-sized pipelines",
          "[video_core][placed_writes]") {
    using namespace VideoCommon::Nx2ComputeWrites;
    Shader::Info info{};
    Shader::StorageBufferDescriptor descriptor{
        .cbuf_index = 2,
        .cbuf_offset = 0x40,
        .count = 1,
        .is_written = true,
        .indirect_offset = ~0U,
        .is_atomic_target = false,
    };
    info.storage_buffers_descriptors.push_back(descriptor);
    const u64 code = 0x12345678;
    const u64 address_space = 7;
    Publish(address_space, code, info, true, false);
    Schema schema;
    REQUIRE(Lookup(address_space, code, schema));
    CHECK(schema.placeable);
    REQUIRE(schema.count == 1);
    CHECK(schema.slots[0].cbuf_index == 2);
    CHECK(schema.slots[0].cbuf_offset == 0x40);

    Publish(address_space, code, info, true, true);
    REQUIRE(Lookup(address_space, code, schema));
    CHECK_FALSE(schema.placeable);

    Publish(address_space, code, info, true, false);
    InvalidateAll();
    CHECK_FALSE(Lookup(address_space, code, schema));
    Publish(address_space, code, info, true, false);
    REQUIRE(Lookup(address_space, code, schema));
    CHECK(schema.placeable);

    info.stores_global_memory = true;
    Publish(address_space + 1, code, info, true, false);
    REQUIRE(Lookup(address_space + 1, code, schema));
    CHECK_FALSE(schema.placeable);
}
