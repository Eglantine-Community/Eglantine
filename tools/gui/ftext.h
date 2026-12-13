/* SPDX-License-Identifier: GPL-3.0-or-later
   ftext.h: xmb's letters, from the system's FreeType and the system's fonts (README.md, "The cross-bar GUI").
   fontconfig finds the fonts when the build has it (-DHAVE_FC); else a fixed list of the usual paths. The text is
   UTF-8. Each glyph is rendered once for each size and kept. */
#ifndef GUI_FTEXT_H
#define GUI_FTEXT_H

#include <stddef.h>
#include <stdint.h>

#include "draw.h"

/* the faces: the words, the headings in bold, the large titles in a light weight, and the log in a fixed width.
   A face that is not found is the regular one */
enum { FT_REG, FT_BOLD, FT_LIGHT, FT_MONO, FT_NFACES };

/* find and open the fonts. FORCE (or NULL): a font file for all the faces. 0, or -1 with the reason in ERR,
   which names the paths that were tried */
int ft_init(const char *force, char *err, size_t errsize);
void ft_done(void);
/* the file of a face, for the About lines */
const char *ft_file(int face);

/* the height of a line of PX pixels, and the distance from its top to the base line */
int ft_line(int face, int px);
int ft_ascent(int face, int px);
/* the width of N bytes of S (all when N < 0) */
int ft_width(const char *s, int n, int face, int px);
/* N bytes of S with the top of the line at (X, Y), in COL at opacity A (times metro.h's mt_layer): the width */
int ft_draw(Canvas *c, int x, int y, const char *s, int n, int face, int px, uint32_t col, int a);
/* S in width W: all of it, or the most that fits followed by "..." */
int ft_draw_fit(Canvas *c, int x, int y, int w, const char *s, int face, int px, uint32_t col, int a);
/* S wrapped at spaces into lines of width W, from Y down, at most MAXLINES lines (0: no limit): the height used.
   C NULL: only measured (as for ft_draw and ft_draw_fit) */
int ft_draw_wrap(Canvas *c, int x, int y, int w, const char *s, int face, int px, uint32_t col, int a,
		 int maxlines);
/* as ft_draw_wrap, with each line centred in [X, X + W) */
int ft_draw_wrap_centre(Canvas *c, int x, int y, int w, const char *s, int face, int px, uint32_t col, int a,
			int maxlines);

#endif
