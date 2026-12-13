/* SPDX-License-Identifier: GPL-3.0-or-later */
/* uihost.c - the host functions of xmb's Lisp logic (ui/xmbhost.h) */
#include <stdio.h>
#include <stdlib.h>

#include "ui/xmbhost.h"

void gui_trap(const char *what, const char *where)
{
	fprintf(stderr, "xmb: the Lisp logic stopped: %s at %s\n", what, where);
	abort();
}
