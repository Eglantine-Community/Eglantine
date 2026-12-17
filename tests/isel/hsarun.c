/* SPDX-License-Identifier: GPL-3.0-or-later */
/* hsarun: run code objects for AMD GPUs through ROCm's HSA runtime (ROCr), the ROCm host's runner, on the hsa
 * resolute (tools/ctil/resolute/hsa: what a kit dispatches with).
 *
 *   hsarun RUNTIME --isa          the GPU agent's processor ("gfx1031"), which a code object is written for
 *   hsarun RUNTIME --smoke CO     CO's kernel on 128 invocations against the formula below
 *   hsarun RUNTIME DIR [EXT]      the differential cases of DIR/cases (gpurun.c's format and files), each
 *                                 DIR/NAME.co instead of NAME.spv; with EXT, each result buffer is written
 *                                 to DIR/NAME.EXT, to compare with another host's
 *   hsarun RUNTIME --bench DIR ROUNDS
 *                                 each case of DIR/cases timed (tests/isel/rocmbench.cmake, beside gpurun's):
 *                                 the case's files hold a block of invocations repeated up to its
 *                                 INVOCATIONS, its storage buffer is in the GPU's own memory (filled from
 *                                 system memory before each round, outside the time), one dispatch warms,
 *                                 then ROUNDS dispatches each print "NAME rocm ROUND GPU-NS WALL-NS": its
 *                                 time on the GPU (the runtime's profiling, from the dispatch's start to its
 *                                 end) and from before the packet is written to the end of the wait; the
 *                                 last round's results must be the reference
 *
 * RUNTIME is libhsa-runtime64.so.1's path, the resolute's HSA_RUNTIME (CTIL_N(setting), answered here). Every kernel is
 * "xspe_main" (its descriptor "xspe_main.kd"), one dimension, 64 invocations a workgroup, and takes three
 * pointers as its arguments: the storage buffer of 256 words an invocation (inputs in words 0-127, results
 * in words 128-255) and the two banks (NAME.u0, NAME.u1). Outside --bench all three are system memory the
 * GPU reads and writes.
 *
 * --smoke checks, for invocation g with input word x = in[256 g] and the banks' words u0[0] and u1[1]:
 * word 128 = 3 x + u0[0] + g and word 129 = u1[1] ^ g (tests/isa/rdna/hsasmoke.lisp).
 *
 * A case compares words 128-255 of each invocation with NAME.want bit for bit (the cases' ABS is -1 and
 * COMPARE-MASK FFFFFFFF, as SM53's: tests/isel/sm53gpu.lisp); another ABS or mask is refused with its value.
 * Prints one line a case. Exit status: 0 when everything agrees or the runner prints "SKIP: why" (no runtime,
 * no /dev/kfd, no GPU agent), 1 on a difference, 2 when a case cannot run. */
#define _POSIX_C_SOURCE 200809L /* clock_gettime */
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include "ctilrt.h"
#include "hsa.h"
#include "setting.h"

/* the settings a kit's platform keeps (common/setting.h), as hsa.c reads them: RUNTIME, the first argument */
static const char *runtime;

const char *CTIL_N(setting)(const char *name)
{
	return !strcmp(name, "HSA_RUNTIME") ? runtime : NULL;
}

#define WORDS 256 /* words an invocation has in the storage buffer */
#define GROUP 64  /* invocations a workgroup */

static void *read_file(const char *path, size_t *n, int must)
{
	FILE *f = fopen(path, "rb");
	void *p;
	long len;
	if (!f) {
		if (!must) {
			*n = 0;
			return NULL;
		}
		fprintf(stderr, "hsarun: cannot open %s: %s\n", path, strerror(errno));
		exit(2);
	}
	fseek(f, 0, SEEK_END);
	len = ftell(f);
	fseek(f, 0, SEEK_SET);
	p = malloc((size_t)len + 1);
	if (!p || fread(p, 1, (size_t)len, f) != (size_t)len) {
		fprintf(stderr, "hsarun: cannot read %s\n", path);
		exit(2);
	}
	fclose(f);
	*n = (size_t)len;
	return p;
}

static void write_file(const char *path, const void *p, size_t n)
{
	FILE *f = fopen(path, "wb");
	if (!f || fwrite(p, 1, n, f) != n || fclose(f) != 0) {
		fprintf(stderr, "hsarun: cannot write %s: %s\n", path, strerror(errno));
		exit(2);
	}
}

/* a system-memory buffer of BYTES, zero: its handle (the resolute said why when there is none: exit 2) */
static uint32_t sys_buffer(size_t bytes)
{
	uint32_t b = CTIL_N(host_hsa_alloc)((uint32_t)bytes, 0);
	if (!b)
		exit(2);
	return b;
}

static void *at(uint32_t buffer) { return CTIL_N(hsa_pointer)(buffer); }

/* the code object at CO_PATH loaded: its kernel's handle, 0 when it does not load (said) */
static uint32_t load(const char *co_path)
{
	size_t n;
	uint8_t *co = read_file(co_path, &n, 1);
	uint32_t k = CTIL_N(host_hsa_load)(co, (uint32_t)n);
	if (!k)
		fprintf(stderr, "hsarun: %s does not load on gfx%x\n", co_path, CTIL_N(host_hsa_gfx)());
	free(co);
	return k;
}

static int smoke(const char *co_path)
{
	const uint32_t n = 2 * GROUP;
	uint32_t bio = sys_buffer((size_t)n * WORDS * 4), bu0 = sys_buffer(4096 * 4), bu1 = sys_buffer(4096 * 4);
	uint32_t *io = at(bio), *u0 = at(bu0), *u1 = at(bu1);
	uint32_t g, seed = 20261207, bad = 0, k;
	for (g = 0; g < n * WORDS; g++) {
		seed = seed * 1103515245u + 12345u;
		io[g] = g % WORDS < 128 ? seed : 0;
	}
	u0[0] = 0x9E3779B9u;
	u1[1] = 0x7F4A7C15u;
	if (!(k = load(co_path)) || CTIL_N(host_hsa_dispatch)(k, n, GROUP, bio, bu0, bu1) != 0)
		return 2;
	for (g = 0; g < n; g++) {
		uint32_t x = io[g * WORDS], want0 = 3u * x + u0[0] + g, want1 = u1[1] ^ g;
		if (io[g * WORDS + 128] != want0 || io[g * WORDS + 129] != want1) {
			if (bad++ < 8)
				printf("smoke: invocation %u: words 128, 129 are %08x %08x, not %08x %08x\n", g,
				       io[g * WORDS + 128], io[g * WORDS + 129], want0, want1);
		}
	}
	if (bad) {
		printf("smoke: %u of %u invocations differ\n", bad, n);
		return 1;
	}
	printf("smoke: %u invocations agree\n", n);
	return 0;
}

/* a case's files */
struct files {
	uint32_t *in, *want, *u0, *u1;
	size_t n_in, n_want, n_u0, n_u1;
};

static int read_case(const char *dir, const char *name, uint32_t invocations, struct files *c)
{
	char path[1024];
	snprintf(path, sizeof path, "%s/%s.in", dir, name);
	c->in = read_file(path, &c->n_in, 1);
	snprintf(path, sizeof path, "%s/%s.want", dir, name);
	c->want = read_file(path, &c->n_want, 1);
	snprintf(path, sizeof path, "%s/%s.u0", dir, name);
	c->u0 = read_file(path, &c->n_u0, 0);
	snprintf(path, sizeof path, "%s/%s.u1", dir, name);
	c->u1 = read_file(path, &c->n_u1, 0);
	if (c->n_in != (size_t)invocations * WORDS * 4 || c->n_want != c->n_in) {
		printf("%s: %zu bytes of input and %zu of reference, not the %u of %u invocations\n", name, c->n_in,
		       c->n_want, invocations * WORDS * 4, invocations);
		return 0;
	}
	return 1;
}

static void free_case(struct files *c) { free(c->in), free(c->want), free(c->u0), free(c->u1); }

/* words 128-255 of every invocation of IO against the reference -> the words that differ (the first 8 said) */
static uint32_t compare(const char *name, const uint32_t *io, const uint32_t *want, uint32_t invocations)
{
	uint32_t g, w, bad = 0;
	for (g = 0; g < invocations; g++)
		for (w = 128; w < WORDS; w++)
			if (io[g * WORDS + w] != want[g * WORDS + w] && bad++ < 8)
				printf("%s: invocation %u word %u: got %08x, the interpreter %08x\n", name, g, w,
				       io[g * WORDS + w], want[g * WORDS + w]);
	return bad;
}

/* the banks of C in system memory (a word when the case has none) */
static void banks(const struct files *c, uint32_t *bu0, uint32_t *bu1)
{
	*bu0 = sys_buffer(c->n_u0 ? c->n_u0 : 4);
	*bu1 = sys_buffer(c->n_u1 ? c->n_u1 : 4);
	if (c->n_u0)
		memcpy(at(*bu0), c->u0, c->n_u0);
	if (c->n_u1)
		memcpy(at(*bu1), c->u1, c->n_u1);
}

/* one case: 0 when it agrees, 1 when it differs, 2 when it cannot run */
static int run_case(const char *dir, const char *name, uint32_t invocations, uint32_t mask, double abs_tol,
		    const char *ext)
{
	char path[1024];
	struct files c;
	uint32_t bio, bu0, bu1, k, bad;
	if (abs_tol != -1 || mask != 0xFFFFFFFFu) {
		printf("%s: ABS %g and COMPARE-MASK %08x: hsarun compares every result word bit for bit only (ABS -1, "
		       "COMPARE-MASK FFFFFFFF)\n", name, abs_tol, mask);
		return 2;
	}
	if (!read_case(dir, name, invocations, &c))
		return 2;
	bio = sys_buffer(c.n_in);
	memcpy(at(bio), c.in, c.n_in);
	banks(&c, &bu0, &bu1);
	snprintf(path, sizeof path, "%s/%s.co", dir, name);
	if (!(k = load(path)) || CTIL_N(host_hsa_dispatch)(k, invocations, GROUP, bio, bu0, bu1) != 0)
		return 2;
	if (ext) {
		snprintf(path, sizeof path, "%s/%s.%s", dir, name, ext);
		write_file(path, at(bio), c.n_in);
	}
	bad = compare(name, at(bio), c.want, invocations);
	CTIL_N(host_hsa_unload)(k);
	CTIL_N(host_hsa_free)(bio);
	CTIL_N(host_hsa_free)(bu0);
	CTIL_N(host_hsa_free)(bu1);
	free_case(&c);
	if (bad) {
		printf("%s: %u words differ\n", name, bad);
		return 1;
	}
	printf("%s: %u invocations agree\n", name, invocations);
	return 0;
}

static uint64_t now_ns(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return (uint64_t)t.tv_sec * 1000000000u + (uint64_t)t.tv_nsec;
}

/* the block of BYTES at P (whole invocations of 256 words) repeated up to COUNT invocations: a new buffer; NULL
 * (said) when COUNT is no multiple of the block's invocations */
static uint32_t *tile(const char *name, const uint32_t *p, size_t bytes, uint32_t count)
{
	size_t per = bytes / (WORDS * 4), i;
	uint32_t *out;
	if (per == 0 || bytes % (WORDS * 4) != 0 || count % per != 0) {
		printf("%s: %zu bytes hold no whole block of invocations that %u invocations repeat\n", name, bytes, count);
		return NULL;
	}
	out = malloc((size_t)count * WORDS * 4);
	if (!out) {
		fprintf(stderr, "hsarun: no memory for %u invocations\n", count);
		exit(2);
	}
	for (i = 0; i < count / per; i++)
		memcpy((char *)out + i * bytes, p, bytes);
	return out;
}

/* one case timed (the header's --bench): 0 when the last round agrees, 1 when it differs, 2 when it cannot run */
static int bench_case(const char *dir, const char *name, uint32_t invocations, double abs_tol, uint32_t rounds)
{
	char path[1024];
	size_t n_in, n_want, n_u0, n_u1, bytes = (size_t)invocations * WORDS * 4;
	uint32_t *in_block, *want_block, *in, *want, *u0f, *u1f;
	uint32_t bstage, bio, bu0, bu1, k, r, bad;
	struct files c = {0};
	if (abs_tol >= 0) {
		printf("%s: ABS %g: --bench compares integer cases bit for bit only (ABS -1)\n", name, abs_tol);
		return 2;
	}
	snprintf(path, sizeof path, "%s/%s.in", dir, name);
	in_block = read_file(path, &n_in, 1);
	snprintf(path, sizeof path, "%s/%s.want", dir, name);
	want_block = read_file(path, &n_want, 1);
	snprintf(path, sizeof path, "%s/%s.u0", dir, name);
	u0f = read_file(path, &n_u0, 0);
	snprintf(path, sizeof path, "%s/%s.u1", dir, name);
	u1f = read_file(path, &n_u1, 0);
	if (n_want != n_in || !(in = tile(name, in_block, n_in, invocations)) ||
	    !(want = tile(name, want_block, n_want, invocations)))
		return 2;
	c.u0 = u0f, c.n_u0 = n_u0, c.u1 = u1f, c.n_u1 = n_u1;
	bstage = sys_buffer(bytes);
	memcpy(at(bstage), in, bytes);
	if (!(bio = CTIL_N(host_hsa_alloc)((uint32_t)bytes, 1)))
		return 2;
	banks(&c, &bu0, &bu1);
	snprintf(path, sizeof path, "%s/%s.co", dir, name);
	if (!(k = load(path)))
		return 2;
	for (r = 0; r <= rounds; r++) {
		uint64_t t0, t1;
		if (CTIL_N(host_hsa_copy)(bio, bstage, (uint32_t)bytes) != 0)
			return 2;
		t0 = now_ns();
		if (CTIL_N(host_hsa_dispatch)(k, invocations, GROUP, bio, bu0, bu1) != 0)
			return 2;
		t1 = now_ns();
		/* round 0 warms the caches and the code; it is not printed */
		if (r > 0)
			printf("%s rocm %u %llu %llu\n", name, r, (unsigned long long)CTIL_N(host_hsa_dispatch_ns)(),
			       (unsigned long long)(t1 - t0));
	}
	if (CTIL_N(host_hsa_copy)(bstage, bio, (uint32_t)bytes) != 0)
		return 2;
	bad = compare(name, at(bstage), want, invocations);
	CTIL_N(host_hsa_unload)(k);
	CTIL_N(host_hsa_free)(bstage);
	CTIL_N(host_hsa_free)(bio);
	CTIL_N(host_hsa_free)(bu0);
	CTIL_N(host_hsa_free)(bu1);
	free(in_block), free(want_block), free(in), free(want), free(u0f), free(u1f);
	if (bad) {
		printf("%s: the timed run's results differ from the interpreter's in %u words\n", name, bad);
		return 1;
	}
	return 0;
}

int main(int argc, char **argv)
{
	char path[1024], name[256];
	unsigned inv, mask;
	double a, r;
	int fails = 0, cases = 0, bench;
	uint32_t rounds = 0;
	FILE *f;
	if (argc < 3) {
		fprintf(stderr, "usage: hsarun RUNTIME --isa | --smoke CO | DIR [EXT] | --bench DIR ROUNDS\n");
		return 2;
	}
	runtime = argv[1];
	if (CTIL_N(host_hsa_open)() != 0) {
		printf("SKIP: %s\n", CTIL_N(hsa_why)()[0] ? CTIL_N(hsa_why)() : "the HSA runtime did not open");
		return 0;
	}
	if (strcmp(argv[2], "--isa") == 0) {
		printf("gfx%x\n", CTIL_N(host_hsa_gfx)());
		return 0;
	}
	if (strcmp(argv[2], "--smoke") == 0) {
		if (argc != 4) {
			fprintf(stderr, "usage: hsarun RUNTIME --smoke CO\n");
			return 2;
		}
		return smoke(argv[3]);
	}
	bench = strcmp(argv[2], "--bench") == 0;
	if (bench) {
		char *end = NULL;
		if (argc != 5 || (rounds = (uint32_t)strtoul(argv[4], &end, 10)) == 0 || *end) {
			fprintf(stderr, "usage: hsarun RUNTIME --bench DIR ROUNDS (ROUNDS from 1; '%s' given)\n",
				argc > 4 ? argv[4] : "");
			return 2;
		}
	}
	snprintf(path, sizeof path, "%s/cases", argv[bench ? 3 : 2]);
	f = fopen(path, "r");
	if (!f) {
		fprintf(stderr, "hsarun: cannot open %s: %s\n", path, strerror(errno));
		return 2;
	}
	while (fscanf(f, "%255s %u %x %lf %lf", name, &inv, &mask, &a, &r) == 5) {
		int rc = bench ? bench_case(argv[3], name, inv, a, rounds)
			       : run_case(argv[2], name, inv, mask, a, argc > 3 ? argv[3] : NULL);
		cases++;
		if (rc == 2) {
			fclose(f);
			return 2;
		}
		fails += rc;
	}
	fclose(f);
	CTIL_N(host_hsa_close)();
	printf("%d cases, %d differ\n", cases, fails);
	return fails ? 1 : 0;
}
