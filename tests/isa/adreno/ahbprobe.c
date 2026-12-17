/* ahbprobe.c - what gralloc gives android_sc's scanout buffers on a device, against the UBWC layout the raw writer
 * computes (src/isa/adreno/ubwc.lisp). A device run, not a ctest: it allocates and frees AHardwareBuffers and
 * writes nothing to them.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * For each size: android_sc's usage (GPU colour output, sampled, composer overlay; no CPU usage), RGBA8888. What
 * gralloc says: its stride (AHardwareBuffer_describe), the dma-buf's size (lseek on its fd), and the private
 * handle's UBWC flag (Qualcomm's private_handle_t: its first int the magic 'gmsm', its second the flags, where
 * PRIV_FLAGS_UBWC_ALIGNED is 0x08000000; the handle comes through AHardwareBuffer_sendHandleToUnixSocket as a
 * flattened GraphicBuffer: 13 words, the fds' count at 10 and the ints' at 11, then the ints). What the layout
 * says for RGBA8 UBWC: the flag plane first, one byte a 16x4 block, its pitch align(ceil(w/16), 64) and its
 * height align(ceil(h/4), 16), its size aligned to 4096; then the colour plane, TILE6_3, its pitch
 * align(w*4, 256), its height align(h, 16); the whole aligned to 4096. Each line ends "ok" when gralloc's stride
 * is the colour pitch and its buffer holds the layout, else "MISMATCH" and the numbers.
 *
 * $NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android30-clang -std=c99 -O2 -Wall -Wextra \
 *     ahbprobe.c -landroid -o ahbprobe
 */
#include <android/hardware_buffer.h>
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/uio.h>
#include <unistd.h>

#define GMSM ((uint32_t)'g' << 24 | (uint32_t)'m' << 16 | (uint32_t)'s' << 8 | (uint32_t)'m')
#define UBWC_ALIGNED 0x08000000u

static uint32_t align(uint32_t v, uint32_t a) { return (v + a - 1) / a * a; }

static int ahb_words; /* --words: each handle's words said */

struct got {
	int fd;
	uint32_t magic, flags, nfds, nints, ints[20];
};

/* the buffer's handle through a socket pair: its first fd (the dma-buf) and its first two ints */
static int handle_of(AHardwareBuffer *b, struct got *g)
{
	int sv[2], r;
	uint32_t words[64];
	union {
		struct cmsghdr h;
		char c[CMSG_SPACE(sizeof(int) * 8)];
	} u;
	struct iovec io = { words, sizeof words };
	struct msghdr m;
	memset(g, 0, sizeof *g);
	g->fd = -1;
	if (socketpair(AF_UNIX, SOCK_SEQPACKET, 0, sv) != 0)
		return -1;
	r = AHardwareBuffer_sendHandleToUnixSocket(b, sv[0]);
	if (r == 0) {
		ssize_t n;
		memset(&m, 0, sizeof m);
		m.msg_iov = &io;
		m.msg_iovlen = 1;
		m.msg_control = u.c;
		m.msg_controllen = sizeof u.c;
		n = recvmsg(sv[1], &m, 0);
		if (n >= (ssize_t)(13 * 4)) {
			struct cmsghdr *c = CMSG_FIRSTHDR(&m);
			g->nfds = words[10];
			g->nints = words[11];
			if (ahb_words) {
				ssize_t k;
				for (k = 0; k < n / 4; k++)
					printf("%s%08x", k % 8 ? " " : (k ? "\n  " : "  "), words[k]);
				printf("\n");
			}
			if (g->nints >= 2 && (size_t)n >= (13 + 2) * 4) {
				uint32_t k;
				g->magic = words[13];
				g->flags = words[14];
				for (k = 0; k < 20 && k < g->nints && 13 + k < (uint32_t)(n / 4); k++)
					g->ints[k] = words[13 + k];
			}
			if (c && c->cmsg_level == SOL_SOCKET && c->cmsg_type == SCM_RIGHTS) {
				int k, nf = (int)((c->cmsg_len - CMSG_LEN(0)) / sizeof(int)), *fds = (int *)CMSG_DATA(c);
				g->fd = nf > 0 ? fds[0] : -1;
				for (k = 1; k < nf; k++)
					close(fds[k]);
			}
		}
	}
	close(sv[0]);
	close(sv[1]);
	return g->fd >= 0 ? 0 : -1;
}

int main(int argc, char **argv)
{
	ahb_words = argc > 1 && !strcmp(argv[1], "--words");
	static const uint32_t sizes[][2] = {
		{ 1280, 720 }, { 1920, 1080 }, { 2400, 1080 }, { 1080, 2400 }, { 2712, 1220 }, { 1220, 2712 },
		{ 640, 448 }, { 512, 512 }, { 100, 100 }, { 1, 1 }, { 2049, 129 }, { 4096, 2160 },
	};
	/* android_sc's usage; with the vendor bit 0 (Qualcomm's GRALLOC_USAGE_PRIVATE_ALLOC_UBWC); the GPU's alone */
	static const struct {
		const char *name;
		uint64_t usage;
	} usages[] = {
		{ "android_sc", AHARDWAREBUFFER_USAGE_GPU_COLOR_OUTPUT | AHARDWAREBUFFER_USAGE_GPU_SAMPLED_IMAGE |
				AHARDWAREBUFFER_USAGE_COMPOSER_OVERLAY },
		{ "android_sc+vendor0", AHARDWAREBUFFER_USAGE_GPU_COLOR_OUTPUT | AHARDWAREBUFFER_USAGE_GPU_SAMPLED_IMAGE |
				AHARDWAREBUFFER_USAGE_COMPOSER_OVERLAY | AHARDWAREBUFFER_USAGE_VENDOR_0 },
		{ "gpu", AHARDWAREBUFFER_USAGE_GPU_COLOR_OUTPUT | AHARDWAREBUFFER_USAGE_GPU_SAMPLED_IMAGE },
	};
	unsigned u, i, bad = 0;
	for (u = 0; u < sizeof usages / sizeof usages[0]; u++)
		for (i = 0; i < sizeof sizes / sizeof sizes[0]; i++) {
			uint32_t w = sizes[i][0], h = sizes[i][1];
			AHardwareBuffer_Desc d;
			AHardwareBuffer *b = NULL;
			struct got g;
			uint32_t meta_pitch = align((w + 15) / 16, 64), meta_h = align((h + 3) / 4, 16);
			uint32_t meta_size = align(meta_pitch * meta_h, 4096);
			uint32_t pitch = align(w * 4, 256), color_h = align(h, 16);
			uint32_t total = align(meta_size + pitch * color_h, 4096);
			off_t size;
			const char *kind;
			memset(&d, 0, sizeof d);
			d.width = w;
			d.height = h;
			d.layers = 1;
			d.format = AHARDWAREBUFFER_FORMAT_R8G8B8A8_UNORM;
			d.usage = usages[u].usage;
			if (AHardwareBuffer_allocate(&d, &b) != 0) {
				printf("%s %ux%u: AHardwareBuffer_allocate refused\n", usages[u].name, w, h);
				continue;
			}
			AHardwareBuffer_describe(b, &d);
			if (handle_of(b, &g) != 0) {
				printf("%s %ux%u: the handle did not come through the socket\n", usages[u].name, w, h);
				AHardwareBuffer_release(b);
				bad++;
				continue;
			}
			size = lseek(g.fd, 0, SEEK_END);
			if (size == (off_t)d.stride * 4 * align(h, 32) || size == (off_t)align(d.stride * 4 * align(h, 32), 4096))
				kind = "linear (stride x align(h, 32))";
			else if (size == (off_t)align(d.stride * 4 * h, 4096))
				kind = "linear (stride x h)";
			else if (size == (off_t)total && d.stride * 4 == pitch)
				kind = "UBWC as the layout computes it";
			else {
				kind = "OTHER";
				bad++;
			}
			printf("%s %ux%u: stride %u px, %lld bytes, ints %x %x %x %x %x %x | %x %x %x %x: %s (UBWC layout: flags "
			       "%u, colour at %u pitch %u, %u bytes)\n",
			       usages[u].name, w, h, d.stride, (long long)size, g.ints[0], g.ints[1], g.ints[2], g.ints[3],
			       g.ints[4], g.ints[5], g.ints[8], g.ints[9], g.ints[10], g.ints[13], kind, meta_size, meta_size,
			       pitch, total);
			close(g.fd);
			AHardwareBuffer_release(b);
		}
	printf("ahbprobe: %u buffers of no layout it knows\n", bad);
	return bad ? 1 : 0;
}
