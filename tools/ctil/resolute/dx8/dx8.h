/* dx8.h - the dx8 resolute's functions (dx8.c): src/hostisa/d3d8/host.lisp's defhosts.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Direct3D 8 (a Windows 98 machine's DirectX 8.1): each planned call (src/hostisa/d3d8/cmd.lisp) made on the
 * device, and the device's own steps: open, a render target at an address, pixels into and out of it, the
 * vertices of the next DrawPrimitiveUP. A float argument comes as its bits.
 */
#ifndef CTIL_DX8_H
#define CTIL_DX8_H

#include <stdint.h>

#include "ctilrt.h"

/* 0 a device, -1 none (no d3d8.dll, no HAL device) */
int32_t CTIL_N(host_d3d8_open)(void);
/* a render target of D3DFORMAT FORMAT at ADDRESS -> 0, or -1 */
int32_t CTIL_N(host_d3d8_target)(uint32_t address, uint32_t width, uint32_t height, uint32_t format);
/* pixel I of the staging rows; then the rows into the rectangle of the target at ADDRESS */
void CTIL_N(host_d3d8_put16)(uint32_t i, uint32_t v);
void CTIL_N(host_d3d8_upload)(uint32_t address, uint32_t x, uint32_t y, uint32_t width, uint32_t height);
/* the rectangle read back into the staging rows -> 0, or -1; then pixel I */
int32_t CTIL_N(host_d3d8_read)(uint32_t address, uint32_t x, uint32_t y, uint32_t width, uint32_t height);
uint32_t CTIL_N(host_d3d8_get16)(uint32_t i);
/* vertex K of the next draw at address 0: X Y pixels (f32 bits), a D3DCOLOR */
void CTIL_N(host_d3d8_vertex)(uint32_t k, uint32_t x, uint32_t y, uint32_t color);
/* the same with a texture coordinate U V (f32 bits) */
void CTIL_N(host_d3d8_vertex_uv)(uint32_t k, uint32_t x, uint32_t y, uint32_t color, uint32_t u, uint32_t v);
/* a texture of one level of D3DFORMAT FORMAT at ADDRESS -> 0, or -1 */
int32_t CTIL_N(host_d3d8_texture)(uint32_t address, uint32_t width, uint32_t height, uint32_t format);
/* texel I of the 32-bit staging rows; then the rows into the texture at ADDRESS -> 0, or -1 (not locked) */
void CTIL_N(host_d3d8_put32)(uint32_t i, uint32_t v);
int32_t CTIL_N(host_d3d8_tex_upload)(uint32_t address, uint32_t width, uint32_t height);
void CTIL_N(host_d3d8_close)(void);

/* the planned calls */
void CTIL_N(host_d3d8_set_render_target)(uint32_t address, uint32_t format, uint32_t width, uint32_t height,
					  uint32_t pitch);
void CTIL_N(host_d3d8_set_viewport)(uint32_t x, uint32_t y, uint32_t width, uint32_t height, uint32_t min_z,
				     uint32_t max_z);
void CTIL_N(host_d3d8_set_cull_mode)(uint32_t mode);
void CTIL_N(host_d3d8_set_shade_mode)(uint32_t mode);
void CTIL_N(host_d3d8_set_alpha_blend_enable)(uint32_t on);
void CTIL_N(host_d3d8_set_src_blend)(uint32_t factor);
void CTIL_N(host_d3d8_set_dest_blend)(uint32_t factor);
void CTIL_N(host_d3d8_set_blend_op)(uint32_t op);
void CTIL_N(host_d3d8_set_color_write_enable)(uint32_t mask);
void CTIL_N(host_d3d8_set_alpha_test_enable)(uint32_t on);
void CTIL_N(host_d3d8_set_alpha_func)(uint32_t func);
void CTIL_N(host_d3d8_set_alpha_ref)(uint32_t ref);
void CTIL_N(host_d3d8_set_texture_factor)(uint32_t color);
void CTIL_N(host_d3d8_set_vertex_shader)(uint32_t fvf);
void CTIL_N(host_d3d8_set_color_op)(uint32_t stage, uint32_t op);
void CTIL_N(host_d3d8_set_alpha_op)(uint32_t stage, uint32_t op);
void CTIL_N(host_d3d8_set_color_arg0)(uint32_t stage, uint32_t arg);
void CTIL_N(host_d3d8_set_color_arg1)(uint32_t stage, uint32_t arg);
void CTIL_N(host_d3d8_set_color_arg2)(uint32_t stage, uint32_t arg);
void CTIL_N(host_d3d8_set_alpha_arg0)(uint32_t stage, uint32_t arg);
void CTIL_N(host_d3d8_set_alpha_arg1)(uint32_t stage, uint32_t arg);
void CTIL_N(host_d3d8_set_alpha_arg2)(uint32_t stage, uint32_t arg);
void CTIL_N(host_d3d8_set_mag_filter)(uint32_t stage, uint32_t filter);
void CTIL_N(host_d3d8_set_min_filter)(uint32_t stage, uint32_t filter);
void CTIL_N(host_d3d8_set_address_u)(uint32_t stage, uint32_t mode);
void CTIL_N(host_d3d8_set_address_v)(uint32_t stage, uint32_t mode);
void CTIL_N(host_d3d8_set_texture)(uint32_t stage, uint32_t address, uint32_t format, uint32_t width,
				    uint32_t height, uint32_t pitch);
void CTIL_N(host_d3d8_draw_primitive_up)(uint32_t primitive, uint32_t count, uint32_t address, uint32_t stride);

#endif
