/* SPDX-License-Identifier: GPL-3.0-or-later */
/* uitest.c - make check-ui: each entry of xmb's Lisp logic (the Lisp files of ui/, lowered by ctil) over a table of cases;
   tests/ui.txt has the answers, each worked out by hand from README.md "The input" */
#include <stdio.h>

#include "ui/xmbhost.h"

int main(void)
{
	/* ed-next: KIND VAL D LO HI */
	static const int c[][5] = {
		{GUI_ED_CLAMP, 4, 1, 1, 256},    /* Jobs: one more */
		{GUI_ED_CLAMP, 4, -8, 1, 256},   /* a page down stops at 1 */
		{GUI_ED_CLAMP, 255, 8, 1, 256},  /* a page up stops at 256 */
		{GUI_ED_CLAMP, 0, -1, 0, 6},     /* Memory: its own size stays the first */
		{GUI_ED_ROUND, 4, 1, 0, 4},      /* the last colours, then the first */
		{GUI_ED_ROUND, 0, -1, 0, 4},     /* the first, then the last */
		{GUI_ED_ROUND, 1, 8, 0, 2},      /* a page is one place */
		{GUI_ED_ROUND, 0, 1, 0, -1},     /* no names: 0 */
		{GUI_ED_TOGGLE, 0, 1, 0, 1},     /* Right turns it on */
		{GUI_ED_TOGGLE, 1, -1, 0, 1},    /* Left turns it off */
		{GUI_ED_TOGGLE, 1, 8, 0, 1},     /* a page does not */
	};
	for (unsigned i = 0; i < sizeof c / sizeof c[0]; i++)
		printf("ed-next %d %d %d %d %d -> %d\n", c[i][0], c[i][1], c[i][2], c[i][3], c[i][4],
		       (int)gui_ed_next(c[i][0], c[i][1], c[i][2], c[i][3], c[i][4]));
	return 0;
}
