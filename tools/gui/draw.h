/* SPDX-License-Identifier: GPL-3.0-or-later
   draw.h: the GUI's pictures, drawn into memory: a window's pixels for X11 (XPutImage), or a PPM file without a
   display (--shot). The look is Motif's (README.md, "The look"): a grey background, shadows of two dots, light
   at the top and the left and dark at the bottom and the right. */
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
} Canvas;

enum {
	C_BG = 0xc0c0c0,      /* the background */
	C_TOP = 0xf2f2f2,     /* the top and left shadow */
	C_BOTTOM = 0x6c6c6c,  /* the bottom and right shadow */
	C_TROUGH = 0xa6a6a6,  /* a scroll bar's trough, an armed button */
	C_FIELD = 0xd6d6d6,   /* a text field, a list, a text pane */
	C_TEXT = 0x000000,
	C_GREY = 0x7c7c7c,    /* the words of what cannot be chosen now */
	C_SELECT = 0x34507c,  /* a chosen item */
	C_SELTEXT = 0xffffff,
	C_CMD = 0x16307a,     /* a command in the log */
	C_STATUS = 0x2e5a2e,  /* a configure message */
	C_ERROR = 0xa01010,
	C_WARN = 0x7a4a00,
	C_RADIO = 0xd8a020    /* a radio indicator that is on */
};

enum { FONT_R, FONT_B };

/* the small screen's metrics (DOS's 320x200): one font of 8x8 for both (no bold), FONT8 (the screen's own, the
   characters 0 to 127, 8 bytes each) or font.h's 5x8 stand-in when NULL; shadows of one dot. Off: font.h's 6x13
   and 7x13B, shadows of two dots */
void draw_small(int on, const unsigned char *font8);
int draw_is_small(void);
/* the 8 rows of character CH (32 to 126) in the small mode's font, a row a byte, its most significant bit the left
   dot (TMP: room for the stand-in's) */
const unsigned char *draw_glyph8(unsigned char ch, unsigned char tmp[8]);
/* the shadows' thickness and a scroll bar's width in this mode */
int draw_bevel(void);
int draw_sb(void);

/* the 256 colours of a VGA picture: the GUI's own colours exactly, a 6x6x6 cube and a grey ramp */
const uint32_t *pal_vga(void);
/* the colours that pal_vga keeps exact, at most 32, in place of the GUI's own: before the first pal_vga */
void pal_exact(const uint32_t *col, int n);
unsigned char pal_index(uint32_t rgb);
/* a colour's cell, 5 bits a channel, in pal_lut(): the table of the palette's index for each */
#define PAL_CELL(v) (((v) >> 9 & 0x7c00) | ((v) >> 6 & 0x3e0) | ((v) >> 3 & 31))
const unsigned char *pal_lut(void);
/* every dot of C to its colour in pal_vga(), as the VGA screen shows it */
void cv_quantize(Canvas *c);

int font_w(int font);
int font_h(int font);
int text_width(const char *s, int n, int font);

void cv_clip(Canvas *c, Rect r);
void cv_noclip(Canvas *c);
void cv_fill(Canvas *c, int x, int y, int w, int h, uint32_t col);
void cv_rect(Canvas *c, Rect r, uint32_t col);
/* the outline of the polygon of N points (XY: x0, y0, x1, y1...); a line */
void cv_polyline(Canvas *c, const int *xy, int n, uint32_t col);
void cv_line(Canvas *c, int x0, int y0, int x1, int y1, uint32_t col);
/* a circle of radius R about (CX, CY), its outline */
void cv_circle(Canvas *c, int cx, int cy, int r, uint32_t col);
/* the shadows of R, T dots thick: raised (light top-left) or sunken */
void cv_shadow(Canvas *c, Rect r, int t, int raised);
/* an etched-in line around R, a frame's, with TITLE in a gap at the top left */
void cv_frame(Canvas *c, Rect r, const char *title);
/* N characters of S (all when N < 0) with their top left at (x, y): the width drawn */
int cv_text(Canvas *c, int x, int y, const char *s, int n, int font, uint32_t col);
/* a radio indicator, a diamond SIZE dots high centred at (cx, cy) */
void cv_diamond(Canvas *c, int cx, int cy, int size, int set, int enabled);
/* an arrow in R: dir 0 up, 1 down, 2 left, 3 right */
void cv_arrow(Canvas *c, Rect r, int dir, int pressed);
/* the picture as a binary PPM (P6) */
int cv_write_ppm(const Canvas *c, const char *path);

#endif
