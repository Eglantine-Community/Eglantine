/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright 2026 the ScarletNX contributors
   plfont: the stand-ins of Horizon's shared fonts (pl:u, src/os/horizon/service/pl.lisp) as a C file of byte
   arrays, which the unix and win32 resolutes copy into the shared memory (host_pl_font_size, host_pl_font_copy).
   cmake/plfont.cmake runs it at build time on the font files it finds, which never go into git.
   Usage: plfont OUT.c JP.ttf SC.ttf TC.ttf KR.ttf EXT.cpp ("-" for a file that is not there)

   The fonts are those ScarletNX compiles in (cmake/shared_fonts.cmake, [SCARLETNX]): Noto Sans JP, SC, TC and KR,
   subset to each script's standard character set (SIL Open Font License 1.1), and yuzu's controller button glyphs,
   FontNintendoExtended, a C++ array in font_nintendo_extended.cpp (copyright 2019 yuzu Emulator Project,
   GPL-2.0-or-later) (docs/refs.md, [NXFONTS]). The six types take them in order: FontStandard the Japanese one,
   FontChineseSimplified and FontExtendedChineseSimplified the simplified Chinese one, FontChineseTraditional,
   FontKorean, FontNintendoExtended.

   The cmap of each font gets the console fonts' private-use characters, U+E000 to U+E1FF: ported from ScarletNX's
   src/nx/nn/pl_font.c at 6954af42 ([SCARLETNX]), ScarletNX's own code. Its note: the characters the console's shared
   fonts carry and the stand-ins do not are the console's icons. A game's font map (an FCPX in a bfarc) names the
   font it belongs to by the console font's file name and lists the private-use characters that font draws, U+E000
   to U+E1FF, and the SDK checks each one against the font engine's cmap
   (nn::fontll::ScalableFontEngine::CheckGlyphExist). A character with no cmap entry leaves the layout without a
   glyph, and the caller that draws it follows a null pointer. The engine has no fallback face to consult: it checks
   the one font the layout named. So every stand-in gets cmap entries for that block, each to its own space glyph:
   the character is in the font, the layout goes on, and the icon is blank instead of the game ending.
   The new entries are a new cmap table appended to the font: the table directory's cmap record, its checksum, and
   head's checkSumAdjustment are updated, and the font grows by that table. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define PUA_FIRST  0xE000u /* the console fonts' icon block, as their FCPX maps list it */
#define PUA_LAST   0xE1FFu
#define SPACE      0x20u   /* the glyph a character with no icon of its own draws as: nothing */
#define MAX_GLYPHS (1u << 20)
#define MAX_FONT   (64u << 20) /* a font file of 64 MiB at most */

typedef uint8_t u8;
typedef uint16_t u16;
typedef uint32_t u32;
typedef uint64_t u64;

static u16 ld_be16(const u8 *p) { return (u16)(p[0] << 8 | p[1]); }
static u32 ld_be32(const u8 *p) { return (u32)p[0] << 24 | (u32)p[1] << 16 | (u32)p[2] << 8 | p[3]; }
static void st_be16(u8 *p, u16 v) { p[0] = (u8)(v >> 8), p[1] = (u8)v; }
static void st_be32(u8 *p, u32 v) { p[0] = (u8)(v >> 24), p[1] = (u8)(v >> 16), p[2] = (u8)(v >> 8), p[3] = (u8)v; }

typedef struct {
	u32 code;
	u32 glyph;
} Glyph;

typedef struct {
	Glyph *at;
	size_t n, cap;
} Glyphs;

typedef struct {
	u64 offset, length;
	u64 record; /* the directory record's offset, for its offset, length and checksum */
} Table;

static int in_range(u64 size, u64 offset, u64 length) { return offset <= size && length <= size - offset; }

/* the table tag's record, if the directory has it */
static int find_table(const u8 *font, u64 size, const char *tag, Table *table)
{
	u64 i, count;
	if (!in_range(size, 0, 12))
		return 0;
	count = ld_be16(font + 4);
	if (!in_range(size, 12, count * 16))
		return 0;
	for (i = 0; i < count; i++) {
		const u8 *record = font + 12 + i * 16;
		if (memcmp(record, tag, 4))
			continue;
		table->record = 12 + i * 16;
		table->offset = ld_be32(record + 8);
		table->length = ld_be32(record + 12);
		return in_range(size, table->offset, table->length);
	}
	return 0;
}

static int glyph_add(Glyphs *g, u32 code, u32 glyph)
{
	if (g->n == g->cap) {
		size_t cap = g->cap ? g->cap * 2 : 256;
		Glyph *at;
		if (cap > MAX_GLYPHS)
			return 0;
		at = realloc(g->at, cap * sizeof *at);
		if (!at)
			return 0;
		g->at = at;
		g->cap = cap;
	}
	g->at[g->n].code = code;
	g->at[g->n].glyph = glyph;
	g->n++;
	return 1;
}

static int glyph_order(const void *a, const void *b)
{
	const Glyph *x = a;
	const Glyph *y = b;
	if (x->code != y->code)
		return x->code < y->code ? -1 : 1;
	return x->glyph < y->glyph ? -1 : x->glyph > y->glyph;
}

/* the last glyph of each code: the richer subtable, the format 12 (all of Unicode) one, comes after the format 4
   one */
static void glyph_dedupe(Glyphs *g)
{
	size_t i, n = 0;
	if (!g->n)
		return;
	qsort(g->at, g->n, sizeof *g->at, glyph_order);
	for (i = 1; i < g->n; i++)
		if (g->at[i].code != g->at[n].code)
			g->at[++n] = g->at[i];
	g->n = n + 1;
}

static u32 glyph_find(const Glyphs *g, u32 code, int *found)
{
	size_t lo = 0, hi = g->n;
	while (lo < hi) {
		size_t mid = lo + (hi - lo) / 2;
		if (g->at[mid].code < code)
			lo = mid + 1;
		else
			hi = mid;
	}
	*found = lo < g->n && g->at[lo].code == code;
	return *found ? g->at[lo].glyph : 0;
}

/* a format 4 subtable's code points and glyphs */
static int cmap4(const u8 *font, u64 size, u64 at, Glyphs *out)
{
	u64 seg, i, ends, starts, deltas, ranges;
	u16 length, count;
	if (!in_range(size, at, 14))
		return 0;
	length = ld_be16(font + at + 2);
	count = ld_be16(font + at + 6);
	if (length < 16 || !in_range(size, at, length) || count < 2 || (count & 1))
		return 0;
	seg = count / 2;
	if (16 + 8 * seg > length)
		return 0;
	ends = at + 14;
	starts = at + 16 + 2 * seg;
	deltas = at + 16 + 4 * seg;
	ranges = at + 16 + 6 * seg;
	for (i = 0; i < seg; i++) {
		u32 start = ld_be16(font + starts + 2 * i);
		u32 last = ld_be16(font + ends + 2 * i);
		u16 delta = ld_be16(font + deltas + 2 * i);
		u16 range = ld_be16(font + ranges + 2 * i);
		u32 code;
		if (start > last)
			continue;
		for (code = start;; code++) {
			u32 glyph;
			if (!range) {
				glyph = (code + delta) & 0xFFFF;
			} else {
				u64 cell = ranges + 2 * i + range + 2 * (u64)(code - start);
				glyph = in_range(size, cell, 2) ? ld_be16(font + cell) : 0;
				if (glyph)
					glyph = (glyph + delta) & 0xFFFF;
			}
			if (glyph && !glyph_add(out, code, glyph))
				return 0;
			if (code == last || code == 0xFFFF)
				break;
		}
	}
	return 1;
}

/* a format 12 subtable's code points and glyphs */
static int cmap12(const u8 *font, u64 size, u64 at, Glyphs *out)
{
	u64 i, groups;
	u32 length;
	if (!in_range(size, at, 16))
		return 0;
	length = ld_be32(font + at + 4);
	groups = ld_be32(font + at + 12);
	if (length < 16 || !in_range(size, at, length) || groups > (length - 16) / 12)
		return 0;
	for (i = 0; i < groups; i++) {
		const u8 *group = font + at + 16 + i * 12;
		u32 code = ld_be32(group), last = ld_be32(group + 4), glyph = ld_be32(group + 8);
		if (code > last || last > 0x10FFFF || last - code >= MAX_GLYPHS)
			return 0;
		for (; code <= last; code++) {
			if (glyph && !glyph_add(out, code, glyph))
				return 0;
			glyph++;
			if (code == last)
				break;
		}
	}
	return 1;
}

/* the font's Unicode code points, from every Unicode subtable its cmap has, most complete last */
static int font_read(const u8 *font, u64 size, Glyphs *out)
{
	Table cmap;
	u64 i, count;
	int any = 0;
	memset(out, 0, sizeof *out);
	if (!find_table(font, size, "cmap", &cmap) || !in_range(size, cmap.offset, 4))
		return 0;
	if (ld_be16(font + cmap.offset) != 0)
		return 0;
	count = ld_be16(font + cmap.offset + 2);
	if (!in_range(size, cmap.offset + 4, count * 8))
		return 0;
	for (i = 0; i < count; i++) {
		const u8 *record = font + cmap.offset + 4 + i * 8;
		u32 platform = ld_be16(record), encoding = ld_be16(record + 2), at = ld_be32(record + 4);
		u64 sub = cmap.offset + at;
		u16 format;
		if (!(platform == 0 || (platform == 3 && (encoding == 0 || encoding == 1 || encoding == 10))))
			continue;
		if (!in_range(size, sub, 2))
			continue;
		format = ld_be16(font + sub);
		if (format == 4 && cmap4(font, size, sub, out))
			any = 1;
		if (format == 12 && cmap12(font, size, sub, out))
			any = 1;
	}
	if (!any) {
		free(out->at);
		memset(out, 0, sizeof *out);
		return 0;
	}
	glyph_dedupe(out);
	return 1;
}

/* the console's icon block, added with the font's own space glyph where the font has no mapping already */
static int font_cover(Glyphs *g)
{
	unsigned char have[(PUA_LAST - PUA_FIRST + 8) / 8] = {0};
	u32 code, blank;
	size_t i;
	int found;
	blank = glyph_find(g, SPACE, &found);
	if (!found) {
		blank = 0;
		for (i = 0; i < g->n && !blank; i++)
			blank = g->at[i].glyph;
	}
	if (!blank)
		return 0; /* nothing to answer with: the font has no glyph at all */
	for (i = 0; i < g->n; i++) {
		if (g->at[i].code >= PUA_FIRST && g->at[i].code <= PUA_LAST)
			have[(g->at[i].code - PUA_FIRST) / 8] |= (unsigned char)(1u << ((g->at[i].code - PUA_FIRST) % 8));
	}
	for (code = PUA_FIRST; code <= PUA_LAST; code++)
		if (!(have[(code - PUA_FIRST) / 8] & (1u << ((code - PUA_FIRST) % 8))) && !glyph_add(g, code, blank))
			return 0;
	glyph_dedupe(g);
	return 1;
}

/* the runs of code points a format 4 subtable needs: contiguous codes with one glyph-to-code delta */
static size_t f4_runs(const Glyphs *g)
{
	size_t i, runs = 0;
	u32 last = 0;
	int have = 0;
	u16 delta = 0;
	for (i = 0; i < g->n; i++) {
		if (g->at[i].code > 0xFFFE || !g->at[i].glyph)
			continue;
		if (!have || g->at[i].code != last + 1 || (u16)(g->at[i].glyph - g->at[i].code) != delta) {
			runs++;
			delta = (u16)(g->at[i].glyph - g->at[i].code);
		}
		last = g->at[i].code;
		have = 1;
	}
	return runs;
}

static size_t f4_size(const Glyphs *g) { return 16 + 8 * (f4_runs(g) + 1); }

/* a format 4 subtable of the code points a BMP cmap can hold, then the 0xFFFF sentinel */
static size_t f4_write(u8 *p, const Glyphs *g)
{
	size_t i, run, runs = f4_runs(g), seg = runs + 1;
	u16 entry = 0, search;
	u32 last = 0;
	int have = 0;
	u16 delta = 0;
	memset(p, 0, f4_size(g));
	while ((1u << (entry + 1)) <= seg)
		entry++;
	search = (u16)(2 << entry);
	st_be16(p, 4);
	st_be16(p + 2, (u16)f4_size(g));
	st_be16(p + 6, (u16)(seg * 2));
	st_be16(p + 8, search);
	st_be16(p + 10, entry);
	st_be16(p + 12, (u16)(seg * 2 - search));
	run = 0;
	for (i = 0; i < g->n; i++) {
		if (g->at[i].code > 0xFFFE || !g->at[i].glyph)
			continue;
		if (!have || g->at[i].code != last + 1 || (u16)(g->at[i].glyph - g->at[i].code) != delta) {
			if (have)
				run++;
			delta = (u16)(g->at[i].glyph - g->at[i].code);
			st_be16(p + 16 + 2 * seg + 2 * run, (u16)g->at[i].code);
			st_be16(p + 16 + 4 * seg + 2 * run, delta);
		}
		st_be16(p + 14 + 2 * run, (u16)g->at[i].code);
		last = g->at[i].code;
		have = 1;
	}
	st_be16(p + 14 + 2 * runs, 0xFFFF);
	st_be16(p + 16 + 2 * seg + 2 * runs, 0xFFFF);
	st_be16(p + 16 + 4 * seg + 2 * runs, 1);
	return f4_size(g);
}

/* the groups of a format 12 subtable: contiguous codes with contiguous glyphs */
static size_t f12_groups(const Glyphs *g)
{
	size_t i, groups = 0;
	u32 last = 0, last_glyph = 0;
	for (i = 0; i < g->n; i++) {
		if (!g->at[i].glyph)
			continue;
		if (!groups || g->at[i].code != last + 1 || g->at[i].glyph != last_glyph + 1)
			groups++;
		last = g->at[i].code;
		last_glyph = g->at[i].glyph;
	}
	return groups;
}

static size_t f12_size(const Glyphs *g) { return 16 + 12 * f12_groups(g); }

static size_t f12_write(u8 *p, const Glyphs *g)
{
	size_t i, group = 0;
	u32 last = 0, last_glyph = 0;
	memset(p, 0, f12_size(g));
	st_be16(p, 12);
	st_be32(p + 4, (u32)f12_size(g));
	st_be32(p + 12, (u32)f12_groups(g));
	for (i = 0; i < g->n; i++) {
		if (!g->at[i].glyph)
			continue;
		if (!group || g->at[i].code != last + 1 || g->at[i].glyph != last_glyph + 1) {
			st_be32(p + 16 + 12 * group, g->at[i].code);
			st_be32(p + 20 + 12 * group, g->at[i].code);
			st_be32(p + 24 + 12 * group, g->at[i].glyph);
			group++;
		} else {
			st_be32(p + 20 + 12 * (group - 1), g->at[i].code);
		}
		last = g->at[i].code;
		last_glyph = g->at[i].glyph;
	}
	return f12_size(g);
}

static u32 checksum(const u8 *p, u64 size)
{
	u64 i;
	u32 sum = 0;
	for (i = 0; i + 4 <= size; i += 4)
		sum += ld_be32(p + i);
	if (i < size) {
		u8 tail[4] = {0, 0, 0, 0};
		memcpy(tail, p + i, (size_t)(size - i));
		sum += ld_be32(tail);
	}
	return sum;
}

/* font with the PUA entries in a new cmap, the old one left in place */
static int font_patch(const u8 *font, u64 size, const Glyphs *g, u8 **out, u64 *out_size)
{
	Table cmap, head;
	u8 *record;
	u64 f4 = 36, f12, new_size, at;
	size_t f4_len, f12_len, cmap_len;
	u8 *patched;
	if (!find_table(font, size, "cmap", &cmap) || !find_table(font, size, "head", &head) ||
	    !in_range(size, head.offset, 54))
		return 0;
	f4_len = f4_size(g);
	f12_len = f12_size(g);
	if (f4_len > 0xFFFF)
		return 0; /* a format 4 subtable's length is a 16-bit field */
	f12 = f4 + f4_len;
	cmap_len = f12 + f12_len;
	at = (size + 3) & ~(u64)3;
	if (at > SIZE_MAX - cmap_len)
		return 0;
	new_size = at + cmap_len;
	patched = calloc(1, (size_t)new_size);
	if (!patched)
		return 0;
	memcpy(patched, font, (size_t)size);
	record = patched + cmap.record;
	f4_write(patched + at + f4, g);
	f12_write(patched + at + f12, g);
	st_be16(patched + at, 0); /* the cmap table: version, four encoding records */
	st_be16(patched + at + 2, 4);
	st_be16(patched + at + 4, 0); /* platform 0 (Unicode), format 4 */
	st_be16(patched + at + 6, 3);
	st_be32(patched + at + 8, (u32)f4);
	st_be16(patched + at + 12, 0); /* platform 0, format 12 */
	st_be16(patched + at + 14, 4);
	st_be32(patched + at + 16, (u32)f12);
	st_be16(patched + at + 20, 3); /* platform 3 (Windows), format 4 */
	st_be16(patched + at + 22, 1);
	st_be32(patched + at + 24, (u32)f4);
	st_be16(patched + at + 28, 3); /* platform 3, format 12 */
	st_be16(patched + at + 30, 10);
	st_be32(patched + at + 32, (u32)f12);
	st_be32(record + 4, checksum(patched + at, cmap_len));
	st_be32(record + 8, (u32)at);
	st_be32(record + 12, (u32)cmap_len);
	st_be32(patched + head.offset + 8, 0);
	st_be32(patched + head.offset + 8, 0xB1B0AFBAu - checksum(patched, new_size));
	*out = patched;
	*out_size = new_size;
	return 1;
}

/* font with a cmap that also answers for U+E000 to U+E1FF, each to the font's space glyph: a malloc'd font, its
   size in *out, or NULL when font is not one this can read (the caller keeps font) */
static u8 *font_cover_pua(const u8 *font, u64 size, u64 *out)
{
	Glyphs glyphs;
	u8 *patched = NULL;
	u64 patched_size = 0;
	*out = 0;
	if (!font || !size || !font_read(font, size, &glyphs))
		return NULL;
	if (font_cover(&glyphs) && font_patch(font, size, &glyphs, &patched, &patched_size))
		*out = patched_size;
	free(glyphs.at);
	return patched;
}

/* ---- the files -------------------------------------------------------------------------------------------- */

static u8 *read_file(const char *path, u64 *size)
{
	FILE *f = fopen(path, "rb");
	u8 *d = NULL;
	long n;
	*size = 0;
	if (!f)
		return NULL;
	if (fseek(f, 0, SEEK_END) == 0 && (n = ftell(f)) > 0 && (unsigned long)n <= MAX_FONT &&
	    fseek(f, 0, SEEK_SET) == 0 && (d = malloc((size_t)n)) != NULL) {
		if (fread(d, 1, (size_t)n, f) == (size_t)n) {
			*size = (u64)n;
		} else {
			free(d);
			d = NULL;
		}
	}
	fclose(f);
	return d;
}

static int hex_digit(int c)
{
	if (c >= '0' && c <= '9')
		return c - '0';
	if (c >= 'a' && c <= 'f')
		return c - 'a' + 10;
	if (c >= 'A' && c <= 'F')
		return c - 'A' + 10;
	return -1;
}

/* yuzu's font_nintendo_extended.cpp: the bytes of its array, every 0xNN after the first "{{", in place.
   Returns their count */
static u64 cpp_array(u8 *d, u64 size)
{
	u64 i, n = 0;
	for (i = 0; i + 1 < size && !(d[i] == '{' && d[i + 1] == '{'); i++)
		;
	for (; i + 3 < size; i++) {
		int hi, lo;
		if (d[i] != '0' || (d[i + 1] != 'x' && d[i + 1] != 'X'))
			continue;
		hi = hex_digit(d[i + 2]);
		lo = hex_digit(d[i + 3]);
		if (hi < 0 || lo < 0 || (i + 4 < size && hex_digit(d[i + 4]) >= 0))
			continue;
		d[n++] = (u8)(hi << 4 | lo);
		i += 3;
	}
	return n;
}

/* the font as "\xNN" strings, 32 bytes a line: an array of size + 1 bytes, the last the string's NUL */
static int write_array(FILE *f, int which, const u8 *d, u64 size)
{
	u64 i;
	fprintf(f, "static const unsigned char font%d[%llu] =", which, (unsigned long long)size + 1);
	for (i = 0; i < size; i++) {
		if (i % 32 == 0)
			fputs(i ? "\"\n\t\"" : "\n\t\"", f);
		fprintf(f, "\\x%02x", d[i]);
	}
	fputs("\";\n", f);
	return !ferror(f);
}

int main(int argc, char **argv)
{
	/* the five files, and the file of each of the six types */
	static const char *const names[5] = {"Japanese", "simplified Chinese", "traditional Chinese", "Korean",
					     "FontNintendoExtended"};
	static const int file_of[6] = {0, 1, 1, 2, 3, 4};
	u64 sizes[5] = {0, 0, 0, 0, 0};
	FILE *f;
	int i, ok = 1;
	if (argc != 7) {
		fprintf(stderr, "usage: plfont OUT.c JP.ttf SC.ttf TC.ttf KR.ttf EXT.cpp (\"-\" for none)\n");
		return 1;
	}
	f = fopen(argv[1], "w");
	if (!f) {
		fprintf(stderr, "plfont: cannot write %s\n", argv[1]);
		return 1;
	}
	fputs("/* SPDX-License-Identifier: GPL-3.0-or-later\n"
	      "   The stand-ins of Horizon's shared fonts, written by tools/plfont (cmake/plfont.cmake) from Noto Sans JP, SC,\n"
	      "   TC and KR subsets (SIL Open Font License 1.1) and yuzu's font_nintendo_extended.cpp (GPL-2.0-or-later),\n"
	      "   each cmap given U+E000 to U+E1FF as ScarletNX's src/nx/nn/pl_font.c gives it (docs/refs.md, [NXFONTS]).\n"
	      "   Do not edit. */\n#include <stddef.h>\n#include <stdint.h>\n\n",
	      f);
	for (i = 0; i < 5 && ok; i++) {
		const char *path = argv[2 + i];
		u8 *d, *patched;
		u64 size, covered = 0;
		if (!strcmp(path, "-"))
			continue;
		d = read_file(path, &size);
		if (!d) {
			fprintf(stderr, "plfont: cannot read %s, the %s font\n", path, names[i]);
			ok = 0;
			break;
		}
		if (i == 4)
			size = cpp_array(d, size);
		if (size < 12) {
			fprintf(stderr, "plfont: %s holds no font\n", path);
			free(d);
			ok = 0;
			break;
		}
		patched = font_cover_pua(d, size, &covered);
		if (!patched)
			fprintf(stderr, "plfont: the cmap of %s could not be read: the %s font keeps its own\n", path,
				names[i]);
		ok = write_array(f, i, patched ? patched : d, patched ? covered : size);
		sizes[i] = patched ? covered : size;
		free(patched);
		free(d);
	}
	if (ok) {
		fputs("\n/* the font of each type (nn::pl::SharedFontType), NULL for none */\n"
		      "const unsigned char *const xspe_pl_font[6] = {",
		      f);
		for (i = 0; i < 6; i++)
			if (sizes[file_of[i]])
				fprintf(f, "%sfont%d", i ? ", " : "", file_of[i]);
			else
				fprintf(f, "%sNULL", i ? ", " : "");
		fputs("};\nconst uint32_t xspe_pl_font_size[6] = {", f);
		for (i = 0; i < 6; i++)
			fprintf(f, "%s%llu", i ? ", " : "", (unsigned long long)sizes[file_of[i]]);
		fputs("};\n", f);
	}
	if (fclose(f) != 0 || !ok) {
		fprintf(stderr, "plfont: %s not written\n", argv[1]);
		remove(argv[1]);
		return 1;
	}
	return 0;
}
