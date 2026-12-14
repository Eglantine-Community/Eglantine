/* dx8.c - the dx8 resolute: src/hostisa/d3d8's calls made on a Direct3D 8 device (Windows).
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Each function is one device call, or the device's own steps (dx8.h). d3d8.dll is loaded when the presenter
 * opens: a Windows without DirectX 8 answers -1 and the presenter draws nothing on it. The device is windowed
 * on a hidden window of its own (it never presents: the pictures go to the screen resolute), made with
 * D3DCREATE_FPU_PRESERVE (Direct3D 8 otherwise sets the x87 to single precision, the guest's arithmetic's
 * loss) and software vertex processing (pretransformed vertices: nothing to transform). Draws are made in one
 * scene, ended before the CPU reads or writes a target (CopyRects outside a scene). Values: [MINGW-D3D8].
 *
 * An object is its address: SET-RENDER-TARGET names a target HOST-D3D8-TARGET made. SetViewport takes a
 * rectangle inside the target: the viewport given is clipped to it, as src/hostisa/d3d8/derive.lisp states the
 * scissor. A texture is an object too: HOST-D3D8-TEXTURE makes one level in the managed pool at an address,
 * SET-TEXTURE binds the one at its address (0: none).
 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <d3d8.h>
#include <stdint.h>
#include <string.h>

#include "ctilrt.h"
#include "dx8.h"

#define D8_TARGETS 4
#define D8_TEXTURES 64

static HMODULE d8_lib;
static IDirect3D8 *d8_d3d;
static IDirect3DDevice8 *d8_dev;
static HWND d8_wnd;
static int d8_scene;
static struct {
	uint32_t address, width, height, format;
	IDirect3DSurface8 *rt, *img; /* the target and a system-memory image of its size and format */
} d8_targets[D8_TARGETS];
static uint32_t d8_rt_w, d8_rt_h; /* the current target's size */
static struct {
	uint32_t address, width, height;
	IDirect3DTexture8 *tex;
} d8_textures[D8_TEXTURES];
static uint16_t d8_stage[1024 * 512];
static uint32_t d8_stage32[256 * 256];
static struct d8_v {
	float x, y, z, rhw;
	DWORD c;
	float u, v; /* read only with D3DFVF_TEX1 (stride 28) */
} d8_verts[16];
static struct d8_v20 {
	float x, y, z, rhw;
	DWORD c;
} d8_verts20[16];

static float d8_f32(uint32_t bits)
{
	float f;
	memcpy(&f, &bits, 4);
	return f;
}

static LRESULT CALLBACK d8_proc(HWND h, UINT msg, WPARAM wp, LPARAM lp)
{
	return DefWindowProcA(h, msg, wp, lp);
}

static int d8_find(uint32_t address)
{
	int i;
	for (i = 0; i < D8_TARGETS; i++)
		if (d8_targets[i].rt && d8_targets[i].address == address)
			return i;
	return -1;
}

static void d8_end_scene(void)
{
	if (d8_scene) {
		IDirect3DDevice8_EndScene(d8_dev);
		d8_scene = 0;
	}
}

int32_t CTIL_N(host_d3d8_open)(void)
{
	typedef IDirect3D8 *(WINAPI * create_fn)(UINT);
	create_fn create;
	D3DDISPLAYMODE mode;
	D3DPRESENT_PARAMETERS pp;
	WNDCLASSA wc;
	if (d8_dev)
		return 0;
	if (!(d8_lib = LoadLibraryA("d3d8.dll")) ||
	    !(create = (create_fn)(void (*)(void))GetProcAddress(d8_lib, "Direct3DCreate8")) ||
	    !(d8_d3d = create(D3D_SDK_VERSION)) ||
	    FAILED(IDirect3D8_GetAdapterDisplayMode(d8_d3d, D3DADAPTER_DEFAULT, &mode)))
		return -1;
	memset(&wc, 0, sizeof wc);
	wc.lpfnWndProc = d8_proc;
	wc.hInstance = GetModuleHandleA(NULL);
	wc.lpszClassName = "xspe-d3d8";
	RegisterClassA(&wc);
	d8_wnd = CreateWindowA("xspe-d3d8", "xspe-d3d8", WS_POPUP, 0, 0, 16, 16, NULL, NULL, wc.hInstance, NULL);
	memset(&pp, 0, sizeof pp);
	pp.BackBufferWidth = 16, pp.BackBufferHeight = 16, pp.BackBufferFormat = mode.Format, pp.BackBufferCount = 1;
	pp.SwapEffect = D3DSWAPEFFECT_COPY, pp.hDeviceWindow = d8_wnd, pp.Windowed = TRUE;
	if (!d8_wnd || FAILED(IDirect3D8_CreateDevice(d8_d3d, D3DADAPTER_DEFAULT, D3DDEVTYPE_HAL, d8_wnd,
						     D3DCREATE_SOFTWARE_VERTEXPROCESSING | D3DCREATE_FPU_PRESERVE, &pp,
						     &d8_dev))) {
		d8_dev = NULL;
		return -1;
	}
	/* what no planned call sets: the fixed function of pretransformed vertices needs no lights or depth */
	IDirect3DDevice8_SetRenderState(d8_dev, D3DRS_LIGHTING, FALSE);
	IDirect3DDevice8_SetRenderState(d8_dev, D3DRS_ZENABLE, D3DZB_FALSE);
	IDirect3DDevice8_SetRenderState(d8_dev, D3DRS_DITHERENABLE, FALSE);
	return 0;
}

int32_t CTIL_N(host_d3d8_target)(uint32_t address, uint32_t width, uint32_t height, uint32_t format)
{
	int i;
	if (!d8_dev || d8_find(address) >= 0)
		return d8_dev ? 0 : -1;
	for (i = 0; i < D8_TARGETS && d8_targets[i].rt; i++)
		;
	if (i == D8_TARGETS)
		return -1;
	if (FAILED(IDirect3DDevice8_CreateRenderTarget(d8_dev, width, height, (D3DFORMAT)format, D3DMULTISAMPLE_NONE,
						       FALSE, &d8_targets[i].rt)))
		return d8_targets[i].rt = NULL, -1;
	if (FAILED(IDirect3DDevice8_CreateImageSurface(d8_dev, width, height, (D3DFORMAT)format, &d8_targets[i].img))) {
		IDirect3DSurface8_Release(d8_targets[i].rt);
		return d8_targets[i].rt = NULL, -1;
	}
	d8_targets[i].address = address, d8_targets[i].width = width, d8_targets[i].height = height;
	d8_targets[i].format = format;
	IDirect3DDevice8_Clear(d8_dev, 0, NULL, D3DCLEAR_TARGET, 0, 1.0f, 0);
	return 0;
}

void CTIL_N(host_d3d8_put16)(uint32_t i, uint32_t v)
{
	d8_stage[i & (1024 * 512 - 1)] = (uint16_t)v;
}

/* the rectangle clipped to target T -> 0, or -1 when nothing is left */
static int d8_rect(int t, uint32_t x, uint32_t y, uint32_t *w, uint32_t *h, RECT *r)
{
	if (x >= d8_targets[t].width || y >= d8_targets[t].height || !*w || !*h)
		return -1;
	if (*w > d8_targets[t].width - x)
		*w = d8_targets[t].width - x;
	if (*h > d8_targets[t].height - y)
		*h = d8_targets[t].height - y;
	r->left = (LONG)x, r->top = (LONG)y, r->right = (LONG)(x + *w), r->bottom = (LONG)(y + *h);
	return 0;
}

void CTIL_N(host_d3d8_upload)(uint32_t address, uint32_t x, uint32_t y, uint32_t width, uint32_t height)
{
	int t = d8_find(address);
	uint32_t w = width, h = height, j;
	D3DLOCKED_RECT lr;
	RECT r;
	POINT p;
	if (t < 0 || d8_rect(t, x, y, &w, &h, &r))
		return;
	d8_end_scene();
	if (FAILED(IDirect3DSurface8_LockRect(d8_targets[t].img, &lr, &r, 0)))
		return;
	for (j = 0; j < h; j++)
		memcpy((uint8_t *)lr.pBits + j * lr.Pitch, d8_stage + j * width, w * 2);
	IDirect3DSurface8_UnlockRect(d8_targets[t].img);
	p.x = r.left, p.y = r.top;
	IDirect3DDevice8_CopyRects(d8_dev, d8_targets[t].img, &r, 1, d8_targets[t].rt, &p);
}

int32_t CTIL_N(host_d3d8_read)(uint32_t address, uint32_t x, uint32_t y, uint32_t width, uint32_t height)
{
	int t = d8_find(address);
	uint32_t w = width, h = height, j;
	D3DLOCKED_RECT lr;
	RECT r;
	POINT p;
	if (t < 0 || d8_rect(t, x, y, &w, &h, &r) || w != width || h != height)
		return -1;
	d8_end_scene();
	p.x = r.left, p.y = r.top;
	if (FAILED(IDirect3DDevice8_CopyRects(d8_dev, d8_targets[t].rt, &r, 1, d8_targets[t].img, &p)) ||
	    FAILED(IDirect3DSurface8_LockRect(d8_targets[t].img, &lr, &r, D3DLOCK_READONLY)))
		return -1;
	for (j = 0; j < h; j++)
		memcpy(d8_stage + j * w, (const uint8_t *)lr.pBits + j * lr.Pitch, w * 2);
	IDirect3DSurface8_UnlockRect(d8_targets[t].img);
	return 0;
}

uint32_t CTIL_N(host_d3d8_get16)(uint32_t i)
{
	return d8_stage[i & (1024 * 512 - 1)];
}

void CTIL_N(host_d3d8_vertex)(uint32_t k, uint32_t x, uint32_t y, uint32_t color)
{
	struct d8_v20 *v = &d8_verts20[k & 15];
	v->x = d8_f32(x), v->y = d8_f32(y), v->z = 0.0f, v->rhw = 1.0f, v->c = color;
}

void CTIL_N(host_d3d8_vertex_uv)(uint32_t k, uint32_t x, uint32_t y, uint32_t color, uint32_t u, uint32_t v)
{
	struct d8_v *p = &d8_verts[k & 15];
	p->x = d8_f32(x), p->y = d8_f32(y), p->z = 0.0f, p->rhw = 1.0f, p->c = color, p->u = d8_f32(u), p->v = d8_f32(v);
}

static int d8_find_tex(uint32_t address)
{
	int i;
	for (i = 0; i < D8_TEXTURES; i++)
		if (d8_textures[i].tex && d8_textures[i].address == address)
			return i;
	return -1;
}

int32_t CTIL_N(host_d3d8_texture)(uint32_t address, uint32_t width, uint32_t height, uint32_t format)
{
	int i;
	if (!d8_dev)
		return -1;
	if (d8_find_tex(address) >= 0)
		return 0;
	for (i = 0; i < D8_TEXTURES && d8_textures[i].tex; i++)
		;
	if (i == D8_TEXTURES || width > 256 || height > 256 ||
	    FAILED(IDirect3DDevice8_CreateTexture(d8_dev, width, height, 1, 0, (D3DFORMAT)format, D3DPOOL_MANAGED,
						  &d8_textures[i].tex)))
		return -1;
	d8_textures[i].address = address, d8_textures[i].width = width, d8_textures[i].height = height;
	return 0;
}

void CTIL_N(host_d3d8_put32)(uint32_t i, uint32_t v)
{
	d8_stage32[i & (256 * 256 - 1)] = v;
}

int32_t CTIL_N(host_d3d8_tex_upload)(uint32_t address, uint32_t width, uint32_t height)
{
	int t = d8_find_tex(address);
	uint32_t j;
	D3DLOCKED_RECT lr;
	if (t < 0 || width > d8_textures[t].width || height > d8_textures[t].height ||
	    FAILED(IDirect3DTexture8_LockRect(d8_textures[t].tex, 0, &lr, NULL, 0)))
		return -1;
	for (j = 0; j < height; j++)
		memcpy((uint8_t *)lr.pBits + j * lr.Pitch, d8_stage32 + j * width, width * 4);
	return FAILED(IDirect3DTexture8_UnlockRect(d8_textures[t].tex, 0)) ? -1 : 0;
}

void CTIL_N(host_d3d8_close)(void)
{
	int i;
	if (!d8_dev)
		return;
	d8_end_scene();
	IDirect3DDevice8_SetTexture(d8_dev, 0, NULL);
	for (i = 0; i < D8_TEXTURES; i++)
		if (d8_textures[i].tex) {
			IDirect3DTexture8_Release(d8_textures[i].tex);
			d8_textures[i].tex = NULL;
		}
	for (i = 0; i < D8_TARGETS; i++)
		if (d8_targets[i].rt) {
			IDirect3DSurface8_Release(d8_targets[i].img);
			IDirect3DSurface8_Release(d8_targets[i].rt);
			d8_targets[i].rt = NULL;
		}
	IDirect3DDevice8_Release(d8_dev);
	IDirect3D8_Release(d8_d3d);
	DestroyWindow(d8_wnd);
	d8_dev = NULL, d8_d3d = NULL, d8_wnd = NULL;
}

/* ---- the planned calls ---- */

void CTIL_N(host_d3d8_set_render_target)(uint32_t address, uint32_t format, uint32_t width, uint32_t height,
					  uint32_t pitch)
{
	int t = d8_find(address);
	(void)format, (void)pitch;
	if (!d8_dev || t < 0)
		return;
	d8_end_scene();
	IDirect3DDevice8_SetRenderTarget(d8_dev, d8_targets[t].rt, NULL);
	d8_rt_w = width < d8_targets[t].width ? width : d8_targets[t].width;
	d8_rt_h = height < d8_targets[t].height ? height : d8_targets[t].height;
}

void CTIL_N(host_d3d8_set_viewport)(uint32_t x, uint32_t y, uint32_t width, uint32_t height, uint32_t min_z,
				     uint32_t max_z)
{
	D3DVIEWPORT8 vp;
	uint32_t x0 = x < d8_rt_w ? x : d8_rt_w, y0 = y < d8_rt_h ? y : d8_rt_h;
	uint32_t x1 = x + width < d8_rt_w ? x + width : d8_rt_w, y1 = y + height < d8_rt_h ? y + height : d8_rt_h;
	if (!d8_dev)
		return;
	vp.X = x0, vp.Y = y0, vp.Width = x1 > x0 ? x1 - x0 : 0, vp.Height = y1 > y0 ? y1 - y0 : 0;
	vp.MinZ = d8_f32(min_z), vp.MaxZ = d8_f32(max_z);
	IDirect3DDevice8_SetViewport(d8_dev, &vp);
}

#define D8_RS(name, state)                                                                                             \
	void CTIL_N(host_d3d8_##name)(uint32_t v)                                                                     \
	{                                                                                                              \
		if (d8_dev)                                                                                            \
			IDirect3DDevice8_SetRenderState(d8_dev, state, v);                                             \
	}
D8_RS(set_cull_mode, D3DRS_CULLMODE)
D8_RS(set_shade_mode, D3DRS_SHADEMODE)
D8_RS(set_alpha_blend_enable, D3DRS_ALPHABLENDENABLE)
D8_RS(set_src_blend, D3DRS_SRCBLEND)
D8_RS(set_dest_blend, D3DRS_DESTBLEND)
D8_RS(set_blend_op, D3DRS_BLENDOP)
D8_RS(set_color_write_enable, D3DRS_COLORWRITEENABLE)
D8_RS(set_alpha_test_enable, D3DRS_ALPHATESTENABLE)
D8_RS(set_alpha_func, D3DRS_ALPHAFUNC)
D8_RS(set_alpha_ref, D3DRS_ALPHAREF)
D8_RS(set_texture_factor, D3DRS_TEXTUREFACTOR)

void CTIL_N(host_d3d8_set_vertex_shader)(uint32_t fvf)
{
	if (d8_dev)
		IDirect3DDevice8_SetVertexShader(d8_dev, fvf);
}

#define D8_TSS(name, state)                                                                                            \
	void CTIL_N(host_d3d8_##name)(uint32_t stage, uint32_t v)                                                     \
	{                                                                                                              \
		if (d8_dev)                                                                                            \
			IDirect3DDevice8_SetTextureStageState(d8_dev, stage, state, v);                                \
	}
D8_TSS(set_color_op, D3DTSS_COLOROP)
D8_TSS(set_alpha_op, D3DTSS_ALPHAOP)
D8_TSS(set_color_arg0, D3DTSS_COLORARG0)
D8_TSS(set_color_arg1, D3DTSS_COLORARG1)
D8_TSS(set_color_arg2, D3DTSS_COLORARG2)
D8_TSS(set_alpha_arg0, D3DTSS_ALPHAARG0)
D8_TSS(set_alpha_arg1, D3DTSS_ALPHAARG1)
D8_TSS(set_alpha_arg2, D3DTSS_ALPHAARG2)
D8_TSS(set_mag_filter, D3DTSS_MAGFILTER)
D8_TSS(set_min_filter, D3DTSS_MINFILTER)
D8_TSS(set_address_u, D3DTSS_ADDRESSU)
D8_TSS(set_address_v, D3DTSS_ADDRESSV)

void CTIL_N(host_d3d8_set_texture)(uint32_t stage, uint32_t address, uint32_t format, uint32_t width,
				    uint32_t height, uint32_t pitch)
{
	int t = d8_find_tex(address);
	(void)format, (void)width, (void)height, (void)pitch;
	if (d8_dev)
		IDirect3DDevice8_SetTexture(d8_dev, stage, t >= 0 ? (IDirect3DBaseTexture8 *)d8_textures[t].tex : NULL);
}

void CTIL_N(host_d3d8_draw_primitive_up)(uint32_t primitive, uint32_t count, uint32_t address, uint32_t stride)
{
	if (!d8_dev || address != 0 || !count)
		return;
	if (!d8_scene) {
		IDirect3DDevice8_BeginScene(d8_dev);
		d8_scene = 1;
	}
	/* the vertices the stride reads: with a texture coordinate (28) or without (20) */
	IDirect3DDevice8_DrawPrimitiveUP(d8_dev, (D3DPRIMITIVETYPE)primitive, count,
					 stride == sizeof(struct d8_v) ? (const void *)d8_verts : (const void *)d8_verts20, stride);
}
