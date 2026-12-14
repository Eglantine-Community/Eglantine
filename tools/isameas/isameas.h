/* SPDX-License-Identifier: GPL-3.0-or-later */
/* harness.h - the table that tools/x86meas/x86meas.lisp writes, read by harness.c */
#ifndef XM_HARNESS_H
#define XM_HARNESS_H
struct xm_form {
	const char *cls, *width, *name;
	void (*lat)(long, const void *);	/* the latency chain, or 0 */
	void (*tp)(long, const void *);		/* the throughput block, or 0 */
	int lat_n, tp_n;			/* instructions in one pass of each loop */
};
extern const struct xm_form xm_forms[];
extern const int xm_nforms, xm_avx;
#endif
