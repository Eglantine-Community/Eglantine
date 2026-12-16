// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <shared_mutex>

namespace Common {

/// A reader/writer lock for hot paths. On Windows it is a slim reader/writer lock (SRWLOCK):
/// shared acquisitions do not serialise on an inner mutex as libc++'s std::shared_mutex does (a
/// mutex plus condition variables), which made concurrent readers on every emulated core wait on
/// each other. Elsewhere it is std::shared_mutex. Works with std::unique_lock and std::shared_lock.
#ifdef _WIN32
class SharedMutex {
public:
    SharedMutex() = default;
    SharedMutex(const SharedMutex&) = delete;
    SharedMutex& operator=(const SharedMutex&) = delete;

    void lock();
    bool try_lock();
    void unlock();
    void lock_shared();
    bool try_lock_shared();
    void unlock_shared();

private:
    void* srw = nullptr; ///< an SRWLOCK (one pointer, SRWLOCK_INIT is null)
};
#else
using SharedMutex = std::shared_mutex;
#endif

} // namespace Common
