/* d3d8clip.c - the facts of a Direct3D 8 device that the d3d8 description (src/hostisa/d3d8) states, asked of the
 * device itself on the Windows machine: what its caps say, and what it draws.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 *   d3d8clip       prints each fact on a line of its own
 *
 * The facts:
 *   caps        the blend factors (SrcBlendCaps, DestBlendCaps), D3DPMISCCAPS_BLENDOP and _COLORWRITEENABLE,
 *               D3DPRASTERCAPS_DITHER, the texture caps' POW2, the largest texture
 *   rt FMT      each 16- and 32-bit format: CheckDeviceFormat as a render target on the display's format
 *   clip FMT    a 64 x 64 render target of FMT cleared to 0, the viewport (16, 16, 32, 32), one triangle strip of
 *               pretransformed vertices (D3DFVF_XYZRHW | D3DFVF_DIFFUSE) covering the whole target: the pixels
 *               written inside and outside the viewport, read back (CopyRects to a lockable image surface)
 *   edge        the same target, viewport the whole: a quad from (8, 8) to (24, 24) in pixel corners (each
 *               vertex - 0.5): the rows and columns written, to tell the device's fill rule
 * Compile: i686-w64-mingw32-gcc -O2 -mcrtdll=msvcrt-os -D_WIN32_WINNT=0x0400 -o D3D8CLIP.EXE d3d8clip.c -lgdi32 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <d3d8.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static IDirect3D8 *d3d;
static IDirect3DDevice8 *dev;
static D3DDISPLAYMODE mode;

struct v {
	float x, y, z, rhw;
	DWORD c;
};

static LRESULT CALLBACK proc(HWND h, UINT msg, WPARAM wp, LPARAM lp)
{
	return DefWindowProcA(h, msg, wp, lp);
}

static const char *fmt_name(D3DFORMAT f)
{
	switch (f) {
	case D3DFMT_A8R8G8B8: return "A8R8G8B8";
	case D3DFMT_X8R8G8B8: return "X8R8G8B8";
	case D3DFMT_R5G6B5: return "R5G6B5";
	case D3DFMT_X1R5G5B5: return "X1R5G5B5";
	case D3DFMT_A1R5G5B5: return "A1R5G5B5";
	case D3DFMT_A4R4G4B4: return "A4R4G4B4";
	default: return "?";
	}
}

/* the pixels of a W x H render target of FMT that are not 0: in the rectangle (X0, Y0)-(X1, Y1) and out of it;
   ROWS and COLS, when given, get each row's and column's count */
static int read_back(IDirect3DSurface8 *rt, D3DFORMAT f, int w, int h, int x0, int y0, int x1, int y1, int *in,
		     int *out, int *rows, int *cols)
{
	IDirect3DSurface8 *img;
	D3DLOCKED_RECT lr;
	int x, y, bpp = (f == D3DFMT_A8R8G8B8 || f == D3DFMT_X8R8G8B8) ? 4 : 2;
	*in = *out = 0;
	if (FAILED(IDirect3DDevice8_CreateImageSurface(dev, (UINT)w, (UINT)h, f, &img)))
		return -1;
	if (FAILED(IDirect3DDevice8_CopyRects(dev, rt, NULL, 0, img, NULL)) ||
	    FAILED(IDirect3DSurface8_LockRect(img, &lr, NULL, D3DLOCK_READONLY))) {
		IDirect3DSurface8_Release(img);
		return -1;
	}
	for (y = 0; y < h; y++)
		for (x = 0; x < w; x++) {
			const uint8_t *p = (const uint8_t *)lr.pBits + y * lr.Pitch + x * bpp;
			uint32_t v = bpp == 4 ? *(const uint32_t *)p & 0xFFFFFF : *(const uint16_t *)p & 0x7FFF;
			if (!v)
				continue;
			if (x >= x0 && x < x1 && y >= y0 && y < y1)
				(*in)++;
			else
				(*out)++;
			if (rows)
				rows[y]++;
			if (cols)
				cols[x]++;
		}
	IDirect3DSurface8_UnlockRect(img);
	IDirect3DSurface8_Release(img);
	return 0;
}

static void quad(float x0, float y0, float x1, float y1)
{
	struct v q[4] = {
		{x0, y0, 0.5f, 1.0f, 0xFFFFFFFF}, {x1, y0, 0.5f, 1.0f, 0xFFFFFFFF},
		{x0, y1, 0.5f, 1.0f, 0xFFFFFFFF}, {x1, y1, 0.5f, 1.0f, 0xFFFFFFFF},
	};
	IDirect3DDevice8_SetVertexShader(dev, D3DFVF_XYZRHW | D3DFVF_DIFFUSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_LIGHTING, FALSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_ZENABLE, D3DZB_FALSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_CULLMODE, D3DCULL_NONE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_DITHERENABLE, FALSE);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_COLOROP, D3DTOP_SELECTARG1);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_COLORARG1, D3DTA_DIFFUSE);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_ALPHAOP, D3DTOP_SELECTARG1);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_ALPHAARG1, D3DTA_DIFFUSE);
	IDirect3DDevice8_BeginScene(dev);
	IDirect3DDevice8_DrawPrimitiveUP(dev, D3DPT_TRIANGLESTRIP, 2, q, sizeof q[0]);
	IDirect3DDevice8_EndScene(dev);
}

static void test_format(D3DFORMAT f)
{
	IDirect3DSurface8 *rt, *old;
	D3DVIEWPORT8 vp;
	int in, out, rows[64], cols[64], i, first, last;
	HRESULT hr = IDirect3D8_CheckDeviceFormat(d3d, D3DADAPTER_DEFAULT, D3DDEVTYPE_HAL, mode.Format,
						  D3DUSAGE_RENDERTARGET, D3DRTYPE_SURFACE, f);
	printf("rt %s: %s\n", fmt_name(f), SUCCEEDED(hr) ? "yes" : "no");
	if (FAILED(hr))
		return;
	if (FAILED(IDirect3DDevice8_CreateRenderTarget(dev, 64, 64, f, D3DMULTISAMPLE_NONE, TRUE, &rt))) {
		printf("clip %s: CreateRenderTarget failed\n", fmt_name(f));
		return;
	}
	IDirect3DDevice8_GetRenderTarget(dev, &old);
	IDirect3DDevice8_SetRenderTarget(dev, rt, NULL);
	IDirect3DDevice8_Clear(dev, 0, NULL, D3DCLEAR_TARGET, 0, 1.0f, 0);
	vp.X = 16, vp.Y = 16, vp.Width = 32, vp.Height = 32, vp.MinZ = 0.0f, vp.MaxZ = 1.0f;
	IDirect3DDevice8_SetViewport(dev, &vp);
	quad(-0.5f, -0.5f, 63.5f, 63.5f);
	if (read_back(rt, f, 64, 64, 16, 16, 48, 48, &in, &out, NULL, NULL) == 0)
		printf("clip %s: viewport (16,16,32,32), a quad over the whole target: %d in, %d out\n", fmt_name(f), in,
		       out);
	else
		printf("clip %s: read back failed\n", fmt_name(f));
	IDirect3DDevice8_Clear(dev, 0, NULL, D3DCLEAR_TARGET, 0, 1.0f, 0);
	vp.X = 0, vp.Y = 0, vp.Width = 64, vp.Height = 64;
	IDirect3DDevice8_SetViewport(dev, &vp);
	quad(7.5f, 7.5f, 23.5f, 23.5f);
	memset(rows, 0, sizeof rows);
	memset(cols, 0, sizeof cols);
	if (read_back(rt, f, 64, 64, 0, 0, 64, 64, &in, &out, rows, cols) == 0) {
		for (first = -1, last = -1, i = 0; i < 64; i++)
			if (rows[i]) {
				if (first < 0)
					first = i;
				last = i;
			}
		printf("edge %s: corners (8,8)-(24,24): %d pixels, rows %d..%d", fmt_name(f), in, first, last);
		for (first = -1, last = -1, i = 0; i < 64; i++)
			if (cols[i]) {
				if (first < 0)
					first = i;
				last = i;
			}
		printf(", columns %d..%d\n", first, last);
	}
	IDirect3DDevice8_SetRenderTarget(dev, old, NULL);
	IDirect3DSurface8_Release(old);
	IDirect3DSurface8_Release(rt);
}

int main(void)
{
	typedef IDirect3D8 *(WINAPI * create_fn)(UINT);
	HMODULE lib = LoadLibraryA("d3d8.dll");
	create_fn create = lib ? (create_fn)(void (*)(void))GetProcAddress(lib, "Direct3DCreate8") : NULL;
	D3DPRESENT_PARAMETERS pp;
	D3DCAPS8 caps;
	WNDCLASSA wc;
	HWND wnd;
	if (!create || !(d3d = create(D3D_SDK_VERSION))) {
		printf("no Direct3D 8\n");
		return 1;
	}
	IDirect3D8_GetAdapterDisplayMode(d3d, D3DADAPTER_DEFAULT, &mode);
	IDirect3D8_GetDeviceCaps(d3d, D3DADAPTER_DEFAULT, D3DDEVTYPE_HAL, &caps);
	printf("caps src-blend %08lx dest-blend %08lx misc %08lx (blendop %d, colorwriteenable %d) raster %08lx "
	       "(dither %d) texture %08lx (pow2 %d) max texture %lux%lu\n",
	       (unsigned long)caps.SrcBlendCaps, (unsigned long)caps.DestBlendCaps, (unsigned long)caps.PrimitiveMiscCaps,
	       !!(caps.PrimitiveMiscCaps & D3DPMISCCAPS_BLENDOP), !!(caps.PrimitiveMiscCaps & D3DPMISCCAPS_COLORWRITEENABLE),
	       (unsigned long)caps.RasterCaps, !!(caps.RasterCaps & D3DPRASTERCAPS_DITHER),
	       (unsigned long)caps.TextureCaps, !!(caps.TextureCaps & D3DPTEXTURECAPS_POW2),
	       (unsigned long)caps.MaxTextureWidth, (unsigned long)caps.MaxTextureHeight);
	printf("caps texture op %08lx, stages %lu, textures %lu\n", (unsigned long)caps.TextureOpCaps,
	       (unsigned long)caps.MaxTextureBlendStages, (unsigned long)caps.MaxSimultaneousTextures);
	memset(&wc, 0, sizeof wc);
	wc.lpfnWndProc = proc;
	wc.hInstance = GetModuleHandleA(NULL);
	wc.lpszClassName = "d3d8clip";
	RegisterClassA(&wc);
	wnd = CreateWindowA("d3d8clip", "d3d8clip", WS_OVERLAPPEDWINDOW, 0, 0, 100, 100, NULL, NULL, wc.hInstance, NULL);
	memset(&pp, 0, sizeof pp);
	pp.BackBufferWidth = 64;
	pp.BackBufferHeight = 64;
	pp.BackBufferFormat = mode.Format;
	pp.BackBufferCount = 1;
	pp.SwapEffect = D3DSWAPEFFECT_COPY;
	pp.hDeviceWindow = wnd;
	pp.Windowed = TRUE;
	if (FAILED(IDirect3D8_CreateDevice(d3d, D3DADAPTER_DEFAULT, D3DDEVTYPE_HAL, wnd,
					   D3DCREATE_SOFTWARE_VERTEXPROCESSING, &pp, &dev))) {
		printf("CreateDevice failed\n");
		return 1;
	}
	test_format(D3DFMT_A1R5G5B5);
	test_format(D3DFMT_X1R5G5B5);
	test_format(D3DFMT_R5G6B5);
	test_format(D3DFMT_X8R8G8B8);
	test_format(D3DFMT_A8R8G8B8);
	IDirect3DDevice8_Release(dev);
	IDirect3D8_Release(d3d);
	DestroyWindow(wnd);
	return 0;
}
