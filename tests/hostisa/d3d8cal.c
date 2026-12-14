/* d3d8cal.c - the dx8 GPU host's command prices (src/hostisa/gpu/dx8.lisp, docs/hostisa.md), measured on the Windows
 * machine itself: a window of its own and a Direct3D 8 device in it, the picture shown as the d3d8 resolute shows it
 * (tools/ctil/resolute/d3d8/d3d8.c). It runs on Windows 98 and later with DirectX 8 (d3d8.dll, loaded at run time):
 * user32, gdi32 and kernel32's A calls, msvcrt.dll.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 *   d3d8cal [N [-f]]   N samples a price (default 300); -f the full-screen price too
 *
 * The prices, each the mean and the 99th percentile of N samples on the performance counter (QPC), in ns:
 *   lock-copy-1x    a 240 x 160 picture (the GBA's) into the back buffer: GetBackBuffer, LockRect, the rows copied
 *                   (converted to the back buffer's format, the display's), UnlockRect, Release
 *   present-1x      Present of that back buffer to a client area of 240 x 160
 *   present-2x      the same to a client area of 480 x 320 (the driver's stretch)
 *   lock-copy-big   a 640 x 480 picture (the largest of the machines' pictures here)
 *   present-big     its Present to 640 x 480
 *   show-2x         lock-copy-1x then present-2x, one sample each: a frame's show as the resolute makes it
 *   quad-2x         the 240 x 160 picture into a 256 x 256 texture (managed: LockRect, rows copied, UnlockRect), then a
 *                   scene of one quad drawn with it (DrawPrimitiveUP, 4 pretransformed vertices, a strip) into a back
 *                   buffer of 480 x 320 and Present 1:1: the 3D engine scales, Present only copies
 *   flip-quad-2x    quad-2x full-screen: an exclusive 640 x 480 mode, the quad at 480 x 320 in it, Present a flip
 *                   (with -f only: it changes the display's mode while it runs)
 * It prints the display's mode and the adapter's name first. Present may return before the copy is done (the
 * driver's queue): the next lock waits for it, so show-2x is the price a frame pays.
 * Compile: i686-w64-mingw32-gcc -O2 -mcrtdll=msvcrt-os -D_WIN32_WINNT=0x0400 -o D3D8CAL.EXE d3d8cal.c -lgdi32 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <d3d8.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAXN 5000

static LARGE_INTEGER freq;
static int64_t samp[MAXN];
static uint32_t pic[640 * 480];
static IDirect3D8 *d3d;
static IDirect3DDevice8 *dev;
static D3DFORMAT fmt;
static HWND wnd;
static IDirect3DTexture8 *tex;

struct qv {
	float x, y, z, rhw, u, v;
};
#define QV_FVF (D3DFVF_XYZRHW | D3DFVF_TEX1)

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

static void stats(const char *name, int n)
{
	int64_t s = 0;
	int i;
	for (i = 0; i < n; i++)
		s += samp[i];
	qsort(samp, (size_t)n, sizeof samp[0], cmp);
	printf("%-14s mean %9lld  p99 %9lld ns\n", name, (long long)(s / n),
	       (long long)samp[(n * 99) / 100 < n ? (n * 99) / 100 : n - 1]);
}

static void pump(void)
{
	MSG m;
	while (PeekMessageA(&m, NULL, 0, 0, PM_REMOVE)) {
		TranslateMessage(&m);
		DispatchMessageA(&m);
	}
}

static LRESULT CALLBACK proc(HWND h, UINT msg, WPARAM wp, LPARAM lp)
{
	if (msg == WM_ERASEBKGND)
		return 1;
	return DefWindowProcA(h, msg, wp, lp);
}

static void client(int w, int h)
{
	RECT r = {0, 0, w, h};
	AdjustWindowRect(&r, WS_OVERLAPPEDWINDOW, FALSE);
	SetWindowPos(wnd, NULL, 0, 0, r.right - r.left, r.bottom - r.top, SWP_NOMOVE | SWP_NOZORDER);
	pump();
}

/* the device with a back buffer of W x H in the display's format, lockable, its contents kept by the swap */
static int reset(int w, int h, int full)
{
	D3DPRESENT_PARAMETERS pp;
	HRESULT hr;
	memset(&pp, 0, sizeof pp);
	pp.BackBufferWidth = (UINT)w;
	pp.BackBufferHeight = (UINT)h;
	pp.BackBufferFormat = fmt;
	pp.BackBufferCount = 1;
	pp.SwapEffect = full ? D3DSWAPEFFECT_FLIP : D3DSWAPEFFECT_COPY;
	pp.hDeviceWindow = wnd;
	pp.Windowed = full ? FALSE : TRUE;
	pp.Flags = full ? 0 : D3DPRESENTFLAG_LOCKABLE_BACKBUFFER;
	if (full) {
		pp.BackBufferFormat = D3DFMT_X8R8G8B8;
		pp.FullScreen_PresentationInterval = D3DPRESENT_INTERVAL_IMMEDIATE;
	}
	if (tex) {
		IDirect3DTexture8_Release(tex);
		tex = NULL;
	}
	if (dev)
		hr = IDirect3DDevice8_Reset(dev, &pp);
	else
		hr = IDirect3D8_CreateDevice(d3d, D3DADAPTER_DEFAULT, D3DDEVTYPE_HAL, wnd,
					     D3DCREATE_SOFTWARE_VERTEXPROCESSING | D3DCREATE_MULTITHREADED, &pp, &dev);
	if (FAILED(hr)) {
		printf("%s %dx%d: hr %08lx\n", dev ? "Reset" : "CreateDevice", w, h, (unsigned long)hr);
		return -1;
	}
	if (FAILED(IDirect3DDevice8_CreateTexture(dev, 256, 256, 1, 0, D3DFMT_X8R8G8B8, D3DPOOL_MANAGED, &tex))) {
		printf("CreateTexture 256x256: failed\n");
		return -1;
	}
	return 0;
}

/* the picture W x H into the texture, one quad of it drawn at DW x DH, Present */
static int quad(int w, int h, int dw, int dh)
{
	D3DLOCKED_RECT lr;
	struct qv v[4];
	float u1 = (float)w / 256.0f, v1 = (float)h / 256.0f;
	int y;
	if (FAILED(IDirect3DTexture8_LockRect(tex, 0, &lr, NULL, 0)))
		return -1;
	for (y = 0; y < h; y++)
		memcpy((uint8_t *)lr.pBits + y * lr.Pitch, pic + y * w, (size_t)w * 4);
	IDirect3DTexture8_UnlockRect(tex, 0);
	memset(v, 0, sizeof v);
	v[0].x = -0.5f, v[0].y = -0.5f;
	v[1].x = (float)dw - 0.5f, v[1].y = -0.5f, v[1].u = u1;
	v[2].x = -0.5f, v[2].y = (float)dh - 0.5f, v[2].v = v1;
	v[3].x = (float)dw - 0.5f, v[3].y = (float)dh - 0.5f, v[3].u = u1, v[3].v = v1;
	for (y = 0; y < 4; y++)
		v[y].rhw = 1.0f;
	IDirect3DDevice8_BeginScene(dev);
	IDirect3DDevice8_SetTexture(dev, 0, (IDirect3DBaseTexture8 *)tex);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_COLOROP, D3DTOP_SELECTARG1);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_COLORARG1, D3DTA_TEXTURE);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_MAGFILTER, D3DTEXF_POINT);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_MINFILTER, D3DTEXF_POINT);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_LIGHTING, FALSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_ZENABLE, D3DZB_FALSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_CULLMODE, D3DCULL_NONE);
	IDirect3DDevice8_SetVertexShader(dev, QV_FVF);
	IDirect3DDevice8_DrawPrimitiveUP(dev, D3DPT_TRIANGLESTRIP, 2, v, sizeof v[0]);
	IDirect3DDevice8_EndScene(dev);
	return FAILED(IDirect3DDevice8_Present(dev, NULL, NULL, NULL, NULL)) ? -1 : 0;
}

static int lock_copy(int w, int h)
{
	IDirect3DSurface8 *bb;
	D3DLOCKED_RECT lr;
	int x, y;
	if (FAILED(IDirect3DDevice8_GetBackBuffer(dev, 0, D3DBACKBUFFER_TYPE_MONO, &bb)))
		return -1;
	if (FAILED(IDirect3DSurface8_LockRect(bb, &lr, NULL, 0))) {
		IDirect3DSurface8_Release(bb);
		return -1;
	}
	for (y = 0; y < h; y++) {
		const uint32_t *s = pic + y * w;
		uint8_t *d = (uint8_t *)lr.pBits + y * lr.Pitch;
		if (fmt == D3DFMT_X8R8G8B8 || fmt == D3DFMT_A8R8G8B8)
			memcpy(d, s, (size_t)w * 4);
		else if (fmt == D3DFMT_R5G6B5)
			for (x = 0; x < w; x++)
				((uint16_t *)d)[x] = (uint16_t)((s[x] >> 8 & 0xF800) | (s[x] >> 5 & 0x07E0) | (s[x] >> 3 & 0x1F));
		else
			for (x = 0; x < w; x++)
				((uint16_t *)d)[x] = (uint16_t)((s[x] >> 9 & 0x7C00) | (s[x] >> 6 & 0x03E0) | (s[x] >> 3 & 0x1F));
	}
	IDirect3DSurface8_UnlockRect(bb);
	IDirect3DSurface8_Release(bb);
	return 0;
}

static int present(void)
{
	HRESULT hr = IDirect3DDevice8_Present(dev, NULL, NULL, NULL, NULL);
	return FAILED(hr) ? -1 : 0;
}

static void run(const char *name, int n, int which, int w, int h)
{
	int i;
	for (i = 0; i < n + 10; i++) {
		int64_t a, b;
		pump();
		a = now_ns();
		if (which == 0)
			lock_copy(w, h);
		else if (which == 1)
			present();
		else if (which == 3)
			quad(240, 160, 480, 320);
		else {
			lock_copy(w, h);
			present();
		}
		b = now_ns();
		if (which == 0)
			present(); /* the queue drained as a frame's would be */
		if (i >= 10)
			samp[i - 10] = b - a;
	}
	stats(name, n);
}

int main(int argc, char **argv)
{
	typedef IDirect3D8 *(WINAPI * create_fn)(UINT);
	int n = argc > 1 ? atoi(argv[1]) : 300, i, full = argc > 2 && strcmp(argv[2], "-f") == 0;
	HMODULE lib = LoadLibraryA("d3d8.dll");
	create_fn create = lib ? (create_fn)(void (*)(void))GetProcAddress(lib, "Direct3DCreate8") : NULL;
	D3DDISPLAYMODE mode;
	D3DADAPTER_IDENTIFIER8 id;
	WNDCLASSA wc;
	if (n < 10 || n > MAXN)
		n = 300;
	QueryPerformanceFrequency(&freq);
	if (!create) {
		printf("no d3d8.dll (DirectX 8 is not installed)\n");
		return 1;
	}
	d3d = create(D3D_SDK_VERSION);
	if (!d3d) {
		printf("Direct3DCreate8 failed\n");
		return 1;
	}
	IDirect3D8_GetAdapterDisplayMode(d3d, D3DADAPTER_DEFAULT, &mode);
	IDirect3D8_GetAdapterIdentifier(d3d, D3DADAPTER_DEFAULT, 0, &id);
	fmt = mode.Format;
	printf("adapter %s (%s), display %ux%u at %u Hz, format %d\n", id.Description, id.Driver, mode.Width, mode.Height,
	       mode.RefreshRate, (int)mode.Format);
	if (fmt != D3DFMT_X8R8G8B8 && fmt != D3DFMT_A8R8G8B8 && fmt != D3DFMT_R5G6B5 && fmt != D3DFMT_X1R5G5B5) {
		printf("the display's format %d is not one this tool copies to\n", (int)fmt);
		return 1;
	}
	for (i = 0; i < 640 * 480; i++)
		pic[i] = (uint32_t)i * 2654435761u;
	memset(&wc, 0, sizeof wc);
	wc.lpfnWndProc = proc;
	wc.hInstance = GetModuleHandleA(NULL);
	wc.lpszClassName = "d3d8cal";
	wc.hCursor = LoadCursorA(NULL, (LPCSTR)IDC_ARROW);
	RegisterClassA(&wc);
	wnd = CreateWindowA("d3d8cal", "d3d8cal", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 40, 40, 300, 200, NULL, NULL,
			    wc.hInstance, NULL);
	client(240, 160);
	if (reset(240, 160, 0))
		return 1;
	run("lock-copy-1x", n, 0, 240, 160);
	run("present-1x", n, 1, 240, 160);
	client(480, 320);
	run("present-2x", n, 1, 240, 160);
	run("show-2x", n, 2, 240, 160);
	if (reset(480, 320, 0))
		return 1;
	run("quad-2x", n, 3, 240, 160);
	client(640, 480);
	if (reset(640, 480, 0))
		return 1;
	run("lock-copy-big", n, 0, 640, 480);
	run("present-big", n, 1, 640, 480);
	if (full) {
		IDirect3DTexture8_Release(tex);
		tex = NULL;
		IDirect3DDevice8_Release(dev);
		dev = NULL;
		SetWindowLongA(wnd, GWL_STYLE, WS_POPUP | WS_VISIBLE);
		if (reset(640, 480, 1) == 0)
			run("flip-quad-2x", n, 3, 240, 160);
	}
	if (tex)
		IDirect3DTexture8_Release(tex);
	IDirect3DDevice8_Release(dev);
	IDirect3D8_Release(d3d);
	DestroyWindow(wnd);
	return 0;
}
