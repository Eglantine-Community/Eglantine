/* SPDX-License-Identifier: GPL-3.0-or-later
   wavetest.c: wave_row_f (NEON on arm64) against wave_row_f_c, the plain C, on rows of every length to 70 and from
   each start to 17, with sums that wrap, go below 0, and pass the table's end: the same sums, zeros and table
   values. make check-wave; on a phone, built with the NDK and run from adb shell. Exit 1 on the first difference */
#include "../wave.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { N = 96 };

static unsigned seed = 12345;
static int rnd(int lo, int hi)
{
	seed = seed * 1103515245u + 12345u;
	return lo + (int)((seed >> 8) % (unsigned)(hi - lo + 1));
}

int main(void)
{
	short acc[2][N], d[2][N];
	uint16_t ft[2][N];
	long rows = 0;
	for (int round = 0; round < 400; round++)
		for (int x0 = 0; x0 <= 17; x0++)
			for (int n = 0; n <= 70; n++) {
				for (int x = 0; x < N; x++) {
					/* small counts mostly, as the wave's; some at the ends of a short */
					acc[0][x] = (short)(round % 7 ? rnd(-3, 70) : rnd(-32768, 32767));
					d[0][x] = (short)(round % 5 ? rnd(-2, 2) : rnd(-32768, 32767));
					ft[0][x] = (uint16_t)rnd(0, 65535);
				}
				memcpy(acc[1], acc[0], sizeof acc[0]);
				memcpy(d[1], d[0], sizeof d[0]);
				memcpy(ft[1], ft[0], sizeof ft[0]);
				wave_row_f(acc[0], d[0], ft[0], x0, x0 + n);
				wave_row_f_c(acc[1], d[1], ft[1], x0, x0 + n);
				if (memcmp(acc[0], acc[1], sizeof acc[0]) || memcmp(d[0], d[1], sizeof d[0]) ||
				    memcmp(ft[0], ft[1], sizeof ft[0])) {
					fprintf(stderr, "wavetest: round %d, dots %d to %d: not the same\n", round, x0, x0 + n);
					return 1;
				}
				rows++;
			}
	printf("wavetest: %ld rows, wave_row_f (%s) the same as the plain C\n", rows,
#if defined(__aarch64__) && defined(__ARM_NEON)
	       "NEON"
#else
	       "plain C"
#endif
	);
	return 0;
}
