/* poolbench.c - the costs of ctil's pool (resolute/common/ctilpool.h), in cycles of this machine's core, for
 * the plan engine's model (src/core/cost/pool.lisp, tools/ctil/src/plancore.lisp).
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 *   cc -O2 -pthread -Iresolute/common tests/poolbench.c -o poolbench && ./poolbench [W]
 *
 * W: the threads with the caller (default: the online CPUs). It prints, each the median of 9 runs:
 *   clock  the core's cycles per ns: a chain of 2^28 dependent adds (1 cycle each) over its time
 *   make   the first loop, which makes the pool (W - 1 threads), less a loop of the made pool
 *   start  a loop of W empty iterations on the made pool: the wake of the helpers and the wait for them
 *   item   each iteration more, of a loop of 2^20 empty ones: the shared counter, the call
 *   call   a call of an empty function through a pointer, in a loop of 2^24 (the caller alone)
 * as cycles = ns * clock. Nothing of it runs at build time: the numbers go into pool.lisp by hand,
 * with this file named as how they were measured.
 */
#if !defined(__FreeBSD__)
#define _POSIX_C_SOURCE 200809L
#endif
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

#include "ctilpool.h"

static double now_ns(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return (double)t.tv_sec * 1e9 + (double)t.tv_nsec;
}

static void empty(void *ctx, uint32_t i) { (void)ctx, (void)i; }
static void (*volatile empty_p)(void *, uint32_t) = empty;

static int cmp(const void *a, const void *b)
{
	double x = *(const double *)a, y = *(const double *)b;
	return x < y ? -1 : x > y;
}

static double median(double *v, int n)
{
	qsort(v, (size_t)n, sizeof *v, cmp);
	return v[n / 2];
}

static double clock_ghz(void)
{
	uint64_t x = 0, k;
	double t0 = now_ns(), t1;
	for (k = 0; k < (UINT64_C(1) << 28); k++)
#if defined(__x86_64__) || defined(__i386__)
		__asm__ volatile("add $1, %0" : "+r"(x));
#else
		__asm__ volatile("" : "+r"(x)), x++;
#endif
	t1 = now_ns();
	return (double)(UINT64_C(1) << 28) / (t1 - t0);
}

int main(int argc, char **argv)
{
	uint32_t w = argc > 1 ? (uint32_t)atoi(argv[1]) : (uint32_t)sysconf(_SC_NPROCESSORS_ONLN);
	double v[9], ghz, make, start, item, call, t0, t1;
	int r, k;
	for (r = 0; r < 9; r++)
		v[r] = clock_ghz();
	ghz = median(v, 9);
	/* the first loop makes the pool: one process for each run */
	t0 = now_ns();
	ctil_pool_for(empty, NULL, w, w);
	t1 = now_ns();
	make = t1 - t0;
	for (r = 0; r < 9; r++) {
		t0 = now_ns();
		for (k = 0; k < 10000; k++)
			ctil_pool_for(empty, NULL, w, w);
		v[r] = (now_ns() - t0) / 10000;
	}
	start = median(v, 9);
	for (r = 0; r < 9; r++) {
		t0 = now_ns();
		ctil_pool_for(empty, NULL, 1u << 20, w);
		v[r] = (now_ns() - t0 - start) / (1u << 20);
	}
	item = median(v, 9);
	for (r = 0; r < 9; r++) {
		uint32_t i;
		t0 = now_ns();
		for (i = 0; i < (1u << 24); i++)
			empty_p(NULL, i);
		v[r] = (now_ns() - t0) / (1u << 24);
	}
	call = median(v, 9);
	printf("threads %u (with the caller: %u)\n", ctil_pool_workers - 1, ctil_pool_workers);
	printf("clock %.3f cycles/ns\n", ghz);
	printf("make  %.0f ns = %.0f cycles\n", make - start, (make - start) * ghz);
	printf("start %.0f ns = %.0f cycles\n", start, start * ghz);
	printf("item  %.2f ns = %.1f cycles\n", item, item * ghz);
	printf("call  %.2f ns = %.1f cycles\n", call, call * ghz);
	return 0;
}
