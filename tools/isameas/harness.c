/* SPDX-License-Identifier: GPL-3.0-or-later */
/*
 * harness.c - tools/isameas's runner on a POSIX system (Linux, the BSDs): runs the kernels of bench.c
 * (isameas.h) and prints for each form (class width "form" latency reciprocal-throughput) in core cycles,
 * nil for one not measured.
 *
 *   harness [--cpu N] [--iters N]
 *
 * What is the system's and the core's is here, not in bench.c: the executable memory (mmap, then
 * mprotect), the timer, the pinning and the isolation of a form the core refuses. One thread: with
 * --cpu N it runs on CPU N only (Linux). Each figure is divided by the time of the reference, a chain of
 * 1-cycle adds measured the same way just before, so the timer's unit does not count:
 *   x86-64  rdtsc (reference cycles);
 *   A64     CNTVCT_EL0, the generic timer, which EL0 may read on Linux; slower than the core, so a run
 *           takes more iterations (--iters, 20000 by default there). PMCCNTR_EL0 counts core cycles
 *           but EL0 may read it only where the kernel allows it.
 * Each form runs in a child process: a form that the core refuses (SIGILL) is said, and the others go on.
 * Denormals are flushed (x86 MXCSR FTZ and DAZ, A64 FPCR.FZ), so that no input is slow.
 */
#define _GNU_SOURCE
#include <sched.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>
#include "isameas.h"

#if defined(__x86_64__) && !defined(_WIN32)
#include <x86intrin.h>
#define ABI "sysv-x86-64"
#define ITERS 1000
static uint64_t now(void) { return __rdtsc(); }
static void flush_denormals(void) { _mm_setcsr(0x9FC0); }
#elif defined(__aarch64__)
#define ABI "aapcs64"
#define ITERS 20000
static uint64_t now(void)
{
	uint64_t t;
	__asm__ volatile("isb\nmrs %0, cntvct_el0" : "=r"(t) : : "memory");
	return t;
}
static void flush_denormals(void)
{
	uint64_t c;
	__asm__ volatile("mrs %0, fpcr" : "=r"(c));
	__asm__ volatile("msr fpcr, %0" : : "r"(c | (1ull << 24)));
}
#else
#error "harness.c: no timer for this CPU (tools/isameas/README.md)"
#endif

#define TRIES 9

typedef void (*kernel_fn)(long, const void *);

static long iters = ITERS;

static double run(kernel_fn fn, int n, const void *k)
{
	double best = 1e30;
	for (int t = 0; t < TRIES; t++) {
		uint64_t t0 = now();
		fn(iters, k);
		double d = (double)(now() - t0) / ((double)iters * n);
		if (d < best)
			best = d;
	}
	return best;
}

static void fig(double x)
{
	if (x < 0)
		printf(" nil");
	else
		printf(" %.3f", x);
}

/* the kernels in executable memory, each at a multiple of 64 bytes */
static unsigned char *code;
static size_t place(const struct isameas_kernel *k, size_t at, int copy)
{
	if (!k->code)
		return at;
	if (copy)
		memcpy(code + at, k->code, k->size);
	return at + ((k->size + 63) & ~(size_t)63);
}
static kernel_fn fn_at(size_t at)
{
	kernel_fn f;
	void *p = code + at;
	memcpy(&f, &p, sizeof f);
	return f;
}

int main(int argc, char **argv)
{
	static const float one[16] __attribute__((aligned(64))) = {
		1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1};
	int cpu = -1;
	for (int i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "--cpu") && i + 1 < argc)
			cpu = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--iters") && i + 1 < argc)
			iters = atol(argv[++i]);
		else {
			fprintf(stderr, "usage: %s [--cpu N] [--iters N]\n", argv[0]);
			return 2;
		}
	}
	if (strcmp(isameas_abi, ABI)) {
		fprintf(stderr, "isameas: bench.c's kernels are of the ABI %s (%s), this runner's %s\n",
			isameas_abi, isameas_isa, ABI);
		return 1;
	}
	if (cpu >= 0) {
#ifdef __linux__
		cpu_set_t set;
		CPU_ZERO(&set);
		CPU_SET(cpu, &set);
		if (sched_setaffinity(0, sizeof set, &set)) {
			perror("sched_setaffinity");
			return 1;
		}
#else
		fprintf(stderr, "isameas: --cpu: no pinning on this system\n");
		return 1;
#endif
	}
	/* the size of all, then the copies */
	size_t size = place(&isameas_ref, 0, 0);
	for (int i = 0; i < isameas_nforms; i++)
		size = place(&isameas_forms[i].tp, place(&isameas_forms[i].lat, size, 0), 0);
	code = mmap(0, size, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
	if (code == MAP_FAILED) {
		perror("mmap");
		return 1;
	}
	size_t *lat_at = calloc(isameas_nforms + 1, sizeof *lat_at), *tp_at = calloc(isameas_nforms + 1, sizeof *tp_at);
	size_t at = place(&isameas_ref, 0, 1);
	for (int i = 0; i < isameas_nforms; i++) {
		lat_at[i] = at;
		at = place(&isameas_forms[i].lat, at, 1);
		tp_at[i] = at;
		at = place(&isameas_forms[i].tp, at, 1);
	}
	if (mprotect(code, size, PROT_READ | PROT_EXEC)) {
		perror("mprotect");
		return 1;
	}
	__builtin___clear_cache((char *)code, (char *)code + size);
	int refused = 0;
	for (int i = 0; i < isameas_nforms; i++) {
		const struct isameas_form *f = &isameas_forms[i];
		fflush(stdout);
		pid_t p = fork();
		if (p == 0) {
			flush_denormals();
			alarm(10);
			double ref = run(fn_at(0), isameas_ref.n, one);
			double lat = f->lat.code ? run(fn_at(lat_at[i]), f->lat.n, one) / ref : -1;
			double tp = f->tp.code ? run(fn_at(tp_at[i]), f->tp.n, one) / ref : -1;
			printf("(:%s :%s \"%s\"", f->cls, f->width, f->name);
			fig(lat);
			fig(tp);
			printf(")\n");
			fflush(stdout);
			_exit(0);
		}
		int st;
		waitpid(p, &st, 0);
		if (!WIFEXITED(st) || WEXITSTATUS(st)) {
			fprintf(stderr, "isameas: %s refused (%s)\n", f->name,
				WIFSIGNALED(st) ? strsignal(WTERMSIG(st)) : "exit");
			refused++;
		}
	}
	fprintf(stderr, "isameas: %d forms, %d refused\n", isameas_nforms, refused);
	return 0;
}
