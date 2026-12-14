/* SPDX-License-Identifier: GPL-3.0-or-later */
/*
 * isameas.h - the table that tools/isameas/isameas.lisp writes (bench.c), read by a runner: harness.c on a
 * POSIX system, Amberlith's cost probe elsewhere (tools/isameas/README.md). bench.c is data only, the same
 * on every system: it names no header of a system and calls nothing.
 *
 * A kernel is the code of a function void k(long iterations, const void *constants) of the ABI
 * isameas_abi (DEFABI, src/core/abi.lisp), for a core of ISA isameas_isa. The runner copies it to
 * executable memory at an address that is a multiple of 64, and gives it 64 bytes of constants (16
 * floats of 1.0, 64-byte aligned). Each pass of its loop runs n instructions of the form. A runner times
 * a kernel against isameas_ref, a chain of 1-cycle adds, so a figure is in core cycles.
 */
#ifndef ISAMEAS_H
#define ISAMEAS_H
struct isameas_kernel {
	const unsigned char *code;	/* 0: none (the form has no chain of this kind) */
	unsigned long size;
	int n;				/* instructions in one pass of its loop */
};
struct isameas_form {
	const char *cls, *width, *name;
	struct isameas_kernel lat, tp;	/* the latency chain, the throughput block */
};
extern const struct isameas_kernel isameas_ref;
extern const struct isameas_form isameas_forms[];
extern const int isameas_nforms;
extern const char isameas_isa[], isameas_abi[];
#endif
