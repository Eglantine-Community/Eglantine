/* SPDX-License-Identifier: GPL-3.0-or-later
 *
 * oplhost.c - the DOS host's real FM chip (src/lib/audout.lisp host-synth-*): one OPL of the machine played on
 * the card's own OPL at 388h (an AdLib, or a Sound Blaster's), in step with the audio ring.
 *
 * The chip is found as programs found it ([ADLIBPG]; [86BOX] snd_opl3_nuked.c answers so): the
 * timers' flags reset (04h 60h, then 80h), timer 1 started from FFh (02h FFh, 04h 21h); after 80 us or more the
 * status reads C0h (its flag set) where it read 00h. Its bits 2:1 then tell the chips apart: 0 on a YMF262
 * (OPL3), set on a YM3812 (OPL2) (src/dev/audio/opl, [86BOX]). A machine's YMF262 needs a YMF262; a YM3812 plays on
 * either (an OPL3 in its OPL2 mode; its waveform select, 01h bit 5, *unverified* there).
 *
 * The writes: the register's address at 388h (38Ah for the second bank), then its value at 389h (38Bh). A
 * YM3812 needs 3.3 us after the address and 23 us after the value; programs wait so by reading the status port
 * 6 and 35 times ([ADLIBPG]), and so does this. The YMF262 needs far less: 2 reads each.
 *
 * In step with the ring: each write comes with its output frame (AOUT-POS when the machine made it). The host
 * keeps it until the device plays that frame (fm_drain, called with the frames played whenever the audio
 * output reads them), so the FM sounds with the PCM made at the same machine time; the latency is the ring's
 * for both. Without a playing output (none, or not started yet) a write whose frame is not played waits until
 * the output starts; with no output at all (dosaud.c: no card) each write is made at once. A full queue (4096
 * writes) makes its oldest at once.
 *
 * In a pcm build (XSPE_AUDIO_CHIP 0) it plays a machine's OPL (src/dev/audio/opl OPL-USE-HOST); in an opl2 or opl3
 * build also the synth's writes (src/lib/synth.lisp), on the chip the build is for: an opl3 build refuses an
 * OPL2 (HOST-SYNTH-OPEN 0, and the run says so).
 */
#ifndef XSPE_AUDIO_CHIP
#define XSPE_AUDIO_CHIP 0
#endif
#include <stdint.h>

#include "dos.h"
#include "dosaud.h"

#define FM_BASE 0x388u
#define FM_QUEUE 4096u

static struct {
	int state; /* 0 not probed, 1 an OPL2, 2 an OPL3, 3 none */
	int open;
	uint32_t head, n;
	uint16_t reg[FM_QUEUE];
	uint8_t val[FM_QUEUE];
	uint64_t at[FM_QUEUE];
} fm;

static uint8_t status(void) { return isa_inb(FM_BASE); }

static void chip_write(uint32_t reg, uint8_t v)
{
	uint16_t a = (uint16_t)(reg & 0x100 ? FM_BASE + 2 : FM_BASE);
	unsigned k, wa = fm.state == 2 ? 2 : 6, wd = fm.state == 2 ? 2 : 35;
	isa_outb(a, (uint8_t)reg);
	for (k = 0; k < wa; k++)
		(void)status();
	isa_outb((uint16_t)(a + 1), v);
	for (k = 0; k < wd; k++)
		(void)status();
}

static void probe(void)
{
	uint8_t s1, s2;
	fm.state = 3;
	chip_write(0x04, 0x60);
	chip_write(0x04, 0x80);
	s1 = status();
	chip_write(0x02, 0xFF);
	chip_write(0x04, 0x21);
	isa_udelay(200);
	s2 = status();
	chip_write(0x04, 0x60);
	chip_write(0x04, 0x80);
	if ((s1 & 0xE0) != 0x00 || (s2 & 0xE0) != 0xC0)
		return;
	fm.state = s2 & 0x06 ? 1 : 2;
}

/* the chip at power-on, as the machine's chip is after OPL-RESET: every register 0 in both banks (the
 * second's after 105h, its NEW; 105h last) */
static void chip_reset(void)
{
	uint32_t r;
	if (fm.state == 2) {
		chip_write(0x105, 1);
		for (r = 0x101; r <= 0x1F5; r++)
			if (r != 0x105)
				chip_write(r, 0);
		chip_write(0x105, 0);
	}
	for (r = 0x01; r <= 0xF5; r++)
		chip_write(r, 0);
}

uint32_t CTIL_N(host_synth_open)(uint32_t model)
{
	if (XSPE_AUDIO_CHIP && model != XSPE_AUDIO_CHIP && !(model == 2 && XSPE_AUDIO_CHIP == 3))
		return 0; /* a chip's build: the chip it is for (an OPL3 plays an OPL2's writes) */
	if (fm.state == 0)
		probe();
	if (fm.state == 3 || (model == 3 && fm.state != 2) || (model != 2 && model != 3))
		return 0;
	fm.head = fm.n = 0;
	chip_reset();
	fm.open = 1;
	return 1;
}

/* the queue's writes whose frame the device has played (PLAYED), made now */
void fm_drain(uint64_t played)
{
	while (fm.n && fm.at[fm.head] <= played) {
		chip_write(fm.reg[fm.head], fm.val[fm.head]);
		fm.head = (fm.head + 1) % FM_QUEUE, fm.n--;
	}
}

void CTIL_N(host_synth_write)(uint32_t reg, uint32_t val, uint64_t frame)
{
	uint32_t i;
	if (!fm.open)
		return;
	if (!dosaud_output()) {
		chip_write(reg, (uint8_t)val);
		return;
	}
	if (fm.n == FM_QUEUE) {
		chip_write(fm.reg[fm.head], fm.val[fm.head]);
		fm.head = (fm.head + 1) % FM_QUEUE, fm.n--;
	}
	i = (fm.head + fm.n) % FM_QUEUE;
	fm.reg[i] = (uint16_t)reg, fm.val[i] = (uint8_t)val, fm.at[i] = frame;
	fm.n++;
}

uint32_t CTIL_N(host_synth_pending)(void) { return fm.n; }
