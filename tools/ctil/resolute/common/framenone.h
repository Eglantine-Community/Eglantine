/* framenone.h - the frame's deadline wait where the platform has none yet (win32.c, dos.c): the table off, the
 * run loop paced as before (docs/hostisa.md, "The back ends"). Included by the platform resolute once.
 * SPDX-License-Identifier: GPL-3.0-or-later */
#include "hostframe.h"

void CTIL_N(frame_crtc)(int real) { (void)real; }
uint32_t CTIL_N(host_frame_on)(void) { return 0; }
uint64_t CTIL_N(host_frame_wait)(uint64_t due_us) { return due_us; }
int CTIL_N(frame_driven)(void) { return 0; }
int CTIL_N(frame_way)(void) { return CTIL_FRAME_WAY_HELPER; }
void CTIL_N(frame_watch_fd)(int fd) { (void)fd; }
void CTIL_N(frame_on_wake)(void (*fn)(void)) { (void)fn; }
void CTIL_N(frame_blocked)(uint64_t ns) { (void)ns; }
uint64_t CTIL_N(frame_shown)(void) { return 0; }
uint64_t CTIL_N(frame_next)(void) { return 0; }
void CTIL_N(frame_vblank)(uint64_t seq, uint64_t ns, uint64_t msc) { (void)seq; (void)ns; (void)msc; }
uint64_t CTIL_N(frame_aimed)(void) { return 0; }
