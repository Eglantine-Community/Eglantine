/* SPDX-License-Identifier: GPL-3.0-or-later
   wave.c: a row of the wave's background (wave.h). */
#include "wave.h"

#include <math.h>

#if defined(__aarch64__) && defined(__ARM_NEON)
#include <arm_neon.h>
#endif

const int32_t *wave_pw(void)
{
	static int32_t pw[WAVE_ROWS];
	if (!pw[0])
		for (int i = 0; i < WAVE_ROWS; i++)
			pw[i] = (int32_t)(256 * pow(1.05, i) + 0.5);
	return pw;
}

void wave_row_f_c(short *acc, short *d, uint16_t *ft, int x0, int x1)
{
	const int32_t *pw = wave_pw();
	for (int x = x0; x < x1; x++) {
		acc[x] = (short)(acc[x] + d[x]);
		d[x] = 0;
		int k = acc[x];
		ft[x] = (uint16_t)pw[k < 0 ? 0 : k >= WAVE_ROWS ? WAVE_ROWS - 1 : k];
	}
}

void wave_row_f(short *acc, short *d, uint16_t *ft, int x0, int x1)
{
	int x = x0;
#if defined(__aarch64__) && defined(__ARM_NEON)
	/* 16 dots a step: the sums in 16 bits (they wrap as a short does), the count clamped to the table and narrowed
	   to a byte, and the table's 64 entries (at most 5530) looked up by TBL as their low and their high bytes */
	static uint8x16x4_t tlo, thi;
	static int made;
	if (!made) {
		const int32_t *pw = wave_pw();
		uint8_t lo[WAVE_ROWS], hi[WAVE_ROWS];
		for (int i = 0; i < WAVE_ROWS; i++)
			lo[i] = (uint8_t)(pw[i] & 255), hi[i] = (uint8_t)(pw[i] >> 8);
		tlo = vld1q_u8_x4(lo), thi = vld1q_u8_x4(hi);
		made = 1;
	}
	const int16x8_t zero = vdupq_n_s16(0), top = vdupq_n_s16(WAVE_ROWS - 1);
	for (; x + 16 <= x1; x += 16) {
		int16x8_t a0 = vaddq_s16(vld1q_s16(acc + x), vld1q_s16(d + x));
		int16x8_t a1 = vaddq_s16(vld1q_s16(acc + x + 8), vld1q_s16(d + x + 8));
		vst1q_s16(acc + x, a0), vst1q_s16(acc + x + 8, a1);
		vst1q_s16(d + x, zero), vst1q_s16(d + x + 8, zero);
		a0 = vminq_s16(vmaxq_s16(a0, zero), top), a1 = vminq_s16(vmaxq_s16(a1, zero), top);
		uint8x16_t k = vcombine_u8(vmovn_u16(vreinterpretq_u16_s16(a0)), vmovn_u16(vreinterpretq_u16_s16(a1)));
		uint8x16_t lo = vqtbl4q_u8(tlo, k), hi = vqtbl4q_u8(thi, k);
		vst1q_u16(ft + x, vreinterpretq_u16_u8(vzip1q_u8(lo, hi)));
		vst1q_u16(ft + x + 8, vreinterpretq_u16_u8(vzip2q_u8(lo, hi)));
	}
#endif
	wave_row_f_c(acc, d, ft, x, x1);
}
