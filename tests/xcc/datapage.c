/* SPDX-License-Identifier: GPL-3.0-or-later
 * datapage.c - the link's image starts its data on the page after its code (the flags' bit 1,
 * tools/xcc/README.md): this file's first object is the data's first word, and a function whose
 * address the data holds makes runtime.c make the code's pages executable and no longer writable
 * (tests/xcc/exec.cmake). Before the code was padded to its page, the first store crashed. */
#include <stdio.h>

static unsigned first = 40;
static int twice(int x) { return 2 * x; }
static int (*volatile fn)(int) = twice;

int main(void)
{
	first += 2;
	__atomic_fetch_add(&first, 1, __ATOMIC_SEQ_CST);
	printf("datapage: %u %d\n", first, fn(21));
	return 0;
}
