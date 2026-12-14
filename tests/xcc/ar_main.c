/* SPDX-License-Identifier: GPL-3.0-or-later */
/* a program whose ar_value is in an archive (tests/xcc/cclink.cmake): the
 * link takes ar_lib.c's member, and leaves ar_none.c's, which calls a name
 * that no file defines */
#include <math.h>

int ar_value(void);

int
main(void)
{
	return ar_value() == 42 && sqrt(16.0) == 4.0 ? 0 : 1;
}
