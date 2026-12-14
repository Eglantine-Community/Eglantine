/* hidwin.h - what the Win32 input back ends share (hidraw.c, rawinput*; hidmsg.c, winmm): the keyboard's state and
 * queue, the mouse's buttons as the touch panels, the clock. Included by one of them, once.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * The keyboard: a key's usage ([HID-UT] page 07h) written straight into kb_down, the state's key array, read in
 * place, and queued for host_key_event. The pump thread writes, the run's thread reads: the queue is one writer and
 * one reader, its counts stored with release order and loaded with acquire order.
 *
 * The mouse as the touch panels: its left button (panel 0) or right button (1); the place is the cursor's in the
 * window under it, through window.c win_point (the screen under the cursor). */
#ifndef CTIL_HIDWIN_H
#define CTIL_HIDWIN_H

#include <stdint.h>

#include <windows.h>

#include "../hid/hid.h"
#include "../window/window.h"

static unsigned char kb_down[CTIL_HID_KEYS];
static uint32_t kb_queue[256];
static uint32_t kb_put, kb_take;               /* the pump thread's count, the run's */
static uint32_t kb_mods;
static uint64_t stamp;
static uint32_t buttons;                        /* the mouse's: bit 0 left, bit 1 right */

static void key(uint32_t usage, int down, uint64_t ns)
{
	uint32_t put;
	if (usage == 0 || usage >= CTIL_HID_KEYS)
		return;
	if (usage >= 0xE0 && usage <= 0xE7)
		kb_mods = down ? kb_mods | 1u << (usage - 0xE0) : kb_mods & ~(1u << (usage - 0xE0));
	kb_down[usage] = (unsigned char)(down != 0);
	put = kb_put;
	if (put - __atomic_load_n(&kb_take, __ATOMIC_ACQUIRE) < 256) {
		kb_queue[put & 255] = usage | (down ? 1u << 16 : 0) | kb_mods << 24;
		__atomic_store_n(&kb_put, put + 1, __ATOMIC_RELEASE);
	}
	__atomic_store_n(&stamp, ns, __ATOMIC_RELEASE);
}

const unsigned char *CTIL_N(hidb_keys)(void)
{
	return kb_down;
}

int CTIL_N(hidb_key_event)(uint32_t *event)
{
	uint32_t take = kb_take;
	if (take == __atomic_load_n(&kb_put, __ATOMIC_ACQUIRE))
		return -1;
	*event = kb_queue[take & 255];
	__atomic_store_n(&kb_take, take + 1, __ATOMIC_RELEASE);
	return 0;
}

int CTIL_N(hidb_pointer)(uint32_t panel, uint32_t *x, uint32_t *y)
{
	POINT p;
	RECT r;
	HWND under;
	uint32_t k;
	if (panel > 1 || !(__atomic_load_n(&buttons, __ATOMIC_ACQUIRE) & (1u << panel)) || !GetCursorPos(&p))
		return -1;
	under = WindowFromPoint(p);
	for (k = 0; k < CTIL_WIN_N; k++)
		if (under && CTIL_N(win_native)(k, CTIL_WIN_NATIVE_HWND) == (void *)under)
			break;
	if (k == CTIL_WIN_N || !ScreenToClient(under, &p) || !GetClientRect(under, &r) || p.x < 0 || p.y < 0)
		return -1;
	return CTIL_N(win_point)(k, (uint32_t)p.x, (uint32_t)p.y, (uint32_t)r.right, (uint32_t)r.bottom, x, y);
}

uint64_t CTIL_N(hidb_now)(void)
{
	return CTIL_N(win_now_ns)();
}

#endif
