/* target.c - pictures put into the guest's target (host_media_target; docs/media.md, "Decoding into guest
 * memory"), built twice: media_target (XSPE_MEDIA_UNSAFE_DECODE off: intra codecs only) and media_target_unsafe
 * (CTIL_MEDIA_UNSAFE_DECODE: every codec). Each picture's planes, read back from guest memory where
 * host_media_plane says, are held byte for byte to libavcodec's own decode of the same packets; the copies are
 * counted by path (decoded into the target, or decoded into a slot and its planes copied). The unsafe build also
 * shows its risk: a guest that writes over a target the decoder still predicts from changes later pictures.
 * Each stream ends with the state's drain (host_media_flush), the pictures H.264 holds for output order put into
 * the target as the decoded ones; a packet while the stream drains is refused, and a drained stream takes the
 * stream again and gives the same pictures.
 * SPDX-License-Identifier: GPL-3.0-or-later
 * Usage: media_target DATA-DIR (tests/media/data)
 */
#define _ISOC11_SOURCE /* glibc: aligned_alloc under -std=c99 */
#include "medtest.h"
#include <libavutil/pixdesc.h>

#include "unix.h"

#include "../media/media.h"

uint8_t *CTIL_N(mem);
#if CTIL_SOFT_ALIAS
uint8_t **CTIL_N(fmem_soft);
#endif

enum {
	GUEST = 64u << 20,      /* the guest memory */
	STREAM = 0x100000,      /* the stream's bytes */
	TARGETS = 0x1000000,    /* the targets, TARGET_BYTES apart */
	TARGET_BYTES = 0x40000,
	NTARGETS = 24,
	MAXF = 64
};

static int threads; /* the last run's decoder threads */

/* libavcodec's own pictures: each output's planes, packed (rows of the width) */
static uint8_t *want[MAXF][3];
static int want_w[3], want_h[3], nwant;

static void reference(const char *codec, const struct medtest_file *f, const struct medtest_pkt *u, int n)
{
	AVCodecContext *ctx = medtest_open(codec, NULL, 0, 0);
	AVPacket *pkt = av_packet_alloc();
	AVFrame *fr = av_frame_alloc();
	AVBufferRef *buf = medtest_buf(f);
	int i, p, y;
	nwant = 0;
	/* the packets, then the drain (a packet of none) */
	for (i = 0; i <= n && nwant < MAXF; i++)
		while (medtest_decode(ctx, pkt, fr, buf, i < n ? f->p + u[i].at : NULL, i < n ? u[i].n : 0) == 1 &&
		       nwant < MAXF) {
			const AVPixFmtDescriptor *d = av_pix_fmt_desc_get((enum AVPixelFormat)fr->format);
			for (p = 0; p < 3; p++) {
				want_w[p] = p ? AV_CEIL_RSHIFT(fr->width, d->log2_chroma_w) : fr->width;
				want_h[p] = p ? AV_CEIL_RSHIFT(fr->height, d->log2_chroma_h) : fr->height;
				want[nwant][p] = malloc((size_t)want_w[p] * want_h[p]);
				for (y = 0; y < want_h[p]; y++)
					memcpy(want[nwant][p] + (size_t)y * want_w[p], fr->data[p] + (size_t)y * fr->linesize[p],
					       (size_t)want_w[p]);
			}
			nwant++;
			if (i < n)
				break;
		}
	av_buffer_unref(&buf);
	av_frame_free(&fr);
	av_packet_free(&pkt);
	avcodec_free_context(&ctx);
}

/* the stream through the media state, the target chosen by MODE (0 the same one, 1 a new one each packet of
 * NTARGETS in turn), SCRIBBLE: after the first picture, the guest writes over target 0 -> pictures unlike
 * libavcodec's, or -1 */
static int run(const char *what, uint32_t codec, const struct medtest_file *f, const struct medtest_pkt *u, int n,
	       int mode, int scribble, int *direct, int *copied)
{
	int32_t h = CTIL_N(host_media_open)(codec);
	int i, k = 0, bad = 0, p, y, differs;
	if (h < 0)
		return -1;
	memcpy(CTIL_N(mem) + STREAM, f->p, f->n);
	/* the packets, then the drain: a call each picture the decoder held, until it answers 0 */
	for (i = 0; i <= n; i++) {
		uint32_t t = TARGETS + (mode ? (uint32_t)(i % NTARGETS) : 0u) * TARGET_BYTES;
		int32_t r;
		if (CTIL_N(host_media_target)((uint32_t)h, t, TARGET_BYTES) != 0)
			return -1;
		if (i < n && CTIL_N(host_media_input)((uint32_t)h, STREAM + u[i].at, u[i].n) != (int32_t)u[i].n)
			return -1;
		r = i < n ? CTIL_N(host_media_decode)((uint32_t)h, u[i].n) : CTIL_N(host_media_flush)((uint32_t)h);
		if (r < 0)
			return -1;
		if (scribble && i == 0)
			memset(CTIL_N(mem) + TARGETS, 0x80, TARGET_BYTES);
		if (r != 1)
			continue;
		if (i == n)
			i--;   /* drained: the next call is the drain's again */
		if (k >= nwant)
			return -1;
		differs = 0;
		for (p = 0; p < 3; p++) {
			uint32_t ea = CTIL_N(host_media_plane)((uint32_t)h, (uint32_t)p);
			uint32_t pitch = CTIL_N(host_media_pitch)((uint32_t)h, (uint32_t)p);
			if (ea < TARGETS || ea >= TARGETS + NTARGETS * TARGET_BYTES || pitch < (uint32_t)want_w[p]) {
				printf("FAIL %s picture %d plane %d: at %#x, pitch %u: not in a target\n", what, k, p, ea, pitch);
				return -1;
			}
			for (y = 0; y < want_h[p]; y++)
				if (memcmp(CTIL_N(mem) + ea + (size_t)y * pitch, want[k][p] + (size_t)y * want_w[p],
					   (size_t)want_w[p])) {
					differs = 1;
					break;
				}
		}
		bad += differs;
		k++;
	}
	threads = CTIL_N(media).threads[h];
	*direct = (int)CTIL_N(media).copies[CTIL_MEDIA_COPY_DIRECT][h];
	*copied = (int)CTIL_N(media).copies[CTIL_MEDIA_COPY_PLANES][h];
	CTIL_N(host_media_close)((uint32_t)h);
	if (k != nwant) {
		printf("FAIL %s: %d pictures, libavcodec's %d\n", what, k, nwant);
		return -1;
	}
	return bad;
}

/* stream H's picture, read where the state says its planes are, the same as libavcodec's picture K -> 1, or 0 */
static int same(int32_t h, int k)
{
	const struct ctil_media_state *s = &CTIL_N(media);
	int p, y;
	if (k >= nwant)
		return 0;
	for (p = 0; p < 3; p++)
		for (y = 0; y < want_h[p]; y++)
			if (!s->plane[p][h] || s->pitch[p][h] < want_w[p] ||
			    memcmp(s->plane[p][h] + (size_t)y * (size_t)s->pitch[p][h], want[k][p] + (size_t)y * want_w[p],
				   (size_t)want_w[p]))
				return 0;
	return 1;
}

/* the drain's rules on an H.264 stream with pictures held for output order: a packet while the stream drains is
 * refused, and the drained stream, given the stream again, gives every picture again -> the failures */
static int drain_rules(const struct medtest_file *f, const struct medtest_pkt *u, int n)
{
	int32_t h = CTIL_N(host_media_open)(CTIL_MEDIA_H264), r, refused = 0;
	int pass, i, k = 0, bad = 0, held = 0;
	if (h < 0)
		return 1;
	memcpy(CTIL_N(mem) + STREAM, f->p, f->n);
	for (pass = 0; pass < 2 && !bad; pass++) {
		k = held = 0;
		for (i = 0; i < n && !bad; i++) {
			r = CTIL_N(host_media_input)((uint32_t)h, STREAM + u[i].at, u[i].n) == (int32_t)u[i].n
				? CTIL_N(host_media_decode)((uint32_t)h, u[i].n) : -100;
			if (r < 0 || (r == 1 && !same(h, k++)))
				bad = 1;
		}
		while (!bad && (r = CTIL_N(host_media_flush)((uint32_t)h)) == 1) {
			bad = !same(h, k++);
			/* the drain begun: the stream's first packet again is refused, the drain goes on */
			if (held++ == 0 && pass == 0)
				refused = CTIL_N(host_media_input)((uint32_t)h, STREAM + u[0].at, u[0].n) == (int32_t)u[0].n
					? CTIL_N(host_media_decode)((uint32_t)h, u[0].n) : -100;
		}
		if (bad || r != 0 || k != nwant || held == 0 || refused != CTIL_MEDIA_INVALID) {
			printf("FAIL H.264 drain, pass %d: %d pictures of %d (%d held at the end), the drain's last answer %d, a "
			       "packet while draining %d (want %d)%s\n", pass + 1, k, nwant, held, (int)r, (int)refused,
			       CTIL_MEDIA_INVALID, bad ? ", a picture unlike libavcodec's" : "");
			bad = 1;
		}
	}
	CTIL_N(host_media_close)((uint32_t)h);
	if (!bad)
		printf("ok H.264 drain: %d pictures, %d of them held to the end and given by the drain; a packet while "
		       "draining refused; the drained stream gave them all again\n", nwant, held);
	return bad;
}

int main(int argc, char **argv)
{
	static struct medtest_pkt u[256];
	struct medtest_file h264, jpg;
	int n, bad = 0, r, direct, copied, mode;
	if (argc < 2)
		return 2;
	CTIL_N(mem) = aligned_alloc(4096, GUEST);
	if (!CTIL_N(mem))
		return 1;
	memset(CTIL_N(mem), 0, GUEST);
	av_log_set_level(AV_LOG_ERROR);

	/* JPEG, intra: into the target in either build */
	jpg = medtest_read(argv[1], "test.jpg");
	u[0].at = 0;
	u[0].n = jpg.n;
	reference("mjpeg", &jpg, u, 1);
	r = run("JPEG", CTIL_MEDIA_JPEG, &jpg, u, 1, 0, 0, &direct, &copied);
	if (r != 0 || direct != 1 || copied != 0) {
		printf("FAIL JPEG: %d pictures unlike libavcodec's, %d decoded into the target, %d copied\n", r, direct,
		       copied);
		bad++;
	} else
		printf("ok JPEG: decoded straight into the guest's target, as libavcodec decodes it\n");

	/* H.264, with references: into the target only with CTIL_MEDIA_UNSAFE_DECODE, else a slot and a copy */
	h264 = medtest_read(argv[1], "qcif.h264");
	n = medtest_h264_units(&h264, u, 256);
	reference("h264", &h264, u, n);
	bad += drain_rules(&h264, u, n);
	for (mode = CTIL_MEDIA_UNSAFE_DECODE; mode < 2; mode++) {
		const char *how = mode ? "a target a packet" : "one target";
		r = run("H.264", CTIL_MEDIA_H264, &h264, u, n, mode, 0, &direct, &copied);
		if (r != 0 || (CTIL_MEDIA_UNSAFE_DECODE ? direct != n || copied : direct || copied != nwant)) {
			printf("FAIL H.264, %s: %d pictures unlike libavcodec's, %d decoded into a target, %d copied\n", how, r,
			       direct, copied);
			bad++;
		} else
			printf("ok H.264, %s: %d pictures as libavcodec's; %d decoded into a target, %d copied (%s)\n", how,
			       nwant, direct, copied,
			       CTIL_MEDIA_UNSAFE_DECODE ? "every picture in a target of its own" : "references never in guest memory");
	}
#if CTIL_MEDIA_UNSAFE_DECODE
	/* the risk, as a guest takes it that reuses one picture buffer (as it may with the console's own decoder,
	 * which keeps its references in its own memory): the next picture written where the decoder predicts from */
	r = run("H.264 one target", CTIL_MEDIA_H264, &h264, u, n, 0, 0, &direct, &copied);
	if (r <= 0) {
		printf("FAIL H.264, one target: %d pictures unlike libavcodec's\n", r);
		bad++;
	} else
		printf("ok H.264, one target, the risk: %d of %d pictures unlike libavcodec's (%d decoded into it, %d "
		       "copied over a reference)\n", r, nwant, direct, copied);
	/* the risk: the first picture (the IDR every other predicts from) written over in guest memory */
	r = run("H.264 scribbled", CTIL_MEDIA_H264, &h264, u, n, 1, 1, &direct, &copied);
	if (r <= 0) {
		printf("FAIL H.264 scribbled: %d pictures unlike libavcodec's: the guest's write did not reach the "
		       "decoder's reference\n", r);
		bad++;
	} else
		printf("ok H.264, the risk: the guest wrote over the IDR in its target and %d of %d pictures came out "
		       "unlike libavcodec's\n", r, nwant);
#else
	/* the same scribble changes nothing: the references are the decoder's own */
	r = run("H.264 scribbled", CTIL_MEDIA_H264, &h264, u, n, 1, 1, &direct, &copied);
	if (r != 0) {
		printf("FAIL H.264 scribbled: %d pictures unlike libavcodec's\n", r);
		bad++;
	} else
		printf("ok H.264: the guest's write over a target changes no later picture\n");
#endif
	/* four slices a picture: decoded on slice threads (CTIL_MEDIA_SLICE_THREADS 4 here), bit-exact with
	 * libavcodec's one thread; one slice: one thread */
	{
		struct medtest_file sl = medtest_read(argv[1], "slices.h264");
		n = medtest_h264_units(&sl, u, 256);
		reference("h264", &sl, u, n);
		r = run("H.264 slices", CTIL_MEDIA_H264, &sl, u, n, 1, 0, &direct, &copied);
		if (r != 0 || threads != 4) {
			printf("FAIL H.264, 4 slices a picture: %d pictures unlike libavcodec's, %d threads\n", r, threads);
			bad++;
		} else
			printf("ok H.264, 4 slices a picture: %d pictures on %d slice threads, as libavcodec's on one\n", nwant,
			       threads);
		reference("h264", &h264, u, medtest_h264_units(&h264, u, 256));
		r = run("H.264", CTIL_MEDIA_H264, &h264, u, medtest_h264_units(&h264, u, 256), 1, 0, &direct, &copied);
		if (r != 0 || threads != 1) {
			printf("FAIL H.264, a slice a picture: %d threads\n", threads);
			bad++;
		} else
			printf("ok H.264, a slice a picture: one thread\n");
	}
	return bad != 0;
}
