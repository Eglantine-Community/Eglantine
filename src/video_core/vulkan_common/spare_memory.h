// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <chrono>
#include <list>
#include <optional>
#include <vector>

#include "common/common_types.h"
#include "video_core/vulkan_common/vulkan.h"

namespace Vulkan {

class SpareMemory {
public:
    using Clock = std::chrono::steady_clock;

    static constexpr u64 SMALLEST = u64{1} << 20;
    static constexpr u64 LOCAL_LIMIT = u64{512} << 20;
    static constexpr u64 HOST_LIMIT = u64{128} << 20;
    static constexpr std::chrono::seconds MAX_IDLE{4};

    struct Kind {
        VkDevice device{};
        u32 type{};
        VkMemoryAllocateFlags flags{};
        bool operator==(const Kind&) const = default;
    };

    struct Block {
        Kind kind;
        VkDeviceMemory memory{};
        u64 size{};
        bool host{};
        Clock::time_point since{};
    };

    [[nodiscard]] static constexpr u64 Limit(u64 heap_size, bool host) {
        return (std::min)(heap_size / 16, host ? HOST_LIMIT : LOCAL_LIMIT);
    }

    [[nodiscard]] std::optional<Block> Take(const Kind& kind, u64 size) {
        auto best = blocks.end();
        for (auto it = blocks.begin(); it != blocks.end(); ++it) {
            if (it->kind == kind && it->size >= size && it->size - size <= size / 8 &&
                (best == blocks.end() || it->size <= best->size)) {
                best = it;
            }
        }
        if (best == blocks.end()) {
            return std::nullopt;
        }
        const Block block = *best;
        Bytes(block.host) -= block.size;
        blocks.erase(best);
        return block;
    }

    void Put(const Block& block, u64 limit, std::vector<Block>& released) {
        if (block.size < SMALLEST || block.size > limit / 2) {
            released.push_back(block);
            return;
        }
        blocks.push_back(block);
        Bytes(block.host) += block.size;
        ReleaseIf(released, [&](const Block& oldest) {
            return oldest.host == block.host && Bytes(block.host) > limit;
        });
    }

    void Expire(Clock::time_point now, std::vector<Block>& released) {
        ReleaseIf(released, [&](const Block& block) { return now - block.since >= MAX_IDLE; });
    }

    void ReleaseLocal(VkDevice device, std::vector<Block>& released) {
        ReleaseIf(released, [&](const Block& block) {
            return block.kind.device == device && !block.host;
        });
    }

    void ReleaseAll(VkDevice device, std::vector<Block>& released) {
        ReleaseIf(released, [&](const Block& block) { return block.kind.device == device; });
    }

    [[nodiscard]] bool Empty() const {
        return blocks.empty();
    }

    [[nodiscard]] u64 HeldBytes(bool host) const {
        return host ? host_bytes : local_bytes;
    }

private:
    u64& Bytes(bool host) {
        return host ? host_bytes : local_bytes;
    }

    template <typename Predicate>
    void ReleaseIf(std::vector<Block>& released, Predicate&& predicate) {
        for (auto it = blocks.begin(); it != blocks.end();) {
            if (!predicate(*it)) {
                ++it;
                continue;
            }
            Bytes(it->host) -= it->size;
            released.push_back(*it);
            it = blocks.erase(it);
        }
    }

    std::list<Block> blocks;
    u64 local_bytes{};
    u64 host_bytes{};
};

}
