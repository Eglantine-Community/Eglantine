/* recog.inc - independent loops recognised from the code: the accesses of each iteration, proved apart
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Included by lower.c, before lw_independent (docs/ctil.md, "Independent loops", "Recognised loops").
 *
 * A DOTIMES whose body names no (declare (independent)) is walked here, before it is lowered: the body and
 * the functions it calls, as an abstract interpreter over integers. Each value is A x i + [LO, HI], i the
 * loop's variable (A 0 for a value that does not depend on it). An array is known by where it lives (a slot
 * of the struct a global holds, a global, or an array made in the iteration, which is its own); every read
 * and write of an element is logged with its index. The loop is independent when no iteration writes an
 * element that another iteration reads or writes:
 *
 *   - two accesses of one array with the same A: they meet in iterations i /= j only when A x (i - j) falls
 *     in [LO2 - HI1, HI2 - LO1]; the smallest such |i - j| is the count from which they meet, so the loop
 *     is independent for counts up to it (always, when no multiple of A falls there);
 *   - with different A (one of them 0, an element every iteration touches): only when their ranges over
 *     all the iterations do not meet;
 *   - an array of unknown identity written, or read while another is written, a global written, a struct
 *     slot that is not an array written, a call of a host function or of a builtin that changes something,
 *     an outer variable assigned, a GO or RETURN-FROM out of the body: dependent, with the reason.
 *
 * The analysis gives three answers (the dispatch modes of src/core/passplan.lisp):
 *   static  proved for every count the loop may have;
 *   hybrid  proved under a test of loop-invariant values the loop computes before it runs: its count at
 *           most D, or a value it reads and does not write (a store's counter, a global) at most K. The
 *           search finds each bound (the largest that still proves the loop); lower.c then lowers
 *           (if guard (the independent loop) (the ordinary loop));
 *   no      the first reason, said by --indep-debug.
 *
 * Values are bounded by the types ctil enforces: a declared variable's (a narrowing traps), THE's and a
 * struct slot's (computed modulo 2^n), an array element's. A branch's test (< x e), (<= x e), (> x e),
 * (>= x e), (= x e) of a variable narrows it in each branch; LOOP's FOR v FROM a TO/BELOW/DOWNTO/ABOVE b
 * bounds v; a DOTIMES bounds its variable by its count. A loop of the body is walked to a fixed point, a
 * value still growing after three passes widened to its type's range. The walk is bounded: a body (and its
 * callees) of more than RG_BUDGET forms, or calls nested more than RG_MAXCALL deep, is not proved. Nothing
 * here decides a plan: a recognised loop goes to lw_independent, where the plan engine prices it. */

#define RG_INF INT64_MAX
#define RG_NINF INT64_MIN
#define RG_BUDGET 400000L
#define RG_MAXCALL 48
#define RG_MAXACC 4096
#define RG_MAXATOM 32
#define RG_MAXT 3 /* loop-invariant terms of a value */
#define RG_MAXCAP 4
#define RG_MEMO 40 /* memo_get tag: a DOTIMES form -> its recognition (NIL: none) */

enum { RG_TOP, RG_INT, RG_ARR, RG_OBJ };

typedef struct {
	uint8_t k;
	uint8_t priv;     /* RG_ARR, RG_OBJ: made in the iteration (its own) */
	int64_t a;        /* RG_INT: the coefficient of the loop's variable */
	int64_t lo, hi;   /* RG_INT: the rest's range */
	uint8_t nt;       /* RG_INT: loop-invariant terms CO x atom AT (the same in every iteration) */
	uint8_t at[RG_MAXT];
	int64_t co[RG_MAXT];
	L base;           /* RG_ARR, RG_OBJ: where it lives (a global symbol); ABSENT: unknown */
	int slot;         /* RG_ARR: the struct slot of BASE's struct, -1 the elements of BASE's array */
	int64_t elo, ehi; /* RG_ARR: an element's range */
	L sname;          /* RG_OBJ: the struct's name */
} rgv;

typedef struct rgvar {
	L sym;
	rgv v;
	int64_t tlo, thi; /* its type's range (widening, assignments) */
	struct rgvar *next;
} rgvar;

typedef struct {
	L base;
	int slot;
	uint8_t w;
	rgv ix;
	L form;
} rgacc;

typedef struct {
	L base;         /* a global, a struct's global, or the variable (an outer one) */
	int slot;       /* -1000 - the struct slot, -2 the global, -3 a variable of the function around */
	int64_t lo, hi; /* its type's range, capped */
	int64_t tlo, thi; /* its type's range */
	L form;         /* a form that reads it before the loop */
} rgatom;

typedef struct rgblk {
	void *p;
	struct rgblk *next;
} rgblk;

typedef struct {
	fctx *c;          /* the function around the loop: its variables' types */
	const char *why;
	L why_form;
	L lvar;
	rgacc *acc;
	int nacc;
	L calls[RG_MAXCALL];
	int ncall;
	long budget;
	rgatom atoms[RG_MAXATOM];
	int natoms;
	int count_atom; /* the atom the loop's count is, or -1 */
	struct {
		L base;
		int slot;
		int64_t clo, cap; /* the atom within [CLO, CAP] */
	} caps[RG_MAXATOM];
	int ncaps;
	L hints; /* ((sym lo . hi) ...) of LOOP's FOR clauses */
	L reds;  /* ((sym . op) ...): variables around the loop the body only accumulates into (rg_red_scan) */
	L blocks; /* ((name . index) ...) of the BLOCKs walked: RETURN-FROM's values */
	rgv bres[64];
	int nblk;
	rgblk *mem;
} rgctx;

static rgctx *rg_cur; /* the analysis running: its atoms' ranges fold terms (lowering is one thread) */

static void *rg_alloc(rgctx *x, size_t n)
{
	rgblk *b = malloc(sizeof *b);
	if (!b)
		ctil_error(ABSENT, "out of memory recognising a loop");
	b->p = calloc(1, n);
	if (!b->p)
		ctil_error(ABSENT, "out of memory recognising a loop");
	b->next = x->mem;
	x->mem = b;
	return b->p;
}

static void rg_free(rgctx *x)
{
	while (x->mem) {
		rgblk *b = x->mem;
		x->mem = b->next;
		free(b->p);
		free(b);
	}
	free(x->acc);
	x->acc = NULL;
}

static void rg_fail(rgctx *x, L form, const char *why)
{
	if (!x->why) {
		x->why = why;
		x->why_form = form;
	}
}

/* ---- saturating arithmetic on the bounds ---------------------------------------------------------- */

static int64_t rg_sat(__int128 v)
{
	return v >= (__int128)RG_INF ? RG_INF : v <= (__int128)RG_NINF ? RG_NINF : (int64_t)v;
}

static int64_t rg_badd(int64_t a, int64_t b)
{
	if (a == RG_NINF || b == RG_NINF)
		return (a == RG_INF || b == RG_INF) ? RG_INF : RG_NINF;
	if (a == RG_INF || b == RG_INF)
		return RG_INF;
	return rg_sat((__int128)a + b);
}

static int64_t rg_bmul(int64_t a, int64_t k)
{
	if (k == 0 || a == 0)
		return 0;
	if (a == RG_INF || a == RG_NINF)
		return (a == RG_INF) == (k > 0) ? RG_INF : RG_NINF;
	return rg_sat((__int128)a * k);
}

static rgv rg_top(void)
{
	rgv v;
	memset(&v, 0, sizeof v);
	v.k = RG_TOP;
	v.base = ABSENT;
	v.slot = -1;
	v.sname = NIL;
	return v;
}

static rgv rg_int(int64_t lo, int64_t hi)
{
	rgv v = rg_top();
	v.k = RG_INT;
	v.lo = lo;
	v.hi = hi;
	return v;
}

static rgv rg_any(void) { return rg_int(RG_NINF, RG_INF); }

/* V's loop-invariant terms put into its range (their atoms' ranges) */
static rgv rg_fold(rgv v)
{
	int i;
	if (v.k != RG_INT || v.nt == 0)
		return v;
	for (i = 0; i < v.nt; i++) {
		rgatom *t = &rg_cur->atoms[v.at[i]];
		int64_t c = v.co[i];
		int64_t l = c >= 0 ? rg_bmul(t->lo, c) : rg_bmul(t->hi, c), h = c >= 0 ? rg_bmul(t->hi, c) : rg_bmul(t->lo, c);
		v.lo = rg_badd(v.lo, l);
		v.hi = rg_badd(v.hi, h);
	}
	v.nt = 0;
	return v;
}

/* an integer: a TOP read as an integer is any */
static rgv rg_asint(rgv v) { return v.k == RG_INT ? v : rg_any(); }

static int rg_same_terms(const rgv *a, const rgv *b)
{
	int i, j;
	if (a->nt != b->nt)
		return 0;
	for (i = 0; i < a->nt; i++) {
		for (j = 0; j < b->nt; j++)
			if (a->at[i] == b->at[j] && a->co[i] == b->co[j])
				break;
		if (j == b->nt)
			return 0;
	}
	return 1;
}

static int rg_const(rgv v, int64_t *k)
{
	if (v.k == RG_INT && v.a == 0 && v.nt == 0 && v.lo == v.hi && v.lo != RG_INF && v.lo != RG_NINF) {
		*k = v.lo;
		return 1;
	}
	return 0;
}

static int rg_same_id(L b1, int s1, L b2, int s2) { return b1 != ABSENT && b1 == b2 && s1 == s2; }

static rgv rg_join(rgv a, rgv b)
{
	if (a.k == RG_INT && b.k == RG_INT) {
		rgv v;
		if (a.a != b.a)
			return rg_any();
		if (!rg_same_terms(&a, &b))
			a = rg_fold(a), b = rg_fold(b);
		v = a;
		v.lo = a.lo < b.lo ? a.lo : b.lo;
		v.hi = a.hi > b.hi ? a.hi : b.hi;
		return v;
	}
	if (a.k == RG_ARR && b.k == RG_ARR) {
		rgv v = a;
		if (!rg_same_id(a.base, a.slot, b.base, b.slot) || a.priv != b.priv)
			v.base = ABSENT, v.priv = 0;
		v.elo = a.elo < b.elo ? a.elo : b.elo;
		v.ehi = a.ehi > b.ehi ? a.ehi : b.ehi;
		return v;
	}
	if (a.k == RG_OBJ && b.k == RG_OBJ) {
		rgv v = a;
		if (a.base != b.base || a.priv != b.priv || a.sname != b.sname)
			v.base = ABSENT, v.priv = 0;
		return v;
	}
	if (a.k == b.k && a.k == RG_TOP)
		return a;
	/* an integer and NIL (a WHEN's): the integer's range with 0 */
	if (a.k == RG_INT && b.k == RG_TOP)
		return rg_any();
	if (b.k == RG_INT && a.k == RG_TOP)
		return rg_any();
	return rg_top();
}

static int rg_eqv(rgv a, rgv b)
{
	if (a.k != b.k)
		return 0;
	if (a.k == RG_INT)
		return a.a == b.a && a.lo == b.lo && a.hi == b.hi && rg_same_terms(&a, &b);
	if (a.k == RG_ARR)
		return a.base == b.base && a.slot == b.slot && a.priv == b.priv && a.elo == b.elo && a.ehi == b.ehi;
	if (a.k == RG_OBJ)
		return a.base == b.base && a.priv == b.priv;
	return 1;
}

static rgv rg_add(rgv a, rgv b)
{
	rgv v;
	int i, j;
	a = rg_asint(a);
	b = rg_asint(b);
	v = rg_int(rg_badd(a.lo, b.lo), rg_badd(a.hi, b.hi));
	v.a = (int64_t)rg_sat((__int128)a.a + b.a);
	v.nt = a.nt;
	memcpy(v.at, a.at, sizeof v.at);
	memcpy(v.co, a.co, sizeof v.co);
	for (i = 0; i < b.nt; i++) {
		for (j = 0; j < v.nt; j++)
			if (v.at[j] == b.at[i])
				break;
		if (j < v.nt)
			v.co[j] = rg_sat((__int128)v.co[j] + b.co[i]);
		else if (v.nt < RG_MAXT)
			v.at[v.nt] = b.at[i], v.co[v.nt++] = b.co[i];
		else {
			rgv t = rg_int(0, 0);
			t.nt = 1, t.at[0] = b.at[i], t.co[0] = b.co[i];
			t = rg_fold(t);
			v.lo = rg_badd(v.lo, t.lo), v.hi = rg_badd(v.hi, t.hi);
		}
	}
	/* terms that cancelled */
	for (i = j = 0; i < v.nt; i++)
		if (v.co[i] != 0)
			v.at[j] = v.at[i], v.co[j++] = v.co[i];
	v.nt = (uint8_t)j;
	return v;
}

static rgv rg_neg(rgv a)
{
	rgv v;
	a = rg_asint(a);
	v = rg_int(a.hi == RG_INF ? RG_NINF : a.hi == RG_NINF ? RG_INF : -a.hi,
		   a.lo == RG_NINF ? RG_INF : a.lo == RG_INF ? RG_NINF : -a.lo);
	v.a = -a.a;
	v.nt = a.nt;
	for (int i = 0; i < a.nt; i++)
		v.at[i] = a.at[i], v.co[i] = -a.co[i];
	return v;
}

static rgv rg_scale(rgv a, int64_t k)
{
	rgv v;
	a = rg_asint(a);
	if (k >= 0)
		v = rg_int(rg_bmul(a.lo, k), rg_bmul(a.hi, k));
	else
		v = rg_int(rg_bmul(a.hi, k), rg_bmul(a.lo, k));
	v.a = rg_sat((__int128)a.a * k);
	v.nt = k ? a.nt : 0;
	for (int i = 0; i < v.nt; i++)
		v.at[i] = a.at[i], v.co[i] = rg_sat((__int128)a.co[i] * k);
	return v;
}

static rgv rg_mul(rgv a, rgv b)
{
	int64_t k;
	a = rg_asint(a);
	b = rg_asint(b);
	if (rg_const(b, &k))
		return rg_scale(a, k);
	if (rg_const(a, &k))
		return rg_scale(b, k);
	a = rg_fold(a);
	b = rg_fold(b);
	if (a.a == 0 && b.a == 0) {
		int64_t p[4], lo, hi;
		int i;
		if (a.lo == RG_NINF || a.hi == RG_INF || b.lo == RG_NINF || b.hi == RG_INF)
			return rg_any();
		p[0] = rg_sat((__int128)a.lo * b.lo), p[1] = rg_sat((__int128)a.lo * b.hi);
		p[2] = rg_sat((__int128)a.hi * b.lo), p[3] = rg_sat((__int128)a.hi * b.hi);
		lo = hi = p[0];
		for (i = 1; i < 4; i++)
			lo = p[i] < lo ? p[i] : lo, hi = p[i] > hi ? p[i] : hi;
		return rg_int(lo, hi);
	}
	return rg_any();
}

/* the range of the value of A over the loop's iterations 0 .. N - 1 (N 0: unknown) */
static void rg_span(rgv a, int64_t n, int64_t *lo, int64_t *hi)
{
	int64_t m = n > 0 ? n - 1 : RG_INF;
	a = rg_fold(a);
	if (a.a == 0) {
		*lo = a.lo, *hi = a.hi;
		return;
	}
	if (a.a > 0)
		*lo = a.lo, *hi = m == RG_INF ? RG_INF : rg_badd(a.hi, rg_bmul(m, a.a));
	else
		*lo = m == RG_INF ? RG_NINF : rg_badd(a.lo, rg_bmul(m, a.a)), *hi = a.hi;
}

/* V within [LO, HI]: a value that does not fit is computed modulo the type (THE) or traps (a declared
 * variable), so the type's range holds either way; a value of the loop's variable loses it */
static rgv rg_clamp(rgv v, int64_t lo, int64_t hi)
{
	if (v.k != RG_INT)
		return v.k == RG_TOP ? rg_int(lo, hi) : v;
	if (v.a != 0) {
		/* i x A + [l, h] in the type: the loop's variable keeps it while the type holds every count */
		return v;
	}
	{
		rgv f = rg_fold(v);
		if (f.lo >= lo && f.hi <= hi)
			return v;
		v = f;
	}
	if (v.hi < lo || v.lo > hi || v.lo < lo || v.hi > hi)
		return rg_int(lo, hi);
	return v;
}

/* the range of an lt integer type */
static int rg_lt_range(const lt *t, int64_t *lo, int64_t *hi)
{
	if (!t || t->k != LT_INT)
		return 0;
	if (t->sgn) {
		if (t->bits >= 64)
			*lo = RG_NINF, *hi = RG_INF;
		else
			*lo = -((int64_t)1 << (t->bits - 1)), *hi = ((int64_t)1 << (t->bits - 1)) - 1;
	} else {
		*lo = 0;
		*hi = t->bits >= 63 ? RG_INF : ((int64_t)1 << t->bits) - 1;
	}
	return 1;
}

/* the range of type SPEC when it is an integer type ctil knows (the ones it would lower) */
static int rg_type_range(L spec, int64_t *lo, int64_t *hi)
{
	lt *t;
	if (spec == ABSENT || spec == NIL || spec == T)
		return 0;
	if (CONSP(spec) && sym_is(CAR(spec), NV(pct_BELOW)))
		return 0;
	if (CONSP(spec) && sym_is(CAR(spec), NV(INTEGER)) && (!INTP(car(CDR(spec))) || !INTP(car(CDR(CDR(spec))))))
		return 0;
	t = lt_parse(spec, spec);
	return rg_lt_range(t, lo, hi);
}

/* ---- the environment -------------------------------------------------------------------------------- */

static rgvar *rg_find(rgvar *env, L sym)
{
	for (; env; env = env->next)
		if (env->sym == sym)
			return env;
	return NULL;
}

static rgvar *rg_bind(rgctx *x, rgvar *env, L sym, rgv v, L types)
{
	rgvar *b = rg_alloc(x, sizeof *b);
	L h;
	b->sym = sym;
	b->tlo = RG_NINF;
	b->thi = RG_INF;
	if (types != NIL) {
		int64_t lo, hi;
		if (rg_type_range(decl_type_of(types, sym), &lo, &hi)) {
			b->tlo = lo, b->thi = hi;
			v = rg_clamp(v, lo, hi);
		}
	}
	for (h = x->hints; CONSP(h); h = CDR(h))
		if (car(CAR(h)) == sym) {
			L r = CDR(CAR(h));
			int64_t lo = iv_to_i64(INT_IV(CAR(r))), hi = iv_to_i64(INT_IV(CDR(r)));
			b->tlo = lo > b->tlo ? lo : b->tlo;
			b->thi = hi < b->thi ? hi : b->thi;
			break;
		}
	b->v = v;
	b->next = env;
	return b;
}

/* the values of ENV's first N bindings, saved and restored around a branch */
static int rg_count(rgvar *env)
{
	int n = 0;
	for (; env; env = env->next)
		n++;
	return n;
}

static void rg_save(rgvar *env, rgv *s, int n)
{
	int i;
	for (i = 0; i < n && env; i++, env = env->next)
		s[i] = env->v;
}

static void rg_restore(rgvar *env, const rgv *s, int n)
{
	int i;
	for (i = 0; i < n && env; i++, env = env->next)
		env->v = s[i];
}

/* ENV's values joined with S's -> 1 when the join is more than S (a loop's pass added a value) */
static int rg_join_env(rgvar *env, const rgv *s, int n)
{
	int i, ch = 0;
	for (i = 0; i < n && env; i++, env = env->next) {
		rgv j = rg_join(env->v, s[i]);
		if (!rg_eqv(j, s[i]))
			ch = 1;
		env->v = j;
	}
	return ch;
}

/* ---- the accesses ----------------------------------------------------------------------------------- */

static void rg_log(rgctx *x, L base, int slot, int w, rgv ix, L form)
{
	int i;
	ix = rg_asint(ix);
	for (i = 0; i < x->nacc; i++) {
		rgacc *p = &x->acc[i];
		if (p->base == base && p->slot == slot && p->w == w && rg_eqv(p->ix, ix))
			return;
	}
	if (x->nacc >= RG_MAXACC) {
		rg_fail(x, form, "more accesses than the analysis keeps");
		return;
	}
	if (!x->acc)
		x->acc = malloc(sizeof(rgacc) * RG_MAXACC);
	if (!x->acc)
		ctil_error(ABSENT, "out of memory recognising a loop");
	x->acc[x->nacc].base = base;
	x->acc[x->nacc].slot = slot;
	x->acc[x->nacc].w = (uint8_t)w;
	x->acc[x->nacc].ix = ix;
	x->acc[x->nacc].form = form;
	x->nacc++;
}

/* an element of array value ARR read or written at IX */
static rgv rg_elem(rgctx *x, rgv arr, rgv ix, int w, L form)
{
	if (arr.k != RG_ARR) {
		/* not known as an array: unknown identity */
		rg_log(x, ABSENT, -1, w, rg_any(), form);
		return rg_any();
	}
	if (!arr.priv)
		rg_log(x, arr.base, arr.slot, w, ix, form);
	if (arr.elo == 0 && arr.ehi == 0)
		return rg_any();
	return rg_int(arr.elo, arr.ehi);
}

/* a loop-invariant scalar read (a struct slot of a global, a global): its range, or its cap */
static rgv rg_atom(rgctx *x, L base, int slot, int64_t lo, int64_t hi, L rform)
{
	int i;
	int64_t chi = hi, clo = lo;
	rgv v;
	for (i = 0; i < x->ncaps; i++)
		if (x->caps[i].base == base && x->caps[i].slot == slot) {
			if (x->caps[i].cap < chi)
				chi = x->caps[i].cap;
			if (x->caps[i].clo > clo)
				clo = x->caps[i].clo;
		}
	for (i = 0; i < x->natoms; i++)
		if (x->atoms[i].base == base && x->atoms[i].slot == slot)
			break;
	if (i == x->natoms) {
		if (x->natoms >= RG_MAXATOM)
			return rg_int(clo, chi);
		x->atoms[i].base = base;
		x->atoms[i].slot = slot;
		x->atoms[i].lo = clo;
		x->atoms[i].hi = chi;
		x->atoms[i].tlo = lo;
		x->atoms[i].thi = hi;
		x->atoms[i].form = rform;
		x->natoms++;
	}
	v = rg_int(0, 0);
	v.nt = 1;
	v.at[0] = (uint8_t)i;
	v.co[0] = 1;
	return v;
}

/* S's assignment of V is one of its reduction's accumulations: S is a reduction (rg_reductions), and for
 * a sum, V is s and a term of 0 at least */
static int rg_red_check(rgctx *x, L s, rgv v, L form)
{
	L r;
	int i;
	(void)form;
	for (r = x->reds; CONSP(r); r = CDR(r))
		if (car(CAR(r)) == s)
			break;
	if (!CONSP(r))
		return 0;
	if (iv_to_i64(INT_IV(CDR(CAR(r)))) != 1)
		return 1;
	/* (+ s e): the value's term of s once, the rest at least 0 */
	for (i = 0; i < x->natoms; i++)
		if (x->atoms[i].base == s && x->atoms[i].slot == -3)
			break;
	if (i == x->natoms || v.k != RG_INT || v.a != 0)
		return 0;
	for (int k = 0; k < v.nt; k++)
		if (v.at[k] == i) {
			rgv e = v;
			e.co[k] -= 1;
			e = rg_fold(e);
			return v.co[k] == 1 && e.lo >= 0;
		}
	return 0;
}

/* ---- globals ---------------------------------------------------------------------------------------- */

/* the value of global SYM, read in the body */
static rgv rg_global(rgctx *x, L sym, L form)
{
	L ty = getprop(sym, "%TYPE"), val;
	int64_t lo, hi;
	if (!(SYM_FLAGS(sym) & SF_BOUND))
		return rg_any();
	val = SYM_VALUE(sym);
	if (KIND(val) == K_STRUCT) {
		rgv v = rg_top();
		v.k = RG_OBJ;
		v.base = sym;
		v.sname = STRUCT_TYPE(val);
		return v;
	}
	if (KIND(val) == K_PVEC || KIND(val) == K_VEC) {
		rgv v = rg_top();
		lt *t = NULL;
		rg_log(x, sym, -2, 0, rg_int(0, 0), form);
		v.k = RG_ARR;
		v.base = sym;
		v.slot = -1;
		if (CONSP(ty) && !sym_is(CAR(ty), NV(SIMPLE_VECTOR)))
			t = lt_parse(ty, form);
		if (!t || t->k != LT_ARRAY)
			t = KIND(val) == K_PVEC ? type_of_value(val, form) : NULL;
		if (!(t && t->k == LT_ARRAY && rg_lt_range(t->elem, &v.elo, &v.ehi)))
			v.elo = v.ehi = 0;
		return v;
	}
	rg_log(x, sym, -2, 0, rg_int(0, 0), form);
	if (INTP(val) || ty != NIL) {
		if (!rg_type_range(ty, &lo, &hi))
			lo = RG_NINF, hi = RG_INF;
		return rg_atom(x, sym, -2, lo, hi, sym);
	}
	return rg_any();
}

/* ---- the walk --------------------------------------------------------------------------------------- */

static rgv rg_eval(rgctx *x, L form, L fenv, rgvar **env, int depth);

/* ---- reductions ------------------------------------------------------------------------------------
 *
 * A variable around the loop that the body only accumulates into, (setq s (OP s e)) with OP one of +,
 * LOGIOR, LOGXOR, LOGAND, MIN, MAX on integers and E free of s (INCF's expansion, (let* ((g (OP s e)))
 * (setq s g)), too), is a reduction: each worker accumulates its iterations into a part of its own,
 * from OP's identity, and the parts are merged into s after the loop in the workers' order. The ops are
 * associative and commutative on integers, so s ends the same for any number of workers; a sum's terms
 * must be at least 0 (checked in the walk), so that no part passes a bound the whole does not. Any other
 * mention of s in the body, its expansions included (a macro may name it), makes it no reduction: the
 * assignment is then refused as before. */

static int rg_red_op(L op)
{
	const char *n;
	if (!SYMBOLP(op) || SYM_HOME(op) != pkg_cl)
		return 0;
	n = SYM_NAME(op);
	return !strcmp(n, "+") ? 1 : !strcmp(n, "LOGIOR") ? 2 : !strcmp(n, "LOGXOR") ? 3 : !strcmp(n, "LOGAND") ? 4
	       : !strcmp(n, "MIN") ? 5 : !strcmp(n, "MAX") ? 6 : !strcmp(n, "1+") ? 1 : 0;
}

/* E is (OP ... s ...) with s once and the rest free of it -> OP's code, else 0 */
static int rg_red_rhs(L e, L s, L fenv, int depth);
static int rg_red_count(L form, L s, L fenv, int *op, int depth);

static int rg_red_rhs(L e, L s, L fenv, int depth)
{
	L p;
	int op, seen = 0, dummy = 0;
	if (!CONSP(e) || !(op = rg_red_op(CAR(e))))
		return 0;
	if (!strcmp(SYM_NAME(CAR(e)), "1+") && list_length(e) != 2)
		return 0;
	for (p = CDR(e); CONSP(p); p = CDR(p))
		if (CAR(p) == s)
			seen++;
		else if (rg_red_count(CAR(p), s, fenv, &dummy, depth + 1) != 0)
			return 0;
	return seen == 1 ? op : 0;
}

/* the mentions of S in FORM (macros expanded) that are not accumulations into it; each accumulation's
 * op into *OP (-1 when two differ) */
static int rg_red_count(L form, L s, L fenv, int *op, int depth)
{
	L h, a, m, p;
	int n = 0, k;
	if (depth > 3000)
		return 1;
	if (form == s)
		return 1;
	if (!CONSP(form))
		return 0;
	h = CAR(form);
	a = CDR(form);
	if (h == S_QUOTE)
		return 0;
	if (SYMBOLP(h) && sym_is(h, NV(SETQ)) && list_length(a) == 2 && CAR(a) == s) {
		/* (setq s (OP s e)) */
		if ((k = rg_red_rhs(car(CDR(a)), s, fenv, depth))) {
			*op = *op == 0 || *op == k ? k : -1;
			return 0;
		}
		return 1 + rg_red_count(car(CDR(a)), s, fenv, op, depth + 1);
	}
	if (SYMBOLP(h) && (sym_is(h, NV(LET)) || sym_is(h, NV(LET_star))) && list_length(car(a)) == 1 &&
	    CONSP(car(car(a))) && list_length(CDR(a)) == 1) {
		/* (let* ((g (OP s e))) (setq s g)): INCF's */
		L g = car(car(car(a))), init = car(CDR(car(car(a)))), body = car(CDR(a));
		if (CONSP(body) && sym_is(CAR(body), NV(SETQ)) && list_length(CDR(body)) == 2 && car(CDR(body)) == s &&
		    car(CDR(CDR(body))) == g && (k = rg_red_rhs(init, s, fenv, depth))) {
			*op = *op == 0 || *op == k ? k : -1;
			return 0;
		}
	}
	if (SYMBOLP(h) && (sym_is(h, NV(LET)) || sym_is(h, NV(LET_star)))) {
		/* a binding of s hides it in the body */
		for (p = car(a); CONSP(p); p = CDR(p)) {
			if (CONSP(CAR(p)))
				n += rg_red_count(car(CDR(CAR(p))), s, fenv, op, depth + 1);
			if ((CONSP(CAR(p)) ? CAR(CAR(p)) : CAR(p)) == s)
				return n;
		}
		for (p = cdr(a); CONSP(p); p = CDR(p))
			n += rg_red_count(CAR(p), s, fenv, op, depth + 1);
		return n;
	}
	if (SYMBOLP(h) && sym_is(h, NV(MACROLET)))
		fenv = fenv_add_macrolet(car(a), fenv);
	else if (SYMBOLP(h) && (SYM_FLAGS(h) & SF_MACRO) && (m = mexpand1(form, fenv)) != form)
		return rg_red_count(m, s, fenv, op, depth + 1);
	for (p = form; CONSP(p); p = CDR(p))
		n += rg_red_count(CAR(p), s, fenv, op, depth + 1);
	return n;
}

/* the reductions of the loop FORM: the variables around it of an integer type of 64 bits at most that
 * its body only accumulates into -> ((sym . op) ...) */
static L rg_reductions(fctx *c, L form)
{
	L body = parse_body(CDR(CDR(form)), NULL, NULL), out = NIL, seen = NIL;
	for (var *v = c->vars; v; v = v->next) {
		int op = 0, shadowed = 0;
		for (var *w = c->vars; w != v; w = w->next)
			if (w->sym == v->sym)
				shadowed = 1;
		if (shadowed || pg_member(v->sym, seen) || !v->t || v->t->k != LT_INT || v->t->bits > 64)
			continue;
		seen = cons(v->sym, seen);
		if (rg_red_count(cons(intern("PROGN"), body), v->sym, c->fenv, &op, 0) == 0 && op > 0)
			out = cons(cons(v->sym, mk_int64(op)), out);
	}
	return out;
}

static rgv rg_progn(rgctx *x, L forms, L fenv, rgvar **env, int depth)
{
	rgv v = rg_top();
	for (; CONSP(forms) && !x->why; forms = CDR(forms))
		v = rg_eval(x, CAR(forms), fenv, env, depth + 1);
	return v;
}

/* LET and LET*: the bindings, their declared types, the body */
static rgv rg_let(rgctx *x, L form, L fenv, rgvar **env, int depth, int star)
{
	L a = CDR(form), b, decls = NIL, types = NIL, body;
	rgvar *saved = *env, *inner = *env;
	rgv vals[256];
	L syms[256];
	int n = 0, i;
	rgv r;
	body = parse_body(cdr(a), &decls, NULL);
	decl_types(decls, &types);
	for (b = car(a); CONSP(b); b = CDR(b)) {
		L s = CONSP(CAR(b)) ? CAR(CAR(b)) : CAR(b);
		rgv v = CONSP(CAR(b)) ? rg_eval(x, car(CDR(CAR(b))), fenv, star ? &inner : env, depth + 1) : rg_top();
		if (CONSP(CAR(b)) && car(CDR(CAR(b))) == NIL)
			v = rg_top();
		if (star)
			inner = rg_bind(x, inner, s, v, types);
		else if (n < 256)
			syms[n] = s, vals[n++] = v;
		else
			rg_fail(x, form, "a LET of more than 256 bindings");
	}
	if (!star)
		for (i = 0; i < n; i++)
			inner = rg_bind(x, inner, syms[i], vals[i], types);
	r = rg_progn(x, body, fenv, &inner, depth);
	*env = saved;
	return r;
}

/* the test FORM narrows the variables it compares, in the branch where it is true (SENSE 1) or false */
static void rg_narrow(rgctx *x, L form, L fenv, rgvar *env, int sense, int depth)
{
	L op, l, r;
	rgvar *vl, *vr;
	rgv a, b;
	int lt_, le_, gt_, ge_, eq_;
	if (!CONSP(form) || !SYMBOLP(CAR(form)) || depth > 8)
		return;
	op = CAR(form);
	if ((sym_is(op, NV(NOT)) || sym_is(op, NV(NULL))) && CONSP(CDR(form))) {
		rg_narrow(x, car(CDR(form)), fenv, env, !sense, depth + 1);
		return;
	}
	/* (and a b ...) true: each of them true; (or a b ...) false: each of them false; (if a b nil) true: a and b */
	if ((sym_is(op, NV(AND)) && sense) || (sym_is(op, NV(OR)) && !sense)) {
		for (L p = CDR(form); CONSP(p); p = CDR(p))
			rg_narrow(x, CAR(p), fenv, env, sense, depth + 1);
		return;
	}
	if (sym_is(op, NV(IF)) && sense && CONSP(CDR(CDR(form))) && car(CDR(CDR(CDR(form)))) == NIL) {
		rg_narrow(x, car(CDR(form)), fenv, env, 1, depth + 1);
		rg_narrow(x, car(CDR(CDR(form))), fenv, env, 1, depth + 1);
		return;
	}
	if (list_length(CDR(form)) != 2)
		return;
	l = car(CDR(form));
	r = car(CDR(CDR(form)));
	lt_ = sym_is(op, NV(lt)), le_ = sym_is(op, NV(lt_eq)), gt_ = sym_is(op, NV(gt)), ge_ = sym_is(op, NV(gt_eq));
	eq_ = sym_is(op, NV(eq));
	if (!(lt_ || le_ || gt_ || ge_ || (eq_ && sense)))
		return;
	if (!sense) {
		/* not (l < r) is l >= r ... */
		int t1 = lt_, t2 = le_;
		lt_ = 0, le_ = 0;
		ge_ = ge_ ? 0 : t1, gt_ = gt_ ? 0 : t2;
		if (!t1 && !t2) {
			int g1 = sym_is(op, NV(gt)), g2 = sym_is(op, NV(gt_eq));
			le_ = g1, lt_ = g2;
			gt_ = 0, ge_ = 0;
		}
	}
	vl = SYMBOLP(l) ? rg_find(env, l) : NULL;
	vr = SYMBOLP(r) ? rg_find(env, r) : NULL;
	{
		rgvar *save = env;
		a = vl ? vl->v : rg_eval(x, l, fenv, &save, depth + 1);
		save = env;
		b = vr ? vr->v : rg_eval(x, r, fenv, &save, depth + 1);
	}
	a = rg_fold(a);
	b = rg_fold(b);
	if (vl && vl->v.k == RG_INT && vl->v.a == 0)
		vl->v = rg_fold(vl->v);
	if (vr && vr->v.k == RG_INT && vr->v.a == 0)
		vr->v = rg_fold(vr->v);
	if (a.k != RG_INT || b.k != RG_INT || a.a != 0 || b.a != 0)
		return;
	/* l OP r */
	if (vl) {
		int64_t hi = lt_ ? (b.hi == RG_INF ? RG_INF : b.hi - 1) : (le_ || eq_) ? b.hi : RG_INF;
		int64_t lo = gt_ ? (b.lo == RG_NINF ? RG_NINF : b.lo + 1) : (ge_ || eq_) ? b.lo : RG_NINF;
		if (hi < vl->v.hi)
			vl->v.hi = hi;
		if (lo > vl->v.lo)
			vl->v.lo = lo;
	}
	if (vr) {
		int64_t lo = lt_ ? (a.lo == RG_NINF ? RG_NINF : a.lo + 1) : (le_ || eq_) ? a.lo : RG_NINF;
		int64_t hi = gt_ ? (a.hi == RG_INF ? RG_INF : a.hi - 1) : (ge_ || eq_) ? a.hi : RG_INF;
		if (hi < vr->v.hi)
			vr->v.hi = hi;
		if (lo > vr->v.lo)
			vr->v.lo = lo;
	}
}

static rgv rg_if(rgctx *x, L form, L fenv, rgvar **env, int depth)
{
	L a = CDR(form);
	int n = rg_count(*env);
	rgv *s0 = rg_alloc(x, sizeof(rgv) * (size_t)(n + 1)), *s1 = rg_alloc(x, sizeof(rgv) * (size_t)(n + 1));
	rgv r1, r2;
	L test = car(a);
	/* a test known when lowered (COND's last clause, T): one branch */
	if (test == T || INTP(test) || (CONSP(test) && CAR(test) == S_QUOTE && car(CDR(test)) != NIL))
		return rg_eval(x, car(CDR(a)), fenv, env, depth + 1);
	if (test == NIL)
		return CONSP(CDR(CDR(a))) ? rg_eval(x, car(CDR(CDR(a))), fenv, env, depth + 1) : rg_top();
	(void)rg_eval(x, car(a), fenv, env, depth + 1);
	rg_save(*env, s0, n);
	rg_narrow(x, car(a), fenv, *env, 1, 0);
	r1 = rg_eval(x, car(CDR(a)), fenv, env, depth + 1);
	rg_save(*env, s1, n);
	rg_restore(*env, s0, n);
	rg_narrow(x, car(a), fenv, *env, 0, 0);
	r2 = CONSP(CDR(CDR(a))) ? rg_eval(x, car(CDR(CDR(a))), fenv, env, depth + 1) : rg_top();
	(void)rg_join_env(*env, s1, n);
	return rg_join(r1, r2);
}

/* the statements of a loop (a TAGBODY with a tag, a DOTIMES's body) walked to a fixed point */
static void rg_loop(rgctx *x, L forms, L fenv, rgvar **env, int depth)
{
	int n = rg_count(*env), k;
	rgv *s = rg_alloc(x, sizeof(rgv) * (size_t)(n + 1));
	for (k = 0; k < 6 && !x->why; k++) {
		rgvar *v;
		int i;
		rg_save(*env, s, n);
		for (L f = forms; CONSP(f) && !x->why; f = CDR(f))
			if (CONSP(CAR(f)))
				(void)rg_eval(x, CAR(f), fenv, env, depth + 1);
		if (!rg_join_env(*env, s, n))
			return;
		if (k >= 2)
			/* still growing: what changed takes its type's range */
			for (v = *env, i = 0; v && i < n; v = v->next, i++)
				if (!rg_eqv(v->v, s[i]) && v->v.k == RG_INT) {
					rgv w = rg_int(v->tlo, v->thi), f = rg_fold(v->v);
					if (f.lo < w.lo || f.hi > w.hi)
						w = rg_any();
					if (v->v.a != s[i].a)
						w = rg_any();
					v->v = w;
				}
	}
	if (!x->why)
		rg_fail(x, CAR(forms), "a loop of the body whose values do not settle");
}

/* (dotimes (v count result) body): v below its count */
static rgv rg_dotimes(rgctx *x, L form, L fenv, rgvar **env, int depth)
{
	L spec = car(CDR(form)), decls = NIL, types = NIL, body;
	rgvar *saved = *env, *inner;
	rgv n = rg_fold(rg_asint(rg_eval(x, car(CDR(spec)), fenv, env, depth + 1))), v;
	int64_t hi = n.a == 0 ? n.hi : RG_INF;
	body = parse_body(CDR(CDR(form)), &decls, NULL);
	decl_types(decls, &types);
	v = rg_int(0, hi == RG_INF ? RG_INF : hi <= 0 ? 0 : hi - 1);
	inner = rg_bind(x, *env, car(spec), v, types);
	inner->tlo = v.lo;
	inner->thi = v.hi;
	rg_loop(x, body, fenv, &inner, depth);
	*env = saved;
	if (CONSP(CDR(CDR(spec)))) {
		rgv r;
		inner = rg_bind(x, *env, car(spec), n, NIL);
		r = rg_eval(x, car(CDR(CDR(spec))), fenv, &inner, depth + 1);
		*env = saved;
		return r;
	}
	return rg_top();
}

/* LOOP's FOR v FROM a {TO, UPTO, BELOW, DOWNTO, ABOVE} b: v's range, a hint for the binding its expansion
 * makes */
static L rg_loop_hints(rgctx *x, L form, L fenv, rgvar **env, int depth)
{
	L c = CDR(form), hints = x->hints;
	while (CONSP(c)) {
		L k = CAR(c);
		if (SYMBOLP(k) && !strcmp(SYM_NAME(k), "FOR") && CONSP(CDR(c)) && SYMBOLP(car(CDR(c))) &&
		    CONSP(CDR(CDR(c))) && SYMBOLP(car(CDR(CDR(c)))) && !strcmp(SYM_NAME(car(CDR(CDR(c)))), "FROM") &&
		    CONSP(CDR(CDR(CDR(c)))) && CONSP(CDR(CDR(CDR(CDR(c))))) && CONSP(CDR(CDR(CDR(CDR(CDR(c))))))) {
			L v = car(CDR(c)), from = car(CDR(CDR(CDR(c)))), dir = car(CDR(CDR(CDR(CDR(c)))));
			L to = car(CDR(CDR(CDR(CDR(CDR(c))))));
			const char *d = SYMBOLP(dir) ? SYM_NAME(dir) : "";
			rgv fa = rg_fold(rg_asint(rg_eval(x, from, fenv, env, depth + 1)));
			rgv tb = rg_fold(rg_asint(rg_eval(x, to, fenv, env, depth + 1)));
			int64_t lo = RG_NINF, hi = RG_INF;
			if (fa.a == 0 && tb.a == 0) {
				if (!strcmp(d, "TO") || !strcmp(d, "UPTO"))
					lo = fa.lo, hi = tb.hi;
				else if (!strcmp(d, "BELOW"))
					lo = fa.lo, hi = tb.hi == RG_INF ? RG_INF : tb.hi - 1;
				else if (!strcmp(d, "DOWNTO"))
					lo = tb.lo, hi = fa.hi;
				else if (!strcmp(d, "ABOVE"))
					lo = tb.lo == RG_NINF ? RG_NINF : tb.lo + 1, hi = fa.hi;
			}
			/* in the body the variable is within them (the end's test comes first); the value one step past
			 * the end, which the loop leaves it with, is the expansion's and not read by the body */
			if (lo != RG_NINF || hi != RG_INF)
				hints = cons(cons(v, cons(mk_int64(lo), mk_int64(hi))), hints);
			c = CDR(CDR(CDR(CDR(CDR(CDR(c))))));
			continue;
		}
		c = CDR(c);
	}
	return hints;
}

/* a call of FN, a function the program defines, with ARGS's values */
static rgv rg_call(rgctx *x, L op, L form, rgv *args, int nargs, int depth)
{
	L fn = SYM_FN(op), ll, decls = NIL, types = NIL, body, saved_blocks = x->blocks;
	rgvar *env = NULL;
	int i = 0, mode = 0, k, saved_nblk = x->nblk;
	rgv r;
	for (k = 0; k < x->ncall; k++)
		if (x->calls[k] == op) {
			rg_fail(x, form, "a function of the body calls itself");
			return rg_any();
		}
	if (x->ncall >= RG_MAXCALL) {
		rg_fail(x, form, "calls nested deeper than the analysis follows");
		return rg_any();
	}
	body = parse_body(FN_BODY(fn), &decls, NULL);
	decl_types(decls, &types);
	for (ll = FN_PARAMS(fn); CONSP(ll); ll = CDR(ll)) {
		L p = CAR(ll), s;
		rgv v;
		if (p == S_OPTIONAL) {
			mode = 1;
			continue;
		}
		if (p == S_KEY || p == S_REST || p == S_AUX || p == S_ALLOW_OTHER_KEYS) {
			mode = 2;
			continue;
		}
		s = CONSP(p) ? CAR(p) : p;
		if (mode == 0 || (mode == 1 && i < nargs))
			v = i < nargs ? args[i] : rg_top();
		else if (mode == 1 && CONSP(p) && CONSP(CDR(p)))
			v = rg_eval(x, car(CDR(p)), FN_FENV(fn), &env, depth + 1);
		else
			v = rg_any(); /* a key or rest: not followed */
		if (mode == 2 && !CONSP(p) && SYMBOLP(p))
			v = rg_top();
		env = rg_bind(x, env, s, v, types);
		i++;
	}
	x->calls[x->ncall++] = op;
	r = rg_progn(x, body, FN_FENV(fn), &env, depth);
	x->ncall--;
	x->blocks = saved_blocks;
	x->nblk = saved_nblk;
	return r;
}

/* the builtins whose call reads no element and changes nothing the body sees: their value is any */
static int rg_effect_prim(L op)
{
	return KIND(SYM_FN(op)) == K_PRIM && vf_effect_prim(PRIM_NAME(SYM_FN(op)));
}

static rgv rg_args(rgctx *x, L a, L fenv, rgvar **env, int depth, rgv *v, int max, int *n)
{
	*n = 0;
	for (; CONSP(a) && !x->why; a = CDR(a)) {
		rgv w = rg_eval(x, CAR(a), fenv, env, depth + 1);
		if (*n < max)
			v[(*n)++] = w;
	}
	return rg_top();
}

static rgv rg_arith(rgctx *x, L op, rgv *v, int n, int *done)
{
	const char *s = SYM_NAME(op);
	int64_t k;
	*done = 1;
	if (SYM_HOME(op) != pkg_cl && !core_sym(op, NV(WRAP)))
		goto no;
	if (strcmp(s, "+") && strcmp(s, "-") && strcmp(s, "*") && strcmp(s, "1+") && strcmp(s, "1-"))
		for (int i = 0; i < n; i++)
			v[i] = rg_fold(v[i]);
	if (!strcmp(s, "+")) {
		rgv r = rg_int(0, 0);
		for (int i = 0; i < n; i++)
			r = rg_add(r, v[i]);
		return r;
	}
	if (!strcmp(s, "-")) {
		rgv r;
		if (n == 1)
			return rg_neg(v[0]);
		r = n ? rg_asint(v[0]) : rg_int(0, 0);
		for (int i = 1; i < n; i++)
			r = rg_add(r, rg_neg(v[i]));
		return r;
	}
	if (!strcmp(s, "*")) {
		rgv r = rg_int(1, 1);
		for (int i = 0; i < n; i++)
			r = rg_mul(r, v[i]);
		return r;
	}
	if (!strcmp(s, "1+") && n == 1)
		return rg_add(v[0], rg_int(1, 1));
	if (!strcmp(s, "1-") && n == 1)
		return rg_add(v[0], rg_int(-1, -1));
	if (!strcmp(s, "ASH") && n == 2 && rg_const(v[1], &k) && k >= 0 && k < 62)
		return rg_scale(v[0], (int64_t)1 << k);
	if (!strcmp(s, "ASH") && n == 2 && rg_const(v[1], &k) && k < 0 && k > -64) {
		rgv a = rg_asint(v[0]);
		if (a.a == 0 && a.lo >= 0)
			return rg_int(a.lo >> -k, a.hi == RG_INF ? RG_INF : a.hi >> -k);
		return rg_any();
	}
	if (!strcmp(s, "LOGAND") && n >= 1) {
		int64_t m = RG_INF;
		int any = 0;
		for (int i = 0; i < n; i++)
			if (rg_const(v[i], &k) && k >= 0)
				m = k < m ? k : m, any = 1;
			else if (v[i].k == RG_INT && v[i].a == 0 && v[i].lo >= 0)
				m = v[i].hi < m ? v[i].hi : m, any = 1;
		if (any)
			return rg_int(0, m);
		return rg_any();
	}
	if ((!strcmp(s, "LOGIOR") || !strcmp(s, "LOGXOR")) && n >= 1) {
		int64_t m = 0;
		for (int i = 0; i < n; i++) {
			rgv a = rg_asint(v[i]);
			if (a.a != 0 || a.lo < 0 || a.hi == RG_INF)
				return rg_any();
			while (m < a.hi)
				m = m * 2 + 1;
		}
		return rg_int(0, m);
	}
	if ((!strcmp(s, "MOD") || !strcmp(s, "REM")) && n == 2 && rg_const(v[1], &k) && k > 0) {
		rgv a = rg_asint(v[0]);
		if (a.a == 0 && a.lo >= 0 && a.hi < k)
			return a;
		return !strcmp(s, "MOD") ? rg_int(0, k - 1) : rg_int(-(k - 1), k - 1);
	}
	if ((!strcmp(s, "MOD") || !strcmp(s, "REM")) && n == 2) {
		/* a divisor of a range above 0: below its largest (a remainder of a non-negative dividend too) */
		rgv a = rg_asint(v[0]), d = rg_asint(v[1]);
		/* a divisor of 0 traps */
		if (d.a == 0 && d.lo >= 0 && d.hi >= 1 && d.hi != RG_INF && (!strcmp(s, "MOD") || (a.a == 0 && a.lo >= 0)))
			return rg_int(0, d.hi - 1);
		return rg_any();
	}
	if ((!strcmp(s, "FLOOR") || !strcmp(s, "TRUNCATE")) && n == 2 && rg_const(v[1], &k) && k > 0) {
		rgv a = rg_asint(v[0]);
		if (a.a == 0 && a.lo >= 0)
			return rg_int(a.lo / k, a.hi == RG_INF ? RG_INF : a.hi / k);
		if (a.a % k == 0 && a.lo >= 0 && a.hi < k) {
			rgv r = rg_int(0, 0);
			r.a = a.a / k;
			return r;
		}
		return rg_any();
	}
	if ((!strcmp(s, "MIN") || !strcmp(s, "MAX")) && n >= 1) {
		rgv r = rg_asint(v[0]);
		for (int i = 1; i < n; i++) {
			rgv b = rg_asint(v[i]);
			if (r.a != 0 || b.a != 0) {
				/* min of i x A + .. and a constant: within both's bounds where A is 0 */
				if (s[1] == 'I' && b.a == 0 && r.a != 0)
					r = rg_int(RG_NINF, b.hi);
				else if (s[1] == 'I' && r.a == 0 && b.a != 0)
					r = rg_int(RG_NINF, r.hi);
				else
					return rg_any();
				continue;
			}
			if (s[1] == 'I')
				r = rg_int(r.lo < b.lo ? r.lo : b.lo, r.hi < b.hi ? r.hi : b.hi);
			else
				r = rg_int(r.lo > b.lo ? r.lo : b.lo, r.hi > b.hi ? r.hi : b.hi);
		}
		return r;
	}
	if (core_sym(op, NV(WRAP)) && n == 2 && rg_const(v[0], &k) && k > 0 && k < 63) {
		rgv a = rg_asint(v[1]);
		if (a.a == 0 && a.lo >= 0 && a.hi < ((int64_t)1 << k))
			return a;
		return rg_int(0, ((int64_t)1 << k) - 1);
	}
	if (!strcmp(s, "<") || !strcmp(s, ">") || !strcmp(s, "<=") || !strcmp(s, ">=") || !strcmp(s, "=") ||
	    !strcmp(s, "/=") || !strcmp(s, "ZEROP") || !strcmp(s, "PLUSP") || !strcmp(s, "MINUSP") ||
	    !strcmp(s, "LOGBITP") || !strcmp(s, "EVENP") || !strcmp(s, "ODDP") || !strcmp(s, "NOT") ||
	    !strcmp(s, "NULL") || !strcmp(s, "EQ") || !strcmp(s, "EQL"))
		return rg_top();
	if (!strcmp(s, "LOGNOT") || !strcmp(s, "ABS") || !strcmp(s, "LOGCOUNT") || !strcmp(s, "INTEGER-LENGTH"))
		return rg_any();
no:
	*done = 0;
	return rg_top();
}

static rgv rg_eval(rgctx *x, L form, L fenv, rgvar **env, int depth)
{
	L op, a, m;
	nview nv;
	if (x->why)
		return rg_top();
	if (--x->budget < 0) {
		rg_fail(x, form, "a body larger than the analysis walks");
		return rg_top();
	}
	if (depth > 3000) {
		rg_fail(x, form, "forms nested deeper than the analysis walks");
		return rg_top();
	}
	if (INTP(form)) {
		iv k = INT_IV(form);
		if (iv_fits_i64(k))
			return rg_int(iv_to_i64(k), iv_to_i64(k));
		return rg_any();
	}
	if (SYMBOLP(form)) {
		rgvar *v;
		if (form == NIL || form == T)
			return rg_top();
		if (form == x->lvar && !rg_find(*env, form)) {
			rgv r = rg_int(0, 0);
			r.a = 1;
			return r;
		}
		if ((v = rg_find(*env, form)))
			return v->v;
		if ((SYM_FLAGS(form) & SF_CONST) && (SYM_FLAGS(form) & SF_BOUND)) {
			L val = SYM_VALUE(form);
			if (INTP(val) && iv_fits_i64(INT_IV(val)))
				return rg_int(iv_to_i64(INT_IV(val)), iv_to_i64(INT_IV(val)));
			return rg_top();
		}
		if (SYM_FLAGS(form) & SF_SPECIAL)
			return rg_global(x, form, form);
		/* a variable of the function around the loop: read only (an assignment is refused), of its type */
		for (var *ov = x->ncall ? NULL : x->c->vars; ov; ov = ov->next)
			if (ov->sym == form) {
				int64_t lo, hi;
				int red = 0;
				for (L r = x->reds; CONSP(r); r = CDR(r))
					if (CAR(CAR(r)) == form)
						red = 1;
				/* a reduction's variable is the iteration's part: a term of its own, never its value */
				if (red && rg_lt_range(ov->t, &lo, &hi))
					return rg_atom(x, form, -3, lo, hi, ABSENT);
				if (ov->has_const && iv_fits_i64(ov->cval))
					return rg_int(iv_to_i64(ov->cval), iv_to_i64(ov->cval));
				if (rg_lt_range(ov->t, &lo, &hi))
					return rg_atom(x, form, -3, lo, hi, form);
				break;
			}
		return rg_top();
	}
	if (!CONSP(form))
		return rg_top();
	op = CAR(form);
	a = CDR(form);
	if (!SYMBOLP(op)) {
		rg_fail(x, form, "a call of a LAMBDA form");
		return rg_top();
	}
	nv = SYM_NV(op);
	if (op == S_QUOTE) {
		L q = car(a);
		if (INTP(q) && iv_fits_i64(INT_IV(q)))
			return rg_int(iv_to_i64(INT_IV(q)), iv_to_i64(INT_IV(q)));
		return rg_top();
	}
	if (op == S_DECLARE)
		return rg_top();
	if (op == S_FUNCTION) {
		rg_fail(x, form, "takes a function as a value");
		return rg_top();
	}
	if (SYM_FLAGS(op) & SF_SPECOP) {
		if (NV_EQ(nv, NV(LET)) || NV_EQ(nv, NV(LET_star)))
			return rg_let(x, form, fenv, env, depth, NV_EQ(nv, NV(LET_star)));
		if (NV_EQ(nv, NV(SETQ))) {
			rgv v = rg_top();
			for (; CONSP(a) && CONSP(CDR(a)) && !x->why; a = CDR(CDR(a))) {
				L s = CAR(a);
				rgvar *b = rg_find(*env, s);
				v = rg_eval(x, car(CDR(a)), fenv, env, depth + 1);
				if (b)
					b->v = b->tlo != RG_NINF || b->thi != RG_INF ? rg_clamp(v, b->tlo, b->thi) : v;
				else if (s == x->lvar)
					rg_fail(x, form, "assigns its loop variable");
				else if (SYMBOLP(s) && (SYM_FLAGS(s) & SF_SPECIAL))
					rg_log(x, s, -2, 1, rg_int(0, 0), form);
				else if (x->ncall == 0 && rg_red_check(x, s, v, form))
					; /* an accumulation of a reduction */
				else
					rg_fail(x, form, "assigns a variable of the function around it");
			}
			return v;
		}
		if (NV_EQ(nv, NV(IF)))
			return rg_if(x, form, fenv, env, depth);
		if (NV_EQ(nv, NV(PROGN)) || NV_EQ(nv, NV(LOCALLY)) || NV_EQ(nv, NV(EVAL_WHEN)))
			return rg_progn(x, NV_EQ(nv, NV(PROGN)) ? a : NV_EQ(nv, NV(LOCALLY)) ? parse_body(a, NULL, NULL) : CDR(a),
					fenv, env, depth);
		if (NV_EQ(nv, NV(BLOCK))) {
			/* its value: the last form's, joined with each RETURN-FROM's */
			L saved = x->blocks;
			int k = x->nblk;
			rgv r;
			if (k >= 64) {
				rg_fail(x, form, "BLOCKs nested deeper than the analysis keeps");
				return rg_top();
			}
			x->bres[k].k = 255; /* none yet */
			x->nblk++;
			x->blocks = cons(cons(car(a), mk_int64(k)), x->blocks);
			r = rg_progn(x, cdr(a), fenv, env, depth);
			if (x->bres[k].k != 255)
				r = rg_join(r, x->bres[k]);
			x->blocks = saved;
			x->nblk = k;
			return r;
		}
		if (NV_EQ(nv, NV(RETURN_FROM))) {
			rgv v = CONSP(CDR(a)) ? rg_eval(x, car(CDR(a)), fenv, env, depth + 1) : rg_top();
			for (L b = x->blocks; CONSP(b); b = CDR(b))
				if (car(CAR(b)) == car(a)) {
					int k = (int)iv_to_i64(INT_IV(CDR(CAR(b))));
					x->bres[k] = x->bres[k].k == 255 ? v : rg_join(x->bres[k], v);
					break;
				}
			return rg_top();
		}
		if (NV_EQ(nv, NV(THE))) {
			rgv v = rg_eval(x, car(CDR(a)), fenv, env, depth + 1);
			int64_t lo, hi;
			if (rg_type_range(car(a), &lo, &hi))
				v = rg_clamp(rg_asint(v), lo, hi);
			return v;
		}
		if (NV_EQ(nv, NV(TAGBODY))) {
			int tags = 0;
			for (L p = a; CONSP(p); p = CDR(p))
				if (!CONSP(CAR(p)))
					tags = 1;
			if (tags)
				rg_loop(x, a, fenv, env, depth);
			else
				(void)rg_progn(x, a, fenv, env, depth);
			return rg_top();
		}
		if (NV_EQ(nv, NV(GO)))
			return rg_top();
		if (NV_EQ(nv, NV(MULTIPLE_VALUE_BIND))) {
			rgvar *saved = *env, *inner;
			L vs;
			(void)rg_eval(x, car(CDR(a)), fenv, env, depth + 1);
			inner = *env;
			for (vs = car(a); CONSP(vs); vs = CDR(vs))
				inner = rg_bind(x, inner, CAR(vs), rg_top(), NIL);
			{
				rgv r = rg_progn(x, parse_body(CDR(CDR(a)), NULL, NULL), fenv, &inner, depth);
				*env = saved;
				return r;
			}
		}
		if (NV_EQ(nv, NV(MULTIPLE_VALUE_PROG1)) || NV_EQ(nv, NV(VALUES))) {
			rgv r = rg_top();
			int first = 1;
			for (L p = a; CONSP(p) && !x->why; p = CDR(p)) {
				rgv w = rg_eval(x, CAR(p), fenv, env, depth + 1);
				if (first)
					r = w, first = 0;
			}
			return r;
		}
		if (NV_EQ(nv, NV(MACROLET)))
			return rg_progn(x, parse_body(cdr(a), NULL, NULL), fenv_add_macrolet(car(a), fenv), env, depth);
		if (NV_EQ(nv, NV(LOAD_TIME_VALUE)))
			return rg_top();
		rg_fail(x, form, "a special form the analysis does not follow (FLET, LABELS, CATCH, UNWIND-PROTECT ...)");
		return rg_top();
	}
	if ((SYM_FLAGS(op) & SF_MACRO) && NV_EQ(nv, NV(DOTIMES)) && SYM_HOME(op) == pkg_cl)
		return rg_dotimes(x, form, fenv, env, depth);
	if ((SYM_FLAGS(op) & SF_MACRO) && SYM_HOME(op) == pkg_cl && !strcmp(SYM_NAME(op), "LOOP")) {
		L saved = x->hints;
		rgv r;
		x->hints = rg_loop_hints(x, form, fenv, env, depth);
		m = mexpand1(form, fenv);
		r = m != form ? rg_eval(x, m, fenv, env, depth + 1) : rg_top();
		x->hints = saved;
		return r;
	}
	m = mexpand1(form, fenv);
	if (m != form)
		return rg_eval(x, m, fenv, env, depth + 1);
	if (host_entry(op) != ABSENT) {
		rg_fail(x, form, "calls a host function");
		return rg_top();
	}
	if (core_sym(op, NV(PAR_WORKER)))
		return rg_int(0, 63);
	/* the elements */
	if (NV_EQ(nv, NV(AREF)) || NV_EQ(nv, NV(SVREF)) || NV_EQ(nv, NV(ELT)) || NV_EQ(nv, NV(ROW_MAJOR_AREF)) ||
	    !strcmp(SYM_NAME(op), "%AREF") || !strcmp(SYM_NAME(op), "CHAR") || !strcmp(SYM_NAME(op), "SCHAR")) {
		rgv arr = rg_eval(x, car(a), fenv, env, depth + 1), ix = rg_eval(x, car(CDR(a)), fenv, env, depth + 1);
		if (CONSP(CDR(CDR(a))))
			ix = rg_any(); /* more than one subscript */
		return rg_elem(x, arr, ix, 0, form);
	}
	if (!strcmp(SYM_NAME(op), "%SET-AREF") || NV_EQ(nv, NV(pct_SET_SVREF))) {
		rgv arr = rg_eval(x, car(a), fenv, env, depth + 1), ix = rg_eval(x, car(CDR(a)), fenv, env, depth + 1);
		rgv v = rg_eval(x, car(CDR(CDR(a))), fenv, env, depth + 1);
		(void)rg_elem(x, arr, ix, 1, form);
		return v;
	}
	if (NV_EQ(nv, NV(FUNCALL))) {
		L f = car(a), name = ABSENT;
		if (CONSP(f) && (CAR(f) == S_FUNCTION || CAR(f) == S_QUOTE))
			name = fn_name_sym(car(CDR(f)));
		if (name == ABSENT || !(SYM_FLAGS(name) & SF_FBOUND)) {
			rg_fail(x, form, "a FUNCALL of a function not known when lowered");
			return rg_top();
		}
		if (NV_EQ(SYM_NV(name), NV(setf_AREF)) || NV_EQ(SYM_NV(name), NV(setf_SVREF)) ||
		    NV_EQ(SYM_NV(name), NV(setf_ELT))) {
			rgv v = rg_eval(x, car(CDR(a)), fenv, env, depth + 1);
			rgv arr = rg_eval(x, car(CDR(CDR(a))), fenv, env, depth + 1);
			rgv ix = rg_eval(x, car(CDR(CDR(CDR(a)))), fenv, env, depth + 1);
			(void)rg_elem(x, arr, ix, 1, form);
			return v;
		}
		op = name;
		nv = SYM_NV(op);
		a = CDR(a);
		if (host_entry(op) != ABSENT) {
			rg_fail(x, form, "calls a host function");
			return rg_top();
		}
	}
	/* a struct's slots */
	if (NV_EQ(nv, NV(pct_STRUCT_REF)) || NV_EQ(nv, NV(pct_STRUCT_SET))) {
		int set = NV_EQ(nv, NV(pct_STRUCT_SET));
		rgv obj = rg_eval(x, car(a), fenv, env, depth + 1), val = rg_top();
		L qt = car(CDR(a)), ixf = car(CDR(CDR(a))), sname, slot, ty;
		int idx;
		int64_t lo, hi;
		if (set)
			val = rg_eval(x, car(CDR(CDR(CDR(a)))), fenv, env, depth + 1);
		if (!CONSP(qt) || CAR(qt) != S_QUOTE || !SYMBOLP(car(CDR(qt))) || !INTP(ixf)) {
			rg_fail(x, form, "a struct slot not known when lowered");
			return rg_top();
		}
		sname = car(CDR(qt));
		idx = (int)iv_to_i64(INT_IV(ixf));
		slot = nth(idx, struct_slots(sname));
		ty = car(CDR(CDR(slot)));
		if (obj.k != RG_OBJ) {
			/* a struct of unknown identity */
			rg_log(x, ABSENT, -1, set, rg_any(), form);
			return set ? val : rg_any();
		}
		if (CONSP(ty) && (sym_is(CAR(ty), NV(SIMPLE_ARRAY)) || sym_is(CAR(ty), NV(ARRAY)) ||
				  sym_is(CAR(ty), NV(VECTOR)))) {
			rgv r = rg_top();
			lt *t = lt_parse(ty, form);
			if (set) {
				if (!obj.priv)
					rg_log(x, obj.base, -1000 - idx, 1, rg_int(0, 0), form);
				return val;
			}
			if (!obj.priv)
				rg_log(x, obj.base, -1000 - idx, 0, rg_int(0, 0), form);
			r.k = RG_ARR;
			r.base = obj.base;
			r.slot = idx;
			r.priv = obj.priv;
			if (!(t && t->k == LT_ARRAY && rg_lt_range(t->elem, &r.elo, &r.ehi)))
				r.elo = r.ehi = 0;
			return r;
		}
		if (obj.priv)
			return set ? val : rg_any();
		rg_log(x, obj.base, -1000 - idx, set, rg_int(0, 0), form);
		if (set)
			return val;
		if (!rg_type_range(ty, &lo, &hi))
			lo = RG_NINF, hi = RG_INF;
		return rg_atom(x, obj.base, -1000 - idx, lo, hi,
			       obj.base != ABSENT ? list4(op, obj.base, list2(S_QUOTE, sname), ixf) : ABSENT);
	}
	if (NV_EQ(nv, NV(MAKE_ARRAY)) || !strcmp(SYM_NAME(op), "%MAKE-ARRAY")) {
		rgv r = rg_top(), d;
		int n;
		rgv vs[8];
		(void)rg_args(x, a, fenv, env, depth, vs, 8, &n);
		(void)d;
		r.k = RG_ARR;
		r.priv = 1;
		r.base = ABSENT;
		r.elo = r.ehi = 0;
		return r;
	}
	if (!strcmp(SYM_NAME(op), "%MAKE-STRUCT")) {
		rgv r = rg_top(), vs[8];
		int n;
		(void)rg_args(x, CDR(a), fenv, env, depth, vs, 8, &n);
		r.k = RG_OBJ;
		r.priv = 1;
		r.base = ABSENT;
		return r;
	}
	if (!(SYM_FLAGS(op) & SF_FBOUND)) {
		rg_fail(x, form, "calls a function with no definition");
		return rg_top();
	}
	{
		rgv vs[32];
		int n, done;
		rgv r;
		(void)rg_args(x, a, fenv, env, depth, vs, 32, &n);
		if (x->why)
			return rg_top();
		if (KIND(SYM_FN(op)) == K_FN && (SYM_HOME(op) != pkg_cl || !strncmp(SYM_NAME(op), "(SETF ", 6))) {
			if (list_length(a) > 32) {
				rg_fail(x, form, "a call of more than 32 arguments");
				return rg_top();
			}
			return rg_call(x, op, form, vs, n, depth + 1);
		}
		r = rg_arith(x, op, vs, n, &done);
		if (done)
			return r;
		if (KIND(SYM_FN(op)) == K_FN)
			return rg_call(x, op, form, vs, n, depth + 1);
		if (rg_effect_prim(op)) {
			rg_fail(x, form, "calls a builtin that changes something");
			return rg_top();
		}
		return rg_top();
	}
}

/* ---- the accesses apart ----------------------------------------------------------------------------- */

/* the smallest d >= 1 (at most LIM) with A x d in [L, H], or 0 when none */
static int64_t rg_first_meet(int64_t A, int64_t L, int64_t H, int64_t lim)
{
	int64_t d;
	if (A == 0 || L > H)
		return 0;
	if (A < 0) {
		int64_t t = -H;
		H = L == RG_NINF ? RG_INF : -L;
		L = t == RG_INF ? RG_NINF : t;
		A = -A;
	}
	if (H < A)
		return 0; /* d >= 1 gives A x d >= A */
	/* the first multiple of A at least max(L, A) */
	if (L <= A)
		d = 1;
	else
		d = (int64_t)(((__int128)L + A - 1) / A);
	if ((__int128)d * A > H)
		return 0;
	return d > lim ? 0 : d;
}

/* -> 0 dependent (x->why says why), or the largest count for which the iterations are apart (RG_INF:
 * any) */
static int64_t rg_apart(rgctx *x, int64_t count_hi)
{
	int i, j;
	int64_t bound = RG_INF;
	int writes = 0;
	for (i = 0; i < x->nacc; i++)
		if (x->acc[i].w)
			writes = 1;
	for (i = 0; i < x->nacc; i++) {
		rgacc *p = &x->acc[i];
		if (p->base == ABSENT && (p->w || writes)) {
			rg_fail(x, p->form, p->w ? "writes an array or struct of unknown identity"
						 : "reads an array or struct of unknown identity while it writes one");
			return 0;
		}
	}
	for (i = 0; i < x->nacc; i++) {
		rgacc *p = &x->acc[i];
		if (!p->w)
			continue;
		for (j = 0; j < x->nacc; j++) {
			rgacc *q = &x->acc[j];
			rgv pv = p->ix, qv = q->ix;
			int64_t L, H, d;
			if (q->base != p->base || q->slot != p->slot)
				continue;
			/* terms the same in both cancel between two iterations; others are taken at their ranges */
			if (!rg_same_terms(&pv, &qv))
				pv = rg_fold(pv), qv = rg_fold(qv);
			if (pv.lo == RG_NINF || pv.hi == RG_INF || qv.lo == RG_NINF || qv.hi == RG_INF) {
				rg_fail(x, p->form, p->slot <= -1000 || p->slot == -2 ? "writes a value every iteration shares"
										      : "writes an element at an index it cannot bound");
				return 0;
			}
			if (pv.a == qv.a) {
				if (pv.a == 0) {
					/* the same elements in every iteration */
					if (count_hi > 1) {
						rg_fail(x, p->form, p->slot <= -1000 || p->slot == -2
									? "writes a value every iteration shares"
									: "writes an element every iteration may touch");
						return 0;
					}
					continue;
				}
				L = rg_badd(qv.lo, -pv.hi);
				H = rg_badd(qv.hi, -pv.lo);
				d = rg_first_meet(pv.a, L, H, RG_INF);
				{
					int64_t d2 = rg_first_meet(-pv.a, L, H, RG_INF);
					if (d2 && (!d || d2 < d))
						d = d2;
				}
				if (d && d < bound)
					bound = d; /* apart while the count is at most d */
			} else {
				int64_t pl, ph, ql, qh, n = count_hi == RG_INF ? 0 : count_hi;
				rg_span(pv, n, &pl, &ph);
				rg_span(qv, n, &ql, &qh);
				if (!(ph < ql || qh < pl)) {
					rg_fail(x, p->form, "writes elements another iteration reads or writes at another stride");
					return 0;
				}
			}
		}
	}
	if (bound != RG_INF && bound >= count_hi)
		return RG_INF;
	if (bound != RG_INF && bound <= 1) {
		rg_fail(x, ABSENT, "two iterations meet at once");
		return 0;
	}
	return bound;
}

/* ---- recognition ------------------------------------------------------------------------------------ */

typedef struct {
	int ok;           /* 1 independent */
	int64_t count_max; /* RG_INF, or the guard count <= count_max */
	int64_t count_hi;  /* the largest count the loop may have (under the caps) */
	int ncaps;
	rgatom caps[RG_MAXCAP]; /* hi: the guard atom <= hi */
	const char *why;
	L why_form;
	L reds; /* ((sym . op) ...): the loop's reductions, each worker's part merged after it */
} rgres;

static int rg_run(fctx *c, L form, const rgatom *caps, int ncaps, rgres *out, rgctx *keep)
{
	rgctx x;
	L spec = car(CDR(form)), decls = NIL, body;
	rgvar *env = NULL;
	rgv n;
	int64_t chi, b;
	int i;
	memset(&x, 0, sizeof x);
	rg_cur = &x;
	x.c = c;
	x.reds = rg_reductions(c, form);
	x.budget = RG_BUDGET;
	x.lvar = car(spec);
	x.hints = NIL;
	x.blocks = NIL;
	for (i = 0; i < ncaps && i < RG_MAXATOM; i++) {
		x.caps[i].base = caps[i].base;
		x.caps[i].slot = caps[i].slot;
		x.caps[i].clo = caps[i].lo;
		x.caps[i].cap = caps[i].hi;
	}
	x.ncaps = ncaps;
	n = rg_asint(rg_eval(&x, car(CDR(spec)), c->fenv, &env, 0));
	{
		int ca = n.k == RG_INT && n.a == 0 && n.nt == 1 && n.co[0] == 1 ? n.at[0] : -1;
		n = rg_fold(n);
		if (keep)
			keep->count_atom = ca;
	}
	chi = n.a == 0 && n.hi >= 0 ? n.hi : RG_INF;
	body = parse_body(CDR(CDR(form)), &decls, NULL);
	if (!x.why)
		(void)rg_progn(&x, body, c->fenv, &env, 0);
	b = x.why ? 0 : rg_apart(&x, chi);
	memset(out, 0, sizeof *out);
	out->ok = !x.why && b != 0;
	out->count_max = b;
	out->count_hi = chi;
	out->why = x.why;
	out->why_form = x.why_form;
	out->reds = x.reds;
	if (keep) {
		keep->natoms = x.natoms;
		memcpy(keep->atoms, x.atoms, sizeof x.atoms);
	}
	rg_free(&x);
	return out->ok;
}

/* the loop FORM recognised: proved for every count, or under the guards the search finds -> 1 */
static int rg_recognise(fctx *c, L form, rgres *res)
{
	rgctx seen;
	rgatom caps[RG_MAXCAP];
	int ncaps = 0, i;
	memset(&seen, 0, sizeof seen);
	if (rg_run(c, form, NULL, 0, res, &seen))
		return 1;
	/* the loop-invariant values it reads, capped: the box of caps under which it is proved. All start at
	 * their least (the count 0, the others 1); each in turn (the count's first) is raised to the largest
	 * cap that still proves it with the others' (a proof under a cap holds under a smaller one: a
	 * bisection), not capped at all when the whole of its type proves it. Each lower bound then goes back
	 * to its type's where that still proves it. A box that pins a value to one point, lets the loop run
	 * once at most, or has more than RG_MAXCAP caps, is not kept */
	{
		rgatom box[RG_MAXATOM];
		int nb = 0, order[RG_MAXATOM], no = 0, ca = seen.count_atom, k;
		rgres r;
		for (i = 0; i < seen.natoms; i++)
			if (seen.atoms[i].form != ABSENT && seen.atoms[i].thi > (seen.atoms[i].tlo < 0 ? 0 : seen.atoms[i].tlo)) {
				box[nb] = seen.atoms[i];
				/* the count from 0; another value from 1 (a divisor, a length of one) */
				box[nb].hi = box[nb].tlo < 0 ? 0 : box[nb].tlo;
				if (i != ca && box[nb].hi < 1 && box[nb].thi >= 1)
					box[nb].hi = 1;
				box[nb].lo = box[nb].hi;
				if (i == ca)
					order[no++] = nb;
				nb++;
			}
		for (k = 0; k < nb; k++)
			if (no == 0 || order[0] != k)
				order[no++] = k;
		if (nb == 0 || !rg_run(c, form, box, nb, &r, NULL))
			return rg_run(c, form, NULL, 0, res, NULL);
		for (k = 0; k < no; k++) {
			rgatom *t = &box[order[k]];
			int64_t lo = t->hi, hi = t->thi == RG_INF || t->thi > ((int64_t)1 << 32) ? ((int64_t)1 << 32) : t->thi;
			t->hi = t->thi;
			if (rg_run(c, form, box, nb, &r, NULL))
				continue; /* its whole type proves it: no cap */
			while (lo < hi) {
				int64_t mid = lo + (hi - lo + 1) / 2;
				t->hi = mid;
				if (rg_run(c, form, box, nb, &r, NULL))
					lo = mid;
				else
					hi = mid - 1;
			}
			t->hi = lo;
		}
		/* each lower bound back to its type's, where that still proves it */
		for (k = 0; k < no; k++) {
			rgatom *t = &box[order[k]];
			int64_t keep = t->lo;
			t->lo = t->tlo;
			if (!rg_run(c, form, box, nb, &r, NULL))
				t->lo = keep;
		}
		for (k = 0, ncaps = 0; k < nb; k++)
			if (box[k].hi < box[k].thi || box[k].lo > box[k].tlo) {
				/* a guard that pins a value to one point holds almost never: not worth the loop twice */
				if (box[k].lo == box[k].hi && order[0] != k)
					return rg_run(c, form, NULL, 0, res, NULL);
				if (ncaps == RG_MAXCAP)
					return rg_run(c, form, NULL, 0, res, NULL);
				caps[ncaps++] = box[k];
			}
		if (rg_run(c, form, caps, ncaps, &r, NULL) && r.count_hi >= 2 && (r.count_max == RG_INF || r.count_max >= 2)) {
			*res = r;
			res->ncaps = ncaps;
			memcpy(res->caps, caps, sizeof(rgatom) * (size_t)ncaps);
			return 1;
		}
	}
	return rg_run(c, form, NULL, 0, res, NULL);
}

/* where FORM is, for the messages */
static void rg_where(L form, char *buf, size_t n)
{
	snprintf(buf, n, "%s:%ld", lowering_fn ? lowering_fn : "?", (long)OBJ_LINE(form));
}

static void rg_say_reds(const rgres *r)
{
	static const char *const ops[] = {"?", "+", "logior", "logxor", "logand", "min", "max"};
	L p;
	if (r->reds == NIL)
		return;
	fprintf(stderr, "; reductions:");
	for (p = r->reds; CONSP(p); p = CDR(p)) {
		int op = (int)iv_to_i64(INT_IV(CDR(CAR(p))));
		fprintf(stderr, " %s %s", SYM_NAME(CAR(CAR(p))), ops[op >= 1 && op <= 6 ? op : 0]);
	}
}

/* --indep-debug: what the recognition says of the loop FORM, DECLARED when it has (declare (independent)) */
static void rg_say(L form, int declared, const rgres *r)
{
	char w[256];
	int i;
	if (!ctil_opt.indep_debug)
		return;
	rg_where(form, w, sizeof w);
	fprintf(stderr, "ctil: recognise %s%s: ", w, declared ? " (declared)" : "");
	if (!r->ok) {
		fprintf(stderr, "dependent: %s", r->why ? r->why : "?");
		if (r->why_form != ABSENT && r->why_form && OBJ_LINE(r->why_form))
			fprintf(stderr, " (line %ld)", (long)OBJ_LINE(r->why_form));
		fprintf(stderr, "%s\n", declared ? ": a missed proof or a wrong mark" : "");
		return;
	}
	if (r->count_max == RG_INF && r->ncaps == 0) {
		fprintf(stderr, "independent (static");
		rg_say_reds(r);
		fprintf(stderr, ")\n");
		return;
	}
	fprintf(stderr, "independent (hybrid:");
	if (r->count_max != RG_INF)
		fprintf(stderr, " count <= %lld", (long long)r->count_max);
	for (i = 0; i < r->ncaps; i++) {
		char *s = print_to_string(r->caps[i].form, 1);
		fprintf(stderr, "%s ", r->count_max != RG_INF || i ? "," : "");
		if (r->caps[i].lo > r->caps[i].tlo)
			fprintf(stderr, "%lld <= ", (long long)r->caps[i].lo);
		fprintf(stderr, "%s", s);
		if (r->caps[i].hi < r->caps[i].thi)
			fprintf(stderr, " <= %lld", (long long)r->caps[i].hi);
	}
	rg_say_reds(r);
	fprintf(stderr, ")\n");
}

/* the loop FORM as the plan engine's, under the guards: (let ((n count)) (if guard (independent) (ordinary)))
 * -> the form to lower, or ABSENT when it is not recognised (or APPLY is 0: a ctil with no plan engine) */
static L rg_rewrite(fctx *c, L form, int apply)
{
	L r = memo_get(form, RG_MEMO), spec, decls, nn, indep, plain, guard = NIL, body;
	rgres res;
	int i;
	if (r != ABSENT)
		return r == NIL ? ABSENT : r;
	memo_put(form, RG_MEMO, NIL);
	if (pg_exits(cons(intern("PROGN"), parse_body(CDR(CDR(form)), NULL, NULL)), c->fenv, NIL, NIL, 0)) {
		memset(&res, 0, sizeof res);
		res.why = "leaves the loop (RETURN-FROM or GO out of it)";
		res.why_form = form;
		rg_say(form, 0, &res);
		return ABSENT;
	}
	if (!rg_recognise(c, form, &res)) {
		rg_say(form, 0, &res);
		return ABSENT;
	}
	rg_say(form, 0, &res);
	if (!apply)
		return ABSENT; /* a ctil with no plan engine (ctil1): said, not planned */
	spec = car(CDR(form));
	decls = NIL;
	body = parse_body(CDR(CDR(form)), &decls, NULL);
	nn = make_symbol("N");
	{
		L ispec = CONSP(CDR(CDR(spec))) ? list3(car(spec), nn, copy_tree_loc(car(CDR(CDR(spec)))))
						 : list2(car(spec), nn);
		L pspec = CONSP(CDR(CDR(spec))) ? list3(car(spec), nn, copy_tree_loc(car(CDR(CDR(spec)))))
						 : list2(car(spec), nn);
		indep = copy_loc(cons(cl_sym("DOTIMES"),
				      cons(ispec, cons(list2(S_DECLARE, list1(intern("INDEPENDENT"))),
						       append2(copy_tree_loc(decls), copy_tree_loc(body))))),
				 form);
		plain = copy_loc(cons(cl_sym("DOTIMES"), cons(pspec, append2(copy_tree_loc(decls), copy_tree_loc(body)))),
				 form);
	}
	memo_put(plain, RG_MEMO, NIL);
	memo_put(indep, RG_MEMO + 1, T); /* the solver's, not a mark to report */
	if (res.reds != NIL)
		memo_put(indep, RG_MEMO + 2, res.reds); /* lw_independent's reductions */
	if (res.count_max != RG_INF)
		guard = cons(list3(cl_sym("<="), nn, mk_int64(res.count_max)), guard);
	for (i = 0; i < res.ncaps; i++) {
		if (res.caps[i].hi < res.caps[i].thi)
			guard = cons(list3(cl_sym("<="), copy_tree_loc(res.caps[i].form), mk_int64(res.caps[i].hi)), guard);
		if (res.caps[i].lo > res.caps[i].tlo)
			guard = cons(list3(cl_sym(">="), copy_tree_loc(res.caps[i].form), mk_int64(res.caps[i].lo)), guard);
	}
	if (guard == NIL)
		r = copy_loc(list3(cl_sym("LET"), list1(list2(nn, car(CDR(spec)))), indep), form);
	else
		r = copy_loc(list3(cl_sym("LET"), list1(list2(nn, car(CDR(spec)))),
				   list4(cl_sym("IF"), cons(cl_sym("AND"), guard), indep, plain)),
			     form);
	memo_put(form, RG_MEMO, r);
	return r;
}
