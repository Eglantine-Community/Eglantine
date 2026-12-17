/* probe.c - a rooted Android level's probe (tests/android/levels.cmake): the rooted back ends linked into one
 * executable, as a kit is, and run where the host can run it (a static x86 one under FreeBSD's linuxulator).
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * evdev: a pipe given as the device (--input-dev, which the probe answers as a kit's platform does) carries a key,
 * a gamepad button and a stick; the pump must leave them in the state. tinyalsa: a device that is not there must be
 * refused with a reason, not a crash.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#if defined(__FreeBSD__)
#include <dev/evdev/input.h>
#else
#include <linux/input.h>
#endif

#include "hid.h"
#include "tinyalsa.h"

static int fails;

/* the settings a kit's platform keeps (common/setting.h): the probe's one, the device evdev.c opens */
static char input_dev[64];

const char *kit_setting(const char *name)
{
	return !strcmp(name, "INPUT_DEV") && input_dev[0] ? input_dev : NULL;
}

static void expect(int ok, const char *what)
{
	if (!ok) {
		printf("probe: %s: wrong\n", what);
		fails++;
	}
}

static void put(int fd, int type, int code, int value)
{
	struct input_event e;
	memset(&e, 0, sizeof e);
	e.type = (uint16_t)type;
	e.code = (uint16_t)code;
	e.value = value;
	if (write(fd, &e, sizeof e) != (ssize_t)sizeof e)
		fails++;
}

int main(void)
{
	int p[2];
	uint32_t d = 0, ev = 0;
	int16_t ax[6];
	struct tna_out t;
	if (pipe(p) != 0)
		return 2;
	/* /dev/fd/N without fdescfs is a dup of N: its O_NONBLOCK must be on the pipe itself */
	fcntl(p[0], F_SETFL, fcntl(p[0], F_GETFL) | O_NONBLOCK);
	snprintf(input_dev, sizeof input_dev, "/dev/fd/%d", p[0]);
	put(p[1], EV_KEY, KEY_A, 1);
	put(p[1], EV_KEY, 0x130 /* BTN_SOUTH */, 1);
	put(p[1], EV_ABS, ABS_X, 32767);
	put(p[1], EV_SYN, 0, 0);
	kit_hidb_pump();
	expect(kit_hidb_keys()[0x04] == 1, "KEY_A as usage 04h");
	expect(kit_hidb_pad(0, &d, ax) == 0 && (d & 0x4000), "BTN_SOUTH as CROSS");
	expect(ax[0] == 32767, "ABS_X at its top");
	expect(kit_hidb_key_event(&ev) == 0 && (ev & 0xFFFF) == 0x04 && (ev >> 16 & 1), "the key's event");
	expect(tna_open(&t, "/dev/snd/pcmC99D99p", TNA_FMT_S16LE, 48000, 256, 2) != 0 && t.why[0],
	       "tinyalsa refuses a device that is not there");
	printf("probe: %s (tinyalsa: %s)\n", fails ? "failed" : "ok", t.why);
	return fails != 0;
}
