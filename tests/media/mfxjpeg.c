/* mfxjpeg.c - the i915 MFX back end's JPEG (tools/ctil/resolute/media/medmfx.c) against libavcodec's, the media
 * state's software decoder (medffm.c, its default IDCT): each picture of tests/media/data/mfx/jpeg (make.sh: every
 * MCU structure of the engine's, grey, restart markers, tables of the picture's own, quality 100, a scan for each
 * component, tables at swapped destinations, partial MCUs, 720p) decoded by both, every sample of every plane
 * held within 1 of libavcodec's and at most 1 in 100 of them apart, the time a picture of each; and the pictures
 * the engine cannot decode refused, each by its name (progressive, arithmetic, 12-bit samples, a scan of two of
 * three components).
 *
 * Not byte for byte: [T81] A.3.3 defines the IDCT as a formula, not as integer steps, so two decoders may round a
 * sample apart. On the HD 620 (2026-12-16) the engine's samples were within 1 of every IDCT of libavcodec's
 * (simple, the default: 0.2-0.4% of the samples apart; jrev, IJG's integer one: 0.2-0.6%; the float AAN one,
 * the closest: 0.02-0.4%), never further.
 * SPDX-License-Identifier: GPL-3.0-or-later
 * Usage: media_mfx_jpeg DATA-DIR (tests/media/data/mfx/jpeg). Exit 77 (skipped) without the model's GPU.
 */
#define _POSIX_C_SOURCE 200809L
#include "medtest.h"
#include <time.h>

#include "unix.h"

#include "../media/media.h"
#include "mfxcmd.h"

uint8_t *CTIL_N(mem);
#if CTIL_SOFT_ALIAS
uint8_t **CTIL_N(fmem_soft);
#endif

int CTIL_N(medmfx_fail)(void);
const char *CTIL_N(medmfx_why)(void);

/* each picture, and for one the engine cannot decode, what its refusal names */
static const struct { const char *name, *refused; } pictures[] = {
	{"y420.jpg", NULL}, {"y422.jpg", NULL}, {"y444.jpg", NULL}, {"y411.jpg", NULL}, {"y440.jpg", NULL},
	{"y422h4y.jpg", NULL}, {"y422v4y.jpg", NULL}, {"grey.jpg", NULL}, {"restart.jpg", NULL},
	{"restart_grey.jpg", NULL}, {"optimize.jpg", NULL}, {"q100.jpg", NULL}, {"scans.jpg", NULL},
	{"swapped.jpg", NULL}, {"hd720.jpg", NULL}, {"progressive.jpg", "SOF2 (progressive DCT, Huffman)"},
	{"arithmetic.jpg", "SOF9 (extended sequential DCT, arithmetic)"}, {"p12.jpg", "samples of 12 bits"},
	{"partial.jpg", "all interleaved or all of one component"},
};

enum { RUNS = 20 }; /* decodes timed a picture */

static double now(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return (double)t.tv_sec + (double)t.tv_nsec * 1e-9;
}

/* libavcodec's picture: its planes, the time a decode -> 0, or -1 */
static int reference(const struct medtest_file *f, AVFrame *fr, double *t)
{
	AVCodecContext *ctx = medtest_open("mjpeg", NULL, 0, 0);
	AVPacket *pkt = av_packet_alloc();
	double t0;
	int i, r = -1;
	if (!ctx || !pkt)
		return -1;
	t0 = now();
	for (i = 0; i < RUNS; i++)
		r = medtest_decode(ctx, pkt, fr, NULL, f->p, f->n) == 1 ? 0 : -1;
	*t = (now() - t0) / RUNS;
	av_packet_free(&pkt);
	avcodec_free_context(&ctx);
	return r;
}

/* the state's picture against libavcodec's FR: its size and layout, then each plane's samples -> differing
 * samples (the largest difference in *MAXD, the samples in *ALL), or -1 */
static long compare(const AVFrame *fr, int *maxd, long *all)
{
	const struct ctil_media_state *s = &CTIL_N(media);
	const struct ctil_media_layout *l = &ctil_media_layouts[s->layout[0] < CTIL_ML_COUNT ? s->layout[0] : 0];
	enum AVPixelFormat want = s->layout[0] == CTIL_ML_YUV420P ? AV_PIX_FMT_YUVJ420P
				: s->layout[0] == CTIL_ML_YUV422P ? AV_PIX_FMT_YUVJ422P
				: s->layout[0] == CTIL_ML_YUV444P ? AV_PIX_FMT_YUVJ444P
				: s->layout[0] == CTIL_ML_YUV411P ? AV_PIX_FMT_YUVJ411P
				: s->layout[0] == CTIL_ML_YUV440P ? AV_PIX_FMT_YUVJ440P
				: s->layout[0] == CTIL_ML_GRAY8 ? AV_PIX_FMT_GRAY8 : AV_PIX_FMT_NONE;
	long diff = 0;
	int p, x, y;
	*maxd = 0;
	*all = 0;
	if ((int)s->width[0] != fr->width || (int)s->height[0] != fr->height || want != fr->format ||
	    s->range[0] != CTIL_MEDIA_RANGE_FULL)
		return -1;
	for (p = 0; p < l->planes; p++) {
		int w = p ? (fr->width + (1 << l->log2_sx) - 1) >> l->log2_sx : fr->width;
		int h = p ? (fr->height + (1 << l->log2_sy) - 1) >> l->log2_sy : fr->height;
		*all += (long)w * h;
		for (y = 0; y < h; y++)
			for (x = 0; x < w; x++) {
				int d = s->plane[p][0][(size_t)y * s->pitch[p][0] + x] - fr->data[p][(size_t)y * fr->linesize[p] + x];
				d = d < 0 ? -d : d;
				diff += d != 0;
				*maxd = d > *maxd ? d : *maxd;
			}
	}
	return diff;
}

/* picture F through the back end (RUNS times: the time a decode in *T) -> its answer */
static int32_t mfx(const struct medtest_file *f, double *t)
{
	double t0 = now();
	int32_t r = CTIL_MEDIA_INVALID;
	int i;
	for (i = 0; i < RUNS; i++) {
		uint8_t *in = CTIL_N(mediab_room)(0, f->n);
		if (!in)
			return CTIL_MEDIA_INVALID;
		memcpy(in, f->p, f->n);
		memset(in + f->n, 0, CTIL_MEDIA_PAD);
		CTIL_N(media).packets[0]++;
		r = CTIL_N(mediab_decode)(0, f->n);
		if (r != 1)
			break;
	}
	*t = (now() - t0) / RUNS;
	return r;
}

int main(int argc, char **argv)
{
	AVFrame *fr = av_frame_alloc();
	unsigned k;
	int fails = 0;
	if (argc < 2) {
		fprintf(stderr, "usage: media_mfx_jpeg DATA-DIR\n");
		return 2;
	}
	av_log_set_level(AV_LOG_QUIET);
	for (k = 0; k < sizeof pictures / sizeof *pictures; k++) {
		struct medtest_file f = medtest_read(argv[1], pictures[k].name);
		double tf = 0, tm = 0;
		int32_t r;
		int maxd = 0;
		long diff, all = 0;
		if (!f.p) {
			printf("FAIL %s: not read\n", pictures[k].name);
			fails++;
			continue;
		}
		r = CTIL_N(mediab_open)(0, CTIL_MEDIA_JPEG, NULL, 0, 0, 0, 0);
		if (r == CTIL_MEDIA_UNBUILT) {
			printf("SKIP: no render node of the model's GPU (i915, device %#x, a video engine; medmfx.c:%d)\n",
			       MFXK_DEVICE_ID, CTIL_N(medmfx_fail)());
			return 77;
		}
		if (r != 0) {
			printf("FAIL %s: open %d\n", pictures[k].name, r);
			fails++;
			free(f.p);
			continue;
		}
		CTIL_N(media).codec[0] = CTIL_MEDIA_JPEG;
		r = mfx(&f, &tm);
		if (pictures[k].refused) {
			if (r != CTIL_MEDIA_INVALID || !strstr(CTIL_N(medmfx_why)(), pictures[k].refused)) {
				printf("FAIL %s: answer %d, refusal \"%s\", not one naming \"%s\"\n", pictures[k].name, r,
				       CTIL_N(medmfx_why)(), pictures[k].refused);
				fails++;
			} else
				printf("ok %s: refused (%s)\n", pictures[k].name, CTIL_N(medmfx_why)());
		} else if (r != 1) {
			printf("FAIL %s: answer %d (medmfx.c:%d: %s)\n", pictures[k].name, r, CTIL_N(medmfx_fail)(),
			       CTIL_N(medmfx_why)());
			fails++;
		} else if (reference(&f, fr, &tf) < 0) {
			printf("FAIL %s: libavcodec decodes no picture\n", pictures[k].name);
			fails++;
		} else if ((diff = compare(fr, &maxd, &all)) < 0 || maxd > 1 || diff * 100 > all) {
			printf("FAIL %s: %ld of %ld samples differ from libavcodec's, by %d at most (layout %d, %ux%u)\n",
			       pictures[k].name, diff, all, maxd, CTIL_N(media).layout[0], CTIL_N(media).width[0],
			       CTIL_N(media).height[0]);
			fails++;
		} else
			printf("ok %s: %dx%d, layout %d, %ld of %ld samples 1 apart, none further; a picture: MFX %.3f ms, "
			       "libavcodec %.3f ms (1 thread)\n", pictures[k].name, fr->width, fr->height,
			       CTIL_N(media).layout[0], diff, all, tm * 1e3, tf * 1e3);
		CTIL_N(mediab_close)(0);
		free(f.p);
	}
	av_frame_free(&fr);
	return fails ? 1 : 0;
}
