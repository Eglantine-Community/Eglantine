/* SPDX-License-Identifier: GPL-3.0-or-later */
/*
 * cc: the command line.
 *
 *   xcc [-t TARGET] --tree FILE.c    the tree, a node a line, no handles
 *   xcc [-t TARGET] [--base ADDRESS] --bitcode FILE.c...
 *                                   the bitcode, a word a line, then the data
 *   xcc [-t TARGET] [--base ADDRESS] --lisp [-o OUT] FILE.c...
 *                                   the same words as a Lisp file for the
 *                                   tests of src/isa/cbc; with --image BIN
 *                                   the words go to BIN, which the Lisp file
 *                                   names
 *                                   --frame with either: each object in the
 *                                   frame, none in a register
 *                                   -k with either: every function and object
 *                                   it refuses, and the names no file defines;
 *                                   no words
 *   xcc --targets                    the targets it knows
 *   xcc [-t TARGET] -c|-E [-o OUT] FILE.c...
 *                                   a cc's command line: each file's C after
 *                                   the preprocessor, an object of xcc, which
 *                                   the outputs above read as the file
 *                                   (README.md, "The cc command line")
 *
 * Several files are one program: a name with external linkage in one stands
 * for its definition in another. -D NAME[=VALUE], -U NAME and -I DIR as a C
 * compiler takes them.
 */
/* fork, execv, waitpid for the link (cbcaot): xcc is C99. Not on FreeBSD,
 * whose default environment has them, as tools/btil/src/worker.c says */
#if !defined(__FreeBSD__)
#define _POSIX_C_SOURCE 200809L
#endif
#include <stdlib.h>
#include <string.h>
#if !defined(_WIN32) && !defined(__DJGPP__)
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>
#endif

#include "cc.h"

static const char *const kind_name[CA_NKIND] = {
	"num", "fnum", "charlit", "str", "id", "call", "index", "member",
	"arrow", "postinc", "postdec", "preinc", "predec", "addr", "deref",
	"plus", "neg", "bnot", "lnot", "sizeof-e", "sizeof-t", "cast", "bin",
	"land", "lor", "cond", "assign", "comma", "compound", "init",
	"block", "expr", "if", "while", "do", "for", "return", "break",
	"continue", "goto", "label", "switch", "case", "default", "decl",
	"empty", "func", "gdecl", "typedef", "desig"
};

/* which of a, b, c, d are nodes: one bit each; lists apart */
static unsigned
children(int k)
{
	switch (k) {
	case CA_INDEX: case CA_BIN: case CA_LAND: case CA_LOR: case CA_ASSIGN:
	case CA_COMMA: case CA_WHILE: case CA_DO: case CA_SWITCH:
		return 3;
	case CA_COND: case CA_IF:
		return 7;
	case CA_FOR:
		return 15;
	case CA_NUM: case CA_FNUM: case CA_CHARLIT: case CA_STR: case CA_ID:
	case CA_SIZEOF_T: case CA_BREAK: case CA_CONTINUE: case CA_GOTO:
	case CA_EMPTY: case CA_TYPEDEF: case CA_INIT: case CA_BLOCK:
		return 0;
	}
	return 1;
}

static void
op_text(struct sbuf *b, int64_t op)
{
	static const char *const two[] = {"<<", ">>", "<=", ">=", "==", "!="};

	if (op >= CO_SHL && op <= CO_NE)
		sb_printf(b, " %s", two[op - CO_SHL]);
	else if (op > 32 && op < 127)
		sb_printf(b, " %c", (int)op);
	else if (op)
		sb_printf(b, " op%lld", (long long)op);
}

static void
tree(const struct cf_unit *u, struct sbuf *b, uint32_t n, int depth)
{
	const struct cf_ast *A = &u->A;
	int k = A->kind[n];
	unsigned ch = children(k), i;
	const uint32_t *f[4];

	f[0] = A->a, f[1] = A->b, f[2] = A->c, f[3] = A->d;
	sb_printf(b, "%*s%s", depth * 2, "", kind_name[k]);
	switch (k) {
	case CA_NUM: case CA_CHARLIT: case CA_CASE:
		sb_printf(b, " %lld", (long long)A->iv[n]);
		break;
	case CA_FNUM:
		sb_printf(b, " %a", A->fv[n]);
		break;
	case CA_ID: case CA_DECL: case CA_GDECL: case CA_FUNC: case CA_TYPEDEF:
		sb_printf(b, " %s", sym_str(u->S.name[A->iv[n]]));
		break;
	case CA_GOTO: case CA_LABEL:
		sb_printf(b, " %s", sym_str((uint32_t)A->iv[n]));
		break;
	case CA_MEMBER: case CA_ARROW:
		sb_printf(b, " %s", sym_str(CT.fname[A->iv[n]]));
		break;
	case CA_BIN: case CA_ASSIGN:
		op_text(b, A->iv[n]);
		break;
	case CA_CAST:
		if (A->iv[n])
			sb_puts(b, " implicit");
		break;
	}
	if (k < CA_BLOCK || k == CA_FUNC || k == CA_DECL || k == CA_GDECL ||
	    k == CA_TYPEDEF) {
		uint32_t ty = k < CA_BLOCK || k == CA_FUNC ? A->ty[n] :
		    u->S.ty[A->iv[n]];

		if (ty) {
			sb_puts(b, " : ");
			ct_str(b, ty, "");
		}
	}
	sb_putc(b, '\n');
	for (i = 0; i < 4; i++)
		if (ch & (1u << i)) {
			if (f[i][n])
				tree(u, b, f[i][n], depth + 1);
			else if (ch >> (i + 1))
				sb_printf(b, "%*s-\n", depth * 2 + 2, "");
		}
	if (k == CA_CALL)
		for (i = 0; i < A->c[n]; i++)
			tree(u, b, A->lst[A->b[n] + i], depth + 1);
	if (k == CA_INIT || k == CA_BLOCK)
		for (i = 0; i < A->b[n]; i++)
			tree(u, b, A->lst[A->a[n] + i], depth + 1);
}

static char *
slurp(const char *path)
{
	FILE *fp = fopen(path, "rb");
	struct sbuf b = {0};
	int c;

	if (fp == NULL)
		return NULL;
	while ((c = getc(fp)) != EOF)
		sb_putc(&b, c);
	fclose(fp);
	return (char *)sb_str(&b);
}

/* a C name as a Lisp constant's: +cc-NAME+ */
static void
lisp_name(struct sbuf *b, const char *s)
{
	sb_puts(b, "+cc-");
	for (; *s; s++)
		sb_putc(b, *s == '_' ? '-' : *s);
	sb_putc(b, '+');
}

/* --frame: each object in the frame, none in a register */
static int frame_only;

/* -k: every refusal, no words */
static int keep_going;

/* --image FILE: the words in FILE, 8 bytes each, little-endian; the Lisp
 * file then names FILE instead of holding them */
static const char *image_file;

/* --exe FILE: a program for src/sys/cbc's kit: fourteen words (the magic,
 * the base, the entry __xcc_start, the number of words, the flags, the TLS
 * block's size, the address and size of its initial values, the bytes after
 * the words that start as zeros, the host table's address and its number of
 * entries, the number of code words, the place in the file of the symbol
 * table and its number of entries), then the words, then the symbol table,
 * which is not loaded: for each name that is not static, and each static
 * function, its value, its flags (bit 0 a function, bit 1 a static one), its
 * length, its signature's length (a
 * function's in the host table's letters, 0 for none), then its bytes and
 * the signature's, each to a multiple of 8. With --native and no
 * __xcc_start the entry is 0: an image the host enters through its
 * functions (an ahead-of-time object's thunks).
 * Flags bit 0 (--native): the native memory mode of an ahead-of-time image,
 * C's own, not the bitcode's (mod 2^32), which the machine refuses it for;
 * 0 unless asked. Bit 1, with it: the data starts on the 4096-byte page after
 * the code's last word, zeros between (an ahead-of-time runtime makes the
 * code's pages executable) */
static const char *exe_file;
static int native_memory;
/* the link (README.md, "The link"): an image in the native memory mode, of
 * the program and xcc's library, with no call of the host */
static int link_mode;
static const char *link_out;
#define EXE_MAGIC 0x3430455845434243ull	/* "CBCEXE04", little-endian */
#define EXE_HEAD 14
#define EXE_NATIVE_MEMORY 1u
#define EXE_CODE_PAGE 2u	/* the data starts on the page after the code's last, zeros between */

static int
write_exe(const struct cc_image *img)
{
	uint64_t head[EXE_HEAD] = {EXE_MAGIC, img->base, 0, img->nword,
	    native_memory || link_mode ? EXE_NATIVE_MEMORY | EXE_CODE_PAGE : 0, img->tls_size, img->tls_init,
	    img->tls_init_size, img->bss, img->hosts, img->nhosts, img->ncode,
	    8ull * EXE_HEAD + 8ull * img->nword, img->nsym};
	FILE *fp;
	uint32_t i;
	int k, ok;

	for (i = 0; i < img->nsym; i++)
		if (img->sym[i].func && strcmp(img->sym[i].name, "__xcc_start") == 0)
			head[2] = img->sym[i].addr;
	if (head[2] == 0 && link_mode) {
		fprintf(stderr, "xcc: the link needs the start __xcc_start (tools/xcc/libc/start.c), which -nostdlib "
		    "leaves out: give it among the files\n");
		return 0;
	}
	if (head[2] == 0 && !native_memory) {
		fprintf(stderr, "xcc: --exe needs the start __xcc_start (tools/xcc/libc/start.c) among the files, or "
		    "--native for an image the host enters through its functions\n");
		return 0;
	}
	fp = fopen(exe_file, "wb");
	ok = fp != NULL;
	for (i = 0; ok && i < EXE_HEAD; i++)
		for (k = 0; ok && k < 8; k++)
			ok = putc((int)(head[i] >> (8 * k) & 0xFF), fp) != EOF;
	for (i = 0; ok && i < img->nword; i++)
		for (k = 0; ok && k < 8; k++)
			ok = putc((int)(img->word[i] >> (8 * k) & 0xFF), fp) != EOF;
	for (i = 0; ok && i < img->nsym; i++) {
		uint64_t w[4] = {img->sym[i].addr, (img->sym[i].func ? 1u : 0u) | (img->sym[i].local ? 2u : 0u),
		    strlen(img->sym[i].name), strlen(img->sym[i].sig)};
		size_t j;

		for (j = 0; ok && j < 32; j++)
			ok = putc((int)(w[j / 8] >> (8 * (j % 8)) & 0xFF), fp) != EOF;
		for (j = 0; ok && j < (w[2] + 7) / 8 * 8; j++)
			ok = putc(j < w[2] ? (unsigned char)img->sym[i].name[j] : 0, fp) != EOF;
		for (j = 0; ok && j < (w[3] + 7) / 8 * 8; j++)
			ok = putc(j < w[3] ? (unsigned char)img->sym[i].sig[j] : 0, fp) != EOF;
	}
	if (fp == NULL || fclose(fp) == EOF || !ok) {
		fprintf(stderr, "xcc: cannot write %s\n", exe_file);
		return 0;
	}
	return 1;
}

static int
write_image(const struct cc_image *img)
{
	FILE *fp = fopen(image_file, "wb");
	uint32_t i;
	int k, ok = fp != NULL;

	for (i = 0; ok && i < img->nword; i++)
		for (k = 0; ok && k < 8; k++)
			ok = putc((int)(img->word[i] >> (8 * k) & 0xFF), fp) != EOF;
	if (fp == NULL || fclose(fp) == EOF || !ok) {
		fprintf(stderr, "xcc: cannot write %s\n", image_file);
		return 0;
	}
	return 1;
}

static int
code(struct cf_unit **u, uint32_t nu, const struct cc_target *tg, uint64_t base,
    int lisp, const char *to)
{
	const char *file = strrchr(u[0]->path, '/') ? strrchr(u[0]->path, '/') + 1 :
	    u[0]->path;
	struct cc_image img;
	struct sbuf out = {0}, err = {0};
	uint32_t i;

	i = (uint32_t)cc_lower(u, nu, tg, base, &img, lisp || exe_file ? NULL : &out, &err,
	    (frame_only ? 0 : CC_LOWER_REGS) | (keep_going ? CC_LOWER_KEEP_GOING : 0) |
	    (native_memory ? CC_LOWER_HOST : 0));
	if (keep_going || !i) {
		fprintf(stderr, "%s\n", sb_str(&err));
		return !i;
	}
	/* the notes of a lowering that went through (an always_inline call left a call) */
	if (err.n)
		fprintf(stderr, "%s\n", sb_str(&err));
	if (exe_file)
		return write_exe(&img) ? 0 : 1;
	if (lisp && image_file) {
		const char *c;

		if (!write_image(&img))
			return 1;
		/* the path as bytes stored by a macro: no string at run time */
		sb_printf(&out, ";;;; made by xcc --lisp --image from %s: do not edit\n"
		    "(in-package :isa.cbc)\n(defconstant +cc-base+ #x%llX)\n"
		    "(defconstant +cc-words+ %u)\n"
		    "(defmacro cc-store-image-path (at)\n"
		    "  \"the image file's path stored at AT, its bytes -> its length\"\n"
		    "  `(progn\n", file, (unsigned long long)base, img.nword);
		for (c = image_file; *c; c++)
			sb_printf(&out, "     (cbc-store 8 (+ ,at %d) %d)\n", (int)(c - image_file),
			    (unsigned char)*c);
		sb_printf(&out, "     %d))\n", (int)strlen(image_file));
	} else if (lisp) {
		sb_printf(&out, ";;;; made by xcc --lisp from %s: do not edit\n"
		    "(in-package :isa.cbc)\n(defconstant +cc-base+ #x%llX)\n"
		    "(defconstant +cc-words+ %u)\n(defparameter *cc-image*\n"
		    "  (coerce (cbc-assemble\n           '(", file,
		    (unsigned long long)base, img.nword);
		for (i = 0; i < img.nword; i++)
			sb_printf(&out, "%s#x%016llX", i == 0 ? "" : i % 4 ? " " :
			    "\n             ", (unsigned long long)img.word[i]);
		sb_printf(&out, ")\n           +cc-base+)\n          'vector))\n"
		    "(declaim (type (simple-array (unsigned-byte 64) (%u)) *cc-image*))\n",
		    img.nword);
	}
	if (lisp) {
		for (i = 0; i < img.nsym; i++) {
			/* two units may each have a static function of one name */
			if (img.sym[i].local)
				continue;
			sb_puts(&out, "(defconstant ");
			lisp_name(&out, img.sym[i].name);
			sb_printf(&out, " #x%llX)\n", (unsigned long long)img.sym[i].addr);
		}
	} else {
		for (i = img.ncode; i < img.nword; i++)
			sb_printf(&out, "%08llx %016llx  data\n", (unsigned long long)
			    (base + 8ull * i), (unsigned long long)img.word[i]);
		for (i = 0; i < img.nsym; i++)
			sb_printf(&out, "%s %s %08llx\n", img.sym[i].local ? "static function" :
			    img.sym[i].func ? "function" : "object", img.sym[i].name,
			    (unsigned long long)img.sym[i].addr);
		if (img.tls_size)
			sb_printf(&out, "thread-local block %u bytes, aligned to %u, its first %u "
			    "from %08llx\n", img.tls_size, img.tls_align, img.tls_init_size,
			    (unsigned long long)img.tls_init);
		if (img.bss)
			sb_printf(&out, "zeroed %llu bytes after the words, from %08llx\n",
			    (unsigned long long)img.bss, (unsigned long long)(base + 8ull * img.nword));
		for (i = 0; i < img.nhosts; i++)
			sb_printf(&out, "host %u %s %s, entry at %08llx\n", i, img.host_name[i], img.host_sig[i],
			    (unsigned long long)(img.hosts + 24ull * i));
	}
	if (to == NULL) {
		fputs(sb_str(&out), stdout);
	} else {
		FILE *fp = fopen(to, "wb");

		if (fp == NULL || fputs(sb_str(&out), fp) == EOF || fclose(fp) == EOF) {
			fprintf(stderr, "xcc: cannot write %s\n", to);
			return 1;
		}
	}
	return 0;
}

/* ---- the cc command line (README.md, "The cc command line") ---- */

#define CC_DOC "(tools/xcc/README.md, \"The cc command line\")"

/* -c: each file to an object; -E: each file's preprocessed C to stdout or -o */
static int want_c, want_e;
/* -MD or -MMD: the dependencies in a file; -MF the file; -MT the targets */
static int want_deps;
static const char *dep_file;
static struct sbuf dep_targets;
/* -o, as given */
static const char *to_given;

/* An object of xcc -c (and the text of -E) is the unit's C after the
 * preprocessor, which the link reads again: this line first, then the
 * target, and "native" for --native */
#define OBJ_HEAD "#pragma xcc object 1 "

/* the flags of a C compiler that xcc does not take yet, in the order they are
 * tried (a longer one before its start): prefix 1 for every flag that starts
 * with it */
static const struct {
	const char *flag;
	int prefix;
	const char *why;
} cc_refused[] = {
	{"-g", 1, "debug information: xcc writes no DWARF yet"},
	{"-S", 0, "assembly text: xcc makes C bitcode, and writes no assembly"},
	{"-M", 0, "the dependencies alone: xcc has -MD and -MMD, with -c or -E"},
	{"-MM", 0, "the dependencies alone: xcc has -MD and -MMD, with -c or -E"},
	{"-MP", 0, "a phony target for each header: not there yet"},
	{"-MQ", 0, "a quoted target: not there yet (-MT is there)"},
	{"-Wl,", 1, "an option of the linker: xspe has no linker yet"},
	{"-Wa,", 1, "an option of the assembler: xspe has no assembler yet"},
	{"-Wp,", 1, "an option of the preprocessor by this path: not there yet (-D, -U and -I are)"},
	{"-Werror=", 1, "warnings: xcc does not know this warning name"},
	{"-Wno-error=", 1, "warnings: xcc does not know this warning name"},
	{"-W", 1, "warnings: xcc does not know this warning flag"},
	{"-pedantic", 1, "warnings: xcc does not take -pedantic"},
	{"-march=", 1, "the CPU of the machine code: xcc makes C bitcode, and cbcaot makes the code for the CPU "
	    "of its own build"},
	{"-mtune=", 1, "the CPU of the machine code: xcc makes C bitcode, and cbcaot makes the code for the CPU "
	    "of its own build"},
	{"-m", 1, "a machine option: xcc makes C bitcode, and -t chooses its target"},
	{"-f", 1, "an option of the code: xcc has none of them but -ffp-contract=off"},
	{"-pthread", 0, "POSIX threads, a macro of the preprocessor and a library of the link: not there yet"},
	{"-l", 1, "a library of the link: xspe has no linker yet"},
	{"-L", 1, "a directory of the link's libraries: xspe has no linker yet"},
	{"-shared", 0, "a shared library: xspe has no linker yet"},
	{"-static", 0, "a static link: xspe has no linker yet"},
	{"-rdynamic", 0, "an option of the link: xspe has no linker yet"},
	{"-pie", 0, "an option of the link: xspe has no linker yet"},
	{"-no-pie", 0, "an option of the link: xspe has no linker yet"},
	{"-nostdlib", 1, "an option of the link: xcc has -nostdlib alone"},
	{"-framework", 0, "an Apple framework of the link: xspe has no linker yet"},
	{"-x", 1, "a language by name: xcc compiles C files only"},
	{"-include", 0, "a file read before the main file: not there yet"},
	{"-imacros", 0, "a file read before the main file: not there yet"},
	{"-isystem", 1, "a directory of system headers: xcc has its own headers, and -I"},
	{"-iquote", 1, "a directory of quoted headers: not there yet (-I is there)"},
	{"-idirafter", 1, "a directory of headers: not there yet (-I is there)"},
	{"--sysroot", 1, "a system root: xcc has its own headers, and no linker yet"},
	{"-B", 1, "a directory of the compiler's parts: not there yet"},
	{"-std=", 1, "this version of C: xcc takes -std=c99, c11, c17, c18 and c23, and their gnu forms"},
	{"-O", 1, "this level of optimisation: xcc takes -O, -O0, -O1, -O2, -O3 and -Os"},
};

/* the inputs that are not C, by the end of their name */
static const struct {
	const char *ext;
	const char *why;
} cc_refused_ext[] = {
	{".s", "assembly: xspe has no assembler yet"},
	{".S", "assembly: xspe has no assembler yet"},
	{".asm", "assembly: xspe has no assembler yet"},
	{".a", "a library archive: xspe has no linker yet"},
	{".so", "a shared library: xspe has no linker yet"},
	{".dylib", "a shared library: xspe has no linker yet"},
	{".dll", "a shared library: xspe has no linker yet"},
	{".lib", "a library: xspe has no linker yet"},
	{".m", "Objective-C: xcc compiles C"},
	{".mm", "Objective-C++: xcc compiles C"},
	{".cc", "C++: xcc compiles C"},
	{".cpp", "C++: xcc compiles C"},
	{".cxx", "C++: xcc compiles C"},
};

/* -std=: the value of __STDC_VERSION__ for each version xcc takes. xcc
 * reads C23 in all of them: a newer keyword is a name where the program
 * declares it (parse.c, tyspec_c23) */
static const struct {
	const char *name;
	const char *version;
} cc_std[] = {
	{"c99", "199901L"}, {"gnu99", "199901L"}, {"c9x", "199901L"}, {"gnu9x", "199901L"},
	{"c11", "201112L"}, {"gnu11", "201112L"}, {"c1x", "201112L"}, {"gnu1x", "201112L"},
	{"c17", "201710L"}, {"gnu17", "201710L"}, {"c18", "201710L"}, {"gnu18", "201710L"},
	{"c23", "202311L"}, {"gnu23", "202311L"}, {"c2x", "202311L"}, {"gnu2x", "202311L"},
};

/* warning names xcc implements, as gcc names them */
static const struct {
	const char *name;
	uint32_t bits;
} cc_warn_names[] = {
	{"all", CW_ALL},
	{"extra", CW_EXTRA},
	{"unused", CW_UNUSED},
	{"unused-variable", CW_UNUSED_VAR},
	{"unused-parameter", CW_UNUSED_PARAM},
	{"unused-function", CW_UNUSED_FUNC},
	{"unused-but-set-variable", CW_UNUSED_BUT_SET},
	{"conversion", CW_CONVERSION},
	{"overflow", CW_OVERFLOW},
	{"return-type", CW_RETURN_TYPE},
};

static uint32_t
cc_warn_lookup(const char *name)
{
	size_t k;

	for (k = 0; k < sizeof cc_warn_names / sizeof cc_warn_names[0]; k++)
		if (strcmp(name, cc_warn_names[k].name) == 0)
			return cc_warn_names[k].bits;
	return 0;
}

/* parse a warning flag (-w, -W..., -Wno-..., -Werror[=...], -Wno-error[=...]):
 * 1 if handled, 0 to fall through to cc_refuse */
static int
cc_warn_flag(const char *a)
{
	uint32_t b;

	if (strcmp(a, "-w") == 0) {
		cc_warn.inhibit = 1;
		return 1;
	}
	if (strcmp(a, "-Werror") == 0) {
		cc_warn.werror = 1;
		cc_warn.noerr = 0;
		return 1;
	}
	if (strcmp(a, "-Wno-error") == 0) {
		cc_warn.werror = 0;
		cc_warn.err = 0;
		cc_warn.noerr = ~0u;
		return 1;
	}
	if (strncmp(a, "-Werror=", 8) == 0 && a[8]) {
		b = cc_warn_lookup(a + 8);
		if (!b)
			return 0;
		cc_warn.on |= b;
		cc_warn.err |= b;
		cc_warn.noerr &= ~b;
		return 1;
	}
	if (strncmp(a, "-Wno-error=", 11) == 0 && a[11]) {
		b = cc_warn_lookup(a + 11);
		if (!b)
			return 0;
		cc_warn.err &= ~b;
		cc_warn.noerr |= b;
		return 1;
	}
	if (strncmp(a, "-Wno-", 5) == 0 && a[5]) {
		b = cc_warn_lookup(a + 5);
		if (b)
			cc_warn.on &= ~b;
		/* unknown -Wno-NAME stays taken as a no-op (for -Wno-unused-label, etc.) */
		return 1;
	}
	if (strncmp(a, "-W", 2) == 0 && a[2]) {
		b = cc_warn_lookup(a + 2);
		if (!b)
			return 0;
		cc_warn.on |= b;
		return 1;
	}
	return 0;
}

/* a flag of a C compiler that xcc takes and that changes nothing it makes:
 * an optimisation level (xcc has one) and no contraction of floating
 * operations (xcc never contracts) */
static int
cc_taken(const char *a)
{
	static const char *const same[] = {
		"-O", "-O0", "-O1", "-O2", "-O3", "-Os", "-ffp-contract=off", NULL
	};
	int k;

	for (k = 0; same[k]; k++)
		if (strcmp(a, same[k]) == 0)
			return 1;
	return 0;
}

/* a flag of the table above: its message, and 1 */
static int
cc_refuse(const char *a)
{
	size_t k, n;

	for (k = 0; k < sizeof cc_refused / sizeof cc_refused[0]; k++) {
		n = strlen(cc_refused[k].flag);
		if (cc_refused[k].prefix ? strncmp(a, cc_refused[k].flag, n) == 0 :
		    strcmp(a, cc_refused[k].flag) == 0) {
			fprintf(stderr, "xcc: %s is not taken: %s " CC_DOC "\n", a, cc_refused[k].why);
			return 1;
		}
	}
	return 0;
}

/* an input that is not C: its message, and 1 */
static int
cc_refuse_file(const char *path)
{
	const char *dot = strrchr(path, '.'), *sl = strrchr(path, '/');
	size_t k;

	if (dot == NULL || (sl && dot < sl))
		return 0;
	for (k = 0; k < sizeof cc_refused_ext / sizeof cc_refused_ext[0]; k++)
		if (strcmp(dot, cc_refused_ext[k].ext) == 0) {
			fprintf(stderr, "xcc: %s is not taken: %s " CC_DOC "\n", path, cc_refused_ext[k].why);
			return 1;
		}
	return 0;
}

/* the text is an object of xcc -c: 1, its target's name in tg and its native
 * flag; 0 for C; -1 for the head of an object that xcc cannot read */
static int
cc_object(const char *text, char *tg, size_t n, int *native)
{
	const char *s = text + strlen(OBJ_HEAD);
	size_t k = 0;

	if (strncmp(text, "#pragma xcc object ", 19) != 0)
		return 0;
	if (strncmp(text, OBJ_HEAD, strlen(OBJ_HEAD)) != 0)
		return -1;
	while (s[k] && s[k] != ' ' && s[k] != '\n' && k + 1 < n) {
		tg[k] = s[k];
		k++;
	}
	tg[k] = 0;
	s += k;
	*native = strncmp(s, " native\n", 8) == 0;
	return *native || *s == '\n' ? 1 : -1;
}

/* the extension of the path's last part, from its '.'; "" for none */
static const char *
cc_ext(const char *path)
{
	const char *dot = strrchr(path, '.'), *sl = strrchr(path, '/');

	return dot && (sl == NULL || dot > sl + 1) && dot != path ? dot : "";
}

/* the version of C that -std= names: its __STDC_VERSION__, NULL for one xcc
 * does not take */
static const char *
std_version(const char *name)
{
	size_t k;

	for (k = 0; k < sizeof cc_std / sizeof cc_std[0]; k++)
		if (strcmp(name, cc_std[k].name) == 0)
			return cc_std[k].version;
	return NULL;
}

/* -std=: __STDC_VERSION__, NULL for xcc's own (C23) */
static const char *std_value;

/* the end of a path after its last '/' */
static const char *
cc_base(const char *path)
{
	const char *sl = strrchr(path, '/');

	return sl ? sl + 1 : path;
}

/* the path without the extension of its last part, then EXT */
static char *
cc_with_ext(const char *path, const char *ext)
{
	const char *dot = strrchr(path, '.'), *b = cc_base(path);
	size_t n = dot && dot > b ? (size_t)(dot - path) : strlen(path);
	struct sbuf s = {0};

	sb_printf(&s, "%.*s%s", (int)n, path, ext);
	return (char *)sb_str(&s);
}

/* a file name in a line marker: '"' and '\' escaped */
static void
cc_quoted(struct sbuf *b, const char *s)
{
	sb_putc(b, '"');
	for (; *s; s++) {
		if (*s == '"' || *s == '\\')
			sb_putc(b, '\\');
		sb_putc(b, *s);
	}
	sb_putc(b, '"');
}

/* the unit's tokens as C text, which xcc reads again to the same tokens: the
 * object's head line, then each token with the line markers of its file. The
 * built-in text that every unit has (<builtins>, <target>, <command line>) is
 * left out, and a built-in header's tokens are between "#pragma xcc builtin
 * on" and "off", so that they are marked again as they were (CTF_BUILTIN).
 * 0, with a message, where a '#' would start a line (a directive) */
static int
cc_pp_text(const struct cf_unit *u, const struct cc_target *tg, struct sbuf *b)
{
	const struct cf_toks *T = &u->tk;
	uint32_t i, prev = 0, line = 0;
	int file = -1, col = 0, mark = 0, resync = 1;

	sb_printf(b, OBJ_HEAD "%s%s\n", tg->name, native_memory ? " native" : "");
	for (i = 1; i < T->n && T->kind[i] != CK_EOF; i++) {
		const char *fn = u->fname[T->file[i]], *s;
		size_t len;
		int built = (T->fl[i] & CTF_BUILTIN) != 0, hash;

		if (built && (strcmp(fn, "<builtins>") == 0 || strcmp(fn, "<target>") == 0 ||
		    strcmp(fn, "<command line>") == 0))
			continue;
		s = cf_tok_text(u, i, &len);
		if (len == 0)
			continue;
		if (built != mark) {
			if (col)
				sb_putc(b, '\n');
			sb_printf(b, "#pragma xcc builtin %s\n", built ? "on" : "off");
			mark = built;
			col = 0;
			resync = 1;
		}
		hash = (len == 1 && s[0] == '#') || (len == 2 && s[0] == '%' && s[1] == ':');
		/* a token of the text keeps its line; one out of a macro stays on the line it is in */
		if (!(T->fl[i] & CTF_MACRO) && (int)T->file[i] != u->synfile && !(hash && col)) {
			if (resync || (int)T->file[i] != file || T->line[i] < line || T->line[i] > line + 8) {
				if (col)
					sb_putc(b, '\n');
				sb_printf(b, "# %u ", T->line[i]);
				cc_quoted(b, fn);
				sb_putc(b, '\n');
				file = T->file[i];
				line = T->line[i];
				col = 0;
				resync = 0;
			}
			while (line < T->line[i]) {
				sb_putc(b, '\n');
				line++;
				col = 0;
			}
		}
		if (hash && col == 0) {
			fprintf(stderr, "xcc: %s:%u: a '#' token at the start of a line of the preprocessed text, "
			    "which would be read as a directive " CC_DOC "\n", fn, T->line[i]);
			return 0;
		}
		/* a space between two tokens, but where the text had them side by side */
		if (col && ((T->fl[i] & (CTF_SPACE | CTF_MACRO)) || (T->fl[prev] & CTF_MACRO) ||
		    T->file[i] != T->file[prev] || T->off[prev] + T->len[prev] != T->off[i])) {
			sb_putc(b, ' ');
			col++;
		}
		sb_printf(b, "%.*s", (int)len, s);
		col += (int)len;
		prev = i;
	}
	if (col)
		sb_putc(b, '\n');
	if (mark)
		sb_puts(b, "#pragma xcc builtin off\n");
	return 1;
}

/* a name in a dependency file: a space and '#' after '\', '$' as "$$" */
static void
cc_dep_name(struct sbuf *b, const char *s)
{
	for (; *s; s++) {
		if (*s == ' ' || *s == '#')
			sb_putc(b, '\\');
		else if (*s == '$')
			sb_putc(b, '$');
		sb_putc(b, *s);
	}
}

/* -MD: the targets, then each file the unit read from the disk, once. The
 * file is -MF's, else -o's (or the input's, from its last '/') with ".d" for
 * its extension; the target is -MT's, else -c's output, else the input's
 * object, as gcc names them ([GCC16]) */
static int
cc_write_deps(const struct cf_unit *u, const char *in, const char *out)
{
	struct sbuf b = {0};
	char *path = dep_file ? NULL : cc_with_ext(to_given ? to_given : cc_base(in), ".d");
	const char *p = dep_file ? dep_file : path;
	FILE *fp;
	int k, j, ok;

	if (dep_targets.n)
		sb_puts(&b, sb_str(&dep_targets));
	else if (want_c)
		cc_dep_name(&b, out);
	else {
		char *o = cc_with_ext(cc_base(in), ".o");

		cc_dep_name(&b, o);
		free(o);
	}
	sb_putc(&b, ':');
	for (k = 0; k < u->ndep; k++) {
		for (j = 0; j < k && strcmp(u->dep[j], u->dep[k]) != 0; j++)
			;
		if (j < k)
			continue;
		sb_putc(&b, ' ');
		cc_dep_name(&b, u->dep[k]);
	}
	sb_putc(&b, '\n');
	fp = fopen(p, "wb");
	ok = fp != NULL && fputs(sb_str(&b), fp) != EOF;
	if (fp == NULL || fclose(fp) == EOF || !ok) {
		fprintf(stderr, "xcc: cannot write %s\n", p);
		ok = 0;
	}
	free(path);
	free(b.p);
	return ok;
}

/* -c or -E of one unit, preprocessed (and parsed for -c): its text to OUT
 * (NULL: stdout), its dependencies for -MD */
static int
cc_unit(const struct cf_unit *u, const struct cc_target *tg, const char *in, const char *out)
{
	struct sbuf b = {0};
	FILE *fp;
	int ok;

	if (!cc_pp_text(u, tg, &b))
		return 0;
	if (out == NULL) {
		ok = fputs(sb_str(&b), stdout) != EOF;
	} else {
		fp = fopen(out, "wb");
		ok = fp != NULL && fputs(sb_str(&b), fp) != EOF;
		if (fp == NULL || fclose(fp) == EOF)
			ok = 0;
	}
	free(b.p);
	if (!ok) {
		fprintf(stderr, "xcc: cannot write %s\n", out ? out : "the standard output");
		return 0;
	}
	return !want_deps || cc_write_deps(u, in, out);
}

/* ---- the link (README.md, "The link") ---- */

/* xcc's C library, its files in tools/xcc/libc, which the link adds to the
 * program but with -nostdlib (tools/xcc/libc/README.md) */
static const char *const cc_libc[] = {
	"start.c", "stdio.c", "scanf.c", "sys.c", "malloc.c", "string.c", "ctype.c", "stdlib.c", "strtod.c",
	"math.c", NULL
};
static int no_libc;

/* the directory of the library: XCC_LIBC_DIR, as tools/xcc/CMakeLists.txt
 * defines it, else the environment's XCC_LIBC_DIR; NULL for neither */
static const char *
cc_libc_dir(void)
{
	const char *d = getenv("XCC_LIBC_DIR");

	if (d && *d)
		return d;
#ifdef XCC_LIBC_DIR
	return XCC_LIBC_DIR;
#else
	return NULL;
#endif
}

/* the image IMAGE to the executable OUT: cbcaot --exec OUT IMAGE (L1), the
 * cbcaot of the environment's XCC_CBCAOT, else XCC_CBCAOT as the build
 * defines it. 1, or 0 after saying why */
static int
cc_link_exec(const char *image, const char *out)
{
	const char *cb = getenv("XCC_CBCAOT");

#ifdef XCC_CBCAOT
	if (cb == NULL || !*cb)
		cb = XCC_CBCAOT;
#endif
	if (cb == NULL || !*cb) {
		fprintf(stderr, "xcc: the link of %s needs cbcaot, and this xcc knows none: set XCC_CBCAOT " CC_DOC "\n",
		    out);
		return 0;
	}
#if defined(_WIN32)
	fprintf(stderr, "xcc: the link runs cbcaot, and this xcc cannot start a program on Windows yet " CC_DOC "\n");
	return 0;
#elif defined(__DJGPP__)
	fprintf(stderr, "xcc: the link runs cbcaot, and this xcc cannot start a program on MS-DOS yet " CC_DOC "\n");
	return 0;
#else
	{
		char *args[5];
		pid_t pid;
		int st = 0;

		args[0] = (char *)cb;
		args[1] = (char *)"--exec";
		args[2] = (char *)out;
		args[3] = (char *)image;
		args[4] = NULL;
		fflush(stdout);
		fflush(stderr);
		pid = fork();
		if (pid == 0) {
			execv(cb, args);
			fprintf(stderr, "xcc: cannot start %s\n", cb);
			_exit(127);
		}
		if (pid < 0 || waitpid(pid, &st, 0) != pid) {
			fprintf(stderr, "xcc: cannot start %s\n", cb);
			return 0;
		}
		if (!WIFEXITED(st) || WEXITSTATUS(st) != 0) {
			fprintf(stderr, "xcc: %s --exec %s %s ended with %d: the image stays " CC_DOC "\n", cb, out, image,
			    WIFEXITED(st) ? WEXITSTATUS(st) : 128 + WTERMSIG(st));
			return 0;
		}
		unlink(image);
		return 1;
	}
#endif
}

static int
usage(void)
{
	fprintf(stderr, "usage: xcc [-t TARGET] [-D NAME[=VALUE]] [-I DIR] --tree FILE.c\n"
	    "       xcc [-t TARGET] [-D NAME[=VALUE]] [-I DIR] [--base ADDRESS] [--frame] [-k]\n"
	    "           --bitcode|--lisp [-o OUT] [--image BIN] FILE.c...\n"
	    "       xcc [-t TARGET] [-D NAME[=VALUE]] [-I DIR] [--native] --exe OUT FILE.c...\n"
	    "       xcc [-t TARGET] [-D NAME[=VALUE]] [-U NAME] [-I DIR] [-std=VERSION] [--native]\n"
	    "           -c|-E [-o OUT] [-MD|-MMD] [-MF FILE] [-MT TARGET] FILE.c...\n"
	    "       xcc [-t TARGET] [-D NAME[=VALUE]] [-U NAME] [-I DIR] [-nostdlib] [-o OUT] FILE.c|FILE.o...\n"
	    "           (the link: the program and xcc's library, then cbcaot --exec)\n"
	    "       xcc --targets | --version\n");
	return 2;
}

/* -D NAME[=VALUE] as a #define line, VALUE 1 where it is not given */
static void
define(struct sbuf *b, const char *arg)
{
	const char *eq = strchr(arg, '=');

	if (eq)
		sb_printf(b, "#define %.*s %s\n", (int)(eq - arg), arg, eq + 1);
	else
		sb_printf(b, "#define %s 1\n", arg);
}

int
main(int argc, char **argv)
{
	const struct cc_target *tg = cc_target_nth(0);
	const char *to = NULL, **path, **incdir;
	struct cf_unit **u;
	struct sbuf out = {0}, defs = {0};
	uint32_t i, npath = 0, nuser = 0, nincdir = 0;
	int a, want_tree = 0, want_code = 0;
	uint64_t base = 0x10000;

	/* the files given, and the library's that the link adds */
	path = xcalloc((size_t)argc + sizeof cc_libc / sizeof cc_libc[0], sizeof *path);
	incdir = xcalloc((size_t)argc + 1, sizeof *incdir);
	for (a = 1; a < argc; a++) {
		if (strcmp(argv[a], "--targets") == 0) {
			for (i = 0; cc_target_nth((int)i); i++)
				puts(cc_target_nth((int)i)->name);
			return 0;
		} else if (strcmp(argv[a], "-t") == 0 && a + 1 < argc) {
			tg = cc_target_find(argv[++a]);
			if (tg == NULL) {
				fprintf(stderr, "xcc: no target %s\n", argv[a]);
				return 2;
			}
		} else if (strcmp(argv[a], "--tree") == 0) {
			want_tree = 1;
		} else if (strcmp(argv[a], "--bitcode") == 0) {
			want_code = 1;
		} else if (strcmp(argv[a], "--frame") == 0) {
			frame_only = 1;
		} else if (strcmp(argv[a], "-k") == 0) {
			keep_going = 1;
		} else if (strcmp(argv[a], "--lisp") == 0) {
			want_code = 2;
		} else if (strcmp(argv[a], "--image") == 0 && a + 1 < argc) {
			image_file = argv[++a];
		} else if (strcmp(argv[a], "--exe") == 0 && a + 1 < argc) {
			exe_file = argv[++a];
			if (!want_code)
				want_code = 1;
		} else if (strcmp(argv[a], "--native") == 0) {
			native_memory = 1;
		} else if (strcmp(argv[a], "-o") == 0 && a + 1 < argc) {
			to = argv[++a];
		} else if (strcmp(argv[a], "--base") == 0 && a + 1 < argc) {
			base = strtoull(argv[++a], NULL, 0);
		} else if (strcmp(argv[a], "-D") == 0 && a + 1 < argc) {
			define(&defs, argv[++a]);
		} else if (strncmp(argv[a], "-D", 2) == 0 && argv[a][2]) {
			define(&defs, argv[a] + 2);
		} else if (strcmp(argv[a], "-I") == 0 && a + 1 < argc) {
			incdir[nincdir++] = argv[++a];
		} else if (strncmp(argv[a], "-I", 2) == 0 && argv[a][2]) {
			incdir[nincdir++] = argv[a] + 2;
		} else if (strcmp(argv[a], "--version") == 0) {
			puts("xcc (xspe): C to the C bitcode of src/isa/cbc, tools/xcc/README.md");
			return 0;
		} else if (strcmp(argv[a], "-c") == 0) {
			want_c = 1;
		} else if (strcmp(argv[a], "-E") == 0) {
			want_e = 1;
		} else if (strncmp(argv[a], "-o", 2) == 0 && argv[a][2]) {
			to = argv[a] + 2;
		} else if (strcmp(argv[a], "-U") == 0 && a + 1 < argc) {
			sb_printf(&defs, "#undef %s\n", argv[++a]);
		} else if (strncmp(argv[a], "-U", 2) == 0 && argv[a][2]) {
			sb_printf(&defs, "#undef %s\n", argv[a] + 2);
		} else if (strcmp(argv[a], "-MD") == 0 || strcmp(argv[a], "-MMD") == 0) {
			/* -MMD leaves out the system headers: xcc's are built in, none on the disk */
			want_deps = 1;
		} else if (strcmp(argv[a], "-MF") == 0 && a + 1 < argc) {
			dep_file = argv[++a];
		} else if (strcmp(argv[a], "-MT") == 0 && a + 1 < argc) {
			if (dep_targets.n)
				sb_putc(&dep_targets, ' ');
			sb_puts(&dep_targets, argv[++a]);
		} else if (strncmp(argv[a], "-std=", 5) == 0 && std_version(argv[a] + 5)) {
			std_value = std_version(argv[a] + 5);
		} else if (strcmp(argv[a], "-nostdlib") == 0) {
			no_libc = 1;
		} else if (cc_warn_flag(argv[a]) || cc_taken(argv[a])) {
			continue;
		} else if (argv[a][0] != '-') {
			if (cc_refuse_file(argv[a]))
				return 2;
			path[npath++] = argv[a];
		} else if (cc_refuse(argv[a])) {
			return 2;
		} else {
			fprintf(stderr, "xcc: no option %s\n", argv[a]);
			return usage();
		}
	}
	to_given = to;
	nuser = npath;
	if (want_c || want_e) {
		if (want_tree || want_code || image_file) {
			fprintf(stderr, "xcc: %s writes a unit's preprocessed C, and was given with %s\n",
			    want_e ? "-E" : "-c", want_tree ? "--tree" : exe_file ? "--exe" : want_code == 2 ?
			    "--lisp" : want_code ? "--bitcode" : "--image");
			return usage();
		}
		/* gcc's rule ([GCC16]): one output, one input */
		if (to && npath > 1) {
			fprintf(stderr, "xcc: -o %s with %s and %u files: give each file its own run\n", to,
			    want_e ? "-E" : "-c", npath);
			return 2;
		}
	} else if (want_deps || dep_file || dep_targets.n) {
		fprintf(stderr, "xcc: -MD, -MF and -MT go with -c or -E\n");
		return usage();
	} else if (npath > 0 && !want_tree && !want_code && !image_file) {
		/* a cc's link: the files and xcc's library, one program, to the image OUT.img in the native memory
		 * mode with no call of the host, then cbcaot makes the executable OUT of it (README.md, "The link") */
		const char *dir = cc_libc_dir();
		struct sbuf img = {0};

		if (native_memory) {
			fprintf(stderr, "xcc: the link takes xcc's own C library, not the host's: --native is for --exe "
			    "and --bitcode " CC_DOC "\n");
			return 2;
		}
		if (!no_libc && dir == NULL) {
			fprintf(stderr, "xcc: the link adds xcc's C library, and this xcc does not know its directory: "
			    "set XCC_LIBC_DIR, or give -nostdlib and the library's files " CC_DOC "\n");
			return 2;
		}
		for (i = 0; !no_libc && cc_libc[i]; i++) {
			struct sbuf f = {0};

			sb_printf(&f, "%s/%s", dir, cc_libc[i]);
			path[npath++] = sb_str(&f);
		}
		link_out = to ? to : "a.out";
		sb_printf(&img, "%s.img", link_out);
		exe_file = sb_str(&img);
		link_mode = 1;
		want_code = 1;
		to = NULL;
	} else if (no_libc) {
		fprintf(stderr, "xcc: -nostdlib goes with the link\n");
		return usage();
	}
	if (npath == 0 || (!want_tree && !want_code && !want_c && !want_e) || (want_tree && npath > 1))
		return usage();
	/* --native lowers calls of the host (hcall) and marks an --exe image:
	 * --bitcode lists what it makes, the other outputs have no place for it;
	 * -c and -E write it in the object's head, and the link checks it */
	if (native_memory && !exe_file && !(want_code == 1 && !image_file) && !want_c && !want_e) {
		fprintf(stderr, "xcc: --native marks an --exe program or a --bitcode listing, and was given with "
		    "neither\n");
		return usage();
	}
	if (exe_file && (want_tree || want_code == 2 || image_file || to)) {
		fprintf(stderr, "xcc: --exe %s is the program, and was given with %s\n", exe_file,
		    want_tree ? "--tree" : want_code == 2 ? "--lisp" : image_file ? "--image" : "-o");
		return usage();
	}
	/* <errno.h> names the host's errno there (tools/xcc/README.md, "Calls of the host") */
	if (native_memory)
		define(&defs, "__xspe_cc_native__");
	/* -std= first, as the compiler's own macro: a -D or -U after it changes it */
	if (std_value) {
		struct sbuf all = {0};

		sb_printf(&all, "#undef __STDC_VERSION__\n#define __STDC_VERSION__ %s\n%s", std_value,
		    defs.n ? sb_str(&defs) : "");
		defs = all;
	}
	cf_pp_incdirs = incdir;
	u = xcalloc(npath, sizeof *u);
	for (i = 0; i < npath; i++) {
		char *text = slurp(path[i]), otg[64];
		int obj, onative = 0;

		if (text == NULL) {
			fprintf(stderr, "xcc: cannot read %s\n", path[i]);
			return 1;
		}
		/* an object of xcc -c: its target and --native as this run's; its C has no macros left, so no -D
		 * or -U of this run applies to it */
		obj = cc_object(text, otg, sizeof otg, &onative);
		if (obj < 0) {
			fprintf(stderr, "xcc: %s: the head of an object of another version of xcc\n", path[i]);
			return 1;
		}
		if (obj == 0 && (strcmp(cc_ext(path[i]), ".o") == 0 || strcmp(cc_ext(path[i]), ".obj") == 0)) {
			fprintf(stderr, "xcc: %s is not taken: an object that xcc -c did not write: xspe has no linker "
			    "yet " CC_DOC "\n", path[i]);
			return 2;
		}
		if (obj && want_c) {
			fprintf(stderr, "xcc: -c of %s, an object of xcc: there is nothing to compile\n", path[i]);
			return 2;
		}
		if (obj && strcmp(otg, tg->name) != 0) {
			fprintf(stderr, "xcc: %s is an object for the target %s, and this run's target is %s (-t)\n",
			    path[i], otg, tg->name);
			return 1;
		}
		if (obj && onative != native_memory) {
			fprintf(stderr, "xcc: %s is an object of xcc -c %s --native, and this run is %s it\n", path[i],
			    onative ? "with" : "without", native_memory ? "with" : "without");
			return 1;
		}
		cf_pp_object = obj;
		cf_pp_defines = obj == 0 && defs.n ? sb_str(&defs) : NULL;
		u[i] = xcalloc(1, sizeof *u[i]);
		/* -E: no parse; -c: the parse finds the errors before the object is written (it changes no
		 * token). Suppress warnings when parsing auto-added libc files during link. */
		{
			int saved_inh = cc_warn.inhibit;
			if (link_mode && i >= nuser)
				cc_warn.inhibit = 1;
			if (!cf_preprocess(u[i], path[i], text, tg) || (!want_e && !cf_parse(u[i]))) {
				cc_warn.inhibit = saved_inh;
				fprintf(stderr, "%s\n", sb_str(&u[i]->err));
				return 1;
			}
			cc_warn.inhibit = saved_inh;
		}
		if (!want_e && u[i]->warn.n) {
			fputs(sb_str(&u[i]->warn), stderr);
			if (u[i]->warn_err)
				return 1;
		}
		if (want_e && !cc_unit(u[i], tg, path[i], to))
			return 1;
		if (want_c && !cc_unit(u[i], tg, path[i], to ? to : cc_with_ext(cc_base(path[i]), ".o")))
			return 1;
	}
	if (want_c || want_e)
		return 0;
	if (link_mode)
		return code(u, npath, tg, base, 0, NULL) == 0 && cc_link_exec(exe_file, link_out) ? 0 : 1;
	if (want_code)
		return code(u, npath, tg, base, want_code == 2, to);
	/* not what the built-in headers declare */
	for (i = 0; i < u[0]->A.d[0]; i++) {
		uint32_t n = u[0]->A.lst[u[0]->top + i];

		if (!(u[0]->tk.fl[u[0]->A.t0[n]] & CTF_BUILTIN))
			tree(u[0], &out, n, 0);
	}
	fputs(sb_str(&out), stdout);
	return 0;
}
