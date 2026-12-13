/* SPDX-License-Identifier: GPL-3.0-or-later
   mopts.h: a console's own options, read from its description before its kit is made. The one source is the
   machine's DEFINE-MACHINE-OPTIONS form in src/sys/<machine>/main.lisp (src/run/machine.lisp, cli.lisp's forms);
   this reads it as data (sexp.h) and keeps the branch of each BUILD-CASE that the build's switches take, and
   expands the machine's own macros of the form (defmacro NAME (&rest MORE) `(define-machine-options ... ,@MORE)).
   It evaluates nothing else: a form it cannot read is refused with its reason. */
#ifndef GUI_MOPTS_H
#define GUI_MOPTS_H

#include <stddef.h>

enum { MO_PATH, MO_FLAG, MO_OTHER }; /* a file or a folder; on or off; a number, a word, a run of paths ... */
enum { MO_NEEDS_MLE = 1, MO_NEEDS_LLE = 2 };
enum { MO_PICK_FILE = 0, MO_PICK_DIR = 1, MO_PICK_EITHER = 2 };

typedef struct {
	char name[32], meta[32], what[512];
	int kind, needs; /* needs: the MO_NEEDS_ bits of its :needs */
} MOpt;

typedef struct {
	MOpt *v;
	int n;
} MOpts;

/* the build's switches that are on, from a build.lisp (cmake/switch.cmake writes <build>/gen/build.lisp): their
   names without the colon, a NULL-ended array in *FEAT -> their number, or -1 when the file has none */
int mopts_features(const char *build_lisp, char ***feat);
void mopts_features_free(char **feat);
/* MACHINE's own options in the tree SRC for a build with the switches FEAT -> 0, or -1 with the reason in ERR */
int mopts_read(const char *src, const char *machine, char *const *feat, MOpts *out, char *err, size_t errsz);
void mopts_free(MOpts *o);
/* the MO_NEEDS_ bit of a mode's name (hle: 0) */
int mopts_mode_bit(const char *mode);
/* whether a path option picks a file, a folder, or either (MO_PICK_*) */
int mopts_path_pick(const MOpt *o);

#endif
