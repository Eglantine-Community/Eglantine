/* SPDX-License-Identifier: GPL-3.0-or-later
   draw.c: xmb's picture in memory (draw.h): the clip, the PPM, the VGA's palette, and the stand-in of the BIOS
   font from font.h. */
#include "port.h"
#include "draw.h"
#include "font.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

const unsigned char *draw_glyph8(unsigned char ch, unsigned char tmp[8])
{
	const unsigned char *g = font_small[ch < 32 || ch > 126 ? '?' - 32 : ch - 32];
	for (int i = 0; i < 8; i++)
		tmp[i] = (unsigned char)(g[i] >> 1); /* a dot in from the cell's left, as the ROM's letters sit */
	return tmp;
}

static Rect bounds(const Canvas *c)
{
	return c->lim.w > 0 && c->lim.h > 0 ? c->lim : (Rect){0, 0, c->w, c->h};
}

void cv_clip(Canvas *c, Rect r)
{
	Rect b = bounds(c);
	int x0 = r.x < b.x ? b.x : r.x, y0 = r.y < b.y ? b.y : r.y;
	int x1 = r.x + r.w > b.x + b.w ? b.x + b.w : r.x + r.w, y1 = r.y + r.h > b.y + b.h ? b.y + b.h : r.y + r.h;
	c->clip = (Rect){x0, y0, x1 > x0 ? x1 - x0 : 0, y1 > y0 ? y1 - y0 : 0};
}

void cv_noclip(Canvas *c) { c->clip = bounds(c); }

static uint32_t pal[256];
static int nexact, done;
static uint32_t user[32];
static int nuser;

void pal_exact(const uint32_t *col, int n)
{
	nuser = n < 0 ? 0 : n > 32 ? 32 : n;
	for (int i = 0; i < nuser; i++)
		user[i] = col[i] & 0xffffff;
}

/* 0 to NEXACT-1: the colours of pal_exact, exactly (xmb's: the words', the accents', the themes'); then greys up
   to 31; 32 to 247 a 6x6x6 cube; 248 to 255 more greys */
const uint32_t *pal_vga(void)
{
	if (done)
		return pal;
	done = 1;
	nexact = nuser;
	for (int i = 0; i < nexact; i++)
		pal[i] = user[i];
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

static unsigned char pal_index(uint32_t rgb)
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
	/* the exact colours to themselves even where two share a cell, the first ones last so they win */
	for (int i = nexact - 1; i >= 0; i--)
		lut[PAL_CELL(pal[i])] = (unsigned char)i;
	return lut;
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
