// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <array>
#include <atomic>
#include <cerrno>
#include <chrono>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <span>
#include <string>
#include <system_error>
#include <vector>

#ifdef _WIN32
#include <fcntl.h>
#include <io.h>
#include <share.h>
#include <sys/stat.h>
#endif

#include "video_core/vulkan_common/vulkan_wrapper.h"

namespace Vulkan::StaticPipelineCache {

inline constexpr std::array<u8, 8> Magic{'e', 'd', 'e', 'n', 's', 't', 'p', 'c'};
inline constexpr u32 Version = 1;
inline constexpr size_t MaxPayloadSize = 64 * 1024 * 1024;
inline constexpr size_t HeaderSize = 32;

inline u32 ReadLE32(const u8* p) {
    return u32{p[0]} | (u32{p[1]} << 8) | (u32{p[2]} << 16) | (u32{p[3]} << 24);
}

inline bool MatchesDevice(std::span<const u8> bytes, const VkPhysicalDeviceProperties& device) {
    return bytes.size() >= HeaderSize && ReadLE32(bytes.data()) == HeaderSize &&
           ReadLE32(bytes.data() + 4) == VK_PIPELINE_CACHE_HEADER_VERSION_ONE &&
           ReadLE32(bytes.data() + 8) == device.vendorID &&
           ReadLE32(bytes.data() + 12) == device.deviceID &&
           std::equal(std::begin(device.pipelineCacheUUID), std::end(device.pipelineCacheUUID),
                      bytes.begin() + 16);
}

inline std::vector<u8> Read(const std::filesystem::path& path,
                            const VkPhysicalDeviceProperties& device) {
    std::error_code error;
    if (!std::filesystem::is_regular_file(path, error)) {
        return {};
    }
    std::ifstream file(path, std::ios::binary | std::ios::ate);
    constexpr size_t envelope_size = Magic.size() + sizeof(Version);
    const auto size = file.tellg();
    if (size < static_cast<std::streamoff>(envelope_size + HeaderSize) ||
        size > static_cast<std::streamoff>(envelope_size + MaxPayloadSize)) {
        return {};
    }

    std::array<u8, envelope_size> envelope{};
    std::array<u8, HeaderSize> header{};
    if (!file.seekg(0).read(reinterpret_cast<char*>(envelope.data()), envelope.size()) ||
        !std::equal(Magic.begin(), Magic.end(), envelope.begin()) ||
        ReadLE32(envelope.data() + Magic.size()) != Version ||
        !file.read(reinterpret_cast<char*>(header.data()), header.size()) ||
        !MatchesDevice(header, device)) {
        return {};
    }

    std::vector<u8> data(static_cast<size_t>(size) - envelope_size);
    std::copy(header.begin(), header.end(), data.begin());
    if (!file.read(reinterpret_cast<char*>(data.data() + HeaderSize),
                   static_cast<std::streamsize>(data.size() - HeaderSize))) {
        return {};
    }
    return data;
}

template <typename Create, typename Warn>
void LoadOrEmpty(std::span<const u8> data, const Create& create, const Warn& warn) {
    if (!data.empty()) {
        try {
            create(data);
            return;
        } catch (const vk::Exception& error) {
            if (error.GetResult() == VK_ERROR_DEVICE_LOST) {
                throw;
            }
            warn(error);
        }
    }
    create({});
}

inline bool Write(const std::filesystem::path& path, std::span<const u8> data) {
    if (data.size() < HeaderSize || data.size() > MaxPayloadSize) {
        return false;
    }
    // Exclusive creation prevents concurrent emulator processes from sharing a staging file.
    static std::atomic<u64> sequence{};
    const auto time = std::chrono::steady_clock::now().time_since_epoch().count();
    const std::array<u8, sizeof(Version)> version{
        static_cast<u8>(Version), static_cast<u8>(Version >> 8),
        static_cast<u8>(Version >> 16), static_cast<u8>(Version >> 24)};
    for (int retry = 0; retry < 8; ++retry) {
        auto temporary = path;
        temporary += ".tmp." + std::to_string(time) + "." +
                     std::to_string(sequence.fetch_add(1, std::memory_order_relaxed));
#ifdef _WIN32
        int fd = -1;
        const int open_error =
            _wsopen_s(&fd, temporary.c_str(), _O_WRONLY | _O_CREAT | _O_EXCL | _O_BINARY,
                       _SH_DENYRW, _S_IREAD | _S_IWRITE);
        if (open_error == EEXIST) {
            continue;
        }
        if (open_error != 0) {
            return false;
        }
        std::FILE* file = _fdopen(fd, "wb");
        if (!file) {
            _close(fd);
            std::error_code ignored;
            std::filesystem::remove(temporary, ignored);
            return false;
        }
#else
        std::FILE* file = std::fopen(temporary.c_str(), "wbx");
        if (!file) {
            if (errno == EEXIST) {
                continue;
            }
            return false;
        }
#endif
        const bool written = std::fwrite(Magic.data(), 1, Magic.size(), file) == Magic.size() &&
                             std::fwrite(version.data(), 1, version.size(), file) == version.size() &&
                             std::fwrite(data.data(), 1, data.size(), file) == data.size();
        const bool closed = std::fclose(file) == 0;
        std::error_code error;
        if (written && closed) {
            std::filesystem::rename(temporary, path, error);
            if (!error) {
                return true;
            }
        }
        std::filesystem::remove(temporary, error);
        return false;
    }
    return false;
}

} // namespace Vulkan::StaticPipelineCache
