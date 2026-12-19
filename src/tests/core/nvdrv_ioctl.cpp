// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <cstddef>
#include <cstring>
#include <span>
#include <vector>

#include <boost/container/small_vector.hpp>
#include <catch2/catch_test_macros.hpp>

#include "core/hle/service/nvdrv/devices/ioctl_serialization.h"
#include "video_core/dma_pusher.h"

namespace {

using Service::Nvidia::NvResult;
using namespace Service::Nvidia::Devices;

struct FixedParam {
    u32 magic;
    u32 count;
};

struct Entry {
    u32 value;
};

class FakeDevice {
public:
    NvResult FixedVariable(FixedParam& fixed, std::span<Entry> entries, u32 tag) {
        fixed.magic = 0xabcdef01;
        seen_tag = tag;
        seen_entries.assign(entries.begin(), entries.end());
        for (Entry& entry : entries) {
            entry.value += 1;
        }
        return NvResult::Success;
    }

    NvResult FixedInline(FixedParam& fixed, std::span<const Entry> entries, u32 tag) {
        fixed.magic = 0x12345678;
        seen_tag = tag;
        seen_entries.assign(entries.begin(), entries.end());
        return NvResult::Success;
    }

    u32 seen_tag{};
    std::vector<Entry> seen_entries;
};

std::vector<u8> MakeInput(u32 magic, std::span<const Entry> entries) {
    const FixedParam fixed{magic, static_cast<u32>(entries.size())};
    std::vector<u8> input(sizeof(FixedParam) + entries.size() * sizeof(Entry));
    std::memcpy(input.data(), &fixed, sizeof(FixedParam));
    if (!entries.empty()) {
        std::memcpy(input.data() + sizeof(FixedParam), entries.data(),
                    entries.size() * sizeof(Entry));
    }
    return input;
}

std::vector<u8> MakeInline(std::span<const Entry> entries) {
    std::vector<u8> inline_input(entries.size() * sizeof(Entry));
    if (!entries.empty()) {
        std::memcpy(inline_input.data(), entries.data(), inline_input.size());
    }
    return inline_input;
}

}

TEST_CASE("GPFIFO ioctl input marshaling preserves variable entries across inline capacity",
          "[core][nvdrv]") {
    FakeDevice device;
    for (const size_t count : {0U, 4U, 8U}) {
        std::vector<Entry> entries;
        for (u32 index = 0; index < count; ++index) {
            entries.push_back({100 + index});
        }
        const std::vector<u8> input = MakeInput(0x5a5a5a5a, entries);
        std::vector<u8> output(input.size(), 0);
        const NvResult result = WrapFixedVariable<4>(&device, &FakeDevice::FixedVariable, input,
                                                     output, 77U);
        REQUIRE(result == NvResult::Success);
        REQUIRE(device.seen_tag == 77U);
        REQUIRE(device.seen_entries.size() == entries.size());
        FixedParam fixed{};
        std::memcpy(&fixed, output.data(), sizeof(FixedParam));
        REQUIRE(fixed.magic == 0xabcdef01);
        REQUIRE(fixed.count == count);
        for (size_t index = 0; index < entries.size(); ++index) {
            REQUIRE(device.seen_entries[index].value == entries[index].value);
            Entry written{};
            std::memcpy(&written, output.data() + sizeof(FixedParam) + index * sizeof(Entry),
                        sizeof(Entry));
            REQUIRE(written.value == entries[index].value + 1);
        }
    }
}

TEST_CASE("GPFIFO inline ioctl input marshaling preserves inline entries across capacity",
          "[core][nvdrv]") {
    FakeDevice device;
    for (const size_t count : {0U, 3U, 9U}) {
        std::vector<Entry> entries;
        for (u32 index = 0; index < count; ++index) {
            entries.push_back({200 + index});
        }
        const std::vector<u8> input = MakeInput(0x11223344, {});
        const std::vector<u8> inline_input = MakeInline(entries);
        std::vector<u8> output(sizeof(FixedParam), 0);
        const NvResult result = WrapFixedInlIn<4>(&device, &FakeDevice::FixedInline, input,
                                                  inline_input, output, 88U);
        REQUIRE(result == NvResult::Success);
        REQUIRE(device.seen_tag == 88U);
        REQUIRE(device.seen_entries.size() == entries.size());
        FixedParam fixed{};
        std::memcpy(&fixed, output.data(), sizeof(FixedParam));
        REQUIRE(fixed.magic == 0x12345678);
        for (size_t index = 0; index < entries.size(); ++index) {
            REQUIRE(device.seen_entries[index].value == entries[index].value);
        }
    }
}

TEST_CASE("CommandList default-initialized command headers span inline and heap storage",
          "[core][nvdrv]") {
    for (const size_t count : {4U, 600U}) {
        Tegra::CommandList list(count, boost::container::default_init);
        REQUIRE(list.command_lists.size() == count);
        for (size_t index = 0; index < count; ++index) {
            list.command_lists[index].raw = 0x1000 + index;
        }
        for (size_t index = 0; index < count; ++index) {
            REQUIRE(list.command_lists[index].raw == 0x1000 + index);
        }
    }
}
