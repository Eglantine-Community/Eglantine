/* framekit.h - the kit's table for the frame wait's test (tests/hostisa/framewait.c): the table on, each row's
 * anchor HA_PACE (a frame starts at the virtual clock's due time, the test's deadline), as cmake/hostisa-kit.lisp
 * writes a kit's own.
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#ifndef HOSTISA_KIT_H
#define HOSTISA_KIT_H 1
#define HOSTISA_KIT 1
#define HOSTISA_VBLANK 0
#define HOSTISA_REFRESH_NS 16666667ull
#define HOSTISA_REAL_LATCH_VERIFIED 0
enum { HA_VBLANK, HA_COMPLETION, HA_PACE };
enum { HW_BLOCK, HW_HELPER, HW_FIBER, HW_POLL, HW_MUX };
struct hostisa_row { unsigned char anchor, way, mix_after; unsigned long long guest_ns, rest_ns, latch_ns, margin_ns; };
static const struct hostisa_row hostisa_rows[2] = {
	{ HA_PACE, HW_MUX, 0, 0, 0, 0, 0 }, { HA_PACE, HW_MUX, 0, 0, 0, 0, 0 } };
#endif
