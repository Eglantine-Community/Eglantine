/* SPDX-License-Identifier: GPL-3.0-or-later */
/*
 * ar.c: the members of an archive (README.md, "The link"), which the link
 * takes as a set of xcc's objects.
 *
 * The format is the common one of ar(1) ([FBSD-AR5]; "/SYM64/" from memory
 * of GNU's, unverified): the magic "!<arch>\n", then for each member a head of 60 bytes (the name in 16, the date in 12,
 * the owner in 6, the group in 6, the mode in 8, the size in 10, in decimal,
 * then "`\n") and its bytes, to an even place. GNU's form ends a name with
 * '/', keeps the long names in the member "//" (a name "/N" is at N there)
 * and its symbol table in "/" or "/SYM64/"; BSD's form gives a long name as
 * "#1/N", its N bytes first in the member's bytes, and its symbol table in
 * "__.SYMDEF". The symbol tables are left out: the link reads each member's
 * definitions from its C.
 */
#include <stdlib.h>
#include <string.h>

#include "cc.h"

static char *
read_all(const char *path, size_t *n)
{
	FILE *fp = fopen(path, "rb");
	struct sbuf b = {0};
	int c;

	if (fp == NULL)
		return NULL;
	while ((c = getc(fp)) != EOF)
		sb_putc(&b, c);
	fclose(fp);
	*n = b.n;
	sb_putc(&b, 0);
	return b.p;
}

int
cc_ar_is(const char *path)
{
	FILE *fp = fopen(path, "rb");
	char m[8];
	int is;

	if (fp == NULL)
		return 0;
	is = fread(m, 1, 8, fp) == 8 && memcmp(m, "!<arch>\n", 8) == 0;
	fclose(fp);
	return is;
}

int
cc_ar_read(const char *path, struct cc_member **out, uint32_t *nout, struct sbuf *err)
{
	size_t n, at = 8, size;
	char *p = read_all(path, &n);
	const char *names = NULL;
	size_t nnames = 0;
	uint32_t cap = 0;

	*out = NULL;
	*nout = 0;
	if (p == NULL) {
		sb_printf(err, "xcc: cannot read %s", path);
		return 0;
	}
	if (n < 8 || memcmp(p, "!<arch>\n", 8) != 0) {
		sb_printf(err, "xcc: %s is not an archive: no \"!<arch>\" at its start", path);
		return 0;
	}
	while (at + 60 <= n) {
		const char *h = p + at, *data;
		char name[512], num[11];
		size_t k, len;

		if (h[58] != '`' || h[59] != '\n') {
			sb_printf(err, "xcc: %s: the head of a member at byte %lu is not an archive's", path,
			    (unsigned long)at);
			return 0;
		}
		memcpy(num, h + 48, 10);
		num[10] = 0;
		size = strtoul(num, NULL, 10);
		data = h + 60;
		if (at + 60 + size > n) {
			sb_printf(err, "xcc: %s: a member at byte %lu goes past the end", path, (unsigned long)at);
			return 0;
		}
		at += 60 + size + (size & 1);
		for (len = 16; len > 0 && h[len - 1] == ' '; len--)
			;
		if ((len == 1 && h[0] == '/') || (len == 7 && memcmp(h, "/SYM64/", 7) == 0) ||
		    (len >= 9 && memcmp(h, "__.SYMDEF", 9) == 0))
			continue;
		if (len == 2 && h[0] == '/' && h[1] == '/') {
			names = data;
			nnames = size;
			continue;
		}
		if (len > 1 && h[0] == '/' && h[1] >= '0' && h[1] <= '9') {
			size_t off = strtoul(h + 1, NULL, 10);

			if (names == NULL || off >= nnames) {
				sb_printf(err, "xcc: %s: a member's long name is past the table of names", path);
				return 0;
			}
			for (k = 0; off + k < nnames && names[off + k] != '/' && names[off + k] != '\n' &&
			    k + 1 < sizeof name; k++)
				name[k] = names[off + k];
			name[k] = 0;
		} else if (len > 3 && memcmp(h, "#1/", 3) == 0) {
			size_t nl = strtoul(h + 3, NULL, 10);

			if (nl > size || nl + 1 > sizeof name) {
				sb_printf(err, "xcc: %s: a member's long name is past its bytes", path);
				return 0;
			}
			memcpy(name, data, nl);
			name[nl] = 0;
			data += nl;
			size -= nl;
		} else {
			if (len > 0 && h[len - 1] == '/')
				len--;
			memcpy(name, h, len);
			name[len] = 0;
		}
		if (*nout == cap) {
			cap = newcap(cap, *nout + 1);
			*out = xrealloc(*out, cap * sizeof **out);
		}
		{
			struct sbuf full = {0};
			char *text = xmalloc(size + 1);

			memcpy(text, data, size);
			text[size] = 0;
			sb_printf(&full, "%s(%s)", path, name);
			(*out)[*nout].name = (char *)sb_str(&full);
			(*out)[*nout].text = text;
			(*out)[*nout].size = size;
			(*nout)++;
		}
	}
	free(p);
	return 1;
}
