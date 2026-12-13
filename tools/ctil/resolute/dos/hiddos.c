/* hiddos.c - the dos input back end (XSPE_INPUT_HOST=dos, docs/hid.md "The dos back end"): the PC keyboard
 * through the 8042 and the loader's IRQ 1, and the gameport at 201h.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Included by dos.c before hid.c, with CTIL_INPUT_EXTERN, so that hid.c calls these with no indirection.
 *
 * The keyboard: the loader takes the 8042's bytes at IRQ 1 into its ring (X_IRQ 1, tools/dosload/dosload.S),
 * and at the guest's poll hidb_pump reads them (X_KBREAD, which empties the 8042 first; the 8042's status bits,
 * output full 0 and the mouse's 5, are QEMU's [QEMU-PC], *unverified*: QEMU is not always right). The bytes are set 1
 * (the 8042 translates, as the BIOS leaves it): a make code, the break code with bit 7, E0h before the extended
 * keys, E1h 1Dh 45h E1h 9Dh C5h for Pause; Print Screen's E0h 37h with E0h 2Ah / E0h AAh as fake shifts, which the
 * table has no usage for. hidset1.h (made from src/dev/input/ps2's table, [KEYCODEMAPDB]) gives each code's usage,
 * which is written straight into kb_down, the state's key array, read in place, and queued as host_key_event's
 * event. At the end the loader gives IRQ 1 back to the BIOS (its masks restored); the BIOS's shift flags are
 * what they were before the run.
 *
 * The gameport [IBMGCA]: an IN from 201h gives the four buttons in bits 7-4 (0 when pressed: A-1, A-2, B-1, B-2)
 * and the four one-shots in bits 3-0 (A-X, A-Y, B-X, B-Y); an OUT fires the one-shots, each high for
 * 24.2 us + 0.011 us per ohm of its 0-100 kOhm pot. The buttons are read before the fire (86Box reads them as
 * 1 while a one-shot runs [86BOX]); the axes are timed on the loader's clock in a loop bounded by 3 ms, and an
 * axis still high then, or low at the first read, has no pot. A measure takes up to 1.2 ms, so it is made at
 * most every KIT_JOY_MS milliseconds (default 8); the buttons are read at every poll. An axis's centre is
 * measured at start, its ends from the pot's model and widened by what is seen (src/lib/hid.lisp
 * HID-GAMEPORT-AXIS), or all three given by KIT_JOY_CAL.
 */
#include "hidset1.h"

#define CTIL_HID_KBD_RAW /* host_kbd_byte and host_kbd_feed are this file's (hid.c leaves them out) */

/* ---- the keyboard ---- */
static unsigned char kb_down[CTIL_HID_KEYS];    /* the keys down by usage: the state's keys, in place */
static uint32_t kb_queue[256];                  /* host_key_event's events, oldest first */
static uint32_t kb_at, kb_n;
static uint32_t kb_mods;                        /* the boot report's modifier byte, from the keys down */
static int kb_e0, kb_e1;                        /* an E0h seen; the bytes of an E1h sequence still to come */
static uint64_t kb_ticks;                       /* the newest key's clock units (dos_clock), converted when read */

/* ---- the gameport ---- */
static const struct joy_layout {
	const char *name;
	/* each one-shot (A-X, A-Y, B-X, B-Y): its slot and abstract axis (lx ly rx ry), slot 8 none */
	unsigned char axis_slot[4], axis[4];
	/* each button (A-1, A-2, B-1, B-2): its slot and abstract button */
	unsigned char button_slot[4];
	uint32_t button[4];
} joy_layouts[] = {
	/* two joysticks, A slot 0 and B slot 1, each two axes and two buttons ([IBMGCA]'s joysticks) */
	{"2x2", {0, 0, 1, 1}, {0, 1, 0, 1}, {0, 0, 1, 1}, {CTIL_HID_SOUTH, CTIL_HID_EAST, CTIL_HID_SOUTH, CTIL_HID_EAST}},
	/* one stick of four axes and four buttons (the CH Flightstick's and ThrustMaster FCS's form: B's axes a
	   throttle, a rudder or a hat, here the right stick) */
	{"4axis", {0, 0, 0, 0}, {0, 1, 2, 3}, {0, 0, 0, 0},
	 {CTIL_HID_SOUTH, CTIL_HID_EAST, CTIL_HID_WEST, CTIL_HID_NORTH}},
};
static const struct joy_layout *joy;            /* NULL: the port not read (KIT_JOY none, or no axis) */
static uint64_t joy_lo[4], joy_mid[4], joy_hi[4]; /* each axis's calibration, ns (mid 0: no pot) */
static int16_t joy_axis[4];
static unsigned joy_buttons;                    /* bits 7-4 as read, 1 released */
static uint64_t joy_last_ns, joy_every_ns = 8000000u;
static uint64_t joy_stamp[2];
static int hid_dos_opened;

static inline uint8_t joy_in(void)
{
	uint8_t v;
	__asm__ __volatile__("inb %1, %0" : "=a"(v) : "Nd"((uint16_t)0x201));
	return v;
}

static inline void joy_fire(void) { __asm__ __volatile__("outb %0, %1" : : "a"((uint8_t)0), "Nd"((uint16_t)0x201)); }

static uint64_t ns_of(uint64_t units) { return units / clock_hz * 1000000000u + units % clock_hz * 1000000000u / clock_hz; }

/* clock units to hid_clock_ns's nanoseconds (dos.c's usec_now * 1000, converted lazily when a stamp is read) */
static uint64_t stamp_ns(uint64_t units)
{
	if (!units || !clock_hz)
		return 0;
	return (units / clock_hz * 1000000u + units % clock_hz * 1000000u / clock_hz) * 1000u;
}

/* the four one-shots timed -> T[i] in ns, 0 for an axis with no pot; the loop bounded by 3 ms */
static void joy_measure(uint64_t t[4])
{
	uint64_t t0, now, limit = (uint64_t)clock_hz * 3u / 1000u;
	unsigned left = 0xF, first = 1, i;
	uint8_t v;
	for (i = 0; i < 4; i++)
		t[i] = 0;
	joy_fire();
	t0 = dos_clock();
	do {
		v = joy_in();
		now = dos_clock() - t0;
		for (i = 0; i < 4; i++)
			if (left >> i & 1 && !(v >> i & 1)) {
				left &= ~(1u << i);
				t[i] = first ? 0 : ns_of(now); /* low at the first read: no pot */
			}
		first = 0;
	} while (left && now < limit);
}

/* KIT_JOY_CAL: "lo:mid:hi" in microseconds for each axis, A-X first, axes apart by commas -> how many read */
static int joy_cal_setting(void)
{
	const char *v = dos_getenv(CTIL_ENV("JOY_CAL"));
	int a = 0;
	while (v && *v && a < 4) {
		uint64_t x[3] = {0, 0, 0};
		int k = 0;
		while (*v && *v != ',') {
			if (*v >= '0' && *v <= '9')
				x[k] = x[k] * 10u + (uint64_t)(*v - '0');
			else if (*v == ':' && k < 2)
				k++;
			v++;
		}
		if (*v == ',')
			v++;
		joy_lo[a] = x[0] * 1000u, joy_mid[a] = x[1] * 1000u, joy_hi[a] = x[2] * 1000u;
		a++;
	}
	return a;
}

static void joy_open(void)
{
	const char *name = dos_getenv(CTIL_ENV("JOY")), *ms = dos_getenv(CTIL_ENV("JOY_MS"));
	uint64_t t[4], sum[4] = {0, 0, 0, 0};
	unsigned i, k, n[4] = {0, 0, 0, 0}, any = 0;
	if (!clock_hz || (name && !strcmp(name, "none")))
		return;
	joy = &joy_layouts[0];
	for (i = 0; name && i < sizeof joy_layouts / sizeof joy_layouts[0]; i++)
		if (!strcmp(name, joy_layouts[i].name))
			joy = &joy_layouts[i];
	if (ms && *ms) {
		uint64_t m = 0;
		for (; *ms >= '0' && *ms <= '9'; ms++)
			m = m * 10u + (uint64_t)(*ms - '0');
		joy_every_ns = m * 1000000u;
	}
	joy_buttons = joy_in() >> 4;
	if (joy_cal_setting()) {
		for (i = 0; i < 4; i++)
			any |= joy_mid[i] != 0;
	} else {
		/* the centre: four measures averaged, the stick let go */
		for (k = 0; k < 4; k++) {
			joy_measure(t);
			for (i = 0; i < 4; i++)
				if (t[i])
					sum[i] += t[i], n[i]++;
		}
		for (i = 0; i < 4; i++)
			if (n[i] == 4) {
				joy_mid[i] = sum[i] / 4u;
				joy_lo[i] = ctil_hid_gameport_lo(joy_mid[i]);
				joy_hi[i] = ctil_hid_gameport_hi(joy_mid[i]);
				any = 1;
			}
	}
	/* no pot and no button pressed: no stick (the port reads FFh with no card) */
	if (!any && (joy_buttons & 0xF) == 0xF && joy_in() == 0xFF)
		joy = NULL;
}

/* the buttons now; the axes when KIT_JOY_MS has passed since their last measure */
static void joy_pump(uint64_t now_ns)
{
	uint64_t t[4];
	unsigned b, i;
	if (!joy)
		return;
	b = (unsigned)joy_in() >> 4;
	if (b != joy_buttons) {
		for (i = 0; i < 4; i++)
			if ((b ^ joy_buttons) >> i & 1)
				joy_stamp[joy->button_slot[i] & 1] = now_ns;
		joy_buttons = b;
	}
	if (now_ns - joy_last_ns < joy_every_ns && joy_last_ns)
		return;
	joy_last_ns = now_ns;
	joy_measure(t);
	for (i = 0; i < 4; i++) {
		int16_t v;
		if (!joy_mid[i] || !t[i])
			continue;
		if (t[i] < joy_lo[i])
			joy_lo[i] = t[i];
		if (t[i] > joy_hi[i])
			joy_hi[i] = t[i];
		v = ctil_hid_gameport_axis(t[i], joy_lo[i], joy_mid[i], joy_hi[i]);
		if (v != joy_axis[i])
			joy_stamp[joy->axis_slot[i] & 1] = now_ns;
		joy_axis[i] = v;
	}
}

/* ---- the keyboard's bytes ---- */
static void kb_key(uint32_t usage, int down)
{
	if (usage >= 0xE0 && usage <= 0xE7)
		kb_mods = down ? kb_mods | 1u << (usage - 0xE0) : kb_mods & ~(1u << (usage - 0xE0));
	kb_down[usage] = (unsigned char)down;
	kb_ticks = clock_hz ? dos_clock() : 0;
	if (kb_n < 256)
		kb_queue[(kb_at + kb_n++) & 255] = usage | (down ? 1u << 16 : 0) | kb_mods << 24;
}

static void kb_byte(uint8_t b)
{
	if (kb_e1) {                    /* Pause: E1h 1Dh 45h made, E1h 9Dh C5h released */
		if (--kb_e1 == 0)
			kb_key(0x48, !(b & 0x80));
		return;
	}
	switch (b) {
	case 0xE0:
		kb_e0 = 1;
		return;
	case 0xE1:
		kb_e1 = 2;
		return;
	case 0x00: case 0xEE: case 0xFA: case 0xFC: case 0xFD: case 0xFE: case 0xFF:
		kb_e0 = 0;              /* the keyboard's replies and errors (AAh is also the left Shift's break) */
		return;
	default:
		break;
	}
	{
		unsigned c = b & 0x7F, u = kb_e0 ? (c == 0x37 ? 0x46u : hid_set1_e0[c]) : hid_set1[c];
		kb_e0 = 0;
		if (u)
			kb_key(u, !(b & 0x80));
	}
}

static void hid_dos_open(void)
{
	hid_dos_opened = 1;
	(void)dos_sys(DOS_X_IRQ, 1, 0x60, 0, 0); /* refused by an older loader: X_KBREAD polls the 8042 alone */
	joy_open();
}

/* ---- the raw stream (src/lib/hidpath.lisp HOST-KBD-BYTE: the :stream :pc-set1 row) ----
   A build whose keyboard path is :direct or :decode (src/dev/input/ps2/feed.lisp) reads the 8042's bytes itself, raw. Its
   first read claims the ring: from then on hidb_pump leaves the keyboard alone (no decode, kb_down stays empty, no
   key events), so that one consumer sees every byte and the decoders' prefix states are never split. */
static unsigned char kb_raw[64];
static int32_t kb_raw_at, kb_raw_n;
static int kb_raw_claimed;

uint32_t CTIL_N(host_kbd_byte)(void)
{
	if (kb_raw_at == kb_raw_n) {
		if (!hid_dos_opened)
			hid_dos_open();
		kb_raw_claimed = 1;
		kb_raw_at = 0;
		kb_raw_n = dos_sys(DOS_X_KBREAD, (uint32_t)(uintptr_t)kb_raw, sizeof kb_raw, 0, 0);
		if (kb_raw_n <= 0) {
			kb_raw_n = 0;
			return 0x100;
		}
	}
	return kb_raw[kb_raw_at++];
}

/* a byte into the decoder as if the 8042 had given it: the tests' injection (HOST-KBD-FEED) */
void CTIL_N(host_kbd_feed)(uint32_t b)
{
	kb_byte((uint8_t)b);
}

/* ---- the back end (hid.h) ---- */
void CTIL_N(hidb_pump)(void)
{
	unsigned char buf[64];
	int32_t n, i;
	if (!hid_dos_opened)
		hid_dos_open();
	if (!kb_raw_claimed)
		do {
			n = dos_sys(DOS_X_KBREAD, (uint32_t)(uintptr_t)buf, sizeof buf, 0, 0);
			for (i = 0; i < n; i++)
				kb_byte(buf[i]);
		} while (n == (int32_t)sizeof buf);
	if (joy)
		joy_pump(CTIL_N(hid_clock_ns)());
}

int CTIL_N(hidb_pad)(uint32_t slot, uint32_t *buttons, int16_t axis[6])
{
	uint32_t d = 0;
	unsigned i, present = slot == 0;
	for (i = 0; i < 6; i++)
		axis[i] = 0;
	if (joy) {
		for (i = 0; i < 4; i++) {
			if (joy->axis_slot[i] == slot && joy_mid[i]) {
				axis[joy->axis[i]] = joy_axis[i];
				present = 1;
			}
			if (joy->button_slot[i] == slot && !(joy_buttons >> i & 1))
				d |= joy->button[i];
		}
	}
	if (slot == 0)
		ctil_hid_keypad(kb_down, &d, axis);
	*buttons = d;
	return present ? 0 : -1;
}

const unsigned char *CTIL_N(hidb_keys)(void) { return kb_down; }

int CTIL_N(hidb_key_event)(uint32_t *event)
{
	if (!kb_n)
		CTIL_N(hidb_pump)();
	if (!kb_n)
		return -1;
	*event = kb_queue[kb_at];
	kb_at = (kb_at + 1) & 255;
	kb_n--;
	return 0;
}

/* no mouse yet (docs/hid.md: INT 33h or the 8042's aux port later) */
int CTIL_N(hidb_pointer)(uint32_t panel, uint32_t *x, uint32_t *y)
{
	(void)panel, (void)x, (void)y;
	return -1;
}

uint64_t CTIL_N(hidb_now)(void) { return CTIL_N(hid_clock_ns)(); }

uint64_t CTIL_N(hidb_stamp)(uint32_t slot)
{
	uint64_t s = slot < 2 ? joy_stamp[slot] : 0, k = slot == 0 ? stamp_ns(kb_ticks) : 0;
	return k > s ? k : s;
}
