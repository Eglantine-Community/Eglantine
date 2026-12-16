// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#ifdef _WIN32

#include <windows.h>

#include "common/srw_shared_mutex.h"

namespace Common {

static_assert(sizeof(SRWLOCK) == sizeof(void*));

static PSRWLOCK Srw(void*& storage) {
    return reinterpret_cast<PSRWLOCK>(&storage);
}

void SharedMutex::lock() {
    AcquireSRWLockExclusive(Srw(srw));
}
bool SharedMutex::try_lock() {
    return TryAcquireSRWLockExclusive(Srw(srw)) != 0;
}
void SharedMutex::unlock() {
    ReleaseSRWLockExclusive(Srw(srw));
}
void SharedMutex::lock_shared() {
    AcquireSRWLockShared(Srw(srw));
}
bool SharedMutex::try_lock_shared() {
    return TryAcquireSRWLockShared(Srw(srw)) != 0;
}
void SharedMutex::unlock_shared() {
    ReleaseSRWLockShared(Srw(srw));
}

} // namespace Common

#endif
