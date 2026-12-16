/* SPDX-License-Identifier: GPL-3.0-or-later
   metro.h: xmb's drawing (README.md, "The cross-bar GUI"): flat rectangles in a small palette, with alpha, on
   draw.h's Canvas (32-bit 0x00RRGGBB pixels in memory). No bevels and no gradients. The alpha makes the fades of
   screens and dialogs and the highlights of hover and press. */
#ifndef GUI_METRO_H
#define GUI_METRO_H

#include <stdint.h>

#include "draw.h"

/* the palette: a dark background, white and grey words, and three pastel accents (violet, yellow, green) with
   dark words on them; a pastel red for Stop and for errors, and a pastel grey */
enum {
	M_BG = 0x1d1d1d,     /* the background */
	M_PANEL = 0x2b2b2b,  /* a dialog, a panel, the log */
	M_LINE = 0x3c3c3c,   /* a separator, an empty bar */
	M_TEXT = 0xffffff,   /* words on the background */
	M_DIM = 0xa6a6a6,    /* words that say less */
	M_OFF = 0x5a5a5a,    /* what cannot be chosen now */
	M_INK = 0x1d1d1d,    /* words on a pastel */
	M_VIOLET = 0xc3b1e1,
	M_YELLOW = 0xf6e7a1,
	M_GREEN = 0xb3e2ad,
	M_RED = 0xf2a7a7,
	M_MIST = 0xd6d6dc
};

/* the accents in order, for tiles that have no colour of their own */
extern const uint32_t mt_accent[3];

/* the opacity of all that is drawn now, 0 to 255 (a fading dialog draws at less than 255) */
extern int mt_layer;

/* A between B (T 0) and C (T 255) */
uint32_t mt_mix(uint32_t b, uint32_t c, int t);
/* R filled with COL at opacity A (0 to 255), times mt_layer, inside the canvas's clip */
void mt_fill(Canvas *c, Rect r, uint32_t col, int a);
/* the outline of R, T dots thick, inside R */
void mt_frame(Canvas *c, Rect r, int t, uint32_t col, int a);
/* the dot (X, Y) blended with COL at opacity A (times mt_layer), when it is inside the clip */
void mt_dot(Canvas *c, int x, int y, uint32_t col, int a);
/* a line T dots thick from (x0, y0) to (x1, y1), as squares along it */
void mt_line(Canvas *c, int x0, int y0, int x1, int y1, int t, uint32_t col, int a);
/* the picture SRC (the canvas's size) over C at opacity A: a screen that fades out */
void mt_over(Canvas *c, const uint32_t *src, int a);
/* the picture IMG (IW x IH dots, 0xAARRGGBB, its alpha not premultiplied) into R, with A (0 to 255) times its
   alpha, each dot of R from the four nearest of IMG (bilinear) */
void mt_image(Canvas *c, const uint32_t *img, int iw, int ih, Rect r, int a);
/* the ease of a fade: T from 0 to 1, slow at both ends */
double mt_ease(double t);

#endif
