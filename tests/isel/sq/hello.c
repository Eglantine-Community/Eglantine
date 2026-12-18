/* SPDX-License-Identifier: GPL-3.0-or-later */
/* a C program lowered to SUBLEQ (tests/isel/sq): xcc makes the C bitcode,
 * src/isel/aot.lisp + src/isel/sq.lisp the cells; built by the C compiler of the build too,
 * whose output it must give. run(arg) writes its text with one system
 * call: the bitcode's write, or write(2) in the native build. */
#include <stdint.h>

#ifdef __xspe_cc__
#include <xcc/sys.h>
static void
out(const char *p, long n)
{
	__xcc_sys(XCC_SYS_WRITE, 1, (long long)(uintptr_t)p, n, 0, 0, 0);
}
#else
#include <unistd.h>
static void
out(const char *p, long n)
{
	(void)!write(1, p, (size_t)n);
}
#endif

static char buf[1024];
static int n;

static void
put(char c)
{
	buf[n++] = c;
}

static void
puts_(const char *s)
{
	while (*s)
		put(*s++);
}

static void
putu(uint64_t v)
{
	char d[24];
	int k = 0;

	do {
		d[k++] = (char)('0' + v % 10);
		v /= 10;
	} while (v);
	while (k)
		put(d[--k]);
}

static void
puti(int64_t v)
{
	if (v < 0) {
		put('-');
		putu((uint64_t)0 - (uint64_t)v);
	} else
		putu((uint64_t)v);
}

/* noinline: xcc (bdac35c07) lowers this recursion in place into itself wrongly; the C bitcode's
 * own interpreter faults on that image too (a store at r255 + 48 to a wrong address) */
__attribute__((noinline)) static uint32_t
fib(uint32_t x)
{
	return x < 2 ? x : fib(x - 1) + fib(x - 2);
}

static int32_t twice(int32_t x) { return 2 * x; }
static int32_t negate(int32_t x) { return -x; }
static int32_t (*const ops[2])(int32_t) = {twice, negate};

int64_t
run(int64_t arg)
{
	volatile int32_t s = -77;
	volatile uint32_t u = 0xF0F0F0F0u;
	volatile uint64_t big = 0x0123456789ABCDEFull;
	volatile int8_t c = -3;
	int i;

	puts_("Hello from C on SUBLEQ\nfib(");
	puti(arg);
	puts_(") = ");
	putu(fib((uint32_t)arg));
	puts_("\n-77 / 4 = ");
	puti(s / 4);
	puts_(", -77 % 4 = ");
	puti(s % 4);
	puts_(", -77 >> 2 = ");
	puti(s >> 2);
	puts_("\nu >> 4 = ");
	putu(u >> 4);
	puts_(", u ^ 0xFF = ");
	putu(u ^ 0xFFu);
	puts_(", u & big = ");
	putu(u & big);
	puts_(", u | 1 = ");
	putu(u | 1u);
	puts_("\nbig * 3 = ");
	putu(big * 3);
	puts_(", big / 1000 = ");
	putu(big / 1000);
	puts_(", c * c = ");
	puti(c * c);
	puts_(", (uint8_t)c = ");
	putu((uint8_t)c);
	puts_("\nops:");
	for (i = 0; i < 4; i++) {
		put(' ');
		puti(ops[i & 1](i + 5));
	}
	put('\n');
	out(buf, n);
	return n;
}

#ifndef __xspe_cc__
int
main(void)
{
	run(ARG);
	return 0;
}
#endif
