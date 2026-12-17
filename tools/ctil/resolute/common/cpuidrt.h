/* cpuidrt.h - the host's CPUID and XCR0 for a tool that asks for them (src/lib/hosts.lisp, host-cpuid): xcc's
 * -march=native and --host-cpu ([SDM] Vol. 2A, CPUID and XGETBV). Where the C compiler of the resolute has no
 * <cpuid.h> (another CPU, or not GCC or Clang), host_cpuid_ok is 0 and the others give 0. Included by the
 * platform resolute once.
 * SPDX-License-Identifier: GPL-3.0-or-later */
#if (defined(__x86_64__) || defined(__i386__)) && defined(__GNUC__)
#include <cpuid.h>

uint32_t CTIL_N(host_cpuid_ok)(void) { return 1; }

uint32_t CTIL_N(host_cpuid)(uint32_t leaf, uint32_t sub, uint32_t reg)
{
	unsigned r[4] = {0, 0, 0, 0};

	__cpuid_count(leaf, sub, r[0], r[1], r[2], r[3]);
	return reg < 4 ? r[reg] : 0;
}

uint64_t CTIL_N(host_xgetbv0)(void)
{
	uint32_t lo, hi;

	__asm__ volatile(".byte 0x0f, 0x01, 0xd0" : "=a"(lo), "=d"(hi) : "c"(0));
	return ((uint64_t)hi << 32) | lo;
}
#else
uint32_t CTIL_N(host_cpuid_ok)(void) { return 0; }
uint32_t CTIL_N(host_cpuid)(uint32_t leaf, uint32_t sub, uint32_t reg) { (void)leaf; (void)sub; (void)reg; return 0; }
uint64_t CTIL_N(host_xgetbv0)(void) { return 0; }
#endif
