// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <cstring>
#include <map>
#include <numeric>
#include <optional>
#include <unordered_set>
#include <utility>
#include <vector>

#include <fmt/format.h>

#include "common/logging.h"
#include "common/scope_exit.h"
#include "video_core/nvn/gpu_contents.h"
#include "video_core/renderer_vulkan/nvn/nvn_draw.h"
#include "video_core/renderer_vulkan/nvn/nvn_draw_resources.h"
#include "video_core/renderer_vulkan/nvn/nvn_impl.h"
#include "video_core/renderer_vulkan/nvn/nvn_upload.h"
#include "video_core/texture_cache/decode_bc.h"

namespace Vulkan::Nvn {

namespace {

struct ImageRegions {
    std::vector<VkBufferImageCopy> regions;
    u64 size{};
};

u32 Mip(u32 size, u32 level) {
    return (std::max)(size >> level, 1u);
}

BlockInfo HostColorBlock(const Storage& s, const HostFormat& host) {
    if (host.bc_standin) {
        return {BcStandinBlockBytes(host), 4, 4};
    }
    if (!host.needs_transcode) {
        return FormatBlockInfo(s.desc.format);
    }
    if (VideoCore::Surface::IsPixelFormatASTC(host.pixel_format)) {
        return {4, 1, 1};
    }
    return {VideoCommon::ConvertedBytesPerBlock(host.pixel_format), 1, 1};
}

std::optional<ImageRegions> RegionsOf(const Storage& s, const HostFormat& host) {
    ImageRegions out;
    const auto append = [&](VkImageAspectFlags aspect, const BlockInfo& block) {
        const u64 alignment = std::lcm(u64{16}, u64{block.bytes});
        for (u32 level = 0; level < s.levels; ++level) {
            const u32 width = Mip(s.extent.width, level);
            const u32 height = Mip(s.extent.height, level);
            const u32 depth = s.type == VK_IMAGE_TYPE_3D ? Mip(s.extent.depth, level) : 1u;
            out.size = (out.size + alignment - 1) / alignment * alignment;
            out.regions.push_back({
                .bufferOffset = out.size,
                .bufferRowLength = 0,
                .bufferImageHeight = 0,
                .imageSubresource{
                    .aspectMask = aspect,
                    .mipLevel = level,
                    .baseArrayLayer = 0,
                    .layerCount = s.layers,
                },
                .imageOffset = {0, 0, 0},
                .imageExtent = {width, height, depth},
            });
            out.size += u64{(width + block.width - 1) / block.width} *
                        ((height + block.height - 1) / block.height) * depth * s.layers *
                        block.bytes;
        }
    };
    if (host.depth) {
        const bool half =
            host.format == VK_FORMAT_D16_UNORM || host.format == VK_FORMAT_D16_UNORM_S8_UINT;
        append(VK_IMAGE_ASPECT_DEPTH_BIT, {half ? 2u : 4u, 1, 1});
    }
    if (host.stencil) {
        append(VK_IMAGE_ASPECT_STENCIL_BIT, {1, 1, 1});
    }
    if (!host.depth && !host.stencil) {
        const BlockInfo block = HostColorBlock(s, host);
        if (block.bytes == 0) {
            return std::nullopt;
        }
        append(VK_IMAGE_ASPECT_COLOR_BIT, block);
    }
    return out;
}

void ImageBarrier(vk::CommandBuffer cmd, const Storage& s, VkImageLayout from, VkImageLayout to) {
    const VkImageMemoryBarrier barrier{
        .sType = VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER,
        .pNext = nullptr,
        .srcAccessMask = VK_ACCESS_MEMORY_READ_BIT | VK_ACCESS_MEMORY_WRITE_BIT,
        .dstAccessMask = VK_ACCESS_MEMORY_READ_BIT | VK_ACCESS_MEMORY_WRITE_BIT,
        .oldLayout = from,
        .newLayout = to,
        .srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED,
        .dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED,
        .image = *s.image,
        .subresourceRange{
            .aspectMask = s.aspect,
            .baseMipLevel = 0,
            .levelCount = VK_REMAINING_MIP_LEVELS,
            .baseArrayLayer = 0,
            .layerCount = VK_REMAINING_ARRAY_LAYERS,
        },
    };
    cmd.PipelineBarrier(VK_PIPELINE_STAGE_ALL_COMMANDS_BIT, VK_PIPELINE_STAGE_ALL_COMMANDS_BIT, 0,
                        {}, {}, barrier);
}

void MemoryBarrier(vk::CommandBuffer cmd, VkPipelineStageFlags src_stage, VkAccessFlags src_access,
                   VkPipelineStageFlags dst_stage, VkAccessFlags dst_access) {
    const VkMemoryBarrier barrier{
        .sType = VK_STRUCTURE_TYPE_MEMORY_BARRIER,
        .pNext = nullptr,
        .srcAccessMask = src_access,
        .dstAccessMask = dst_access,
    };
    cmd.PipelineBarrier(src_stage, dst_stage, 0, barrier, {}, {});
}

using ChangedRanges = std::vector<std::pair<u64, u64>>;

bool Overlaps(const ChangedRanges& ranges, u64 begin, u64 end) {
    return std::ranges::any_of(
        ranges, [&](const auto& range) { return range.first < end && begin < range.second; });
}

}

void Context::Impl::CaptureVirtualMappingsNow(std::vector<VC::VirtualPoolMapping>& out) const {
    for (const auto& [serial, pool] : pools) {
        if (!pool->IsVirtual()) {
            continue;
        }
        for (const auto& [offset, run] : pool->virtual_runs) {
            const auto physical = pools.find(run.physical_serial);
            if (physical == pools.end() || physical->second->IsVirtual()) {
                continue;
            }
            out.push_back({serial, {offset, run.physical_serial, run.physical_offset, run.size}});
        }
    }
    std::ranges::sort(out, [](const auto& a, const auto& b) {
        return std::pair{a.pool_serial, a.mapping.virtual_offset} <
               std::pair{b.pool_serial, b.mapping.virtual_offset};
    });
}

bool Context::Impl::CaptureGpuContentsNow(const VC::GpuContentEmit& emit,
                                          VC::GpuContentStats& content_stats) {
    FlushSubmitBatch();
    VC::GuestMemory* const memory = guest.load(std::memory_order_acquire);
    std::map<u64, ChangedRanges> changed;
    std::vector<Pool*> gpu_pools;
    for (const auto& [serial, pool] : pools) {
        if ((pool->flags & PoolFlag::CpuNoAccess) != 0 &&
            !pool->pending.load(std::memory_order_acquire) && !pool->upload_pending &&
            pool->backing == Pool::Backing::DeviceLocal && pool->buffer) {
            gpu_pools.push_back(pool.get());
        }
    }
    std::ranges::sort(gpu_pools, {}, &Pool::serial);
    vk::Buffer download;
    std::vector<u8> guest_copy;
    for (Pool* const pool : gpu_pools) {
        ++content_stats.pools;
        content_stats.pool_bytes += pool->size;
        for (u64 offset = 0; offset < pool->size; offset += VC::GPU_CONTENT_POOL_RANGE) {
            const u64 size = (std::min)(VC::GPU_CONTENT_POOL_RANGE, pool->size - offset);
            if (!download) {
                download =
                    CreateHostBuffer(VC::GPU_CONTENT_POOL_RANGE, VK_BUFFER_USAGE_TRANSFER_DST_BIT,
                                     MemoryUsage::Download);
            }
            ImmediateSubmit([&](vk::CommandBuffer cmd) {
                MemoryBarrier(cmd, VK_PIPELINE_STAGE_ALL_COMMANDS_BIT, VK_ACCESS_MEMORY_WRITE_BIT,
                              VK_PIPELINE_STAGE_TRANSFER_BIT, VK_ACCESS_TRANSFER_READ_BIT);
                cmd.CopyBuffer(pool->Handle(), *download,
                               VkBufferCopy{.srcOffset = offset, .dstOffset = 0, .size = size});
                MemoryBarrier(cmd, VK_PIPELINE_STAGE_TRANSFER_BIT, VK_ACCESS_TRANSFER_WRITE_BIT,
                              VK_PIPELINE_STAGE_HOST_BIT, VK_ACCESS_HOST_READ_BIT);
            });
            download.Invalidate();
            const std::span<const u8> gpu = download.Mapped().first(static_cast<size_t>(size));
            std::span<const u8> guest_bytes;
            if (const u8* const pointer = GuestPointer(pool->address + offset, size)) {
                guest_bytes = {pointer, static_cast<size_t>(size)};
            } else {
                guest_copy.resize(static_cast<size_t>(size));
                if (memory != nullptr &&
                    memory->Read(pool->address + offset, guest_copy.data(), guest_copy.size())) {
                    guest_bytes = guest_copy;
                }
            }
            const std::vector<u8> payload = VC::EncodeChangedPages(gpu, guest_bytes);
            if (payload.empty()) {
                continue;
            }
            std::vector<VC::GpuContentRun> runs;
            if (!VC::DecodeChangedPages(payload, size, runs)) {
                return false;
            }
            for (const VC::GpuContentRun& run : runs) {
                changed[pool->serial].emplace_back(offset + run.offset,
                                                   offset + run.offset + run.bytes.size());
                content_stats.pool_bytes_changed += run.bytes.size();
            }
            if (!emit({.kind = VC::GpuContentKind::PoolPages,
                       .serial = pool->serial,
                       .offset = offset,
                       .range = size},
                      payload)) {
                return false;
            }
        }
    }
    download = {};

    std::map<Storage*, u64> storages;
    for (const auto& [serial, texture] : textures) {
        Storage* const s = texture->storage.get();
        if (s == nullptr) {
            continue;
        }
        const auto [it, inserted] = storages.emplace(s, serial);
        if (!inserted) {
            it->second = (std::min)(it->second, serial);
        }
    }
    for (const auto& [pool_serial, index] : storage_index) {
        for (const auto& [offset, s] : index.spans) {
            if (s->image && s->origin == StorageOrigin::Gpu && !storages.contains(s)) {
                ++content_stats.skipped_unreferenced;
            }
        }
    }
    std::vector<std::pair<Storage*, u64>> ordered;
    for (const auto& [s, serial] : storages) {
        const auto pool_it = pools.find(s->pool_serial);
        if (!s->image || !s->contents_valid || s->force_upload || pool_it == pools.end() ||
            s->current_layout == VK_IMAGE_LAYOUT_UNDEFINED) {
            continue;
        }
        if (s->origin != StorageOrigin::Gpu) {
            const auto ranges = changed.find(s->pool_serial);
            if (s->origin == StorageOrigin::None || ranges == changed.end() ||
                !Overlaps(ranges->second, s->pool_offset, s->pool_offset + s->layout.size)) {
                continue;
            }
        }
        if (s->sparse) {
            ++content_stats.skipped_sparse;
            continue;
        }
        if (s->samples != VK_SAMPLE_COUNT_1_BIT) {
            ++content_stats.skipped_multisampled;
            continue;
        }
        ordered.emplace_back(s, serial);
    }
    std::ranges::sort(ordered, [](const auto& a, const auto& b) {
        return std::pair{a.first->gpu_write_gen, a.second} <
               std::pair{b.first->gpu_write_gen, b.second};
    });
    for (const auto& [s, serial] : ordered) {
        if (Rescale::NativeIsStale(s->scale_state) && !DownscaleNow(*s)) {
            return false;
        }
        const std::optional<ImageRegions> regions = RegionsOf(*s, s->host);
        if (!regions || regions->size > VC::MAX_GPU_CONTENT_BYTES) {
            ++content_stats.skipped_large;
            continue;
        }
        vk::Buffer image_download = CreateHostBuffer(
            regions->size, VK_BUFFER_USAGE_TRANSFER_DST_BIT, MemoryUsage::Download);
        std::ranges::fill(image_download.Mapped(), u8{0});
        image_download.Flush();
        ImmediateSubmit([&](vk::CommandBuffer cmd) {
            ImageBarrier(cmd, *s, s->current_layout, VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL);
            cmd.CopyImageToBuffer(*s->image, VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL, *image_download,
                                  regions->regions);
            ImageBarrier(cmd, *s, VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL, s->current_layout);
            MemoryBarrier(cmd, VK_PIPELINE_STAGE_TRANSFER_BIT, VK_ACCESS_TRANSFER_WRITE_BIT,
                          VK_PIPELINE_STAGE_HOST_BIT, VK_ACCESS_HOST_READ_BIT);
        });
        image_download.Invalidate();
        if (!emit({.kind = VC::GpuContentKind::TextureImage,
                   .host_format = static_cast<u32>(s->host.format),
                   .serial = serial,
                   .offset = s->pool_offset,
                   .range = s->layout.size,
                   .gpu_written = s->origin == StorageOrigin::Gpu ? 1u : 0u,
                   .standin_class = static_cast<u32>(s->standin_class)},
                  image_download.Mapped().first(static_cast<size_t>(regions->size)))) {
            return false;
        }
        ++content_stats.textures;
        content_stats.texture_bytes += regions->size;
    }
    return true;
}

VC::GpuContentRestore Context::Impl::RestorePoolPagesNow(const VC::GpuContentHeader& header,
                                                         std::span<const u8> bytes,
                                                         std::string& reason) {
    const auto it = pools.find(header.serial);
    std::vector<VC::GpuContentRun> runs;
    if (it == pools.end() || (it->second->flags & PoolFlag::CpuNoAccess) == 0 ||
        header.offset > it->second->size || header.range > it->second->size - header.offset ||
        !VC::DecodeChangedPages(bytes, header.range, runs)) {
        reason = fmt::format("pool {:#x} does not match its saved GPU contents", header.serial);
        return VC::GpuContentRestore::Failed;
    }
    Pool& pool = *it->second;
    EnsureBacking(pool);
    if (pool.backing != Pool::Backing::DeviceLocal || !pool.buffer) {
        reason = fmt::format("pool {:#x} has no device memory", header.serial);
        return VC::GpuContentRestore::Failed;
    }
    u64 total = 0;
    for (const VC::GpuContentRun& run : runs) {
        total += run.bytes.size();
    }
    vk::Buffer staging =
        CreateHostBuffer(total, VK_BUFFER_USAGE_TRANSFER_SRC_BIT, MemoryUsage::Upload);
    std::vector<VkBufferCopy> copies;
    copies.reserve(runs.size());
    u64 used = 0;
    for (const VC::GpuContentRun& run : runs) {
        std::memcpy(staging.Mapped().data() + used, run.bytes.data(), run.bytes.size());
        copies.push_back(
            {.srcOffset = used, .dstOffset = header.offset + run.offset, .size = run.bytes.size()});
        used += run.bytes.size();
    }
    staging.Flush();
    ImmediateSubmit([&](vk::CommandBuffer cmd) {
        MemoryBarrier(cmd, VK_PIPELINE_STAGE_ALL_COMMANDS_BIT, VK_ACCESS_MEMORY_WRITE_BIT,
                      VK_PIPELINE_STAGE_TRANSFER_BIT, VK_ACCESS_TRANSFER_WRITE_BIT);
        cmd.CopyBuffer(*staging, pool.Handle(), copies);
        MemoryBarrier(cmd, VK_PIPELINE_STAGE_TRANSFER_BIT, VK_ACCESS_TRANSFER_WRITE_BIT,
                      VK_PIPELINE_STAGE_ALL_COMMANDS_BIT,
                      VK_ACCESS_MEMORY_READ_BIT | VK_ACCESS_MEMORY_WRITE_BIT);
    });
    return VC::GpuContentRestore::Restored;
}

VC::GpuContentRestore Context::Impl::RestoreTextureImageNow(const VC::GpuContentHeader& header,
                                                            std::span<const u8> bytes,
                                                            std::string& reason) {
    const auto it = textures.find(header.serial);
    if (it == textures.end() || !it->second->storage) {
        reason = fmt::format("texture {:#x} has no storage", header.serial);
        return VC::GpuContentRestore::Failed;
    }
    Storage& s = *it->second->storage;
    const VkFormat format = static_cast<VkFormat>(header.host_format);
    if (s.sparse || s.samples != VK_SAMPLE_COUNT_1_BIT || s.pool_offset != header.offset ||
        s.layout.size != header.range) {
        reason = fmt::format("texture {:#x} is laid out differently now", header.serial);
        return VC::GpuContentRestore::Skipped;
    }
    std::optional<AstcStandin> new_standin;
    HostFormat host = s.host;
    if (host.format != format && s.smart_standin && !s.image) {
        for (const AstcStandin standin : {AstcStandin::Bc1, AstcStandin::Bc3, AstcStandin::Bc7,
                                          AstcStandin::Bc4, AstcStandin::Bc5}) {
            if (const HostFormat candidate = ToBcStandin(s.host, standin);
                candidate.format == format) {
                new_standin = standin;
                host = candidate;
                break;
            }
        }
    }
    const std::optional<ImageRegions> regions = RegionsOf(s, host);
    if (host.format != format || !regions || regions->size != bytes.size()) {
        reason = fmt::format("texture {:#x} uses host format {} now, {} in the save", header.serial,
                             static_cast<u32>(s.host.format), header.host_format);
        return VC::GpuContentRestore::Skipped;
    }
    if (new_standin) {
        SetStandin(s, *new_standin);
    }
    const StorageOrigin previous_origin =
        std::exchange(s.origin, header.gpu_written != 0 ? StorageOrigin::Gpu : StorageOrigin::Cpu);
    if (!EnsureImage(s)) {
        s.origin = previous_origin;
        reason = fmt::format("texture {:#x} has no image", header.serial);
        return VC::GpuContentRestore::Failed;
    }
    s.standin_class = static_cast<Tegra::Texture::ASTC::Channels>(header.standin_class);
    vk::Buffer staging =
        CreateHostBuffer(bytes.size(), VK_BUFFER_USAGE_TRANSFER_SRC_BIT, MemoryUsage::Upload);
    std::memcpy(staging.Mapped().data(), bytes.data(), bytes.size());
    staging.Flush();
    ImmediateSubmit([&](vk::CommandBuffer cmd) {
        ImageBarrier(cmd, s, VK_IMAGE_LAYOUT_UNDEFINED, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL);
        cmd.CopyBufferToImage(*staging, *s.image, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL,
                              regions->regions);
        ImageBarrier(cmd, s, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL, VK_IMAGE_LAYOUT_GENERAL);
    });
    s.current_layout = VK_IMAGE_LAYOUT_GENERAL;
    s.contents_valid = true;
    s.force_upload = false;
    s.force_check = false;
    s.watch_valid = false;
    NoteBindlessLayoutDirty(s);
    NoteBindlessStorageChanged(s);
    if (header.gpu_written != 0) {
        ArmGpuTakeover(s);
        s.gpu_write_gen = s.sync_gen = ++write_clock;
        if (const auto index = storage_index.find(s.pool_serial); index != storage_index.end()) {
            s.pool_gen_seen = ++index->second.write_gen;
        }
        if (s.scaled) {
            s.scale_state = Rescale::AfterNativeWrite();
        }
    }
    return VC::GpuContentRestore::Restored;
}

bool Context::RunSaveStateJob(std::function<bool()> run) {
    auto job = std::make_shared<SaveStateJob>();
    job->run = std::move(run);
    std::future<void> done = job->done.get_future();
    impl->Enqueue(CmdSaveStateJob{job}, nullptr);
    while (done.wait_for(std::chrono::milliseconds(20)) != std::future_status::ready) {
        bool stopping = false;
        {
            std::scoped_lock lock{impl->state_mutex};
            stopping = impl->stopping;
        }
        if (stopping || impl->device_lost.load(std::memory_order_acquire)) {
            u32 expected = SaveStateJob::Queued;
            if (job->state.compare_exchange_strong(expected, SaveStateJob::Cancelled)) {
                return false;
            }
        }
    }
    return job->ok;
}

bool Context::CaptureVirtualMappings(std::vector<VC::VirtualPoolMapping>& out) {
    return RunSaveStateJob([&] {
        impl->CaptureVirtualMappingsNow(out);
        return true;
    });
}

bool Context::CaptureGpuContents(const VC::GpuContentEmit& emit, VC::GpuContentStats& stats) {
    return RunSaveStateJob([&] { return impl->CaptureGpuContentsNow(emit, stats); });
}

VC::GpuContentRestore Context::RestoreGpuContents(const VC::GpuContentHeader& header,
                                                  std::span<const u8> bytes, std::string& reason) {
    reason = "the replay could not run the restore";
    VC::GpuContentRestore outcome = VC::GpuContentRestore::Failed;
    const bool ran = RunSaveStateJob([&] {
        outcome = header.kind == VC::GpuContentKind::PoolPages
                      ? impl->RestorePoolPagesNow(header, bytes, reason)
                      : impl->RestoreTextureImageNow(header, bytes, reason);
        return true;
    });
    return ran ? outcome : VC::GpuContentRestore::Failed;
}
}
