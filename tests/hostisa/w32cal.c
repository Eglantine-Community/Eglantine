/* w32cal.c - the Win32 host's command prices (docs/hostisa.md), measured on the Windows machine itself and printed
 * as the rows of src/hostisa/platform/win32.lisp. It runs on Windows 98 and later: kernel32 and winmm alone, the
 * Windows 4.0 subset, msvcrt.dll.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 *   w32cal [N]     N samples a price (default 1000)
 *
 * The prices, each the mean and the 99th percentile of N samples on the performance counter (QPC):
 *   helper-handoff  SetEvent on one thread to the return of WaitForSingleObject on another that waited for it:
 *                   the hand-off of a step to a helper thread (the win32 resolute's threads, win32.c)
 *   mux-wait        Sleep(1) with timeBeginPeriod(1): how much later than asked a deadline wait returns. The win32
 *                   resolute's host_sleep_usec is Sleep (whole milliseconds), so this is the lateness of its waits
 *   kernel-wait     the CPU time of a Sleep(1) and its wake on the waiting thread, read as the thread's user and
 *                   kernel times (GetThreadTimes) where Windows keeps them; Windows 9x keeps none, and the row says
 *                   so ("no measure") and keeps the declared 0
 *   joy-get-pos     joyGetPosEx(JOYSTICKID1, JOY_RETURNALL): the winmm input back end's poll of one joystick
 *                   (src/hostisa/input/winmm.lisp, win32/hidmsg.c), said plugged or not (an unplugged one's error)
 * Compile: i686-w64-mingw32-gcc -O2 -mcrtdll=msvcrt-os -D_WIN32_WINNT=0x0400 -o W32CAL.EXE w32cal.c -lwinmm */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmsystem.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAXN 10000

static LARGE_INTEGER freq;
static HANDLE go, ack;
static volatile LONG done;
static volatile LONGLONG woke;
static int64_t samp[MAXN];

static int64_t now_ns(void)
{
	LARGE_INTEGER t;
	QueryPerformanceCounter(&t);
	return (int64_t)(t.QuadPart / freq.QuadPart) * 1000000000 + (int64_t)(t.QuadPart % freq.QuadPart) * 1000000000 /
	       (int64_t)freq.QuadPart;
}

static int cmp(const void *a, const void *b)
{
	int64_t x = *(const int64_t *)a, y = *(const int64_t *)b;
	return x < y ? -1 : x > y;
}

static void stats(int n, int64_t *mean, int64_t *p99)
{
	int64_t s = 0;
	int i;
	qsort(samp, (size_t)n, sizeof samp[0], cmp);
	for (i = 0; i < n; i++)
		s += samp[i];
	*mean = s / n;
	*p99 = samp[(n * 99) / 100 < n ? (n * 99) / 100 : n - 1];
}

static DWORD WINAPI helper(void *arg)
{
	(void)arg;
	for (;;) {
		WaitForSingleObject(go, INFINITE);
		woke = now_ns();
		if (done)
			return 0;
		SetEvent(ack);
	}
}

int main(int argc, char **argv)
{
	int n = argc > 1 ? atoi(argv[1]) : 1000, i;
	int64_t mean, p99, t0;
	OSVERSIONINFOA v;
	HANDLE th;
	DWORD id;
	FILETIME c0, e0, k0, u0, k1, u1;
	int times;
	if (n < 10 || n > MAXN)
		n = 1000;
	setvbuf(stdout, NULL, _IONBF, 0);
	QueryPerformanceFrequency(&freq);
	v.dwOSVersionInfoSize = sizeof v;
	GetVersionExA(&v);
	printf(";; w32cal: Windows %lu.%lu.%lu (%s), QPC %lld Hz, %d samples, ns\n", v.dwMajorVersion, v.dwMinorVersion,
	       v.dwBuildNumber & 0xFFFFu, v.dwPlatformId == VER_PLATFORM_WIN32_WINDOWS ? "9x" : "NT", (long long)freq.QuadPart,
	       n);
	timeBeginPeriod(1);

	go = CreateEventA(NULL, FALSE, FALSE, NULL);
	ack = CreateEventA(NULL, FALSE, FALSE, NULL);
	th = CreateThread(NULL, 0, helper, NULL, 0, &id);
	for (i = 0; i < n; i++) {
		t0 = now_ns();
		SetEvent(go);
		WaitForSingleObject(ack, INFINITE);
		samp[i] = woke - t0;
	}
	done = 1;
	SetEvent(go);
	WaitForSingleObject(th, INFINITE);
	stats(n, &mean, &p99);
	printf("(defhostcmd win32 helper-handoff\n  :kind :issue :cost (:cpu %lld :p99 %lld))\n", (long long)mean,
	       (long long)p99);

	for (i = 0; i < n / 10; i++) {
		t0 = now_ns();
		Sleep(1);
		samp[i] = now_ns() - t0 - 1000000;
	}
	stats(n / 10, &mean, &p99);
	printf("(defhostcmd win32 mux-wait\n  :kind :wait :on :kernel\n  :late %lld :p99 %lld)\n", (long long)mean,
	       (long long)p99);

	times = GetThreadTimes(GetCurrentThread(), &c0, &e0, &k0, &u0) != 0;
	for (i = 0; i < n / 10; i++)
		Sleep(1);
	if (times && GetThreadTimes(GetCurrentThread(), &c0, &e0, &k1, &u1)) {
		ULARGE_INTEGER a, b, c, d;
		a.LowPart = k0.dwLowDateTime, a.HighPart = k0.dwHighDateTime;
		b.LowPart = u0.dwLowDateTime, b.HighPart = u0.dwHighDateTime;
		c.LowPart = k1.dwLowDateTime, c.HighPart = k1.dwHighDateTime;
		d.LowPart = u1.dwLowDateTime, d.HighPart = u1.dwHighDateTime;
		printf("(defhostcmd win32 kernel-wait\n  :kind :wait :on :kernel\n  :cost (:cpu %lld))\n",
		       (long long)(((c.QuadPart - a.QuadPart) + (d.QuadPart - b.QuadPart)) * 100 / (uint64_t)(n / 10)));
	} else {
		printf("(defhostcmd win32 kernel-wait\n  :kind :wait :on :kernel\n  :cost (:cpu 0)) ; no measure: "
		       "GetThreadTimes is NT's\n");
	}
	{
		JOYINFOEX ji;
		MMRESULT r = 0;
		for (i = 0; i < n; i++) {
			memset(&ji, 0, sizeof ji);
			ji.dwSize = sizeof ji;
			ji.dwFlags = JOY_RETURNALL;
			t0 = now_ns();
			r = joyGetPosEx(JOYSTICKID1, &ji);
			samp[i] = now_ns() - t0;
		}
		stats(n, &mean, &p99);
		printf("(defhostcmd input-winmm joy-get-pos :kind :poll :cost (:cpu %lld :p99 %lld)) ; JOYSTICKID1 %s\n",
		       (long long)mean, (long long)p99, r == JOYERR_NOERROR ? "plugged" : r == JOYERR_UNPLUGGED ?
		       "unplugged" : "error");
	}
	timeEndPeriod(1);
	return 0;
}
