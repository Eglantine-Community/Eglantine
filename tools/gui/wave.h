/* SPDX-License-Identifier: GPL-3.0-or-later
   wave.h: a row of the wave's background (xmb.c, background): the bands over each dot, as sums down the columns,
   and their brightness from a table. NEON where the build has it, the same values as the plain C. */
#ifndef GUI_WAVE_H
#define GUI_WAVE_H

#include <stdint.h>

/* the table's rows: a dot under K bands is the gradient times WAVE_PW(K) / 256, K from 0 to WAVE_ROWS - 1 */
enum { WAVE_ROWS = 64 };
/* 256 times 1.05 to the power of K, rounded: the brightness of a dot under K bands */
const int32_t *wave_pw(void);
/* for each dot X of X0 to X1: ACC[X] += D[X], D[X] = 0, and FT[X] the brightness of ACC[X] bands (below 0: none,
   from WAVE_ROWS - 1: that many) */
void wave_row_f(short *acc, short *d, uint16_t *ft, int x0, int x1);
/* the same in plain C, one dot at a time: the reference of tests/wavetest.c */
void wave_row_f_c(short *acc, short *d, uint16_t *ft, int x0, int x1);

#endif
