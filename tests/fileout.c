/* fileout.c - the files a ctil run printed on stdout, written (tests/isel/fileout.lisp; xspe_files_from_out in
 * tests/caches.cmake). ctil's run cache keeps no run that opens a file for writing, and keeps one that prints:
 * each line "#xspe-file NAME HEX" of IN is the file DIR/NAME, whose bytes HEX gives two hex digits each. NAME is a
 * file's name alone ("." and "..", and a name with '/', '\\' or ':', are refused). With REST, the other lines of
 * IN, as they are, go to the file REST: what the run printed besides.
 *   fileout IN DIR [REST]
 * SPDX-License-Identifier: GPL-3.0-or-later */
#include <stdio.h>
#include <string.h>

static const char mark[] = "#xspe-file ";

static int hexval(int c)
{
	if (c >= '0' && c <= '9')
		return c - '0';
	if (c >= 'a' && c <= 'f')
		return c - 'a' + 10;
	if (c >= 'A' && c <= 'F')
		return c - 'A' + 10;
	return -1;
}

/* the file NAME (read from IN up to the space) at DIR, its hex up to the end of the line; 0 or an error said */
static int record(FILE *in, const char *inpath, unsigned long line, const char *dir)
{
	char name[256], path[4096];
	size_t n = 0;
	int c, hi = -1;
	unsigned long bytes = 0;
	FILE *out;
	while ((c = getc(in)) != EOF && c != ' ' && c != '\n') {
		if (n + 1 >= sizeof name) {
			fprintf(stderr, "fileout: %s:%lu: a file name over %u bytes\n", inpath, line, (unsigned)sizeof name - 1);
			return 1;
		}
		name[n++] = (char)c;
	}
	name[n] = 0;
	if (c != ' ' || n == 0 || strchr(name, '/') || strchr(name, '\\') || strchr(name, ':') || !strcmp(name, ".") ||
	    !strcmp(name, "..")) {
		fprintf(stderr, "fileout: %s:%lu: \"%s\" is no file name alone, or no hex follows it\n", inpath, line, name);
		return 1;
	}
	if ((size_t)snprintf(path, sizeof path, "%s/%s", dir, name) >= sizeof path) {
		fprintf(stderr, "fileout: %s:%lu: %s/%s is over %u bytes\n", inpath, line, dir, name, (unsigned)sizeof path - 1);
		return 1;
	}
	out = fopen(path, "wb");
	if (!out) {
		fprintf(stderr, "fileout: %s:%lu: %s cannot be written\n", inpath, line, path);
		return 1;
	}
	while ((c = getc(in)) != EOF && c != '\n' && c != '\r') {
		int v = hexval(c);
		if (v < 0) {
			fprintf(stderr, "fileout: %s:%lu: %s: byte %lu: '%c' is no hex digit\n", inpath, line, name, bytes, c);
			fclose(out);
			return 1;
		}
		if (hi < 0)
			hi = v;
		else {
			putc(hi * 16 + v, out);
			hi = -1;
			bytes++;
		}
	}
	if (c == '\r')
		c = getc(in);
	if (hi >= 0 || (c != '\n' && c != EOF)) {
		fprintf(stderr, "fileout: %s:%lu: %s: an odd count of hex digits, or a stray '\\r'\n", inpath, line, name);
		fclose(out);
		return 1;
	}
	if (fclose(out) != 0) {
		fprintf(stderr, "fileout: %s:%lu: %s: writing failed\n", inpath, line, path);
		return 1;
	}
	return 0;
}

int main(int argc, char **argv)
{
	FILE *in, *rest = NULL;
	unsigned long line = 1;
	int c;
	if (argc != 3 && argc != 4) {
		fprintf(stderr, "usage: fileout IN DIR [REST] (%d arguments given)\n", argc - 1);
		return 2;
	}
	in = fopen(argv[1], "rb");
	if (!in) {
		fprintf(stderr, "fileout: %s cannot be read\n", argv[1]);
		return 1;
	}
	if (argc == 4 && !(rest = fopen(argv[3], "wb"))) {
		fprintf(stderr, "fileout: %s cannot be written\n", argv[3]);
		return 1;
	}
	for (;;) {
		/* at the start of a line: a record, or a line of the rest */
		size_t k = 0;
		while (k < sizeof mark - 1 && (c = getc(in)) == mark[k])
			k++;
		if (k == sizeof mark - 1) {
			if (record(in, argv[1], line, argv[2]))
				return 1;
			line++;
			continue;
		}
		if (k == 0 && c == EOF)
			break;
		if (rest)
			fwrite(mark, 1, k, rest);
		while (c != EOF) {
			if (rest)
				putc(c, rest);
			if (c == '\n')
				break;
			c = getc(in);
		}
		if (c == EOF)
			break;
		line++;
	}
	if (rest && fclose(rest) != 0) {
		fprintf(stderr, "fileout: %s: writing failed\n", argv[3]);
		return 1;
	}
	fclose(in);
	return 0;
}
