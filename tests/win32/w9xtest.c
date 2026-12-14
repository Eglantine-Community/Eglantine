/* w9xtest.c - the win32 resolute's Windows 98 forms (tools/ctil/resolute/win32/win9x.h), run on the Windows they are
 * for. Each case prints "ok NAME" or "FAIL NAME: what"; the last line is "w9xtest: N failed", the exit status N.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 *   w9xtest DIR    DIR a folder it may write in (its files are removed after)
 *
 * The cases:
 *   lock       4 threads add 1 to a counter 20000 times each under an SRWLOCK: 80000
 *   cv         a ping-pong of 2000 turns between two threads on two condition variables and a CRITICAL_SECTION,
 *              and the same on an SRWLOCK (SleepConditionVariableSRW): every turn seen, none lost
 *   cv-time    a wait of 30 ms that nothing wakes: FALSE, ERROR_TIMEOUT, at least 20 ms later; then a wake given
 *              before the wait's timeout ends it (TRUE)
 *   wake-all   3 waiters, one WakeAllConditionVariable: all 3 return
 *   once       4 threads call InitOnceExecuteOnce at once: the function runs once, and every caller sees it done
 *   veh        a store to a reserved page: the handler commits it and the store is made (its value read back); a
 *              second handler added first is called first
 *   at         WriteFile and ReadFile at OVERLAPPED offsets out of order (4096, 0, 100): each at its place, the
 *              bytes read back; a read past the end gives 0 bytes
 *   size       GetFileSizeEx of that file: 4096 + 512
 *   paths      CreateFileW, GetFileAttributesW, FindFirstFileW (its name back in UTF-16), MoveFileExW with
 *              MOVEFILE_REPLACE_EXISTING over a file, DeleteFileW, CreateDirectoryW, RemoveDirectoryW,
 *              GetFullPathNameW; _wfopen, _wstat64 (its size), _wrename, _wunlink, _wmkdir, _wrmdir; a name with a
 *              character the code page has not is refused
 *   putenv     _putenv_s then getenv
 *   thread     CreateThread with no place for the id (NULL, as the resolute's scheduler calls it) and a stack of
 *              8 MiB: the thread runs and returns its value
 * Built with the build's flags for Windows 98 (cmake/win32plat.cmake): -D_WIN32_WINNT=0x0400 -DCTIL_WIN32_9X.
 * Compile: i686-w64-mingw32-gcc -O2 -mcrtdll=msvcrt-os -D_WIN32_WINDOWS=0x0410 -DWINVER=0x0410 -D_WIN32_WINNT=0x0400
 *          -DCTIL_WIN32_9X -I tools/ctil/resolute/win32 -o W9XTEST.EXE tests/win32/w9xtest.c */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <direct.h>
#include <io.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <wchar.h>

#include "win9x.h"

static int failed;
static char dir[200];

#define CHECK(name, cond, ...)                                                                                       \
	do {                                                                                                         \
		if (cond) {                                                                                          \
			printf("ok %s\n", name);                                                                     \
		} else {                                                                                             \
			printf("FAIL %s: ", name);                                                                   \
			printf(__VA_ARGS__);                                                                         \
			printf("\n");                                                                                \
			failed++;                                                                                    \
		}                                                                                                    \
	} while (0)

static double ms_now(void)
{
	static LARGE_INTEGER f;
	LARGE_INTEGER t;
	if (!f.QuadPart)
		QueryPerformanceFrequency(&f);
	QueryPerformanceCounter(&t);
	return (double)t.QuadPart * 1000.0 / (double)f.QuadPart;
}

static HANDLE spawn(LPTHREAD_START_ROUTINE fn, void *arg)
{
	DWORD id;
	return CreateThread(NULL, 0, fn, arg, 0, &id);
}

/* ---- thread ---- */
static DWORD WINAPI seven_main(LPVOID arg)
{
	(void)arg;
	return 7;
}

/* ---- lock ---- */
static SRWLOCK lk = SRWLOCK_INIT;
static volatile long counter;

static DWORD WINAPI lock_main(void *arg)
{
	int i;
	(void)arg;
	for (i = 0; i < 20000; i++) {
		AcquireSRWLockExclusive(&lk);
		counter = counter + 1;
		if ((i & 255) == 0)
			Sleep(0);
		ReleaseSRWLockExclusive(&lk);
	}
	return 0;
}

/* ---- cv ---- */
static CRITICAL_SECTION cs;
static SRWLOCK cvl = SRWLOCK_INIT;
static CONDITION_VARIABLE ping = CONDITION_VARIABLE_INIT, pong = CONDITION_VARIABLE_INIT;
static volatile int turn, use_srw;
#define TURNS 2000

static void wait_on(CONDITION_VARIABLE *cv)
{
	if (use_srw)
		SleepConditionVariableSRW(cv, &cvl, INFINITE, 0);
	else
		SleepConditionVariableCS(cv, &cs, INFINITE);
}

static void lock_cv(void)
{
	if (use_srw)
		AcquireSRWLockExclusive(&cvl);
	else
		EnterCriticalSection(&cs);
}

static void unlock_cv(void)
{
	if (use_srw)
		ReleaseSRWLockExclusive(&cvl);
	else
		LeaveCriticalSection(&cs);
}

static DWORD WINAPI pong_main(void *arg)
{
	(void)arg;
	lock_cv();
	while (turn < TURNS) {
		while (turn < TURNS && (turn & 1) == 0)
			wait_on(&ping);
		if (turn >= TURNS)
			break;
		turn++;
		WakeConditionVariable(&pong);
	}
	unlock_cv();
	return 0;
}

static int ping_pong(int srw)
{
	HANDLE th;
	use_srw = srw;
	turn = 0;
	th = spawn(pong_main, NULL);
	lock_cv();
	while (turn < TURNS) {
		turn++; /* odd: pong's turn */
		WakeConditionVariable(&ping);
		while (turn < TURNS && (turn & 1) == 1)
			wait_on(&pong);
	}
	WakeConditionVariable(&ping);
	unlock_cv();
	return WaitForSingleObject(th, 10000) == WAIT_OBJECT_0;
}

/* ---- cv-time, wake-all ---- */
static CONDITION_VARIABLE cvt = CONDITION_VARIABLE_INIT, all = CONDITION_VARIABLE_INIT;
static volatile LONG woke, go;

static DWORD WINAPI waker_main(void *arg)
{
	(void)arg;
	Sleep(10);
	EnterCriticalSection(&cs);
	go = 1;
	WakeConditionVariable(&cvt);
	LeaveCriticalSection(&cs);
	return 0;
}

static DWORD WINAPI all_main(void *arg)
{
	(void)arg;
	EnterCriticalSection(&cs);
	while (!go)
		SleepConditionVariableCS(&all, &cs, INFINITE);
	LeaveCriticalSection(&cs);
	InterlockedIncrement(&woke);
	return 0;
}

/* ---- once ---- */
static INIT_ONCE once = INIT_ONCE_STATIC_INIT;
static volatile LONG once_runs, once_seen;

static BOOL CALLBACK once_fn(PINIT_ONCE o, PVOID p, PVOID *c)
{
	(void)o;
	(void)p;
	(void)c;
	Sleep(20);
	InterlockedIncrement(&once_runs);
	return TRUE;
}

static DWORD WINAPI once_main(void *arg)
{
	(void)arg;
	InitOnceExecuteOnce(&once, once_fn, NULL, NULL);
	if (once_runs == 1)
		InterlockedIncrement(&once_seen);
	return 0;
}

/* ---- veh ---- */
static uint8_t *res;
static volatile int order[2], norder;

static LONG CALLBACK commit_veh(EXCEPTION_POINTERS *ep)
{
	uintptr_t a = (uintptr_t)ep->ExceptionRecord->ExceptionInformation[1];
	order[norder < 2 ? norder++ : 1] = 2;
	if (ep->ExceptionRecord->ExceptionCode == EXCEPTION_ACCESS_VIOLATION && a >= (uintptr_t)res &&
	    a < (uintptr_t)res + 65536 && VirtualAlloc((void *)(a & ~(uintptr_t)0xFFF), 4096, MEM_COMMIT, PAGE_READWRITE))
		return EXCEPTION_CONTINUE_EXECUTION;
	return EXCEPTION_CONTINUE_SEARCH;
}

static LONG CALLBACK first_veh(EXCEPTION_POINTERS *ep)
{
	(void)ep;
	order[norder < 2 ? norder++ : 0] = 1;
	return EXCEPTION_CONTINUE_SEARCH;
}

static void path_of(char *out, const char *name)
{
	snprintf(out, MAX_PATH, "%s\\%s", dir, name);
}

static void wide_of(wchar_t *out, const char *name)
{
	char a[MAX_PATH];
	path_of(a, name);
	MultiByteToWideChar(CP_ACP, 0, a, -1, out, MAX_PATH);
}

int main(int argc, char **argv)
{
	HANDLE th[4];
	int i;
	if (argc != 2) {
		fprintf(stderr, "w9xtest DIR\n");
		return 255;
	}
	setvbuf(stdout, NULL, _IONBF, 0);
	snprintf(dir, sizeof dir, "%s", argv[1]);
	InitializeCriticalSection(&cs);

	for (i = 0; i < 4; i++)
		th[i] = spawn(lock_main, NULL);
	WaitForMultipleObjects(4, th, TRUE, 30000);
	CHECK("lock", counter == 80000, "the counter is %ld", counter);

	CHECK("cv", ping_pong(0) && turn == TURNS, "the ping-pong on a CRITICAL_SECTION stopped at turn %d", turn);
	CHECK("cv-srw", ping_pong(1) && turn == TURNS, "the ping-pong on an SRWLOCK stopped at turn %d", turn);

	{
		double t0 = ms_now(), dt;
		BOOL r;
		DWORD e;
		EnterCriticalSection(&cs);
		r = SleepConditionVariableCS(&cvt, &cs, 30);
		e = GetLastError();
		LeaveCriticalSection(&cs);
		dt = ms_now() - t0;
		CHECK("cv-time", !r && e == ERROR_TIMEOUT && dt >= 20.0, "returned %d, error %lu, after %.1f ms", r,
		      (unsigned long)e, dt);
		go = 0;
		th[0] = spawn(waker_main, NULL);
		t0 = ms_now();
		EnterCriticalSection(&cs);
		r = TRUE;
		while (!go && r)
			r = SleepConditionVariableCS(&cvt, &cs, 5000);
		LeaveCriticalSection(&cs);
		dt = ms_now() - t0;
		WaitForSingleObject(th[0], INFINITE);
		CHECK("cv-wake", r && go && dt < 1000.0, "returned %d, after %.1f ms", r, dt);
	}

	go = 0;
	for (i = 0; i < 3; i++)
		th[i] = spawn(all_main, NULL);
	Sleep(50);
	EnterCriticalSection(&cs);
	go = 1;
	WakeAllConditionVariable(&all);
	LeaveCriticalSection(&cs);
	WaitForMultipleObjects(3, th, TRUE, 5000);
	CHECK("wake-all", woke == 3, "%ld of 3 woke", woke);

	for (i = 0; i < 4; i++)
		th[i] = spawn(once_main, NULL);
	WaitForMultipleObjects(4, th, TRUE, 5000);
	CHECK("once", once_runs == 1 && once_seen == 4, "ran %ld times, seen done by %ld of 4", once_runs, once_seen);

	res = (uint8_t *)VirtualAlloc(NULL, 65536, MEM_RESERVE, PAGE_NOACCESS);
	AddVectoredExceptionHandler(0, commit_veh);
	AddVectoredExceptionHandler(1, first_veh);
	res[8192 + 5] = 0x5A;
	CHECK("veh", res[8192 + 5] == 0x5A && order[0] == 1 && order[1] == 2, "byte %02X, the handlers' order %d %d",
	      res[8192 + 5], order[0], order[1]);

	{
		char p[MAX_PATH];
		HANDLE f;
		OVERLAPPED ov;
		DWORD n = 0;
		char a[512], b[512];
		LARGE_INTEGER sz;
		int ok = 1;
		path_of(p, "at.bin");
		f = CreateFileA(p, GENERIC_READ | GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, 0, NULL);
		static const DWORD at[3] = {4096, 0, 100};
		for (i = 0; i < 3; i++) {
			memset(a, 'A' + i, sizeof a);
			memset(&ov, 0, sizeof ov);
			ov.Offset = at[i];
			ok &= WriteFile(f, a, i == 2 ? 50 : 512, &n, &ov) && n == (i == 2 ? 50u : 512u);
		}
		memset(&ov, 0, sizeof ov);
		ov.Offset = 4096;
		ok &= ReadFile(f, b, 512, &n, &ov) && n == 512 && b[0] == 'A' && b[511] == 'A';
		memset(&ov, 0, sizeof ov);
		ov.Offset = 90;
		ok &= ReadFile(f, b, 20, &n, &ov) && n == 20 && b[0] == 'B' && b[9] == 'B' && b[10] == 'C' && b[19] == 'C';
		memset(&ov, 0, sizeof ov);
		ov.Offset = 9000;
		n = 7;
		ReadFile(f, b, 20, &n, &ov);
		CHECK("at", ok && n == 0, "the positioned writes and reads (past the end: %lu bytes)", (unsigned long)n);
		CHECK("size", GetFileSizeEx(f, &sz) && sz.QuadPart == 4096 + 512, "%lld", (long long)sz.QuadPart);
		CloseHandle(f);
		DeleteFileA(p);
	}

	{
		wchar_t w1[MAX_PATH], w2[MAX_PATH], wd[MAX_PATH], full[MAX_PATH];
		WIN32_FIND_DATAW fd;
		struct _stat64 st;
		HANDLE f, h;
		FILE *fp;
		int ok = 1;
		wide_of(w1, "one.txt");
		wide_of(w2, "two.txt");
		wide_of(wd, "sub");
		f = CreateFileW(w1, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, 0, NULL);
		ok &= f != INVALID_HANDLE_VALUE;
		if (f != INVALID_HANDLE_VALUE) {
			DWORD n;
			WriteFile(f, "hello", 5, &n, NULL);
			CloseHandle(f);
		}
		ok &= GetFileAttributesW(w1) != INVALID_FILE_ATTRIBUTES;
		h = FindFirstFileW(w1, &fd);
		ok &= h != INVALID_HANDLE_VALUE && _wcsicmp(fd.cFileName, L"one.txt") == 0;
		if (h != INVALID_HANDLE_VALUE)
			FindClose(h);
		fp = _wfopen(w2, L"wb");
		ok &= fp != NULL;
		if (fp)
			fclose(fp);
		ok &= MoveFileExW(w1, w2, MOVEFILE_REPLACE_EXISTING);
		ok &= GetFileAttributesW(w1) == INVALID_FILE_ATTRIBUTES;
		ok &= _wstat64(w2, &st) == 0 && st.st_size == 5;
		ok &= _wrename(w2, w1) == 0 && DeleteFileW(w1);
		ok &= CreateDirectoryW(wd, NULL) && RemoveDirectoryW(wd);
		ok &= _wmkdir(wd) == 0 && _wrmdir(wd) == 0;
		fp = _wfopen(w1, L"wb");
		if (fp)
			fclose(fp);
		ok &= _wunlink(w1) == 0;
		ok &= GetFullPathNameW(L"x.txt", MAX_PATH, full, NULL) > 5 && full[1] == L':';
		CHECK("paths", ok, "a W call of a path failed (error %lu)", (unsigned long)GetLastError());
		wide_of(w1, "z");
		wcscat(w1, L"\x4E2D.txt");
		f = CreateFileW(w1, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, 0, NULL);
		CHECK("paths-refused", f == INVALID_HANDLE_VALUE && GetLastError() == ERROR_NO_UNICODE_TRANSLATION,
		      "a name the code page has not: handle %p, error %lu", (void *)f, (unsigned long)GetLastError());
		if (f != INVALID_HANDLE_VALUE)
			CloseHandle(f);
	}

	{
		const char *v;
		_putenv_s("W9XTEST_VAR", "forty-two");
		v = getenv("W9XTEST_VAR");
		CHECK("putenv", v && !strcmp(v, "forty-two"), "getenv says %s", v ? v : "(none)");
	}

	{
		HANDLE t = CreateThread(NULL, (SIZE_T)8 << 20, seven_main, NULL, 0, NULL);
		DWORD e = GetLastError(), code = 0;
		if (t) {
			WaitForSingleObject(t, 5000);
			GetExitCodeThread(t, &code);
			CloseHandle(t);
		}
		CHECK("thread", t && code == 7, "CreateThread gave %p (error %lu), the thread's value %lu", (void *)t,
		      (unsigned long)(t ? 0 : e), (unsigned long)code);
	}

	printf("w9xtest: %d failed\n", failed);
	return failed;
}
