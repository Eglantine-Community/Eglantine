// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <atomic>
#include <filesystem>
#include <span>
#include <string>
#include <string_view>
#include <vector>

#include "video_core/vulkan_common/pipeline_binary_mode.h"
#include "video_core/vulkan_common/vulkan_wrapper.h"

namespace Vulkan {
class Device;
}

namespace Vulkan::Nvn {

namespace BinaryDisk {

inline constexpr size_t MAX_ENTRY_SIZE = 512 * 1024;
inline constexpr size_t MAX_BINARIES = 32;

struct Binary {
    VkPipelineBinaryKeyKHR key{.sType = VK_STRUCTURE_TYPE_PIPELINE_BINARY_KEY_KHR};
    std::vector<u8> data;
};

enum class Status { Missing, Invalid, Incompatible, Collision, Loaded };

std::vector<u8> Encode(std::string_view profile, const VkPipelineBinaryKeyKHR& global,
                       const VkPipelineBinaryKeyKHR& exact, std::span<const Binary> binaries);
Status Decode(std::span<const u8> bytes, std::string_view profile,
              const VkPipelineBinaryKeyKHR& global, const VkPipelineBinaryKeyKHR& exact,
              std::vector<Binary>& binaries);

} // namespace BinaryDisk

class GraphicsPipelineBinaryCache {
public:
    struct Pipeline {
        vk::Pipeline handle;
        bool restored{};
    };

    struct Stats {
        u64 restored{};
        u64 captured{};
        u64 rejected{};
        u64 restore_failed{};
        u64 ordinary{};
        u64 ordinary_uncached{};
    };

    GraphicsPipelineBinaryCache(const Device& device, const std::filesystem::path& directory,
                                std::string_view profile, PipelineBinaryMode mode);
    Pipeline Create(const VkGraphicsPipelineCreateInfo& ci, VkPipelineCache ordinary_cache,
                    bool allow_capture);
    void LogCounts() const;
    Stats GetStats() const;

private:
    vk::Pipeline Restore(const VkGraphicsPipelineCreateInfo& ci,
                         std::span<BinaryDisk::Binary> binaries) const;
    void Export(VkPipeline pipeline, const std::filesystem::path& file,
                const VkPipelineBinaryKeyKHR& exact);

    const Device& device;
    std::filesystem::path directory;
    std::string profile;
    PipelineBinaryMode mode;
    VkPipelineBinaryKeyKHR global_key{.sType = VK_STRUCTURE_TYPE_PIPELINE_BINARY_KEY_KHR};
    std::atomic<u64> restored{};
    std::atomic<u64> missed{};
    std::atomic<u64> rejected{};
    std::atomic<u64> collisions{};
    std::atomic<u64> restore_failed{};
    std::atomic<u64> captured{};
    std::atomic<u64> capture_failed{};
    std::atomic<u64> capture_bytes{};
    std::atomic<u64> restore_ns{};
    std::atomic<u64> capture_ns{};
    std::atomic<u64> export_ns{};
    std::atomic<u64> ordinary{};
    std::atomic<u64> ordinary_uncached{};
    std::atomic<u64> ordinary_ns{};
};

} // namespace Vulkan::Nvn
