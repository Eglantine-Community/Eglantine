/* SPDX-License-Identifier: GPL-3.0-or-later
 * exec.c - a program that xcc -o makes into an executable with cbcaot --exec and no linker (tests/xcc/exec.cmake):
 * its arguments, a division and a double, its status. */
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv)
{
	long s = 0;
	int i;

	for (i = 1; i < argc; i++)
		s += atol(argv[i]) / 3;
	printf("exec: %d arguments, %s, sum/3 %ld, 1/argc %.3f\n", argc, argc > 1 ? argv[1] : "-", s, 1.0 / argc);
	return 7;
}
