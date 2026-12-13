/* SPDX-License-Identifier: GPL-3.0-or-later
   isa.h: --isa-list's reading of src/isa/<isa>: its instructions, each with its encoding and its behaviour, read
   from the Lisp the way its definer's macro builds them. Nothing of an ISA is written here.

   Every instruction of the tree ends in core/isa.lisp's (DEFINSN isa name encoding options-and-body...), whose
   ENCODING is a string of fixed bits (0 1, . and - free) and fields (name:width), MSB first (PARSE-ENCODING).
   An ISA's own definers reach it in a few ways, each read from the macro's own definition:
   - the encoding passed through: (defmacro defpica (name encoding &rest b) `(definsn pica ,name ,encoding ,@b));
   - the encoding from a table: a definer of the table (defa64enc NAME "..."), whose macro keeps (list ',name
     ,encoding ...) in a variable, and the instruction's definer, whose macro takes its encoding from a function
     of that variable by the instruction's name (`(definsn a64 ,name ,(a64-encoding name) ...)`, or a variable
     bound to such a call, or (second e) of an entry such a call found);
   - a definer that expands to another definer with its own arguments (defx86 to defx86-in).
   Two of A64's definers are read by recipes written from their macros (defa.lisp): DEFA64X (an encoding with
   bits fixed, A64-ENCODING-WITH) and DEFA64W (the names base-32 and base-64).
   An encoding the GUI cannot read this way (computed by a function of other arguments) is marked "unread", with
   the reason; so is an ISA with no instruction definitions. Bits are never guessed. */
#ifndef GUI_ISA_H
#define GUI_ISA_H

#include "sexp.h"

typedef struct {
	char name[64];      /* the instruction, lower case */
	char definer[48];   /* the macro that defines it (defa64, definsn...) */
	int file;           /* in Isa's files */
	int line;
	char section[96];   /* the ";;; ---- section ----" over it in its file, or "" */
	char enc[640];      /* its encoding string, or "" when unread */
	char models[160];   /* the table entry's models (:in ...) when the table has several of its name, or "" */
	int nenc;           /* the table's entries of its name (several: one a model or a group of models) */
	char unread[200];   /* why its encoding is not read, or "" */
	char doc[200];      /* its :doc, or "" */
	const Sx *form;     /* its definition */
	int body;           /* the first form of its behaviour in form's kids (after the name, the arguments the
			       definer takes and the options), form->n when it has none */
} IsaEntry;

typedef struct {
	char name[32];      /* src/isa/<name> */
	char title[160];    /* its README's first heading */
	char unread[256];   /* why no instruction could be read, or "" */
	int widths[8], nwidths; /* the widths of its DEFISAs, when written as numbers */
	char (*files)[128]; /* its Lisp files under src/, as read */
	SxFile **sx;
	int nfiles;
	IsaEntry *v;
	int n, nread;       /* the entries, those whose encoding is read */
	char notes[1024];   /* what the reader found: its definers and how each was read */
} Isa;

/* the folders of SRC/src/isa, sorted: their count */
int isa_names(const char *src, char (**names)[32]);
/* read src/isa/NAME: 0, or -1 when it has no folder */
int isa_load(const char *src, const char *name, Isa *out);
void isa_free(Isa *isa);

/* an encoding's parts, MSB first: a run of fixed or free bits, or a field */
typedef struct {
	int hi, lo;        /* its bits */
	char name[40];     /* a field's name, or "" */
	char bits[64];     /* a run's bits as written (0 1 . -), or "" */
} EncPart;

/* ENC's parts into OUT (at most MAX); the width; -1 for a character PARSE-ENCODING refuses */
int enc_parse(const char *enc, EncPart *out, int max, int *nparts);

#endif
