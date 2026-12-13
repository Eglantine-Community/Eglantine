/* SPDX-License-Identifier: GPL-3.0-or-later
   sexp.h: a reader of the tree's Lisp for a machine's options (mopts.c) and --isa-list (isa.c). It reads what
   the files are written in, Common Lisp's syntax (CLHS 2, docs/refs.md [CLHS]), as data only: lists, atoms,
   strings, characters, and the prefixes ' ` , ,@ #' #+ #- #. kept as a node of their own. It evaluates nothing,
   and a reader macro it does not know is kept as an atom. Each node keeps its place in the text. */
#ifndef GUI_SEXP_H
#define GUI_SEXP_H

#include <stddef.h>

enum {
	SX_LIST,   /* ( ... ): kids */
	SX_VEC,    /* #( ... ) */
	SX_NUM,    /* 12, -3, 1.5d0, 2/3, #x1F, #b101 */
	SX_SYM,    /* foo, pkg:foo, |Foo Bar| */
	SX_KEY,    /* :foo */
	SX_STR,    /* "..." (text without the quotes, escapes kept) */
	SX_CHAR,   /* #\a, #\Space */
	SX_PREFIX  /* text the prefix (' ` , ,@ #' #+ #- #.), kids[0] what it prefixes (#+ #-: kids[0] the
		      feature, kids[1] the form) */
};

typedef struct Sx {
	int kind;
	char *text;      /* an atom's text; a prefix's characters; NULL for a list */
	struct Sx **kids;
	int n;
	int line;        /* the first line, from 1 */
	int off, end;    /* its bytes in the text: [off, end) */
} Sx;

typedef struct SxFile SxFile;

/* every top-level form of TEXT (LEN bytes), kept with the text; NULL never (an unclosed form ends at the end) */
SxFile *sx_read(const char *text, size_t len);
SxFile *sx_read_file(const char *path); /* NULL: the file cannot be read */
void sx_free(SxFile *f);
int sx_count(const SxFile *f);
Sx *sx_form(const SxFile *f, int i);
const char *sx_text(const SxFile *f); /* the text read */
/* the top-level form that has line LINE (from 1), or -1 */
int sx_form_at_line(const SxFile *f, int line);

/* a list's head symbol in lower case without its package (\"isa.a64::defa64\" -> \"defa64\"), or NULL */
const char *sx_head(const Sx *x, char *buf, size_t size);
/* whether X is a symbol (any package) named NAME, case ignored */
int sx_is(const Sx *x, const char *name);
/* a symbol's name without its package, lower case */
void sx_name(const Sx *x, char *buf, size_t size);

/* the definitions in the tree: every "(def... NAME" at the start of a line of a .lisp file under SRC/src (defun,
   defmacro, defvar, defa64 and every other definer), read once on the first call. The definition of NAME (any
   package, case ignored): its file under src/ and its line; of several, the one in the file NEAR (a path under
   src/, or NULL), else in NEAR's folder, else the first. 0 when there is none */
int sx_find_def(const char *src, const char *name, const char *near, char *file, size_t fsize, int *line);

/* whether NAME is defined by a DEFMACRO (or a DEFINE-...-MACRO) in the tree (the same index) */
int sx_is_macro(const char *src, const char *name);

#endif
