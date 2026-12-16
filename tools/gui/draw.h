/* SPDX-License-Identifier: GPL-3.0-or-later
   draw.h: xmb's picture in memory (README.md, "The cross-bar GUI"): its dots, its clip, a PPM file of it (--shot),
   the 256 colours of a VGA screen (MS-DOS, dosfe.c) and the 8x8 letters' stand-in away from DOS (bfont.c).
   metro.c and xmb.c draw into it. */
#ifndef GUI_DRAW_H
#define GUI_DRAW_H

#include <stdint.h>

typedef struct {
	int x, y, w, h;
} Rect;

typedef struct {
	uint32_t *px; /* 0x00RRGGBB */
	int w, h;
	Rect clip;
	Rect lim; /* the part drawn now (xmb's rows that change), which every clip stays in; 0 wide: all of it */
} Canvas;

/* the 8 rows of character CH (32 to 126) in font.h's 5x8 font, the stand-in of the VGA BIOS's 8x8 font, a dot in
   from the cell's left as the BIOS's letters sit: a row a byte, its most significant bit the left dot (TMP: the
   room for them) */
const unsigned char *draw_glyph8(unsigned char ch, unsigned char tmp[8]);

/* the 256 colours of a VGA picture: the colours of pal_exact exactly, a 6x6x6 cube and a grey ramp */
const uint32_t *pal_vga(void);
/* the colours that pal_vga keeps exact, at most 32: before the first pal_vga */
void pal_exact(const uint32_t *col, int n);
/* a colour's cell, 5 bits a channel, in pal_lut(): the table of the palette's index for each */
#define PAL_CELL(v) (((v) >> 9 & 0x7c00) | ((v) >> 6 & 0x3e0) | ((v) >> 3 & 31))
const unsigned char *pal_lut(void);

/* the clip: R within the canvas and its lim; cv_noclip: the lim (all of the canvas when it has none) */
void cv_clip(Canvas *c, Rect r);
void cv_noclip(Canvas *c);
/* the picture as a binary PPM (P6) */
int cv_write_ppm(const Canvas *c, const char *path);

#endif
