/* SPDX-License-Identifier: GPL-3.0-or-later */
/* a C program with a float operation on Uxn (tests/isel/uxn): cbcuxn
 * refuses the words it cannot lower (the floats) and names them in the
 * Uxntal's header. With run's argument 0 the program does not reach them
 * and writes its line; with 1 it reaches one, which traps: the message on
 * Console/error and the exit status 127. */
#include <stdint.h>
#include <xcc/sys.h>

static void
out(const char *p, long n)
{
	__xcc_sys(XCC_SYS_WRITE, 1, (long long)(uintptr_t)p, n, 0, 0, 0);
}

__attribute__((noinline)) static double
half(double x)
{
	return x * 0.5;
}

int64_t
run(int64_t arg)
{
	if (arg != 0 && half((double)arg) > 0.25)
		out("float\n", 6);
	out("no float\n", 9);
	return 0;
}
