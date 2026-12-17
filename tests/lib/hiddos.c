/* hiddos.c - unit test for the dos input back end's lazy PIT-tick keyboard stamping (tools/ctil/resolute/dos/hiddos.c).
 * SPDX-License-Identifier: GPL-3.0-or-later */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define CTIL_PREFIX t_
#include "ctilrt.h"
#include "hid.h"

#define DOS_X_IRQ 0x6F360019u
#define DOS_X_KBREAD 0x6F36001Bu

static uint32_t clock_hz;
static uint64_t clock_ticks;
static unsigned clock_ns_calls;

static int32_t dos_sys(uint32_t n, uint32_t a0, uint32_t a1, uint32_t a2, uint32_t a3)
{
	(void)n, (void)a0, (void)a1, (void)a2, (void)a3;
	return 0;
}

static uint64_t dos_clock(void) { return clock_ticks; }

static uint64_t usec_now(void)
{
	uint64_t t = dos_clock();
	return t / clock_hz * 1000000u + t % clock_hz * 1000000u / clock_hz;
}

uint64_t CTIL_N(hid_clock_ns)(void)
{
	clock_ns_calls++;
	return clock_hz ? usec_now() * 1000u : 0;
}

/* the settings a kit's platform keeps (common/setting.h), as hiddos.c reads them: none (the gameport's 2x2 form) */
#include "setting.h"
const char *CTIL_N(setting)(const char *name)
{
	(void)name;
	return NULL;
}

#define CTIL_INPUT_EXTERN
#include "../dos/hiddos.c"
#include "../hid/hid.c"

static int failed;
#define CHECK(c, ...) do { if (!(c)) { printf("FAIL %s:%d: ", __FILE__, __LINE__); printf(__VA_ARGS__); \
	printf("\n"); failed++; } } while (0)

int main(void)
{
	uint32_t ev = 0;
	uint64_t want, got, now;

	/* Before clock_hz is set, feeding a key does not divide by zero and produces a 0 stamp. */
	CTIL_N(host_kbd_feed)(0x1E);
	CHECK(clock_ns_calls == 0, "host_kbd_feed called hid_clock_ns (%u times)", clock_ns_calls);
	CHECK(CTIL_N(hidb_stamp)(0) == 0, "stamp with clock_hz=0 was %llu", (unsigned long long)CTIL_N(hidb_stamp)(0));
	CHECK(CTIL_N(hidb_key_event)(&ev) == 0 && (ev & 0xFFFF) == 0x04 && (ev >> 16 & 1) == 1,
	      "unexpected event 0x%x for make A", ev);

	/* Enable PIT clock (1193182 Hz) and feed keys without invoking hid_clock_ns. */
	clock_hz = 1193182u;
	clock_ticks = 1193182ull * 5u + 596591u; /* 5.5 s in PIT ticks */
	CTIL_N(host_kbd_feed)(0x9E);             /* break A */
	CHECK(clock_ns_calls == 0, "host_kbd_feed called hid_clock_ns (%u times)", clock_ns_calls);
	CHECK(CTIL_N(hidb_key_event)(&ev) == 0 && (ev & 0xFFFF) == 0x04 && (ev >> 16 & 1) == 0,
	      "unexpected event 0x%x for break A", ev);

	/* Advance the clock before reading the stamp: stamp must reflect the key's tick, not now. */
	want = (clock_ticks / clock_hz * 1000000u + clock_ticks % clock_hz * 1000000u / clock_hz) * 1000u;
	clock_ticks += 1193182u;
	got = CTIL_N(hidb_stamp)(0);
	CHECK(got == want, "hidb_stamp(0) = %llu, want %llu", (unsigned long long)got, (unsigned long long)want);
	CHECK(CTIL_N(hidb_stamp)(1) == 0, "hidb_stamp(1) = %llu, want 0", (unsigned long long)CTIL_N(hidb_stamp)(1));
	CHECK(clock_ns_calls == 0, "hidb_stamp called hid_clock_ns (%u times)", clock_ns_calls);

	/* Pump with no joystick (joy == NULL) must not call hid_clock_ns either. */
	hid_dos_opened = 1;
	CTIL_N(hidb_pump)();
	CHECK(clock_ns_calls == 0, "hidb_pump without joystick called hid_clock_ns (%u times)", clock_ns_calls);

	/* Reading hidb_now converts the current tick and is >= the key stamp. */
	now = CTIL_N(hidb_now)();
	CHECK(now > got, "hidb_now (%llu) <= hidb_stamp(0) (%llu)", (unsigned long long)now, (unsigned long long)got);

	/* Extended key (E0 48 = Up) and Pause (E1 1D 45) update kb_ticks to the latest tick. */
	clock_ticks += 50000u;
	want = (clock_ticks / clock_hz * 1000000u + clock_ticks % clock_hz * 1000000u / clock_hz) * 1000u;
	CTIL_N(host_kbd_feed)(0xE0);
	CTIL_N(host_kbd_feed)(0x48);
	CHECK(CTIL_N(hidb_stamp)(0) == want, "extended key stamp %llu != %llu",
	      (unsigned long long)CTIL_N(hidb_stamp)(0), (unsigned long long)want);
	CHECK(CTIL_N(hidb_key_event)(&ev) == 0 && (ev & 0xFFFF) == 0x52 && (ev >> 16 & 1) == 1,
	      "unexpected event 0x%x for make Up", ev);

	printf("lib_hiddos: %s\n", failed ? "FAILED" : "ok");
	return failed != 0;
}
