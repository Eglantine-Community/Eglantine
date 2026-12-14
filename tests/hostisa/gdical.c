/* gdical.c - the win_gdi window host's command prices (src/hostisa/window/win_gdi.lisp, docs/hostisa.md), measured on
 * the Windows machine itself: a window of its own, drawn as window/winwin.c draws it with CTIL_WINDOW_GDI. It runs on
 * Windows 98 and later: user32, gdi32 and kernel32's A calls, msvcrt.dll.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 *   gdical [N]     N samples a price (default 300)
 *
 * The prices, each the mean and the 99th percentile of N samples on the performance counter (QPC), in ns:
 *   stretch-blt-1x  win_pic_show of a 240 x 160 picture (the GBA's) to a client area of the same size: StretchBlt from
 *                   the DIB section's memory DC to the window's DC, COLORONCOLOR, then GdiFlush
 *   stretch-blt-2x  the same to a client area of 480 x 320 (the picture scaled 2x)
 *   stretch-blt-big the same of a 640 x 480 picture to 640 x 480 (the largest of the machines' pictures here)
 *   peek-message    the pump's poll: PeekMessageA with PM_REMOVE, none there
 * It prints the display's mode first: a 32-bit DIB to a display of 16 or 24 bits is a conversion on each show.
 * Compile: i686-w64-mingw32-gcc -O2 -mcrtdll=msvcrt-os -D_WIN32_WINNT=0x0400 -o GDICAL.EXE gdical.c -lgdi32 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAXN 5000

static LARGE_INTEGER freq;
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
	for (i = 0; i < n; i++)
		s += samp[i];
	qsort(samp, (size_t)n, sizeof samp[0], cmp);
	*mean = s / n;
	*p99 = samp[(n * 99) / 100 < n ? (n * 99) / 100 : n - 1];
}

static void pump(void)
{
	MSG m;
	while (PeekMessageA(&m, NULL, 0, 0, PM_REMOVE)) {
		TranslateMessage(&m);
		DispatchMessageA(&m);
	}
}

/* a client area of CW x CH, a picture of PW x PH shown N times -> its mean and p99 */
static void blt(HWND h, int pw, int ph, int cw, int ch, int n, const char *name)
{
	BITMAPINFO bi;
	void *bits = NULL;
	HBITMAP dib;
	HDC mem, dc;
	HGDIOBJ old;
	RECT r;
	int64_t mean, p99;
	int i;
	uint32_t *p;
	r.left = r.top = 0;
	r.right = cw;
	r.bottom = ch;
	AdjustWindowRect(&r, WS_OVERLAPPEDWINDOW, FALSE);
	SetWindowPos(h, NULL, 0, 0, r.right - r.left, r.bottom - r.top, SWP_NOMOVE | SWP_NOZORDER);
	pump();
	memset(&bi, 0, sizeof bi);
	bi.bmiHeader.biSize = sizeof bi.bmiHeader;
	bi.bmiHeader.biWidth = pw;
	bi.bmiHeader.biHeight = -ph;
	bi.bmiHeader.biPlanes = 1;
	bi.bmiHeader.biBitCount = 32;
	bi.bmiHeader.biCompression = BI_RGB;
	dc = GetDC(h);
	dib = CreateDIBSection(dc, &bi, DIB_RGB_COLORS, &bits, NULL, 0);
	mem = CreateCompatibleDC(dc);
	ReleaseDC(h, dc);
	if (!dib || !mem || !bits) {
		printf(";; %s: CreateDIBSection failed (error %lu)\n", name, (unsigned long)GetLastError());
		return;
	}
	old = SelectObject(mem, dib);
	for (i = 0; i < n; i++) {
		int64_t t0;
		int k;
		RECT c;
		GdiFlush();
		p = (uint32_t *)bits;
		for (k = 0; k < pw * ph; k++)
			p[k] = (uint32_t)(k * 2654435761u + (uint32_t)i);
		t0 = now_ns();
		dc = GetDC(h);
		GetClientRect(h, &c);
		SetStretchBltMode(dc, COLORONCOLOR);
		StretchBlt(dc, 0, 0, c.right, c.bottom, mem, 0, 0, pw, ph, SRCCOPY);
		ReleaseDC(h, dc);
		GdiFlush();
		samp[i] = now_ns() - t0;
		pump();
	}
	stats(n, &mean, &p99);
	printf("(defhostcmd win-gdi %s :cpu %lld :p99 %lld)   ; %d x %d to %d x %d\n", name, (long long)mean,
	       (long long)p99, pw, ph, cw, ch);
	SelectObject(mem, old);
	DeleteDC(mem);
	DeleteObject(dib);
}

static LRESULT CALLBACK proc(HWND h, UINT m, WPARAM w, LPARAM l)
{
	if (m == WM_ERASEBKGND)
		return 1;
	return DefWindowProcA(h, m, w, l);
}

int main(int argc, char **argv)
{
	int n = argc > 1 ? atoi(argv[1]) : 300, i;
	WNDCLASSA wc;
	HWND h;
	HDC dc;
	int64_t mean, p99;
	if (n < 10 || n > MAXN)
		n = 300;
	QueryPerformanceFrequency(&freq);
	memset(&wc, 0, sizeof wc);
	wc.lpfnWndProc = proc;
	wc.hInstance = GetModuleHandleA(NULL);
	wc.hCursor = LoadCursorA(NULL, (LPCSTR)IDC_ARROW);
	wc.lpszClassName = "gdical";
	RegisterClassA(&wc);
	h = CreateWindowExA(0, "gdical", "gdical", WS_OVERLAPPEDWINDOW, 0, 0, 300, 200, NULL, NULL, wc.hInstance, NULL);
	if (!h) {
		fprintf(stderr, "gdical: CreateWindowExA: error %lu\n", (unsigned long)GetLastError());
		return 1;
	}
	ShowWindow(h, SW_SHOWNORMAL);
	pump();
	dc = GetDC(h);
	printf(";; gdical: the display %d x %d, %d bits a pixel, %d Hz; %d samples a price\n",
	       GetDeviceCaps(dc, HORZRES), GetDeviceCaps(dc, VERTRES), GetDeviceCaps(dc, BITSPIXEL) * GetDeviceCaps(dc, PLANES),
	       GetDeviceCaps(dc, VREFRESH), n);
	ReleaseDC(h, dc);
	blt(h, 240, 160, 240, 160, n, "stretch-blt-1x");
	blt(h, 240, 160, 480, 320, n, "stretch-blt-2x");
	blt(h, 640, 480, 640, 480, n, "stretch-blt-big");
	for (i = 0; i < n; i++) {
		MSG m;
		int64_t t0 = now_ns();
		PeekMessageA(&m, NULL, 0, 0, PM_REMOVE);
		samp[i] = now_ns() - t0;
	}
	stats(n, &mean, &p99);
	printf("(defhostcmd win-gdi peek-message :cpu %lld :p99 %lld)\n", (long long)mean, (long long)p99);
	DestroyWindow(h);
	return 0;
}
