/* d3d8blnd.c - a Direct3D 8 device's blend into an A1R5G5B5 render target, every case of a source channel and a
 * stored one, asked of the device on the Windows machine: what src/hostisa/d3d8/blend.lisp describes.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 *   d3d8blnd OUT     writes the stored values to OUT, a text file
 *
 * A 256 x 64 A1R5G5B5 target: row y holds the stored field D5 = y & 31 in R, G and B and the mask bit y >> 5
 * (CopyRects from an image surface), then one point a pixel (D3DPT_POINTLIST, XYZRHW | DIFFUSE, the pixel's
 * centre), column x the source channel S8 = x in R, G and B, dither off, the mode's blend; the target read back
 * (CopyRects to an image surface). A mode is a line "mode N SRC DEST OP ALPHA" (D3DBLEND, D3DBLEND, D3DBLENDOP,
 * the source alpha; SRC 0: the blend off), then 64 lines, one a row: 256 stored R fields as base-32 digits
 * (0-9 a-v), a space, the 256 stored mask bits. Mode "alpha": the blend off, colour 0, column x the source
 * alpha x: the stored mask bit is the alpha's conversion to one bit. The G and B fields are checked equal to R
 * (a line "differs" says where not).
 * Compile: i686-w64-mingw32-gcc -O2 -mcrtdll=msvcrt-os -D_WIN32_WINNT=0x0400 -o D3D8BLND.EXE d3d8blnd.c -lgdi32 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <d3d8.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static IDirect3DDevice8 *dev;
static IDirect3DSurface8 *rt, *img;

struct v {
	float x, y, z, rhw;
	DWORD c;
};

static struct v pts[256 * 64];

static LRESULT CALLBACK proc(HWND h, UINT msg, WPARAM wp, LPARAM lp)
{
	return DefWindowProcA(h, msg, wp, lp);
}

/* the target's rows: D5 = y & 31 in R G B, the mask bit y >> 5 */
static int fill(void)
{
	D3DLOCKED_RECT lr;
	int x, y;
	if (FAILED(IDirect3DSurface8_LockRect(img, &lr, NULL, 0)))
		return -1;
	for (y = 0; y < 64; y++)
		for (x = 0; x < 256; x++) {
			unsigned d = (unsigned)y & 31;
			((uint16_t *)((uint8_t *)lr.pBits + y * lr.Pitch))[x] =
			    (uint16_t)((y >> 5) << 15 | d << 10 | d << 5 | d);
		}
	IDirect3DSurface8_UnlockRect(img);
	return FAILED(IDirect3DDevice8_CopyRects(dev, img, NULL, 0, rt, NULL)) ? -1 : 0;
}

static int mode(FILE *out, const char *name, int src, int dst, int op, int alpha)
{
	D3DLOCKED_RECT lr;
	int x, y, bad = 0;
	if (fill())
		return -1;
	for (y = 0; y < 64; y++)
		for (x = 0; x < 256; x++) {
			struct v *p = &pts[y * 256 + x];
			unsigned s = alpha < 0 ? 0 : (unsigned)x, a = alpha < 0 ? (unsigned)x : (unsigned)alpha;
			p->x = (float)x, p->y = (float)y, p->z = 0.5f, p->rhw = 1.0f;
			p->c = a << 24 | s << 16 | s << 8 | s;
		}
	IDirect3DDevice8_SetRenderState(dev, D3DRS_ALPHABLENDENABLE, src ? TRUE : FALSE);
	if (src) {
		IDirect3DDevice8_SetRenderState(dev, D3DRS_SRCBLEND, (DWORD)src);
		IDirect3DDevice8_SetRenderState(dev, D3DRS_DESTBLEND, (DWORD)dst);
		IDirect3DDevice8_SetRenderState(dev, D3DRS_BLENDOP, (DWORD)op);
	}
	IDirect3DDevice8_BeginScene(dev);
	IDirect3DDevice8_DrawPrimitiveUP(dev, D3DPT_POINTLIST, 256 * 64, pts, sizeof pts[0]);
	IDirect3DDevice8_EndScene(dev);
	if (FAILED(IDirect3DDevice8_CopyRects(dev, rt, NULL, 0, img, NULL)) ||
	    FAILED(IDirect3DSurface8_LockRect(img, &lr, NULL, D3DLOCK_READONLY)))
		return -1;
	fprintf(out, "mode %s %d %d %d %d\n", name, src, dst, op, alpha);
	for (y = 0; y < 64; y++) {
		const uint16_t *row = (const uint16_t *)((const uint8_t *)lr.pBits + y * lr.Pitch);
		for (x = 0; x < 256; x++)
			fputc("0123456789abcdefghijklmnopqrstuv"[(row[x] >> 10) & 31], out);
		fputc(' ', out);
		for (x = 0; x < 256; x++) {
			fputc('0' + (row[x] >> 15), out);
			if (((row[x] >> 10) & 31) != ((row[x] >> 5) & 31) || ((row[x] >> 10) & 31) != (row[x] & 31))
				bad++;
		}
		fputc('\n', out);
	}
	IDirect3DSurface8_UnlockRect(img);
	if (bad)
		fprintf(out, "differs %s: %d pixels whose R G B are not equal\n", name, bad);
	printf("mode %s: done%s\n", name, bad ? " (channels differ)" : "");
	return 0;
}

int main(int argc, char **argv)
{
	typedef IDirect3D8 *(WINAPI * create_fn)(UINT);
	HMODULE lib = LoadLibraryA("d3d8.dll");
	create_fn create = lib ? (create_fn)(void (*)(void))GetProcAddress(lib, "Direct3DCreate8") : NULL;
	IDirect3D8 *d3d;
	D3DDISPLAYMODE dm;
	D3DPRESENT_PARAMETERS pp;
	WNDCLASSA wc;
	HWND wnd;
	FILE *out;
	if (argc < 2 || !(out = fopen(argv[1], "w"))) {
		printf("usage: d3d8blnd OUT\n");
		return 2;
	}
	if (!create || !(d3d = create(D3D_SDK_VERSION))) {
		printf("no Direct3D 8\n");
		return 1;
	}
	IDirect3D8_GetAdapterDisplayMode(d3d, D3DADAPTER_DEFAULT, &dm);
	memset(&wc, 0, sizeof wc);
	wc.lpfnWndProc = proc;
	wc.hInstance = GetModuleHandleA(NULL);
	wc.lpszClassName = "d3d8blnd";
	RegisterClassA(&wc);
	wnd = CreateWindowA("d3d8blnd", "d3d8blnd", WS_OVERLAPPEDWINDOW, 0, 0, 100, 100, NULL, NULL, wc.hInstance, NULL);
	memset(&pp, 0, sizeof pp);
	pp.BackBufferWidth = 64, pp.BackBufferHeight = 64, pp.BackBufferFormat = dm.Format, pp.BackBufferCount = 1;
	pp.SwapEffect = D3DSWAPEFFECT_COPY, pp.hDeviceWindow = wnd, pp.Windowed = TRUE;
	if (FAILED(IDirect3D8_CreateDevice(d3d, D3DADAPTER_DEFAULT, D3DDEVTYPE_HAL, wnd,
					   D3DCREATE_SOFTWARE_VERTEXPROCESSING, &pp, &dev)) ||
	    FAILED(IDirect3DDevice8_CreateRenderTarget(dev, 256, 64, D3DFMT_A1R5G5B5, D3DMULTISAMPLE_NONE, FALSE, &rt)) ||
	    FAILED(IDirect3DDevice8_CreateImageSurface(dev, 256, 64, D3DFMT_A1R5G5B5, &img))) {
		printf("no device, target or image\n");
		return 1;
	}
	IDirect3DDevice8_SetRenderTarget(dev, rt, NULL);
	IDirect3DDevice8_SetVertexShader(dev, D3DFVF_XYZRHW | D3DFVF_DIFFUSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_LIGHTING, FALSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_ZENABLE, D3DZB_FALSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_CULLMODE, D3DCULL_NONE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_DITHERENABLE, FALSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_SHADEMODE, D3DSHADE_FLAT);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_COLOROP, D3DTOP_SELECTARG1);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_COLORARG1, D3DTA_DIFFUSE);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_ALPHAOP, D3DTOP_SELECTARG1);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_ALPHAARG1, D3DTA_DIFFUSE);
	mode(out, "off", 0, 0, 0, 255);
	mode(out, "alpha", 0, 0, 0, -1);
	mode(out, "add", D3DBLEND_ONE, D3DBLEND_ONE, D3DBLENDOP_ADD, 255);
	mode(out, "revsub", D3DBLEND_ONE, D3DBLEND_ONE, D3DBLENDOP_REVSUBTRACT, 255);
	mode(out, "sub", D3DBLEND_ONE, D3DBLEND_ONE, D3DBLENDOP_SUBTRACT, 255);
	mode(out, "half", D3DBLEND_SRCALPHA, D3DBLEND_INVSRCALPHA, D3DBLENDOP_ADD, 128);
	mode(out, "half127", D3DBLEND_SRCALPHA, D3DBLEND_INVSRCALPHA, D3DBLENDOP_ADD, 127);
	mode(out, "quarter", D3DBLEND_SRCALPHA, D3DBLEND_ONE, D3DBLENDOP_ADD, 64);
	mode(out, "quarter63", D3DBLEND_SRCALPHA, D3DBLEND_ONE, D3DBLENDOP_ADD, 63);
	mode(out, "dstcolor", D3DBLEND_DESTCOLOR, D3DBLEND_ZERO, D3DBLENDOP_ADD, 255);
	fclose(out);
	IDirect3DSurface8_Release(img);
	IDirect3DSurface8_Release(rt);
	IDirect3DDevice8_Release(dev);
	IDirect3D8_Release(d3d);
	DestroyWindow(wnd);
	return 0;
}
