/* mfxcs.c - the i915 MFX back end's command streams alone: no GPU, no FFmpeg. The back end runs with its buffers
 * in host memory at the addresses a device would have (medmfx_record); each picture's batch, already passed by
 * the back end's batch check, is written one command a line (its name from the check's table, its dwords) and
 * held to a golden file. A golden file is no proof of the decode (media_mfx and media_mfx_jpeg are, on the GPU):
 * it shows each change to the commands in a review. Each submit's buffer list is held to its batch: every address
 * the batch holds in a listed buffer, and every listed buffer but the batch named by one of them (the picture's
 * own buffers and its references', no picture's that only waits to be given); an H.264 stream then holds more
 * buffers than a submit lists. JPEG: every picture of tests/media/data/mfx/jpeg through the back end, the first
 * ones' batches held to jpeg/cs.txt, and the pictures the engine cannot decode refused, each by its name.
 * SPDX-License-Identifier: GPL-3.0-or-later
 * Usage: media_mfxcs DATA-DIR [-w]   (tests/media/data/mfx; -w writes the golden files cs.txt and jpeg/cs.txt
 * again)
 */
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "unix.h"

#include "../media/media.h"
#include "mfxcmd.h"

uint8_t *CTIL_N(mem);
#if CTIL_SOFT_ALIAS
uint8_t **CTIL_N(fmem_soft);
#endif

int CTIL_N(medmfx_fail)(void);
const char *CTIL_N(medmfx_why)(void);
void CTIL_N(medmfx_record)(void (*record)(const uint32_t *batch, uint32_t dwords, const uint64_t *va,
					 const uint64_t *size, uint32_t n, uint32_t held));

/* the streams and their first pictures: B pictures with weights and spatial direct (CABAC), and scaling
 * matrices */
static const struct { const char *name; int pictures; } streams[] = {{"b_cabac.h264", 5}, {"cqm.h264", 2}};

/* the JPEG pictures, the first JPEG_WRITTEN of them written to the golden file, and what a refusal names */
static const struct { const char *name, *refused; } jpegs[] = {
	{"y420.jpg", NULL}, {"grey.jpg", NULL}, {"restart.jpg", NULL}, {"scans.jpg", NULL}, {"y422h4y.jpg", NULL},
	{"y422.jpg", NULL}, {"y444.jpg", NULL}, {"y411.jpg", NULL}, {"y440.jpg", NULL}, {"y422v4y.jpg", NULL},
	{"restart_grey.jpg", NULL}, {"optimize.jpg", NULL}, {"q100.jpg", NULL}, {"swapped.jpg", NULL},
	{"hd720.jpg", NULL}, {"progressive.jpg", "SOF2 (progressive DCT, Huffman)"},
	{"arithmetic.jpg", "SOF9 (extended sequential DCT, arithmetic)"}, {"p12.jpg", "samples of 12 bits"},
	{"partial.jpg", "all interleaved or all of one component"},
};
enum { JPEG_WRITTEN = 5 };

static char *out;
static size_t out_n, out_cap;
static int batches, limit;
/* the submits' lists: held to their batches, wrong ones, ones shorter than what the stream held, the longest */
static int submits, lists_bad, lists_fewer;
static uint32_t list_most, held_most;

static void put(const char *fmt, ...)
{
	va_list ap;
	int n;
	va_start(ap, fmt);
	n = vsnprintf(NULL, 0, fmt, ap);
	va_end(ap);
	if (out_n + (size_t)n + 1 > out_cap) {
		out_cap = (out_cap + (size_t)n + 1) * 2;
		out = realloc(out, out_cap);
		if (!out)
			exit(2);
	}
	va_start(ap, fmt);
	vsnprintf(out + out_n, (size_t)n + 1, fmt, ap);
	va_end(ap);
	out_n += (size_t)n;
}

static uint64_t bits(const uint32_t *p, unsigned lo, unsigned hi)
{
	uint64_t v = 0;
	unsigned i;
	for (i = hi + 1; i-- > lo;)
		v = v << 1 | ((p[i >> 5] >> (i & 31)) & 1u);
	return v;
}

/* the listed buffer address A lies in (from its start up to its end, or A its end: an upper bound) -> its index,
 * or -1 */
static int listed(uint64_t a, const uint64_t *va, const uint64_t *size, uint32_t n)
{
	uint32_t i;
	int end;
	for (end = 0; end < 2; end++)
		for (i = 0; i < n; i++)
			if (a >= va[i] && (end ? a == va[i] + size[i] : a < va[i] + size[i]))
				return (int)i;
	return -1;
}

/* the submit's list against batch P: every address in a listed buffer, every listed buffer but the batch named */
static void list_check(const uint32_t *p, uint32_t n, const uint64_t *va, const uint64_t *size, uint32_t nl,
		       uint32_t held)
{
	uint8_t named[128] = {0};
	uint32_t at = 0, i, k, a;
	int bad = nl == 0 || nl > sizeof named;
	submits++;
	while (!bad && at < n) {
		const struct mfxc_allowed *c = NULL;
		for (k = 0; k < MFXC_ALLOWED; k++)
			if ((p[at] & mfxc_allowed[k].mask) == mfxc_allowed[k].opcode)
				c = &mfxc_allowed[k];
		if (!c)
			break;
		for (a = c->addr_first; a < (uint32_t)c->addr_first + c->addr_count; a++) {
			uint64_t v = bits(p + at, mfxc_allowed_addr[a][0], mfxc_allowed_addr[a][1]) << mfxc_allowed_addr[a][2];
			int j = v ? listed(v, va, size, nl) : 0;
			if (j < 0) {
				printf("FAIL submit %d: address %llx in no listed buffer\n", submits, (unsigned long long)v);
				bad = 1;
			} else if (v)
				named[j] = 1;
		}
		at += c->dwords;
	}
	for (i = 1; !bad && i < nl; i++)
		if (!named[i]) {
			printf("FAIL submit %d: listed buffer %u (at %llx) named by no address of the batch\n", submits, i,
			       (unsigned long long)va[i]);
			bad = 1;
		}
	lists_bad += bad;
	lists_fewer += nl < held;
	list_most = nl > list_most ? nl : list_most;
	held_most = held > held_most ? held : held_most;
}

static void record(const uint32_t *p, uint32_t n, const uint64_t *va, const uint64_t *size, uint32_t nl, uint32_t held)
{
	uint32_t at = 0, i, k;
	list_check(p, n, va, size, nl, held);
	if (batches++ >= limit)
		return;
	put("batch %d: %lu dwords\n", batches, (unsigned long)n);
	while (at < n) {
		const struct mfxc_allowed *c = NULL;
		for (k = 0; k < MFXC_ALLOWED; k++)
			if ((p[at] & mfxc_allowed[k].mask) == mfxc_allowed[k].opcode)
				c = &mfxc_allowed[k];
		put("%s", c ? c->name : "?");
		for (i = 0; i < (c ? c->dwords : 1u) && at + i < n; i++)
			put(" %08lx", (unsigned long)p[at + i]);
		put("\n");
		at += c ? c->dwords : 1u;
	}
}

/* the streams written (OUT) against golden file PATH, or written to it (WRITE) -> 0, or 1 */
static int golden(const char *path, int write)
{
	size_t i, line = 1;
	char *g;
	long gn;
	FILE *fp;
	if (write) {
		fp = fopen(path, "wb");
		if (!fp || fwrite(out, 1, out_n, fp) != out_n)
			return 1;
		fclose(fp);
		printf("wrote %s (%zu bytes)\n", path, out_n);
		return 0;
	}
	fp = fopen(path, "rb");
	if (!fp || fseek(fp, 0, SEEK_END) != 0 || (gn = ftell(fp)) < 0) {
		printf("FAIL %s: no golden file\n", path);
		return 1;
	}
	rewind(fp);
	g = malloc((size_t)gn + 1);
	if (!g || fread(g, 1, (size_t)gn, fp) != (size_t)gn)
		return 1;
	fclose(fp);
	for (i = 0; i < out_n && i < (size_t)gn && out[i] == g[i]; i++)
		line += out[i] == '\n';
	free(g);
	if (i != out_n || (size_t)gn != out_n) {
		printf("FAIL: the command streams differ from %s at line %zu\n", path, line);
		return 1;
	}
	printf("ok: the command streams as %s\n", path);
	return 0;
}

/* each JPEG picture through the back end: a picture, or the refusal named -> failures */
static int jpeg(const char *dir)
{
	char path[1024];
	unsigned k;
	int fails = 0;
	for (k = 0; k < sizeof jpegs / sizeof *jpegs; k++) {
		uint8_t *in;
		long n;
		int32_t r;
		FILE *fp;
		snprintf(path, sizeof path, "%s/jpeg/%s", dir, jpegs[k].name);
		fp = fopen(path, "rb");
		if (!fp || fseek(fp, 0, SEEK_END) != 0 || (n = ftell(fp)) <= 0) {
			printf("FAIL %s: not read\n", path);
			return fails + 1;
		}
		rewind(fp);
		if (CTIL_N(mediab_open)(0, CTIL_MEDIA_JPEG, NULL, 0, 0, 0, 0) != 0 ||
		    !(in = CTIL_N(mediab_room)(0, (uint32_t)n)) || fread(in, 1, (size_t)n, fp) != (size_t)n) {
			printf("FAIL %s: open\n", path);
			return fails + 1;
		}
		fclose(fp);
		CTIL_N(media).codec[0] = CTIL_MEDIA_JPEG;
		memset(in + n, 0, CTIL_MEDIA_PAD);
		if (k < JPEG_WRITTEN)
			put("picture %s\n", jpegs[k].name);
		batches = 0;
		limit = k < JPEG_WRITTEN;
		r = CTIL_N(mediab_decode)(0, (uint32_t)n);
		CTIL_N(mediab_close)(0);
		if (jpegs[k].refused ? r != CTIL_MEDIA_INVALID || batches || !strstr(CTIL_N(medmfx_why)(), jpegs[k].refused)
				     : r != 1 || batches != 1) {
			printf("FAIL %s: answer %d, %d batches, refusal \"%s\" (medmfx.c:%d)\n", jpegs[k].name, r, batches,
			       CTIL_N(medmfx_why)(), CTIL_N(medmfx_fail)());
			fails++;
		} else if (jpegs[k].refused)
			printf("ok %s: refused (%s)\n", jpegs[k].name, CTIL_N(medmfx_why)());
	}
	return fails;
}

int main(int argc, char **argv)
{
	char path[1024];
	unsigned k;
	int write, fails;
	FILE *fp;
	if (argc < 2) {
		fprintf(stderr, "usage: media_mfxcs DATA-DIR [-w]\n");
		return 2;
	}
	CTIL_N(medmfx_record)(record);
	for (k = 0; k < sizeof streams / sizeof *streams; k++) {
		uint8_t *in;
		long n;
		int r;
		snprintf(path, sizeof path, "%s/%s", argv[1], streams[k].name);
		fp = fopen(path, "rb");
		if (!fp || fseek(fp, 0, SEEK_END) != 0 || (n = ftell(fp)) <= 0) {
			printf("FAIL %s: not read\n", path);
			return 1;
		}
		rewind(fp);
		if (CTIL_N(mediab_open)(0, CTIL_MEDIA_H264, NULL, 0, 0, 0, 0) != 0 || !(in = CTIL_N(mediab_room)(0, (uint32_t)n)) ||
		    fread(in, 1, (size_t)n, fp) != (size_t)n) {
			printf("FAIL %s: open\n", path);
			return 1;
		}
		CTIL_N(media).codec[0] = CTIL_MEDIA_H264; /* the stream the state's flush drains */
		fclose(fp);
		memset(in + n, 0, CTIL_MEDIA_PAD);
		put("stream %s\n", streams[k].name);
		batches = 0;
		limit = streams[k].pictures;
		/* the whole stream one packet: the back end ends a picture at the next one's first slice */
		r = CTIL_N(mediab_decode)(0, (uint32_t)n);
		while (r > 0)
			r = CTIL_N(host_media_flush)(0);
		CTIL_N(mediab_close)(0);
		if (r < 0 || batches < limit) {
			printf("FAIL %s: %d batches, answer %d (medmfx.c:%d)\n", streams[k].name, batches, r, CTIL_N(medmfx_fail)());
			return 1;
		}
	}
	if (lists_bad || !lists_fewer) {
		printf("FAIL: %d of %d submits list a buffer their batch does not name or miss one it does; %d list fewer "
		       "buffers than the stream held\n", lists_bad, submits, lists_fewer);
		return 1;
	}
	printf("ok: %d submits each list their batch, its picture's own buffers and its references' (at most %u); %d "
	       "of them fewer than the stream held (at most %u)\n", submits, list_most, lists_fewer, held_most);
	write = argc > 2 && strcmp(argv[2], "-w") == 0;
	snprintf(path, sizeof path, "%s/cs.txt", argv[1]);
	fails = golden(path, write);
	out_n = 0;
	lists_bad = 0;
	fails += jpeg(argv[1]);
	if (lists_bad) {
		printf("FAIL: %d JPEG submits list a buffer their batch does not name or miss one it does\n", lists_bad);
		fails++;
	}
	snprintf(path, sizeof path, "%s/jpeg/cs.txt", argv[1]);
	fails += golden(path, write);
	return fails ? 1 : 0;
}
