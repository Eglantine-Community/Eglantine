/* win9x.h - the win32 resolute's NT 6 primitives in the calls of Windows 98 (XSPE_PLATFORM=win32 with XSPE_WIN32_OS
 * win98se: CTIL_WIN32_9X, cmake/win32plat.cmake). Included by win32.h after windows.h; nothing in a build for
 * Windows 2000 or later.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Windows 98's kernel32 has no slim reader/writer lock, no condition variable, no one-time initialisation and no
 * vectored exception handler (NT 6 and NT 5.1). The resolute's calls keep their names, and each name is given here as
 * a macro to a function of this file over what Windows 98 has [W32-9X]:
 *
 *   SRWLOCK             a lock word in the SRWLOCK's pointer, taken by a locked compare-and-exchange: shared and
 *                       exclusive alike (the resolute takes no lock shared that it holds long), a wait by Sleep(0)
 *                       and then Sleep(1) (one CPU: a spin only gives the holder's time away)
 *   CONDITION_VARIABLE  a count of waiters and a semaphore, made at the first wait and kept in the pointer
 *                       (CONDITION_VARIABLE_INIT and InitializeConditionVariable leave it 0): a waiter counts itself
 *                       before it lets the lock go, so that no wake is lost; a waiter that times out takes its count
 *                       back, or the token that a wake gave it. A wake can wake a thread that did not wait first: a
 *                       wait that returns is a hint, as Windows's own is
 *   INIT_ONCE           0 not run, 1 running, 2 done, in its pointer: one caller runs the function, the others wait
 *   AddVectoredExceptionHandler  the handlers in a table, called in order by one unhandled-exception filter
 *                       (SetUnhandledExceptionFilter), which calls the filter it replaced when none continues. Every
 *                       thread of the kit is Windows's (CreateThread) and has no frame of its own, so each fault
 *                       reaches it, as a first-chance handler would see it
 *   UnmapViewOfFileEx   UnmapViewOfFile: its one flag, MEM_PRESERVE_PLACEHOLDER, is for a placeholder, which a
 *                       Windows 98 build never makes (VirtualAlloc2 is Windows 10's, and win32.c asks for it first)
 *   TryAcquireSRWLockExclusive  one compare-and-exchange
 *   GetFileSizeEx       GetFileSize with its high half
 *   ReadFile, WriteFile at an OVERLAPPED's offset  SetFilePointer, then the call, under one lock (below)
 *   the W calls of paths, and msvcrt.dll's _w calls  the A calls in the ANSI code page (below)
 *   USER's W calls of a window (window/winwin.c)  its A calls (below)
 *   _putenv_s           _putenv */
#ifndef CTIL_WIN9X_H
#define CTIL_WIN9X_H

#ifdef CTIL_WIN32_9X

#include <stdint.h>

/* ---- the lock ---- */
static inline BOOLEAN w9x_lock_try(PSRWLOCK l)
{
	return InterlockedCompareExchange((volatile LONG *)&l->Ptr, 1, 0) == 0;
}

static inline void w9x_lock(PSRWLOCK l)
{
	unsigned k = 0;
	while (!w9x_lock_try(l))
		Sleep(++k < 16u ? 0u : 1u);
}

static inline void w9x_unlock(PSRWLOCK l)
{
	InterlockedExchange((volatile LONG *)&l->Ptr, 0);
}

#define AcquireSRWLockExclusive w9x_lock
#define AcquireSRWLockShared w9x_lock
#define ReleaseSRWLockExclusive w9x_unlock
#define ReleaseSRWLockShared w9x_unlock
#define TryAcquireSRWLockExclusive w9x_lock_try
#define TryAcquireSRWLockShared w9x_lock_try
#define InitializeSRWLock(l) ((void)((l)->Ptr = NULL))

/* ---- the condition variable ---- */
struct w9x_cv {
	volatile LONG waiters;
	HANDLE sem;
};

static inline struct w9x_cv *w9x_cv_of(PCONDITION_VARIABLE cv)
{
	struct w9x_cv *c = (struct w9x_cv *)cv->Ptr, *n;
	if (c)
		return c;
	n = (struct w9x_cv *)HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY, sizeof *n);
	if (!n)
		return NULL;
	n->sem = CreateSemaphoreA(NULL, 0, 0x7FFFFFFF, NULL);
	if (!n->sem) {
		HeapFree(GetProcessHeap(), 0, n);
		return NULL;
	}
	c = (struct w9x_cv *)InterlockedCompareExchangePointer(&cv->Ptr, n, NULL);
	if (c) {
		CloseHandle(n->sem);
		HeapFree(GetProcessHeap(), 0, n);
		return c;
	}
	return n;
}

/* one count taken back from WAITERS when it has one: 1, else 0 (a wake took it first) */
static inline int w9x_cv_take(struct w9x_cv *c)
{
	LONG w;
	do {
		w = c->waiters;
		if (w <= 0)
			return 0;
	} while (InterlockedCompareExchange(&c->waiters, w - 1, w) != w);
	return 1;
}

/* the wait between the lock's release and its taking again (LEAVE, ENTER on ARG) */
static inline BOOL w9x_cv_wait(PCONDITION_VARIABLE cv, DWORD ms, void (*leave)(void *), void (*enter)(void *),
			       void *arg)
{
	struct w9x_cv *c = w9x_cv_of(cv);
	DWORD r;
	if (!c) {
		SetLastError(ERROR_NOT_ENOUGH_MEMORY);
		return FALSE;
	}
	InterlockedIncrement(&c->waiters);
	leave(arg);
	r = WaitForSingleObject(c->sem, ms);
	if (r != WAIT_OBJECT_0 && !w9x_cv_take(c)) {
		/* a wake counted this waiter out and gave a token: take it, so that the next waiter does not get it */
		WaitForSingleObject(c->sem, INFINITE);
		r = WAIT_OBJECT_0;
	}
	enter(arg);
	if (r != WAIT_OBJECT_0) {
		SetLastError(ERROR_TIMEOUT);
		return FALSE;
	}
	return TRUE;
}

static inline void w9x_cs_leave(void *a)
{
	LeaveCriticalSection((LPCRITICAL_SECTION)a);
}
static inline void w9x_cs_enter(void *a)
{
	EnterCriticalSection((LPCRITICAL_SECTION)a);
}
static inline void w9x_srw_leave(void *a)
{
	w9x_unlock((PSRWLOCK)a);
}
static inline void w9x_srw_enter(void *a)
{
	w9x_lock((PSRWLOCK)a);
}

static inline BOOL w9x_cv_sleep_cs(PCONDITION_VARIABLE cv, PCRITICAL_SECTION cs, DWORD ms)
{
	return w9x_cv_wait(cv, ms, w9x_cs_leave, w9x_cs_enter, cs);
}

static inline BOOL w9x_cv_sleep_srw(PCONDITION_VARIABLE cv, PSRWLOCK l, DWORD ms, ULONG flags)
{
	(void)flags;
	return w9x_cv_wait(cv, ms, w9x_srw_leave, w9x_srw_enter, l);
}

static inline void w9x_cv_wake(PCONDITION_VARIABLE cv)
{
	struct w9x_cv *c = (struct w9x_cv *)cv->Ptr;
	if (c && w9x_cv_take(c))
		ReleaseSemaphore(c->sem, 1, NULL);
}

static inline void w9x_cv_wake_all(PCONDITION_VARIABLE cv)
{
	struct w9x_cv *c = (struct w9x_cv *)cv->Ptr;
	LONG n;
	if (!c)
		return;
	n = InterlockedExchange(&c->waiters, 0);
	if (n > 0)
		ReleaseSemaphore(c->sem, n, NULL);
}

#define InitializeConditionVariable(cv) ((void)((cv)->Ptr = NULL))
#define SleepConditionVariableCS w9x_cv_sleep_cs
#define SleepConditionVariableSRW w9x_cv_sleep_srw
#define WakeConditionVariable w9x_cv_wake
#define WakeAllConditionVariable w9x_cv_wake_all

/* ---- one-time initialisation ---- */
static inline BOOL w9x_once(PINIT_ONCE once, PINIT_ONCE_FN fn, PVOID param, LPVOID *ctx)
{
	volatile LONG *s = (volatile LONG *)&once->Ptr;
	LONG was = InterlockedCompareExchange(s, 1, 0);
	if (was == 0) {
		BOOL ok = fn(once, param, ctx);
		InterlockedExchange(s, ok ? 2 : 0);
		return ok;
	}
	while (*s != 2) {
		if (*s == 0)
			return w9x_once(once, fn, param, ctx);
		Sleep(1);
	}
	return TRUE;
}

#define InitOnceExecuteOnce w9x_once

/* ---- the vectored exception handlers ---- */
#define W9X_VEH_MAX 8

static PVECTORED_EXCEPTION_HANDLER w9x_veh[W9X_VEH_MAX];
static volatile LONG w9x_veh_n;
static LPTOP_LEVEL_EXCEPTION_FILTER w9x_veh_prev;

static LONG WINAPI w9x_veh_filter(EXCEPTION_POINTERS *ep)
{
	LONG i, n = w9x_veh_n;
	for (i = 0; i < n; i++) {
		if (w9x_veh[i] && w9x_veh[i](ep) == EXCEPTION_CONTINUE_EXECUTION)
			return EXCEPTION_CONTINUE_EXECUTION;
	}
	return w9x_veh_prev ? w9x_veh_prev(ep) : EXCEPTION_CONTINUE_SEARCH;
}

/* FIRST (call it before the others) as Windows takes it */
static inline PVOID w9x_add_veh(ULONG first, PVECTORED_EXCEPTION_HANDLER h)
{
	LONG n = w9x_veh_n, i;
	if (n >= W9X_VEH_MAX)
		return NULL;
	if (n == 0)
		w9x_veh_prev = SetUnhandledExceptionFilter(w9x_veh_filter);
	if (first) {
		for (i = n; i > 0; i--)
			w9x_veh[i] = w9x_veh[i - 1];
		w9x_veh[0] = h;
	} else {
		w9x_veh[n] = h;
	}
	InterlockedIncrement(&w9x_veh_n);
	return (PVOID)h;
}

#define AddVectoredExceptionHandler w9x_add_veh

/* ---- threads ---- */
/* CreateThread with no place for the thread's id (lpThreadId NULL) fails with error 87 (ERROR_INVALID_PARAMETER)
   on Windows 98, at every stack size [W32-9X]: the id goes to a local when the caller gives none */
static inline HANDLE w9x_create_thread(LPSECURITY_ATTRIBUTES sa, SIZE_T stack, LPTHREAD_START_ROUTINE fn, LPVOID arg,
				       DWORD flags, LPDWORD id)
{
	DWORD own;
	return CreateThread(sa, stack, fn, arg, flags, id ? id : &own);
}

#define CreateThread w9x_create_thread

/* ---- files ---- */
/* GetFileSizeEx is Windows 2000's: GetFileSize, with its high half */
static inline BOOL w9x_file_size(HANDLE h, PLARGE_INTEGER sz)
{
	DWORD hi = 0, lo = GetFileSize(h, &hi);
	if (lo == INVALID_FILE_SIZE && GetLastError() != NO_ERROR)
		return FALSE;
	sz->LowPart = lo;
	sz->HighPart = (LONG)hi;
	return TRUE;
}

#define GetFileSizeEx w9x_file_size

/* A ReadFile or WriteFile with an OVERLAPPED on a handle that is not overlapped is NT's positioned I/O: at the
 * OVERLAPPED's offset, the call returning with the bytes. Windows 98 refuses an OVERLAPPED for a file
 * (ERROR_INVALID_PARAMETER) and has no overlapped file. So the offset is set (SetFilePointer) and the call made with
 * none, the two under one lock, as one positioned call: the file's own pointer is the one thing they share. A read
 * past the end gives 0 bytes and TRUE on Windows 98; NT's ERROR_HANDLE_EOF is the same to its callers (filerd.h).
 * A call with no OVERLAPPED is Windows's own. An OVERLAPPED with an event is an overlapped call, which this build
 * never makes */
static SRWLOCK w9x_io_lock = SRWLOCK_INIT;

static inline BOOL w9x_at(HANDLE h, LPOVERLAPPED ov)
{
	LONG hi = (LONG)ov->OffsetHigh;
	DWORD lo;
	SetLastError(NO_ERROR);
	lo = SetFilePointer(h, (LONG)ov->Offset, &hi, FILE_BEGIN);
	return !(lo == INVALID_SET_FILE_POINTER && GetLastError() != NO_ERROR);
}

static inline BOOL w9x_read(HANDLE h, LPVOID buf, DWORD n, LPDWORD got, LPOVERLAPPED ov)
{
	BOOL ok;
	DWORD k = 0;
	if (!ov)
		return ReadFile(h, buf, n, got, NULL);
	w9x_lock(&w9x_io_lock);
	ok = w9x_at(h, ov) && ReadFile(h, buf, n, &k, NULL);
	w9x_unlock(&w9x_io_lock);
	ov->InternalHigh = k;
	if (got)
		*got = k;
	return ok;
}

static inline BOOL w9x_write(HANDLE h, LPCVOID buf, DWORD n, LPDWORD put, LPOVERLAPPED ov)
{
	BOOL ok;
	DWORD k = 0;
	if (!ov)
		return WriteFile(h, buf, n, put, NULL);
	w9x_lock(&w9x_io_lock);
	ok = w9x_at(h, ov) && WriteFile(h, buf, n, &k, NULL);
	w9x_unlock(&w9x_io_lock);
	ov->InternalHigh = k;
	if (put)
		*put = k;
	return ok;
}

#define ReadFile w9x_read
#define WriteFile w9x_write

/* ---- maps ---- */
#define UnmapViewOfFileEx(base, flags) UnmapViewOfFile(base)

/* ---- paths: the W calls in the ANSI code page ----
 * Windows 98 has the W calls of kernel32 as stubs that fail (ERROR_CALL_NOT_IMPLEMENTED), and msvcrt.dll's _w calls
 * over them fail too [W32-9X]. win32.c makes each path wide (win32_wide_path); here each W call takes it back to the
 * ANSI code page (CP_ACP, the code page of Windows 98's file system) and makes the A call. A character that the
 * code page has not is refused (ERROR_NO_UNICODE_TRANSLATION, ENOENT), never replaced by another. The \\?\ form of a
 * long path is NT's: Windows 98 has MAX_PATH (260) bytes and no more, and a longer path is refused
 * (ERROR_FILENAME_EXCED_RANGE, ENAMETOOLONG). */
#include <direct.h>
#include <errno.h>
#include <io.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <wchar.h>

/* W as ANSI into A (MAX_PATH bytes): 1, else 0 with the error set */
static inline int w9x_ansi(LPCWSTR w, char *a)
{
	BOOL lost = FALSE;
	int n;
	if (!wcsncmp(w, L"\\\\?\\", 4)) {
		SetLastError(ERROR_FILENAME_EXCED_RANGE);
		errno = ENAMETOOLONG;
		return 0;
	}
	n = WideCharToMultiByte(CP_ACP, 0, w, -1, a, MAX_PATH, NULL, &lost);
	if (n == 0 || lost) {
		SetLastError(n == 0 ? ERROR_FILENAME_EXCED_RANGE : ERROR_NO_UNICODE_TRANSLATION);
		errno = n == 0 ? ENAMETOOLONG : ENOENT;
		return 0;
	}
	return 1;
}

/* A back to W (CAP characters) */
static inline void w9x_wide(const char *a, LPWSTR w, int cap)
{
	if (MultiByteToWideChar(CP_ACP, 0, a, -1, w, cap) == 0 && cap > 0)
		w[0] = 0;
}

static inline HANDLE w9x_CreateFileW(LPCWSTR p, DWORD acc, DWORD share, LPSECURITY_ATTRIBUTES sa, DWORD disp,
				     DWORD flags, HANDLE tmpl)
{
	char a[MAX_PATH];
	return w9x_ansi(p, a) ? CreateFileA(a, acc, share, sa, disp, flags, tmpl) : INVALID_HANDLE_VALUE;
}

static inline DWORD w9x_GetFileAttributesW(LPCWSTR p)
{
	char a[MAX_PATH];
	return w9x_ansi(p, a) ? GetFileAttributesA(a) : INVALID_FILE_ATTRIBUTES;
}

static inline BOOL w9x_GetFileAttributesExW(LPCWSTR p, GET_FILEEX_INFO_LEVELS lvl, LPVOID info)
{
	char a[MAX_PATH];
	return w9x_ansi(p, a) && GetFileAttributesExA(a, lvl, info);
}

static inline BOOL w9x_CreateDirectoryW(LPCWSTR p, LPSECURITY_ATTRIBUTES sa)
{
	char a[MAX_PATH];
	return w9x_ansi(p, a) && CreateDirectoryA(a, sa);
}

static inline BOOL w9x_DeleteFileW(LPCWSTR p)
{
	char a[MAX_PATH];
	return w9x_ansi(p, a) && DeleteFileA(a);
}

static inline BOOL w9x_RemoveDirectoryW(LPCWSTR p)
{
	char a[MAX_PATH];
	return w9x_ansi(p, a) && RemoveDirectoryA(a);
}

/* MoveFileEx is NT's: MoveFile, with the old file deleted first for MOVEFILE_REPLACE_EXISTING (not atomic: Windows
 * 98 has no such rename); MOVEFILE_COPY_ALLOWED and the others are refused */
static inline BOOL w9x_MoveFileExW(LPCWSTR from, LPCWSTR to, DWORD flags)
{
	char a[MAX_PATH], b[MAX_PATH];
	if (flags & ~(DWORD)MOVEFILE_REPLACE_EXISTING) {
		SetLastError(ERROR_INVALID_PARAMETER);
		return FALSE;
	}
	if (!w9x_ansi(from, a) || !w9x_ansi(to, b))
		return FALSE;
	if ((flags & MOVEFILE_REPLACE_EXISTING) && GetFileAttributesA(b) != INVALID_FILE_ATTRIBUTES && !DeleteFileA(b))
		return FALSE;
	return MoveFileA(a, b);
}

static inline DWORD w9x_GetFullPathNameW(LPCWSTR p, DWORD cap, LPWSTR out, LPWSTR *part)
{
	char a[MAX_PATH], full[MAX_PATH];
	DWORD n;
	if (part)
		*part = NULL;
	if (!w9x_ansi(p, a))
		return 0;
	n = GetFullPathNameA(a, MAX_PATH, full, NULL);
	if (n == 0 || n >= MAX_PATH)
		return 0;
	n = (DWORD)MultiByteToWideChar(CP_ACP, 0, full, -1, NULL, 0);
	if (n > cap || !out)
		return n;
	w9x_wide(full, out, (int)cap);
	return n - 1u;
}

static inline void w9x_find_wide(const WIN32_FIND_DATAA *a, WIN32_FIND_DATAW *w)
{
	w->dwFileAttributes = a->dwFileAttributes;
	w->ftCreationTime = a->ftCreationTime;
	w->ftLastAccessTime = a->ftLastAccessTime;
	w->ftLastWriteTime = a->ftLastWriteTime;
	w->nFileSizeHigh = a->nFileSizeHigh;
	w->nFileSizeLow = a->nFileSizeLow;
	w->dwReserved0 = a->dwReserved0;
	w->dwReserved1 = a->dwReserved1;
	w9x_wide(a->cFileName, w->cFileName, MAX_PATH);
	w9x_wide(a->cAlternateFileName, w->cAlternateFileName, 14);
}

static inline HANDLE w9x_FindFirstFileW(LPCWSTR p, WIN32_FIND_DATAW *w)
{
	char a[MAX_PATH];
	WIN32_FIND_DATAA fa;
	HANDLE h;
	if (!w9x_ansi(p, a))
		return INVALID_HANDLE_VALUE;
	h = FindFirstFileA(a, &fa);
	if (h != INVALID_HANDLE_VALUE)
		w9x_find_wide(&fa, w);
	return h;
}

static inline BOOL w9x_FindNextFileW(HANDLE h, WIN32_FIND_DATAW *w)
{
	WIN32_FIND_DATAA fa;
	if (!FindNextFileA(h, &fa))
		return FALSE;
	w9x_find_wide(&fa, w);
	return TRUE;
}

static inline HANDLE w9x_CreateFileMappingW(HANDLE f, LPSECURITY_ATTRIBUTES sa, DWORD prot, DWORD hi, DWORD lo,
					    LPCWSTR name)
{
	char a[MAX_PATH];
	if (name && !w9x_ansi(name, a))
		return NULL;
	return CreateFileMappingA(f, sa, prot, hi, lo, name ? a : NULL);
}

static inline HANDLE w9x_CreateEventW(LPSECURITY_ATTRIBUTES sa, BOOL manual, BOOL initial, LPCWSTR name)
{
	char a[MAX_PATH];
	if (name && !w9x_ansi(name, a))
		return NULL;
	return CreateEventA(sa, manual, initial, name ? a : NULL);
}

static inline HMODULE w9x_LoadLibraryW(LPCWSTR p)
{
	char a[MAX_PATH];
	return w9x_ansi(p, a) ? LoadLibraryA(a) : NULL;
}

static inline HMODULE w9x_GetModuleHandleW(LPCWSTR p)
{
	char a[MAX_PATH];
	if (!p)
		return GetModuleHandleA(NULL);
	return w9x_ansi(p, a) ? GetModuleHandleA(a) : NULL;
}

#define CreateFileW w9x_CreateFileW
#define GetFileAttributesW w9x_GetFileAttributesW
#define GetFileAttributesExW w9x_GetFileAttributesExW
#define CreateDirectoryW w9x_CreateDirectoryW
#define DeleteFileW w9x_DeleteFileW
#define RemoveDirectoryW w9x_RemoveDirectoryW
#define MoveFileExW w9x_MoveFileExW
#define GetFullPathNameW w9x_GetFullPathNameW
#define FindFirstFileW w9x_FindFirstFileW
#define FindNextFileW w9x_FindNextFileW
#define CreateFileMappingW w9x_CreateFileMappingW
#define CreateEventW w9x_CreateEventW
#define LoadLibraryW w9x_LoadLibraryW
#define GetModuleHandleW w9x_GetModuleHandleW

/* msvcrt.dll's _w calls, by its A calls. _stat64 is msvcrt 7's: Windows 98 SE's msvcrt.dll (6.1) has _stati64, whose
 * times are 32 bits; they are widened */
static inline int w9x_wstat64(const wchar_t *p, struct _stat64 *st)
{
	char a[MAX_PATH];
	struct _stati64 s;
	if (!w9x_ansi(p, a))
		return -1;
	if (_stati64(a, &s) != 0)
		return -1;
	memset(st, 0, sizeof *st);
	st->st_dev = s.st_dev;
	st->st_ino = s.st_ino;
	st->st_mode = s.st_mode;
	st->st_nlink = s.st_nlink;
	st->st_uid = s.st_uid;
	st->st_gid = s.st_gid;
	st->st_rdev = s.st_rdev;
	st->st_size = s.st_size;
	st->st_atime = (__time64_t)(uint32_t)s.st_atime;
	st->st_mtime = (__time64_t)(uint32_t)s.st_mtime;
	st->st_ctime = (__time64_t)(uint32_t)s.st_ctime;
	return 0;
}

static inline int w9x_wmkdir(const wchar_t *p)
{
	char a[MAX_PATH];
	return w9x_ansi(p, a) ? _mkdir(a) : -1;
}

static inline int w9x_wunlink(const wchar_t *p)
{
	char a[MAX_PATH];
	return w9x_ansi(p, a) ? _unlink(a) : -1;
}

static inline int w9x_wrmdir(const wchar_t *p)
{
	char a[MAX_PATH];
	return w9x_ansi(p, a) ? _rmdir(a) : -1;
}

static inline int w9x_wrename(const wchar_t *from, const wchar_t *to)
{
	char a[MAX_PATH], b[MAX_PATH];
	return w9x_ansi(from, a) && w9x_ansi(to, b) ? rename(a, b) : -1;
}

static inline int w9x_wopen(const wchar_t *p, int flags, int mode)
{
	char a[MAX_PATH];
	return w9x_ansi(p, a) ? _open(a, flags, mode) : -1;
}

static inline FILE *w9x_wfopen(const wchar_t *p, const wchar_t *mode)
{
	char a[MAX_PATH], m[16];
	int i;
	if (!w9x_ansi(p, a))
		return NULL;
	for (i = 0; i < 15 && mode[i]; i++)
		m[i] = (char)mode[i];
	m[i] = 0;
	return fopen(a, m);
}

/* _putenv_s is msvcrt 8's: _putenv of "NAME=VALUE", whose string the C library keeps (msvcrt.dll does not copy it) */
static inline int w9x_putenv_s(const char *name, const char *value)
{
	size_t n = strlen(name), v = strlen(value);
	char *s = (char *)malloc(n + v + 2u);
	if (!s)
		return ENOMEM;
	memcpy(s, name, n);
	s[n] = '=';
	memcpy(s + n + 1u, value, v + 1u);
	return _putenv(s) == 0 ? 0 : EINVAL;
}

#define _putenv_s w9x_putenv_s
#define _wstat64 w9x_wstat64
#define _wmkdir w9x_wmkdir
#define _wunlink w9x_wunlink
#define _wrmdir w9x_wrmdir
#define _wrename w9x_wrename
#define _wopen w9x_wopen
#define _wfopen w9x_wfopen

/* ---- windows: USER's W calls as its A calls ----
 * Windows 98's user32 has the W calls of a window's class, its making and its messages as stubs [W32-9X]: a class is
 * registered by RegisterClassExA, and its windows' messages are then the A calls' (DefWindowProcA, GetMessageA,
 * DispatchMessageA). The window back end (window/winwin.c, XSPE_WINDOW_HOST=win_gdi) keeps the W names; each is
 * given here as its A call, a string in the ANSI code page (a class name is ASCII; a title's character that the code
 * page has not becomes its default character, "?", as a title may). MONITORINFOEXW and DEVMODEW are taken from their
 * A forms, whose device names are of the same characters. */
static inline void w9x_title(LPCWSTR w, char *a, int cap)
{
	if (!w || WideCharToMultiByte(CP_ACP, 0, w, -1, a, cap, NULL, NULL) == 0)
		a[0] = 0;
}

static inline ATOM w9x_RegisterClassExW(const WNDCLASSEXW *w)
{
	WNDCLASSEXA a;
	char name[256];
	memcpy(&a, w, sizeof a); /* the same fields, the strings' pointers last */
	a.cbSize = sizeof a;
	a.lpszMenuName = NULL;
	w9x_title(w->lpszClassName, name, (int)sizeof name);
	a.lpszClassName = name;
	return RegisterClassExA(&a);
}

static inline HWND w9x_CreateWindowExW(DWORD ex, LPCWSTR cls, LPCWSTR title, DWORD style, int x, int y, int w, int h,
				       HWND parent, HMENU menu, HINSTANCE inst, LPVOID param)
{
	char c[256], t[256];
	w9x_title(cls, c, (int)sizeof c);
	w9x_title(title, t, (int)sizeof t);
	return CreateWindowExA(ex, c, t, style, x, y, w, h, parent, menu, inst, param);
}

static inline BOOL w9x_SetWindowTextW(HWND hwnd, LPCWSTR title)
{
	char t[512];
	w9x_title(title, t, (int)sizeof t);
	return SetWindowTextA(hwnd, t);
}

/* the A call's answer as MONITORINFOEXW, of which the caller's cbSize bytes are given (MONITORINFO's or all) */
static inline BOOL w9x_GetMonitorInfoW(HMONITOR m, LPMONITORINFO mi)
{
	MONITORINFOEXA a;
	MONITORINFOEXW w;
	DWORD n = mi->cbSize;
	if (n != sizeof(MONITORINFO) && n != sizeof(MONITORINFOEXW)) {
		SetLastError(ERROR_INVALID_PARAMETER);
		return FALSE;
	}
	a.cbSize = sizeof a;
	if (!GetMonitorInfoA(m, (LPMONITORINFO)&a))
		return FALSE;
	w.cbSize = n;
	w.rcMonitor = a.rcMonitor;
	w.rcWork = a.rcWork;
	w.dwFlags = a.dwFlags;
	w9x_wide(a.szDevice, w.szDevice, CCHDEVICENAME);
	memcpy(mi, &w, n);
	return TRUE;
}

static inline BOOL w9x_EnumDisplaySettingsW(LPCWSTR dev, DWORD mode, DEVMODEW *w)
{
	DEVMODEA a;
	char d[CCHDEVICENAME + 1];
	memset(&a, 0, sizeof a);
	a.dmSize = sizeof a;
	w9x_title(dev, d, (int)sizeof d);
	if (!EnumDisplaySettingsA(dev ? d : NULL, mode, &a))
		return FALSE;
	w->dmFields = a.dmFields;
	w->dmBitsPerPel = a.dmBitsPerPel;
	w->dmPelsWidth = a.dmPelsWidth;
	w->dmPelsHeight = a.dmPelsHeight;
	w->dmDisplayFrequency = a.dmDisplayFrequency;
	return TRUE;
}

#define RegisterClassExW w9x_RegisterClassExW
#define CreateWindowExW w9x_CreateWindowExW
#define SetWindowTextW w9x_SetWindowTextW
#define GetMonitorInfoW w9x_GetMonitorInfoW
#define EnumDisplaySettingsW w9x_EnumDisplaySettingsW
#define DefWindowProcW DefWindowProcA
#define GetMessageW GetMessageA
#define PeekMessageW PeekMessageA
#define DispatchMessageW DispatchMessageA
#define PostMessageW PostMessageA
#define PostThreadMessageW PostThreadMessageA
#define GetWindowLongW GetWindowLongA
#define SetWindowLongW SetWindowLongA
#define SystemParametersInfoW SystemParametersInfoA
#define LoadCursorW(inst, id) LoadCursorA(inst, (LPCSTR)(id))

#endif /* CTIL_WIN32_9X */
#endif
