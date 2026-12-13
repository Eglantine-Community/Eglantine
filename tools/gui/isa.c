/* SPDX-License-Identifier: GPL-3.0-or-later
   isa.c: --isa-list's reading of src/isa/<isa> (isa.h). */
#include "port.h"
#include "isa.h"
#include "cmk.h"

#include <ctype.h>
#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/stat.h>

/* ---- the forms ---- */

static int is_sym(const Sx *x, const char *name) { return sx_is(x, name); }

/* ,X: X; else NULL */
static const Sx *comma(const Sx *x)
{
	return x && x->kind == SX_PREFIX && !strcmp(x->text, ",") && x->n ? x->kids[0] : NULL;
}

static const char *head(const Sx *x, char *buf, size_t n) { return sx_head(x, buf, n); }

static void name_of(const Sx *x, char *buf, size_t n) { sx_name(x, buf, n); }

/* whether X has the symbol NAME anywhere in it */
static int has_sym(const Sx *x, const char *name)
{
	if (!x)
		return 0;
	if (x->kind == SX_SYM)
		return is_sym(x, name);
	for (int i = 0; i < x->n; i++)
		if (has_sym(x->kids[i], name))
			return 1;
	return 0;
}

/* a form's text, its first N bytes on one line */
static void form_text(const SxFile *f, const Sx *x, char *out, size_t size)
{
	const char *t = sx_text(f);
	size_t k = 0;
	for (int i = x->off; i < x->end && k + 4 < size; i++) {
		char c = t[i];
		if (c == '\n' || c == '\t')
			c = ' ';
		if (c == ' ' && k && out[k - 1] == ' ')
			continue;
		out[k++] = c;
	}
	if (x->end - x->off > (int)size - 4 && k + 4 >= size)
		strcpy(out + k, "...");
	else
		out[k] = 0;
}

/* ---- the macros and functions of an ISA ---- */

enum { ENC_NONE, ENC_ARG, ENC_TABLE, ENC_LITERAL, ENC_A64X, ENC_A64W };

typedef struct {
	char name[64];
	char params[16][48]; /* the required arguments, then the &key ones after a "&key" entry */
	int nreq, nparams;
	const Sx *form;
	int file;
	/* a table's definer: the variable, the arguments of the name and of the encoding */
	char tvar[64];
	int tname, tenc;
	/* an instruction's definer */
	int insn, how, name_at, enc_at; /* how: ENC_*; the arguments that are the name, the encoding (ENC_ARG) */
	int more[3], nmore;              /* a definer that expands to several: the other arguments that are names */
	char table[64];                  /* ENC_TABLE: the variable */
	char why[200];                   /* ENC_NONE: why the encoding is not read */
} Mac;

typedef struct {
	char name[64];
	const Sx *form;
	char tvar[64]; /* the table it reads, or "" */
	int enc;       /* 1: it gives the encoding string ((second ...)), 0: the table's entry */
} Fun;

typedef struct {
	char var[64];
	char name[64];
	char enc[640];
	char models[160];
	int used;
} TabEnt;

typedef struct {
	Mac *m;
	int nm;
	Fun *f;
	int nf;
	TabEnt *t;
	int nt;
} Lex;

static int param_index(const Mac *m, const Sx *x)
{
	if (!x || x->kind != SX_SYM)
		return -1;
	char n[64];
	name_of(x, n, sizeof n);
	for (int i = 0; i < m->nreq; i++)
		if (!strcmp(m->params[i], n))
			return i;
	return -1;
}

static Mac *find_mac(Lex *lx, const char *name)
{
	for (int i = 0; i < lx->nm; i++)
		if (!strcmp(lx->m[i].name, name))
			return &lx->m[i];
	return NULL;
}

static Fun *find_fun(Lex *lx, const char *name)
{
	for (int i = 0; i < lx->nf; i++)
		if (!strcmp(lx->f[i].name, name))
			return &lx->f[i];
	return NULL;
}

/* the top-level forms, and those in progn, eval-when, locally and macrolet, to FN */
typedef void (*Visit)(void *ctx, int file, const Sx *x);

static void walk(const Sx *x, int file, Visit fn, void *ctx)
{
	char h[64];
	if (!head(x, h, sizeof h)) {
		if (x->kind == SX_PREFIX && x->text[0] == '#' && x->n > 1) /* #+feature form */
			walk(x->kids[1], file, fn, ctx);
		return;
	}
	if (!strcmp(h, "progn") || !strcmp(h, "locally")) {
		for (int i = 1; i < x->n; i++)
			walk(x->kids[i], file, fn, ctx);
		return;
	}
	if (!strcmp(h, "eval-when") || !strcmp(h, "macrolet")) {
		for (int i = 2; i < x->n; i++)
			walk(x->kids[i], file, fn, ctx);
		return;
	}
	fn(ctx, file, x);
}

static void collect(void *ctx, int file, const Sx *x)
{
	Lex *lx = ctx;
	char h[64];
	head(x, h, sizeof h);
	if (!strcmp(h, "defmacro") && x->n > 2 && x->kids[1]->kind == SX_SYM && x->kids[2]->kind == SX_LIST) {
		lx->m = xrealloc(lx->m, (size_t)(lx->nm + 1) * sizeof *lx->m);
		Mac *m = &lx->m[lx->nm++];
		memset(m, 0, sizeof *m);
		name_of(x->kids[1], m->name, sizeof m->name);
		m->form = x;
		m->file = file;
		const Sx *ll = x->kids[2];
		int req = 1;
		for (int i = 0; i < ll->n && m->nparams < 16; i++) {
			const Sx *p = ll->kids[i];
			char n[48] = "";
			if (p->kind == SX_SYM)
				name_of(p, n, sizeof n);
			else if (p->kind == SX_LIST && p->n && p->kids[0]->kind == SX_SYM && !req)
				name_of(p->kids[0], n, sizeof n);
			if (n[0] == '&') {
				req = 0;
				if (!strcmp(n, "&key"))
					snprintf(m->params[m->nparams++], sizeof m->params[0], "&key");
				continue;
			}
			snprintf(m->params[m->nparams++], sizeof m->params[0], "%s", n); /* "" for a destructured one */
			if (req)
				m->nreq++;
		}
	} else if (!strcmp(h, "defun") && x->n > 2 && x->kids[1]->kind == SX_SYM) {
		lx->f = xrealloc(lx->f, (size_t)(lx->nf + 1) * sizeof *lx->f);
		Fun *f = &lx->f[lx->nf++];
		memset(f, 0, sizeof *f);
		name_of(x->kids[1], f->name, sizeof f->name);
		f->form = x;
	}
}

/* the list (list ',P ,Q ...) under X, P and Q arguments of M: its place in *IDX */
static const Sx *table_list(const Mac *m, const Sx *x, int *pn, int *pe)
{
	if (!x)
		return NULL;
	if (x->kind == SX_LIST && x->n >= 3 && is_sym(x->kids[0], "list")) {
		const Sx *q = x->kids[1];
		if (q->kind == SX_PREFIX && !strcmp(q->text, "'") && q->n && comma(q->kids[0])) {
			int a = param_index(m, comma(q->kids[0])), b = param_index(m, comma(x->kids[2]));
			if (a >= 0 && b >= 0) {
				*pn = a, *pe = b;
				return x;
			}
		}
	}
	for (int i = 0; i < x->n; i++) {
		const Sx *r = table_list(m, x->kids[i], pn, pe);
		if (r)
			return r;
	}
	return NULL;
}

/* a table's definer: (setq *V* ... (list ',name ,encoding ...) ...) or (push (list ...) *V*) in its body */
static int find_table(Mac *m, const Sx *x)
{
	if (!x)
		return 0;
	char h[32];
	if (head(x, h, sizeof h) && ((!strcmp(h, "setq") && x->n == 3) || (!strcmp(h, "push") && x->n == 3))) {
		const Sx *var = !strcmp(h, "setq") ? x->kids[1] : x->kids[2], *val = !strcmp(h, "setq") ? x->kids[2] : x->kids[1];
		int pn, pe;
		if (var->kind == SX_SYM && var->text[0] == '*' && table_list(m, val, &pn, &pe)) {
			name_of(var, m->tvar, sizeof m->tvar);
			m->tname = pn, m->tenc = pe;
			return 1;
		}
	}
	for (int i = 0; i < x->n; i++)
		if (find_table(m, x->kids[i]))
			return 1;
	return 0;
}

/* the list headed by symbol NAME under X */
static const Sx *find_call(const Sx *x, const char *name)
{
	if (!x)
		return NULL;
	if (x->kind == SX_LIST && x->n && is_sym(x->kids[0], name))
		return x;
	for (int i = 0; i < x->n; i++) {
		const Sx *r = find_call(x->kids[i], name);
		if (r)
			return r;
	}
	return NULL;
}

/* the lists headed by NAME under X, at most MAX of them */
static int find_calls(const Sx *x, const char *name, const Sx **out, int max)
{
	if (!x || max <= 0)
		return 0;
	if (x->kind == SX_LIST && x->n && is_sym(x->kids[0], name)) {
		out[0] = x;
		return 1;
	}
	int n = 0;
	for (int i = 0; i < x->n && n < max; i++)
		n += find_calls(x->kids[i], name, out + n, max - n);
	return n;
}

/* the form VAR is bound to in X: (VAR form) in a let, or "for VAR = form" in a loop */
static const Sx *binding(const Sx *x, const char *var)
{
	if (!x)
		return NULL;
	if (x->kind != SX_LIST) {
		for (int i = 0; i < x->n; i++) {
			const Sx *r = binding(x->kids[i], var);
			if (r)
				return r;
		}
		return NULL;
	}
	if (x->n == 2 && is_sym(x->kids[0], var) && x->kids[1]->kind == SX_LIST)
		return x->kids[1];
	for (int i = 0; i + 2 < x->n; i++)
		if (is_sym(x->kids[i], var) && is_sym(x->kids[i + 1], "=") && x->kids[i + 2]->kind == SX_LIST &&
		    i > 0 && (is_sym(x->kids[i - 1], "for") || is_sym(x->kids[i - 1], "and")))
			return x->kids[i + 2];
	for (int i = 0; i < x->n; i++) {
		const Sx *r = binding(x->kids[i], var);
		if (r)
			return r;
	}
	return NULL;
}

/* CALL a call of an accessor of a table with the name argument of M among its arguments: the accessor */
static Fun *accessor_call(Lex *lx, const Mac *m, const Sx *call)
{
	char h[64];
	if (!head(call, h, sizeof h))
		return NULL;
	Fun *f = find_fun(lx, h);
	if (!f || !f->tvar[0])
		return NULL;
	for (int i = 1; i < call->n; i++)
		if (param_index(m, call->kids[i]) == m->name_at)
			return f;
	return NULL;
}

/* how instruction definer M's DEFINSN form D gets its encoding */
static void read_definsn(Lex *lx, const SxFile *f, Mac *m, const Sx *d)
{
	m->insn = 1;
	m->name_at = param_index(m, comma(d->kids[2]));
	char t[160];
	if (m->name_at < 0) {
		form_text(f, d->kids[2], t, sizeof t);
		snprintf(m->why, sizeof m->why, "its names are made by %s", t);
		m->how = ENC_NONE;
		m->name_at = -1;
		return;
	}
	const Sx *e = d->kids[3], *v = comma(e);
	if (!v && e->kind == SX_STR) {
		m->how = ENC_LITERAL;
		return;
	}
	int k = param_index(m, v);
	if (k >= 0) {
		m->how = ENC_ARG, m->enc_at = k;
		return;
	}
	Fun *acc = NULL;
	int need_entry = 0;
	const Sx *call = v;
	if (v && v->kind == SX_LIST && v->n == 2 && is_sym(v->kids[0], "second"))
		call = v->kids[1], need_entry = 1;
	if (call && call->kind == SX_SYM) {
		char vn[64];
		name_of(call, vn, sizeof vn);
		const Sx *b = binding(m->form, vn);
		if (!b && !need_entry) {
			/* (destructuring-bind (name encoding ...) E ...): the second of an entry */
			const Sx *db[8];
			int nd = find_calls(m->form, "destructuring-bind", db, 8);
			for (int i = 0; i < nd && !b; i++)
				if (db[i]->n > 2 && db[i]->kids[1]->kind == SX_LIST && db[i]->kids[1]->n > 1 &&
				    is_sym(db[i]->kids[1]->kids[1], vn)) {
					const Sx *ex = db[i]->kids[2];
					if (ex->kind == SX_SYM) {
						char en[64];
						name_of(ex, en, sizeof en);
						ex = binding(m->form, en);
					}
					b = ex, need_entry = 1;
				}
		}
		call = b;
	}
	if (call && call->kind == SX_LIST)
		acc = accessor_call(lx, m, call);
	if (acc && acc->enc != need_entry) {
		m->how = ENC_TABLE;
		snprintf(m->table, sizeof m->table, "%s", acc->tvar);
		return;
	}
	form_text(f, e, t, sizeof t);
	snprintf(m->why, sizeof m->why, "its encoding is %s, computed from its other arguments", t);
	m->how = ENC_NONE;
}

/* ---- the encodings ---- */

int enc_parse(const char *enc, EncPart *out, int max, int *nparts)
{
	/* the width first: the sum of the tokens */
	int width = 0, n = 0;
	const char *s = enc;
	for (int pass = 0; pass < 2; pass++) {
		int pos = width;
		s = enc;
		n = 0;
		while (*s) {
			while (*s == ' ' || *s == '\t' || *s == '|')
				s++;
			if (!*s)
				break;
			const char *b = s;
			while (*s && *s != ' ' && *s != '\t' && *s != '|')
				s++;
			const char *colon = memchr(b, ':', (size_t)(s - b));
			int w;
			if (colon) {
				w = atoi(colon + 1);
				if (w <= 0)
					return -1;
			} else {
				w = (int)(s - b);
				for (const char *c = b; c < s; c++)
					if (!strchr("01.-", *c))
						return -1;
			}
			if (pass == 0) {
				width += w;
				continue;
			}
			if (n < max) {
				EncPart *p = &out[n];
				memset(p, 0, sizeof *p);
				p->hi = pos - 1, p->lo = pos - w;
				if (colon)
					snprintf(p->name, sizeof p->name, "%.*s", (int)(colon - b), b);
				else
					snprintf(p->bits, sizeof p->bits, "%.*s", (int)(s - b), b);
				n++;
			}
			pos -= w;
		}
	}
	*nparts = n < max ? n : max;
	return width;
}

/* NAME's encoding with BITS fixed, as defa.lisp's A64-ENCODING-WITH makes it: each (bit value) of FIXES fixes a
   free bit ('.' or '-') or a one-bit field; anything else is an error there, and unread here */
static int a64_with(const char *base, const Sx *fixes, char *out, size_t size, char *why, size_t wsize)
{
	int fb[64], fv[64], nf = 0;
	for (int i = 0; fixes && i < fixes->n && nf < 64; i++) {
		const Sx *p = fixes->kids[i];
		if (p->kind != SX_LIST || p->n != 2 || p->kids[0]->kind != SX_NUM || p->kids[1]->kind != SX_NUM) {
			snprintf(why, wsize, "a fix that is not (bit value) numbers");
			return 0;
		}
		fb[nf] = atoi(p->kids[0]->text), fv[nf] = atoi(p->kids[1]->text), nf++;
	}
	int pos = 32;
	size_t k = 0;
	out[0] = 0;
	const char *s = base;
	while (*s) {
		while (*s == ' ')
			s++;
		if (!*s)
			break;
		const char *b = s;
		while (*s && *s != ' ')
			s++;
		char tok[128];
		snprintf(tok, sizeof tok, "%.*s", (int)(s - b), b);
		char *colon = strchr(tok, ':');
		if (colon) {
			int w = atoi(colon + 1), fixed = -1;
			for (int i = 0; i < nf; i++)
				if (fb[i] == pos - 1)
					fixed = i;
			if (fixed >= 0 && w != 1) {
				snprintf(why, wsize, "bit %d is in the field %s", fb[fixed], tok);
				return 0;
			}
			if (fixed >= 0)
				snprintf(tok, sizeof tok, "%d", fv[fixed]);
			pos -= w;
		} else {
			int len = (int)strlen(tok);
			for (int c = 0; c < len; c++)
				for (int i = 0; i < nf; i++)
					if (fb[i] == pos - 1 - c) {
						if (tok[c] != '.' && tok[c] != '-') {
							snprintf(why, wsize, "bit %d is fixed already", fb[i]);
							return 0;
						}
						tok[c] = fv[i] ? '1' : '0';
					}
			pos -= len;
		}
		k += (size_t)snprintf(out + k, k < size ? size - k : 0, "%s%s", k ? " " : "", tok);
	}
	if (pos != 0) {
		snprintf(why, wsize, "the encoding is not 32 bits");
		return 0;
	}
	return k < size;
}

/* ---- loading ---- */

static int cmp_path(const void *a, const void *b) { return strcmp(*(char *const *)a, *(char *const *)b); }

static void files_in(const char *dir, const char *rel, char ***v, int *n)
{
	DIR *d = opendir(dir);
	if (!d)
		return;
	struct dirent *e;
	while ((e = readdir(d))) {
		if (e->d_name[0] == '.')
			continue;
		char p[4096], r[512];
		snprintf(p, sizeof p, "%s/%s", dir, e->d_name);
		snprintf(r, sizeof r, "%s/%s", rel, e->d_name);
		size_t l = strlen(e->d_name);
		struct stat st;
		if (l > 5 && !strcmp(e->d_name + l - 5, ".lisp")) {
			*v = xrealloc(*v, (size_t)(*n + 1) * sizeof **v);
			(*v)[(*n)++] = xstrdup(r);
		} else if (!stat(p, &st) && S_ISDIR(st.st_mode)) {
			files_in(p, r, v, n);
		}
	}
	closedir(d);
}

int isa_names(const char *src, char (**names)[32])
{
	char dir[4096];
	snprintf(dir, sizeof dir, "%s/src/isa", src);
	DIR *d = opendir(dir);
	char **v = NULL;
	int n = 0;
	struct dirent *e;
	while (d && (e = readdir(d))) {
		char p[4400];
		struct stat st;
		snprintf(p, sizeof p, "%s/%s", dir, e->d_name);
		if (e->d_name[0] != '.' && !stat(p, &st) && S_ISDIR(st.st_mode) && strlen(e->d_name) < 32) {
			v = xrealloc(v, (size_t)(n + 1) * sizeof *v);
			v[n++] = xstrdup(e->d_name);
		}
	}
	if (d)
		closedir(d);
	if (n)
		qsort(v, (size_t)n, sizeof *v, cmp_path);
	*names = xmalloc((size_t)(n ? n : 1) * sizeof **names);
	for (int i = 0; i < n; i++) {
		snprintf((*names)[i], 32, "%s", v[i]);
		free(v[i]);
	}
	free(v);
	return n;
}

typedef struct {
	Isa *isa;
	Lex *lx;
	int pass;
} Ctx;

/* the ";;; ---- X ----" heading over the byte OFF of file F, or "" */
static void section_at(const SxFile *f, int off, char *out, size_t size)
{
	const char *t = sx_text(f);
	out[0] = 0;
	const char *best = NULL;
	for (const char *s = t; s && s < t + off; s = strchr(s, '\n'), s = s ? s + 1 : NULL)
		if (!strncmp(s, ";;; --", 6) || !strncmp(s, ";;;; --", 7))
			best = s;
	if (!best)
		return;
	const char *b = best;
	while (*b == ';' || *b == ' ' || *b == '-')
		b++;
	const char *e = strchr(b, '\n');
	if (!e)
		e = b + strlen(b);
	while (e > b && (e[-1] == '-' || e[-1] == ' ' || e[-1] == '\r'))
		e--;
	snprintf(out, size, "%.*s", (int)(e - b), b);
}

/* the table entries: uses of the tables' definers */
static void tables(void *ctx, int file, const Sx *x)
{
	Ctx *c = ctx;
	Lex *lx = c->lx;
	char h[64];
	head(x, h, sizeof h);
	if (!strcmp(h, "defisa")) {
		for (int i = 2; i + 1 < x->n; i++)
			if (x->kids[i]->kind == SX_KEY && !strcasecmp(x->kids[i]->text, ":width") && x->kids[i + 1]->kind == SX_NUM) {
				int w = atoi(x->kids[i + 1]->text), dup = 0;
				for (int k = 0; k < c->isa->nwidths; k++)
					dup |= c->isa->widths[k] == w;
				if (!dup && c->isa->nwidths < 8)
					c->isa->widths[c->isa->nwidths++] = w;
			}
		return;
	}
	Mac *m = find_mac(lx, h);
	if (!m || !m->tvar[0])
		return;
	if (x->n <= 1 + m->tname || x->n <= 1 + m->tenc)
		return;
	const Sx *nm = x->kids[1 + m->tname], *en = x->kids[1 + m->tenc];
	if (nm->kind != SX_SYM || en->kind != SX_STR)
		return;
	lx->t = xrealloc(lx->t, (size_t)(lx->nt + 1) * sizeof *lx->t);
	TabEnt *t = &lx->t[lx->nt++];
	memset(t, 0, sizeof *t);
	snprintf(t->var, sizeof t->var, "%s", m->tvar);
	name_of(nm, t->name, sizeof t->name);
	snprintf(t->enc, sizeof t->enc, "%s", en->text);
	for (int i = 1 + m->nreq; i + 1 < x->n; i++)
		if (x->kids[i]->kind == SX_KEY && !strcasecmp(x->kids[i]->text, ":in")) {
			const SxFile *f = c->isa->sx[file];
			form_text(f, x->kids[i + 1], t->models, sizeof t->models);
		}
	(void)file;
}

static IsaEntry *entry_add(Isa *isa)
{
	isa->v = xrealloc(isa->v, (size_t)(isa->n + 1) * sizeof *isa->v);
	IsaEntry *e = &isa->v[isa->n++];
	memset(e, 0, sizeof *e);
	return e;
}

/* the encoding of NAME in TABLE into E: the last entry of its name (a later one replaces it, as the definers'
   tables do), all of them counted */
static void from_table(Lex *lx, const char *table, const char *name, IsaEntry *e)
{
	int last = -1;
	e->nenc = 0;
	for (int i = 0; i < lx->nt; i++)
		if (!strcmp(lx->t[i].var, table) && !strcmp(lx->t[i].name, name))
			last = i, e->nenc++, lx->t[i].used = 1;
	if (last < 0) {
		const char *def = "its table's definer";
		for (int i = 0; i < lx->nm; i++)
			if (!strcmp(lx->m[i].tvar, table))
				def = lx->m[i].name;
		snprintf(e->unread, sizeof e->unread,
			 "no (%s %s \"...\") in the tree: its entry of %s is made by a macro the GUI does not run", def,
			 name, table);
		return;
	}
	snprintf(e->enc, sizeof e->enc, "%s", lx->t[last].enc);
	snprintf(e->models, sizeof e->models, "%s", lx->t[last].models);
}

static void entry_doc(IsaEntry *e, const Sx *x, int from)
{
	int i = from;
	for (; i < x->n; i++) {
		const Sx *o = x->kids[i];
		if (o->kind != SX_LIST || !o->n || o->kids[0]->kind != SX_KEY)
			break;
		if (!strcasecmp(o->kids[0]->text, ":doc") && o->n > 1 && o->kids[1]->kind == SX_STR)
			snprintf(e->doc, sizeof e->doc, "%s", o->kids[1]->text);
	}
	e->body = i;
}

static void one_insn(Ctx *c, int file, const Sx *x, Mac *m, const Sx *nm);

/* the instructions: uses of the instruction definers, and DEFINSN itself */
static void insns(void *ctx, int file, const Sx *x)
{
	Ctx *c = ctx;
	Lex *lx = c->lx;
	Isa *isa = c->isa;
	char h[64];
	head(x, h, sizeof h);
	const SxFile *f = isa->sx[file];
	if (!strcmp(h, "definsn")) {
		if (x->n < 4 || x->kids[2]->kind != SX_SYM)
			return;
		IsaEntry *e = entry_add(isa);
		snprintf(e->definer, sizeof e->definer, "definsn");
		name_of(x->kids[2], e->name, sizeof e->name);
		e->file = file, e->line = x->line, e->form = x;
		if (x->kids[3]->kind == SX_STR)
			snprintf(e->enc, sizeof e->enc, "%s", x->kids[3]->text);
		else {
			char t[160];
			form_text(f, x->kids[3], t, sizeof t);
			snprintf(e->unread, sizeof e->unread, "the encoding is %s, not a string", t);
		}
		entry_doc(e, x, 4);
		return;
	}
	Mac *m = find_mac(lx, h);
	if (!m || !m->insn || m->name_at < 0 || x->n <= 1 + m->name_at)
		return;
	if (m->how == ENC_A64W) {
		/* (defa64w base (w) body...): base-32 and base-64 (defa.lisp) */
		if (x->n < 3 || x->kids[1]->kind != SX_SYM)
			return;
		char base[64];
		name_of(x->kids[1], base, sizeof base);
		for (int wd = 32; wd <= 64; wd += 32) {
			IsaEntry *e = entry_add(isa);
			snprintf(e->definer, sizeof e->definer, "%s", m->name);
			snprintf(e->name, sizeof e->name, "%.56s-%d", base, wd);
			e->file = file, e->line = x->line, e->form = x;
			from_table(lx, m->table, e->name, e);
			entry_doc(e, x, 3);
		}
		return;
	}
	for (int k = 0; k < m->nmore; k++)
		if (x->n > 1 + m->more[k] && x->kids[1 + m->more[k]]->kind == SX_SYM && !sx_is(x->kids[1 + m->more[k]], "nil"))
			one_insn(c, file, x, m, x->kids[1 + m->more[k]]);
	one_insn(c, file, x, m, x->kids[1 + m->name_at]);
}

/* an instruction NM of the definer M's use X */
static void one_insn(Ctx *c, int file, const Sx *x, Mac *m, const Sx *nm)
{
	Lex *lx = c->lx;
	Isa *isa = c->isa;
	const SxFile *f = isa->sx[file];
	if (nm->kind != SX_SYM || sx_is(nm, "nil"))
		return;
	IsaEntry *e = entry_add(isa);
	snprintf(e->definer, sizeof e->definer, "%s", m->name);
	name_of(nm, e->name, sizeof e->name);
	e->file = file, e->line = x->line, e->form = x;
	entry_doc(e, x, 1 + m->nreq);
	char t[160];
	switch (m->how) {
	case ENC_ARG:
		if (x->n > 1 + m->enc_at && x->kids[1 + m->enc_at]->kind == SX_STR)
			snprintf(e->enc, sizeof e->enc, "%s", x->kids[1 + m->enc_at]->text);
		else if (x->n > 1 + m->enc_at) {
			form_text(f, x->kids[1 + m->enc_at], t, sizeof t);
			snprintf(e->unread, sizeof e->unread, "the encoding is %s, not a string", t);
		}
		break;
	case ENC_TABLE: from_table(lx, m->table, e->name, e); break;
	case ENC_A64X: {
		/* (defa64x name base ((bit value) ...) body...) */
		IsaEntry tmp = {0};
		char base[64];
		if (x->n < 4 || x->kids[2]->kind != SX_SYM)
			break;
		name_of(x->kids[2], base, sizeof base);
		from_table(lx, m->table, base, &tmp);
		if (!tmp.enc[0]) {
			snprintf(e->unread, sizeof e->unread, "%s", tmp.unread);
			break;
		}
		char why[160];
		if (!a64_with(tmp.enc, x->kids[3], e->enc, sizeof e->enc, why, sizeof why)) {
			e->enc[0] = 0;
			snprintf(e->unread, sizeof e->unread, "A64-ENCODING-WITH %s: %s", base, why);
		}
		snprintf(e->models, sizeof e->models, "%s with bits fixed", base);
		break;
	}
	default: snprintf(e->unread, sizeof e->unread, "%s: %s", m->name, m->why); break;
	}
}

int isa_load(const char *src, const char *name, Isa *isa)
{
	memset(isa, 0, sizeof *isa);
	snprintf(isa->name, sizeof isa->name, "%s", name);
	char dir[4096], rd[4200];
	snprintf(dir, sizeof dir, "%s/src/isa/%s", src, name);
	struct stat st;
	if (stat(dir, &st) || !S_ISDIR(st.st_mode))
		return -1;
	/* the README's first heading */
	snprintf(rd, sizeof rd, "%s/README.md", dir);
	FILE *rf = fopen(rd, "r");
	char line[512];
	while (rf && fgets(line, sizeof line, rf))
		if (line[0] == '#' && line[1] == ' ') {
			line[strcspn(line, "\r\n")] = 0;
			const char *t = line + 2, *c = strstr(t, ": ");
			snprintf(isa->title, sizeof isa->title, "%s", !strncmp(t, "src/isa/", 8) && c ? c + 2 : t);
			break;
		}
	if (rf)
		fclose(rf);
	char **v = NULL;
	char rel[64];
	snprintf(rel, sizeof rel, "isa/%s", name);
	files_in(dir, rel, &v, &isa->nfiles);
	/* only the files its files.cmake loads (gen/stubs.lisp is a scaffold that is not): those it names outside
	   its comments; a model's file, model/<m>.lisp, is named by a variable, so model/ is kept */
	char *fc = NULL;
	{
		char p[4200];
		snprintf(p, sizeof p, "%s/files.cmake", dir);
		FILE *f = fopen(p, "r");
		if (f) {
			size_t n = 0, cap = 0;
			char l[1024];
			while (fgets(l, sizeof l, f)) {
				const char *t = l;
				while (*t == ' ' || *t == '\t')
					t++;
				if (*t == '#')
					continue;
				char *hash = strstr(l, " #");
				if (hash)
					*hash = 0;
				size_t k = strlen(l);
				if (n + k + 1 > cap) {
					cap = (n + k + 1) * 2;
					fc = xrealloc(fc, cap);
				}
				memcpy(fc + n, l, k + 1);
				n += k;
			}
			fclose(f);
		}
	}
	if (fc) {
		int keep = 0;
		size_t rl = strlen(rel);
		for (int i = 0; i < isa->nfiles; i++) {
			const char *r = v[i] + rl + 1; /* under the ISA's folder: int.lisp, gen/enc.lisp */
			char want[300];
			snprintf(want, sizeof want, "/%s", r);
			if (strstr(fc, want) || !strncmp(r, "model/", 6))
				v[keep++] = v[i];
			else
				free(v[i]);
		}
		isa->nfiles = keep;
		free(fc);
	}
	if (isa->nfiles)
		qsort(v, (size_t)isa->nfiles, sizeof *v, cmp_path);
	isa->files = xmalloc((size_t)(isa->nfiles ? isa->nfiles : 1) * sizeof *isa->files);
	isa->sx = xmalloc((size_t)(isa->nfiles ? isa->nfiles : 1) * sizeof *isa->sx);
	for (int i = 0; i < isa->nfiles; i++) {
		snprintf(isa->files[i], sizeof isa->files[i], "%s", v[i]);
		char p[4400];
		snprintf(p, sizeof p, "%s/src/%s", src, v[i]);
		isa->sx[i] = sx_read_file(p);
		free(v[i]);
	}
	free(v);

	/* the macros and the functions */
	Lex lx = {0};
	for (int i = 0; i < isa->nfiles; i++)
		for (int k = 0; k < sx_count(isa->sx[i]); k++)
			walk(sx_form(isa->sx[i], k), i, collect, &lx);
	/* the tables' definers, then the functions that read a table, a function calling one reading it too */
	for (int i = 0; i < lx.nm; i++)
		find_table(&lx.m[i], lx.m[i].form);
	for (int pass = 0; pass < 3; pass++)
		for (int i = 0; i < lx.nf; i++) {
			Fun *f = &lx.f[i];
			if (f->tvar[0])
				continue;
			for (int k = 0; k < lx.nm && !f->tvar[0]; k++)
				if (lx.m[k].tvar[0] && has_sym(f->form, lx.m[k].tvar))
					snprintf(f->tvar, sizeof f->tvar, "%s", lx.m[k].tvar);
			for (int k = 0; k < lx.nf && !f->tvar[0]; k++)
				if (k != i && lx.f[k].tvar[0] && find_call(f->form->n > 3 ? f->form : NULL, lx.f[k].name))
					snprintf(f->tvar, sizeof f->tvar, "%s", lx.f[k].tvar);
			/* the encoding string: the body returns (second ...) of an entry */
			if (f->tvar[0]) {
				const Sx *last = f->form->kids[f->form->n - 1];
				char h[32];
				while (head(last, h, sizeof h) && !strcmp(h, "or") && last->n > 1)
					last = last->kids[1];
				f->enc = head(last, h, sizeof h) && !strcmp(h, "second");
			}
		}
	/* the instructions' definers: DEFINSN in the body, then the definers that expand to one of those */
	for (int i = 0; i < lx.nm; i++) {
		Mac *m = &lx.m[i];
		const Sx *d = find_call(m->form, "definsn");
		if (d && d->n >= 4 && strcmp(m->name, "definsn"))
			read_definsn(&lx, isa->sx[m->file], m, d);
	}
	for (int pass = 0; pass < 4; pass++)
		for (int i = 0; i < lx.nm; i++) {
			Mac *m = &lx.m[i];
			if (m->insn)
				continue;
			for (int k = 0; k < lx.nm && !m->insn; k++) {
				Mac *d = &lx.m[k];
				if (k == i || !d->insn || d->how == ENC_NONE || d->name_at < 0)
					continue;
				const Sx *calls[4];
				int nc = find_calls(m->form, d->name, calls, 4);
				for (int ci = 0; ci < nc; ci++) {
					const Sx *call = calls[ci];
					if (call->n <= 1 + d->name_at)
						continue;
					int na = param_index(m, comma(call->kids[1 + d->name_at]));
					int ea = d->how == ENC_ARG && call->n > 1 + d->enc_at
						       ? param_index(m, comma(call->kids[1 + d->enc_at]))
						       : -1;
					if (na < 0 || (d->how == ENC_ARG && ea < 0) || (m->insn && m->how != d->how))
						continue;
					if (!m->insn) {
						m->insn = 1, m->how = d->how, m->name_at = na, m->enc_at = ea;
						snprintf(m->table, sizeof m->table, "%s", d->table);
					} else if (na != m->name_at && m->nmore < 3 && d->how != ENC_ARG) {
						m->more[m->nmore++] = na;
					}
				}
			}
		}
	/* A64's two recipes (defa.lisp), when the macros are the ones they were written from */
	for (int i = 0; i < lx.nm; i++) {
		Mac *m = &lx.m[i], *d = find_mac(&lx, "defa64");
		if (!d || d->how != ENC_TABLE)
			continue;
		if (!strcmp(m->name, "defa64x") && find_call(m->form, "a64-encoding-with") && m->nreq == 3) {
			m->insn = 1, m->how = ENC_A64X, m->name_at = 0;
			snprintf(m->table, sizeof m->table, "%s", d->table);
		} else if (!strcmp(m->name, "defa64w") && find_call(m->form, "defa64") && has_sym(m->form, "format")) {
			m->insn = 1, m->how = ENC_A64W, m->name_at = 0;
			snprintf(m->table, sizeof m->table, "%s", d->table);
		}
	}
	Ctx c = {isa, &lx, 0};
	for (int i = 0; i < isa->nfiles; i++)
		for (int k = 0; k < sx_count(isa->sx[i]); k++)
			walk(sx_form(isa->sx[i], k), i, tables, &c);
	for (int i = 0; i < isa->nfiles; i++)
		for (int k = 0; k < sx_count(isa->sx[i]); k++)
			walk(sx_form(isa->sx[i], k), i, insns, &c);

	/* each entry: its section, and its encoding's width against the ISA's */
	for (int i = 0; i < isa->n; i++) {
		IsaEntry *e = &isa->v[i];
		section_at(isa->sx[e->file], e->form->off, e->section, sizeof e->section);
		if (!e->enc[0])
			continue;
		EncPart parts[1];
		int np, w = enc_parse(e->enc, parts, 0, &np);
		int ok = isa->nwidths == 0;
		for (int k = 0; k < isa->nwidths; k++)
			ok |= isa->widths[k] == w;
		if (w < 0) {
			snprintf(e->unread, sizeof e->unread, "the encoding \"%.120s\" has a character PARSE-ENCODING refuses", e->enc);
			e->enc[0] = 0;
		} else if (!ok) {
			snprintf(e->unread, sizeof e->unread, "the encoding has %d bits, the ISA's DEFISA %d", w, isa->widths[0]);
			e->enc[0] = 0;
		} else {
			isa->nread++;
		}
	}
	/* the notes: the definers and how each was read */
	size_t k = 0;
	int ntab = 0, unused = 0;
	for (int i = 0; i < lx.nt; i++)
		ntab++, unused += !lx.t[i].used;
	for (int i = 0; i < lx.nm && k < sizeof isa->notes - 200; i++) {
		Mac *m = &lx.m[i];
		if (m->tvar[0])
			k += (size_t)snprintf(isa->notes + k, sizeof isa->notes - k, "%s: a table, %s. ", m->name, m->tvar);
		if (!m->insn)
			continue;
		static const char *const how[] = {"unread", "the encoding passed", "the encoding from a table",
						  "the encoding written", "A64-ENCODING-WITH", "base-32 and base-64"};
		k += (size_t)snprintf(isa->notes + k, sizeof isa->notes - k, "%s: %s%s%s. ", m->name, how[m->how],
				      m->how == ENC_NONE ? ", " : "", m->how == ENC_NONE ? m->why : "");
	}
	if (ntab && k < sizeof isa->notes - 100)
		snprintf(isa->notes + k, sizeof isa->notes - k, "Tables: %d encodings, %d with no definition here.", ntab,
			 unused);
	const char *by = NULL;
	for (int i = 0; i < lx.nf && !by; i++)
		if (find_call(lx.f[i].form, "definsn"))
			by = lx.f[i].name;
	const Mac *named = NULL;
	for (int i = 0; i < lx.nm && !named; i++)
		if (lx.m[i].insn && lx.m[i].name_at < 0)
			named = &lx.m[i];
	if (!isa->n && named)
		snprintf(isa->unread, sizeof isa->unread, "its definer %s reaches DEFINSN, but %s", named->name, named->why);
	else if (!isa->n && by)
		snprintf(isa->unread, sizeof isa->unread,
			 "its DEFINSN forms are built by the function %s, which the GUI does not run", by);
	else if (!isa->n)
		snprintf(isa->unread, sizeof isa->unread,
			 "no instruction is defined in its Lisp: no DEFINSN, and no definer whose macro reaches one");
	else if (!isa->nread)
		snprintf(isa->unread, sizeof isa->unread, "no encoding could be read: its definers compute them (%s)",
			 isa->v[0].unread);
	free(lx.m);
	free(lx.f);
	free(lx.t);
	return 0;
}

void isa_free(Isa *isa)
{
	for (int i = 0; i < isa->nfiles; i++)
		sx_free(isa->sx[i]);
	free(isa->sx);
	free(isa->files);
	free(isa->v);
	memset(isa, 0, sizeof *isa);
}
