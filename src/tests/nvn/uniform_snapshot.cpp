// SPDX-FileCopyrightText: Copyright (c) 2026 jhaizhou (d2r_gfx)
// SPDX-FileCopyrightText: Copyright (c) 2026 MacNativeGames contributors
// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later AND MIT

#include <array>
#include <chrono>
#include <cstdio>
#include <cstring>
#include <initializer_list>
#include <memory>
#include <set>
#include <utility>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "tests/nvn/hle_rig.h"
#include "video_core/nvn/record.h"
#include "video_core/nvn/sink.h"
#include "video_core/nvn/uniform_snapshot.h"

// Uniform snapshot at submit (video_core/nvn/uniform_snapshot.h): the submission carries the
// uniform bytes as they were in the submit call, whatever the game writes afterwards.
namespace {

using namespace VideoCommon::Nvn;
using NvnHleTest::Arg;
using NvnHleTest::Rig;

Arg I(u64 value) {
    return Rig::I(value);
}

constexpr u64 STAGE_VERTEX = 0;
constexpr u64 CPU_NO_ACCESS = 0x1;
constexpr u64 UBO = Rig::STORAGE + 0x20000;
constexpr u64 FAR_UBO = Rig::STORAGE + 0x30000;
constexpr u64 GPU_ONLY = Rig::STORAGE + 0x80000;

struct SnapshotRig {
    static constexpr u64 POOL = Rig::Obj(0);
    static constexpr u64 QUEUE = Rig::Obj(1);
    static constexpr u64 CMD = Rig::Obj(2);
    static constexpr u64 GPU_POOL = Rig::Obj(3);

    /// `set_mode` false leaves the Recorder's default mode.
    explicit SnapshotRig(bool enabled, bool set_mode = true) {
        if (set_mode) {
            rig.recorder.SetUniformSnapshot(enabled ? UniformSnapshotMode::Strict
                                                    : UniformSnapshotMode::Off);
        }
        REQUIRE(rig.recorder.MemoryPoolInitialize(POOL, Rig::STORAGE, 0x80000, 0));
        REQUIRE(rig.recorder.MemoryPoolInitialize(GPU_POOL, GPU_ONLY, 0x80000, CPU_NO_ACCESS));
        REQUIRE(rig.recorder.QueueInitialize(QUEUE));
        REQUIRE(rig.recorder.CommandBufferInitialize(CMD));
        rig.recorder.AddCommandMemory(CMD, POOL, 0, 0x10000);
        rig.recorder.BeginRecording(CMD);
    }

    void Bind(u64 slot, u64 address, u64 size) {
        rig.Call("nvnCommandBufferBindUniformBuffer",
                 {I(CMD), I(STAGE_VERTEX), I(slot), I(address), I(size)});
    }

    const Submission& Submit() {
        const u64 handle = rig.recorder.EndRecording(CMD);
        REQUIRE(rig.recorder.QueueSubmitCommands(QUEUE, std::array{handle}) != 0);
        return rig.sink.submissions.back();
    }

    void Fill(u64 address, size_t size, u8 seed) {
        std::vector<u8> bytes(size);
        for (size_t i = 0; i < size; ++i) {
            bytes[i] = static_cast<u8>(seed + i * 7);
        }
        REQUIRE(rig.memory.Write(address, bytes.data(), bytes.size()));
    }

    Rig rig;
};

} // namespace

TEST_CASE("nvn uniform snapshot: the bytes of the submit call, merged per pool", "[nvn]") {
    SnapshotRig f{true};
    f.Fill(UBO, 0x400, 1);
    f.Fill(FAR_UBO, 0x100, 2);
    f.Bind(0, UBO, 0x100);
    f.Bind(1, UBO + 0x100, 0x80);  // rounded up to 0x100: touches the first, merged
    f.Bind(2, UBO + 0x300, 0x100); // 0x100 apart: merged
    f.Bind(3, FAR_UBO, 0x100);     // far: a range of its own
    f.Bind(4, GPU_ONLY, 0x100);    // CPU_NO_ACCESS pool: never copied
    f.Bind(5, UBO + 0x40, 0x40);   // inside the first range: nothing new

    const Submission& submission = f.Submit();
    // The game rewrites its blocks for the next frame right after submitting.
    f.Fill(UBO, 0x400, 100);
    f.Fill(FAR_UBO, 0x100, 200);

    REQUIRE(submission.uniform_snapshot != nullptr);
    const UniformSnapshot& snapshot = *submission.uniform_snapshot;
    REQUIRE(snapshot.ranges.size() == 2);
    CHECK(snapshot.ranges[0].begin == UBO);
    CHECK(snapshot.ranges[0].end == UBO + 0x400);
    CHECK(snapshot.ranges[1].begin == FAR_UBO);
    CHECK(snapshot.ranges[1].end == FAR_UBO + 0x100);
    REQUIRE(snapshot.bytes.size() == 0x500);
    REQUIRE(snapshot.ranges[0].offset <= snapshot.bytes.size() - 0x400);
    REQUIRE(snapshot.ranges[1].offset <= snapshot.bytes.size() - 0x100);
    for (size_t i = 0; i < 0x400; ++i) {
        CHECK(snapshot.bytes[snapshot.ranges[0].offset + i] == static_cast<u8>(1 + i * 7));
    }
    for (size_t i = 0; i < 0x100; ++i) {
        CHECK(snapshot.bytes[snapshot.ranges[1].offset + i] == static_cast<u8>(2 + i * 7));
    }
}

TEST_CASE("nvn uniform snapshot: off by default, and nothing to copy", "[nvn]") {
    SECTION("switch off") {
        SnapshotRig f{false, false}; // the default, not set
        f.Bind(0, UBO, 0x100);
        CHECK(f.Submit().uniform_snapshot == nullptr);
    }
    SECTION("only bindings outside CPU-accessible pools") {
        SnapshotRig f{true};
        f.Bind(0, GPU_ONLY, 0x100);
        f.Bind(1, 0, 0x100);
        CHECK(f.Submit().uniform_snapshot == nullptr);
    }
}

namespace {

// A guest memory with page write tracking (the core page tracker's contract): writes to armed
// pages make them dirty until TakeWritten.
class TrackingMemory final : public GuestMemory {
public:
    static constexpr u64 BASE = 0x8000'0000;
    TrackingMemory() : bytes(0x100000) {}

    bool Read(u64 va, void* dst, size_t size) override {
        if (va < BASE || va + size > BASE + bytes.size()) {
            return false;
        }
        std::memcpy(dst, bytes.data() + (va - BASE), size);
        return true;
    }
    bool Write(u64 va, const void* src, size_t size) override {
        if (va < BASE || va + size > BASE + bytes.size()) {
            return false;
        }
        std::memcpy(bytes.data() + (va - BASE), src, size);
        for (u64 page = va >> 12; page <= (va + size - 1) >> 12; ++page) {
            if (armed.contains(page) && dirty.insert(page).second) {
                write_epoch->fetch_add(1, std::memory_order_release);
            }
        }
        return true;
    }
    u8* Pointer(u64 va) override {
        return va >= BASE && va < BASE + bytes.size() ? bytes.data() + (va - BASE) : nullptr;
    }
    u64 Track(u64, u64) override {
        return 1;
    }
    void Arm(u64, u64 va, u64 size) override {
        ++arm_calls;
        for (u64 page = va >> 12; page < (va + size) >> 12; ++page) {
            armed.insert(page);
            if (dirty.erase(page) != 0 && write_epoch) {
                // Arming starts clean without bumping epoch.
            }
        }
    }
    void TakeWritten(u64, u64 va, u64 size, std::vector<std::pair<u64, u64>>& runs) override {
        ++take_calls;
        for (u64 page = va >> 12; page < (va + size) >> 12; ++page) {
            if (dirty.erase(page) != 0) {
                runs.emplace_back(page << 12, (page + 1) << 12);
            }
        }
    }
    void PeekWritten(u64 id, u64 va, u64 size, std::vector<std::pair<u64, u64>>& runs) override {
        if (!use_peek_and_epoch) {
            TakeWritten(id, va, size, runs);
            return;
        }
        ++peek_calls;
        for (u64 page = va >> 12; page < (va + size) >> 12; ++page) {
            if (dirty.contains(page)) {
                runs.emplace_back(page << 12, (page + 1) << 12);
            }
        }
    }
    std::shared_ptr<const std::atomic<u64>> WriteEpoch(u64) override {
        return use_peek_and_epoch ? write_epoch : nullptr;
    }

    void Fill(u64 va, size_t size, u8 value) {
        const std::vector<u8> data(size, value);
        REQUIRE(Write(va, data.data(), size));
    }

    bool use_peek_and_epoch{};
    size_t arm_calls{};
    size_t take_calls{};
    size_t peek_calls{};
    std::shared_ptr<std::atomic<u64>> write_epoch{std::make_shared<std::atomic<u64>>(0)};

private:
    std::vector<u8> bytes;
    std::set<u64> armed;
    std::set<u64> dirty;
};

/// One list binding uniform ranges {address, size} to the vertex stage.
std::vector<SubmittedList> BindList(std::span<const BufferRange> ranges) {
    const u32 count = static_cast<u32>(ranges.size());
    const u32 size = static_cast<u32>(sizeof(RecordHeader) + sizeof(BindBuffersPayload) +
                                      sizeof(BufferRange) * count);
    std::vector<u64> words(size / 8 + 1, 0);
    const RecordHeader header{static_cast<u16>(Op::BindUniformBuffers), 0, size};
    std::memcpy(words.data(), &header, sizeof(header));
    const BindBuffersPayload payload{0, 0, count, 0, 0};
    std::memcpy(words.data() + 1, &payload, sizeof(payload));
    std::memcpy(words.data() + 1 + sizeof(payload) / 8, ranges.data(),
                sizeof(BufferRange) * count);
    words.back() = u64{8} << 32; // End
    std::vector<SubmittedList> lists;
    lists.emplace_back(std::move(words));
    return lists;
}

std::vector<SubmittedList> BindList(std::initializer_list<BufferRange> ranges) {
    return BindList(std::span{ranges.begin(), ranges.size()});
}

} // namespace

TEST_CASE("nvn uniform snapshot: only pages the CPU wrote lately and the GPU never", "[nvn]") {
    constexpr u64 B = TrackingMemory::BASE;
    TrackingMemory memory;
    UniformSnapshotPools pools{{B, UniformSnapshotPool{B + 0x100000}}};
    UniformSnapshotCpuPages cpu;
    UniformSnapshotShared shared;
    shared.Reset(UniformSnapshotMode::Strict);
    UniformSnapshotScratch scratch;
    UniformSnapshotTotals totals;
    const auto lists = BindList({{B + 0x1000, 0x100}, {B + 0x5000, 0x100}, {B + 0x9000, 0x100}});
    const auto capture = [&] {
        return CaptureUniformSnapshot(lists, pools, cpu, shared, memory, 0, scratch, totals);
    };

    // First sight: the pages get armed, nothing is known to be the CPU's yet.
    CHECK(capture() == nullptr);
    CHECK(totals.not_cpu == 3);

    // The CPU writes the first two blocks; the GPU wrote the second one's page at some point.
    memory.Fill(B + 0x1000, 0x100, 0x11);
    memory.Fill(B + 0x5000, 0x100, 0x22);
    shared.NoteGpuWrite(B + 0x5080, B + 0x5090);
    totals = {};
    auto snapshot = capture();
    REQUIRE(snapshot != nullptr);
    REQUIRE(snapshot->ranges.size() == 1);
    CHECK(snapshot->ranges[0].begin == B + 0x1000);
    CHECK(snapshot->bytes[0] == 0x11);
    CHECK(totals.not_cpu == 1);     // B + 0x9000: never written by the CPU
    CHECK(totals.gpu_written == 1); // B + 0x5000

    SECTION("a write stays recent for this frame and the next") {
        ++cpu.presents;
        CHECK(capture() != nullptr);
        ++cpu.presents;
        CHECK(capture() == nullptr);
        memory.Fill(B + 0x1000, 0x10, 0x33);
        snapshot = capture();
        REQUIRE(snapshot != nullptr);
        CHECK(snapshot->bytes[0] == 0x33);
    }
    SECTION("the history of a finalized pool goes with it") {
        shared.Forget(B, B + 0x100000);
        CHECK(shared.Runs() == 0);
    }
}

TEST_CASE("nvn uniform snapshot: PeekWritten avoids intra-frame re-arm and rearms once per present",
          "[nvn]") {
    constexpr u64 B = TrackingMemory::BASE;
    TrackingMemory memory;
    memory.use_peek_and_epoch = true;
    UniformSnapshotPools pools{{B, UniformSnapshotPool{B + 0x100000}}};
    UniformSnapshotCpuPages cpu;
    UniformSnapshotShared shared;
    shared.Reset(UniformSnapshotMode::Strict);
    UniformSnapshotScratch scratch;
    UniformSnapshotTotals totals;
    const auto lists = BindList({{B + 0x1000, 0x100}, {B + 0x5000, 0x100}});
    const auto capture = [&] {
        return CaptureUniformSnapshot(lists, pools, cpu, shared, memory, 0, scratch, totals);
    };

    // First capture arms seen pages; no TakeWritten or PeekWritten yet (epoch unchanged).
    CHECK(capture() == nullptr);
    CHECK(memory.take_calls == 0);
    CHECK(memory.peek_calls == 0);

    // CPU writes B + 0x1000 and captures repeatedly in the same frame: zero TakeWritten re-arms,
    // and once stamped in this frame no more PeekWritten calls either.
    memory.Fill(B + 0x1000, 0x100, 0x42);
    auto snap1 = capture();
    REQUIRE(snap1 != nullptr);
    CHECK(memory.take_calls == 0);
    // B+0x1000 and B+0x5000 are two disjoint page runs, so the first capture peeks both (2 calls).
    const size_t peeks_after_first = memory.peek_calls;
    CHECK(peeks_after_first == 2);

    memory.Fill(B + 0x1000, 0x100, 0x43);
    auto snap2 = capture();
    REQUIRE(snap2 != nullptr);
    CHECK(snap2->bytes[0] == 0x43);
    CHECK(memory.take_calls == 0);
    // B+0x1000 is stamped and B+0x5000 checked in cur_epoch, so unchanged epoch skips PeekWritten.
    CHECK(memory.peek_calls == 2);

    // Write B+0x5000 too: epoch advances, B+0x5000 peeks (+1 = 3), then further captures skip Peek.
    memory.Fill(B + 0x5000, 0x100, 0x77);
    REQUIRE(capture() != nullptr);
    const size_t peeks_both_stamped = memory.peek_calls;
    REQUIRE(capture() != nullptr);
    CHECK(memory.peek_calls == peeks_both_stamped);
    CHECK(memory.take_calls == 0);

    // Simulated present rearms once and preserves 2-frame recency.
    RearmUniformSnapshotPools(pools, cpu, memory, scratch.runs, cpu.presents + 1);
    ++cpu.presents;
    cpu.last_rearm_presents = cpu.presents;
    CHECK(memory.take_calls == 1);
    CHECK(capture() != nullptr);
    RearmUniformSnapshotPools(pools, cpu, memory, scratch.runs, cpu.presents + 1);
    ++cpu.presents;
    cpu.last_rearm_presents = cpu.presents;
    CHECK(capture() == nullptr);
}

TEST_CASE("NVN uniform snapshot filters sorted bindings against the current GPU history",
          "[nvn][uniform-snapshot-history]") {
    constexpr u64 base = 0x10000;
    constexpr u64 page = 0x1000;
    const std::vector<UniformSnapshot::Range> bindings{
        {base, base + 256, 0},
        {base + page - 256, base + page, 1},
        {base + page - 256, base + page + 1, 2},
        {base + page, base + page + 256, 3},
        {base + 2 * page, base + 3 * page, 4},
        {base + 3 * page, base + 4 * page, 5},
        {base + 3 * page + 256, base + 4 * page + 1, 6},
        {base + 4 * page, base + 5 * page, 7},
        {base + 5 * page, base + 5 * page + 256, 8},
        {base + 6 * page, base + 7 * page, 9},
    };
    UniformSnapshotShared shared;
    shared.Reset(UniformSnapshotMode::Strict);
    const auto kept = [&] {
        auto filtered = bindings;
        const u64 excluded = shared.ExcludeGpuWritten(filtered);
        CHECK(excluded == bindings.size() - filtered.size());
        std::vector<u64> offsets;
        for (const auto& range : filtered) {
            offsets.push_back(range.offset);
        }
        return offsets;
    };

    CHECK(kept().size() == bindings.size());
    shared.NoteGpuWrite(base + page + 77, base + 2 * page);
    shared.NoteGpuWrite(base + 4 * page, base + 6 * page);
    CHECK(kept() == std::vector<u64>{0, 1, 4, 5, 9});

    shared.NoteGpuWrite(base + 3 * page + 1, base + 3 * page + 2);
    CHECK(kept() == std::vector<u64>{0, 1, 4, 9});
    shared.Forget(base + 4 * page, base + 5 * page);
    CHECK(kept() == std::vector<u64>{0, 1, 4, 7, 9});
}

TEST_CASE("NVN uniform capture compacts repeated exact binds", "[.][nvn-ubo-burst]") {
    using Clock = std::chrono::steady_clock;
    constexpr u64 B = TrackingMemory::BASE;
    constexpr u32 SUBMISSIONS = 5;
    constexpr u32 DRAWS = 679;
    constexpr u32 REPEATS = 120;
    for (u32 workload = 0; workload < 4; ++workload) {
        INFO("workload " << workload);
        std::array<std::vector<SubmittedList>, SUBMISSIONS> frames;
        for (u32 draw = 0; draw < DRAWS; ++draw) {
            std::array<BufferRange, 12> binds{};
            for (u32 slot = 0; slot < binds.size(); ++slot) {
                u64 k = draw * binds.size() + slot;
                if (workload == 0 || (workload == 1 && slot < 9)) {
                    k = (draw % 4) * binds.size() + slot;
                }
                // Also exercise exact addresses with different sizes and multi-page bindings.
                const u64 offset = (k * 80 % 0xE0000) + 0x100;
                const u64 size = workload == 3 ? (draw % 2 == 0 ? 0x3200 : 0x4100)
                                               : (slot % 2 == 0 ? 0x100 : 0x200);
                binds[slot] = {B + offset, size};
            }
            frames[draw % SUBMISSIONS].push_back(std::move(BindList(binds).front()));
        }
        std::array<TrackingMemory, 2> memory;
        std::array<UniformSnapshotPools, 2> pools{
            UniformSnapshotPools{{B, UniformSnapshotPool{B + 0x100000}}},
            UniformSnapshotPools{{B, UniformSnapshotPool{B + 0x100000}}},
        };
        std::array<UniformSnapshotCpuPages, 2> cpu;
        std::array<UniformSnapshotScratch, 2> scratch;
        UniformSnapshotShared shared;
        shared.Reset(UniformSnapshotMode::Strict);
        // Some pages have GPU write history. These and their overlapping bindings must stay live
        // even after a guest store, regardless of dedup and sorting.
        for (u32 page = 21; page < 220; page += 13) {
            shared.NoteGpuWrite(B + page * 4096, B + page * 4096 + 4);
        }
        for (size_t arm = 0; arm < memory.size(); ++arm) {
            memory[arm].use_peek_and_epoch = true;
            UniformSnapshotTotals ignored;
            for (const auto& lists : frames) {
                CHECK_FALSE(CaptureUniformSnapshot(lists, pools[arm], cpu[arm], shared,
                                                  memory[arm], 0, scratch[arm], ignored, arm != 0));
            }
            memory[arm].Fill(B, 0x100000, 0x3d);
        }
        for (u32 pair = 0; pair < REPEATS + 4; ++pair) {
            std::array<Clock::duration, 2> elapsed{};
            u64 repeated = 0;
            if (pair % 30 == 0) {
                for (size_t arm = 0; arm < memory.size(); ++arm) {
                    ++cpu[arm].presents;
                    memory[arm].Fill(B, 0x100000, static_cast<u8>(pair + workload));
                }
            }
            for (const auto& lists : frames) {
                std::array<std::shared_ptr<UniformSnapshot>, 2> captured;
                for (u32 step = 0; step < 2; ++step) {
                    const auto arm = (pair + step) & 1u;
                    UniformSnapshotTotals totals;
                    const auto start = Clock::now();
                    captured[arm] = CaptureUniformSnapshot(
                        lists, pools[arm], cpu[arm], shared, memory[arm], pair, scratch[arm],
                        totals, arm != 0);
                    elapsed[arm] += Clock::now() - start;
                    repeated += totals.repeated;
                }
                REQUIRE((captured[0] && captured[1]));
                REQUIRE(captured[0]->bytes == captured[1]->bytes);
                REQUIRE(captured[0]->ranges.size() == captured[1]->ranges.size());
                REQUIRE(captured[0]->completed_seq == captured[1]->completed_seq);
                for (size_t i = 0; i < captured[0]->ranges.size(); ++i) {
                    const auto& a = captured[0]->ranges[i];
                    const auto& b = captured[1]->ranges[i];
                    REQUIRE((a.begin == b.begin && a.end == b.end && a.offset == b.offset));
                }
            }
            if (workload == 0) {
                CHECK(repeated > 5000);
            }
            if (pair >= 4) {
                const auto us = [](Clock::duration value) {
                    return std::chrono::duration<double, std::micro>(value).count();
                };
                std::printf("ubo_capture,%u,%u,%llu,%.3f,%.3f\n", workload, pair - 4,
                            static_cast<unsigned long long>(repeated), us(elapsed[0]), us(elapsed[1]));
            }
        }
    }
}
