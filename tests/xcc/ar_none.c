/* SPDX-License-Identifier: GPL-3.0-or-later */
/* a member of tests/xcc/cclink.cmake's archive that no file uses: its call of
 * a name that no file defines does not stop the link */
void ar_nobody_defines(void);

void
ar_unused(void)
{
	ar_nobody_defines();
}
