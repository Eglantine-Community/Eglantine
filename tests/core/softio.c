/* softio.c - runtime checks for 4 KiB software aliasing across C resolute I/O, state, and threads.
 * The wide space's state: refused while a wide alias lives, saved once none does with the pages the soft table
 * holds (the pages that were from of an alias), and loaded with the table forgotten.
 * SPDX-License-Identifier: GPL-3.0-or-later */
#define _POSIX_C_SOURCE 200809L
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#ifdef _WIN32
#include <direct.h>
#include <io.h>
#define softio_mkdir(p) _mkdir(p)
#define softio_unlink(p) _unlink(p)
#else
#include <unistd.h>
#define softio_mkdir(p) mkdir((p), 0777)
#define softio_unlink(p) unlink(p)
#endif

#include "unix.h"

static uint32_t g_tag = 0x12345678u;
const struct ctil_state_var CTIL_N(state)[] = {
	{"tag", &g_tag, sizeof g_tag},
	{NULL, NULL, 0}
};

static void check(int ok, const char *what)
{
	if (!ok) {
		fprintf(stderr, "softio failed: %s\n", what);
		abort();
	}
}

/* argument I of the command line (host_arg_byte: 0 the first after the program's name) into BUF -> 1, or 0 when
 * there is none or it does not fit */
static int softio_arg(uint32_t i, char *buf, size_t size)
{
	size_t k;
	for (k = 0; k + 1 < size; k++) {
		int32_t c = CTIL_N(host_arg_byte)(i, (uint32_t)k);
		if (c == -2)
			return 0;
		if (c < 0) {
			buf[k] = 0;
			return 1;
		}
		buf[k] = (char)c;
	}
	return 0;
}

/* the settings the harness is given, as a program's entry takes them (src/core/setting.lisp): --fs-root and
 * --load-state handed to the platform (host_arg_setting), --save-state the harness's own file */
static char softio_root[512], softio_state[512];

static void softio_args(void)
{
	char a[512];
	uint32_t i;
	for (i = 0; softio_arg(i, a, sizeof a); i++) {
		if (!strcmp(a, "--fs-root") && softio_arg(i + 1, softio_root, sizeof softio_root))
			check(CTIL_N(host_arg_setting)("FS_ROOT", i + 1) == 0, "--fs-root handed to the platform");
		else if (!strcmp(a, "--load-state"))
			check(CTIL_N(host_arg_setting)("LOAD_STATE", i + 1) == 0, "--load-state handed to the platform");
		else if (!strcmp(a, "--save-state"))
			softio_arg(i + 1, softio_state, sizeof softio_state);
	}
}

struct atomic_arg {
	uint64_t ea64;
	uint32_t ea32;
	int count;
};

static void *wmem_rmw_worker(void *p)
{
	struct atomic_arg *a = p;
	int i;
	for (i = 0; i < a->count; i++)
		CTIL_N(host_wmem_rmw32)(a->ea64, 0, 1u, 0u);
	return NULL;
}

static void *fmem_cas_worker(void *p)
{
	struct atomic_arg *a = p;
	int i;
	for (i = 0; i < a->count; i++) {
		uint32_t o;
		do {
			o = CTIL_N(host_mem_read32)(a->ea32);
		} while (!CTIL_N(host_mem_cas32)(a->ea32, o, o + 1u));
	}
	return NULL;
}

static void *wmem_cross_cas_worker(void *p)
{
	struct atomic_arg *a = p;
	int i;
	for (i = 0; i < a->count; i++) {
		uint32_t o;
		do {
			o = CTIL_N(host_wmem_read32)(a->ea64);
		} while (!CTIL_N(host_wmem_cas32)(a->ea64, o, o + 1u));
	}
	return NULL;
}

static volatile int reader_stop;

static void *toggle_reader(void *unused)
{
	(void)unused;
	while (!__atomic_load_n(&reader_stop, __ATOMIC_ACQUIRE)) {
		uint32_t fv = CTIL_N(host_mem_read32)(0x07001000u);
		uint32_t wv = CTIL_N(host_wmem_read32)(0x12001000ull);
		uint32_t fn = CTIL_N(host_mem_read32)(0x07002000u);
		uint32_t wn = CTIL_N(host_wmem_read32)(0x12002000ull);
		check(fv == 0u || fv == 0x11112222u, "fmem concurrent toggle value");
		check(wv == 0u || wv == 0x11112222u, "wmem concurrent toggle value");
		check(fn == 0xABCD1234u, "fmem neighbour sentinel");
		check(wn == 0x56789ABCull, "wmem neighbour sentinel");
	}
	return NULL;
}

static void test_threads(void)
{
	pthread_t t1, t2, tr;
	struct atomic_arg a1, a2;
	int i;

	CTIL_N(host_wmem_reserve)(39);
	CTIL_N(host_wmem_alias)(0x12000000ull, 0x7FF2000000ull, 0x2000ull);
	CTIL_N(host_wmem_write32)(0x7FF2000010ull, 0u);
	a1.ea64 = 0x12000010ull;
	a1.count = 50000;
	a2.ea64 = 0x7FF2000010ull;
	a2.count = 50000;
	check(pthread_create(&t1, NULL, wmem_rmw_worker, &a1) == 0, "pthread wmem rmw 1");
	check(pthread_create(&t2, NULL, wmem_rmw_worker, &a2) == 0, "pthread wmem rmw 2");
	pthread_join(t1, NULL);
	pthread_join(t2, NULL);
	check(CTIL_N(host_wmem_read32)(0x12000010ull) == 100000u, "wmem rmw32 cross-alias total");
	check(CTIL_N(host_wmem_read32)(0x7FF2000010ull) == 100000u, "wmem rmw32 from total");

	CTIL_N(host_fmem_alias)(0x07000000u, 0x2B000000u, 0x2000u);
	CTIL_N(host_mem_write32)(0x2B000020u, 0u);
	a1.ea32 = 0x07000020u;
	a1.count = 50000;
	a2.ea32 = 0x2B000020u;
	a2.count = 50000;
	check(pthread_create(&t1, NULL, fmem_cas_worker, &a1) == 0, "pthread fmem cas 1");
	check(pthread_create(&t2, NULL, fmem_cas_worker, &a2) == 0, "pthread fmem cas 2");
	pthread_join(t1, NULL);
	pthread_join(t2, NULL);
	check(CTIL_N(host_mem_read32)(0x07000020u) == 100000u, "fmem cas32 cross-alias total");
	check(CTIL_N(host_mem_read32)(0x2B000020u) == 100000u, "fmem cas32 from total");

	/* cross-4-KiB-page atomic CAS across two aliased pages */
	CTIL_N(host_wmem_write32)(0x7FF2000FFEull, 0u);
	a1.ea64 = 0x12000FFEull;
	a1.count = 10000;
	a2.ea64 = 0x7FF2000FFEull;
	a2.count = 10000;
	check(pthread_create(&t1, NULL, wmem_cross_cas_worker, &a1) == 0, "pthread wmem cross cas 1");
	check(pthread_create(&t2, NULL, wmem_cross_cas_worker, &a2) == 0, "pthread wmem cross cas 2");
	pthread_join(t1, NULL);
	pthread_join(t2, NULL);
	check(CTIL_N(host_wmem_read32)(0x12000FFEull) == 20000u, "wmem cross-page cas32 total");
	check(CTIL_N(host_wmem_read32)(0x7FF2000FFEull) == 20000u, "wmem cross-page cas32 from total");

	/* concurrent reader while toggling alias/unalias */
	CTIL_N(host_mem_write32)(0x07002000u, 0xABCD1234u);
	CTIL_N(host_wmem_write32)(0x12002000ull, 0x56789ABCull);
	CTIL_N(host_mem_write32)(0x2B001000u, 0x11112222u);
	CTIL_N(host_wmem_write32)(0x7FF2001000ull, 0x11112222u);
	reader_stop = 0;
	check(pthread_create(&tr, NULL, toggle_reader, NULL) == 0, "pthread toggle reader");
	for (i = 0; i < 200; i++) {
		CTIL_N(host_fmem_alias)(0x07001000u, 0x2B001000u, 0x1000u);
		CTIL_N(host_wmem_alias)(0x12001000ull, 0x7FF2001000ull, 0x1000ull);
		CTIL_N(host_fmem_unalias)(0x07001000u, 0x1000u);
		CTIL_N(host_wmem_unalias)(0x12001000ull, 0x1000ull);
	}
	__atomic_store_n(&reader_stop, 1, __ATOMIC_RELEASE);
	pthread_join(tr, NULL);

	CTIL_N(host_fmem_unalias)(0x07000000u, 0x2000u);
	CTIL_N(host_wmem_unalias)(0x12000000ull, 0x2000ull);
}

static void test_io(void)
{
	uint8_t src[8224], got[8224];
	char host_path[512], guest_path[] = "/io.bin";
	const char *root = softio_root;
	size_t i;
	int32_t fh, fsh;
	int64_t nr;

	check(*root != 0, "--fs-root given");
	softio_mkdir(root);
	snprintf(host_path, sizeof host_path, "%s/io.bin", root);
	softio_unlink(host_path);

	CTIL_N(host_fmem_alias)(0x08000000u, 0x2C000000u, 0x1000u);
	CTIL_N(host_fmem_alias)(0x08002000u, 0x2D000000u, 0x1000u);
	CTIL_N(host_fmem_alias)(0x08009000u, 0x2F100000u, 0x1000u);
	CTIL_N(host_fmem_alias)(0x0800B000u, 0x2F200000u, 0x1000u);

	for (i = 0; i < sizeof src; i++)
		src[i] = (uint8_t)((i * 17u + 5u) & 0xFFu);

	/* host_mem_put / host_mem_get across aliased -> unaliased -> aliased */
	CTIL_N(host_mem_put)(src, 0x08000FF0u, sizeof src);
	check(CTIL_N(host_mem_read8)(0x2C000FF0u) == src[0], "put aliased p0");
	check(CTIL_N(host_mem_read8)(0x08001000u) == src[16], "put unaliased p1");
	check(CTIL_N(host_mem_read8)(0x2D000000u) == src[4112], "put aliased p2");
	memset(got, 0, sizeof got);
	CTIL_N(host_mem_get)(got, 0x08000FF0u, sizeof got);
	check(memcmp(src, got, sizeof src) == 0, "get cross-page roundtrip");

	/* host_fs_write / host_fs_read across 4 KiB pages */
	CTIL_N(host_mem_put)((const uint8_t *)guest_path, 0x08009FFCu, (uint32_t)(sizeof guest_path));
	fsh = CTIL_N(host_fs_open)(0x08009FFCu, (uint32_t)(sizeof guest_path - 1), 2u | 0100u | 01000u);
	check(fsh >= 0, "host_fs_open write");
	nr = CTIL_N(host_fs_write)((uint32_t)fsh, 0x08000FF0u, 5000u);
	check(nr == 5000, "host_fs_write 5000");
	check(CTIL_N(host_fs_close)((uint32_t)fsh) == 0, "host_fs_close write");

	CTIL_N(host_fmem_alias)(0x08004000u, 0x2E000000u, 0x1000u);
	fsh = CTIL_N(host_fs_open)(0x08009FFCu, (uint32_t)(sizeof guest_path - 1), 0u);
	check(fsh >= 0, "host_fs_open read");
	nr = CTIL_N(host_fs_read)((uint32_t)fsh, 0x08003FF0u, 5000u);
	check(nr == 5000, "host_fs_read 5000");
	check(CTIL_N(host_fs_close)((uint32_t)fsh) == 0, "host_fs_close read");
	check(CTIL_N(host_mem_read8)(0x08003FF0u) == src[0], "fs_read p3");
	check(CTIL_N(host_mem_read8)(0x2E000000u) == src[16], "fs_read aliased p4");
	check(CTIL_N(host_mem_read8)(0x2E000500u) == src[16 + 0x500], "fs_read aliased p4 mid");

	/* host_file_open / host_file_read across 4 KiB pages */
	CTIL_N(host_mem_put)((const uint8_t *)host_path, 0x08009FF8u, (uint32_t)(strlen(host_path) + 1));
	fh = CTIL_N(host_file_open)(0x08009FF8u, (uint32_t)strlen(host_path));
	check(fh >= 0, "host_file_open");
	CTIL_N(host_fmem_alias)(0x08006000u, 0x2F000000u, 0x1000u);
	nr = CTIL_N(host_file_read)((uint32_t)fh, 0u, 0x08005FF0u, 5000u);
	check(nr == 5000, "host_file_read 5000");
	check(CTIL_N(host_file_close)((uint32_t)fh) == 0, "host_file_close");
	check(CTIL_N(host_mem_read8)(0x2F000000u) == src[16], "file_read aliased p6");

	/* host_arg across aliased -> unaliased */
	{
		const char *expected_arg = "softio-arg-cross-page";
		size_t alen = strlen(expected_arg);
		char abuf[64];
		int32_t got_n = CTIL_N(host_arg)(0u, 0x0800BFFCu, (uint32_t)(sizeof abuf - 1));
		check(got_n == (int32_t)alen, "host_arg length");
		memset(abuf, 0, sizeof abuf);
		CTIL_N(host_mem_get)((uint8_t *)abuf, 0x0800BFFCu, (uint32_t)alen);
		check(memcmp(abuf, expected_arg, alen) == 0, "host_arg cross-page bytes");
		check(CTIL_N(host_mem_read8)(0x2F200FFCu) == (uint8_t)expected_arg[0], "host_arg aliased head");
		check(CTIL_N(host_mem_read8)(0x0800C000u) == (uint8_t)expected_arg[4], "host_arg unaliased tail");
	}

	softio_unlink(host_path);
	CTIL_N(host_fmem_unalias)(0x08000000u, 0x1000u);
	CTIL_N(host_fmem_unalias)(0x08002000u, 0x1000u);
	CTIL_N(host_fmem_unalias)(0x08004000u, 0x1000u);
	CTIL_N(host_fmem_unalias)(0x08006000u, 0x1000u);
	CTIL_N(host_fmem_unalias)(0x08009000u, 0x1000u);
	CTIL_N(host_fmem_unalias)(0x0800B000u, 0x1000u);
}

static void test_chain_and_state(void)
{
	const char *spath = softio_state;
	uint32_t wide_total, wide_cross;

	/* soft-alias chained alias: C -> A -> B, unalias A, C and B remain live */
	CTIL_N(host_mem_write32)(0x30000000u, 0x55667788u);
	CTIL_N(host_fmem_alias)(0x09000000u, 0x30000000u, 0x1000u);
	CTIL_N(host_fmem_alias)(0x09004000u, 0x09000000u, 0x1000u);
	CTIL_N(host_fmem_unalias)(0x09000000u, 0x1000u);
	check(CTIL_N(host_mem_read32)(0x09000000u) == 0u, "chain A gone");
	check(CTIL_N(host_mem_read32)(0x09004000u) == 0x55667788u, "chain C alive");
	CTIL_N(host_mem_write32)(0x09004000u, 0x99AABBCCu);
	check(CTIL_N(host_mem_read32)(0x30000000u) == 0x99AABBCCu, "chain B sees C");
	CTIL_N(host_fmem_unalias)(0x09004000u, 0x1000u);

	/* multi-slab (>64 pages) state save/load + fmem_forget */
	check(*spath != 0, "--save-state given");
	CTIL_N(host_fmem_alias)(0x0A000000u, 0x31000000u, 0x46000u);
	CTIL_N(host_mem_write32)(0x0A000010u, 0x11223344u);
	CTIL_N(host_mem_write32)(0x0A045010u, 0x55667788u);
	check(CTIL_N(host_mem_read32)(0x31045010u) == 0x55667788u, "slab2 before state save");
	/* a wide alias that lives: the state refuses the wide space; once it is gone, the state takes it */
	CTIL_N(host_wmem_alias)(0x12003000ull, 0x7FF2000000ull, 0x1000ull);
	check(CTIL_N(host_state_save)() == -4, "host_state_save refused while a wide alias lives");
	CTIL_N(host_wmem_unalias)(0x12003000ull, 0x1000ull);
	check(CTIL_N(wmem_soft) != NULL, "the wide soft table outlives its aliases");
	/* test_threads' pages that were from of a wide alias: their bytes are the soft table's now */
	wide_total = CTIL_N(host_wmem_read32)(0x7FF2000010ull);
	wide_cross = CTIL_N(host_wmem_read32)(0x7FF2000FFEull);
	check(wide_total == 100000u, "wide total before state save");
	check(CTIL_N(host_state_save)() == 0, "host_state_save");

	CTIL_N(host_mem_write32)(0x0A000010u, 0xDEAD0001u);
	CTIL_N(host_mem_write32)(0x0A045010u, 0xDEAD0002u);
	CTIL_N(host_wmem_write32)(0x7FF2000010ull, 0xDEAD0003u);
	check(CTIL_N(host_state_load)() == 0, "host_state_load");
	check(CTIL_N(fmem_soft) == NULL, "fmem_forget clears fmem_soft");
	check(CTIL_N(wmem_soft) == NULL, "wmem_forget clears wmem_soft");
	check(CTIL_N(host_wmem_read32)(0x7FF2000010ull) == wide_total, "state load wide page from the soft table");
	check(CTIL_N(host_wmem_read32)(0x7FF2000FFEull) == wide_cross, "state load wide cross-page from the soft table");
	check(CTIL_N(host_wmem_read32)(0x12000010ull) == 0u, "state load wide unaliased view");
	check(CTIL_N(host_mem_read32)(0x31000010u) == 0x11223344u, "state load page0");
	check(CTIL_N(host_mem_read32)(0x31045010u) == 0x55667788u, "state load page69 from");
	check(CTIL_N(host_mem_read32)(0x0A045010u) == 0x55667788u, "state load page69 to");

	CTIL_N(host_fmem_alias)(0x0A000000u, 0x31000000u, 0x46000u);
	CTIL_N(host_mem_write32)(0x0A045010u, 0x778899AAu);
	check(CTIL_N(host_mem_read32)(0x31045010u) == 0x778899AAu, "realias after state load");
	CTIL_N(host_fmem_unalias)(0x0A000000u, 0x46000u);

	softio_unlink(spath);
}

void CTIL_N(main)(void)
{
	softio_args();
	test_threads();
	test_io();
	test_chain_and_state();
	printf("softio ok\n");
}
