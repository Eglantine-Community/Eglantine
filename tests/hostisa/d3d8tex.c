/* d3d8tex.c - a Direct3D 8 device's textured draw into an A1R5G5B5 render target, asked of the device on the
 * Windows machine: what src/present/d8raster.lisp's textured mode relies on.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 *   d3d8tex          prints the stored pixels
 *
 * A 4 x 4 A8R8G8B8 texture (managed pool), a texel a kind of src/present/d8raster.lisp's DP-TEXEL: column 0 the
 * transparent texel 0, 1 alpha 1 (a texel without bit 15), 2 alpha 255 (with it), 3 alpha 128; rows 0 to 3 the
 * colours black, white, 0x080808 (the 5-bit field 1) and 0x848484 (16). Drawn by one quad of two triangles
 * (XYZRHW | DIFFUSE | TEX1, stride 28: d8raster's vertices) over a 4 x 4 target filled with 5555h, each pixel
 * centre on a texel centre, point filtered, SELECTARG1 of the texture for colour and alpha, the alpha test
 * GREATER 0, the blend off; then the same with FVF XYZRHW | TEX1 (stride 24) as a check of the layout. The
 * target read back (CopyRects to an image surface), each pixel in hex.
 * Compile: i686-w64-mingw32-gcc -O2 -mcrtdll=msvcrt-os -D_WIN32_WINNT=0x0400 -o D3D8TEX.EXE d3d8tex.c -lgdi32 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <d3d8.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static IDirect3DDevice8 *dev;
static IDirect3DSurface8 *rt, *img;
static IDirect3DTexture8 *tex;

struct v {
	float x, y, z, rhw;
	DWORD c;
	float u, v;
};

static LRESULT CALLBACK proc(HWND h, UINT msg, WPARAM wp, LPARAM lp)
{
	return DefWindowProcA(h, msg, wp, lp);
}

static int run(const char *name)
{
	static const DWORD alpha[4] = {0, 1, 255, 128}, rgb[4] = {0, 0xFFFFFF, 0x080808, 0x848484};
	static const float cx[6] = {0, 4, 0, 4, 4, 0}, cy[6] = {0, 0, 4, 0, 4, 4};
	struct v q[6];
	D3DLOCKED_RECT lr;
	int x, y, i;
	/* the target: 5555h */
	if (FAILED(IDirect3DSurface8_LockRect(img, &lr, NULL, 0)))
		return -1;
	for (y = 0; y < 4; y++)
		for (x = 0; x < 4; x++)
			((uint16_t *)((uint8_t *)lr.pBits + y * lr.Pitch))[x] = 0x5555;
	IDirect3DSurface8_UnlockRect(img);
	if (FAILED(IDirect3DDevice8_CopyRects(dev, img, NULL, 0, rt, NULL)))
		return -1;
	/* the texture */
	if (FAILED(IDirect3DTexture8_LockRect(tex, 0, &lr, NULL, 0)))
		return -1;
	for (y = 0; y < 4; y++)
		for (x = 0; x < 4; x++)
			((DWORD *)((uint8_t *)lr.pBits + y * lr.Pitch))[x] = (x == 0 ? 0 : alpha[x] << 24 | rgb[y]);
	IDirect3DTexture8_UnlockRect(tex, 0);
	for (i = 0; i < 6; i++) {
		q[i].x = cx[i], q[i].y = cy[i], q[i].z = 0.0f, q[i].rhw = 1.0f, q[i].c = 0xFFFFFFFF;
		q[i].u = (cx[i] + 0.5f) / 4.0f, q[i].v = (cy[i] + 0.5f) / 4.0f;
	}
	IDirect3DDevice8_BeginScene(dev);
	if (strcmp(name, "fvf144") == 0) {
		IDirect3DDevice8_SetVertexShader(dev, D3DFVF_XYZRHW | D3DFVF_DIFFUSE | D3DFVF_TEX1);
		IDirect3DDevice8_DrawPrimitiveUP(dev, D3DPT_TRIANGLELIST, 2, q, sizeof q[0]);
	} else {
		/* XYZRHW | TEX1: the texel coordinate where the colour is */
		struct {
			float x, y, z, rhw, u, v;
		} p[6];
		for (i = 0; i < 6; i++)
			p[i].x = q[i].x, p[i].y = q[i].y, p[i].z = 0.0f, p[i].rhw = 1.0f, p[i].u = q[i].u, p[i].v = q[i].v;
		IDirect3DDevice8_SetVertexShader(dev, D3DFVF_XYZRHW | D3DFVF_TEX1);
		IDirect3DDevice8_DrawPrimitiveUP(dev, D3DPT_TRIANGLELIST, 2, p, sizeof p[0]);
	}
	IDirect3DDevice8_EndScene(dev);
	if (FAILED(IDirect3DDevice8_CopyRects(dev, rt, NULL, 0, img, NULL)) ||
	    FAILED(IDirect3DSurface8_LockRect(img, &lr, NULL, D3DLOCK_READONLY)))
		return -1;
	printf("%s:", name);
	for (y = 0; y < 4; y++) {
		printf(" ");
		for (x = 0; x < 4; x++)
			printf(" %04x", ((const uint16_t *)((const uint8_t *)lr.pBits + y * lr.Pitch))[x]);
	}
	printf("\n");
	IDirect3DSurface8_UnlockRect(img);
	return 0;
}

int main(void)
{
	typedef IDirect3D8 *(WINAPI * create_fn)(UINT);
	HMODULE lib = LoadLibraryA("d3d8.dll");
	create_fn create = lib ? (create_fn)(void (*)(void))GetProcAddress(lib, "Direct3DCreate8") : NULL;
	IDirect3D8 *d3d;
	D3DDISPLAYMODE dm;
	D3DPRESENT_PARAMETERS pp;
	WNDCLASSA wc;
	HWND wnd;
	if (!create || !(d3d = create(D3D_SDK_VERSION))) {
		printf("no Direct3D 8\n");
		return 1;
	}
	IDirect3D8_GetAdapterDisplayMode(d3d, D3DADAPTER_DEFAULT, &dm);
	memset(&wc, 0, sizeof wc);
	wc.lpfnWndProc = proc;
	wc.hInstance = GetModuleHandleA(NULL);
	wc.lpszClassName = "d3d8tex";
	RegisterClassA(&wc);
	wnd = CreateWindowA("d3d8tex", "d3d8tex", WS_OVERLAPPEDWINDOW, 0, 0, 100, 100, NULL, NULL, wc.hInstance, NULL);
	memset(&pp, 0, sizeof pp);
	pp.BackBufferWidth = 16, pp.BackBufferHeight = 16, pp.BackBufferFormat = dm.Format, pp.BackBufferCount = 1;
	pp.SwapEffect = D3DSWAPEFFECT_COPY, pp.hDeviceWindow = wnd, pp.Windowed = TRUE;
	if (FAILED(IDirect3D8_CreateDevice(d3d, D3DADAPTER_DEFAULT, D3DDEVTYPE_HAL, wnd,
					   D3DCREATE_SOFTWARE_VERTEXPROCESSING | D3DCREATE_FPU_PRESERVE, &pp, &dev)) ||
	    FAILED(IDirect3DDevice8_CreateRenderTarget(dev, 4, 4, D3DFMT_A1R5G5B5, D3DMULTISAMPLE_NONE, FALSE, &rt)) ||
	    FAILED(IDirect3DDevice8_CreateImageSurface(dev, 4, 4, D3DFMT_A1R5G5B5, &img)) ||
	    FAILED(IDirect3DDevice8_CreateTexture(dev, 4, 4, 1, 0, D3DFMT_A8R8G8B8, D3DPOOL_MANAGED, &tex))) {
		printf("no device, target, image or texture\n");
		return 1;
	}
	IDirect3DDevice8_SetRenderTarget(dev, rt, NULL);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_LIGHTING, FALSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_ZENABLE, D3DZB_FALSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_CULLMODE, D3DCULL_NONE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_DITHERENABLE, FALSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_ALPHABLENDENABLE, FALSE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_ALPHATESTENABLE, TRUE);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_ALPHAFUNC, D3DCMP_GREATER);
	IDirect3DDevice8_SetRenderState(dev, D3DRS_ALPHAREF, 0);
	IDirect3DDevice8_SetTexture(dev, 0, (IDirect3DBaseTexture8 *)tex);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_COLOROP, D3DTOP_SELECTARG1);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_COLORARG1, D3DTA_TEXTURE);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_ALPHAOP, D3DTOP_SELECTARG1);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_ALPHAARG1, D3DTA_TEXTURE);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_MAGFILTER, D3DTEXF_POINT);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_MINFILTER, D3DTEXF_POINT);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_ADDRESSU, D3DTADDRESS_CLAMP);
	IDirect3DDevice8_SetTextureStageState(dev, 0, D3DTSS_ADDRESSV, D3DTADDRESS_CLAMP);
	run("fvf144");
	run("fvf104");
	IDirect3DTexture8_Release(tex);
	IDirect3DSurface8_Release(img);
	IDirect3DSurface8_Release(rt);
	IDirect3DDevice8_Release(dev);
	IDirect3D8_Release(d3d);
	DestroyWindow(wnd);
	return 0;
}
