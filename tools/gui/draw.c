/* SPDX-License-Identifier: GPL-3.0-or-later
   draw.c: the GUI's pictures in memory (draw.h), with the bitmap fonts of font.h. */
#include "port.h"
#include "draw.h"
#include "font.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int small;
static const unsigned char *rom8;

void draw_small(int on, const unsigned char *font8)
{
	small = on;
	rom8 = font8;
}

int draw_is_small(void) { return small; }
int draw_bevel(void) { return small ? 1 : 2; }
int draw_sb(void) { return small ? 9 : 16; }

int font_w(int font) { return small ? 8 : font == FONT_B ? FONT_BOLD_W : FONT_REGULAR_W; }
int font_h(int font) { return small ? 8 : font == FONT_B ? FONT_BOLD_H : FONT_REGULAR_H; }

const unsigned char *draw_glyph8(unsigned char ch, unsigned char tmp[8])
{
	if (rom8 && ch < 128)
		return rom8 + 8 * ch;
	const unsigned char *g = font_small[ch - 32];
	for (int i = 0; i < 8; i++)
		tmp[i] = (unsigned char)(g[i] >> 1); /* a dot in from the cell's left, as the ROM's letters sit */
	return tmp;
}

int text_width(const char *s, int n, int font)
{
	if (n < 0)
		n = (int)strlen(s);
	return n * font_w(font);
}

void cv_clip(Canvas *c, Rect r)
{
	int x0 = r.x < 0 ? 0 : r.x, y0 = r.y < 0 ? 0 : r.y;
	int x1 = r.x + r.w > c->w ? c->w : r.x + r.w, y1 = r.y + r.h > c->h ? c->h : r.y + r.h;
	c->clip = (Rect){x0, y0, x1 > x0 ? x1 - x0 : 0, y1 > y0 ? y1 - y0 : 0};
}

void cv_noclip(Canvas *c) { c->clip = (Rect){0, 0, c->w, c->h}; }

static void dot(Canvas *c, int x, int y, uint32_t col)
{
	if (x >= c->clip.x && y >= c->clip.y && x < c->clip.x + c->clip.w && y < c->clip.y + c->clip.h)
		c->px[(size_t)y * (size_t)c->w + (size_t)x] = col;
}

void cv_fill(Canvas *c, int x, int y, int w, int h, uint32_t col)
{
	int x0 = x < c->clip.x ? c->clip.x : x, y0 = y < c->clip.y ? c->clip.y : y;
	int x1 = x + w, y1 = y + h;
	if (x1 > c->clip.x + c->clip.w)
		x1 = c->clip.x + c->clip.w;
	if (y1 > c->clip.y + c->clip.h)
		y1 = c->clip.y + c->clip.h;
	for (int j = y0; j < y1; j++) {
		uint32_t *row = c->px + (size_t)j * (size_t)c->w;
		for (int i = x0; i < x1; i++)
			row[i] = col;
	}
}

void cv_rect(Canvas *c, Rect r, uint32_t col)
{
	cv_fill(c, r.x, r.y, r.w, 1, col);
	cv_fill(c, r.x, r.y + r.h - 1, r.w, 1, col);
	cv_fill(c, r.x, r.y, 1, r.h, col);
	cv_fill(c, r.x + r.w - 1, r.y, 1, r.h, col);
}

void cv_shadow(Canvas *c, Rect r, int t, int raised)
{
	uint32_t a = raised ? C_TOP : C_BOTTOM, b = raised ? C_BOTTOM : C_TOP;
	for (int i = 0; i < t; i++) {
		int x = r.x + i, y = r.y + i, w = r.w - 2 * i, h = r.h - 2 * i;
		if (w <= 0 || h <= 0)
			break;
		cv_fill(c, x, y, w - 1, 1, a);
		cv_fill(c, x, y, 1, h - 1, a);
		cv_fill(c, x + 1, y + h - 1, w - 1, 1, b);
		cv_fill(c, x + w - 1, y + 1, 1, h - 1, b);
	}
}

void cv_line(Canvas *c, int x0, int y0, int x1, int y1, uint32_t col)
{
	int dx = x1 > x0 ? x1 - x0 : x0 - x1, dy = y1 > y0 ? y0 - y1 : y1 - y0;
	int sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1, e = dx + dy;
	for (;;) {
		dot(c, x0, y0, col);
		if (x0 == x1 && y0 == y1)
			break;
		int e2 = 2 * e;
		if (e2 >= dy)
			e += dy, x0 += sx;
		if (e2 <= dx)
			e += dx, y0 += sy;
	}
}

void cv_polyline(Canvas *c, const int *xy, int n, uint32_t col)
{
	for (int i = 0; i < n; i++)
		cv_line(c, xy[2 * i], xy[2 * i + 1], xy[2 * ((i + 1) % n)], xy[2 * ((i + 1) % n) + 1], col);
}

void cv_circle(Canvas *c, int cx, int cy, int r, uint32_t col)
{
	/* the midpoint circle: eight points a step */
	int x = r, y = 0, e = 1 - r;
	while (x >= y) {
		int pts[16] = {x, y, y, x, -y, x, -x, y, -x, -y, -y, -x, y, -x, x, -y};
		for (int i = 0; i < 8; i++)
			dot(c, cx + pts[2 * i], cy + pts[2 * i + 1], col);
		y++;
		if (e < 0)
			e += 2 * y + 1;
		else
			x--, e += 2 * (y - x) + 1;
	}
}

void cv_frame(Canvas *c, Rect r, const char *title)
{
	int ty = r.y + font_h(FONT_B) / 2;
	Rect in = {r.x, ty, r.w, r.h - (ty - r.y)};
	/* etched in: a dark line with a light one inside it, offset by a dot */
	cv_rect(c, (Rect){in.x, in.y, in.w - 1, in.h - 1}, C_BOTTOM);
	cv_rect(c, (Rect){in.x + 1, in.y + 1, in.w - 1, in.h - 1}, C_TOP);
	if (title && *title) {
		/* as many of the title's letters as the frame has room for */
		int n = (int)strlen(title), room = (r.w - 22) / font_w(FONT_B);
		if (n > room)
			n = room > 0 ? room : 0;
		int tw = text_width(title, n, FONT_B);
		cv_fill(c, r.x + 8, ty - 1, tw + 6, 3, C_BG);
		cv_text(c, r.x + 11, r.y, title, n, FONT_B, C_TEXT);
	}
}

int cv_text(Canvas *c, int x, int y, const char *s, int n, int font, uint32_t col)
{
	if (n < 0)
		n = (int)strlen(s);
	int w = font_w(font), h = font_h(font);
	for (int k = 0; k < n; k++) {
		unsigned char ch = (unsigned char)s[k];
		if (ch == '\t')
			ch = ' ';
		if (ch < 32 || ch > 126)
			ch = '?';
		unsigned char tmp[8];
		const unsigned char *g = small ? draw_glyph8(ch, tmp) : font == FONT_B ? font_bold[ch - 32] : font_regular[ch - 32];
		int gx = x + k * w;
		if (gx >= c->clip.x + c->clip.w)
			break;
		if (gx + w <= c->clip.x)
			continue;
		for (int j = 0; j < h; j++) {
			unsigned row = g[j];
			for (int i = 0; i < w; i++)
				if (row & 0x80u >> i)
					dot(c, gx + i, y + j, col);
		}
	}
	return n * w;
}

void cv_diamond(Canvas *c, int cx, int cy, int size, int set, int enabled)
{
	int r = size / 2;
	/* the inside, then the shadows: the upper half's edges light when out, dark when in */
	for (int j = -r; j <= r; j++) {
		int span = r - (j < 0 ? -j : j);
		for (int i = -span; i <= span; i++)
			dot(c, cx + i, cy + j, set ? (enabled ? C_RADIO : C_TROUGH) : C_BG);
	}
	uint32_t up = set ? C_BOTTOM : C_TOP, down = set ? C_TOP : C_BOTTOM;
	for (int t = 0; t < 2; t++)
		for (int j = -(r - t); j <= r - t; j++) {
			int span = r - t - (j < 0 ? -j : j);
			dot(c, cx - span, cy + j, j <= 0 ? up : down);
			dot(c, cx + span, cy + j, j < 0 ? up : down);
		}
}

void cv_arrow(Canvas *c, Rect r, int dir, int pressed)
{
	cv_fill(c, r.x, r.y, r.w, r.h, C_BG);
	int cx = r.x + r.w / 2, cy = r.y + r.h / 2, s = (r.w < r.h ? r.w : r.h) / 2 - 2;
	uint32_t lit = pressed ? C_BOTTOM : C_TOP, dark = pressed ? C_TOP : C_BOTTOM;
	for (int k = 0; k <= s; k++) {
		/* row k from the tip, each a span of 2k+1 dots */
		for (int i = -k; i <= k; i++) {
			int x, y;
			switch (dir) {
			case 0: x = cx + i, y = cy - s / 2 + k; break;
			case 1: x = cx + i, y = cy + s / 2 - k; break;
			case 2: x = cx - s / 2 + k, y = cy + i; break;
			default: x = cx + s / 2 - k, y = cy + i; break;
			}
			uint32_t col = C_BG;
			if (i == -k || (k == s && dir == 1) || (k == s && dir == 3))
				col = dir == 1 || dir == 3 ? (i == -k ? lit : dark) : lit;
			if (i == k || (k == s && (dir == 0 || dir == 2)))
				col = dir == 0 || dir == 2 ? (i == k ? dark : dark) : (i == k ? dark : col);
			dot(c, x, y, col);
		}
	}
}

/* ---- the VGA palette ---- */

static uint32_t pal[256];
static int nexact;
static uint32_t user[32];
static int nuser = -1;

void pal_exact(const uint32_t *col, int n)
{
	nuser = n < 0 ? 0 : n > 32 ? 32 : n;
	for (int i = 0; i < nuser; i++)
		user[i] = col[i] & 0xffffff;
}

/* 0 to NEXACT-1: the colours the GUI draws with, exactly (draw.h's, the tabs', the editor's, the sky's,
   asmhl.c's); then greys up to 31; 32 to 247 a 6x6x6 cube; 248 to 255 more greys */
const uint32_t *pal_vga(void)
{
	if (nexact)
		return pal;
	static const uint32_t exact[] = {C_BG,	   C_TOP,    C_BOTTOM, C_TROUGH, C_FIELD,  C_TEXT,   C_GREY,
					 C_SELECT, C_SELTEXT, C_CMD,   C_STATUS, C_ERROR,  C_WARN,   C_RADIO,
					 0xb4b4b4, 0x303030,  0xe6e6e6, 0x05070e, 0x5a7a5a, 0x8a1a1a, 0x6a6a6a,
					 0x10307a, 0x1a6a6a,  0x6a2a8a, 0xa05000, 0x2a7a2a, 0x8a8a8a};
	nexact = nuser >= 0 ? nuser : (int)(sizeof exact / sizeof *exact);
	for (int i = 0; i < nexact; i++)
		pal[i] = nuser >= 0 ? user[i] : exact[i];
	for (int r = 0; r < 6; r++)
		for (int g = 0; g < 6; g++)
			for (int b = 0; b < 6; b++)
				pal[32 + 36 * r + 6 * g + b] = (uint32_t)(r * 51) << 16 | (uint32_t)(g * 51) << 8 | (uint32_t)(b * 51);
	int ng = 32 - nexact + 8;
	for (int k = 0; k < ng; k++) {
		uint32_t v = (uint32_t)(255 * (k + 1) / (ng + 1));
		int at = k < 32 - nexact ? nexact + k : 248 + (k - (32 - nexact));
		pal[at] = v << 16 | v << 8 | v;
	}
	return pal;
}

static long dist(uint32_t a, uint32_t b)
{
	long dr = (long)(a >> 16 & 0xff) - (long)(b >> 16 & 0xff), dg = (long)(a >> 8 & 0xff) - (long)(b >> 8 & 0xff),
	     db = (long)(a & 0xff) - (long)(b & 0xff);
	return dr * dr + dg * dg + db * db;
}

unsigned char pal_index(uint32_t rgb)
{
	pal_vga();
	rgb &= 0xffffff;
	for (int i = 0; i < nexact; i++)
		if (pal[i] == rgb)
			return (unsigned char)i;
	/* the cube's nearest corner, or a grey when one is nearer */
	int r = (int)(rgb >> 16 & 0xff), g = (int)(rgb >> 8 & 0xff), b = (int)(rgb & 0xff);
	int best = 32 + 36 * ((r + 25) / 51) + 6 * ((g + 25) / 51) + (b + 25) / 51;
	long bd = dist(rgb, pal[best]);
	for (int i = nexact; i < 256; i++) {
		if (i == 32)
			i = 248;
		long d = dist(rgb, pal[i]);
		if (d < bd)
			bd = d, best = i;
	}
	return (unsigned char)best;
}

const unsigned char *pal_lut(void)
{
	static unsigned char *lut;
	if (lut)
		return lut;
	lut = malloc(32768);
	if (!lut)
		return NULL;
	for (uint32_t k = 0; k < 32768; k++)
		lut[k] = pal_index((k >> 10 & 31) << 19 | (k >> 5 & 31) << 11 | (k & 31) << 3 | 0x040404);
	/* the GUI's own colours to themselves even where two share a cell, the first ones last so they win */
	for (int i = 31; i >= 0; i--)
		lut[PAL_CELL(pal[i])] = (unsigned char)i;
	return lut;
}

void cv_quantize(Canvas *c)
{
	const unsigned char *lut = pal_lut();
	for (int i = 0; i < c->w * c->h; i++)
		c->px[i] = pal[lut[PAL_CELL(c->px[i])]];
}

int cv_write_ppm(const Canvas *c, const char *path)
{
	FILE *f = fopen(path, "wb");
	if (!f)
		return -1;
	fprintf(f, "P6\n%d %d\n255\n", c->w, c->h);
	for (int i = 0; i < c->w * c->h; i++) {
		unsigned char p[3] = {(unsigned char)(c->px[i] >> 16), (unsigned char)(c->px[i] >> 8),
				      (unsigned char)c->px[i]};
		fwrite(p, 1, 3, f);
	}
	return fclose(f);
}
