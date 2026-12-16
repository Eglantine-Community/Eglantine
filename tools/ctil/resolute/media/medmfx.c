/* medmfx.c - the i915 MFX back end (XSPE_MEDIA_HOST=i915, CTIL_MEDIA_I915): H.264 and JPEG decoded by the video
 * engine of an Intel gen 9 GPU (the model cfl, src/isa/i915), from command streams of our own: no VA-API, no codec
 * library. docs/media.md, "The i915 MFX back end".
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Included by unix/media.c before media.c, as medffm.c is. What is derived and what is written here:
 * - the bitstream's syntax (NAL units, SPS, PPS, slice header; JPEG's markers, frame and scan headers, DQT,
 *   DHT, DRI and where a scan's data ends) is the H.264 and JPEG descriptions' (src/lib/mediafmt/h264.lisp,
 *   jpeg.lisp), read by the parsers tools/isagen/mfmt.lisp makes (mfmt.h);
 * - the commands, their fields, the batch check and the kernel's structures are the i915 description's
 *   (src/isa/i915: genxml, kmd.lisp, and the PRM's forms of two JPEG commands in mfx.lisp), and the fields each
 *   command takes from the stream are the mappings of src/isa/i915/mfx.lisp, the JPEG MCU structures its
 *   table; tools/isagen/mfx.lisp makes them (mfxcmd.h);
 * - written here: H.264's decoding process that is no syntax ([H264] 8.2.1 picture order counts, 8.2.4
 *   reference lists, 8.2.5 reference marking, C.4.5.3 output order, 7.4.2.1.1 Table 7-2 scaling list
 *   fall-back), the buffers, one batch a picture on the VCS ring, and the Y-major detile of the output.
 *
 * The engine decodes a picture while the CPU goes on: a picture's batch is submitted when its last slice is
 * in (non-blocking); the back end waits on a buffer only to use it again (a staging buffer of
 * MEDMFX_PAIRS packets before, a batch of MEDMFX_PAIRS pictures before) and on a picture when it is output (its detile reads it). src/hostisa/media/i915.lisp
 * prices these.
 *
 * Refused (CTIL_MEDIA_INVALID): field pictures and MBAFF, 4:0:0, 4:2:2 and 4:4:4, more than 8 bits, slice
 * groups, SP and SI slices, gaps in frame_num, a change of picture size with pictures still to give.
 *
 * JPEG ([T81] sequential DCT, Huffman, 8-bit samples): one picture a packet, its batch submitted, waited for and
 * detiled in the decode (a picture is given at once). Refused by name (medmfx_why, and on stderr), with the
 * values given and what the engine takes: every SOFn but SOF0 and SOF1 (progressive, lossless, hierarchical,
 * arithmetic), samples of other than 8 bits, a DNL segment, 2 or 4 components, sampling factors of no MCU
 * structure of the engine's, scans that mix interleaved and single components, Cb and Cr with different
 * Huffman tables in one scan, a table a scan needs and no segment defined, a DC table with codes longer than 12
 * bits or more than 12 values, a quantisation element over 255, a picture over 16384 samples across or down.
 * Every codec but H.264 and JPEG: CTIL_MEDIA_UNBUILT (one back end a build, docs/media.md).
 */
#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>

#include "mfmt.h"

/* the decoding process's values a mapping reads (src/isa/i915/mfx.lisp) */
struct mfxd_pic {
	uint32_t width_mbs, height_mbs; /* the coded picture's, in macroblocks */
	uint32_t pitch, cb_rows;        /* the surface's row bytes, and the rows before its chroma */
	uint32_t ildb;                  /* the output after the loop filter: always (Mesa's anv does the same) */
	uint32_t nal_ref_idc, refs;
};
struct mfxd_slice {
	uint32_t l0, l1;                /* active list sizes, 0 where the slice type has no list */
	uint32_t next_mb, last;         /* where the next slice starts; 1 for the picture's last slice */
	uint32_t bytes, offset;         /* the NAL unit from its header byte, its offset in the staging */
	uint32_t first_bit;             /* its first macroblock's bit from there, emulation bytes counted */
};
/* a JPEG picture's: its MCU structure (MFX_JPEG_PIC_STATE's Input Format YUV, mfxc_jpeg_mcu's; 0 YUV400, grey),
 * its size in blocks as the picture state takes it, its surface's layout */
struct mfxd_jpeg {
	uint32_t mcu;
	uint32_t wblocks, hblocks;
	uint32_t pitch, cb_rows, cr_rows; /* the row bytes; the rows before Cb's plane and before Cr's (0 for grey) */
};
struct mfxd_jpeg_qm {
	uint32_t kind;                  /* the component: 0 Y, 1 Cb, 2 Cr */
	const uint32_t *q;              /* its DQT table, zig-zag order */
};
struct mfxd_jpeg_huff {
	uint32_t id;                    /* the engine's table: 0 Y's, 1 Cb's and Cr's */
	const uint32_t *dc_l, *dc_val;  /* the DHT's DC table: its counts of codes a length, its values */
	const uint32_t *ac_l, *ac_val;
};
struct mfxd_scan {
	uint32_t bytes, offset;         /* its entropy-coded data, its offset in the staging */
	uint32_t mcus, components;      /* its MCUs; its components, bit 0 the frame's first */
	uint32_t restart;               /* DRI's restart interval, 0 for none */
};

#define MFXC_MAPS
#include "mfxcmd.h"

enum {
	MEDMFX_SLOTS = 34,              /* pictures: 16 references, 16 to give, the one being decoded, one spare */
	MEDMFX_PAIRS = 3,               /* staging buffers (one a packet) and batches (one a picture) in turn */
	MEDMFX_BATCH = 256 << 10,
	MEDMFX_RBSP = 4096,             /* a header's bytes unescaped at most */
	MEDMFX_MOCS = 2 << 1,           /* gen 9 MOCS index 2: write-back, LLC (Mesa isl's internal value) */
	MEDMFX_WAIT_NS = 2000000000,    /* a batch's time at most, then the stream is given up */
	MEDMFX_LIST = 2 * MEDMFX_PAIRS + 1 + 2 * MEDMFX_SLOTS /* a submit's buffers at most: every one of a stream */
};
#define MEDMFX_VA0 ((uint64_t)1 << 32) /* softpinned addresses from here */

struct medmfx_bo {
	uint32_t handle;
	uint64_t va, size;
	uint8_t *map;
};

/* a picture buffer: its surface and its direct-mode motion vectors */
struct medmfx_slot {
	struct medmfx_bo surf, dmv;
	int ref;               /* 0 unused for reference, 1 short-term, 2 long-term */
	int out;               /* still to give */
	int fsid;              /* its frame store id while a reference, else -1 */
	int32_t top, bottom, poc;
	uint32_t frame_num, lt_idx;
	int32_t frame_num_wrap;
	uint64_t epoch;        /* output order: (epoch, poc) */
	int64_t pts;
};

struct medmfx_stream {
	struct mfmt_h264_sps *sps[32];
	struct mfmt_h264_pps *pps[256];
	const struct mfmt_h264_sps *as;  /* the active ones */
	const struct mfmt_h264_pps *ap;
	struct medmfx_bo stage[MEDMFX_PAIRS], batch[MEDMFX_PAIRS], rows;
	int sp, bi;                     /* the packet's staging, the picture's batch */
	struct medmfx_slot slot[MEDMFX_SLOTS];
	struct mfxd_pic pic;
	uint32_t width_mbs, height_mbs;  /* what the buffers are for */
	/* the picture being decoded */
	int open, cur, slices;
	uint32_t *bp, *bend;
	struct mfmt_h264_slice_header first, pend, sh;
	struct mfxd_slice pend_sl;
	int pend_have;
	int l0[33], l1[33];             /* the pending slice's lists, slots (-1 none) */
	uint32_t qm_n;
	/* 8.2.1's state */
	int32_t prev_msb, prev_lsb, prev_fn_offset, fn_offset;
	uint32_t prev_frame_num, prev_ref_frame_num;
	int prev_mmco5, prev_mmco5_bottom;
	int32_t max_lt;                 /* MaxLongTermFrameIdx, -1 none */
	uint64_t epoch;
	/* JPEG: the codec (CTIL_MEDIA_H264 or _JPEG); the tables the segments defined, which hold from packet to
	 * packet ([T81] B.5, the abbreviated format), by destination: quantisation (zig-zag order), Huffman by
	 * class (0 DC, 1 AC) its counts and values; DRI's interval; the frame; its components' plane sizes */
	uint32_t codec;
	uint32_t jq[4][64];
	uint32_t jh_l[2][4][16], jh_val[2][4][256], jh_n[2][4];
	uint8_t jq_set[4], jh_set[2][4];
	uint32_t jri;
	struct mfmt_jpeg_sof sof;
	struct mfxd_jpeg jpic;
	uint32_t jrows;                 /* the surface's rows */
	uint32_t jw[3], jh[3];          /* each plane's samples across and down ([T81] A.1.1) */
	uint32_t jmode;                 /* the frame's scans: 0 none yet, 1 interleaved, 2 a component each */
	/* the output: linear NV12 (H.264), planar (JPEG) */
	uint8_t *lin;
	size_t lin_size;
	int broken;
	uint8_t rbsp[MEDMFX_RBSP];
};

static struct {
	int fd, users, dry;
	int fail;              /* the line of medmfx.c that refused in the last call: a test's diagnostic */
	char why[256];         /* a refusal by name in the last call (JPEG's): what was given, what the engine takes */
	uint32_t ctx;
	uint64_t next_va;
	void (*record)(const uint32_t *batch, uint32_t dwords, const uint64_t *va, const uint64_t *size, uint32_t n,
		       uint32_t held);
	struct medmfx_stream *s[CTIL_MEDIA_MAX];
} medmfx = {-1, 0, 0, 0, {0}, 0, MEDMFX_VA0, NULL, {NULL}};
#define MEDMFX_FAIL (medmfx.fail = medmfx.fail ? medmfx.fail : __LINE__, -1) /* the innermost line kept */

/* a refusal by name: FMT's text, the value given and what the engine takes, kept for the caller (medmfx_why)
 * and said on stderr -> -1 */
static int medmfx_refuse(int line, const char *fmt, ...)
{
	va_list ap;
	va_start(ap, fmt);
	vsnprintf(medmfx.why, sizeof medmfx.why, fmt, ap);
	va_end(ap);
	medmfx.fail = medmfx.fail ? medmfx.fail : line;
	fprintf(stderr, CTIL_NAME ": media (i915 MFX): %s\n", medmfx.why);
	return -1;
}
#define MEDMFX_REFUSE(...) medmfx_refuse(__LINE__, __VA_ARGS__)

/* ---- the kernel (src/isa/i915/kmd.lisp's structures and steps, drm.lisp's order) */

static void kput32(uint8_t *s, uint32_t at, uint32_t v) { memcpy(s + at, &v, 4); }
static void kput64(uint8_t *s, uint32_t at, uint64_t v) { memcpy(s + at, &v, 8); }
static uint32_t kget32(const uint8_t *s, uint32_t at) { uint32_t v; memcpy(&v, s + at, 4); return v; }
static uint64_t kget64(const uint8_t *s, uint32_t at) { uint64_t v; memcpy(&v, s + at, 8); return v; }

static int kioctl(unsigned long req, void *arg)
{
	int r;
	do
		r = ioctl(medmfx.fd, req, arg);
	while (r == -1 && (errno == EINTR || errno == EAGAIN));
	return r;
}

static int64_t medmfx_param(uint32_t param)
{
	uint8_t g[MFXK_DRM_I915_GETPARAM__SIZEOF] = {0};
	int v = 0;
	kput32(g, MFXK_DRM_I915_GETPARAM__PARAM, param);
	kput64(g, MFXK_DRM_I915_GETPARAM__VALUE, (uint64_t)(uintptr_t)&v);
	return kioctl(MFXK_DRM_IOCTL_I915_GETPARAM, g) == 0 ? v : -1;
}

/* the render node of the model's device, a context of ours on it (not recoverable: a hang bans it, nothing
 * replays) -> 0, or -1 */
static int medmfx_device(void)
{
	char path[32], name[16];
	int i;
	if (medmfx.dry || medmfx.fd >= 0)
		return 0;
	for (i = 128; i < 136 && medmfx.fd < 0; i++) {
		uint8_t v[MFXK_DRM_VERSION__SIZEOF] = {0};
		snprintf(path, sizeof path, "/dev/dri/renderD%d", i);
		medmfx.fd = open(path, O_RDWR | O_CLOEXEC);
		if (medmfx.fd < 0)
			continue;
		memset(name, 0, sizeof name);
		kput64(v, MFXK_DRM_VERSION__NAME_LEN, sizeof name - 1);
		kput64(v, MFXK_DRM_VERSION__NAME, (uint64_t)(uintptr_t)name);
		if (kioctl(MFXK_DRM_IOCTL_VERSION, v) != 0 || strcmp(name, "i915") != 0 ||
		    medmfx_param(MFXK_I915_PARAM_CHIPSET_ID) != MFXK_DEVICE_ID || medmfx_param(MFXK_I915_PARAM_HAS_BSD) <= 0) {
			close(medmfx.fd);
			medmfx.fd = -1;
		}
	}
	if (medmfx.fd < 0)
		return MEDMFX_FAIL;
	{
		uint8_t c[MFXK_DRM_I915_GEM_CONTEXT_CREATE_EXT__SIZEOF] = {0};
		uint8_t p[MFXK_DRM_I915_GEM_CONTEXT_PARAM__SIZEOF] = {0};
		if (kioctl(MFXK_DRM_IOCTL_I915_GEM_CONTEXT_CREATE_EXT, c) != 0)
			goto fail;
		medmfx.ctx = kget32(c, MFXK_DRM_I915_GEM_CONTEXT_CREATE_EXT__CTX_ID);
		kput32(p, MFXK_DRM_I915_GEM_CONTEXT_PARAM__CTX_ID, medmfx.ctx);
		kput64(p, MFXK_DRM_I915_GEM_CONTEXT_PARAM__PARAM, MFXK_I915_CONTEXT_PARAM_RECOVERABLE);
		kput64(p, MFXK_DRM_I915_GEM_CONTEXT_PARAM__VALUE, 0);
		if (kioctl(MFXK_DRM_IOCTL_I915_GEM_CONTEXT_SETPARAM, p) != 0)
			goto fail;
	}
	return 0;
fail:
	close(medmfx.fd);
	medmfx.fd = -1;
	return MEDMFX_FAIL;
}

static void medmfx_device_close(void)
{
	if (medmfx.fd >= 0) {
		uint8_t d[MFXK_DRM_I915_GEM_CONTEXT_DESTROY__SIZEOF] = {0};
		kput32(d, MFXK_DRM_I915_GEM_CONTEXT_DESTROY__CTX_ID, medmfx.ctx);
		kioctl(MFXK_DRM_IOCTL_I915_GEM_CONTEXT_DESTROY, d);
		close(medmfx.fd);
		medmfx.fd = -1;
	}
	medmfx.next_va = MEDMFX_VA0;
}

/* a buffer of SIZE bytes, mapped write-back (the GPU's writes go through the LLC: coherent), softpinned at the
 * next free address -> 0, or -1 */
static int bo_new(struct medmfx_bo *b, uint64_t size)
{
	size = (size + 4095) & ~(uint64_t)4095;
	memset(b, 0, sizeof *b);
	if (medmfx.dry) {
		b->map = calloc(1, (size_t)size);
		if (!b->map)
			return MEDMFX_FAIL;
	} else {
		uint8_t c[MFXK_DRM_I915_GEM_CREATE__SIZEOF] = {0};
		uint8_t m[MFXK_DRM_I915_GEM_MMAP_OFFSET__SIZEOF] = {0};
		void *p;
		kput64(c, MFXK_DRM_I915_GEM_CREATE__SIZE, size);
		if (kioctl(MFXK_DRM_IOCTL_I915_GEM_CREATE, c) != 0)
			return MEDMFX_FAIL;
		b->handle = kget32(c, MFXK_DRM_I915_GEM_CREATE__HANDLE);
		kput32(m, MFXK_DRM_I915_GEM_MMAP_OFFSET__HANDLE, b->handle);
		kput64(m, MFXK_DRM_I915_GEM_MMAP_OFFSET__FLAGS, MFXK_I915_MMAP_OFFSET_WB);
		p = kioctl(MFXK_DRM_IOCTL_I915_GEM_MMAP_OFFSET, m) == 0
			? mmap(NULL, (size_t)size, PROT_READ | PROT_WRITE, MAP_SHARED, medmfx.fd,
			       (off_t)kget64(m, MFXK_DRM_I915_GEM_MMAP_OFFSET__OFFSET))
			: MAP_FAILED;
		if (p == MAP_FAILED) {
			uint8_t g[MFXK_DRM_GEM_CLOSE__SIZEOF] = {0};
			kput32(g, MFXK_DRM_GEM_CLOSE__HANDLE, b->handle);
			kioctl(MFXK_DRM_IOCTL_GEM_CLOSE, g);
			b->handle = 0;
			return MEDMFX_FAIL;
		}
		b->map = p;
	}
	b->size = size;
	b->va = medmfx.next_va;
	medmfx.next_va += (size + 0x1FFFFF) & ~(uint64_t)0x1FFFFF;
	return 0;
}

static void bo_free(struct medmfx_bo *b)
{
	if (!b->map)
		return;
	if (medmfx.dry)
		free(b->map);
	else {
		uint8_t g[MFXK_DRM_GEM_CLOSE__SIZEOF] = {0};
		munmap(b->map, (size_t)b->size);
		kput32(g, MFXK_DRM_GEM_CLOSE__HANDLE, b->handle);
		kioctl(MFXK_DRM_IOCTL_GEM_CLOSE, g);
	}
	memset(b, 0, sizeof *b);
}

/* the GPU done with B (the blocking step: GEM_WAIT on the buffer, a timeout) -> 0, or -1 */
static int bo_wait(const struct medmfx_bo *b)
{
	uint8_t w[MFXK_DRM_I915_GEM_WAIT__SIZEOF] = {0};
	if (medmfx.dry || !b->map)
		return 0;
	kput32(w, MFXK_DRM_I915_GEM_WAIT__BO_HANDLE, b->handle);
	kput64(w, MFXK_DRM_I915_GEM_WAIT__TIMEOUT_NS, MEDMFX_WAIT_NS);
	return kioctl(MFXK_DRM_IOCTL_I915_GEM_WAIT, w) == 0 ? 0 : -1;
}

/* ---- the batch check: every command one the table allows, at its length, every address in a buffer of the
 * stream (or 0). The buffers the addresses fall in are the submit's list: the picture's own (its staging, the row
 * stores, its surface and direct-mode buffer) and its references', no other picture's */

/* a submit's buffers, the batch first */
struct medmfx_list {
	const struct medmfx_bo *bo[MEDMFX_LIST];
	uint32_t n;
};

/* the buffer of S address A lies in: from its start up to its end, or A its end (an upper bound) -> it, or NULL */
static const struct medmfx_bo *medmfx_bo_at(const struct medmfx_stream *s, uint64_t a)
{
	int i, end;
	for (end = 0; end < 2; end++) {
#define IN(b) ((b).map && a >= (b).va && (end ? a == (b).va + (b).size : a < (b).va + (b).size))
		for (i = 0; i < MEDMFX_PAIRS; i++) {
			if (IN(s->stage[i]))
				return &s->stage[i];
			if (IN(s->batch[i]))
				return &s->batch[i];
		}
		if (IN(s->rows))
			return &s->rows;
		for (i = 0; i < MEDMFX_SLOTS; i++) {
			if (IN(s->slot[i].surf))
				return &s->slot[i].surf;
			if (IN(s->slot[i].dmv))
				return &s->slot[i].dmv;
		}
#undef IN
	}
	return NULL;
}

/* address A of the batch: 0, or in a buffer of the stream, which joins the list L -> 0, or -1 */
static int medmfx_list_add(const struct medmfx_stream *s, struct medmfx_list *l, uint64_t a)
{
	const struct medmfx_bo *b;
	uint32_t i;
	if (a == 0)
		return 0;
	if (!(b = medmfx_bo_at(s, a)))
		return MEDMFX_FAIL;
	for (i = 0; i < l->n; i++)
		if (l->bo[i] == b)
			return 0;
	if (l->n == MEDMFX_LIST)
		return MEDMFX_FAIL;
	l->bo[l->n++] = b;
	return 0;
}

static uint64_t medmfx_bits(const uint32_t *p, unsigned lo, unsigned hi)
{
	uint64_t v = 0;
	unsigned i;
	for (i = hi + 1; i-- > lo;)
		v = v << 1 | ((p[i >> 5] >> (i & 31)) & 1u);
	return v;
}

/* batch P of N dwords, the stream's batch B: checked, its addresses' buffers listed in L after B -> 0, or -1 */
static int medmfx_check(const struct medmfx_stream *s, const struct medmfx_bo *b, const uint32_t *p, uint32_t n,
			struct medmfx_list *l)
{
	uint32_t at = 0, k, a;
	l->bo[0] = b;
	l->n = 1;
	while (at < n) {
		const struct mfxc_allowed *c = NULL;
		uint32_t len;
		for (k = 0; k < MFXC_ALLOWED; k++)
			if ((p[at] & mfxc_allowed[k].mask) == mfxc_allowed[k].opcode)
				c = &mfxc_allowed[k];
		if (!c)
			return MEDMFX_FAIL;
		len = (uint32_t)medmfx_bits(p + at, c->len_lo, c->len_hi) + c->bias;
		if (c->len_hi == 0)
			len = c->dwords;
		if (len != c->dwords || at + len > n)
			return MEDMFX_FAIL;
		for (a = c->addr_first; a < (uint32_t)c->addr_first + c->addr_count; a++)
			if (medmfx_list_add(s, l, medmfx_bits(p + at, mfxc_allowed_addr[a][0], mfxc_allowed_addr[a][1])
						      << mfxc_allowed_addr[a][2]) < 0)
				return MEDMFX_FAIL;
		if (c->opcode == MFXC_MI_BATCH_BUFFER_END_OPCODE)
			return 0;
		at += len;
	}
	return MEDMFX_FAIL;
}

/* ---- the stream's buffers */

static void medmfx_mocs(uint32_t *p, unsigned bit) { MFXS_MEMORYADDRESSATTRIBUTES__MOCS(p, bit, MEDMFX_MOCS); }

static void medmfx_free_pics(struct medmfx_stream *s)
{
	int i;
	for (i = 0; i < MEDMFX_SLOTS; i++) {
		bo_free(&s->slot[i].surf);
		bo_free(&s->slot[i].dmv);
		s->slot[i].ref = s->slot[i].out = 0;
		s->slot[i].fsid = -1;
	}
	bo_free(&s->rows);
	s->width_mbs = s->height_mbs = 0;
}

/* the picture size W x H macroblocks: the surfaces' layout (Y-major tiles of 128 x 32 bytes: the pitch a
 * multiple of 128, the chroma from a multiple of 32 rows) and the row stores (Mesa's anv sizes,
 * get_h264_video_mem_size) -> 0, or -1 */
static int medmfx_size(struct medmfx_stream *s, uint32_t w, uint32_t h)
{
	int i;
	if (s->width_mbs == w && s->height_mbs == h)
		return 0;
	for (i = 0; i < MEDMFX_SLOTS; i++)
		if (s->slot[i].out || s->slot[i].ref)
			return MEDMFX_FAIL;   /* pictures still held: a size change mid-stream is refused */
	medmfx_free_pics(s);
	s->pic.width_mbs = w;
	s->pic.height_mbs = h;
	s->pic.pitch = (w * 16 + 127) & ~127u;
	s->pic.cb_rows = (h * 16 + 31) & ~31u;
	s->pic.ildb = 1;
	/* intra 64, deblocking 4 x 64, BSD/MPC 2 x 64, MPR 2 x 64 bytes a macroblock column */
	if (bo_new(&s->rows, (uint64_t)w * 64 * 9 + 4 * 4096) < 0)
		return MEDMFX_FAIL;
	s->width_mbs = w;
	s->height_mbs = h;
	return 0;
}

static int medmfx_slot_ready(struct medmfx_stream *s, struct medmfx_slot *sl)
{
	uint64_t surf = (uint64_t)s->pic.pitch * (s->pic.cb_rows + ((s->height_mbs * 8 + 31) & ~31u));
	if (sl->surf.map)
		return 0;
	return bo_new(&sl->surf, surf) < 0 || bo_new(&sl->dmv, (uint64_t)s->width_mbs * s->height_mbs * 128) < 0 ? -1 : 0;
}

/* ---- H.264's decoding process ([H264] clause 8) */

static int32_t medmfx_max_frame_num(const struct medmfx_stream *s) { return 1 << (s->as->log2_max_frame_num_minus4 + 4); }

/* 8.2.1: the picture's order counts, frames only */
static void medmfx_poc(struct medmfx_stream *s, const struct mfmt_h264_slice_header *sh, uint32_t nal_ref_idc,
		       struct medmfx_slot *c)
{
	const struct mfmt_h264_sps *sps = s->as;
	int32_t top, bottom;
	if (sps->pic_order_cnt_type == 0) {
		int32_t max_lsb = 1 << (sps->log2_max_pic_order_cnt_lsb_minus4 + 4), lsb = (int32_t)sh->pic_order_cnt_lsb, msb;
		if (sh->idr)
			s->prev_msb = s->prev_lsb = 0;
		if (lsb < s->prev_lsb && s->prev_lsb - lsb >= max_lsb / 2)
			msb = s->prev_msb + max_lsb;
		else if (lsb > s->prev_lsb && lsb - s->prev_lsb > max_lsb / 2)
			msb = s->prev_msb - max_lsb;
		else
			msb = s->prev_msb;
		top = msb + lsb;
		bottom = top + sh->delta_pic_order_cnt_bottom;
		if (nal_ref_idc) {
			s->prev_msb = msb;
			s->prev_lsb = lsb;
		}
	} else {
		int32_t max_fn = medmfx_max_frame_num(s);
		if (sh->idr)
			s->fn_offset = 0;
		else if (s->prev_frame_num > sh->frame_num)
			s->fn_offset = s->prev_fn_offset + max_fn;
		else
			s->fn_offset = s->prev_fn_offset;
		if (sps->pic_order_cnt_type == 1) {
			int32_t n = (int32_t)sps->num_ref_frames_in_pic_order_cnt_cycle, abs_fn, expected = 0, delta = 0, i;
			abs_fn = n ? s->fn_offset + (int32_t)sh->frame_num : 0;
			if (nal_ref_idc == 0 && abs_fn > 0)
				abs_fn--;
			for (i = 0; i < n; i++)
				delta += sps->offset_for_ref_frame[i];
			if (abs_fn > 0) {
				int32_t cycle = (abs_fn - 1) / n, in = (abs_fn - 1) % n;
				expected = cycle * delta;
				for (i = 0; i <= in; i++)
					expected += sps->offset_for_ref_frame[i];
			}
			if (nal_ref_idc == 0)
				expected += sps->offset_for_non_ref_pic;
			top = expected + sh->delta_pic_order_cnt_0;
			bottom = top + sps->offset_for_top_to_bottom_field + sh->delta_pic_order_cnt_1;
		} else {
			top = sh->idr ? 0 : nal_ref_idc ? 2 * (s->fn_offset + (int32_t)sh->frame_num)
				    : 2 * (s->fn_offset + (int32_t)sh->frame_num) - 1;
			bottom = top;
		}
		s->prev_fn_offset = s->fn_offset;
	}
	c->top = top;
	c->bottom = bottom;
	c->poc = top < bottom ? top : bottom;
}

static int medmfx_cmp_desc_picnum(const void *a, const void *b)
{
	const struct medmfx_slot *x = *(struct medmfx_slot *const *)a, *y = *(struct medmfx_slot *const *)b;
	return y->frame_num_wrap - x->frame_num_wrap;
}
static int medmfx_cmp_asc_lt(const void *a, const void *b)
{
	const struct medmfx_slot *x = *(struct medmfx_slot *const *)a, *y = *(struct medmfx_slot *const *)b;
	return (int)x->lt_idx - (int)y->lt_idx;
}
static int medmfx_cmp_desc_poc(const void *a, const void *b)
{
	const struct medmfx_slot *x = *(struct medmfx_slot *const *)a, *y = *(struct medmfx_slot *const *)b;
	return y->poc - x->poc;
}
static int medmfx_cmp_asc_poc(const void *a, const void *b) { return -medmfx_cmp_desc_poc(a, b); }

/* 8.2.4.1: FrameNumWrap of the short-term references */
static void medmfx_picnums(struct medmfx_stream *s, uint32_t frame_num)
{
	int i;
	for (i = 0; i < MEDMFX_SLOTS; i++)
		if (s->slot[i].ref == 1)
			s->slot[i].frame_num_wrap = s->slot[i].frame_num > frame_num
				? (int32_t)s->slot[i].frame_num - medmfx_max_frame_num(s) : (int32_t)s->slot[i].frame_num;
}

/* 8.2.4.2's initial list X of a P (x 0) or B slice into L (slot numbers), its length -> */
static int medmfx_list_init(struct medmfx_stream *s, int x, int b, int *l, int32_t cur_poc)
{
	struct medmfx_slot *st[MEDMFX_SLOTS], *lt[MEDMFX_SLOTS], *lo[MEDMFX_SLOTS], *hi[MEDMFX_SLOTS];
	int ns = 0, nl = 0, nlo = 0, nhi = 0, n = 0, i;
	for (i = 0; i < MEDMFX_SLOTS; i++) {
		struct medmfx_slot *p = &s->slot[i];
		if (p->ref == 2)
			lt[nl++] = p;
		else if (p->ref == 1) {
			st[ns++] = p;
			if (p->poc < cur_poc)
				lo[nlo++] = p;
			else
				hi[nhi++] = p;
		}
	}
	qsort(lt, (size_t)nl, sizeof *lt, medmfx_cmp_asc_lt);
	if (!b) {
		qsort(st, (size_t)ns, sizeof *st, medmfx_cmp_desc_picnum);
		for (i = 0; i < ns; i++)
			l[n++] = (int)(st[i] - s->slot);
	} else {
		qsort(lo, (size_t)nlo, sizeof *lo, medmfx_cmp_desc_poc);
		qsort(hi, (size_t)nhi, sizeof *hi, medmfx_cmp_asc_poc);
		for (i = 0; i < (x ? nhi : nlo); i++)
			l[n++] = (int)((x ? hi : lo)[i] - s->slot);
		for (i = 0; i < (x ? nlo : nhi); i++)
			l[n++] = (int)((x ? lo : hi)[i] - s->slot);
	}
	for (i = 0; i < nl; i++)
		l[n++] = (int)(lt[i] - s->slot);
	return n;
}

static int medmfx_find_short(struct medmfx_stream *s, int32_t picnum)
{
	int i;
	for (i = 0; i < MEDMFX_SLOTS; i++)
		if (s->slot[i].ref == 1 && s->slot[i].frame_num_wrap == picnum)
			return i;
	return MEDMFX_FAIL;
}

static int medmfx_find_long(struct medmfx_stream *s, uint32_t ltnum)
{
	int i;
	for (i = 0; i < MEDMFX_SLOTS; i++)
		if (s->slot[i].ref == 2 && s->slot[i].lt_idx == ltnum)
			return i;
	return MEDMFX_FAIL;
}

/* 8.2.4: list X (0, 1) of SH into L, N entries (num_ref_idx_lX_active_minus1 + 1); -1 where none -> 0 */
static void medmfx_list(struct medmfx_stream *s, const struct mfmt_h264_slice_header *sh, int x, int *l, int n)
{
	int init[MEDMFX_SLOTS + 33], m, i, k;
	int32_t max_fn = medmfx_max_frame_num(s), pred = (int32_t)sh->frame_num, cur = (int32_t)sh->frame_num;
	m = medmfx_list_init(s, x, sh->kind == 1, init, s->slot[s->cur].poc);
	if (x == 1 && m > 1) {
		int l0[MEDMFX_SLOTS + 33], m0 = medmfx_list_init(s, 0, 1, l0, s->slot[s->cur].poc), same = m0 == m;
		for (i = 0; same && i < m; i++)
			same = l0[i] == init[i];
		if (same) {
			int t = init[0];
			init[0] = init[1];
			init[1] = t;
		}
	}
	for (i = 0; i <= n; i++)
		l[i] = i < m ? init[i] : -1;
	if (!sh->rplm_ref_pic_list_modification_flag[x])
		return;
	/* 8.2.4.3: the count holds the terminating 3 */
	for (k = 0, i = 0; k < sh->rplm_count[x] && i < n; k++) {
		uint32_t idc = sh->rplm_modification_of_pic_nums_idc[x][k];
		int pic, c, j;
		if (idc == 3)
			break;
		if (idc < 2) {
			int32_t d = (int32_t)sh->rplm_abs_diff_pic_num_minus1[x][k] + 1, nw;
			nw = idc == 0 ? pred - d : pred + d;
			if (nw < 0)
				nw += max_fn;
			else if (nw >= max_fn)
				nw -= max_fn;
			pred = nw;
			pic = medmfx_find_short(s, nw > cur ? nw - max_fn : nw);
		} else
			pic = medmfx_find_long(s, sh->rplm_long_term_pic_num[x][k]);
		for (c = n; c > i; c--)
			l[c] = l[c - 1];
		l[i++] = pic;
		for (c = j = i; c <= n; c++)
			if (l[c] != pic || pic < 0)
				l[j++] = l[c];
	}
	l[n] = -1;
}

static int medmfx_refs(const struct medmfx_stream *s, int *shorts)
{
	int i, n = 0;
	*shorts = 0;
	for (i = 0; i < MEDMFX_SLOTS; i++) {
		n += s->slot[i].ref != 0;
		*shorts += s->slot[i].ref == 1;
	}
	return n;
}

static void medmfx_unref(struct medmfx_slot *p)
{
	p->ref = 0;
	p->fsid = -1;
}

/* 8.2.5: the current picture's marking, from its first slice's dec_ref_pic_marking -> whether it had an
 * MMCO 5 */
static int medmfx_mark(struct medmfx_stream *s, const struct mfmt_h264_slice_header *sh)
{
	struct medmfx_slot *c = &s->slot[s->cur];
	int i, k, mmco5 = 0, long_cur = 0, shorts;
	if (sh->idr) {
		for (i = 0; i < MEDMFX_SLOTS; i++)
			medmfx_unref(&s->slot[i]);
		if (sh->drpm_long_term_reference_flag) {
			c->ref = 2;
			c->lt_idx = 0;
			s->max_lt = 0;
		} else {
			c->ref = 1;
			s->max_lt = -1;
		}
	} else if (sh->drpm_adaptive_ref_pic_marking_mode_flag) {
		int32_t cur = (int32_t)sh->frame_num;
		medmfx_picnums(s, sh->frame_num);
		for (k = 0; k < sh->drpm_count; k++) {
			uint32_t op = sh->drpm_memory_management_control_operation[k];
			int32_t x = cur - ((int32_t)sh->drpm_difference_of_pic_nums_minus1[k] + 1);
			int j;
			switch (op) {
			case 1:
				if ((j = medmfx_find_short(s, x)) >= 0)
					medmfx_unref(&s->slot[j]);
				break;
			case 2:
				if ((j = medmfx_find_long(s, sh->drpm_long_term_pic_num[k])) >= 0)
					medmfx_unref(&s->slot[j]);
				break;
			case 3:
				if ((j = medmfx_find_short(s, x)) >= 0) {
					int o = medmfx_find_long(s, sh->drpm_long_term_frame_idx[k]);
					if (o >= 0)
						medmfx_unref(&s->slot[o]);
					s->slot[j].ref = 2;
					s->slot[j].lt_idx = sh->drpm_long_term_frame_idx[k];
				}
				break;
			case 4:
				s->max_lt = (int32_t)sh->drpm_max_long_term_frame_idx_plus1[k] - 1;
				for (i = 0; i < MEDMFX_SLOTS; i++)
					if (s->slot[i].ref == 2 && (int32_t)s->slot[i].lt_idx > s->max_lt)
						medmfx_unref(&s->slot[i]);
				break;
			case 5:
				for (i = 0; i < MEDMFX_SLOTS; i++)
					if (i != s->cur)
						medmfx_unref(&s->slot[i]);
				s->max_lt = -1;
				mmco5 = 1;
				break;
			case 6:
				if ((j = medmfx_find_long(s, sh->drpm_long_term_frame_idx[k])) >= 0)
					medmfx_unref(&s->slot[j]);
				c->ref = 2;
				c->lt_idx = sh->drpm_long_term_frame_idx[k];
				long_cur = 1;
				break;
			default:
				break;
			}
		}
		if (!long_cur)
			c->ref = 1;
	} else {
		/* 8.2.5.3, the sliding window */
		uint32_t max = s->as->max_num_ref_frames ? s->as->max_num_ref_frames : 1;
		if ((uint32_t)medmfx_refs(s, &shorts) >= max && shorts > 0) {
			int oldest = -1;
			medmfx_picnums(s, sh->frame_num);
			for (i = 0; i < MEDMFX_SLOTS; i++)
				if (s->slot[i].ref == 1 && (oldest < 0 || s->slot[i].frame_num_wrap < s->slot[oldest].frame_num_wrap))
					oldest = i;
			medmfx_unref(&s->slot[oldest]);
		}
		c->ref = 1;
	}
	/* a frame store id for the new reference: the lowest no other holds */
	if (c->ref) {
		int used = 0;
		for (i = 0; i < MEDMFX_SLOTS; i++)
			if (i != s->cur && s->slot[i].ref && s->slot[i].fsid >= 0)
				used |= 1 << s->slot[i].fsid;
		for (c->fsid = 0; c->fsid < 16 && (used >> c->fsid & 1); c->fsid++)
			;
	}
	return mmco5;
}

/* ---- the scaling lists (7.4.2.1.1, 7.4.2.2, Table 7-2) */

static void medmfx_default_list(int i, uint8_t *out)
{
	int k;
	/* one loop per size: with one loop GCC reads the 4x4 table up to k = 63 (-Waggressive-loop-optimizations) */
	if (i < 6)
		for (k = 0; k < 16; k++)
			out[k] = (uint8_t)mfmt_tab_h264_default_4x4[(i < 3 ? 0 : 1) * 16 + k];
	else
		for (k = 0; k < 64; k++)
			out[k] = (uint8_t)mfmt_tab_h264_default_8x8[((i - 6) & 1) * 64 + k];
}

/* list I of a set (SPS or PPS: PRESENT its flags, USE_DEFAULT, LISTS), FALL_A the fall-back rule A (SPS) or
 * B (PPS, SEQ the sequence's lists), into OUT (scan order, as the stream gives it) */
static void medmfx_qlists(const uint32_t *present, const int64_t *use_default, const int64_t (*lists)[64],
			  uint8_t (*seq)[64], uint8_t (*out)[64])
{
	int i, k;
	for (i = 0; i < 8; i++) {
		int n = i < 6 ? 16 : 64;
		if (present[i] && !use_default[i])
			for (k = 0; k < n; k++)
				out[i][k] = (uint8_t)lists[i][k];
		else if (present[i])
			medmfx_default_list(i, out[i]);
		else if (i == 0 || i == 3 || i >= 6) {
			if (seq)
				memcpy(out[i], seq[i], 64);
			else
				medmfx_default_list(i, out[i]);
		} else
			memcpy(out[i], out[i - 1], 64);
	}
}

/* the picture's lists: Flat_16 without matrices, else the SPS's then the PPS's rules (Table 7-2) */
static void medmfx_scaling(const struct mfmt_h264_sps *sps, const struct mfmt_h264_pps *pps, uint8_t (*out)[64])
{
	uint8_t seq[8][64];
	if (sps->seq_scaling_matrix_present_flag)
		medmfx_qlists(sps->seq_scaling_list_present_flag, sps->sl_use_default, sps->sl_scaling_list, NULL, seq);
	else
		memset(seq, 16, sizeof seq);
	/* a PPS's list not present: rule B (the SPS's list) after an SPS with lists, rule A (the defaults) after one
	 * without (7.4.2.2, pic_scaling_list_present_flag) */
	if (pps->pic_scaling_matrix_present_flag)
		medmfx_qlists(pps->pic_scaling_list_present_flag, pps->sl_use_default, pps->sl_scaling_list,
			      sps->seq_scaling_matrix_present_flag ? seq : NULL, out);
	else
		memcpy(out, seq, sizeof seq);
}

/* ---- the batch */

#define EMIT(n) (s->bp + (n) <= s->bend ? (s->bp += (n), s->bp - (n)) : NULL)

static void medmfx_qm(struct medmfx_stream *s, uint32_t kind, const uint8_t *list, int n)
{
	uint32_t *p = EMIT(MFXC_MFX_QM_STATE_DWORDS);
	int i;
	if (!p)
		return;
	mfxc_mfx_qm_state(p);
	MFXC_MFX_QM_STATE__AVC(p, kind);
	for (i = 0; i < n; i++)
		MFXC_MFX_QM_STATE__FORWARD_QUANTIZER_MATRIX(p, i, list[i]);
}

/* the picture's state: from the pipe's mode to its direct-mode buffers */
static void medmfx_picture(struct medmfx_stream *s, const struct mfmt_h264_slice_header *sh, uint32_t nal_ref_idc)
{
	struct medmfx_slot *c = &s->slot[s->cur];
	const struct medmfx_bo *st = &s->stage[s->sp];
	uint64_t row = s->rows.va, w = s->width_mbs;
	uint8_t ql[8][64];
	uint32_t *p;
	int i;
	s->pic.nal_ref_idc = nal_ref_idc;
	s->pic.refs = s->as->max_num_ref_frames;
	if ((p = EMIT(MFXC_MI_FLUSH_DW_DWORDS))) {
		mfxc_mi_flush_dw(p);
		MFXC_MI_FLUSH_DW__VIDEO_PIPELINE_CACHE_INVALIDATE(p, 1);
	}
	if ((p = EMIT(MFXC_MFX_PIPE_MODE_SELECT_DWORDS)))
		mfxm_avc_pipe(p, &s->pic);
	if ((p = EMIT(MFXC_MFX_SURFACE_STATE_DWORDS)))
		mfxm_avc_surface(p, &s->pic);
	if ((p = EMIT(MFXC_MFX_PIPE_BUF_ADDR_STATE_DWORDS))) {
		mfxc_mfx_pipe_buf_addr_state(p);
		MFXC_MFX_PIPE_BUF_ADDR_STATE__POST_DEBLOCKING_DESTINATION_ADDRESS(p, c->surf.va);
		medmfx_mocs(p, MFXC_MFX_PIPE_BUF_ADDR_STATE__POST_DEBLOCKING_DESTINATION_ATTRIBUTES_BIT);
		medmfx_mocs(p, MFXC_MFX_PIPE_BUF_ADDR_STATE__PRE_DEBLOCKING_DESTINATION_ATTRIBUTES_BIT);
		MFXC_MFX_PIPE_BUF_ADDR_STATE__INTRA_ROW_STORE_SCRATCH_BUFFER_ADDRESS(p, row);
		medmfx_mocs(p, MFXC_MFX_PIPE_BUF_ADDR_STATE__INTRA_ROW_STORE_SCRATCH_BUFFER_ATTRIBUTES_BIT);
		MFXC_MFX_PIPE_BUF_ADDR_STATE__DEBLOCKING_FILTER_ROW_STORE_SCRATCH_ADDRESS(p, row + ((w * 64 + 4095) & ~(uint64_t)4095));
		medmfx_mocs(p, MFXC_MFX_PIPE_BUF_ADDR_STATE__DEBLOCKING_FILTER_ROW_STORE_SCRATCH_ATTRIBUTES_BIT);
		/* each reference at its frame store id; the ones no reference holds at the current picture (the
		 * engine reads no unused one; a valid address all the same) */
		for (i = 0; i < 16; i++)
			MFXC_MFX_PIPE_BUF_ADDR_STATE__REFERENCE_PICTURE_ADDRESS(p, i, c->surf.va);
		for (i = 0; i < MEDMFX_SLOTS; i++)
			if (s->slot[i].ref && s->slot[i].fsid >= 0 && i != s->cur)
				MFXC_MFX_PIPE_BUF_ADDR_STATE__REFERENCE_PICTURE_ADDRESS(p, s->slot[i].fsid, s->slot[i].surf.va);
		medmfx_mocs(p, MFXC_MFX_PIPE_BUF_ADDR_STATE__REFERENCE_PICTURE_ATTRIBUTES_BIT);
	}
	if ((p = EMIT(MFXC_MFX_IND_OBJ_BASE_ADDR_STATE_DWORDS))) {
		mfxc_mfx_ind_obj_base_addr_state(p);
		MFXC_MFX_IND_OBJ_BASE_ADDR_STATE__MFX_INDIRECT_BITSTREAM_OBJECT_ADDRESS(p, st->va);
		medmfx_mocs(p, MFXC_MFX_IND_OBJ_BASE_ADDR_STATE__MFX_INDIRECT_BITSTREAM_OBJECT_ATTRIBUTES_BIT);
		MFXC_MFX_IND_OBJ_BASE_ADDR_STATE__MFX_INDIRECT_BITSTREAM_OBJECT_UPPER_BOUND(p, st->va + st->size);
	}
	if ((p = EMIT(MFXC_MFX_BSP_BUF_BASE_ADDR_STATE_DWORDS))) {
		uint64_t at = row + ((w * 64 + 4095) & ~(uint64_t)4095) + ((w * 256 + 4095) & ~(uint64_t)4095);
		mfxc_mfx_bsp_buf_base_addr_state(p);
		MFXC_MFX_BSP_BUF_BASE_ADDR_STATE__BSD_MPC_ROW_STORE_SCRATCH_BUFFER_ADDRESS(p, at);
		medmfx_mocs(p, MFXC_MFX_BSP_BUF_BASE_ADDR_STATE__BSD_MPC_ROW_STORE_SCRATCH_BUFFER_ATTRIBUTES_BIT);
		MFXC_MFX_BSP_BUF_BASE_ADDR_STATE__MPR_ROW_STORE_SCRATCH_BUFFER_ADDRESS(p, at + ((w * 128 + 4095) & ~(uint64_t)4095));
		medmfx_mocs(p, MFXC_MFX_BSP_BUF_BASE_ADDR_STATE__MPR_ROW_STORE_SCRATCH_BUFFER_ATTRIBUTES_BIT);
		medmfx_mocs(p, MFXC_MFX_BSP_BUF_BASE_ADDR_STATE__BITPLANE_READ_BUFFER_ATTRIBUTES_BIT);
	}
	/* the scaling lists: 4x4 intra Y Cb Cr, inter Y Cb Cr; 8x8 intra and inter Y with the 8x8 transform */
	medmfx_scaling(s->as, s->ap, ql);
	{
		/* the engine takes each list in raster order, the stream gives it in zig-zag order (8.5.6) */
		uint8_t m[2][64], r[2][64];
		int k;
		for (i = 0; i < 6; i++)
			for (k = 0; k < 16; k++)
				m[i / 3][(i % 3) * 16 + mfmt_tab_h264_zigzag_4x4[k]] = ql[i][k];
		for (i = 0; i < 2; i++)
			for (k = 0; k < 64; k++)
				r[i][mfmt_tab_h264_zigzag_8x8[k]] = ql[6 + i][k];
		medmfx_qm(s, MFXC_MFX_QM_STATE__AVC_AVC_4X4_INTRA_MATRIX, m[0], 48);
		medmfx_qm(s, MFXC_MFX_QM_STATE__AVC_AVC_4X4_INTER_MATRIX, m[1], 48);
		if (s->ap->transform_8x8_mode_flag) {
			medmfx_qm(s, MFXC_MFX_QM_STATE__AVC_AVC_8X8_INTRA_MATRIX, r[0], 64);
			medmfx_qm(s, MFXC_MFX_QM_STATE__AVC_AVC_8X8_INTER_MATRIX, r[1], 64);
		}
	}
	if ((p = EMIT(MFXC_MFD_AVC_PICID_STATE_DWORDS))) {
		mfxc_mfd_avc_picid_state(p);
		MFXC_MFD_AVC_PICID_STATE__PICTUREID_REMAPPING_DISABLE(p, MFXC_MFD_AVC_PICID_STATE__PICTUREID_REMAPPING_DISABLE_USE_4_BITS_FRAMESTOREID);
	}
	if ((p = EMIT(MFXC_MFX_AVC_IMG_STATE_DWORDS)))
		mfxm_avc_img(p, s->as, s->ap, sh, &s->pic);
	/* direct mode: the references' motion vectors and order counts at their frame store ids, the current
	 * picture's written (a later B picture's co-located one) */
	if ((p = EMIT(MFXC_MFX_AVC_DIRECTMODE_STATE_DWORDS))) {
		mfxc_mfx_avc_directmode_state(p);
		for (i = 0; i < 16; i++)
			MFXC_MFX_AVC_DIRECTMODE_STATE__DIRECT_MV_BUFFER_ADDRESS(p, i, c->dmv.va);
		for (i = 0; i < MEDMFX_SLOTS; i++)
			if (s->slot[i].ref && s->slot[i].fsid >= 0 && i != s->cur) {
				MFXC_MFX_AVC_DIRECTMODE_STATE__DIRECT_MV_BUFFER_ADDRESS(p, s->slot[i].fsid, s->slot[i].dmv.va);
				MFXC_MFX_AVC_DIRECTMODE_STATE__POC_LIST(p, 2 * s->slot[i].fsid, (uint32_t)s->slot[i].top);
				MFXC_MFX_AVC_DIRECTMODE_STATE__POC_LIST(p, 2 * s->slot[i].fsid + 1, (uint32_t)s->slot[i].bottom);
			}
		medmfx_mocs(p, MFXC_MFX_AVC_DIRECTMODE_STATE__DIRECT_MV_BUFFER_ATTRIBUTES_BIT);
		MFXC_MFX_AVC_DIRECTMODE_STATE__DIRECT_MV_BUFFER_WRITE_ADDRESS(p, c->dmv.va);
		medmfx_mocs(p, MFXC_MFX_AVC_DIRECTMODE_STATE__DIRECT_MV_BUFFER_WRITE_ATTRIBUTES_BIT);
		MFXC_MFX_AVC_DIRECTMODE_STATE__POC_LIST(p, 32, (uint32_t)c->top);
		MFXC_MFX_AVC_DIRECTMODE_STATE__POC_LIST(p, 33, (uint32_t)c->bottom);
	}
}

static uint32_t medmfx_ref_entry(const struct medmfx_stream *s, int slot)
{
	const struct medmfx_slot *r;
	if (slot < 0)
		return 0xFF;
	r = &s->slot[slot];
	/* long-term 6, a frame 5, frame store id 1-4, a bottom field alone 0 ([IVAAPI] get_ref_idx_state_1) */
	return (r->ref == 2 ? 1u << 6 : 0) | 1u << 5 | (uint32_t)(r->fsid & 15) << 1;
}

static void medmfx_weights(struct medmfx_stream *s, const struct mfmt_h264_slice_header *sh, int x)
{
	uint32_t *p = EMIT(MFXC_MFX_AVC_WEIGHTOFFSET_STATE_DWORDS);
	int i;
	if (!p)
		return;
	mfxc_mfx_avc_weightoffset_state(p);
	MFXC_MFX_AVC_WEIGHTOFFSET_STATE__WEIGHT_AND_OFFSET_SELECT(p, x);
	/* each reference: luma weight and offset, Cb's, Cr's, 16 bits each ([IVAAPI] gen8_mfd_avc_weightoffset_state) */
	for (i = 0; i < 32; i++) {
		MFXC_MFX_AVC_WEIGHTOFFSET_STATE__WEIGHT_OFFSET(p, i * 3, (uint16_t)sh->pwt_luma_weight[x][i] |
							       (uint32_t)(uint16_t)sh->pwt_luma_offset[x][i] << 16);
		MFXC_MFX_AVC_WEIGHTOFFSET_STATE__WEIGHT_OFFSET(p, i * 3 + 1, (uint16_t)sh->pwt_chroma_weight[x][i][0] |
							       (uint32_t)(uint16_t)sh->pwt_chroma_offset[x][i][0] << 16);
		MFXC_MFX_AVC_WEIGHTOFFSET_STATE__WEIGHT_OFFSET(p, i * 3 + 2, (uint16_t)sh->pwt_chroma_weight[x][i][1] |
							       (uint32_t)(uint16_t)sh->pwt_chroma_offset[x][i][1] << 16);
	}
}

/* the pending slice's commands, NEXT_MB where the next starts, LAST */
static void medmfx_slice_out(struct medmfx_stream *s, uint32_t next_mb, int last)
{
	const struct mfmt_h264_slice_header *sh = &s->pend;
	struct mfxd_slice *sl = &s->pend_sl;
	uint32_t *p;
	int x, i;
	sl->next_mb = next_mb;
	sl->last = (uint32_t)last;
	for (x = 0; x < (int)(sh->kind == 1 ? 2 : sh->kind == 0 ? 1 : 0); x++)
		if ((p = EMIT(MFXC_MFX_AVC_REF_IDX_STATE_DWORDS))) {
			mfxc_mfx_avc_ref_idx_state(p);
			MFXC_MFX_AVC_REF_IDX_STATE__REFERENCE_PICTURE_LIST_SELECT(p, x);
			for (i = 0; i < 32; i++)
				MFXC_MFX_AVC_REF_IDX_STATE__REFERENCE_LIST_ENTRY(p, i, medmfx_ref_entry(s, i < (int)(x ? sl->l1 : sl->l0)
											     ? (x ? s->l1 : s->l0)[i] : -1));
		}
	if (sh->kind == 0 && s->ap->weighted_pred_flag)
		medmfx_weights(s, sh, 0);
	if (sh->kind == 1 && s->ap->weighted_bipred_idc == 1) {
		medmfx_weights(s, sh, 0);
		medmfx_weights(s, sh, 1);
	}
	if ((p = EMIT(MFXC_MFX_AVC_SLICE_STATE_DWORDS)))
		mfxm_avc_slice(p, s->ap, sh, &s->pic, sl);
	if ((p = EMIT(MFXC_MFD_AVC_BSD_OBJECT_DWORDS)))
		mfxm_avc_bsd(p, sl);
	s->pend_have = 0;
}

/* ---- the output */

/* slot I's picture, Y-major tiled, into the stream's linear NV12 and described in the state (cropped) */
static int medmfx_give(uint32_t h, struct medmfx_stream *s, int i)
{
	struct ctil_media_state *ms = &CTIL_N(media);
	struct medmfx_slot *sl = &s->slot[i];
	const struct mfmt_h264_sps *sps = s->as;
	uint32_t pitch = s->pic.pitch, w = s->width_mbs * 16, rows = s->height_mbs * 16, lp = (w + 63) & ~63u, y, x;
	uint32_t tiles = pitch / 128, cx, cy;
	size_t need = (size_t)lp * (rows + rows / 2);
	sl->out = 0;
	if (bo_wait(&sl->surf) < 0) {
		s->broken = 1;
		return MEDMFX_FAIL;
	}
	if (s->lin_size < need) {
		uint8_t *n = realloc(s->lin, need);
		if (!n)
			return MEDMFX_FAIL;
		s->lin = n;
		s->lin_size = need;
	}
	/* a Y-major tile: 128 x 32 bytes as 8 columns of 16 bytes x 32 rows, the columns one after another */
	for (y = 0; y < rows + rows / 2; y++) {
		uint32_t ty = y < rows ? y : s->pic.cb_rows + (y - rows);
		const uint8_t *row = sl->surf.map + (size_t)(ty >> 5) * tiles * 4096 + (ty & 31) * 16;
		uint8_t *d = s->lin + (size_t)y * lp;
		for (x = 0; x < w; x += 16)
			memcpy(d + x, row + (x >> 7) * 4096 + ((x & 127) >> 4) * 512, 16);
	}
	ctil_media_count(h, CTIL_MEDIA_COPY_DETILE, (uint64_t)w * (rows + rows / 2));
	/* the crop: 2 samples a unit across and down in 4:2:0 frames (7.4.2.1.1) */
	cx = sps->frame_cropping_flag ? sps->frame_crop_left_offset * 2 : 0;
	cy = sps->frame_cropping_flag ? sps->frame_crop_top_offset * 2 : 0;
	ms->layout[h] = CTIL_ML_NV12;
	ms->width[h] = (uint32_t)sps->width;
	ms->height[h] = (uint32_t)sps->height;
	ms->components[h] = 3;
	ms->color[h] = 2;
	ms->range[h] = sps->video_signal_type_present_flag
		? (sps->video_full_range_flag ? CTIL_MEDIA_RANGE_FULL : CTIL_MEDIA_RANGE_LIMITED) : CTIL_MEDIA_RANGE_UNKNOWN;
	ms->matrix[h] = !sps->colour_description_present_flag ? CTIL_MEDIA_MATRIX_UNKNOWN
		      : sps->matrix_coefficients == 1 ? CTIL_MEDIA_MATRIX_BT709
		      : sps->matrix_coefficients == 5 || sps->matrix_coefficients == 6 ? CTIL_MEDIA_MATRIX_BT601
		      : sps->matrix_coefficients == 9 ? CTIL_MEDIA_MATRIX_BT2020
		      : sps->matrix_coefficients == 0 ? CTIL_MEDIA_MATRIX_RGB : CTIL_MEDIA_MATRIX_UNKNOWN;
	ms->siting[h] = !sps->chroma_loc_info_present_flag ? CTIL_MEDIA_SITING_LEFT
		      : sps->chroma_sample_loc_type_top_field == 0 ? CTIL_MEDIA_SITING_LEFT
		      : sps->chroma_sample_loc_type_top_field == 1 ? CTIL_MEDIA_SITING_CENTER
		      : sps->chroma_sample_loc_type_top_field == 2 ? CTIL_MEDIA_SITING_TOPLEFT : CTIL_MEDIA_SITING_UNKNOWN;
	for (y = 0; y < CTIL_MEDIA_PLANES; y++) {
		ms->plane[y][h] = NULL;
		ms->pitch[y][h] = 0;
		ms->out_ea[y][h] = 0;
	}
	ms->plane[0][h] = s->lin + (size_t)cy * lp + cx;
	ms->plane[1][h] = s->lin + (size_t)rows * lp + (size_t)(cy / 2) * lp + cx;
	ms->pitch[0][h] = ms->pitch[1][h] = (int32_t)lp;
	ms->pts[h] = sl->pts;
	if (!sl->ref)
		sl->fsid = -1;
	return 1;
}

/* the picture to give next: the first in output order, when more wait than the stream reorders (ALL: any) ->
 * its slot, or -1 */
static int medmfx_next_out(const struct medmfx_stream *s, int all)
{
	int i, n = 0, best = -1;
	uint32_t delay;
	for (i = 0; i < MEDMFX_SLOTS; i++)
		if (s->slot[i].out) {
			n++;
			if (best < 0 || s->slot[i].epoch < s->slot[best].epoch ||
			    (s->slot[i].epoch == s->slot[best].epoch && s->slot[i].poc < s->slot[best].poc))
				best = i;
		}
	if (!s->as)
		return MEDMFX_FAIL;
	/* C.4.5.3 with the VUI's max_num_reorder_frames, the DPB's size without it */
	delay = s->as->bitstream_restriction_flag ? s->as->max_num_reorder_frames
	      : s->as->max_num_ref_frames ? s->as->max_num_ref_frames : 1;
	return best >= 0 && (all || (uint32_t)n > delay) ? best : -1;
}

/* ---- a picture's batch submitted */

/* the buffers S holds now: what a submit listed before the list was the batch's (the record's comparison) */
static uint32_t medmfx_held(const struct medmfx_stream *s)
{
	uint32_t n = 0;
	int i;
	for (i = 0; i < MEDMFX_PAIRS; i++)
		n += (s->stage[i].map != NULL) + (s->batch[i].map != NULL);
	n += s->rows.map != NULL;
	for (i = 0; i < MEDMFX_SLOTS; i++)
		n += (s->slot[i].surf.map != NULL) + (s->slot[i].dmv.map != NULL);
	return n;
}

/* the batch checked and submitted with the buffers it names, written: the picture's surface and direct-mode
 * buffer, the row stores */
static int medmfx_exec(struct medmfx_stream *s, uint32_t dwords)
{
	uint8_t objs[MEDMFX_LIST * MFXK_DRM_I915_GEM_EXEC_OBJECT2__SIZEOF];
	uint8_t eb[MFXK_DRM_I915_GEM_EXECBUFFER2__SIZEOF] = {0};
	struct medmfx_list l;
	uint32_t i;
	if (medmfx_check(s, &s->batch[s->bi], (const uint32_t *)s->batch[s->bi].map, dwords, &l) < 0)
		return MEDMFX_FAIL;
	if (medmfx.record) {
		uint64_t va[MEDMFX_LIST], size[MEDMFX_LIST];
		for (i = 0; i < l.n; i++) {
			va[i] = l.bo[i]->va;
			size[i] = l.bo[i]->size;
		}
		medmfx.record((const uint32_t *)s->batch[s->bi].map, dwords, va, size, l.n, medmfx_held(s));
	}
	if (medmfx.dry)
		return 0;
	memset(objs, 0, sizeof objs);
	for (i = 0; i < l.n; i++) {
		uint8_t *o = objs + i * MFXK_DRM_I915_GEM_EXEC_OBJECT2__SIZEOF;
		int write = l.bo[i] == &s->slot[s->cur].surf || l.bo[i] == &s->slot[s->cur].dmv || l.bo[i] == &s->rows;
		kput32(o, MFXK_DRM_I915_GEM_EXEC_OBJECT2__HANDLE, l.bo[i]->handle);
		kput64(o, MFXK_DRM_I915_GEM_EXEC_OBJECT2__OFFSET, l.bo[i]->va);
		kput64(o, MFXK_DRM_I915_GEM_EXEC_OBJECT2__FLAGS, MFXK_EXEC_OBJECT_PINNED | MFXK_EXEC_OBJECT_SUPPORTS_48B_ADDRESS |
		       (write ? MFXK_EXEC_OBJECT_WRITE : 0));
	}
	kput64(eb, MFXK_DRM_I915_GEM_EXECBUFFER2__BUFFERS_PTR, (uint64_t)(uintptr_t)objs);
	kput32(eb, MFXK_DRM_I915_GEM_EXECBUFFER2__BUFFER_COUNT, l.n);
	kput32(eb, MFXK_DRM_I915_GEM_EXECBUFFER2__BATCH_LEN, dwords * 4);
	kput64(eb, MFXK_DRM_I915_GEM_EXECBUFFER2__FLAGS, MFXK_I915_EXEC_BSD | MFXK_I915_EXEC_NO_RELOC | MFXK_I915_EXEC_BATCH_FIRST);
	kput64(eb, MFXK_DRM_I915_GEM_EXECBUFFER2__RSVD1, medmfx.ctx);
	return kioctl(MFXK_DRM_IOCTL_I915_GEM_EXECBUFFER2, eb) == 0 ? 0 : -1;
}

/* the open picture's last slice out, the batch ended, checked and submitted; its marking and its place in the
 * output -> 0, or -1 */
static int medmfx_finish(uint32_t h, struct medmfx_stream *s)
{
	struct medmfx_slot *c = &s->slot[s->cur];
	uint32_t *p, dwords;
	int mmco5;
	if (!s->open)
		return 0;
	s->open = 0;
	if (s->pend_have)
		medmfx_slice_out(s, s->width_mbs * s->height_mbs, 1);
	if ((p = EMIT(MFXC_MI_FLUSH_DW_DWORDS)))
		mfxc_mi_flush_dw(p);
	if ((p = EMIT(1)))
		mfxc_mi_batch_buffer_end(p);
	if (((s->bp - (uint32_t *)s->batch[s->bi].map) & 1) && (p = EMIT(1)))
		mfxc_mi_noop(p);
	if (!p)
		return MEDMFX_FAIL;   /* the batch was too small: refused, nothing submitted */
	dwords = (uint32_t)(s->bp - (uint32_t *)s->batch[s->bi].map);
	if (medmfx_exec(s, dwords) < 0) {
		s->broken = 1;
		return MEDMFX_FAIL;
	}
	s->bi = (s->bi + 1) % MEDMFX_PAIRS;
	/* 8.2.5 and the state 8.2.1 keeps */
	mmco5 = s->pic.nal_ref_idc ? medmfx_mark(s, &s->first) : 0;
	if (s->pic.nal_ref_idc == 0)
		c->fsid = -1;
	if (mmco5) {
		/* the picture after an MMCO 5 counts from 0 (8.2.1): what was before it goes out first */
		int32_t t = c->poc;
		c->top -= t;
		c->bottom -= t;
		c->poc = 0;
		c->frame_num = 0;
		s->epoch++;
		c->epoch = s->epoch;
		s->prev_msb = 0;
		s->prev_lsb = c->top;
		s->prev_fn_offset = 0;
	}
	s->prev_frame_num = mmco5 ? 0 : s->first.frame_num;
	if (s->pic.nal_ref_idc)
		s->prev_ref_frame_num = s->prev_frame_num;
	c->out = 1;
	(void)h;
	return 0;
}

/* ---- the NAL units */

static uint32_t medmfx_unescape(struct medmfx_stream *s, const uint8_t *p, uint32_t n)
{
	return mfmt_h264_nal_unit_unescape(p, n < MEDMFX_RBSP ? n : MEDMFX_RBSP, s->rbsp);
}

/* the raw bits from a slice's NAL header byte to its first macroblock: the header's, CABAC's alignment, the
 * emulation prevention bytes among them ([IVAAPI] avc_get_first_mb_bit_offset_with_epb) */
static uint32_t medmfx_first_bit(const uint8_t *p, uint32_t n, uint32_t bits, int cabac)
{
	uint32_t i, u = 0, z = 0, epb = 0, target;
	if (cabac)
		bits = (bits + 7) & ~7u;
	target = bits >> 3;
	for (i = 0; i < n; i++) {
		if (z >= 2 && p[i] == 3) {
			epb++;
			z = 0;
			continue;
		}
		if (u == target)
			break;
		z = p[i] == 0 ? z + 1 : 0;
		u++;
	}
	return 8 + bits + 8 * epb;
}

/* a slice NAL unit at AT (LEN bytes, its header byte first) of the staging -> 0, or -1 */
static int medmfx_slice(uint32_t h, struct medmfx_stream *s, uint32_t at, uint32_t len, uint32_t type, uint32_t ref_idc)
{
	struct mfmt_h264_slice_header *sh = &s->sh;
	const struct mfmt_h264_sps *sps;
	const struct mfmt_h264_pps *pps;
	const uint8_t *nal = s->stage[s->sp].map + at;
	struct mfmt_bits b = {s->rbsp, 0, 0, 0, 0, NULL};
	uint32_t pps_id;
	/* the PPS's id first: the slice header's parse needs its fields */
	b.bits = medmfx_unescape(s, nal + 1, len - 1) * 8u;
	mfmt_ue(&b);
	mfmt_ue(&b);
	pps_id = (uint32_t)mfmt_ue(&b);
	if (b.err || pps_id > 255 || !s->pps[pps_id] || !s->sps[s->pps[pps_id]->seq_parameter_set_id])
		return MEDMFX_FAIL;
	pps = s->pps[pps_id];
	sps = s->sps[pps->seq_parameter_set_id];
	b.pos = 0;
	b.err = 0;
	if (mfmt_h264_slice_header(&b, type, ref_idc, sps->chroma_format_idc, sps->separate_colour_plane_flag,
				   sps->log2_max_frame_num_minus4, sps->frame_mbs_only_flag, sps->pic_order_cnt_type,
				   sps->log2_max_pic_order_cnt_lsb_minus4, sps->delta_pic_order_always_zero_flag,
				   pps->bottom_field_pic_order_in_frame_present_flag, pps->redundant_pic_cnt_present_flag,
				   pps->weighted_pred_flag, pps->weighted_bipred_idc, pps->entropy_coding_mode_flag,
				   pps->deblocking_filter_control_present_flag, pps->num_ref_idx_l0_default_active_minus1,
				   pps->num_ref_idx_l1_default_active_minus1, pps->num_slice_groups_minus1,
				   pps->slice_group_map_type, sh) < 0)
		return MEDMFX_FAIL;
	if (sh->redundant_pic_cnt)
		return 0;    /* a redundant picture: the primary one is decoded */
	if (sh->kind > 2)
		return MEDMFX_FAIL;   /* SP, SI */
	if (sh->first_mb_in_slice == 0) {
		struct medmfx_slot *c;
		int i;
		if (medmfx_finish(h, s) < 0)
			return MEDMFX_FAIL;
		/* the picture's parameters: 4:2:0, 8 bits, frames, no slice groups */
		if (sps->chroma_format_idc != 1 || sps->bit_depth_luma_minus8 || sps->bit_depth_chroma_minus8 ||
		    !sps->frame_mbs_only_flag || pps->num_slice_groups_minus1)
			return MEDMFX_FAIL;
		s->as = sps;
		s->ap = pps;
		if (medmfx_size(s, sps->pic_width_in_mbs_minus1 + 1, sps->pic_height_in_map_units_minus1 + 1) < 0)
			return MEDMFX_FAIL;
		/* gaps in frame_num are refused (8.2.5.2 not done) */
		if (!sh->idr && sh->frame_num != s->prev_ref_frame_num &&
		    sh->frame_num != (s->prev_ref_frame_num + 1) % (uint32_t)medmfx_max_frame_num(s))
			return MEDMFX_FAIL;
		for (s->cur = -1, i = 0; i < MEDMFX_SLOTS && s->cur < 0; i++)
			if (!s->slot[i].ref && !s->slot[i].out)
				s->cur = i;
		if (s->cur < 0)
			return MEDMFX_FAIL;
		c = &s->slot[s->cur];
		if (medmfx_slot_ready(s, c) < 0)
			return MEDMFX_FAIL;
		if (sh->idr) {
			s->epoch++;
			s->prev_frame_num = 0;
			s->prev_fn_offset = 0;
		}
		medmfx_poc(s, sh, ref_idc, c);
		c->epoch = s->epoch;
		c->frame_num = sh->frame_num;
		c->pts = (int64_t)CTIL_N(media).packets[h];
		c->ref = 0;
		c->fsid = -1;
		memcpy(&s->first, sh, sizeof *sh);
		s->open = 1;
		s->slices = 0;
		if (bo_wait(&s->batch[s->bi]) < 0) {
			s->broken = 1;
			return MEDMFX_FAIL;
		}
		s->bp = (uint32_t *)s->batch[s->bi].map;
		s->bend = s->bp + MEDMFX_BATCH / 4 - 8;
		medmfx_picture(s, sh, ref_idc);
	} else if (!s->open || sh->first_mb_in_slice <= s->pend.first_mb_in_slice)
		return MEDMFX_FAIL;
	if (s->pend_have)
		medmfx_slice_out(s, sh->first_mb_in_slice, 0);
	/* this slice pending until the next one says where it ends */
	memcpy(&s->pend, sh, sizeof *sh);
	memset(&s->pend_sl, 0, sizeof s->pend_sl);
	s->pend_sl.l0 = sh->kind == 2 ? 0 : (uint32_t)sh->l0 + 1;
	s->pend_sl.l1 = sh->kind == 1 ? (uint32_t)sh->l1 + 1 : 0;
	s->pend_sl.offset = at;
	s->pend_sl.bytes = len;
	s->pend_sl.first_bit = medmfx_first_bit(nal + 1, len - 1, (uint32_t)sh->header_bits, pps->entropy_coding_mode_flag);
	if (s->pend_sl.l0 > 32 || s->pend_sl.l1 > 32)
		return MEDMFX_FAIL;
	if (sh->kind != 2) {
		medmfx_picnums(s, sh->frame_num);
		medmfx_list(s, sh, 0, s->l0, (int)s->pend_sl.l0);
		if (sh->kind == 1)
			medmfx_list(s, sh, 1, s->l1, (int)s->pend_sl.l1);
	}
	s->pend_have = 1;
	s->slices++;
	return 0;
}

/* the N bytes staged: their NAL units -> 0, or -1 */
static int medmfx_units(uint32_t h, struct medmfx_stream *s, uint32_t n)
{
	const uint8_t *p = s->stage[s->sp].map;
	uint32_t at = 0, unit, len;
	while (mfmt_h264_annexb_next(p, n, &at, &unit, &len)) {
		struct mfmt_bits b = {p + unit, 8, 0, 0, 0, NULL};
		struct mfmt_h264_nal_unit nu;
		if (len < 2 || mfmt_h264_nal_unit(&b, &nu) < 0)
			continue;
		if (nu.nal_unit_type == 7 || nu.nal_unit_type == 8) {
			struct mfmt_bits r = {s->rbsp, 0, 0, 0, 0, NULL};
			if (len - 1 > MEDMFX_RBSP)
				return MEDMFX_FAIL;
			r.bits = medmfx_unescape(s, p + unit + 1, len - 1) * 8u;
			if (nu.nal_unit_type == 7) {
				struct mfmt_h264_sps t;
				if (mfmt_h264_sps(&r, &t) < 0 || t.seq_parameter_set_id > 31)
					return MEDMFX_FAIL;
				if (!s->sps[t.seq_parameter_set_id] && !(s->sps[t.seq_parameter_set_id] = malloc(sizeof t)))
					return MEDMFX_FAIL;
				/* an SPS again while a picture uses it: kept as it is when the same */
				if (memcmp(s->sps[t.seq_parameter_set_id], &t, sizeof t) != 0) {
					if (s->open && s->as == s->sps[t.seq_parameter_set_id] && medmfx_finish(h, s) < 0)
						return MEDMFX_FAIL;
					memcpy(s->sps[t.seq_parameter_set_id], &t, sizeof t);
				}
			} else {
				struct mfmt_h264_pps t;
				uint32_t sid;
				struct mfmt_bits q = r;
				mfmt_ue(&q);
				sid = (uint32_t)mfmt_ue(&q);
				if (q.err || sid > 31 || !s->sps[sid] ||
				    mfmt_h264_pps(&r, (int64_t)s->sps[sid]->chroma_format_idc, &t) < 0)
					return MEDMFX_FAIL;
				if (!s->pps[t.pic_parameter_set_id] && !(s->pps[t.pic_parameter_set_id] = malloc(sizeof t)))
					return MEDMFX_FAIL;
				if (memcmp(s->pps[t.pic_parameter_set_id], &t, sizeof t) != 0) {
					if (s->open && s->ap == s->pps[t.pic_parameter_set_id] && medmfx_finish(h, s) < 0)
						return MEDMFX_FAIL;
					memcpy(s->pps[t.pic_parameter_set_id], &t, sizeof t);
				}
			}
		} else if (nu.nal_unit_type == 1 || nu.nal_unit_type == 5) {
			if (medmfx_slice(h, s, unit, len, nu.nal_unit_type, nu.nal_ref_idc) < 0)
				return MEDMFX_FAIL;
		} else if (nu.nal_unit_type == 9 || nu.nal_unit_type == 10 || nu.nal_unit_type == 11) {
			if (medmfx_finish(h, s) < 0)   /* an access unit delimiter, the end of a sequence or stream */
				return MEDMFX_FAIL;
		}
	}
	return 0;
}

/* ---- JPEG ([T81] sequential DCT, Huffman; one picture a packet) */

static uint32_t medmfx_ceil(uint32_t a, uint32_t b) { return (a + b - 1) / b; }

/* a frame header (SOF0 or SOF1) at SEG: its components' MCU structure, plane sizes and the surface's layout ->
 * 0, or -1 */
static int medmfx_jpeg_frame(struct medmfx_stream *s, const uint8_t *seg, uint32_t len)
{
	struct mfmt_bits b = {seg, len * 8u, 0, 0, 0, NULL};
	struct mfmt_jpeg_sof *f = &s->sof;
	struct mfxd_jpeg *pic = &s->jpic;
	uint32_t hf[3] = {1, 1, 1}, vf[3] = {1, 1, 1}, hm = 1, vm = 1, mx, my, i, k, crows = 0;
	if (mfmt_jpeg_sof(&b, f) < 0)
		return MEDMFX_REFUSE("JPEG frame header: its description refuses it (%s)", b.why ? b.why : "too short");
	if (f->p != 8)
		return MEDMFX_REFUSE("JPEG samples of %u bits (the frame header's P): the engine decodes 8-bit samples only",
				     f->p);
	if (f->y == 0)
		return MEDMFX_REFUSE("JPEG lines 0 in the frame header (a DNL segment gives them): the engine takes the "
				     "frame's size before its first scan");
	if (f->nf != 1 && f->nf != 3)
		return MEDMFX_REFUSE("JPEG of %u components: the engine decodes 1 (grey) or 3 (Y, Cb, Cr)", f->nf);
	pic->mcu = 0;
	if (f->nf == 3) {
		for (k = 0; k < MFXC_JPEG_MCUS; k++)
			if (mfxc_jpeg_mcu[k][1] == f->h[0] && mfxc_jpeg_mcu[k][2] == f->h[1] && mfxc_jpeg_mcu[k][3] == f->h[2] &&
			    mfxc_jpeg_mcu[k][4] == f->v[0] && mfxc_jpeg_mcu[k][5] == f->v[1] && mfxc_jpeg_mcu[k][6] == f->v[2])
				break;
		if (k == MFXC_JPEG_MCUS)
			return MEDMFX_REFUSE("JPEG sampling factors Y %ux%u, Cb %ux%u, Cr %ux%u: no MCU structure of the "
					     "engine's (YUV420 2x2 1x1 1x1, YUV422H_2Y 2x1, YUV444 1x1, YUV411 4x1, YUV422V_2Y 1x2, "
					     "YUV422H_4Y 2x2 1x2 1x2, YUV422V_4Y 2x2 2x1 2x1)", f->h[0], f->v[0], f->h[1],
					     f->v[1], f->h[2], f->v[2]);
		pic->mcu = mfxc_jpeg_mcu[k][0];
		for (i = 0; i < 3; i++) {
			hf[i] = f->h[i];
			vf[i] = f->v[i];
			hm = hf[i] > hm ? hf[i] : hm;
			vm = vf[i] > vm ? vf[i] : vm;
		}
	}
	/* the MCUs across and down, each component's blocks in them and its samples ([T81] A.1.1, A.2.3); one
	 * component: an MCU a block (A.2.2) */
	mx = medmfx_ceil(f->x, 8 * hm);
	my = medmfx_ceil(f->y, 8 * vm);
	for (i = 0; i < f->nf; i++) {
		s->jw[i] = medmfx_ceil(f->x * hf[i], hm);
		s->jh[i] = medmfx_ceil(f->y * vf[i], vm);
	}
	/* the frame in blocks as the picture state takes it ([KBLPRM2A] pp. 819-820): whole MCUs of Y's blocks
	 * (H1 and V1 of them an MCU) */
	pic->wblocks = mx * hf[0];
	pic->hblocks = my * vf[0];
	/* the surface's width and height fields hold 16384 at most ([KBLPRM2A] pp. 878-879) */
	if (pic->wblocks > 2048 || pic->hblocks > 2048)
		return MEDMFX_REFUSE("JPEG of %ux%u samples in whole MCUs: the surface state takes 16384x16384 at most",
				     pic->wblocks * 8, pic->hblocks * 8);
	/* IMC3: Y, Cb, Cr one after another down a surface of one pitch, each from a row a multiple of 32 (a tile's) */
	pic->pitch = (pic->wblocks * 8 + 127) & ~127u;
	s->jrows = (pic->hblocks * 8 + 31) & ~31u;
	pic->cb_rows = pic->cr_rows = 0;
	if (f->nf == 3) {
		crows = (my * vf[1] * 8 + 31) & ~31u;
		pic->cb_rows = s->jrows;
		pic->cr_rows = s->jrows + crows;
		s->jrows += 2 * crows;
	}
	s->jmode = 0;
	return 0;
}

/* the picture's commands up to its first scan's: the surface (grown when too small), the batch started */
static int medmfx_jpeg_start(struct medmfx_stream *s)
{
	struct medmfx_slot *c = &s->slot[0];
	const struct medmfx_bo *st = &s->stage[s->sp];
	uint64_t need = (uint64_t)s->jpic.pitch * s->jrows;
	uint32_t *p;
	s->cur = 0;
	if (c->surf.map && c->surf.size < need)
		bo_free(&c->surf);
	if (!c->surf.map && bo_new(&c->surf, need) < 0)
		return MEDMFX_FAIL;
	if (bo_wait(&s->batch[s->bi]) < 0) {
		s->broken = 1;
		return MEDMFX_FAIL;
	}
	s->bp = (uint32_t *)s->batch[s->bi].map;
	s->bend = s->bp + MEDMFX_BATCH / 4 - 8;
	if ((p = EMIT(MFXC_MI_FLUSH_DW_DWORDS))) {
		mfxc_mi_flush_dw(p);
		MFXC_MI_FLUSH_DW__VIDEO_PIPELINE_CACHE_INVALIDATE(p, 1);
	}
	if ((p = EMIT(MFXC_MFX_PIPE_MODE_SELECT_DWORDS)))
		mfxm_jpeg_pipe(p);
	if ((p = EMIT(MFXC_MFX_SURFACE_STATE_DWORDS)))
		mfxm_jpeg_surface(p, &s->jpic);
	/* the picture as decoded (no row stores: "JPEG VLD Decoding Mode : no row store is needed", [KBLPRM8]) */
	if ((p = EMIT(MFXC_MFX_PIPE_BUF_ADDR_STATE_DWORDS))) {
		mfxc_mfx_pipe_buf_addr_state(p);
		MFXC_MFX_PIPE_BUF_ADDR_STATE__PRE_DEBLOCKING_DESTINATION_ADDRESS(p, c->surf.va);
		medmfx_mocs(p, MFXC_MFX_PIPE_BUF_ADDR_STATE__PRE_DEBLOCKING_DESTINATION_ATTRIBUTES_BIT);
	}
	if ((p = EMIT(MFXC_MFX_IND_OBJ_BASE_ADDR_STATE_DWORDS))) {
		mfxc_mfx_ind_obj_base_addr_state(p);
		MFXC_MFX_IND_OBJ_BASE_ADDR_STATE__MFX_INDIRECT_BITSTREAM_OBJECT_ADDRESS(p, st->va);
		medmfx_mocs(p, MFXC_MFX_IND_OBJ_BASE_ADDR_STATE__MFX_INDIRECT_BITSTREAM_OBJECT_ATTRIBUTES_BIT);
		MFXC_MFX_IND_OBJ_BASE_ADDR_STATE__MFX_INDIRECT_BITSTREAM_OBJECT_UPPER_BOUND(p, st->va + st->size);
	}
	if ((p = EMIT(MFXC_MFX_JPEG_PIC_STATE_DWORDS)))
		mfxm_jpeg_pic(p, &s->jpic);
	return 0;
}

/* a scan header at SEG (LEN bytes), its entropy-coded data the staging's bytes AT to END: the picture's commands
 * at its first scan, the scan's components' tables and its object -> 0, or -1 */
static int medmfx_jpeg_scan(struct medmfx_stream *s, const uint8_t *seg, uint32_t len, uint32_t at, uint32_t end)
{
	struct mfmt_bits b = {seg, len * 8u, 0, 0, 0, NULL};
	const struct mfmt_jpeg_sof *f = &s->sof;
	struct mfmt_jpeg_sos sos;
	struct mfxd_scan sc;
	int tables[2][2] = {{-1, -1}, {-1, -1}}; /* the engine's two tables' DHT destinations (DC, AC), -1 unused */
	uint32_t comp[4], *p, j, i, k, mode;
	if (mfmt_jpeg_sos(&b, &sos) < 0)
		return MEDMFX_REFUSE("JPEG scan header: its description refuses it (%s)", b.why ? b.why : "too short");
	/* sequential: the whole spectrum, no successive approximation ([T81] B.2.3) */
	if (sos.ss != 0 || sos.se != 63 || sos.ah != 0 || sos.al != 0)
		return MEDMFX_REFUSE("JPEG scan of Ss %u, Se %u, Ah %u, Al %u: a sequential scan's are 0, 63, 0, 0", sos.ss,
				     sos.se, sos.ah, sos.al);
	mode = f->nf == 1 || sos.ns == 1 ? 2 : sos.ns == f->nf ? 1 : 0;
	if (!mode || (s->jmode && s->jmode != mode))
		return MEDMFX_REFUSE("JPEG scan of %u of the frame's %u components after %s: the engine decodes a frame's "
				     "scans all interleaved or all of one component", sos.ns, f->nf,
				     s->jmode == 1 ? "an interleaved scan" : s->jmode == 2 ? "a scan of one component" : "none");
	memset(&sc, 0, sizeof sc);
	for (j = 0; j < sos.ns; j++) {
		uint32_t td = sos.td[j], ta = sos.ta[j], id;
		for (i = 0; i < f->nf && f->c[i] != sos.cs[j]; i++)
			;
		if (i == f->nf)
			return MEDMFX_REFUSE("JPEG scan component %u: the frame has no component of that identifier", sos.cs[j]);
		comp[j] = i;
		sc.components |= 1u << i;
		if (!s->jq_set[f->tq[i]])
			return MEDMFX_REFUSE("JPEG component %u's quantisation table %u: no DQT segment defined it", i, f->tq[i]);
		for (k = 0; k < 64; k++)
			if (s->jq[f->tq[i]][k] > 255)
				return MEDMFX_REFUSE("JPEG quantisation table %u's element %u is %u: the engine's tables hold 8 bits",
						     f->tq[i], k, s->jq[f->tq[i]][k]);
		if (!s->jh_set[0][td] || !s->jh_set[1][ta])
			return MEDMFX_REFUSE("JPEG component %u's Huffman tables DC %u, AC %u: no DHT segment defined the %s one",
					     i, td, ta, !s->jh_set[0][td] ? "DC" : "AC");
		for (k = 12; k < 16; k++)
			if (s->jh_l[0][td][k])
				return MEDMFX_REFUSE("JPEG DC Huffman table %u has codes of %u bits: the engine's DC tables hold "
						     "lengths 1 to 12", td, k + 1);
		if (s->jh_n[0][td] > 12 || s->jh_n[1][ta] > 162)
			return MEDMFX_REFUSE("JPEG Huffman tables DC %u of %u values, AC %u of %u: the engine's hold 12 and 162 "
					     "at most", td, s->jh_n[0][td], ta, s->jh_n[1][ta]);
		/* the engine's tables are by component: Y's, and one for Cb and Cr ([KBLPRM2A] p. 812) */
		id = i == 0 ? 0 : 1;
		if (tables[id][0] >= 0 && (tables[id][0] != (int)td || tables[id][1] != (int)ta))
			return MEDMFX_REFUSE("JPEG scan of Cb with Huffman tables DC %d, AC %d and Cr with DC %u, AC %u: the "
					     "engine has one table for both", tables[id][0], tables[id][1], td, ta);
		tables[id][0] = (int)td;
		tables[id][1] = (int)ta;
	}
	if (end <= at)
		return MEDMFX_REFUSE("JPEG scan with no entropy-coded data (at byte %u)", at);
	if (!s->jmode) {
		/* a frame of single-component scans: its size in blocks Y's own, not whole MCUs ([KBLPRM2A] p. 819:
		 * "For non-interleaved components, ((X + 7) / 8) - 1") */
		if (mode == 2) {
			s->jpic.wblocks = medmfx_ceil(f->x, 8);
			s->jpic.hblocks = medmfx_ceil(f->y, 8);
		}
		if (medmfx_jpeg_start(s) < 0)
			return MEDMFX_FAIL;
		s->jmode = mode;
	}
	for (j = 0; j < sos.ns; j++) {
		struct mfxd_jpeg_qm qm;
		qm.kind = comp[j];
		qm.q = s->jq[f->tq[comp[j]]];
		if ((p = EMIT(MFXC_MFX_QM_STATE_DWORDS)))
			mfxm_jpeg_qm(p, &qm);
	}
	for (i = 0; i < 2; i++)
		if (tables[i][0] >= 0) {
			struct mfxd_jpeg_huff ht;
			ht.id = i;
			ht.dc_l = s->jh_l[0][tables[i][0]];
			ht.dc_val = s->jh_val[0][tables[i][0]];
			ht.ac_l = s->jh_l[1][tables[i][1]];
			ht.ac_val = s->jh_val[1][tables[i][1]];
			if ((p = EMIT(MFXC_MFX_JPEG_HUFF_TABLE_STATE_DWORDS)))
				mfxm_jpeg_huff(p, &ht);
		}
	/* its MCUs: an interleaved scan's are the frame's; a scan of one component, its blocks ([T81] A.2.2, A.2.3) */
	if (mode == 1) {
		uint32_t hm = 1, vm = 1;
		for (i = 0; i < f->nf; i++) {
			hm = f->h[i] > hm ? f->h[i] : hm;
			vm = f->v[i] > vm ? f->v[i] : vm;
		}
		sc.mcus = medmfx_ceil(f->x, 8 * hm) * medmfx_ceil(f->y, 8 * vm);
	} else
		sc.mcus = medmfx_ceil(s->jw[comp[0]], 8) * medmfx_ceil(s->jh[comp[0]], 8);
	sc.offset = at;
	sc.bytes = end - at;
	sc.restart = s->jri;
	if ((p = EMIT(MFXC_MFD_JPEG_BSD_OBJECT_DWORDS)))
		mfxm_jpeg_bsd(p, &sos, &sc);
	return p ? 0 : MEDMFX_FAIL;
}

/* ROWS rows of W bytes from row R0 of a surface tiled Y-major, PITCH bytes a row (a tile 128 x 32 bytes: 8
 * columns of 16 bytes x 32 rows, the columns one after another), into D, DP bytes a row (a multiple of 16) */
static void medmfx_detile(const uint8_t *t, uint32_t pitch, uint32_t r0, uint32_t rows, uint32_t w, uint8_t *d,
			  uint32_t dp)
{
	uint32_t y, x, tiles = pitch / 128;
	for (y = 0; y < rows; y++) {
		uint32_t ty = r0 + y;
		const uint8_t *row = t + (size_t)(ty >> 5) * tiles * 4096 + (ty & 31) * 16;
		for (x = 0; x < w; x += 16)
			memcpy(d + (size_t)y * dp + x, row + (x >> 7) * 4096 + ((x & 127) >> 4) * 512, 16);
	}
}

/* the picture's batch ended, checked, submitted and waited for; its planes detiled and described in the state
 * -> 1, or -1 */
static int medmfx_jpeg_give(uint32_t h, struct medmfx_stream *s)
{
	struct ctil_media_state *ms = &CTIL_N(media);
	const struct mfmt_jpeg_sof *f = &s->sof;
	uint32_t *p, dwords, i, dp[3], rows[3] = {0, s->jpic.cb_rows, s->jpic.cr_rows};
	size_t need = 0, at;
	uint64_t bytes = 0;
	if ((p = EMIT(MFXC_MI_FLUSH_DW_DWORDS)))
		mfxc_mi_flush_dw(p);
	if ((p = EMIT(1)))
		mfxc_mi_batch_buffer_end(p);
	if (((s->bp - (uint32_t *)s->batch[s->bi].map) & 1) && (p = EMIT(1)))
		mfxc_mi_noop(p);
	if (!p)
		return MEDMFX_REFUSE("JPEG picture of more commands than a batch holds (%u bytes)", MEDMFX_BATCH);
	dwords = (uint32_t)(s->bp - (uint32_t *)s->batch[s->bi].map);
	if (medmfx_exec(s, dwords) < 0) {
		s->broken = 1;
		return MEDMFX_FAIL;
	}
	s->bi = (s->bi + 1) % MEDMFX_PAIRS;
	if (bo_wait(&s->slot[0].surf) < 0) {
		s->broken = 1;
		return MEDMFX_FAIL;
	}
	for (i = 0; i < f->nf; i++) {
		dp[i] = (s->jw[i] + 63) & ~63u;
		need += (size_t)dp[i] * s->jh[i];
	}
	if (s->lin_size < need) {
		uint8_t *n = realloc(s->lin, need);
		if (!n)
			return MEDMFX_FAIL;
		s->lin = n;
		s->lin_size = need;
	}
	for (i = 0; i < CTIL_MEDIA_PLANES; i++) {
		ms->plane[i][h] = NULL;
		ms->pitch[i][h] = 0;
		ms->out_ea[i][h] = 0;
	}
	for (i = 0, at = 0; i < f->nf; i++) {
		medmfx_detile(s->slot[0].surf.map, s->jpic.pitch, rows[i], s->jh[i], s->jw[i], s->lin + at, dp[i]);
		ms->plane[i][h] = s->lin + at;
		ms->pitch[i][h] = (int32_t)dp[i];
		at += (size_t)dp[i] * s->jh[i];
		bytes += (uint64_t)s->jw[i] * s->jh[i];
	}
	ctil_media_count(h, CTIL_MEDIA_COPY_DETILE, bytes);
	/* the planes as decoded: the chroma's subsampling is Y's factors over Cb's (the MCU structures' are
	 * 1, 2 or 4 across, 1 or 2 down); JFIF's full range, BT.601 matrix and centred chroma ([JFIF]) */
	{
		uint32_t sx = f->nf == 3 ? f->h[0] / f->h[1] : 1, sy = f->nf == 3 ? f->v[0] / f->v[1] : 1;
		ms->layout[h] = f->nf == 1 ? CTIL_ML_GRAY8 : sx == 2 && sy == 2 ? CTIL_ML_YUV420P : sx == 2 ? CTIL_ML_YUV422P
			      : sx == 4 ? CTIL_ML_YUV411P : sy == 2 ? CTIL_ML_YUV440P : CTIL_ML_YUV444P;
	}
	ms->width[h] = f->x;
	ms->height[h] = f->y;
	ms->components[h] = (uint8_t)f->nf;
	ms->color[h] = f->nf == 1 ? 1 : 2;
	ms->range[h] = CTIL_MEDIA_RANGE_FULL;
	ms->matrix[h] = CTIL_MEDIA_MATRIX_BT601;
	ms->siting[h] = CTIL_MEDIA_SITING_CENTER;
	ms->pts[h] = (int64_t)ms->packets[h];
	return 1;
}

/* the N bytes staged: their markers' segments, the tables kept, the picture's scans decoded and the picture
 * given (TABLES: a configuration's tables only, no picture) -> 1 (a picture), 0 (TABLES), or -1 */
static int medmfx_jpeg(uint32_t h, struct medmfx_stream *s, uint32_t n, int tables)
{
	const uint8_t *p = s->stage[s->sp].map;
	uint32_t at = 0, seg, len, k, i;
	int code, frame = 0;
	s->jmode = 0;
	while ((code = mfmt_jpeg_markers_next(p, n, &at, &seg, &len)) >= 0 && code != 0xD9) {
		struct mfmt_bits b = {p + seg, len * 8u, 0, 0, 0, NULL};
		const char *name = mfmt_jpeg_markers_name(code);
		if (code == 0xD8)
			s->jri = 0; /* a new image: no restart interval until a DRI ([T81] B.2.4.4) */
		else if (code == 0xC0 || code == 0xC1) {
			if (tables || frame)
				return MEDMFX_REFUSE("JPEG %s in %s: one frame a packet", name, tables ? "a configuration" : "a frame");
			if (medmfx_jpeg_frame(s, p + seg, len) < 0)
				return MEDMFX_FAIL;
			frame = 1;
		} else if ((code >= 0xC2 && code <= 0xCB && code != 0xC4 && code != 0xC8) || (code >= 0xCD && code <= 0xCF)) {
			return MEDMFX_REFUSE("JPEG %s: the engine decodes SOF0 and SOF1 only (sequential DCT, Huffman)", name);
		} else if (code == 0xDB) {
			struct mfmt_jpeg_dqt q;
			if (mfmt_jpeg_dqt(&b, &q) < 0)
				return MEDMFX_REFUSE("JPEG DQT: its description refuses it (%s)", b.why ? b.why : "too short");
			for (k = 0; k < q.tables; k++) {
				memcpy(s->jq[q.tq[k]], q.q[k], sizeof s->jq[0]);
				s->jq_set[q.tq[k]] = 1;
			}
		} else if (code == 0xC4) {
			static struct mfmt_jpeg_dht d; /* 9 KiB: not on the stack */
			if (mfmt_jpeg_dht(&b, &d) < 0)
				return MEDMFX_REFUSE("JPEG DHT: its description refuses it (%s)", b.why ? b.why : "too short");
			for (k = 0; k < d.tables; k++) {
				uint32_t c = d.tc[k], t = d.th[k];
				memcpy(s->jh_l[c][t], d.l[k], sizeof s->jh_l[0][0]);
				memcpy(s->jh_val[c][t], d.val[k], sizeof s->jh_val[0][0]);
				for (s->jh_n[c][t] = 0, i = 0; i < 16; i++)
					s->jh_n[c][t] += d.l[k][i];
				s->jh_set[c][t] = 1;
			}
		} else if (code == 0xDD) {
			struct mfmt_jpeg_dri r;
			if (mfmt_jpeg_dri(&b, &r) < 0)
				return MEDMFX_REFUSE("JPEG DRI: its description refuses it (%s)", b.why ? b.why : "too short");
			s->jri = r.ri;
		} else if (code == 0xDC) {
			return MEDMFX_REFUSE("JPEG DNL: the engine takes the frame's lines before its first scan");
		} else if (code == 0xDA) {
			uint32_t end;
			if (!frame)
				return MEDMFX_REFUSE("JPEG SOS before a frame header%s", tables ? " (in a configuration)" : "");
			end = mfmt_jpeg_markers_scan_end(p, n, seg + len);
			if (medmfx_jpeg_scan(s, p + seg, len, seg + len, end) < 0)
				return MEDMFX_FAIL;
			at = end;
		}
		/* SOI, APPn, COM, DAC (its SOFn refused), a stray RSTm: nothing to take */
	}
	if (tables)
		return 0;
	if (!frame || !s->jmode)
		return MEDMFX_REFUSE("JPEG packet of %u bytes with no %s", n, frame ? "scan" : "frame header (SOF0, SOF1)");
	return medmfx_jpeg_give(h, s);
}

/* ---- the back end's side (media.h) */

int32_t CTIL_N(mediab_open)(uint32_t h, uint32_t codec, const uint8_t *extra, uint32_t n, uint32_t align,
			    uint32_t channels, uint32_t rate)
{
	struct medmfx_stream *s;
	int i;
	(void)align;
	(void)channels;
	(void)rate;
	medmfx.fail = 0;
	medmfx.why[0] = 0;
	if (codec != CTIL_MEDIA_H264 && codec != CTIL_MEDIA_JPEG)
		return CTIL_MEDIA_UNBUILT;   /* no MFX path of ours for it: refused, never another library */
	if (codec == CTIL_MEDIA_H264 && n && extra[0] == 1)
		return CTIL_MEDIA_INVALID;   /* avcC: only Annex B's start codes */
	if (medmfx_device() < 0)
		return CTIL_MEDIA_UNBUILT;
	s = calloc(1, sizeof *s);
	if (!s)
		return CTIL_MEDIA_INVALID;
	for (i = 0; i < MEDMFX_SLOTS; i++)
		s->slot[i].fsid = -1;
	s->max_lt = -1;
	s->codec = codec;
	medmfx.s[h] = s;
	medmfx.users++;
	for (i = 0; i < MEDMFX_PAIRS; i++)
		if (bo_new(&s->batch[i], MEDMFX_BATCH) < 0 || bo_new(&s->stage[i], (uint64_t)(n + CTIL_MEDIA_PAD) + 65536) < 0) {
			CTIL_N(mediab_close)(h);
			return CTIL_MEDIA_INVALID;
		}
	CTIL_N(media).kind[h] = CTIL_MEDIA_KIND_PICTURE;
	CTIL_N(media).threads[h] = 1;
	CTIL_N(media).in[h] = s->stage[0].map;
	CTIL_N(media).in_size[h] = (uint32_t)s->stage[0].size - CTIL_MEDIA_PAD;
	/* the configuration's parameter sets (Annex B), or a JPEG's tables ([T81] B.5's abbreviated format) */
	if (n) {
		memcpy(s->stage[0].map, extra, n);
		ctil_media_count(h, CTIL_MEDIA_COPY_STAGE, n);
		if (codec == CTIL_MEDIA_JPEG ? medmfx_jpeg(h, s, n, 1) < 0 : medmfx_units(h, s, n) < 0) {
			CTIL_N(mediab_close)(h);
			return CTIL_MEDIA_INVALID;
		}
	}
	return 0;
}

void CTIL_N(mediab_close)(uint32_t h)
{
	struct medmfx_stream *s = medmfx.s[h];
	int i;
	if (!s)
		return;
	for (i = 0; i < MEDMFX_PAIRS; i++)
		bo_wait(&s->batch[i]);
	for (i = 0; i < MEDMFX_PAIRS; i++) {
		bo_free(&s->batch[i]);
		bo_free(&s->stage[i]);
	}
	medmfx_free_pics(s);
	for (i = 0; i < 32; i++)
		free(s->sps[i]);
	for (i = 0; i < 256; i++)
		free(s->pps[i]);
	free(s->lin);
	free(s);
	medmfx.s[h] = NULL;
	CTIL_N(media).in[h] = NULL;
	CTIL_N(media).in_size[h] = 0;
	if (--medmfx.users == 0)
		medmfx_device_close();
}

/* the staging is the GPU's buffer the engine reads the slices from: the guest's bytes go there once (no copy
 * after the stage); it waits for the engine to be done with the picture of two packets before */
uint8_t *CTIL_N(mediab_room)(uint32_t h, uint32_t n)
{
	struct medmfx_stream *s = medmfx.s[h];
	struct medmfx_bo *b;
	if (!s || s->broken)
		return NULL;
	b = &s->stage[s->sp];
	if (bo_wait(b) < 0) {
		s->broken = 1;
		return NULL;
	}
	if ((uint64_t)n + CTIL_MEDIA_PAD > b->size) {
		struct medmfx_bo nb;
		uint32_t keep = CTIL_N(media).in[h] == b->map ? CTIL_N(media).in_size[h] : 0;
		if (bo_new(&nb, (uint64_t)n + CTIL_MEDIA_PAD + (n >> 1)) < 0)
			return NULL;
		if (keep) {
			memcpy(nb.map, b->map, keep);
			ctil_media_count(h, CTIL_MEDIA_COPY_GROW, keep);
		}
		bo_free(b);
		*b = nb;
	}
	CTIL_N(media).in[h] = b->map;
	CTIL_N(media).in_size[h] = (uint32_t)(b->size - CTIL_MEDIA_PAD);
	return b->map;
}

/* a packet: its pictures' batches submitted (the last one too: a packet is an access unit or more), one
 * picture given when output order lets one go */
int32_t CTIL_N(mediab_decode)(uint32_t h, uint32_t n)
{
	struct medmfx_stream *s = medmfx.s[h];
	struct ctil_media_state *ms = &CTIL_N(media);
	int i, p;
	medmfx.fail = 0;
	medmfx.why[0] = 0;
	if (!s || s->broken)
		return CTIL_MEDIA_INVALID;
	if (ms->in[h] != s->stage[s->sp].map && !CTIL_N(mediab_room)(h, n))
		return CTIL_MEDIA_INVALID;
	if (s->codec == CTIL_MEDIA_JPEG) {
		/* a picture a packet, given at once */
		i = medmfx_jpeg(h, s, n, 0);
		s->sp = (s->sp + 1) % MEDMFX_PAIRS;
		if (!CTIL_N(mediab_room)(h, 0))
			return CTIL_MEDIA_INVALID;
		return i == 1 ? 1 : CTIL_MEDIA_INVALID;
	}
	if (medmfx_units(h, s, n) < 0 || medmfx_finish(h, s) < 0) {
		s->open = 0;
		return CTIL_MEDIA_INVALID;
	}
	/* the staging for the next packet: the next one's */
	s->sp = (s->sp + 1) % MEDMFX_PAIRS;
	if (!CTIL_N(mediab_room)(h, 0))
		return CTIL_MEDIA_INVALID;
	i = medmfx_next_out(s, 0);
	if (i >= 0)
		return medmfx_give(h, s, i) == 1 ? 1 : CTIL_MEDIA_INVALID;
	ms->width[h] = ms->height[h] = 0;
	for (p = 0; p < CTIL_MEDIA_PLANES; p++)
		ms->plane[p][h] = NULL;
	return 0;
}

/* the line of medmfx.c that refused in the last call (a test's diagnostic), 0 for none */
int CTIL_N(medmfx_fail)(void)
{
	return medmfx.fail;
}

/* the last call's refusal by name (JPEG's), "" for none */
const char *CTIL_N(medmfx_why)(void)
{
	return medmfx.why;
}

/* the end of the stream (host_media_flush): an open picture submitted, the pictures still held given one a call
 * in output order -> 1, or 0 when none is left (the references stay: the next stream starts with an IDR) */
int32_t CTIL_N(mediab_flush)(uint32_t h)
{
	struct medmfx_stream *s = medmfx.s[h];
	int i;
	medmfx.fail = 0;
	medmfx.why[0] = 0;
	if (!s || s->broken)
		return CTIL_MEDIA_INVALID;
	if (s->codec == CTIL_MEDIA_JPEG)
		return 0;   /* each picture was given at its decode: none held */
	if (medmfx_finish(h, s) < 0)
		return CTIL_MEDIA_INVALID;
	i = medmfx_next_out(s, 1);
	return i < 0 ? 0 : medmfx_give(h, s, i) == 1 ? 1 : CTIL_MEDIA_INVALID;
}

/* the batches only: no device, buffers in host memory at the softpin addresses a device would have, each
 * picture's batch given to RECORD before its submit would be (the command-stream test, tests/media/mfxcs.c), with
 * the submit's list (N buffers' VA and SIZE, the batch first) and the buffers the stream HELD then */
void CTIL_N(medmfx_record)(void (*record)(const uint32_t *batch, uint32_t dwords, const uint64_t *va,
					 const uint64_t *size, uint32_t n, uint32_t held))
{
	medmfx.dry = 1;
	medmfx.record = record;
	medmfx.next_va = MEDMFX_VA0;
}

/* no conversion on the CPU in this back end: a presenter samples the NV12 planes (docs/media.md, "Presenting
 * video"); grey from a full-range picture is media.c's own */
int32_t CTIL_N(mediab_convert)(uint32_t h, uint8_t *dst, uint32_t pitch, uint32_t format)
{
	(void)h;
	(void)dst;
	(void)pitch;
	(void)format;
	return CTIL_MEDIA_INVALID;
}
