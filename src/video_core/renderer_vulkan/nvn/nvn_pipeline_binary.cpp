// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <array>
#include <chrono>
#include <fstream>
#include <mutex>

#include <fmt/format.h>

#include "common/cityhash.h"
#include "common/logging.h"
#include "common/scope_exit.h"
#include "video_core/pipeline_cache_files.h"
#include "video_core/renderer_vulkan/nvn/nvn_pipeline_binary.h"
#include "video_core/renderer_vulkan/nvn/nvn_pipeline_disk.h"
#include "video_core/vulkan_common/vulkan_device.h"

namespace Vulkan::Nvn {
namespace {

constexpr size_t BINARY_SLOTS = 512;
constexpr size_t MAX_PROFILE_SIZE = 1024;
constexpr std::array<u8, 8> MAGIC{'N', 'V', 'N', 'V', 'K', 'B', '1',
#if defined(_WIN32)
                                  'W'
#elif defined(__linux__)
                                  'L'
#else
                                  'O'
#endif
};

bool ValidKey(const VkPipelineBinaryKeyKHR& key) {
    return key.keySize != 0 && key.keySize <= VK_MAX_PIPELINE_BINARY_KEY_SIZE_KHR;
}

void PutU32(std::vector<u8>& bytes, u32 value) {
    for (u32 shift = 0; shift < 32; shift += 8) {
        bytes.push_back(static_cast<u8>(value >> shift));
    }
}

void PutField(std::vector<u8>& bytes, std::span<const u8> field) {
    PutU32(bytes, static_cast<u32>(field.size()));
    bytes.insert(bytes.end(), field.begin(), field.end());
}

std::span<const u8> Take(std::span<const u8>& bytes, size_t size) {
    if (bytes.size() < size) {
        bytes = {};
        return {};
    }
    const auto field = bytes.first(size);
    bytes = bytes.subspan(size);
    return field;
}

u32 TakeU32(std::span<const u8>& bytes) {
    const auto field = Take(bytes, sizeof(u32));
    if (field.empty()) {
        return 0;
    }
    return u32{field[0]} | u32{field[1]} << 8 | u32{field[2]} << 16 | u32{field[3]} << 24;
}

std::span<const u8> TakeField(std::span<const u8>& bytes, size_t max_size) {
    const size_t size = TakeU32(bytes);
    return size != 0 && size <= max_size ? Take(bytes, size) : std::span<const u8>{};
}

std::span<const u8> KeyBytes(const VkPipelineBinaryKeyKHR& key) {
    return {key.key, key.keySize};
}

std::mutex binary_file_write_mutex;

BinaryDisk::Status ReadBinaryFile(const std::filesystem::path& path, std::string_view profile,
                                  const VkPipelineBinaryKeyKHR& global,
                                  const VkPipelineBinaryKeyKHR& exact,
                                  std::vector<BinaryDisk::Binary>& binaries) {
    std::ifstream file(path, std::ios::binary | std::ios::ate);
    if (!file) {
        return BinaryDisk::Status::Missing;
    }
    const auto size = file.tellg();
    if (size <= 0 || size > static_cast<std::streamoff>(BinaryDisk::MAX_ENTRY_SIZE)) {
        return BinaryDisk::Status::Invalid;
    }
    std::vector<u8> bytes(static_cast<size_t>(size));
    file.seekg(0);
    if (!file.read(reinterpret_cast<char*>(bytes.data()), static_cast<std::streamsize>(size))) {
        return BinaryDisk::Status::Invalid;
    }
    return BinaryDisk::Decode(bytes, profile, global, exact, binaries);
}

void DiscardBinaryFile(const std::filesystem::path& path, std::string_view profile,
                       const VkPipelineBinaryKeyKHR& global, const VkPipelineBinaryKeyKHR& exact,
                       BinaryDisk::Status expected, std::span<const BinaryDisk::Binary> rejected) {
    std::scoped_lock lock{binary_file_write_mutex};
    std::vector<BinaryDisk::Binary> current;
    if (ReadBinaryFile(path, profile, global, exact, current) != expected) {
        return;
    }
    const auto same_binary = [](const auto& lhs, const auto& rhs) {
        return std::ranges::equal(KeyBytes(lhs.key), KeyBytes(rhs.key)) && lhs.data == rhs.data;
    };
    if (std::ranges::equal(current, rejected, same_binary)) {
        std::error_code error;
        std::filesystem::remove(path, error);
    }
}

using Clock = std::chrono::steady_clock;

u64 ElapsedNs(Clock::time_point start) {
    return std::chrono::duration_cast<std::chrono::nanoseconds>(Clock::now() - start).count();
}

bool CreateBinaryHandles(const vk::DeviceDispatch& dispatch, VkDevice device,
                         const VkPipelineBinaryCreateInfoKHR& info,
                         std::span<VkPipelineBinaryKHR> handles) {
    VkPipelineBinaryHandlesInfoKHR out{
        .sType = VK_STRUCTURE_TYPE_PIPELINE_BINARY_HANDLES_INFO_KHR,
        .pipelineBinaryCount = static_cast<u32>(handles.size()),
        .pPipelineBinaries = handles.data(),
    };
    return dispatch.vkCreatePipelineBinariesKHR(device, &info, nullptr, &out) == VK_SUCCESS &&
           out.pipelineBinaryCount == handles.size() &&
           std::ranges::find(handles, VK_NULL_HANDLE) == handles.end();
}

void DestroyBinaryHandles(const vk::DeviceDispatch& dispatch, VkDevice device,
                          std::span<const VkPipelineBinaryKHR> handles) {
    for (const auto handle : handles) {
        if (handle != VK_NULL_HANDLE) {
            dispatch.vkDestroyPipelineBinaryKHR(device, handle, nullptr);
        }
    }
}

vk::Pipeline MakePipeline(const vk::DeviceDispatch& dispatch, VkDevice device,
                          const VkGraphicsPipelineCreateInfo& info) {
    VkPipeline handle{};
    const VkResult result =
        dispatch.vkCreateGraphicsPipelines(device, VK_NULL_HANDLE, 1, &info, nullptr, &handle);
    vk::Pipeline pipeline(handle, device, dispatch);
    return result == VK_SUCCESS ? std::move(pipeline) : vk::Pipeline{};
}

} // namespace

std::vector<u8> BinaryDisk::Encode(std::string_view profile, const VkPipelineBinaryKeyKHR& global,
                                   const VkPipelineBinaryKeyKHR& exact,
                                   std::span<const Binary> binaries) {
    if (profile.empty() || profile.size() > MAX_PROFILE_SIZE || !ValidKey(global) ||
        !ValidKey(exact) || binaries.empty() || binaries.size() > MAX_BINARIES) {
        return {};
    }
    std::vector<u8> bytes(MAGIC.begin(), MAGIC.end());
    PutField(bytes, {reinterpret_cast<const u8*>(profile.data()), profile.size()});
    PutField(bytes, KeyBytes(global));
    PutField(bytes, KeyBytes(exact));
    PutU32(bytes, static_cast<u32>(binaries.size()));
    for (const auto& binary : binaries) {
        if (!ValidKey(binary.key) || binary.data.empty() ||
            binary.data.size() > MAX_ENTRY_SIZE - bytes.size() ||
            binary.data.size() + binary.key.keySize + 3 * sizeof(u32) >
                MAX_ENTRY_SIZE - bytes.size()) {
            return {};
        }
        PutField(bytes, KeyBytes(binary.key));
        PutField(bytes, binary.data);
    }
    PutU32(bytes, Disk::Crc32(bytes));
    return bytes;
}

BinaryDisk::Status BinaryDisk::Decode(std::span<const u8> bytes, std::string_view profile,
                                      const VkPipelineBinaryKeyKHR& global,
                                      const VkPipelineBinaryKeyKHR& exact,
                                      std::vector<Binary>& binaries) {
    binaries.clear();
    if (!ValidKey(global) || !ValidKey(exact) || bytes.size() < MAGIC.size() + sizeof(u32) ||
        bytes.size() > MAX_ENTRY_SIZE) {
        return Status::Invalid;
    }
    auto checksum = bytes.last(sizeof(u32));
    bytes = bytes.first(bytes.size() - checksum.size());
    if (TakeU32(checksum) != Disk::Crc32(bytes) ||
        !std::ranges::equal(Take(bytes, MAGIC.size()), MAGIC)) {
        return Status::Invalid;
    }
    const auto encoded_profile = TakeField(bytes, MAX_PROFILE_SIZE);
    const auto encoded_global = TakeField(bytes, VK_MAX_PIPELINE_BINARY_KEY_SIZE_KHR);
    const auto encoded_exact = TakeField(bytes, VK_MAX_PIPELINE_BINARY_KEY_SIZE_KHR);
    const size_t count = TakeU32(bytes);
    if (encoded_profile.empty() || encoded_global.empty() || encoded_exact.empty() || count == 0 ||
        count > MAX_BINARIES) {
        return Status::Invalid;
    }
    // Validate lengths and the entire packet before making any data available to Vulkan.
    std::array<std::span<const u8>, MAX_BINARIES> keys;
    std::array<std::span<const u8>, MAX_BINARIES> data;
    for (size_t i = 0; i < count; ++i) {
        keys[i] = TakeField(bytes, VK_MAX_PIPELINE_BINARY_KEY_SIZE_KHR);
        data[i] = TakeField(bytes, MAX_ENTRY_SIZE);
        if (keys[i].empty() || data[i].empty()) {
            return Status::Invalid;
        }
    }
    if (!bytes.empty()) {
        return Status::Invalid;
    }
    if (!std::ranges::equal(encoded_profile, profile) ||
        !std::ranges::equal(encoded_global, KeyBytes(global))) {
        return Status::Incompatible;
    }
    if (!std::ranges::equal(encoded_exact, KeyBytes(exact))) {
        return Status::Collision;
    }
    binaries.resize(count);
    for (size_t i = 0; i < count; ++i) {
        binaries[i].key.keySize = static_cast<u32>(keys[i].size());
        std::ranges::copy(keys[i], binaries[i].key.key);
        binaries[i].data.assign(data[i].begin(), data[i].end());
    }
    return Status::Loaded;
}

GraphicsPipelineBinaryCache::GraphicsPipelineBinaryCache(const Device& device_,
                                                         const std::filesystem::path& directory_,
                                                         std::string_view profile_,
                                                         PipelineBinaryMode mode_)
    : device{device_}, directory{directory_}, profile{profile_}, mode{mode_} {
    if (mode == PipelineBinaryMode::Persist &&
        (!device.SupportsPipelineBinaries() ||
         device.GetDispatchLoader().vkGetPipelineKeyKHR(*device.GetLogical(), nullptr,
                                                        &global_key) != VK_SUCCESS ||
         !ValidKey(global_key))) {
        LOG_INFO(Render_Vulkan, "[nvn] graphics pipeline binaries unavailable on selected device");
        mode = PipelineBinaryMode::Off;
    }
}

vk::Pipeline GraphicsPipelineBinaryCache::Restore(const VkGraphicsPipelineCreateInfo& ci,
                                                  std::span<BinaryDisk::Binary> binaries) const {
    const auto& dispatch = device.GetDispatchLoader();
    const VkDevice logical = *device.GetLogical();
    const size_t count = binaries.size();
    std::array<VkPipelineBinaryKeyKHR, BinaryDisk::MAX_BINARIES> keys{};
    std::array<VkPipelineBinaryDataKHR, BinaryDisk::MAX_BINARIES> data{};
    std::array<VkPipelineBinaryKHR, BinaryDisk::MAX_BINARIES> handles{};
    const auto used_handles = std::span{handles}.first(count);
    SCOPE_EXIT {
        DestroyBinaryHandles(dispatch, logical, used_handles);
    };
    for (size_t i = 0; i < count; ++i) {
        keys[i] = binaries[i].key;
        data[i] = {binaries[i].data.size(), binaries[i].data.data()};
    }
    const VkPipelineBinaryKeysAndDataKHR pairs{
        .binaryCount = static_cast<u32>(count),
        .pPipelineBinaryKeys = keys.data(),
        .pPipelineBinaryData = data.data(),
    };
    const VkPipelineBinaryCreateInfoKHR create_binaries{
        .sType = VK_STRUCTURE_TYPE_PIPELINE_BINARY_CREATE_INFO_KHR,
        .pKeysAndDataInfo = &pairs,
    };
    if (!CreateBinaryHandles(dispatch, logical, create_binaries, used_handles)) {
        return {};
    }
    const VkPipelineBinaryInfoKHR attach{
        .sType = VK_STRUCTURE_TYPE_PIPELINE_BINARY_INFO_KHR,
        .pNext = ci.pNext,
        .binaryCount = static_cast<u32>(count),
        .pPipelineBinaries = handles.data(),
    };
    VkGraphicsPipelineCreateInfo info = ci;
    info.pNext = &attach;
    return MakePipeline(dispatch, logical, info);
}

void GraphicsPipelineBinaryCache::Export(VkPipeline pipeline, const std::filesystem::path& file,
                                         const VkPipelineBinaryKeyKHR& exact) {
    const auto& dispatch = device.GetDispatchLoader();
    const VkDevice logical = *device.GetLogical();
    const VkPipelineBinaryCreateInfoKHR create_binaries{
        .sType = VK_STRUCTURE_TYPE_PIPELINE_BINARY_CREATE_INFO_KHR,
        .pipeline = pipeline,
    };
    VkPipelineBinaryHandlesInfoKHR query{
        .sType = VK_STRUCTURE_TYPE_PIPELINE_BINARY_HANDLES_INFO_KHR,
    };
    if (dispatch.vkCreatePipelineBinariesKHR(logical, &create_binaries, nullptr, &query) !=
            VK_SUCCESS ||
        query.pipelineBinaryCount == 0 || query.pipelineBinaryCount > BinaryDisk::MAX_BINARIES) {
        ++capture_failed;
        return;
    }
    std::array<VkPipelineBinaryKHR, BinaryDisk::MAX_BINARIES> handles{};
    const auto used_handles = std::span{handles}.first(query.pipelineBinaryCount);
    SCOPE_EXIT {
        DestroyBinaryHandles(dispatch, logical, used_handles);
    };
    if (!CreateBinaryHandles(dispatch, logical, create_binaries, used_handles)) {
        ++capture_failed;
        return;
    }
    std::vector<BinaryDisk::Binary> binaries(used_handles.size());
    size_t remaining = BinaryDisk::MAX_ENTRY_SIZE;
    for (size_t i = 0; i < used_handles.size(); ++i) {
        const VkPipelineBinaryDataInfoKHR info{
            .sType = VK_STRUCTURE_TYPE_PIPELINE_BINARY_DATA_INFO_KHR,
            .pipelineBinary = used_handles[i],
        };
        auto& binary = binaries[i];
        size_t size{};
        if (dispatch.vkGetPipelineBinaryDataKHR(logical, &info, &binary.key, &size, nullptr) !=
                VK_SUCCESS ||
            size == 0 || size > remaining) {
            ++capture_failed;
            return;
        }
        binary.data.resize(size);
        if (dispatch.vkGetPipelineBinaryDataKHR(logical, &info, &binary.key, &size,
                                                binary.data.data()) != VK_SUCCESS ||
            size == 0 || size > binary.data.size() || !ValidKey(binary.key)) {
            ++capture_failed;
            return;
        }
        binary.data.resize(size);
        remaining -= size;
    }
    const auto bytes = BinaryDisk::Encode(profile, global_key, exact, binaries);
    if (bytes.empty()) {
        ++capture_failed;
        return;
    }
    std::scoped_lock lock{binary_file_write_mutex};
    const auto status = ReadBinaryFile(file, profile, global_key, exact, binaries);
    if (status == BinaryDisk::Status::Loaded || status == BinaryDisk::Status::Collision) {
        return;
    }
    if (Disk::WriteFileAtomic(file, bytes)) {
        ++captured;
        capture_bytes += bytes.size();
    } else {
        ++capture_failed;
    }
}

GraphicsPipelineBinaryCache::Pipeline GraphicsPipelineBinaryCache::Create(
    const VkGraphicsPipelineCreateInfo& ci, VkPipelineCache ordinary_cache, bool allow_capture) {
    const auto create_ordinary = [&] {
        const auto start = Clock::now();
        ++ordinary;
        ordinary_uncached += ordinary_cache == VK_NULL_HANDLE;
        SCOPE_EXIT {
            ordinary_ns += ElapsedNs(start);
        };
        return Pipeline{device.GetLogical().CreateGraphicsPipeline(ci, ordinary_cache)};
    };
    if (mode == PipelineBinaryMode::Off) {
        return {device.GetLogical().CreateGraphicsPipeline(ci, ordinary_cache)};
    }
    if (mode == PipelineBinaryMode::Uncached) {
        ordinary_cache = VK_NULL_HANDLE;
        return create_ordinary();
    }

    const auto& dispatch = device.GetDispatchLoader();
    const VkDevice logical = *device.GetLogical();
    // Use the same flags2 chain for the key query and restored pipeline. Capture differs only
    // by CAPTURE_DATA, which VkPipelineBinaryInfoKHR excludes when matching the create info.
    VkPipelineCreateFlags2CreateInfoKHR flags{
        .sType = VK_STRUCTURE_TYPE_PIPELINE_CREATE_FLAGS_2_CREATE_INFO_KHR,
        .pNext = ci.pNext,
        .flags = ci.flags,
    };
    VkGraphicsPipelineCreateInfo binary_info = ci;
    binary_info.pNext = &flags;
    binary_info.flags = 0;
    const VkPipelineCreateInfoKHR query{
        .sType = VK_STRUCTURE_TYPE_PIPELINE_CREATE_INFO_KHR,
        .pNext = &binary_info,
    };
    VkPipelineBinaryKeyKHR exact{.sType = VK_STRUCTURE_TYPE_PIPELINE_BINARY_KEY_KHR};
    const auto restore_start = Clock::now();
    if (dispatch.vkGetPipelineKeyKHR(logical, &query, &exact) != VK_SUCCESS || !ValidKey(exact)) {
        ++restore_failed;
        return create_ordinary();
    }
    const size_t slot =
        Common::CityHash64(reinterpret_cast<const char*>(exact.key), exact.keySize) % BINARY_SLOTS;
    const auto file = directory / fmt::format("{}{:03x}{}", VideoCommon::NVN_BINARY_CACHE_PREFIX,
                                              slot, VideoCommon::NVN_BINARY_CACHE_SUFFIX);
    std::vector<BinaryDisk::Binary> binaries;
    const auto status = ReadBinaryFile(file, profile, global_key, exact, binaries);
    switch (status) {
    case BinaryDisk::Status::Loaded:
        if (auto pipeline = Restore(binary_info, binaries)) {
            ++restored;
            restore_ns += ElapsedNs(restore_start);
            return {std::move(pipeline), true};
        }
        ++restore_failed;
        if (allow_capture) {
            DiscardBinaryFile(file, profile, global_key, exact, status, binaries);
        }
        return create_ordinary();
    case BinaryDisk::Status::Missing:
        ++missed;
        break;
    case BinaryDisk::Status::Incompatible:
    case BinaryDisk::Status::Invalid:
        ++rejected;
        if (allow_capture) {
            DiscardBinaryFile(file, profile, global_key, exact, status, {});
        }
        return create_ordinary();
    case BinaryDisk::Status::Collision:
        ++collisions;
        return create_ordinary();
    }

    if (!allow_capture) {
        return create_ordinary();
    }
    flags.flags |= VK_PIPELINE_CREATE_2_CAPTURE_DATA_BIT_KHR;
    const auto capture_start = Clock::now();
    auto pipeline = MakePipeline(dispatch, logical, binary_info);
    capture_ns += ElapsedNs(capture_start);
    if (!pipeline) {
        ++capture_failed;
        return create_ordinary();
    }
    const auto export_start = Clock::now();
    {
        const VkReleaseCapturedPipelineDataInfoKHR release{
            .sType = VK_STRUCTURE_TYPE_RELEASE_CAPTURED_PIPELINE_DATA_INFO_KHR,
            .pipeline = *pipeline,
        };
        SCOPE_EXIT {
            if (dispatch.vkReleaseCapturedPipelineDataKHR(logical, &release, nullptr) !=
                VK_SUCCESS) {
                ++capture_failed;
            }
        };
        Export(*pipeline, file, exact);
    }
    export_ns += ElapsedNs(export_start);
    return {std::move(pipeline)};
}

void GraphicsPipelineBinaryCache::LogCounts() const {
    const auto milliseconds = [](u64 nanoseconds) {
        return static_cast<double>(nanoseconds) / 1'000'000.0;
    };
    if (mode == PipelineBinaryMode::Persist) {
        LOG_INFO(Render_Vulkan,
                 "[nvn] graphics pipeline binaries: {} restored ({:.3f} ms), {} missing, "
                 "{} incompatible/invalid, {} slot collisions, {} restore errors, {} saved "
                 "({} bytes, {:.3f} ms capture create, {:.3f} ms export), {} capture errors",
                 restored.load(), milliseconds(restore_ns.load()), missed.load(), rejected.load(),
                 collisions.load(), restore_failed.load(), captured.load(), capture_bytes.load(),
                 milliseconds(capture_ns.load()), milliseconds(export_ns.load()),
                 capture_failed.load());
    }
    if (mode != PipelineBinaryMode::Off) {
        LOG_INFO(Render_Vulkan,
                 "[nvn] ordinary graphics preload: {} calls ({} with null VkPipelineCache, "
                 "{:.3f} ms)",
                 ordinary.load(), ordinary_uncached.load(), milliseconds(ordinary_ns.load()));
    }
}

GraphicsPipelineBinaryCache::Stats GraphicsPipelineBinaryCache::GetStats() const {
    return {restored.load(),       captured.load(), rejected.load(),
            restore_failed.load(), ordinary.load(), ordinary_uncached.load()};
}

} // namespace Vulkan::Nvn
