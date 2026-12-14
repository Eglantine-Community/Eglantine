/* SPDX-License-Identifier: GPL-3.0-or-later */
/*
 * harness.c - runs the forms that tools/x86meas/x86meas.lisp wrote (bench.c), and prints for each one
 * (class width "form" latency reciprocal-throughput) in core cycles, nil for one not measured.
 *
 *   harness [--cpu N]
 *
 * One thread: with --cpu N it runs on CPU N only. rdtsc counts reference cycles, so each figure is
 * divided by the time of a chain of 1-cycle adds, measured the same way just before. Each form runs in
 * a child process: a form that the core refuses (SIGILL) is said, and the others go on. Denormals are
 * flushed (MXCSR FTZ and DAZ), so that no input is slow.
 */
#define _GNU_SOURCE
#include <sched.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#include <x86intrin.h>
#include "isameas.h"

#define ITERS 1000
#define TRIES 9

/* 64 adds of 1 to rax, each waiting for the one before: 1 core cycle each */
void xm_ref(long, const void *);
__asm__(".text\n.p2align 6\nxm_ref:\nmov $0, %rax\n.p2align 6\n1:\n"
	".rept 64\nadd $1, %rax\n.endr\n"
	"dec %rdi\njnz 1b\nret\n");

static double run(void (*fn)(long, const void *), int n, const void *k)
{
	double best = 1e30;
	for (int t = 0; t < TRIES; t++) {
		uint64_t t0 = __rdtsc();
		fn(ITERS, k);
		double d = (double)(__rdtsc() - t0) / ((double)ITERS * n);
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

int main(int argc, char **argv)
{
	static const float one[16] __attribute__((aligned(64))) = {
		1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1};
	int cpu = -1;
	for (int i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "--cpu") && i + 1 < argc)
			cpu = atoi(argv[++i]);
		else {
			fprintf(stderr, "usage: %s [--cpu N]\n", argv[0]);
			return 2;
		}
	}
	if (cpu >= 0) {
		cpu_set_t set;
		CPU_ZERO(&set);
		CPU_SET(cpu, &set);
		if (sched_setaffinity(0, sizeof set, &set)) {
			perror("sched_setaffinity");
			return 1;
		}
	}
	int refused = 0;
	for (int i = 0; i < xm_nforms; i++) {
		const struct xm_form *f = &xm_forms[i];
		fflush(stdout);
		pid_t p = fork();
		if (p == 0) {
			_mm_setcsr(0x9FC0);
			alarm(10);
			double ref = run(xm_ref, 64, one);
			double lat = f->lat ? run(f->lat, f->lat_n, one) / ref : -1;
			double tp = f->tp ? run(f->tp, f->tp_n, one) / ref : -1;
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
			fprintf(stderr, "x86meas: %s refused (%s)\n", f->name,
				WIFSIGNALED(st) ? strsignal(WTERMSIG(st)) : "exit");
			refused++;
		}
	}
	fprintf(stderr, "x86meas: %d forms, %d refused\n", xm_nforms, refused);
	return 0;
}
