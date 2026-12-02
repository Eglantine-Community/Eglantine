// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <array>
#include <fstream>
#include <thread>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "tests/temp_path.h"
#include "video_core/vulkan_common/static_pipeline_cache.h"

namespace {

namespace Cache = Vulkan::StaticPipelineCache;
using Vulkan::vk::Exception;

VkPhysicalDeviceProperties Device() {
    VkPhysicalDeviceProperties device{};
    device.vendorID = 0x1234;
    device.deviceID = 0x5678;
    device.pipelineCacheUUID[3] = 0xab;
    return device;
}

std::vector<u8> Payload(u8 marker) {
    std::vector<u8> bytes(64, marker);
    std::fill_n(bytes.begin(), Cache::HeaderSize, u8{});
    bytes[0] = Cache::HeaderSize;
    bytes[4] = VK_PIPELINE_CACHE_HEADER_VERSION_ONE;
    bytes[8] = 0x34;
    bytes[9] = 0x12;
    bytes[12] = 0x78;
    bytes[13] = 0x56;
    bytes[19] = 0xab;
    return bytes;
}

} // namespace

TEST_CASE("Static Vulkan cache bounds and validates the persisted envelope", "[static-vk-cache]") {
    const Tests::TempDir dir("static-vk-cache");
    const auto path = dir.Path() / "cache.bin";
    const auto payload = Payload(0x15);
    auto device = Device();
    CHECK(Cache::Read(path, device).empty());
    REQUIRE(Cache::Write(path, payload));
    CHECK(Cache::Read(path, device) == payload);

    SECTION("does not use another driver or device's cache") {
        device.pipelineCacheUUID[3] ^= 1;
        CHECK(Cache::Read(path, device).empty());
        device = Device();
        device.vendorID ^= 1;
        CHECK(Cache::Read(path, device).empty());
        device = Device();
        device.deviceID ^= 1;
        CHECK(Cache::Read(path, device).empty());
    }
    SECTION("rejects oversized files before allocating") {
        std::filesystem::resize_file(path, Cache::MaxPayloadSize + 13);
        CHECK(Cache::Read(path, device).empty());
    }
    SECTION("rejects bad magic, version, truncated header and malformed Vulkan header") {
        constexpr size_t envelope_size = Cache::Magic.size() + sizeof(Cache::Version);
        for (auto [offset, value] : std::array<std::pair<size_t, char>, 4>{{
                 {0, 'x'}, {Cache::Magic.size(), 2}, {envelope_size, 31},
                 {envelope_size + 4, 2},
             }}) {
            REQUIRE(Cache::Write(path, payload));
            {
                std::fstream file(path, std::ios::in | std::ios::out | std::ios::binary);
                REQUIRE(file.seekp(static_cast<std::streamoff>(offset)).put(value));
            }
            CHECK(Cache::Read(path, device).empty());
        }
        std::filesystem::resize_file(path, envelope_size + Cache::HeaderSize - 1);
        CHECK(Cache::Read(path, device).empty());
    }
}

TEST_CASE("Static Vulkan cache retries without losing required errors",
          "[static-vk-cache]") {
    const auto payload = Payload(7);
    std::vector<size_t> calls;
    std::vector<VkResult> warnings;
    const auto warn = [&](const Exception& error) { warnings.push_back(error.GetResult()); };
    SECTION("retries exactly once when optional warm data is rejected") {
        Cache::LoadOrEmpty(
            payload,
            [&](std::span<const u8> bytes) {
                calls.push_back(bytes.size());
                if (!bytes.empty()) {
                    throw Exception{VK_ERROR_UNKNOWN};
                }
            },
            warn);
        CHECK(calls == std::vector<size_t>{payload.size(), 0});
        CHECK(warnings == std::vector<VkResult>{VK_ERROR_UNKNOWN});
    }
    SECTION("device loss propagates without attempting an empty cache") {
        CHECK_THROWS_AS(Cache::LoadOrEmpty(
                            payload,
                            [&](std::span<const u8> bytes) {
                                calls.push_back(bytes.size());
                                throw Exception{VK_ERROR_DEVICE_LOST};
                            },
                            warn),
                        Exception);
        CHECK(calls == std::vector<size_t>{payload.size()});
        CHECK(warnings.empty());
    }
    SECTION("required empty-cache failure propagates even when warm data was rejected") {
        CHECK_THROWS_AS(Cache::LoadOrEmpty(
                            payload,
                            [&](std::span<const u8> bytes) {
                                calls.push_back(bytes.size());
                                throw Exception{bytes.empty() ? VK_ERROR_OUT_OF_HOST_MEMORY
                                                              : VK_ERROR_UNKNOWN};
                            },
                            warn),
                        Exception);
        CHECK(calls == std::vector<size_t>{payload.size(), 0});
        CHECK(warnings == std::vector<VkResult>{VK_ERROR_UNKNOWN});
    }
}

TEST_CASE("Static Vulkan cache publication leaves a complete previous or next file",
          "[static-vk-cache]") {
    const Tests::TempDir dir("static-vk-cache-write");
    const auto path = dir.Path() / "cache.bin";
    const auto old = Payload(0x21);
    REQUIRE(Cache::Write(path, old));
    SECTION("rejecting a replacement leaves the old file untouched") {
        CHECK_FALSE(Cache::Write(path, {}));
        CHECK(Cache::Read(path, Device()) == old);
    }
    SECTION("failed atomic rename does not remove the target and cleans its temporary") {
        const auto blocked = dir.Path() / "blocked";
        REQUIRE(std::filesystem::create_directory(blocked));
        const auto protected_path = blocked / "cache.bin";
        REQUIRE(Cache::Write(protected_path, old));
        CHECK_FALSE(Cache::Write(blocked, Payload(0x31)));
        CHECK(Cache::Read(protected_path, Device()) == old);
        CHECK(std::distance(std::filesystem::directory_iterator(dir.Path()),
                            std::filesystem::directory_iterator{}) == 2);
    }
    SECTION("writers publish separate complete files") {
        const auto left = Payload(0x12);
        const auto right = Payload(0x34);
        bool left_ok = false;
        bool right_ok = false;
        std::thread writer_a{[&] { left_ok = Cache::Write(path, left); }};
        std::thread writer_b{[&] { right_ok = Cache::Write(path, right); }};
        writer_a.join();
        writer_b.join();
        CHECK((left_ok || right_ok));
        const auto result = Cache::Read(path, Device());
        CHECK((result == left || result == right));
        CHECK(std::distance(std::filesystem::directory_iterator(dir.Path()),
                            std::filesystem::directory_iterator{}) == 1);
    }
}
