// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <utility>

#include "common/logging.h"
#include "video_core/nvn/guest_memory.h"
#include "video_core/renderer_vulkan/nvn/nvn_impl.h"
#include "video_core/renderer_vulkan/nvn/nvn_virtual_input.h"

namespace Vulkan::Nvn {

namespace {
constexpr u64 IDLE_PRESENTS = 600;
constexpr u64 RETRY_PRESENTS = 60;
constexpr u64 LARGEST_TOTAL = u64{1} << 30;
}

void AddAliasPart(std::vector<AliasPart>& parts, const AliasPart& part,
                  std::vector<std::pair<u64, u64>>& gaps) {
    std::vector<AliasPart> added;
    u64 cursor = part.begin;
    const auto add_until = [&](u64 end) {
        if (cursor < end) {
            added.push_back({cursor, end, part.target + (cursor - part.begin), part.owner});
            cursor = end;
        }
    };
    for (const AliasPart& have : parts) {
        if (have.end <= cursor) {
            continue;
        }
        if (have.begin >= part.end) {
            break;
        }
        add_until(have.begin);
        const u64 shared_end = (std::min)(have.end, part.end);
        gaps.emplace_back(cursor, shared_end);
        cursor = shared_end;
    }
    add_until(part.end);
    parts.insert(parts.end(), added.begin(), added.end());
    std::ranges::sort(parts, {}, &AliasPart::begin);
}

VirtualInputWindow PlanVirtualInputWindow(u64 begin, u64 end, u64 pool_size,
                                          std::span<const VirtualInputWindow> live) {
    const auto down = [](u64 value) {
        return value / VIRTUAL_INPUT_ALIGNMENT * VIRTUAL_INPUT_ALIGNMENT;
    };
    const auto up = [&](u64 value) {
        return (std::min)(down(value + VIRTUAL_INPUT_ALIGNMENT - 1), pool_size);
    };
    VirtualInputWindow window{down(begin), up(end)};
    for (bool grown = true; grown;) {
        grown = false;
        for (const VirtualInputWindow& have : live) {
            if (have.begin >= window.end || window.begin >= have.end ||
                (window.begin <= have.begin && have.end <= window.end)) {
                continue;
            }
            const u64 half = (have.end - have.begin) / 2;
            if (window.begin < have.begin) {
                const u64 below = have.begin - (std::min)(half, have.begin);
                window.begin = (std::min)(window.begin, down(below));
            }
            if (window.end > have.end) {
                window.end = (std::max)(window.end, up(have.end + half));
            }
            window.begin = (std::min)(window.begin, have.begin);
            window.end = (std::max)(window.end, have.end);
            grown = true;
        }
    }
    return window;
}

bool VirtualInput::Covers(u64 offset, u64 size) const {
    auto it = std::ranges::upper_bound(covered, offset, {}, &std::pair<u64, u64>::first);
    if (it == covered.begin()) {
        return false;
    }
    --it;
    return offset < it->second && size <= it->second - offset;
}

std::span<const VirtualInput::Piece> VirtualInput::PiecesIn(u64 offset, u64 size) const {
    const auto first = std::ranges::partition_point(
        pieces, [&](const Piece& piece) { return piece.offset + piece.size <= offset; });
    const auto last = std::partition_point(
        first, pieces.end(), [&](const Piece& piece) { return piece.offset < offset + size; });
    return {first, last};
}

void VirtualInput::IndexPieces() {
    for (Source& source : sources) {
        source.pieces.clear();
    }
    for (size_t i = 0; i < pieces.size(); ++i) {
        const auto source = std::ranges::find(sources, pieces[i].pool, &Source::pool);
        if (source != sources.end()) {
            source->pieces.push_back(static_cast<u32>(i));
        }
    }
}

void VirtualInput::SetPieces(std::vector<Piece> next) {
    const bool first_layout = pieces.empty();
    auto old = pieces.begin();
    for (const Piece& piece : next) {
        while (old != pieces.end() && old->offset < piece.offset) {
            ++old;
        }
        if (old == pieces.end() || *old != piece) {
            pages.Invalidate(piece.offset, piece.size);
            if (!first_layout) {
                wanted.Invalidate(piece.offset, piece.size);
            }
        }
    }
    pieces = std::move(next);
    IndexPieces();
    covered.clear();
    for (const Piece& piece : pieces) {
        if (!covered.empty() && covered.back().second == piece.offset) {
            covered.back().second += piece.size;
        } else {
            covered.emplace_back(piece.offset, piece.offset + piece.size);
        }
    }
    written_through = false;
    alias_gaps.clear();
    layout_stale = false;
}

void VirtualInput::InvalidatePool(const Pool& source, u64 offset, u64 size) {
    const auto entry = std::ranges::find(sources, &source, &Source::pool);
    if (entry == sources.end()) {
        return;
    }
    for (const u32 index : entry->pieces) {
        const Piece& piece = pieces[index];
        const u64 first = (std::max)(offset, piece.pool_offset);
        const u64 last = (std::min)(offset + size, piece.pool_offset + piece.size);
        if (first < last) {
            pages.Invalidate(piece.offset + (first - piece.pool_offset), last - first);
        }
    }
}

void VirtualInput::ForgetPool(const Pool& source) {
    std::erase_if(pieces, [&](const Piece& piece) { return piece.pool == &source; });
    std::erase_if(sources, [&](const Source& entry) { return entry.pool == &source; });
    IndexPieces();
    covered.clear();
    written_through = false;
    alias_gaps.clear();
    layout_stale = true;
}

void VirtualInput::NoteRawWrite(bool through) {
    if (!through || !written_through) {
        pages.InvalidateAll();
        return;
    }
    for (const auto& [first, last] : alias_gaps) {
        pages.Invalidate(first, last - first);
    }
}

void Context::Impl::CollectVirtualInputWrites(VirtualInput& copy) {
    VC::GuestMemory* const memory = guest.load(std::memory_order_acquire);
    if (memory == nullptr) {
        return;
    }
    thread_local std::vector<std::pair<u64, u64>> written;
    for (VirtualInput::Source& source : copy.sources) {
        if (source.track_id == 0) {
            continue;
        }
        u64 epoch = 0;
        if (source.write_epoch) {
            epoch = source.write_epoch->load(std::memory_order_acquire);
            if (epoch == source.epoch_clean) {
                continue;
            }
        }
        const Pool& pool = *source.pool;
        written.clear();
        memory->DisarmWritten(source.track_id, pool.address, pool.size, written);
        for (const auto& [begin, end] : written) {
            const u64 first = (std::max)(begin, pool.address);
            if (first < end) {
                copy.InvalidatePool(pool, first - pool.address, end - first);
            }
        }
        if (source.write_epoch) {
            source.epoch_clean = epoch;
        }
    }
}

void Context::Impl::TakeStaleVirtualInput(VirtualInput& copy,
                                          std::vector<VirtualInput::Piece>& stale) {
    stale.clear();
    thread_local std::vector<std::pair<u64, u64>> runs;
    runs.clear();
    copy.pages.TakeInvalidWithin(copy.wanted, runs);
    VC::GuestMemory* const memory = guest.load(std::memory_order_acquire);
    for (const auto& [begin, end] : runs) {
        for (const VirtualInput::Piece& piece : copy.PiecesIn(begin, end - begin)) {
            const u64 first = (std::max)(begin, piece.offset);
            const u64 last = (std::min)(end, piece.offset + piece.size);
            VirtualInput::Piece part = piece;
            part.offset = first;
            part.size = last - first;
            part.pool_offset += first - piece.offset;
            const auto source =
                std::ranges::find(copy.sources, piece.pool, &VirtualInput::Source::pool);
            if (memory != nullptr && source != copy.sources.end() && source->track_id != 0) {
                memory->Arm(source->track_id, piece.pool_address + part.pool_offset, part.size);
            }
            if (!stale.empty() && stale.back().buffer == part.buffer &&
                stale.back().offset + stale.back().size == part.offset &&
                stale.back().pool_offset + stale.back().size == part.pool_offset) {
                stale.back().size += part.size;
            } else {
                stale.push_back(part);
            }
        }
    }
}

bool Context::Impl::CopyableInputRun(Pool& physical, u64 pool_offset, u64 size, u64 offset) {
    if (pool_offset > physical.size || size > physical.size - pool_offset ||
        physical.address % MirrorPages::PAGE != 0 ||
        (pool_offset ^ offset) % MirrorPages::PAGE != 0) {
        return false;
    }
    EnsureBacking(physical);
    const bool readable = physical.backing == Pool::Backing::Imported ||
                          (physical.backing == Pool::Backing::DeviceLocal &&
                           (physical.flags & PoolFlag::CpuNoAccess) != 0);
    return readable && physical.Handle() != VK_NULL_HANDLE;
}

void Context::Impl::LayOutVirtualInput(VirtualInput& copy) {
    VC::GuestMemory* const memory = guest.load(std::memory_order_acquire);
    std::vector<VirtualInput::Source> previous = std::move(copy.sources);
    copy.sources.clear();
    const auto track = [&](Pool& pool) {
        if (std::ranges::find(copy.sources, &pool, &VirtualInput::Source::pool) !=
            copy.sources.end()) {
            return true;
        }
        if (const auto kept = std::ranges::find(previous, &pool, &VirtualInput::Source::pool);
            kept != previous.end()) {
            copy.sources.push_back(std::move(*kept));
            previous.erase(kept);
            return true;
        }
        VirtualInput::Source source{.pool = &pool};
        if ((pool.flags & PoolFlag::CpuNoAccess) == 0) {
            source.track_id = memory != nullptr ? memory->Track(pool.address, pool.size) : 0;
            if (source.track_id == 0) {
                return false;
            }
            source.write_epoch = memory->WriteEpoch(source.track_id);
        }
        copy.sources.push_back(std::move(source));
        pool.virtual_inputs.push_back(&copy);
        return true;
    };
    std::vector<VirtualInput::Piece> pieces;
    const auto& runs = copy.pool->virtual_runs;
    auto run = runs.upper_bound(copy.begin);
    if (run != runs.begin()) {
        --run;
    }
    for (; run != runs.end() && run->first < copy.end; ++run) {
        const u64 first = (std::max)(run->first, copy.begin);
        const u64 last = (std::min)(run->first + run->second.size, copy.end);
        const auto found = pools.find(run->second.physical_serial);
        if (first >= last || found == pools.end() || found->second->IsVirtual()) {
            continue;
        }
        Pool& physical = *found->second;
        const u64 pool_offset = run->second.physical_offset + (first - run->first);
        const u64 offset = first - copy.begin;
        if (!CopyableInputRun(physical, pool_offset, last - first, offset) || !track(physical)) {
            continue;
        }
        pieces.push_back({.offset = offset,
                          .size = last - first,
                          .pool = &physical,
                          .pool_offset = pool_offset,
                          .pool_address = physical.address,
                          .buffer = physical.Handle()});
    }
    for (const VirtualInput::Source& source : previous) {
        if (memory != nullptr && source.track_id != 0) {
            memory->Untrack(source.track_id);
        }
        std::erase(source.pool->virtual_inputs, &copy);
    }
    copy.SetPieces(std::move(pieces));
    ++ro_alias_generation;
}

void Context::Impl::DropVirtualInput(VirtualInput& copy) {
    VC::GuestMemory* const memory = guest.load(std::memory_order_acquire);
    for (const VirtualInput::Source& source : copy.sources) {
        if (memory != nullptr && source.track_id != 0) {
            memory->Untrack(source.track_id);
        }
        std::erase(source.pool->virtual_inputs, &copy);
    }
    std::erase(copy.pool->virtual_inputs, &copy);
    virtual_input_bytes -= copy.Size();
    raw_write_through_table.inputs.clear();
    ++ro_alias_generation;
    std::erase_if(virtual_inputs, [&](const auto& entry) { return entry.get() == &copy; });
}

void Context::Impl::ForgetVirtualInputs(Pool& pool) {
    while (!pool.virtual_inputs.empty()) {
        VirtualInput& copy = *pool.virtual_inputs.back();
        if (copy.pool == &pool) {
            DropVirtualInput(copy);
            continue;
        }
        const auto source = std::ranges::find(copy.sources, &pool, &VirtualInput::Source::pool);
        if (source != copy.sources.end() && source->track_id != 0) {
            if (VC::GuestMemory* const memory = guest.load(std::memory_order_acquire)) {
                memory->Untrack(source->track_id);
            }
        }
        copy.ForgetPool(pool);
        pool.virtual_inputs.pop_back();
        ++ro_alias_generation;
    }
}

void Context::Impl::RemapVirtualInputs(Pool& pool, u64 begin, u64 end) {
    for (VirtualInput* const copy : pool.virtual_inputs) {
        if (copy->pool == &pool && copy->begin < end && begin < copy->end) {
            copy->layout_stale = true;
            copy->written_through = false;
        }
    }
}

void Context::Impl::InvalidateVirtualInputs(const Pool& pool, u64 offset, u64 size) {
    for (VirtualInput* const copy : pool.virtual_inputs) {
        if (copy->pool == &pool) {
            const u64 first = (std::max)(offset, copy->begin);
            const u64 last = (std::min)(offset + size, copy->end);
            if (first < last) {
                copy->pages.Invalidate(first - copy->begin, last - first);
            }
        } else {
            copy->InvalidatePool(pool, offset, size);
        }
    }
}

void Context::Impl::NoteVirtualInputRawWrite(bool written_through) {
    for (const auto& copy : virtual_inputs) {
        copy->NoteRawWrite(written_through);
    }
}

void Context::Impl::TrimVirtualInputs(u64 seq) {
    const u64 present = stats.presents.load(std::memory_order_relaxed);
    for (size_t i = 0; i < virtual_inputs.size();) {
        VirtualInput& copy = *virtual_inputs[i];
        if (copy.last_seq != seq && copy.last_present + IDLE_PRESENTS < present) {
            DropVirtualInput(copy);
        } else {
            ++i;
        }
    }
}

Pool* Context::Impl::VirtualPoolAt(u64 address, u64 size, u64& offset) const {
    const auto next = pools_by_address.upper_bound(address);
    if (size == 0 || next == pools_by_address.begin()) {
        return nullptr;
    }
    Pool& pool = *std::prev(next)->second;
    offset = address - pool.address;
    return pool.IsVirtual() && offset < pool.size && size <= pool.size - offset ? &pool : nullptr;
}

bool Context::Impl::VirtualBytesMapped(u64 address, u64 size) const {
    u64 offset = 0;
    const Pool* const pool = VirtualPoolAt(address, size, offset);
    if (pool == nullptr) {
        return false;
    }
    const u64 end = offset + size;
    auto run = pool->virtual_runs.upper_bound(offset);
    if (run == pool->virtual_runs.begin()) {
        return false;
    }
    for (--run; run != pool->virtual_runs.end() && run->first <= offset; ++run) {
        const auto physical = pools.find(run->second.physical_serial);
        const u64 run_end = run->first + run->second.size;
        if (run_end <= offset || physical == pools.end() || physical->second->IsVirtual()) {
            return false;
        }
        if (run_end >= end) {
            return true;
        }
        offset = run_end;
    }
    return false;
}

VirtualInput* Context::Impl::FindVirtualInput(u64 address, u64 size, u64 seq) {
    u64 offset = 0;
    Pool* const pool = VirtualPoolAt(address, size, offset);
    if (pool == nullptr || pool->address % MirrorPages::PAGE != 0) {
        return nullptr;
    }
    const u64 present = stats.presents.load(std::memory_order_relaxed);
    const auto serve = [&](VirtualInput& copy) -> VirtualInput* {
        const auto moved = [](const VirtualInput::Piece& piece) {
            return piece.pool->Handle() != piece.buffer;
        };
        if (copy.layout_stale || std::ranges::any_of(copy.pieces, moved)) {
            LayOutVirtualInput(copy);
        }
        copy.last_present = present;
        if (!copy.Covers(offset - copy.begin, size)) {
            return nullptr;
        }
        copy.last_seq = seq;
        return &copy;
    };
    for (VirtualInput* const copy : pool->virtual_inputs) {
        if (copy->begin <= offset && offset + size <= copy->end) {
            return serve(*copy);
        }
    }
    if (present < virtual_input_retry_present || !VirtualBytesMapped(address, size)) {
        return nullptr;
    }
    for (auto run = std::prev(pool->virtual_runs.upper_bound(offset));
         run != pool->virtual_runs.end() && run->first < offset + size; ++run) {
        const u64 first = (std::max)(run->first, offset);
        const u64 last = (std::min)(run->first + run->second.size, offset + size);
        if (!CopyableInputRun(*pools.find(run->second.physical_serial)->second,
                              run->second.physical_offset + (first - run->first), last - first,
                              first)) {
            return nullptr;
        }
    }
    std::vector<VirtualInputWindow> live;
    for (const VirtualInput* const copy : pool->virtual_inputs) {
        live.push_back({copy->begin, copy->end});
    }
    const VirtualInputWindow window =
        PlanVirtualInputWindow(offset, offset + size, pool->size, live);
    const u64 bytes = window.end - window.begin;
    const u64 mirror_budget = (std::min)(Debug::Get().pool_mirror_max_bytes,
                                         pool_mirror_budget.load(std::memory_order_relaxed));
    const u64 limit = (std::min)(LARGEST_TOTAL, mirror_budget / 2);
    if (bytes > limit) {
        return nullptr;
    }
    auto created = std::make_unique<VirtualInput>();
    VirtualInput& copy = *created;
    copy.pool = pool;
    copy.begin = window.begin;
    copy.end = window.end;
    copy.pages = MirrorPages{bytes};
    copy.wanted = MirrorPages{bytes};
    const std::vector<VirtualInput*> previous = pool->virtual_inputs;
    std::vector<std::pair<u64, u64>> runs;
    for (VirtualInput* const old : previous) {
        if (old->begin >= window.end || window.begin >= old->end) {
            continue;
        }
        runs.clear();
        MirrorPages{old->Size()}.TakeInvalidWithin(old->wanted, runs);
        for (const auto& [first, last] : runs) {
            copy.wanted.Set(old->begin - window.begin + first, last - first);
        }
        DropVirtualInput(*old);
    }
    while (virtual_input_bytes + bytes > limit) {
        const auto oldest = std::ranges::min_element(virtual_inputs, {}, [&](const auto& entry) {
            return std::pair{entry->last_seq == seq, entry->last_present};
        });
        if (oldest == virtual_inputs.end() || (*oldest)->last_seq == seq) {
            break;
        }
        DropVirtualInput(**oldest);
    }
    try {
        copy.buffer = std::make_shared<vk::Buffer>(CreateHostBuffer(
            bytes, pool_usage, MemoryUsage::DeviceLocal, AllocationKind::Mirror));
    } catch (const vk::Exception& exception) {
        virtual_input_retry_present = present + RETRY_PRESENTS;
        LOG_WARNING(Render_Vulkan, "[nvn] virtual pool {:#x}: no {} MiB for its draw inputs: {}",
                    pool->address, bytes >> 20, exception.what());
        return nullptr;
    }
    if ((pool_usage & VK_BUFFER_USAGE_SHADER_DEVICE_ADDRESS_BIT) != 0) {
        copy.device_address = device.GetLogical().GetBufferDeviceAddress(**copy.buffer);
    }
    virtual_inputs.push_back(std::move(created));
    pool->virtual_inputs.push_back(&copy);
    virtual_input_bytes += bytes;
    LOG_INFO(Render_Vulkan,
             "[nvn] virtual pool {:#x}: draw inputs at {:#x}..{:#x} have a copy ({} MiB in {})",
             pool->address, window.begin, window.end, virtual_input_bytes >> 20,
             virtual_inputs.size());
    LayOutVirtualInput(copy);
    if (copy.pieces.empty()) {
        DropVirtualInput(copy);
        virtual_input_retry_present = present + RETRY_PRESENTS;
        return nullptr;
    }
    return serve(copy);
}

}
