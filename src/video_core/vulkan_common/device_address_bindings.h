// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <atomic>
#include <mutex>
#include <string_view>
#include <unordered_map>
#include <vector>

#include "common/common_types.h"

namespace Vulkan {

enum class PipelineAddressKind { Unknown, Graphics, Compute, OptimizedGraphics, Material };

/// GPU virtual address history from the driver. All input handles are opaque identifiers.
class DeviceAddressBindings {
public:
    struct Object {
        u32 type{};
        u64 handle{};
        bool operator==(const Object&) const = default;
    };

    struct PipelineIdentity {
        PipelineAddressKind kind{};
        u64 key{};
    };

    struct Binding {
        Object object;
        u64 first{};
        u64 last{}; ///< Inclusive.
        PipelineIdentity pipeline;
        std::array<char, 48> label{};
        bool internal{};
        bool api_destroyed{};
    };

    struct Lookup {
        u64 first{};
        u64 last{};
        bool precision_valid{};
        std::array<Binding, 16> active{};
        std::array<Binding, 16> retired{};
        size_t active_matches{};
        size_t retired_matches{};
        u64 active_ranges{};
        u64 reports{};
        u64 unmatched_unbinds{};
        u64 dropped{};
        u64 retired_overwritten{};
    };

    explicit DeviceAddressBindings(size_t active_limit = 32768, size_t history_limit = 2048);

    void Bind(Object object, u64 address, u64 size, bool internal, std::string_view label);
    void Unbind(Object object, u64 address, u64 size);
    void RegisterPipeline(Object object, PipelineIdentity identity);
    void RetirePipeline(Object object) noexcept;
    void Drop(u64 count = 1) noexcept;
    [[nodiscard]] Lookup Find(u64 address, u64 precision) const;

private:
    struct ObjectHash {
        size_t operator()(Object object) const noexcept;
    };

    void Retire(Binding binding);

    mutable std::mutex mutex;
    const size_t active_limit;
    std::unordered_multimap<Object, Binding, ObjectHash> active;
    std::unordered_map<Object, PipelineIdentity, ObjectHash> pipelines;
    std::vector<Binding> retired;
    u64 retired_count{};
    u64 reports{};
    u64 unmatched_unbinds{};
    std::atomic<u64> dropped{};
};

} // namespace Vulkan
