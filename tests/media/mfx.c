/* mfx.c - the i915 MFX back end (tools/ctil/resolute/media/medmfx.c) against libavcodec: each stream of
 * tests/media/data/mfx (make.sh: I, P and B pictures, CAVLC and CABAC, weighted prediction, both direct modes,
 * scaling matrices, odd sizes, 720p) decoded by both, access unit by access unit and drained at the end (the
 * state's host_media_flush); every picture's Y, Cb and Cr held byte for byte (0 differences), and the time a
 * picture of each.
 * SPDX-License-Identifier: GPL-3.0-or-later
 * Usage: media_mfx DATA-DIR (tests/media/data/mfx). Exit 77 (skipped) without the model's GPU.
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

enum { MAXP = 4096, MAXF = 512 };

static const char *const streams[] = {
	"i_cavlc.h264", "i_cabac.h264", "p_cavlc.h264", "p_cabac.h264", "b_cabac.h264", "b_tempo.h264",
	"odd_98.h264", "odd_250.h264", "cqm.h264", "cqm_own.h264", "slices.h264", "hd720.h264",
};

/* libavcodec's pictures, packed planes */
static uint8_t *want[MAXF][3];
static int ww, wh, nwant;

static double now(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return (double)t.tv_sec + (double)t.tv_nsec * 1e-9;
}

static void keep(const AVFrame *fr)
{
	int p, y;
	if (nwant >= MAXF)
		return;
	ww = fr->width;
	wh = fr->height;
	for (p = 0; p < 3; p++) {
		int w = p ? (ww + 1) / 2 : ww, h = p ? (wh + 1) / 2 : wh;
		want[nwant][p] = malloc((size_t)w * h);
		for (y = 0; y < h; y++)
			memcpy(want[nwant][p] + (size_t)y * w, fr->data[p] + (size_t)y * fr->linesize[p], (size_t)w);
	}
	nwant++;
}

static double reference(const struct medtest_file *f, const struct medtest_pkt *u, int n)
{
	AVCodecContext *ctx = medtest_open("h264", NULL, 0, 0);
	AVPacket *pkt = av_packet_alloc();
	AVFrame *fr = av_frame_alloc();
	double t0 = now(), t;
	int i;
	nwant = 0;
	for (i = 0; i < n; i++)
		if (medtest_decode(ctx, pkt, fr, NULL, f->p + u[i].at, u[i].n) == 1)
			keep(fr);
	while (medtest_decode(ctx, pkt, fr, NULL, NULL, 0) == 1)
		keep(fr);
	t = now() - t0;
	av_frame_free(&fr);
	av_packet_free(&pkt);
	avcodec_free_context(&ctx);
	return t;
}

/* the back end's picture GOT against libavcodec's -> differing bytes */
static long compare(int got)
{
	const struct ctil_media_state *s = &CTIL_N(media);
	long diff = 0;
	int x, y;
	if (got >= nwant || (int)s->width[0] != ww || (int)s->height[0] != wh || s->layout[0] != CTIL_ML_NV12)
		return -1;
	for (y = 0; y < wh; y++)
		for (x = 0; x < ww; x++)
			diff += s->plane[0][0][(size_t)y * s->pitch[0][0] + x] != want[got][0][(size_t)y * ww + x];
	for (y = 0; y < (wh + 1) / 2; y++)
		for (x = 0; x < (ww + 1) / 2; x++) {
			const uint8_t *c = s->plane[1][0] + (size_t)y * s->pitch[1][0] + 2 * x;
			diff += c[0] != want[got][1][(size_t)y * ((ww + 1) / 2) + x];
			diff += c[1] != want[got][2][(size_t)y * ((ww + 1) / 2) + x];
		}
	return diff;
}

int main(int argc, char **argv)
{
	static struct medtest_pkt u[MAXP];
	unsigned k;
	int fails = 0;
	if (argc < 2) {
		fprintf(stderr, "usage: media_mfx DATA-DIR\n");
		return 2;
	}
	av_log_set_level(AV_LOG_ERROR);
	for (k = 0; k < sizeof streams / sizeof *streams; k++) {
		struct medtest_file f = medtest_read(argv[1], streams[k]);
		int n, i, got = 0, r, bad = 0;
		long diff = 0, d;
		double tf, t0, tm;
		if (!f.p) {
			printf("FAIL %s: not read\n", streams[k]);
			fails++;
			continue;
		}
		n = medtest_h264_units(&f, u, MAXP);
		tf = reference(&f, u, n);
		r = CTIL_N(mediab_open)(0, CTIL_MEDIA_H264, NULL, 0, 0, 0, 0);
		if (r == CTIL_MEDIA_UNBUILT) {
			printf("SKIP: no render node of the model's GPU (i915, device %#x, a video engine; medmfx.c:%d)\n", MFXK_DEVICE_ID, CTIL_N(medmfx_fail)());
			return 77;
		}
		if (r != 0) {
			printf("FAIL %s: open %d\n", streams[k], r);
			fails++;
			continue;
		}
		CTIL_N(media).codec[0] = CTIL_MEDIA_H264;
		t0 = now();
		for (i = 0; i <= n && !bad; i++) {
			if (i < n) {
				uint8_t *in = CTIL_N(mediab_room)(0, u[i].n);
				if (!in) {
					bad = 1;
					break;
				}
				memcpy(in, f.p + u[i].at, u[i].n);
				memset(in + u[i].n, 0, CTIL_MEDIA_PAD);
				CTIL_N(media).packets[0]++;
				r = CTIL_N(mediab_decode)(0, u[i].n);
			} else
				r = CTIL_N(host_media_flush)(0);
			for (;;) {
				if (r < 0) {
					printf("FAIL %s: access unit %d: %d (medmfx.c:%d)\n", streams[k], i, r, CTIL_N(medmfx_fail)());
					bad = 1;
					break;
				}
				if (r == 0)
					break;
				d = compare(got);
				if (d != 0) {
					if (diff >= 0)
						printf("FAIL %s: picture %d: %ld bytes differ\n", streams[k], got, d);
					diff = d < 0 ? -1 : diff + d;
				}
				got++;
				if (i < n)
					break;
				r = CTIL_N(host_media_flush)(0);
			}
		}
		tm = now() - t0;
		CTIL_N(mediab_close)(0);
		if (bad || diff || got != nwant) {
			printf("FAIL %s: %d pictures of %d, %ld bytes differ\n", streams[k], got, nwant, diff);
			fails++;
		} else
			printf("ok %s: %dx%d, %d pictures, 0 differences; a picture: MFX %.3f ms, libavcodec %.3f ms (1 thread)\n",
			       streams[k], ww, wh, got, tm * 1e3 / got, tf * 1e3 / nwant);
		for (i = 0; i < nwant; i++) {
			free(want[i][0]);
			free(want[i][1]);
			free(want[i][2]);
		}
		free(f.p);
	}
	return fails ? 1 : 0;
}
