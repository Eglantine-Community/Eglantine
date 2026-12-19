// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "common/log_shm.h"

#include <algorithm>
#include <atomic>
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

static_assert(sizeof(Common::Log::SharedLogState) == 64);
static_assert(sizeof(Common::Log::SharedLogSlot) == 4112);
static_assert(std::atomic_ref<u64>::is_always_lock_free);

namespace Common::Log {

namespace {

u64 LoadAtomic(const u64& value, std::memory_order order) {
    return std::atomic_ref<u64>(const_cast<u64&>(value)).load(order);
}

void StoreAtomic(u64& value, u64 new_value, std::memory_order order) {
    std::atomic_ref<u64>(value).store(new_value, order);
}

SharedLogSlot* SlotsFrom(void* base) {
    return reinterpret_cast<SharedLogSlot*>(static_cast<std::byte*>(base) +
                                            SharedLogSlotsOffset);
}

const SharedLogSlot* SlotsFrom(const void* base) {
    return reinterpret_cast<const SharedLogSlot*>(static_cast<const std::byte*>(base) +
                                                  SharedLogSlotsOffset);
}

SharedLogSlot& SlotFor(SharedLogSlot* slots, u64 sequence) {
    return slots[(sequence - 1) & (SharedLogSlotCount - 1)];
}

const SharedLogSlot& SlotFor(const SharedLogSlot* slots, u64 sequence) {
    return slots[(sequence - 1) & (SharedLogSlotCount - 1)];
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
        state = static_cast<SharedLogState*>(mapping);
        consumer_active = false;
        return true;
    }

    mapping = ::operator new(static_cast<std::size_t>(SharedLogTotalSize), std::align_val_t{64});
    mapping_size = SharedLogTotalSize;
    shared = false;
    name.clear();
    std::memset(mapping, 0, mapping_size);
    state = static_cast<SharedLogState*>(mapping);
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
    state = nullptr;
    shared = false;
    name.clear();
    consumer_active = false;
}

bool SharedLogWriter::IsOpen() const {
    return state != nullptr;
}

bool SharedLogWriter::IsShared() const {
    return shared;
}

const std::string& SharedLogWriter::Name() const {
    return name;
}

u64 SharedLogWriter::NewestSequence() const {
    if (state == nullptr) {
        return 0;
    }
    return LoadAtomic(state->write_sequence, std::memory_order_acquire);
}

void SharedLogWriter::WaitForSpace(std::unique_lock<std::mutex>& lock) {
    while (consumer_active) {
        const u64 written = LoadAtomic(state->write_sequence, std::memory_order_relaxed);
        const u64 released = LoadAtomic(state->released_sequence, std::memory_order_relaxed);
        if (written - released < SharedLogSlotCount) {
            return;
        }
        space_cv.wait(lock);
    }
}

bool SharedLogWriter::WriteLine(fmt::string_view format, fmt::format_args args) {
    if (state == nullptr) {
        return false;
    }

    std::unique_lock lock{producer_mutex};
    WaitForSpace(lock);

    const u64 sequence = LoadAtomic(state->write_sequence, std::memory_order_relaxed) + 1;
    SharedLogSlot& slot = SlotFor(SlotsFrom(mapping), sequence);
    StoreAtomic(slot.sequence, 0, std::memory_order_release);
    const auto result = fmt::vformat_to_n(slot.data, SharedLogPacketBytes, format, args);
    if (result.size <= SharedLogPacketBytes) {
        slot.length = static_cast<u32>(result.size);
    } else {
        std::string text = fmt::vformat(format, args);
        if (text.size() > SharedLogPacketBytes) {
            text.resize(SharedLogPacketBytes);
            text.back() = '\n';
        }
        std::memcpy(slot.data, text.data(), text.size());
        slot.length = static_cast<u32>(text.size());
    }
    StoreAtomic(slot.sequence, sequence, std::memory_order_release);
    StoreAtomic(state->write_sequence, sequence, std::memory_order_release);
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
    if (state == nullptr) {
        return false;
    }

    std::scoped_lock lock{producer_mutex};
    const u64 newest = LoadAtomic(state->write_sequence, std::memory_order_relaxed);
    batch.newest_sequence = newest;
    if (newest <= after_sequence) {
        return false;
    }

    const u64 oldest =
        newest >= SharedLogSlotCount ? newest - SharedLogSlotCount + 1 : 1;
    const u64 begin = (std::max)(after_sequence + 1, oldest);
    const SharedLogSlot* slots = SlotsFrom(static_cast<const void*>(mapping));
    for (u64 sequence = begin; sequence <= newest; ++sequence) {
        const SharedLogSlot& slot = SlotFor(slots, sequence);
        if (LoadAtomic(slot.sequence, std::memory_order_relaxed) != sequence) {
            continue;
        }
        const u32 length = slot.length;
        if (length > SharedLogPacketBytes) {
            continue;
        }
        batch.lines.push_back({&slot, length});
    }
    return true;
}

void SharedLogWriter::Release(u64 sequence) {
    std::scoped_lock lock{producer_mutex};
    if (state == nullptr) {
        return;
    }
    const u64 written = LoadAtomic(state->write_sequence, std::memory_order_relaxed);
    const u64 target = (std::min)(sequence, written);
    if (target > LoadAtomic(state->released_sequence, std::memory_order_relaxed)) {
        StoreAtomic(state->released_sequence, target, std::memory_order_release);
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
    state = static_cast<const SharedLogState*>(mapping);
    slots = SlotsFrom(static_cast<const void*>(mapping));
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
    state = nullptr;
    slots = nullptr;
    name.clear();
}

bool SharedLogReader::IsOpen() const {
    return state != nullptr;
}

u64 SharedLogReader::NewestSequence() const {
    if (state == nullptr) {
        return 0;
    }
    return LoadAtomic(state->write_sequence, std::memory_order_acquire);
}

std::vector<RingLine> SharedLogReader::Read(u64 after_sequence) const {
    std::vector<RingLine> result;
    if (state == nullptr) {
        return result;
    }
    const u64 newest = NewestSequence();
    if (newest <= after_sequence) {
        return result;
    }

    const u64 oldest =
        newest >= SharedLogSlotCount ? newest - SharedLogSlotCount + 1 : 1;
    const u64 begin = (std::max)(after_sequence + 1, oldest);
    for (u64 sequence = begin; sequence <= newest; ++sequence) {
        const SharedLogSlot& slot = SlotFor(slots, sequence);
        for (int attempt = 0; attempt < 4; ++attempt) {
            if (LoadAtomic(slot.sequence, std::memory_order_acquire) != sequence) {
                break;
            }
            const u32 length = slot.length;
            if (length > SharedLogPacketBytes) {
                break;
            }
            std::string text{slot.data, length};
            std::atomic_thread_fence(std::memory_order_acquire);
            if (LoadAtomic(slot.sequence, std::memory_order_relaxed) != sequence) {
                continue;
            }
            if (!text.empty() && text.back() == '\n') {
                text.pop_back();
            }
            result.push_back({sequence, std::move(text)});
            break;
        }
    }
    return result;
}

}

#endif
