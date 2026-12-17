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
#if defined(_WIN32)
#include <io.h>
static int
cc_exists(const char *p)
{
	return _access(p, 0) == 0;
}
static int
cc_exec_ok(const char *p)
{
	return _access(p, 0) == 0;
}
#define CC_PATH_SEP ';'
#else
#if !defined(__DJGPP__)
#include <errno.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#endif
#include <unistd.h>
#if defined(__DJGPP__)
static int
cc_exists(const char *p)
{
	return access(p, F_OK) == 0;
}
static int
cc_exec_ok(const char *p)
{
	return access(p, X_OK) == 0;
}
#else
/* by stat, as xcc's own C library has no access (README.md, B1) and xcc built by xcc asks the same: a file that is
 * there; one that may be run, a regular file with an execute bit, as a shell's search of the PATH takes it */
static int
cc_exists(const char *p)
{
	struct stat st;

	return stat(p, &st) == 0;
}
static int
cc_exec_ok(const char *p)
{
	struct stat st;

	return stat(p, &st) == 0 && S_ISREG(st.st_mode) && (st.st_mode & 0111) != 0;
}
#endif
#define CC_PATH_SEP ':'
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
	    (native_memory ? CC_LOWER_HOST : 0) | (link_mode ? CC_LOWER_CODE_PAGE : 0));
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
		    "(defconstant +cc-words+ %u)\n"
		    ";; the first +cc-code-words+ words are code, the others data; +cc-bss+ zeroed\n"
		    ";; bytes follow the words\n"
		    "(defconstant +cc-code-words+ %u)\n(defconstant +cc-bss+ %llu)\n"
		    "(defparameter *cc-image*\n"
		    "  (coerce (cbc-assemble\n           '(", file,
		    (unsigned long long)base, img.nword, img.ncode, (unsigned long long)img.bss);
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
	{"-m", 1, "a machine option: xcc takes -m32, -m64, -march=, -mtune= and -mcpu="},
	{"-f", 1, "an option of the code: xcc takes only those that change nothing it makes (README.md, "
	    "\"What is there\")"},
	{"-shared", 0, "a shared library: cbcaot writes a static executable only"},
	{"-rdynamic", 0, "the names of the executable for a dynamic loader: cbcaot writes a static executable only"},
	{"-pie", 0, "an executable at any address: cbcaot's executable is at the image's base"},
	{"-nostdlib", 1, "an option of the link: xcc has -nostdlib alone"},
	{"-framework", 0, "an Apple framework of the link: xcc links its own objects and archives only"},
	{"-x", 1, "a language by name: xcc compiles C only (-x c, -x none)"},
	{"-imacros", 0, "a file read before the main file for its macros: not there yet (-include is)"},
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
 * an optimisation level (xcc has one); no contraction of floating
 * operations (xcc never contracts); code at any address or not (an object
 * is C, and cbcaot's executable is static at the image's base); no use of
 * the types for aliasing (xcc's lowering makes none); no common symbols (a
 * name defined in two files is refused, as -fno-common does); a static
 * executable and no PIE (cbcaot writes that one only); -pipe (xcc writes no
 * file between its steps); -fwrapv and -fno-strict-overflow (xcc's
 * arithmetic wraps at the type's width, and no step assumes a signed
 * overflow away) */
static int
cc_taken(const char *a)
{
	static const char *const same[] = {
		"-O", "-O0", "-O1", "-O2", "-O3", "-Os", "-ffp-contract=off",
		"-fPIC", "-fpic", "-fPIE", "-fpie", "-fno-PIC", "-fno-pic", "-fno-PIE", "-fno-pie",
		"-fno-strict-aliasing", "-fno-common", "-static", "-no-pie", "-pipe", "-fwrapv", "-fno-strict-overflow",
		NULL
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

/* the words of an object's head after the target: "native" (--native),
 * "march=NAME" (-march as given, or the target's level when none was),
 * "mtune=NAME" (-mtune as given) and "g" (-g) */
struct objhead {
	char tg[64], march[64], mtune[64];
	int native, debug;
};

/* one word of the head, of n bytes: into h, 0 for a word xcc does not know */
static int
head_word(struct objhead *h, const char *w, size_t n)
{
	if (n == 6 && strncmp(w, "native", 6) == 0) {
		h->native = 1;
	} else if (n == 1 && w[0] == 'g') {
		h->debug = 1;
	} else if (n > 6 && n - 6 < sizeof h->march && strncmp(w, "march=", 6) == 0) {
		memcpy(h->march, w + 6, n - 6);
		h->march[n - 6] = 0;
	} else if (n > 6 && n - 6 < sizeof h->mtune && strncmp(w, "mtune=", 6) == 0) {
		memcpy(h->mtune, w + 6, n - 6);
		h->mtune[n - 6] = 0;
	} else {
		return 0;
	}
	return 1;
}

/* the text is an object of xcc -c: 1, its head in h; 0 for C; -1 for the
 * head of an object that xcc cannot read */
static int
cc_object(const char *text, struct objhead *h)
{
	const char *s = text + strlen(OBJ_HEAD), *e;
	size_t k = 0;

	memset(h, 0, sizeof *h);
	if (strncmp(text, "#pragma xcc object ", 19) != 0)
		return 0;
	if (strncmp(text, OBJ_HEAD, strlen(OBJ_HEAD)) != 0)
		return -1;
	while (s[k] && s[k] != ' ' && s[k] != '\n' && k + 1 < sizeof h->tg) {
		h->tg[k] = s[k];
		k++;
	}
	h->tg[k] = 0;
	s += k;
	while (*s == ' ') {
		s++;
		for (e = s; *e && *e != ' ' && *e != '\n'; e++)
			;
		if (!head_word(h, s, (size_t)(e - s)))
			return -1;
		s = e;
	}
	return *s == '\n' ? 1 : -1;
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

/* -march= (or -mcpu=) and -mtune= as given, NULL for none; the CPU they
 * name (cpu.c), resolved once the target is known; has_cpu for an x86
 * target. -g: the program asks for debug information, which xcc does not
 * write yet (C4): the link says so once */
static const char *march_given, *mtune_given, *mcpu_given;
/* the cost model the CPU's choices are priced by (cpu.c, cpumodel.h) */
static const char *tune_model;
static struct cc_cpu cpu;
static int has_cpu, debug_info;
/* the level of an x86 target where no -march is given: the psABI's
 * baseline, GCC's default ([GCC16]) */
#define MARCH_DEFAULT "x86-64"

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

	sb_printf(b, OBJ_HEAD "%s%s", tg->name, native_memory ? " native" : "");
	if (has_cpu)
		sb_printf(b, " march=%s", march_given ? march_given : MARCH_DEFAULT);
	if (mtune_given)
		sb_printf(b, " mtune=%s", mtune_given);
	sb_puts(b, debug_info ? " g\n" : "\n");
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
	"math.c", "proc.c", "pthread.c", NULL
};
static int no_libc;

/* the folder of this xcc (argv[0] through /proc/self/exe on Linux, else as
 * given or found on the PATH), "" where it cannot say: a dist keeps its
 * library and cbcaot there (tools/dist/dist.sh) */
static char cc_self[4096];

static char *
cc_last_sep(char *s)
{
	char *f = strrchr(s, '/');
#if defined(_WIN32)
	char *b = strrchr(s, '\\');

	if (b && (!f || b > f))
		return b;
#endif
	return f;
}

static void
cc_self_find(const char *argv0)
{
	char *slash;

#if defined(__linux__) && !defined(__xspe_cc__)
	/* xcc's library has no readlink yet (B1) */
	{
		ssize_t n = readlink("/proc/self/exe", cc_self, sizeof cc_self - 1);

		if (n > 0) {
			cc_self[n] = 0;
			goto found;
		}
	}
#endif
#if defined(_WIN32)
	if (strchr(argv0, '/') || strchr(argv0, '\\')) {
#else
	if (strchr(argv0, '/')) {
#endif
		if (strlen(argv0) >= sizeof cc_self)
			goto none;
		strcpy(cc_self, argv0);
		goto found;
	} else {
		const char *p = getenv("PATH"), *e;

		for (; p && *p; p = *e ? e + 1 : e) {
			for (e = p; *e && *e != CC_PATH_SEP; e++)
				;
			if (e > p && (size_t)(e - p) + strlen(argv0) + 2 < sizeof cc_self) {
				memcpy(cc_self, p, (size_t)(e - p));
				cc_self[e - p] = '/';
				strcpy(cc_self + (e - p) + 1, argv0);
				if (cc_exec_ok(cc_self))
					goto found;
			}
		}
	}
none:
	cc_self[0] = 0;
	return;
found:
	slash = cc_last_sep(cc_self);
	if (slash == NULL)
		goto none;
	*slash = 0;
}

/* SELF/REL into BUF when it exists, NULL else */
static const char *
cc_beside(char *buf, size_t n, const char *rel)
{
	if (cc_self[0] == 0 || (size_t)snprintf(buf, n, "%s/%s", cc_self, rel) >= n || !cc_exists(buf))
		return NULL;
	return buf;
}

/* the programs and the library the link takes, as the command line names them (--cbcaot, --cbcaot-a64,
 * --libc-dir); NULL: the build's (XCC_CBCAOT, XCC_CBCAOT_A64, XCC_LIBC_DIR) or a dist's, beside this xcc */
static const char *cc_cbcaot, *cc_cbcaot_a64, *cc_libc_given;

/* the directory of the library: --libc-dir's, else XCC_LIBC_DIR as
 * tools/xcc/CMakeLists.txt defines it, else a dist's (libc or
 * src/tools/xcc/libc beside this xcc); NULL for none */
static const char *
cc_libc_dir(void)
{
	static char buf[4200];
	const char *d = cc_libc_given;

	if (d && *d)
		return d;
#ifdef XCC_LIBC_DIR
	if (cc_exists(XCC_LIBC_DIR "/start.c"))
		return XCC_LIBC_DIR;
#endif
	if (cc_beside(buf, sizeof buf, "libc/start.c") || cc_beside(buf, sizeof buf, "src/tools/xcc/libc/start.c")) {
		*strrchr(buf, '/') = 0;
		return buf;
	}
	return NULL;
}

/* is TG a target whose executables the link writes: x86-64, and AArch64 (N3, N6), each with a cbcaot of its
 * own (cc_link_exec) */
static int
cc_link_target(const struct cc_target *tg)
{
	return tg->x86 == 64 || strcmp(tg->name, "aarch64-aapcs") == 0;
}

/* the image IMAGE to the executable OUT: cbcaot --march=NAME
 * --features=LIST --mtune=CORE --exec OUT IMAGE (L1, C7), the
 * cbcaot --cbcaot names, else XCC_CBCAOT as the build defines it. For
 * AArch64 (A64 1) the cbcaot that writes AArch64, cbcaot_a64, the same way
 * from --cbcaot-a64 and XCC_CBCAOT_A64, with no x86 CPU. 1, or 0 after
 * saying why */
static int
cc_link_exec(const char *image, const char *out, int a64)
{
	const char *opt = a64 ? "--cbcaot-a64" : "--cbcaot", *rt = NULL;
	const char *cb = a64 ? cc_cbcaot_a64 : cc_cbcaot;
	static char beside[4200], rtbuf[4200];

#ifdef XCC_CBCAOT
	if (!a64 && (cb == NULL || !*cb) && cc_exec_ok(XCC_CBCAOT))
		cb = XCC_CBCAOT;
#endif
#ifdef XCC_CBCAOT_A64
	if (a64 && (cb == NULL || !*cb) && cc_exec_ok(XCC_CBCAOT_A64))
		cb = XCC_CBCAOT_A64;
#endif
	/* a dist's: cbcaot and its runtime cbcaot_exe beside this xcc (tools/dist/dist.sh); in an Android app's
	 * lib/<abi>, where the package's executables are lib<name>.so, libcbcaot_a64.so and libcbcaot_exe_a64.so */
	if ((cb == NULL || !*cb) && cc_beside(beside, sizeof beside, a64 ? "cbcaot_a64" : "cbcaot")) {
		cb = beside;
		rt = cc_beside(rtbuf, sizeof rtbuf, a64 ? "cbcaot_exe_a64" : "cbcaot_exe");
	}
	if (a64 && (cb == NULL || !*cb) && cc_beside(beside, sizeof beside, "libcbcaot_a64.so")) {
		cb = beside;
		rt = cc_beside(rtbuf, sizeof rtbuf, "libcbcaot_exe_a64.so");
	}
	if (cb == NULL || !*cb) {
		fprintf(stderr, "xcc: the link of %s needs %s, and this xcc knows none: none is beside it, "
		    "give %s PATH " CC_DOC "\n", out, a64 ? "cbcaot_a64" : "cbcaot", opt);
		return 0;
	}
#if defined(_WIN32)
	(void)rt;
	fprintf(stderr, "xcc: the link runs cbcaot, and this xcc cannot start a program on Windows yet " CC_DOC "\n");
	return 0;
#elif defined(__DJGPP__)
	(void)rt;
	fprintf(stderr, "xcc: the link runs cbcaot, and this xcc cannot start a program on MS-DOS yet " CC_DOC "\n");
	return 0;
#else
	{
		char *args[10];
		int k = 1;
		struct sbuf march = {0}, feat = {0}, tune = {0};
		pid_t pid;
		int st = 0;

		/* the CPU cbcaot lowers for (README.md, "The CPU of the link"): the name, its features as the x86
		 * forms' :cpuid keywords, and the core of the cost model; cbcaot_a64 lowers for AArch64's base */
		args[0] = (char *)cb;
		if (!a64) {
			sb_printf(&march, "--march=%s", cpu.name);
			sb_puts(&feat, "--features=");
			cc_cpu_features(&feat, &cpu);
			sb_printf(&tune, "--mtune=%s", tune_model);
			args[k++] = (char *)sb_str(&march);
			args[k++] = (char *)sb_str(&feat);
			args[k++] = (char *)sb_str(&tune);
		}
		if (rt) {
			args[k++] = (char *)"--runtime";
			args[k++] = (char *)rt;
		}
		args[k++] = (char *)"--exec";
		args[k++] = (char *)out;
		args[k++] = (char *)image;
		args[k] = NULL;
		/* a new file, as a linker writes it: an executable of the name
		 * that runs now keeps its own (no ETXTBSY) */
		(void)unlink(out);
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
		/* executable where it can be read, as a linker leaves it: 0777 less the umask */
		{
			mode_t m = umask(0);

			umask(m);
			if (chmod(out, 0777 & ~m) != 0) {
				fprintf(stderr, "xcc: %s does not become executable: %s\n", out, strerror(errno));
				return 0;
			}
		}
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
	    "           [--cbcaot PATH] [--cbcaot-a64 PATH] [--libc-dir DIR]\n"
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

/* @FILE: the arguments in FILE, between white space; a '"' or '\'' keeps
 * the white space up to the same quote, and no '\\' is special (the form of
 * cmake/rsp.cmake and of ctil's @FILE, tools/btil/src/main.c); an @FILE in
 * FILE too, 8 deep at most. 0, with a message, for a file it cannot read */
static int
expand_rsp(char ***v, uint32_t *n, uint32_t *cap, const char *arg, int depth)
{
	char *text, *p;

	if (arg[0] != '@' || arg[1] == 0) {
		if (*n == *cap) {
			*cap = newcap(*cap, *n + 1);
			*v = xrealloc(*v, *cap * sizeof **v);
		}
		(*v)[(*n)++] = (char *)arg;
		return 1;
	}
	if (depth >= 8) {
		fprintf(stderr, "xcc: response files nested past 8: %s\n", arg + 1);
		return 0;
	}
	text = slurp(arg + 1);
	if (text == NULL) {
		fprintf(stderr, "xcc: cannot read the response file %s\n", arg + 1);
		return 0;
	}
	p = text;
	while (*p) {
		char *tok, *w, q = 0;

		while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n' || *p == '\v' || *p == '\f')
			p++;
		if (!*p)
			break;
		tok = w = p;
		while (*p) {
			if (!q && (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n' || *p == '\v' || *p == '\f')) {
				p++;
				break;
			}
			if (!q && (*p == '"' || *p == '\''))
				q = *p++;
			else if (q && *p == q)
				q = 0, p++;
			else
				*w++ = *p++;
		}
		if (q) {
			fprintf(stderr, "xcc: a quote with no end in the response file %s\n", arg + 1);
			return 0;
		}
		*w = 0;
		if (!expand_rsp(v, n, cap, tok, depth + 1))
			return 0;
	}
	return 1;
}

/* ---- the libraries of the link (README.md, "The link") ---- */

/* -lNAME of a part of the C library, which xcc's own library stands for (the
 * names that POSIX's c17 gives the C library's parts, [POSIX], but l and y: lex's and yacc's) */
static int
cc_libc_part(const char *name)
{
	static const char *const part[] = {"c", "m", "pthread", "rt", "xnet", NULL};
	int k;

	for (k = 0; part[k]; k++)
		if (strcmp(name, part[k]) == 0)
			return 1;
	return 0;
}

/* -lNAME: libNAME.a in the first -L directory that has it, NULL for none */
static char *
cc_find_lib(const char *name, const char *const *dirs, uint32_t ndir)
{
	uint32_t k;

	for (k = 0; k < ndir; k++) {
		struct sbuf p = {0};
		FILE *fp;

		sb_printf(&p, "%s/lib%s.a", dirs[k], name);
		fp = fopen(sb_str(&p), "rb");
		if (fp) {
			fclose(fp);
			return (char *)sb_str(&p);
		}
		free(p.p);
	}
	return NULL;
}

/* a set of interned names, by open addressing */
struct nameset {
	uint32_t *v, cap, n;
};

static int
ns_has(const struct nameset *s, uint32_t name)
{
	uint32_t j;

	if (s->cap == 0)
		return 0;
	for (j = (name * 2654435761u) & (s->cap - 1); s->v[j]; j = (j + 1) & (s->cap - 1))
		if (s->v[j] == name)
			return 1;
	return 0;
}

static void
ns_add(struct nameset *s, uint32_t name)
{
	uint32_t j;

	if (ns_has(s, name))
		return;
	if (2 * (s->n + 1) > s->cap) {
		struct nameset t = {0};

		t.cap = s->cap ? 2 * s->cap : 64;
		t.v = xcalloc(t.cap, sizeof *t.v);
		for (j = 0; j < s->cap; j++)
			if (s->v[j])
				ns_add(&t, s->v[j]);
		free(s->v);
		*s = t;
	}
	for (j = (name * 2654435761u) & (s->cap - 1); s->v[j]; j = (j + 1) & (s->cap - 1))
		;
	s->v[j] = name;
	s->n++;
}

/* the names with external linkage that the top-level item n of the unit defines, into defs */
static void
unit_defs(const struct cf_unit *u, uint32_t n, struct nameset *defs)
{
	const struct cf_ast *A = &u->A;
	uint32_t i, s;

	switch (A->kind[n]) {
	case CA_BLOCK:
		for (i = 0; i < A->b[n]; i++)
			unit_defs(u, A->lst[A->a[n] + i], defs);
		return;
	case CA_FUNC:
		break;
	case CA_DECL: case CA_GDECL:
		s = (uint32_t)A->iv[n];
		if (u->S.kind[s] != CS_GLOBAL || (u->S.stclass[s] == 'e' && A->a[n] == 0))
			return;
		break;
	default:
		return;
	}
	s = (uint32_t)A->iv[n];
	if (u->S.stclass[s] != 's')
		ns_add(defs, u->S.name[s]);
}

/* the names with external linkage that node n and the nodes under it use, into refs */
static void
unit_refs(const struct cf_unit *u, uint32_t n, struct nameset *refs)
{
	const struct cf_ast *A = &u->A;
	const uint32_t *f[4];
	unsigned ch = children(A->kind[n]), i;

	if (A->kind[n] == CA_ID) {
		uint32_t s = (uint32_t)A->iv[n];

		if (s && s < u->S.n && (u->S.kind[s] == CS_FUNC || u->S.kind[s] == CS_GLOBAL) &&
		    u->S.stclass[s] != 's')
			ns_add(refs, u->S.name[s]);
		return;
	}
	f[0] = A->a, f[1] = A->b, f[2] = A->c, f[3] = A->d;
	for (i = 0; i < 4; i++)
		if ((ch & (1u << i)) && f[i][n])
			unit_refs(u, f[i][n], refs);
	if (A->kind[n] == CA_CALL)
		for (i = 0; i < A->c[n]; i++)
			unit_refs(u, A->lst[A->b[n] + i], refs);
	if (A->kind[n] == CA_INIT || A->kind[n] == CA_BLOCK)
		for (i = 0; i < A->b[n]; i++)
			unit_refs(u, A->lst[A->a[n] + i], refs);
}

/* each top-level item of the unit that is not of a built-in header: its definitions, or the names it uses */
static void
unit_names(const struct cf_unit *u, struct nameset *defs, struct nameset *refs)
{
	uint32_t i;

	for (i = 0; i < u->A.d[0]; i++) {
		uint32_t n = u->A.lst[u->top + i];

		if (u->tk.fl[u->A.t0[n]] & CTF_BUILTIN)
			continue;
		if (defs)
			unit_defs(u, n, defs);
		if (refs)
			unit_refs(u, n, refs);
	}
}

/* -Q --help=target: the CPU as GCC's form gives it ([GCC16]), which cmake/hostcpu.cmake reads */
static void
cc_help_target(const struct cc_target *tg)
{
	printf("The following options are target specific:\n");
	if (tg->x86) {
		printf("  -m32                        \t\t[%s]\n", tg->x86 == 32 ? "enabled" : "disabled");
		printf("  -m64                        \t\t[%s]\n", tg->x86 == 64 ? "enabled" : "disabled");
		printf("  -march=                     \t\t%s\n", cpu.name);
		printf("  -mtune=                     \t\t%s\n", cc_tune_resolve(mtune_given, &cpu));
	} else if (mtune_given) {
		printf("  -mtune=                     \t\t%s\n", mtune_given);
	}
	/* not GCC's: the tree's cost model of -mtune (#1895) */
	if (tune_model)
		printf("  cost model                  \t\t%s\n", tune_model);
}

/* -###: the steps, each as a command that does it, quoted; none runs */
static void
cc_print_steps(int argc, char **argv)
{
	int a;

	for (a = 0; a < argc; a++)
		if (strcmp(argv[a], "-###") != 0)
			fprintf(stderr, "%s\"%s\"", a ? " " : " ", argv[a]);
	fputc('\n', stderr);
}

int
main(int argc, char **argv)
{
	/* the host's target, as a C compiler's default is: an xcc built for AArch64 (the dist of
	 * tools/cbcaot, xcc-a64/) writes AArch64 programs */
#if defined(__aarch64__)
	const struct cc_target *tg = cc_target_find("aarch64-aapcs");
#else
	const struct cc_target *tg = cc_target_nth(0);
#endif
	const char *to = NULL, **path, **incdir;
	struct cf_unit **u;
	struct sbuf out = {0}, defs = {0}, includes = {0}, cpudefs = {0};
	uint32_t i, npath = 0, nuser = 0, nincdir = 0, nsysdir = 0, nlibdir = 0, nlib = 0, narchive = 0;
	uint32_t nmember = 0;
	int a, want_tree = 0, want_code = 0, dry_run = 0, want_q = 0, want_help_target = 0;
	uint64_t base = 0x10000;
	const char **sysdir, **libdir, **lib, **archive;
	struct cc_member *member = NULL;

	cc_self_find(argv[0]);
	/* @FILE: its arguments in its place */
	{
		char **v = xcalloc(1, sizeof *v);
		uint32_t n = 1, cap = 1;

		v[0] = argv[0];
		for (a = 1; a < argc; a++)
			if (!expand_rsp(&v, &n, &cap, argv[a], 0))
				return 2;
		argc = (int)n;
		argv = v;
	}
	/* the files given, and the library's that the link adds */
	path = xcalloc((size_t)argc + sizeof cc_libc / sizeof cc_libc[0], sizeof *path);
	incdir = xcalloc((size_t)argc + 1, sizeof *incdir);
	sysdir = xcalloc((size_t)argc + 1, sizeof *sysdir);
	libdir = xcalloc((size_t)argc + 1, sizeof *libdir);
	lib = xcalloc((size_t)argc + 1, sizeof *lib);
	archive = xcalloc((size_t)argc + 1, sizeof *archive);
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
		} else if (strcmp(argv[a], "--cbcaot") == 0 && a + 1 < argc) {
			cc_cbcaot = argv[++a];
		} else if (strcmp(argv[a], "--cbcaot-a64") == 0 && a + 1 < argc) {
			cc_cbcaot_a64 = argv[++a];
		} else if (strcmp(argv[a], "--libc-dir") == 0 && a + 1 < argc) {
			cc_libc_given = argv[++a];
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
		} else if (strcmp(argv[a], "--host-cpu") == 0) {
			struct sbuf b = {0};

			/* cmake/hostcpu.cmake's probe where the C compiler is xcc (hostcpu.c needs <cpuid.h>) */
			if (!cc_cpu_host(&b)) {
				fprintf(stderr, "xcc: --host-cpu: this xcc cannot read CPUID (the C compiler that built it has "
				    "no <cpuid.h>) " CC_DOC "\n");
				return 2;
			}
			fputs(sb_str(&b), stdout);
			return 0;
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
		} else if (strncmp(argv[a], "-march=", 7) == 0 && argv[a][7]) {
			march_given = argv[a] + 7;
		} else if (strncmp(argv[a], "-mcpu=", 6) == 0 && argv[a][6]) {
			mcpu_given = argv[a] + 6;
		} else if (strncmp(argv[a], "-mtune=", 7) == 0 && argv[a][7]) {
			mtune_given = argv[a] + 7;
		} else if (strcmp(argv[a], "-m32") == 0 || strcmp(argv[a], "-m64") == 0) {
			/* the target of that width: an x86 one (README.md, "Targets") */
			tg = cc_target_find(argv[a][2] == '3' ? "i386-sysv" : "x86_64-sysv");
		} else if (strcmp(argv[a], "-###") == 0) {
			dry_run = 1;
		} else if (strcmp(argv[a], "-Q") == 0) {
			want_q = 1;
		} else if (strcmp(argv[a], "--help=target") == 0) {
			want_help_target = 1;
		} else if ((strcmp(argv[a], "-x") == 0 && a + 1 < argc &&
		    (strcmp(argv[a + 1], "c") == 0 || strcmp(argv[a + 1], "none") == 0))) {
			/* the files after it are C (or by their names): xcc reads every file as C or as its object */
			a++;
		} else if (strcmp(argv[a], "-xc") == 0 || strcmp(argv[a], "-xnone") == 0) {
			continue;
		} else if (strcmp(argv[a], "-x") == 0 && a + 1 < argc) {
			fprintf(stderr, "xcc: -x %s is not taken: a language by name: xcc compiles C only (-x c, -x none) "
			    CC_DOC "\n", argv[a + 1]);
			return 2;
		} else if (strncmp(argv[a], "-g", 2) == 0) {
			/* debug information, which the link says once that it does not write (C4); -g0 asks for none */
			debug_info = strcmp(argv[a], "-g0") != 0;
		} else if (strcmp(argv[a], "-pthread") == 0) {
			/* GCC's macro ([GCC16]); the link takes xcc's C library, which stands for libpthread */
			define(&defs, "_REENTRANT");
		} else if (strcmp(argv[a], "-include") == 0 && a + 1 < argc) {
			/* read before the main file, after -D and -U, as from #include "FILE" */
			sb_printf(&includes, "#include \"%s\"\n", argv[++a]);
		} else if (strcmp(argv[a], "-isystem") == 0 && a + 1 < argc) {
			sysdir[nsysdir++] = argv[++a];
		} else if (strncmp(argv[a], "-isystem", 8) == 0 && argv[a][8]) {
			sysdir[nsysdir++] = argv[a] + 8;
		} else if (strcmp(argv[a], "-L") == 0 && a + 1 < argc) {
			libdir[nlibdir++] = argv[++a];
		} else if (strncmp(argv[a], "-L", 2) == 0 && argv[a][2]) {
			libdir[nlibdir++] = argv[a] + 2;
		} else if (strcmp(argv[a], "-l") == 0 && a + 1 < argc) {
			lib[nlib++] = argv[++a];
		} else if (strncmp(argv[a], "-l", 2) == 0 && argv[a][2]) {
			lib[nlib++] = argv[a] + 2;
		} else if (argv[a][0] != '-' && strcmp(cc_ext(argv[a]), ".a") == 0) {
			archive[narchive++] = argv[a];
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
	/* -isystem's directories after -I's, as GCC searches them ([GCC16]) */
	for (i = 0; i < nsysdir; i++)
		incdir[nincdir++] = sysdir[i];
	if (want_q != want_help_target) {
		fprintf(stderr, "xcc: -Q goes with --help=target, the CPU's answer to a configure " CC_DOC "\n");
		return 2;
	}
	if (want_c || want_e || want_help_target || dry_run) {
		if (narchive || nlib)
			fprintf(stderr, "xcc: %s: no link, so the archives and -l are not read\n",
			    want_help_target ? "--help=target" : dry_run ? "-###" : want_c ? "-c" : "-E");
	} else if ((npath > 0 || narchive > 0 || nlib > 0) && !want_tree && !want_code && !image_file) {
		link_mode = 1;
	} else if (narchive || nlib) {
		fprintf(stderr, "xcc: an archive and -l go with the link, not with %s " CC_DOC "\n",
		    want_tree ? "--tree" : exe_file ? "--exe" : want_code == 2 ? "--lisp" : "--bitcode");
		return 2;
	}
	/* the link: -lNAME of the C library is xcc's own; another is libNAME.a of xcc's objects in a -L directory */
	for (i = 0; link_mode && i < nlib; i++) {
		char *p;

		if (cc_libc_part(lib[i]))
			continue;
		p = cc_find_lib(lib[i], libdir, nlibdir);
		if (p == NULL) {
			fprintf(stderr, "xcc: -l%s: no lib%s.a in the -L directories (%u): xcc links its own C library (-lc, "
			    "-lm, -lpthread, -lrt) and archives of its own objects only " CC_DOC "\n", lib[i], lib[i],
			    nlibdir);
			return 2;
		}
		archive[narchive++] = p;
	}
	/* the link: each archive's members, every one an object of xcc */
	for (i = 0; link_mode && i < narchive; i++) {
		struct cc_member *m;
		uint32_t n, k;
		struct sbuf err = {0};

		if (!cc_ar_read(archive[i], &m, &n, &err)) {
			fprintf(stderr, "%s\n", sb_str(&err));
			return 1;
		}
		member = xrealloc(member, (nmember + n + 1) * sizeof *member);
		for (k = 0; k < n; k++)
			member[nmember++] = m[k];
		free(m);
	}
	/* -mcpu=: on x86 -march= (README.md, "The CPU of the link"); elsewhere the core, whose cost model
	 * -mtune names unless it is given too, as GCC's AArch64 -mcpu ([GCC16]) */
	if (mcpu_given && tg->x86) {
		if (march_given == NULL)
			march_given = mcpu_given;
	} else if (mcpu_given && mtune_given == NULL) {
		mtune_given = mcpu_given;
	}
	/* the link's CPU: -march and -mtune as given, else the objects' (all the same), and -g of any */
	if (link_mode) {
		const char *om = NULL, *ot = NULL, *omp = NULL, *otp = NULL;
		uint32_t k;

		for (k = 0; k < npath + nmember; k++) {
			const char *pn = k < npath ? path[k] : member[k - npath].name;
			char *text = k < npath ? slurp(pn) : member[k - npath].text;
			struct objhead h;

			if (text == NULL || cc_object(text, &h) != 1) {
				if (k >= npath) {
					fprintf(stderr, "xcc: %s is not taken: a member that xcc -c did not write: xcc links "
					    "archives of its own objects only " CC_DOC "\n", pn);
					return 2;
				}
				if (k < npath)
					free(text);
				continue;
			}
			if (h.debug)
				debug_info = 1;
			if (h.march[0] && om == NULL) {
				om = xstrdup(h.march);
				omp = pn;
			} else if (h.march[0] && strcmp(om, h.march) != 0 && march_given == NULL) {
				fprintf(stderr, "xcc: %s is for -march=%s and %s for -march=%s: give the link one -march "
				    CC_DOC "\n", omp, om, pn, h.march);
				return 2;
			}
			if (h.mtune[0] && ot == NULL) {
				ot = xstrdup(h.mtune);
				otp = pn;
			} else if (h.mtune[0] && strcmp(ot, h.mtune) != 0 && mtune_given == NULL) {
				fprintf(stderr, "xcc: %s is for -mtune=%s and %s for -mtune=%s: give the link one -mtune "
				    CC_DOC "\n", otp, ot, pn, h.mtune);
				return 2;
			}
			if (k < npath)
				free(text);
		}
		if (march_given == NULL)
			march_given = om;
		if (mtune_given == NULL)
			mtune_given = ot;
	}
	/* the CPU of an x86 target, or of -march (refused for another target) */
	has_cpu = tg->x86 != 0;
	if (has_cpu || march_given) {
		struct sbuf err = {0};

		if (!cc_cpu_resolve(&cpu, march_given ? march_given : MARCH_DEFAULT, tg, &err)) {
			fprintf(stderr, "xcc: %s " CC_DOC "\n", sb_str(&err));
			return 2;
		}
		cc_cpu_defines(&cpudefs, &cpu, tg);
	}
#ifdef XCC_HOST_LINUX
	/* a C compiler's command line on Linux (C3; XCC_HOST_LINUX: tools/xcc/CMakeLists.txt, tools/dist/dist.sh):
	 * the link writes a Linux executable, whose system the program may ask for by GCC's macros ([GCC16]); not
	 * __gnu_linux__, as xcc's library is not glibc */
	if ((link_mode || want_c || want_e) && (tg->x86 || cc_link_target(tg)))
		sb_puts(&cpudefs, "#define __linux__ 1\n#define __linux 1\n#define __unix__ 1\n#define __unix 1\n"
		    "#define __ELF__ 1\n");
#endif
	if (has_cpu || mtune_given) {
		struct sbuf err = {0};

		if ((tune_model = cc_tune_model(mtune_given, &cpu, cc_model_isa(tg), &err)) == NULL) {
			fprintf(stderr, "xcc: %s, and the target is %s " CC_DOC "\n", sb_str(&err), tg->name);
			return 2;
		}
	}
	if (want_help_target) {
		cc_help_target(tg);
		return 0;
	}
	if (dry_run) {
		cc_print_steps(argc, argv);
		return 0;
	}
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
	} else if (link_mode) {
		/* a cc's link: the files and xcc's library, one program, to the image OUT.img in the native memory
		 * mode with no call of the host, then cbcaot makes the executable OUT of it (README.md, "The link") */
		const char *dir = cc_libc_dir();
		struct sbuf img = {0};

		if (native_memory) {
			fprintf(stderr, "xcc: the link takes xcc's own C library, not the host's: --native is for --exe "
			    "and --bitcode " CC_DOC "\n");
			return 2;
		}
		/* cbcaot writes an executable for x86-64, cbcaot_a64 one for AArch64 (N2) */
		if (!cc_link_target(tg)) {
			fprintf(stderr, "xcc: the link of a program for %s: cbcaot writes executables for x86-64 and "
			    "AArch64 only (N2) " CC_DOC "\n", tg->name);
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
		want_code = 1;
		to = NULL;
	} else if (no_libc) {
		fprintf(stderr, "xcc: -nostdlib goes with the link\n");
		return usage();
	}
	if ((npath == 0 && !link_mode) || (!want_tree && !want_code && !want_c && !want_e) || (want_tree && npath > 1))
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
	/* the compiler's own macros first (-std=, the CPU's): a -D or -U after them changes them; -include last */
	{
		struct sbuf all = {0};

		if (std_value)
			sb_printf(&all, "#undef __STDC_VERSION__\n#define __STDC_VERSION__ %s\n", std_value);
		sb_puts(&all, cpudefs.n ? sb_str(&cpudefs) : "");
		sb_puts(&all, defs.n ? sb_str(&defs) : "");
		sb_puts(&all, includes.n ? sb_str(&includes) : "");
		defs = all;
	}
	cf_pp_incdirs = incdir;
	u = xcalloc((size_t)npath + nmember + 1, sizeof *u);
	for (i = 0; i < npath + nmember; i++) {
		const char *pn = i < npath ? path[i] : member[i - npath].name;
		char *text = i < npath ? slurp(pn) : member[i - npath].text;
		struct objhead h;
		int obj;

		if (text == NULL) {
			fprintf(stderr, "xcc: cannot read %s\n", pn);
			return 1;
		}
		/* an object of xcc -c: its target and --native as this run's; its C has no macros left, so no -D
		 * or -U of this run applies to it */
		obj = cc_object(text, &h);
		if (obj < 0) {
			fprintf(stderr, "xcc: %s: the head of an object of another version of xcc\n", pn);
			return 1;
		}
		if (obj == 0 && (strcmp(cc_ext(pn), ".o") == 0 || strcmp(cc_ext(pn), ".obj") == 0)) {
			fprintf(stderr, "xcc: %s is not taken: an object that xcc -c did not write: xcc links its own "
			    "objects only " CC_DOC "\n", pn);
			return 2;
		}
		if (obj && want_c) {
			fprintf(stderr, "xcc: -c of %s, an object of xcc: there is nothing to compile\n", pn);
			return 2;
		}
		if (obj && strcmp(h.tg, tg->name) != 0) {
			fprintf(stderr, "xcc: %s is an object for the target %s, and this run's target is %s (-t)\n",
			    pn, h.tg, tg->name);
			return 1;
		}
		if (obj && h.native != native_memory) {
			fprintf(stderr, "xcc: %s is an object of xcc -c %s --native, and this run is %s it\n", pn,
			    h.native ? "with" : "without", native_memory ? "with" : "without");
			return 1;
		}
		cf_pp_object = obj;
		cf_pp_defines = obj == 0 && defs.n ? sb_str(&defs) : NULL;
		u[i] = xcalloc(1, sizeof *u[i]);
		/* -E: no parse; -c: the parse finds the errors before the object is written (it changes no
		 * token). No warnings of the files the link adds: the library's and the archives' */
		{
			int saved_inh = cc_warn.inhibit;
			if (link_mode && i >= nuser)
				cc_warn.inhibit = 1;
			if (!cf_preprocess(u[i], pn, text, tg) || (!want_e && !cf_parse(u[i]))) {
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
		if (want_e && !cc_unit(u[i], tg, pn, to))
			return 1;
		if (want_c && !cc_unit(u[i], tg, pn, to ? to : cc_with_ext(cc_base(pn), ".o")))
			return 1;
	}
	if (want_c || want_e)
		return 0;
	if (link_mode) {
		/* the archives' members that define a name the program uses and no other file defines, until none
		 * more is: each archive is a set of objects, read again until it gives no more ("group" order) */
		struct nameset defined = {0}, used = {0};
		uint8_t *taken = xcalloc((size_t)nmember + 1, 1);
		uint32_t nu = npath, k, more = 1;

		for (k = 0; k < npath; k++)
			unit_names(u[k], &defined, &used);
		while (more) {
			more = 0;
			for (k = 0; k < nmember; k++) {
				struct nameset d = {0};
				uint32_t j, want = 0;

				if (taken[k])
					continue;
				unit_names(u[npath + k], &d, NULL);
				for (j = 0; j < d.cap && !want; j++)
					want = d.v[j] && ns_has(&used, d.v[j]) && !ns_has(&defined, d.v[j]);
				if (want) {
					taken[k] = 1;
					more = 1;
					unit_names(u[npath + k], &defined, &used);
				}
				free(d.v);
			}
		}
		for (k = 0; k < nmember; k++)
			if (taken[k])
				u[nu++] = u[npath + k];
		if (debug_info)
			fprintf(stderr, "xcc: %s has no debug information: xcc writes no DWARF yet (C4) " CC_DOC "\n",
			    link_out);
		return code(u, nu, tg, base, 0, NULL) == 0 && cc_link_exec(exe_file, link_out, !tg->x86) ? 0 : 1;
	}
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
