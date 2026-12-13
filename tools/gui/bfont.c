/* SPDX-License-Identifier: GPL-3.0-or-later
   bfont.c: xmb's letters from an 8x8 bitmap font (ftext.h), for a screen of few colours: MS-DOS's VGA, whose
   BIOS gives its own font (dosfe.c, bf_rom), and the builds that draw no screen (nofe.c). Away from DOS the font
   is font.h's 5x8 stand-in (draw_glyph8). A letter is 8 dots wide and 8 high, made K times larger for a larger
   size; the bold face has each dot also one to the right; the other faces are the regular one. There are no
   grey dots at the edges, which the VGA's 256 colours could not show well. A character outside ASCII is its
   nearest in ASCII, or '?'. */
#include "port.h"
#include "ftext.h"
#include "metro.h"

#include <stdio.h>
#include <string.h>

static const unsigned char *rom; /* the screen's font, the characters 0 to 127, or NULL */

void bf_rom(const unsigned char *font8) { rom = font8; }

int ft_init(const char *force, char *err, size_t errsize)
{
	if (force) {
		snprintf(err, errsize, "--font %s: this build's letters are an 8x8 bitmap font (bfont.c), not a font file",
			 force);
		return -1;
	}
	return 0;
}

void ft_done(void) {}

const char *ft_file(int face)
{
	(void)face;
	return rom ? "the VGA BIOS's 8x8 font" : "font.h's 5x8 font, the stand-in of the VGA BIOS's 8x8 font";
}

/* how many times larger than 8x8 the letters of PX pixels are */
static int kof(int px) { return px < 20 ? 1 : px < 34 ? 2 : px / 16; }

int ft_line(int face, int px) { return (void)face, 9 * kof(px); }
int ft_ascent(int face, int px) { return (void)face, 7 * kof(px); }
int ft_adv(uint32_t cp, int face, int px) { return (void)cp, (void)face, 8 * kof(px); }

/* code point CP as an ASCII character: the ones outside ASCII that xmb's words have as their nearest, else '?' */
static unsigned char ascii(uint32_t cp)
{
	switch (cp) {
	case '\t': return ' ';
	case 0x00b7:             /* the middle dot between the hints */
	case 0x2014: return '-'; /* the em dash */
	case 0x203a: return '>'; /* the angle of a path of names */
	}
	return cp < 32 || cp > 126 ? '?' : (unsigned char)cp;
}

int ft_draw(Canvas *c, int x, int y, const char *s, int n, int face, int px, uint32_t col, int a)
{
	if (n < 0)
		n = (int)strlen(s);
	if (!c)
		return ft_width(s, n, face, px); /* measured only */
	int ea = a * mt_layer / 255, k = kof(px), x0 = x;
	if (ea > 255)
		ea = 255;
	int cx0 = c->clip.x, cy0 = c->clip.y, cx1 = cx0 + c->clip.w, cy1 = cy0 + c->clip.h;
	for (int i = 0; i < n;) {
		int len;
		uint32_t cp = ft_utf8((const unsigned char *)s + i, n - i, &len);
		i += len;
		unsigned char ch = ascii(cp), tmp[8];
		const unsigned char *g = rom ? rom + 8 * ch : draw_glyph8(ch, tmp);
		for (int gy = 0; ea > 0 && gy < 8 * k; gy++) {
			int py = y + gy;
			if (py < cy0 || py >= cy1)
				continue;
			unsigned row = g[gy / k];
			if (face == FT_BOLD)
				row |= row >> 1;
			uint32_t *p = c->px + (size_t)py * (size_t)c->w;
			for (int gx = 0; gx < 8 * k; gx++) {
				int qx = x + gx;
				if (qx >= cx0 && qx < cx1 && (row & 0x80u >> gx / k))
					p[qx] = ea >= 255 ? col : mt_mix(p[qx], col, ea);
			}
		}
		x += 8 * k;
	}
	return x - x0;
}
