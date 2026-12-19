// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "common/log_shm.h"

#include <algorithm>
#include <array>
#include <atomic>
#include <cerrno>
#include <cstring>
#include <new>

#ifdef _WIN32
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#else
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#endif

#ifndef __OPENORBIS__

static_assert(sizeof(Common::Log::SharedLogHeader) == 128);
static_assert(sizeof(Common::Log::SharedLogSlot) == 4136);
static_assert(std::atomic_ref<u64>::is_always_lock_free);

namespace Common::Log {

namespace {

u64 LoadAtomic(const u64& value, std::memory_order order) {
    return std::atomic_ref<u64>(const_cast<u64&>(value)).load(order);
}

void StoreAtomic(u64& value, u64 new_value, std::memory_order order) {
    std::atomic_ref<u64>(value).store(new_value, order);
}

void InitializeHeader(SharedLogHeader* header) {
    header->magic = SharedLogMagic;
    header->version = SharedLogVersion;
    header->header_size = sizeof(SharedLogHeader);
    header->slot_count = SharedLogSlotCount;
    header->chunk_size = SharedLogChunkBytes;
    header->total_size = SharedLogTotalSize;
    header->newest_sequence = 0;
    std::memset(header->reserved, 0, sizeof(header->reserved));
}

bool ValidateHeader(const SharedLogHeader* header) {
    return header->magic == SharedLogMagic && header->version == SharedLogVersion &&
           header->header_size == sizeof(SharedLogHeader) &&
           header->slot_count == SharedLogSlotCount &&
           header->chunk_size == SharedLogChunkBytes && header->total_size == SharedLogTotalSize;
}

#ifdef _WIN32
std::wstring WidenName(std::string_view name) {
    return std::wstring{name.begin(), name.end()};
}
#else
void UnlinkSharedObject(const std::string& name) {
#ifdef __ANDROID__
    ::unlink(name.c_str());
#else
    shm_unlink(name.c_str());
#endif
}
#endif

}
SharedLogWriter::~SharedLogWriter() {
    Close();
}

bool SharedLogWriter::Create(std::string object_name) {
    Close();
    if (object_name.empty()) {
        return false;
    }
#ifndef _WIN32
    if (object_name.front() != '/') {
        object_name.insert(object_name.begin(), '/');
    }
#endif

    for (int attempt = 0; attempt < 8; ++attempt) {
        std::string candidate = object_name;
        if (attempt > 0) {
            candidate += '_';
            candidate += std::to_string(attempt);
        }
#ifdef _WIN32
        const auto wide_name = WidenName(candidate);
        SetLastError(ERROR_SUCCESS);
        HANDLE handle = CreateFileMappingW(INVALID_HANDLE_VALUE, nullptr, PAGE_READWRITE,
                                           static_cast<DWORD>(SharedLogTotalSize >> 32),
                                           static_cast<DWORD>(SharedLogTotalSize & 0xffffffffu),
                                           wide_name.c_str());
        if (handle == nullptr) {
            continue;
        }
        if (GetLastError() == ERROR_ALREADY_EXISTS) {
            CloseHandle(handle);
            continue;
        }
        void* view =
            MapViewOfFile(handle, FILE_MAP_ALL_ACCESS, 0, 0, static_cast<SIZE_T>(SharedLogTotalSize));
        if (view == nullptr) {
            CloseHandle(handle);
            continue;
        }
        mapping_handle = handle;
        mapping = view;
#else
#ifdef __ANDROID__
        const int fd = ::open(candidate.c_str(), O_CREAT | O_EXCL | O_RDWR, 0600);
#else
        const int fd = shm_open(candidate.c_str(), O_CREAT | O_EXCL | O_RDWR, 0600);
#endif
        if (fd == -1) {
            continue;
        }
        if (ftruncate(fd, static_cast<off_t>(SharedLogTotalSize)) != 0) {
            ::close(fd);
            UnlinkSharedObject(candidate);
            continue;
        }
        void* view = mmap(nullptr, SharedLogTotalSize, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
        ::close(fd);
        if (view == MAP_FAILED) {
            UnlinkSharedObject(candidate);
            continue;
        }
        mapping = view;
#endif
        mapping_size = SharedLogTotalSize;
        shared = true;
        name = std::move(candidate);
        std::memset(mapping, 0, mapping_size);
        header = static_cast<SharedLogHeader*>(mapping);
        InitializeHeader(header);
        next_sequence = 0;
        next_slot = 0;
        released_slot = 0;
        consumer_active = false;
        return true;
    }

    mapping = ::operator new(static_cast<std::size_t>(SharedLogTotalSize), std::align_val_t{64});
    mapping_size = SharedLogTotalSize;
    shared = false;
    name.clear();
    std::memset(mapping, 0, mapping_size);
    header = static_cast<SharedLogHeader*>(mapping);
    InitializeHeader(header);
    next_sequence = 0;
    next_slot = 0;
    released_slot = 0;
    consumer_active = false;
    return true;
}

void SharedLogWriter::Close() {
    if (mapping == nullptr) {
        return;
    }
#ifdef _WIN32
    UnmapViewOfFile(mapping);
    if (mapping_handle != nullptr) {
        CloseHandle(static_cast<HANDLE>(mapping_handle));
        mapping_handle = nullptr;
    }
    if (!shared) {
        ::operator delete(mapping, std::align_val_t{64});
    }
#else
    if (shared && !name.empty()) {
        UnlinkSharedObject(name);
    }
    if (shared) {
        munmap(mapping, mapping_size);
    } else {
        ::operator delete(mapping, std::align_val_t{64});
    }
#endif
    mapping = nullptr;
    mapping_size = 0;
    header = nullptr;
    shared = false;
    name.clear();
    next_sequence = 0;
    next_slot = 0;
    released_slot = 0;
    consumer_active = false;
}

bool SharedLogWriter::IsOpen() const {
    return header != nullptr;
}

bool SharedLogWriter::IsShared() const {
    return shared;
}

const std::string& SharedLogWriter::Name() const {
    return name;
}

u64 SharedLogWriter::NewestSequence() const {
    if (header == nullptr) {
        return 0;
    }
    return LoadAtomic(header->newest_sequence, std::memory_order_acquire);
}

void SharedLogWriter::WaitForSpace(std::unique_lock<std::mutex>& lock) {
    while (consumer_active &&
           next_slot - released_slot + SharedLogMaxChunksPerLine > SharedLogSlotCount) {
        space_cv.wait(lock);
    }
}

SharedLogSlot* SharedLogWriter::AcquireSlot(u64 sequence) {
    const u64 cursor = next_slot++;
    auto* slots = reinterpret_cast<SharedLogSlot*>(static_cast<std::byte*>(mapping) +
                                                   SharedLogSlotsOffset);
    SharedLogSlot* slot = &slots[cursor & (SharedLogSlotCount - 1)];
    StoreAtomic(slot->state, (sequence << 1) | 1, std::memory_order_relaxed);
    std::atomic_thread_fence(std::memory_order_release);
    return slot;
}

void SharedLogWriter::PublishSlot(SharedLogSlot* slot, u64 sequence, u64 slot_cursor,
                                  u32 chunk_index, u32 chunk_count, u32 length) {
    slot->slot_cursor = slot_cursor;
    slot->line_sequence = sequence;
    slot->chunk_index = chunk_index;
    slot->chunk_count = chunk_count;
    slot->length = length;
    StoreAtomic(slot->state, sequence << 1, std::memory_order_release);
}

bool SharedLogWriter::WriteLine(fmt::string_view format, fmt::format_args args) {
    if (header == nullptr) {
        return false;
    }

    std::unique_lock lock{producer_mutex};
    WaitForSpace(lock);

    const u64 sequence = next_sequence + 1;
    const u64 base_cursor = next_slot;
    SharedLogSlot* const first = AcquireSlot(sequence);
    const auto result = fmt::vformat_to_n(first->data, SharedLogChunkBytes, format, args);

    if (result.size <= SharedLogChunkBytes) {
        PublishSlot(first, sequence, base_cursor, 0, 1, static_cast<u32>(result.size));
        next_sequence = sequence;
        StoreAtomic(header->newest_sequence, sequence, std::memory_order_release);
        return true;
    }

    std::string text = fmt::vformat(format, args);
    const std::size_t max_bytes =
        static_cast<std::size_t>(SharedLogChunkBytes) * SharedLogMaxChunksPerLine;
    if (text.size() > max_bytes) {
        text.resize(max_bytes);
        text.back() = '\n';
    }
    const u32 chunk_count =
        static_cast<u32>((text.size() + SharedLogChunkBytes - 1) / SharedLogChunkBytes);
    std::array<SharedLogSlot*, SharedLogMaxChunksPerLine> chunks{};
    chunks[0] = first;
    for (u32 i = 1; i < chunk_count; ++i) {
        chunks[i] = AcquireSlot(sequence);
    }
    for (u32 i = 0; i < chunk_count; ++i) {
        const std::size_t offset = static_cast<std::size_t>(i) * SharedLogChunkBytes;
        const std::size_t length =
            (std::min)(static_cast<std::size_t>(SharedLogChunkBytes), text.size() - offset);
        std::memcpy(chunks[i]->data, text.data() + offset, length);
        PublishSlot(chunks[i], sequence, base_cursor + i, i, chunk_count,
                    static_cast<u32>(length));
    }
    next_sequence = sequence;
    StoreAtomic(header->newest_sequence, sequence, std::memory_order_release);
    return true;
}

void SharedLogWriter::SetConsumerActive(bool active) {
    std::scoped_lock lock{producer_mutex};
    consumer_active = active;
    if (!active) {
        space_cv.notify_all();
    }
}

bool SharedLogWriter::BeginBatch(u64 after_sequence, SharedLogBatch& batch) {
    batch = {};
    if (header == nullptr) {
        return false;
    }

    std::scoped_lock lock{producer_mutex};
    const u64 newest = LoadAtomic(header->newest_sequence, std::memory_order_relaxed);
    batch.newest_sequence = newest;
    batch.slot_end = next_slot;
    if (newest <= after_sequence) {
        return false;
    }

    struct ScannedChunk {
        u64 sequence;
        u32 chunk_index;
        u32 chunk_count;
        const SharedLogSlot* slot;
        u32 length;
    };
    std::vector<ScannedChunk> scanned;
    const auto* slots =
        reinterpret_cast<const SharedLogSlot*>(static_cast<const std::byte*>(mapping) +
                                               SharedLogSlotsOffset);
    for (u32 i = 0; i < SharedLogSlotCount; ++i) {
        const SharedLogSlot& slot = slots[i];
        const u64 state = LoadAtomic(slot.state, std::memory_order_relaxed);
        if (state == 0 || (state & 1) != 0) {
            continue;
        }
        const u64 sequence = state >> 1;
        if (sequence <= after_sequence || sequence > newest) {
            continue;
        }
        if (slot.line_sequence != sequence) {
            continue;
        }
        const u32 chunk_count = slot.chunk_count;
        const u32 chunk_index = slot.chunk_index;
        const u32 length = slot.length;
        if (chunk_count == 0 || chunk_count > SharedLogMaxChunksPerLine ||
            chunk_index >= chunk_count || length > SharedLogChunkBytes) {
            continue;
        }
        scanned.push_back({sequence, chunk_index, chunk_count, &slot, length});
    }
    if (scanned.empty()) {
        return true;
    }

    std::sort(scanned.begin(), scanned.end(), [](const ScannedChunk& a, const ScannedChunk& b) {
        if (a.sequence != b.sequence) {
            return a.sequence < b.sequence;
        }
        return a.chunk_index < b.chunk_index;
    });

    for (std::size_t pos = 0; pos < scanned.size();) {
        std::size_t end = pos + 1;
        while (end < scanned.size() && scanned[end].sequence == scanned[pos].sequence) {
            ++end;
        }
        const u64 sequence = scanned[pos].sequence;
        const u32 chunk_count = scanned[pos].chunk_count;
        bool complete = end - pos == chunk_count;
        for (u32 i = 0; complete && i < chunk_count; ++i) {
            const ScannedChunk& chunk = scanned[pos + i];
            complete = chunk.chunk_index == i && chunk.chunk_count == chunk_count;
        }
        if (complete) {
            const u32 first_chunk = static_cast<u32>(batch.chunks.size());
            for (u32 i = 0; i < chunk_count; ++i) {
                const ScannedChunk& chunk = scanned[pos + i];
                batch.chunks.push_back({chunk.slot, chunk.length});
            }
            batch.lines.push_back({sequence, first_chunk, chunk_count});
        }
        pos = end;
    }
    return true;
}

void SharedLogWriter::ReleaseThrough(u64 slot_end) {
    std::scoped_lock lock{producer_mutex};
    const u64 clamped = (std::min)(slot_end, next_slot);
    if (clamped > released_slot) {
        released_slot = clamped;
        space_cv.notify_all();
    }
}

SharedLogReader::~SharedLogReader() {
    Close();
}

bool SharedLogReader::Open(std::string object_name) {
    Close();
    if (object_name.empty()) {
        return false;
    }
#ifdef _WIN32
    const auto wide_name = WidenName(object_name);
    HANDLE handle = OpenFileMappingW(FILE_MAP_ALL_ACCESS, FALSE, wide_name.c_str());
    if (handle == nullptr) {
        return false;
    }
    void* view =
        MapViewOfFile(handle, FILE_MAP_ALL_ACCESS, 0, 0, static_cast<SIZE_T>(SharedLogTotalSize));
    if (view == nullptr) {
        CloseHandle(handle);
        return false;
    }
    mapping_handle = handle;
    mapping = view;
#else
#ifdef __ANDROID__
    const int fd = ::open(object_name.c_str(), O_RDWR);
#else
    const int fd = shm_open(object_name.c_str(), O_RDWR, 0);
#endif
    if (fd == -1) {
        return false;
    }
    struct stat info {};
    if (fstat(fd, &info) != 0 || static_cast<u64>(info.st_size) < SharedLogTotalSize) {
        ::close(fd);
        return false;
    }
    void* view =
        mmap(nullptr, SharedLogTotalSize, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    ::close(fd);
    if (view == MAP_FAILED) {
        return false;
    }
    mapping = view;
#endif
    mapping_size = SharedLogTotalSize;
    header = static_cast<const SharedLogHeader*>(mapping);
    if (!ValidateHeader(header)) {
        Close();
        return false;
    }
    slots = reinterpret_cast<const SharedLogSlot*>(static_cast<const std::byte*>(mapping) +
                                                   SharedLogSlotsOffset);
    name = std::move(object_name);
    return true;
}

void SharedLogReader::Close() {
    if (mapping != nullptr) {
#ifdef _WIN32
        UnmapViewOfFile(mapping);
        if (mapping_handle != nullptr) {
            CloseHandle(static_cast<HANDLE>(mapping_handle));
            mapping_handle = nullptr;
        }
#else
        munmap(mapping, mapping_size);
#endif
    }
    mapping = nullptr;
    mapping_size = 0;
    header = nullptr;
    slots = nullptr;
    name.clear();
}

bool SharedLogReader::IsOpen() const {
    return header != nullptr;
}

u64 SharedLogReader::NewestSequence() const {
    if (header == nullptr) {
        return 0;
    }
    return LoadAtomic(header->newest_sequence, std::memory_order_acquire);
}

std::vector<RingLine> SharedLogReader::Read(u64 after_sequence) const {
    std::vector<RingLine> result;
    if (header == nullptr) {
        return result;
    }
    const u64 newest = NewestSequence();
    if (newest <= after_sequence) {
        return result;
    }

    struct ScannedChunk {
        u64 sequence;
        u32 chunk_index;
        u32 chunk_count;
        std::string text;
    };
    std::vector<ScannedChunk> chunks;
    for (u32 i = 0; i < SharedLogSlotCount; ++i) {
        const SharedLogSlot& slot = slots[i];
        for (int attempt = 0; attempt < 4; ++attempt) {
            const u64 s1 = LoadAtomic(slot.state, std::memory_order_acquire);
            if (s1 == 0 || (s1 & 1) != 0) {
                break;
            }
            const u64 sequence = s1 >> 1;
            if (sequence <= after_sequence || sequence > newest) {
                break;
            }
            if (slot.line_sequence != sequence) {
                continue;
            }
            const u32 chunk_count = slot.chunk_count;
            const u32 chunk_index = slot.chunk_index;
            const u32 length = slot.length;
            if (chunk_count == 0 || chunk_count > SharedLogMaxChunksPerLine ||
                chunk_index >= chunk_count || length > SharedLogChunkBytes) {
                break;
            }
            std::string text{slot.data, length};
            std::atomic_thread_fence(std::memory_order_acquire);
            if (LoadAtomic(slot.state, std::memory_order_relaxed) == s1) {
                chunks.push_back({sequence, chunk_index, chunk_count, std::move(text)});
                break;
            }
        }
    }
    if (chunks.empty()) {
        return result;
    }

    std::sort(chunks.begin(), chunks.end(), [](const ScannedChunk& a, const ScannedChunk& b) {
        if (a.sequence != b.sequence) {
            return a.sequence < b.sequence;
        }
        return a.chunk_index < b.chunk_index;
    });

    for (std::size_t pos = 0; pos < chunks.size();) {
        std::size_t end = pos + 1;
        while (end < chunks.size() && chunks[end].sequence == chunks[pos].sequence) {
            ++end;
        }
        const u32 chunk_count = chunks[pos].chunk_count;
        bool complete = end - pos == chunk_count;
        std::size_t total_size = 0;
        for (u32 i = 0; complete && i < chunk_count; ++i) {
            const ScannedChunk& chunk = chunks[pos + i];
            complete = chunk.chunk_index == i && chunk.chunk_count == chunk_count;
            total_size += chunk.text.size();
        }
        if (complete) {
            std::string text;
            text.reserve(total_size);
            for (u32 i = 0; i < chunk_count; ++i) {
                text += chunks[pos + i].text;
            }
            if (!text.empty() && text.back() == '\n') {
                text.pop_back();
            }
            result.push_back({chunks[pos].sequence, std::move(text)});
        }
        pos = end;
    }
    return result;
}

}

#endif
