/* hostframe.h - the frame's deadline wait as the presenters see it (docs/hostisa.md, "The run time").
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * The platform resolute defines these (unix/hostframe.h: kevent or epoll; win32.c; dos.c), the presenters
 * (vulkan/present.c, screen/screen.c, the window back ends) call them: no indirection, one of each a build. */
#ifndef CTIL_HOSTFRAME_H
#define CTIL_HOSTFRAME_H
#include <stdint.h>
#include "ctilrt.h"

/* the display's kind: REAL 1 a display's CRTC, 0 a server's timer (Xvfb's Present): the table's row */
void CTIL_N(frame_crtc)(int real);
/* 1 when the build's table drives the run loop: a presenter then shows on the machine's thread, its waits in
   the run loop's deadline wait, unless frame_way says HW_HELPER (a display thread) */
uint32_t CTIL_N(host_frame_on)(void);
/* the run loop's wait between two frames (src/run/hosts.lisp's host-frame-wait): DUE_US the virtual clock's due
   time; returns when the next frame starts */
uint64_t CTIL_N(host_frame_wait)(uint64_t due_us);
int CTIL_N(frame_driven)(void);
int CTIL_N(frame_way)(void);
#define CTIL_FRAME_WAY_HELPER 1   /* frame_way: a display thread waits (the table's HW_HELPER) */
/* FD joins the deadline wait; FN runs at each of its wakes (a pending present retried, a window pumped) */
void CTIL_N(frame_watch_fd)(int fd);
void CTIL_N(frame_on_wake)(void (*fn)(void));
/* the statistics' (KIT_FRAME_STATS): time the caller was blocked in an API; a frame's present issued now (its
   number); frame SEQ shown at the vblank of NS (CLOCK_MONOTONIC), its counter MSC or 0 */
void CTIL_N(frame_blocked)(uint64_t ns);
uint64_t CTIL_N(frame_shown)(void);
/* the number frame_shown gives next: a window back end's show, which its caller marks shown just after, keeps it
   with the show's own serial, for the frame_vblank of that show's completion */
uint64_t CTIL_N(frame_next)(void);
void CTIL_N(frame_vblank)(uint64_t seq, uint64_t ns, uint64_t msc);
/* the vblank the frame running now aims at (CLOCK_MONOTONIC ns; the table's HA_VBLANK row, one period after the
   last aimed at least), or 0 when it aims at none: a window back end's commit target (wayland_raw's commit timer) */
uint64_t CTIL_N(frame_aimed)(void);
#endif
