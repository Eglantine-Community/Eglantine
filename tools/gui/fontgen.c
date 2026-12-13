/* SPDX-License-Identifier: GPL-3.0-or-later
   fontgen: tools/gui/font.h, the stand-in of the BIOS's 8x8 font, from X11's misc-fixed fonts in PCF ([XMISCFIXED],
   font-misc-misc 1.1.3, public domain: "Public domain font. Share and enjoy."). Run by hand (`make fonts`), not
   by a build: font.h is committed, and fontgen is how it was made:

     ./fontgen small 5x8-ISO8859-1.pcf > font.h

   (the .pcf.gz file decompressed). The bold 7x13B and the regular 6x13 went with the old window (gui.c).

   The PCF layout *(unverified: from memory of X.Org's libXfont, src/bitmap/pcfread.c; no copy of its source was
   at hand)*: a table of contents, then the accelerators (the font's ascent and descent), the metrics, the bitmaps
   and the encodings of each glyph. The letters it gives read as the fonts' letters in the GUI's pictures, which
   is the check. Only the printable ASCII characters, 32 to 126, are taken, each in a cell of the font's width,
   a byte a row. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define PCF_ACCELERATORS     (1 << 1)
#define PCF_METRICS          (1 << 2)
#define PCF_BITMAPS          (1 << 3)
#define PCF_BDF_ENCODINGS    (1 << 5)
#define PCF_BDF_ACCELERATORS (1 << 8)
#define PCF_COMPRESSED       0x100
#define PCF_BYTE_MSB         (1 << 2)
#define PCF_BIT_MSB          (1 << 3)

typedef struct {
	unsigned char *b;
	size_t n;
} File;

typedef struct {
	int lsb, rsb, width, ascent, descent;
} Metric;

static uint32_t u32(const unsigned char *p, int be)
{
	return be ? (uint32_t)p[0] << 24 | (uint32_t)p[1] << 16 | (uint32_t)p[2] << 8 | p[3]
		  : (uint32_t)p[3] << 24 | (uint32_t)p[2] << 16 | (uint32_t)p[1] << 8 | p[0];
}

static int16_t i16(const unsigned char *p, int be) { return (int16_t)(be ? p[0] << 8 | p[1] : p[1] << 8 | p[0]); }

static File load(const char *path)
{
	File f = {0};
	FILE *fp = fopen(path, "rb");
	if (!fp) {
		perror(path);
		exit(1);
	}
	fseek(fp, 0, SEEK_END);
	f.n = (size_t)ftell(fp);
	fseek(fp, 0, SEEK_SET);
	f.b = malloc(f.n);
	if (!f.b || fread(f.b, 1, f.n, fp) != f.n) {
		perror(path);
		exit(1);
	}
	fclose(fp);
	if (f.n < 8 || memcmp(f.b, "\1fcp", 4)) {
		fprintf(stderr, "%s: not a PCF file (decompress it first)\n", path);
		exit(1);
	}
	return f;
}

/* the table of TYPE: its start (after its format word) and its format */
static const unsigned char *table(File *f, uint32_t type, uint32_t *format)
{
	uint32_t n = u32(f->b + 4, 0);
	for (uint32_t i = 0; i < n; i++) {
		const unsigned char *e = f->b + 8 + 16 * i;
		if (u32(e, 0) == type) {
			const unsigned char *t = f->b + u32(e + 12, 0);
			*format = u32(t, 0);
			return t + 4;
		}
	}
	return NULL;
}

static unsigned char flip(unsigned char x)
{
	unsigned char r = 0;
	for (int i = 0; i < 8; i++)
		if (x & 1 << i)
			r |= (unsigned char)(0x80 >> i);
	return r;
}

static void emit(const char *name, const char *lower, const char *path)
{
	File f = load(path);
	uint32_t fa, fm, fb, fe;
	const unsigned char *acc = table(&f, PCF_BDF_ACCELERATORS, &fa);
	if (!acc)
		acc = table(&f, PCF_ACCELERATORS, &fa);
	const unsigned char *met = table(&f, PCF_METRICS, &fm);
	const unsigned char *bit = table(&f, PCF_BITMAPS, &fb);
	const unsigned char *enc = table(&f, PCF_BDF_ENCODINGS, &fe);
	if (!acc || !met || !bit || !enc) {
		fprintf(stderr, "%s: a table is missing\n", path);
		exit(1);
	}
	int abe = !!(fa & PCF_BYTE_MSB);
	int ascent = (int)u32(acc + 8, abe), descent = (int)u32(acc + 12, abe);
	int mbe = !!(fm & PCF_BYTE_MSB);
	int nmet;
	Metric *ms;
	if (fm & PCF_COMPRESSED) {
		nmet = i16(met, mbe);
		ms = calloc((size_t)nmet, sizeof *ms);
		for (int i = 0; i < nmet; i++) {
			const unsigned char *p = met + 2 + 5 * i;
			ms[i] = (Metric){p[0] - 0x80, p[1] - 0x80, p[2] - 0x80, p[3] - 0x80, p[4] - 0x80};
		}
	} else {
		nmet = (int)u32(met, mbe);
		ms = calloc((size_t)nmet, sizeof *ms);
		for (int i = 0; i < nmet; i++) {
			const unsigned char *p = met + 4 + 12 * i;
			ms[i] = (Metric){i16(p, mbe), i16(p + 2, mbe), i16(p + 4, mbe), i16(p + 6, mbe), i16(p + 8, mbe)};
		}
	}
	int bbe = !!(fb & PCF_BYTE_MSB), bmsb = !!(fb & PCF_BIT_MSB);
	int pad = 1 << (fb & 3), unit = 1 << (fb >> 4 & 3);
	uint32_t nglyph = u32(bit, bbe);
	const unsigned char *offs = bit + 4;
	const unsigned char *data = offs + 4 * nglyph + 16;
	int ebe = !!(fe & PCF_BYTE_MSB);
	int min2 = i16(enc, ebe), max2 = i16(enc + 2, ebe), minb1 = i16(enc + 4, ebe);
	const unsigned char *idx = enc + 10;
	int cw = ms[0].width;
	int h = ascent + descent;
	if (cw > 8) {
		fprintf(stderr, "%s: a cell of %d dots is wider than a byte\n", path, cw);
		exit(1);
	}
	printf("#define FONT_%s_W %d\n#define FONT_%s_H %d\n#define FONT_%s_ASCENT %d\n", name, cw, name, h, name,
	       ascent);
	printf("static const unsigned char font_%s[95][%d] = {\n", lower, h);
	for (int c = 32; c < 127; c++) {
		unsigned char rows[64] = {0};
		int gi = c >= min2 && c <= max2 && minb1 == 0 ? (uint16_t)i16(idx + 2 * (c - min2), ebe) : 0xFFFF;
		if (gi != 0xFFFF && gi < nmet) {
			Metric m = ms[gi];
			int gw = m.rsb - m.lsb, gh = m.ascent + m.descent;
			int stride = ((gw + 7) / 8 + pad - 1) / pad * pad;
			unsigned char *g = malloc((size_t)(stride * gh + 8));
			memcpy(g, data + u32(offs + 4 * gi, bbe), (size_t)(stride * gh));
			/* to the most significant bit and byte first, as libXfont's BitOrderInvert and swaps do */
			if (!bmsb)
				for (int k = 0; k < stride * gh; k++)
					g[k] = flip(g[k]);
			if (bbe != bmsb && unit > 1)
				for (int k = 0; k + unit <= stride * gh; k += unit)
					for (int a = 0, b = unit - 1; a < b; a++, b--) {
						unsigned char t = g[k + a];
						g[k + a] = g[k + b];
						g[k + b] = t;
					}
			for (int y = 0; y < gh; y++) {
				int cy = ascent - m.ascent + y;
				if (cy < 0 || cy >= h)
					continue;
				for (int x = 0; x < gw; x++) {
					int cx = m.lsb + x;
					if (cx < 0 || cx >= 8)
						continue;
					if (g[y * stride + x / 8] & 0x80 >> (x % 8))
						rows[cy] |= (unsigned char)(0x80 >> cx);
				}
			}
			free(g);
		}
		printf("\t{");
		for (int y = 0; y < h; y++)
			printf("0x%02x%s", rows[y], y + 1 < h ? "," : "");
		printf("}, /* %c */\n", c == '\\' ? '/' : c);
	}
	printf("};\n");
	free(ms);
	free(f.b);
}

int main(int argc, char **argv)
{
	if (argc < 3 || argc % 2 == 0) {
		fprintf(stderr, "usage: fontgen NAME FILE.pcf [NAME FILE.pcf]...\n");
		return 1;
	}
	printf("/* font.h - the stand-in of the VGA BIOS's 8x8 font in xmb's pictures made away from DOS (bfont.c, draw.c),\n"
	       "   made by tools/gui/fontgen.c (do not edit) from X11's misc-fixed 5x8 font, font-misc-misc 1.1.3 ([XMISCFIXED],\n"
	       "   public domain), ISO8859-1, the characters 32 to 126. A row is a byte, its most significant bit the left dot. */\n");
	for (int i = 1; i + 1 < argc; i += 2) {
		char up[32];
		size_t k = 0;
		for (; argv[i][k] && k < sizeof up - 1; k++)
			up[k] = (char)(argv[i][k] >= 'a' && argv[i][k] <= 'z' ? argv[i][k] - 32 : argv[i][k]);
		up[k] = 0;
		emit(up, argv[i], argv[i + 1]);
	}
	return 0;
}
