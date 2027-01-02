// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later


#pragma once

#include <algorithm>
#include <array>
#include <bitset>
#include <cstddef>
#include <iterator>
#include <map>
#include <utility>
#include <vector>

#include "common/common_types.h"

namespace Vulkan::Nvn {

class PendingWriteIndex {
public:
    static constexpr u32 BLOCK_SHIFT = 14;
    static constexpr u32 FINE_SHIFT = 8;
    static constexpr u64 MAX_BLOCKS = 64;
    static constexpr u64 MAX_FINE_BLOCKS = 8;
    static constexpr u64 SMALL_WRITE = u64{1} << FINE_SHIFT;

    [[nodiscard]] static bool IsWide(u64 begin, u64 end) noexcept {
        return ((end - 1) >> BLOCK_SHIFT) - (begin >> BLOCK_SHIFT) >= MAX_BLOCKS;
    }

    void Add(u32 index, u64 begin, u64 end) {
        if (IsWide(begin, end)) {
            wide.push_back(index);
            return;
        }
        const bool is_small = IsSmall(begin, end);
        for (u64 block = begin >> BLOCK_SHIFT; block <= (end - 1) >> BLOCK_SHIFT; ++block) {
            Push(Key(block, is_small ? List::Minor : List::Major), index);
        }
        if (is_small) {
            for (u64 block = begin >> FINE_SHIFT; block <= (end - 1) >> FINE_SHIFT; ++block) {
                Push(Key(block, List::Fine), index);
            }
        }
    }

    void Remove(u32 index, u64 begin, u64 end) {
        if (IsWide(begin, end)) {
            if (const auto it = std::ranges::find(wide, index); it != wide.end()) {
                *it = wide.back();
                wide.pop_back();
            }
            return;
        }
        const bool is_small = IsSmall(begin, end);
        for (u64 block = begin >> BLOCK_SHIFT; block <= (end - 1) >> BLOCK_SHIFT; ++block) {
            Take(Key(block, is_small ? List::Minor : List::Major), index);
        }
        if (is_small) {
            for (u64 block = begin >> FINE_SHIFT; block <= (end - 1) >> FINE_SHIFT; ++block) {
                Take(Key(block, List::Fine), index);
            }
        }
    }

    template <typename Visitor>
    bool Visit(u64 begin, u64 end, Visitor&& visit) const {
        if (std::ranges::any_of(wide, visit)) {
            return true;
        }
        const auto any = [&](u64 key) {
            for (u32 link = Head(key); link != 0; link = nodes[link - 1].next) {
                if (visit(nodes[link - 1].index)) {
                    return true;
                }
            }
            return false;
        };
        const u64 fine_first = begin >> FINE_SHIFT;
        const u64 fine_last = (end - 1) >> FINE_SHIFT;
        const bool use_fine = fine_last - fine_first < MAX_FINE_BLOCKS;
        for (u64 block = begin >> BLOCK_SHIFT; block <= (end - 1) >> BLOCK_SHIFT; ++block) {
            if (any(Key(block, List::Major)) || (!use_fine && any(Key(block, List::Minor)))) {
                return true;
            }
        }
        if (use_fine) {
            for (u64 block = fine_first; block <= fine_last; ++block) {
                if (any(Key(block, List::Fine))) {
                    return true;
                }
            }
        }
        return false;
    }

    void Reset() noexcept {
        nodes.clear();
        free_node = 0;
        used = 0;
        wide.clear();
        if (++epoch == 0) {
            std::ranges::fill(slots, Slot{});
            epoch = 1;
        }
    }

private:
    static constexpr size_t FIRST_SLOTS = 1024;

    enum class List : u64 {
        Major,
        Minor,
        Fine,
    };
    struct Slot {
        u64 key{};
        u32 epoch{};
        u32 head{};
    };
    struct Node {
        u32 index{};
        u32 next{};
    };

    [[nodiscard]] static bool IsSmall(u64 begin, u64 end) noexcept {
        return end - begin <= SMALL_WRITE;
    }

    [[nodiscard]] static u64 Key(u64 block, List list) noexcept {
        return block << 2 | static_cast<u64>(list);
    }

    [[nodiscard]] size_t Find(u64 key) const noexcept {
        const size_t mask = slots.size() - 1;
        size_t at = static_cast<size_t>((key * 0x9e3779b97f4a7c15ULL) >> 32) & mask;
        while (slots[at].epoch == epoch && slots[at].key != key) {
            at = (at + 1) & mask;
        }
        return at;
    }

    [[nodiscard]] u32 Head(u64 key) const noexcept {
        if (used == 0) {
            return 0;
        }
        const Slot& slot = slots[Find(key)];
        return slot.epoch == epoch ? slot.head : 0;
    }

    void Push(u64 key, u32 index) {
        if ((used + 1) * 2 > slots.size()) {
            Grow();
        }
        u32 link = free_node;
        if (link != 0) {
            free_node = nodes[link - 1].next;
        } else {
            nodes.emplace_back();
            link = static_cast<u32>(nodes.size());
        }
        Slot& slot = slots[Find(key)];
        if (slot.epoch != epoch) {
            slot = {key, epoch, 0};
            ++used;
        }
        nodes[link - 1] = {index, slot.head};
        slot.head = link;
    }

    void Take(u64 key, u32 index) noexcept {
        if (used == 0) {
            return;
        }
        Slot& slot = slots[Find(key)];
        if (slot.epoch != epoch) {
            return;
        }
        for (u32* at = &slot.head; *at != 0; at = &nodes[*at - 1].next) {
            const u32 link = *at;
            if (nodes[link - 1].index == index) {
                *at = nodes[link - 1].next;
                nodes[link - 1].next = free_node;
                free_node = link;
                return;
            }
        }
    }

    void Grow() {
        const auto filled = static_cast<size_t>(std::ranges::count_if(
            slots, [&](const Slot& slot) { return slot.epoch == epoch && slot.head != 0; }));
        const std::vector<Slot> old = std::exchange(
            slots, std::vector<Slot>((std::max)(
                       FIRST_SLOTS, filled * 4 > slots.size() ? slots.size() * 2 : slots.size())));
        used = 0;
        for (const Slot& slot : old) {
            if (slot.epoch == epoch && slot.head != 0) {
                slots[Find(slot.key)] = slot;
                ++used;
            }
        }
    }

    std::vector<Slot> slots;
    std::vector<Node> nodes;
    std::vector<u32> wide;
    size_t used{};
    u32 epoch{1};
    u32 free_node{};
};

struct WordBlock {
    static constexpr u32 SHIFT = 9;
    static constexpr u64 BYTES = u64{1} << SHIFT;
    static constexpr u64 WORD = 8;

    [[nodiscard]] static bool Fits(u64 begin, u64 end) noexcept {
        return end > begin && ((begin | end) & (WORD - 1)) == 0 &&
               begin >> SHIFT == (end - 1) >> SHIFT;
    }

    [[nodiscard]] static u64 Mask(u64 begin, u64 end) noexcept {
        const u64 words = (end - begin) / WORD;
        const u64 bits = words >= 64 ? ~u64{0} : (u64{1} << words) - 1;
        return bits << ((begin & (BYTES - 1)) / WORD);
    }

    [[nodiscard]] static u64 Slot(u64 block, u64 slots) noexcept {
        return ((block * 0x9e3779b97f4a7c15ULL) >> 32) & (slots - 1);
    }
};

class WrittenWords {
public:
    [[nodiscard]] bool TestAndSet(u64 begin, u64 end) noexcept {
        const u64 block = (begin >> WordBlock::SHIFT) + 1;
        const u64 mask = WordBlock::Mask(begin, end);
        Entry& entry = entries[(block + block / SLOTS) & (SLOTS - 1)];
        if (entry.block != block) {
            entry = {block, mask};
            return false;
        }
        const bool covered = (entry.mask & mask) == mask;
        entry.mask |= mask;
        return covered;
    }

    void Clear() noexcept {
        entries.fill({});
    }

private:
    static constexpr u64 SLOTS = 4096;
    struct Entry {
        u64 block{};
        u64 mask{};
    };
    std::array<Entry, SLOTS> entries{};
};

class GpuWrittenRanges {
public:
    [[nodiscard]] bool Empty() const noexcept {
        return ranges.empty();
    }

    [[nodiscard]] bool Overlaps(u64 begin, u64 end) const {
        auto it = ranges.lower_bound(end);
        if (it == ranges.begin()) {
            return false;
        }
        --it;
        return it->second > begin;
    }

    void Note(u64 begin, u64 end) {
        if (Within(last, begin, end)) {
            return;
        }
        if (WordBlock::Fits(begin, end) && words.TestAndSet(begin, end)) {
            return;
        }
        Range& slot = recent[((begin >> 4) ^ (begin >> 14)) % RECENT];
        if (!Within(slot, begin, end)) {
            slot = Merge(begin, end);
        }
        last = slot;
    }

    void Forget(u64 begin, u64 end) {
        if (ranges.empty() || end <= begin) {
            return;
        }
        last = {};
        recent.fill({});
        words.Clear();
        auto it = ranges.upper_bound(begin);
        if (it != ranges.begin()) {
            const auto previous = std::prev(it);
            if (previous->second > begin) {
                it = previous;
            }
        }
        while (it != ranges.end() && it->first < end) {
            const Range cut{it->first, it->second};
            it = ranges.erase(it);
            if (cut.first < begin) {
                ranges.emplace(cut.first, begin);
            }
            if (cut.second > end) {
                it = ranges.emplace(end, cut.second).first;
                ++it;
            }
        }
    }

private:
    using Range = std::pair<u64, u64>;
    static constexpr size_t RECENT = 4096;

    [[nodiscard]] static bool Within(const Range& range, u64 begin, u64 end) noexcept {
        return range.first <= begin && end <= range.second;
    }

    Range Merge(u64 begin, u64 end) {
        auto it = ranges.upper_bound(begin);
        if (it != ranges.begin()) {
            const auto previous = std::prev(it);
            if (previous->second >= end) {
                return *previous;
            }
            if (previous->second >= begin) {
                it = previous;
            }
        }
        while (it != ranges.end() && it->first <= end) {
            begin = (std::min)(begin, it->first);
            end = (std::max)(end, it->second);
            it = ranges.erase(it);
        }
        ranges.emplace(begin, end);
        return {begin, end};
    }

    std::map<u64, u64> ranges;
    std::array<Range, RECENT> recent{};
    Range last{};
    WrittenWords words;
};

class SmallPendingWrites {
public:
    void Note(u64 begin, u64 end, u64 seq, u64 completed) {
        if ((used + 1) * 2 > entries.size()) {
            Rebuild(completed);
        }
        const u64 block = (begin >> WordBlock::SHIFT) + 1;
        const u64 mask = WordBlock::Mask(begin, end);
        pages.set(PageBit(block));
        Entry& entry = entries[Find(block)];
        if (entry.block == 0) {
            ++used;
            entry = {block, mask, seq, false};
            return;
        }
        if (entry.mask == 0 || entry.seq <= completed) {
            entry = {block, mask, seq, false};
            return;
        }
        entry.mask |= mask;
        entry.mixed |= seq != entry.seq;
        entry.seq = (std::max)(entry.seq, seq);
    }

    [[nodiscard]] bool Overlaps(u64 begin, u64 end, u64 completed) const {
        return Visit(begin, end, [&](const Entry& entry, u64 lo, u64 hi) {
            const u64 first = lo & ~(WordBlock::WORD - 1);
            const u64 last = (hi + WordBlock::WORD - 1) & ~(WordBlock::WORD - 1);
            return entry.seq > completed && (entry.mask & WordBlock::Mask(first, last)) != 0;
        });
    }

    void Erase(u64 begin, u64 end) {
        Visit(begin, end, [](const Entry& entry, u64 lo, u64 hi) {
            const u64 first = (lo + WordBlock::WORD - 1) & ~(WordBlock::WORD - 1);
            const u64 last = hi & ~(WordBlock::WORD - 1);
            if (first < last) {
                const_cast<Entry&>(entry).mask &= ~WordBlock::Mask(first, last);
            }
            return false;
        });
    }

    void EraseSeq(u64 seq) noexcept {
        for (Entry& entry : entries) {
            if (entry.block == 0 || entry.seq != seq) {
                continue;
            }
            if (entry.mixed) {
                --entry.seq;
            } else {
                entry.mask = 0;
            }
        }
    }

    [[nodiscard]] size_t Slots() const noexcept {
        return entries.size();
    }

private:
    static constexpr u32 PAGE_SHIFT = 5;
    static constexpr size_t PAGE_BITS = 4096;
    static constexpr size_t MIN_SLOTS = 4096;
    struct Entry {
        u64 block{};
        u64 mask{};
        u64 seq{};
        bool mixed{};
    };

    [[nodiscard]] static size_t PageBit(u64 block) noexcept {
        return static_cast<size_t>(WordBlock::Slot((block - 1) >> PAGE_SHIFT, PAGE_BITS));
    }

    [[nodiscard]] size_t Find(u64 block) const noexcept {
        size_t at = static_cast<size_t>(WordBlock::Slot(block, entries.size()));
        while (entries[at].block != 0 && entries[at].block != block) {
            at = (at + 1) & (entries.size() - 1);
        }
        return at;
    }

    template <typename Visitor>
    bool Visit(u64 begin, u64 end, Visitor&& visit) const {
        if (used == 0 || end <= begin) {
            return false;
        }
        const u64 last = (end - 1) >> WordBlock::SHIFT;
        if (last - (begin >> WordBlock::SHIFT) >= entries.size()) {
            for (const Entry& entry : entries) {
                const u64 base = (entry.block - 1) << WordBlock::SHIFT;
                if (entry.block != 0 && base < end && begin < base + WordBlock::BYTES &&
                    visit(entry, (std::max)(begin, base),
                          (std::min)(end, base + WordBlock::BYTES))) {
                    return true;
                }
            }
            return false;
        }
        for (u64 block = begin >> WordBlock::SHIFT; block <= last;) {
            if (!pages.test(PageBit(block + 1))) {
                block = ((block >> PAGE_SHIFT) + 1) << PAGE_SHIFT;
                continue;
            }
            const Entry& entry = entries[Find(block + 1)];
            const u64 base = block << WordBlock::SHIFT;
            if (entry.block != 0 && visit(entry, (std::max)(begin, base),
                                          (std::min)(end, base + WordBlock::BYTES))) {
                return true;
            }
            ++block;
        }
        return false;
    }

    void Rebuild(u64 completed) {
        std::vector<Entry> live;
        for (const Entry& entry : entries) {
            if (entry.block != 0 && entry.mask != 0 && entry.seq > completed) {
                live.push_back(entry);
            }
        }
        size_t slots = MIN_SLOTS;
        while (slots < live.size() * 4) {
            slots *= 2;
        }
        entries.assign(slots, {});
        pages.reset();
        used = live.size();
        for (const Entry& entry : live) {
            entries[Find(entry.block)] = entry;
            pages.set(PageBit(entry.block));
        }
    }

    std::vector<Entry> entries;
    std::bitset<PAGE_BITS> pages;
    size_t used{};
};

}
