/* SPDX-License-Identifier: GPL-3.0-or-later */
/* the operations of C on Uxn (tests/isel/uxn): xcc makes the C bitcode,
 * src/isel/aot.lisp + src/isel/uxn.lisp the Uxntal, and Varvara runs it; built by the C
 * compiler of the build too, whose output it must give. Each line is a
 * 64-bit result in hex: sums, differences, products, quotients and
 * remainders (unsigned and signed), shifts, the bitwise operations and the
 * compares, at the edges of their operands. */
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
hex(uint64_t v)
{
	int i;

	for (i = 60; i >= 0; i -= 4)
		put("0123456789abcdef"[(v >> i) & 15]);
	put('\n');
}

int64_t
run(int64_t arg)
{
	volatile uint64_t a = 0x0123456789ABCDEFull, b = 1000, m = 0x8000000000000000ull;
	volatile int64_t s = -77, t = 4, lo = INT64_MIN;
	volatile int32_t w = -5;
	volatile uint8_t c = 200;
	volatile int k = 13;

	hex(a + b); hex(a - b); hex(b - a); hex(a * 3); hex(a * a); hex(a / b); hex(a % b);
	hex(m / 3); hex(m % 7); hex(~0ull / a);
	hex((uint64_t)(s / t)); hex((uint64_t)(s % t)); hex((uint64_t)(lo / 3)); hex((uint64_t)(lo % -3));
	hex((uint64_t)(s >> 2)); hex(a >> 4); hex(a << 12); hex(a >> k); hex(a << k); hex((uint64_t)(s >> k));
	hex(m >> 63); hex((uint64_t)(lo >> 63));
	hex(a ^ 0xff); hex(a & 0xf0f0f0f0); hex(a | 1); hex(~a);
	hex((uint64_t)(int64_t)w); hex((uint32_t)w); hex((uint64_t)(w * w * w)); hex((uint64_t)(uint32_t)(w * 7u));
	hex(c); hex((uint64_t)(int8_t)c); hex((uint64_t)(c + c)); hex((uint8_t)(c + c));
	hex(s < 3); hex(a < b); hex(b < a); hex(lo < s); hex(m < b); hex(s <= -77); hex(a == a + 0); hex(a != b);
	hex((uint64_t)arg);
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
