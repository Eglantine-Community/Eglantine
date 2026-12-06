// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <bit>
#include <limits>

#include "video_core/vulkan_common/device_address_bindings.h"

namespace Vulkan {
namespace {

u64 LastAddress(u64 address, u64 size) noexcept {
    return address + (std::min)(size - 1, (std::numeric_limits<u64>::max)() - address);
}

} // namespace

size_t DeviceAddressBindings::ObjectHash::operator()(Object object) const noexcept {
    return static_cast<size_t>(object.handle ^ (0x9e3779b97f4a7c15ULL * object.type));
}

DeviceAddressBindings::DeviceAddressBindings(size_t active_limit_, size_t history_limit)
    : active_limit{active_limit_}, retired(history_limit) {
    active.reserve(active_limit);
    pipelines.reserve(active_limit);
}

void DeviceAddressBindings::Drop(u64 count) noexcept {
    dropped.fetch_add(count, std::memory_order_relaxed);
}

void DeviceAddressBindings::Bind(Object object, u64 address, u64 size, bool internal,
                                 std::string_view label) {
    std::scoped_lock lock{mutex};
    ++reports;
    if (size == 0) {
        Drop();
        return;
    }
    const u64 last = LastAddress(address, size);
    const auto [begin, end] = active.equal_range(object);
    for (auto it = begin; it != end; ++it) {
        if (it->second.first == address && it->second.last == last) {
            return;
        }
    }
    if (active.size() >= active_limit) {
        Drop();
        return;
    }
    Binding binding{
        .object = object, .first = address, .last = last, .pipeline = {}, .internal = internal};
    if (const auto it = pipelines.find(object); it != pipelines.end()) {
        binding.pipeline = it->second;
    }
    std::ranges::copy(label.substr(0, binding.label.size() - 1), binding.label.begin());
    active.emplace(object, binding);
}

void DeviceAddressBindings::Retire(Binding binding) {
    if (!retired.empty()) {
        retired[retired_count % retired.size()] = binding;
    }
    ++retired_count;
}

void DeviceAddressBindings::Unbind(Object object, u64 address, u64 size) {
    std::scoped_lock lock{mutex};
    ++reports;
    if (size == 0) {
        Drop();
        return;
    }
    const u64 last = LastAddress(address, size);
    auto [it, end] = active.equal_range(object);
    bool matched = false;
    while (it != end) {
        auto entry = it++;
        auto& binding = entry->second;
        if (binding.last < address || binding.first > last) {
            continue;
        }
        matched = true;
        Binding released = binding;
        released.first = (std::max)(binding.first, address);
        released.last = (std::min)(binding.last, last);
        Retire(released);
        if (binding.first < address && binding.last > last) {
            Binding remaining = binding;
            remaining.first = last + 1;
            binding.last = address - 1;
            if (active.size() < active_limit) {
                active.emplace(object, remaining);
            } else {
                Drop();
            }
        } else if (binding.first < address) {
            binding.last = address - 1;
        } else if (binding.last > last) {
            binding.first = last + 1;
        } else {
            active.erase(entry);
        }
    }
    unmatched_unbinds += !matched;
}

void DeviceAddressBindings::RegisterPipeline(Object object, PipelineIdentity identity) {
    std::scoped_lock lock{mutex};
    if (pipelines.size() < active_limit || pipelines.contains(object)) {
        pipelines.insert_or_assign(object, identity);
    } else {
        Drop();
    }
    const auto [begin, end] = active.equal_range(object);
    for (auto it = begin; it != end; ++it) {
        it->second.pipeline = identity;
    }
}

void DeviceAddressBindings::RetirePipeline(Object object) noexcept {
    std::scoped_lock lock{mutex};
    const auto [begin, end] = active.equal_range(object);
    for (auto it = begin; it != end; ++it) {
        Binding released = it->second;
        released.api_destroyed = true;
        Retire(released);
    }
    active.erase(begin, end);
    pipelines.erase(object);
}

DeviceAddressBindings::Lookup DeviceAddressBindings::Find(u64 address, u64 precision) const {
    std::scoped_lock lock{mutex};
    Lookup out;
    out.precision_valid = std::has_single_bit(precision);
    const u64 mask = out.precision_valid ? precision - 1 : 0;
    out.first = address & ~mask;
    out.last = address | mask;
    out.active_ranges = active.size();
    out.reports = reports;
    out.unmatched_unbinds = unmatched_unbinds;
    out.dropped = dropped.load(std::memory_order_relaxed);
    const auto collect = [&](const Binding& binding, auto& matches, size_t& count) {
        if (binding.first <= out.last && out.first <= binding.last) {
            if (count < matches.size()) {
                matches[count] = binding;
            }
            ++count;
        }
    };
    for (const auto& [object, binding] : active) {
        collect(binding, out.active, out.active_matches);
    }
    const u64 history = (std::min)(retired_count, static_cast<u64>(retired.size()));
    for (u64 i = 0; i < history; ++i) {
        collect(retired[(retired_count - 1 - i) % retired.size()], out.retired,
                out.retired_matches);
    }
    out.retired_overwritten = retired_count - history;
    return out;
}

} // namespace Vulkan
