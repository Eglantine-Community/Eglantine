// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <condition_variable>
#include <cstddef>
#include <mutex>
#include <string>
#include <string_view>
#include <vector>

#include <fmt/format.h>

#include "common/common_types.h"
#include "common/log_ring.h"

namespace Common::Log {

inline constexpr u32 SharedLogMagic = 0x474f4c45;
inline constexpr u32 SharedLogVersion = 1;
inline constexpr u32 SharedLogSlotCount = 1024;
inline constexpr u32 SharedLogChunkBytes = 4096;
inline constexpr u32 SharedLogMaxChunksPerLine = 64;

struct SharedLogHeader {
    u64 magic;
    u32 version;
    u32 header_size;
    u32 slot_count;
    u32 chunk_size;
    u64 total_size;
    alignas(64) u64 newest_sequence;
    u64 reserved[4];
};

struct SharedLogSlot {
    alignas(8) u64 state;
    u64 slot_cursor;
    u64 line_sequence;
    u32 chunk_index;
    u32 chunk_count;
    u32 length;
    u32 reserved;
    alignas(8) char data[SharedLogChunkBytes];
};

inline constexpr u64 SharedLogSlotsOffset =
    ((sizeof(SharedLogHeader) + 63) / 64) * 64;
inline constexpr u64 SharedLogTotalSize =
    SharedLogSlotsOffset + u64(SharedLogSlotCount) * sizeof(SharedLogSlot);

struct SharedLogChunkRef {
    const SharedLogSlot* slot = nullptr;
    u32 length = 0;
};

struct SharedLogLineRef {
    u64 sequence = 0;
    u32 first_chunk = 0;
    u32 chunk_count = 0;
};

struct SharedLogBatch {
    u64 newest_sequence = 0;
    u64 slot_end = 0;
    std::vector<SharedLogChunkRef> chunks;
    std::vector<SharedLogLineRef> lines;
};

class SharedLogWriter {
public:
    SharedLogWriter() = default;
    ~SharedLogWriter();

    SharedLogWriter(const SharedLogWriter&) = delete;
    SharedLogWriter& operator=(const SharedLogWriter&) = delete;
    SharedLogWriter(SharedLogWriter&&) = delete;
    SharedLogWriter& operator=(SharedLogWriter&&) = delete;

    [[nodiscard]] bool Create(std::string name);
    void Close();
    [[nodiscard]] bool IsOpen() const;
    [[nodiscard]] bool IsShared() const;
    [[nodiscard]] const std::string& Name() const;
    [[nodiscard]] u64 NewestSequence() const;

    [[nodiscard]] bool WriteLine(fmt::string_view format, fmt::format_args args);
    void SetConsumerActive(bool active);
    [[nodiscard]] bool BeginBatch(u64 after_sequence, SharedLogBatch& batch);
    void ReleaseThrough(u64 slot_end);

private:
    SharedLogSlot* AcquireSlot(u64 sequence);
    void PublishSlot(SharedLogSlot* slot, u64 sequence, u64 slot_cursor, u32 chunk_index,
                     u32 chunk_count, u32 length);
    void WaitForSpace(std::unique_lock<std::mutex>& lock);

    std::string name;
    void* mapping = nullptr;
    u64 mapping_size = 0;
    SharedLogHeader* header = nullptr;
    bool shared = false;
#ifdef _WIN32
    void* mapping_handle = nullptr;
#endif
    std::mutex producer_mutex;
    std::condition_variable space_cv;
    u64 next_sequence = 0;
    u64 next_slot = 0;
    u64 released_slot = 0;
    bool consumer_active = false;
};

class SharedLogReader {
public:
    SharedLogReader() = default;
    ~SharedLogReader();

    SharedLogReader(const SharedLogReader&) = delete;
    SharedLogReader& operator=(const SharedLogReader&) = delete;
    SharedLogReader(SharedLogReader&&) = delete;
    SharedLogReader& operator=(SharedLogReader&&) = delete;

    [[nodiscard]] bool Open(std::string name);
    void Close();
    [[nodiscard]] bool IsOpen() const;
    [[nodiscard]] u64 NewestSequence() const;
    [[nodiscard]] std::vector<RingLine> Read(u64 after_sequence = 0) const;

private:
    std::string name;
    void* mapping = nullptr;
    u64 mapping_size = 0;
    const SharedLogHeader* header = nullptr;
    const SharedLogSlot* slots = nullptr;
#ifdef _WIN32
    void* mapping_handle = nullptr;
#endif
};

}
