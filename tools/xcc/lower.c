/* SPDX-License-Identifier: GPL-3.0-or-later */
/*
 * lower.c: the typed tree to the C bitcode of src/isa/cbc (its README.md is
 * the specification of the instructions).
 *
 * The convention is this file's, not the ISA's:
 *   r0..r7     the arguments and, in r0, the result, each zero-extended
 *              from the width of its C type
 *   r16..r79   the values of the expression being worked out: the value at
 *              depth d is in r(16 + d)
 *   r254       the return address (the ISA's), r255 the stack pointer
 * A function's frame, from r255 up: the return address, a slot for each
 * expression value that a call has to keep, then a slot for every parameter
 * and local object. A scalar object whose address is not taken can live in a
 * register, r80 to r252, while it is live ("objects in registers" below);
 * its slot then holds it only while a call runs.
 *
 * The unit is lowered twice. The first pass gives each label its address and
 * each function its frame; the second writes the words. Both passes write the
 * same number of words: a constant's length depends on its value alone, and
 * an address is always one li.
 *
 * A call of a function this unit defines with always_inline, declared static
 * inline with a body of at most INL_SMALL nodes, or static with one of at
 * most INL_STATIC, is lowered in place
 * ("inlining" below), from what the tree says alone, so that both passes
 * choose the same.
 *
 * What it cannot lower it refuses, with a name.
 */
#include <setjmp.h>
#include <stdarg.h>
#include <stdlib.h>
#include <string.h>

#include "cc.h"

enum {
	O_ADD = 0x01, O_SUB, O_MUL, O_DIVU, O_DIVS, O_REMU, O_REMS, O_AND, O_OR,
	O_XOR, O_SHL, O_SHRU, O_SHRS,
	O_EQ = 0x10, O_NE, O_LTU, O_LTS, O_LEU, O_LES,
	O_ZEXT = 0x18, O_SEXT, O_LI, O_LIH, O_ADDI,
	O_LD = 0x20, O_ST, O_LDA, O_STL, O_CAS, O_AMOADD, O_AMOAND, O_AMOOR, O_AMOXOR,
	O_AMOXCHG, O_FENCE,
	O_BR = 0x30, O_BNZ, O_BZ, O_CALL, O_CALLR, O_JR,
	O_SYS = 0x36, O_HCALL, O_HALT = 0x3F,
	O_FADD = 0x40, O_FSUB, O_FMUL, O_FDIV, O_FSQRT,
	O_FEQ = 0x48, O_FNE, O_FLT, O_FLE, O_FCVT, O_ITOF, O_UTOF, O_FTOI, O_FTOU
};
enum { SH_DAB, SH_DA, SH_DAI, SH_IAB, SH_DI, SH_AI, SH_I, SH_A, SH_K, SH_AB, SH_NONE };
static const struct {
	uint8_t op, shape, wide;
	const char *name;
} insn[] = {
	{O_ADD, SH_DAB, 1, "add"}, {O_SUB, SH_DAB, 1, "sub"}, {O_MUL, SH_DAB, 1, "mul"},
	{O_DIVU, SH_DAB, 1, "divu"}, {O_DIVS, SH_DAB, 1, "divs"},
	{O_REMU, SH_DAB, 1, "remu"}, {O_REMS, SH_DAB, 1, "rems"},
	{O_AND, SH_DAB, 1, "and"}, {O_OR, SH_DAB, 1, "or"}, {O_XOR, SH_DAB, 1, "xor"},
	{O_SHL, SH_DAB, 1, "shl"}, {O_SHRU, SH_DAB, 1, "shru"}, {O_SHRS, SH_DAB, 1, "shrs"},
	{O_EQ, SH_DAB, 1, "eq"}, {O_NE, SH_DAB, 1, "ne"}, {O_LTU, SH_DAB, 1, "ltu"},
	{O_LTS, SH_DAB, 1, "lts"}, {O_LEU, SH_DAB, 1, "leu"}, {O_LES, SH_DAB, 1, "les"},
	{O_ZEXT, SH_DA, 1, "zext"}, {O_SEXT, SH_DA, 1, "sext"},
	{O_LI, SH_DI, 0, "li"}, {O_LIH, SH_DI, 0, "lih"}, {O_ADDI, SH_DAI, 0, "addi"},
	{O_LD, SH_DAI, 1, "ld"}, {O_ST, SH_IAB, 1, "st"},
	{O_LDA, SH_DA, 1, "lda"}, {O_STL, SH_AB, 1, "stl"}, {O_CAS, SH_DAB, 1, "cas"},
	{O_AMOADD, SH_DAB, 1, "amoadd"}, {O_AMOAND, SH_DAB, 1, "amoand"},
	{O_AMOOR, SH_DAB, 1, "amoor"}, {O_AMOXOR, SH_DAB, 1, "amoxor"},
	{O_AMOXCHG, SH_DAB, 1, "amoxchg"}, {O_FENCE, SH_NONE, 0, "fence"},
	{O_BR, SH_I, 0, "br"}, {O_BNZ, SH_AI, 0, "bnz"}, {O_BZ, SH_AI, 0, "bz"},
	{O_CALL, SH_I, 0, "call"}, {O_CALLR, SH_A, 0, "callr"}, {O_JR, SH_A, 0, "jr"},
	{O_SYS, SH_K, 0, "sys"}, {O_HCALL, SH_K, 0, "hcall"},
	{O_FADD, SH_DAB, 1, "fadd"}, {O_FSUB, SH_DAB, 1, "fsub"}, {O_FMUL, SH_DAB, 1, "fmul"},
	{O_FDIV, SH_DAB, 1, "fdiv"}, {O_FSQRT, SH_DA, 1, "fsqrt"},
	{O_FEQ, SH_DAB, 1, "feq"}, {O_FNE, SH_DAB, 1, "fne"}, {O_FLT, SH_DAB, 1, "flt"},
	{O_FLE, SH_DAB, 1, "fle"}, {O_FCVT, SH_DA, 1, "fcvt"}, {O_ITOF, SH_DA, 1, "itof"},
	{O_UTOF, SH_DA, 1, "utof"}, {O_FTOI, SH_DA, 1, "ftoi"}, {O_FTOU, SH_DA, 1, "ftou"},
};

#define R_LR 254
#define R_SP 255
#define R_RES 8			/* where a struct or union result goes */
#define R_VA 9			/* the area of the variable arguments */
#define R_T 16			/* the first expression register */
#define MAXD 60			/* the deepest expression value */
#define R_OBJ 80			/* the first register of an object */
#define R_OBJ_END 252		/* one past the last */
#define R_TP 252		/* the thread pointer: the host sets it per thread */
#define R_SCR 253		/* a big frame's offsets, past 16 bits */
#define MAXARG 8
#define NOOFF 0xffffffffu
/* the alignment of the zeroed data after the image (bss_base), the largest an object there takes */
#define BSS_ALIGN 64u
#define INL_SMALL 40		/* the nodes of a static inline body lowered in place */
#define INL_STATIC 40		/* of a static function's not declared inline */
#define INL_NEST 8		/* bodies in place within one another */
#define INL_SELF 2		/* of one function, its own recursion */

/* a unit's own tables, indexed by its symbols and nodes */
struct lunit {
	struct cf_unit *u;
	uint32_t *symoff, *fnlab, *caselab, *stroff;
	uint8_t *symreg;
	/* inbss: an object with static storage that no declaration of its unit
	 * initialises (hasinit 0), placed in the zeroed data after the image (its
	 * symoff counts from there): the image keeps its size, not its zeros */
	uint8_t *hasinit, *inbss;
	uint8_t *live;			/* a function the program reaches (reach_statics) */
	uint32_t *sdecl, *shi, *npos;
	uint64_t *sweight;
	uint32_t *def;			/* the definition a name with linkage
					 * stands for: an entry of L.defs */
};

/* a function or object with external linkage that a unit defines */
struct ldef {
	uint32_t name;			/* interned */
	uint32_t unit, sym;
};

static struct {
	struct cf_unit *u;
	const struct cc_target *tg;
	int pass;
	struct lunit *units;
	uint32_t nunit, cur;
	struct ldef *defs;
	uint32_t ndef, cdef;
	uint32_t *defh, cdefh;		/* each definition by its name, a hash */
	/* -k: a refused function or object is reported, left out, and the
	 * next one lowered; the names no unit defines are listed */
	int keep_going;
	/* CC_LOWER_HOST: the host table, each function no unit defines that a
	 * call names, in the order of the first call: its name (interned) and
	 * its signature ("r:aa...", host_sig); hostoff its place in the data
	 * (laid out at the end of the first pass), NOOFF before */
	int host;
	/* CC_LOWER_CODE_PAGE: the code's words to a whole page */
	int code_page;
	uint32_t *hostname, nhost, chost, hostoff;
	char **hostsig;
	uint32_t nrefused, nrefused_fn;
	uint32_t *undef, nundef, cundef;
	uint64_t base;
	uint64_t *w;
	uint32_t nw, cw;
	uint32_t codewords;		/* of pass 1 */
	struct sbuf *lst;
	uint32_t *lab, nlab, clab;	/* a label's word */
	uint32_t *symoff;		/* a symbol's place: frame or data */
	uint8_t *hasinit, *inbss;	/* the current unit's (struct lunit) */
	uint8_t *live;
	uint32_t *fnlab;		/* a function symbol's label */
	uint32_t *caselab;		/* a case node's label */
	uint32_t *stroff;		/* a string node's place in the data */
	/* objects in registers (the analysis below) */
	uint8_t *symreg;		/* a symbol's register, 0: the frame */
	uint32_t *sdecl, *shi;		/* where it is declared and last live */
	uint64_t *sweight;		/* its uses, weighted by loop depth */
	uint32_t *npos;			/* a node's position in its function */
	uint32_t *regsym, nregsym, cregsym;	/* the symbols with a register */
	uint32_t *fregs;		/* a function's first entry in regsym */
	/* a function's entries of regsym by register, each register's in
	 * the order of their ranges (kept), from kfirst[fi * (number of
	 * object registers + 1) + register - R_OBJ]: at a call, the live
	 * object of each register is one search */
	uint32_t *kept, nkept, ckept, *kfirst;
	uint8_t *data;
	uint32_t ndata, cdata;
	/* the zeroed data after the image: nbss bytes; ndata_fixed the data's
	 * size the first pass left, where the second takes the zeroed data to
	 * start (the image's words: the code, the data, the thread copies) */
	uint32_t nbss, ndata_fixed;
	/* thread storage: each thread's block holds the objects with an
	 * initialiser (their values, tls, ntinit bytes, are the image's copy),
	 * then the others; a symbol's symoff is its place in the block */
	uint8_t *tls;
	uint32_t ntinit, ntls, tlsalign;
	int in_tls;			/* init_data writes to tls */
	uint32_t host_const;		/* a host object whose address was asked as a constant */
	uint32_t tls_const;		/* a thread-local whose address was asked
					 * for as a constant (lvalue_addr) */
	/* the constructors, in the order they run (ctor_order), and the place
	 * of their table __xcc_ctors in the data, + 1 */
	uint32_t *ctor_unit, *ctor_sym, nctor;
	uint32_t ctoroff;
	/* the function being lowered */
	uint32_t fi, floc, fsave, *locs, *saves, cfn;
	/* a function whose frame is above 32752 bytes: each place in it
	 * reached with a constant in R_SCR, the same words in every pass;
	 * big_new, one found in this pass 1, which then runs again */
	uint8_t *big;
	int big_new;
	uint32_t fty, retlab;
	uint32_t fres, fva;		/* the frame slots of R_RES and R_VA */
	/* the function's labels; from gfirst on, those of the innermost body in place */
	uint32_t *gname, *glab, ngoto, cgoto, gfirst;
	uint32_t brk[64], cnt[64];
	int nbrk, ncnt;
	/* inlining: the depth statements work at (0 outside an inlined body),
	 * the bodies being lowered in place, innermost last, and the symbols
	 * whose register they changed, with the one to give back */
	int db;
	struct linl {
		uint32_t sym, fty, lab, res;	/* res: an aggregate result's frame place */
		uint32_t pos;			/* the outermost call's position (keep) */
		int d;				/* its result's depth */
	} inl[INL_NEST];
	int ninl;
	uint32_t *isym, nisym, cisym;
	uint8_t *ireg;
	uint32_t *ioff;			/* the frame place each binding hid (inl_bind) */
	const char *fname;
	jmp_buf jb;
	struct sbuf *err, *note;	/* note: what does not stop the lowering (inl_note) */
} L;

#define A_ (L.u->A)
#define S_ (L.u->S)

#if defined(__GNUC__) || defined(__xspe_cc__)
__attribute__((noreturn))
#endif
static void
refuse(const char *fmt, ...)
{
	va_list ap;
	char buf[256];

	va_start(ap, fmt);
	vsnprintf(buf, sizeof buf, fmt, ap);
	va_end(ap);
	/* with -k both passes refuse the same; the second one says it */
	if (!L.keep_going || L.pass == 2)
		sb_printf(L.err, "%s%s: not lowered%s%s: %s", L.err->n ? "\n" : "",
		    L.u->path, L.fname ? ", in " : "", L.fname ? L.fname : "", buf);
	longjmp(L.jb, 1);
}

/* -k: a name that no unit defines, listed once at the end */
static void
undefined(uint32_t name)
{
	uint32_t i;

	for (i = 0; i < L.nundef; i++)
		if (L.undef[i] == name)
			return;
	if (L.nundef == L.cundef) {
		L.cundef = newcap(L.cundef, L.nundef + 1);
		L.undef = xrealloc(L.undef, L.cundef * sizeof *L.undef);
	}
	L.undef[L.nundef++] = name;
}

/* the unit k's tables as the current ones */
static void
enter(uint32_t k)
{
	struct lunit *lu = &L.units[k];

	L.cur = k;
	L.u = lu->u;
	L.symoff = lu->symoff;
	L.hasinit = lu->hasinit;
	L.inbss = lu->inbss;
	L.live = lu->live;
	L.fnlab = lu->fnlab;
	L.caselab = lu->caselab;
	L.stroff = lu->stroff;
	L.symreg = lu->symreg;
	L.sdecl = lu->sdecl;
	L.shi = lu->shi;
	L.sweight = lu->sweight;
	L.npos = lu->npos;
}

/* ---- words ---- */

static void
word(int op, int w, uint32_t d, uint32_t a, uint32_t b)
{
	uint64_t v = (uint64_t)op << 56 | (uint64_t)w << 52 |
	    (uint64_t)(d & 0xffff) << 32 | (uint64_t)(a & 0xffff) << 16 | (b & 0xffff);

	if (L.nw == L.cw) {
		L.cw = newcap(L.cw, L.nw + 1);
		L.w = xrealloc(L.w, L.cw * sizeof *L.w);
	}
	if (L.pass == 2 && L.lst) {
		size_t i;
		int32_t imm = (int32_t)(a << 16 | (b & 0xffff));

		for (i = 0; insn[i].op != op && i < sizeof insn / sizeof *insn; i++)
			;
		sb_printf(L.lst, "%08llx %016llx  ", (unsigned long long)(L.base +
		    8ull * L.nw), (unsigned long long)v);
		if (op == O_HALT) {
			sb_puts(L.lst, "halt\n");
		} else {
			sb_puts(L.lst, insn[i].name);
			if (insn[i].wide)
				sb_printf(L.lst, "%d", 8 << w);
			switch (insn[i].shape) {
			case SH_DAB: sb_printf(L.lst, " r%u, r%u, r%u", d, a, b); break;
			case SH_DA: sb_printf(L.lst, " r%u, r%u", d, a); break;
			case SH_DAI:
				if (op == O_LD)
					sb_printf(L.lst, " r%u, %d(r%u)", d, (int16_t)b, a);
				else
					sb_printf(L.lst, " r%u, r%u, %d", d, a, (int16_t)b);
				break;
			case SH_IAB: sb_printf(L.lst, " r%u, %d(r%u)", b, (int16_t)d, a); break;
			case SH_DI: sb_printf(L.lst, " r%u, %d", d, imm); break;
			case SH_AI:
				sb_printf(L.lst, " r%u, %08llx", d, (unsigned long long)
				    (L.base + 8ull * L.nw + (int64_t)imm));
				break;
			case SH_I:
				sb_printf(L.lst, " %08llx", (unsigned long long)
				    (L.base + 8ull * L.nw + (int64_t)imm));
				break;
			case SH_A: sb_printf(L.lst, " r%u", a); break;
			case SH_K: sb_printf(L.lst, " %d", imm); break;
			case SH_AB: sb_printf(L.lst, " r%u, r%u", b, a); break;
			case SH_NONE: break;
			}
			sb_putc(L.lst, '\n');
		}
	}
	L.w[L.nw++] = v;
}

static void
imm32(int op, uint32_t d, int64_t v)
{
	word(op, 0, d, (uint32_t)((uint64_t)v >> 16) & 0xffff, (uint32_t)v & 0xffff);
}

/* a 64-bit value: li, and lih where the sign of the low half is not the rest */
static void
konst(uint32_t r, uint64_t v)
{
	imm32(O_LI, r, (int64_t)v);
	if ((uint64_t)(int64_t)(int32_t)v != v)
		imm32(O_LIH, r, (int64_t)(v >> 32));
}

/* an address: always one li, so that both passes have the same length */
static void
address(uint32_t r, uint64_t v)
{
	if (L.pass == 2 && v > 0x7fffffffull)
		refuse("an address above 2^31");
	imm32(O_LI, r, (int64_t)v);
}

static void
move(uint32_t d, uint32_t a)
{
	if (d != a)
		word(O_ZEXT, 3, d, a, 0);
}

static uint32_t
newlab(void)
{
	if (++L.nlab >= L.clab) {
		uint32_t old = L.clab;

		L.clab = newcap(L.clab, L.nlab + 1);
		L.lab = xrealloc(L.lab, L.clab * sizeof *L.lab);
		memset(L.lab + old, 0, (L.clab - old) * sizeof *L.lab);
	}
	return L.nlab;
}

static void
setlab(uint32_t l)
{
	L.lab[l] = L.nw;
}

static void
branch(int op, uint32_t r, uint32_t l)
{
	int64_t rel = L.pass == 2 ? ((int64_t)L.lab[l] - (int64_t)L.nw) * 8 : 0;

	if (op == O_BR || op == O_CALL)
		imm32(op, 0, rel);
	else
		imm32(op, r, rel);
}

static void
mem(int op, int w, uint32_t r, uint32_t base, int64_t off)
{
	if (base == R_SP && !L.big[L.fi] && L.pass == 1 && (off < -32768 || off > 32767)) {
		L.big[L.fi] = 1;	/* pass 1 again, long from the start */
		L.big_new = 1;
	}
	if (base == R_SP && L.big[L.fi]) {
		/* both halves always, so a pass that does not know the
		 * frame yet makes as many words as the last one */
		imm32(O_LI, R_SCR, off);
		imm32(O_LIH, R_SCR, off >> 32);
		if (op == O_ADDI) {
			word(O_ADD, 3, r, base, R_SCR);
			return;
		}
		word(O_ADD, 3, R_SCR, base, R_SCR);
		base = R_SCR;
		off = 0;
	} else if (off < -32768 || off > 32767) {
		refuse("an offset of %lld bytes from r%u: past 16 bits", (long long)off, base);
	}
	if (op == O_ST)
		word(O_ST, w, (uint32_t)off, base, r);
	else
		word(op, w, r, base, (uint32_t)off);
}

/* ---- types ---- */

static int
isptr(uint32_t t)
{
	int k = CT.kind[ct_unqual(t)];

	return k == CT_PTR || k == CT_ARRAY || k == CT_FUNC;
}

/* the unsigned integer type of a pointer's size */
static uint32_t
ptrint(void)
{
	if (L.tg->size_ptr == L.tg->size_int)
		return ct_basic(CT_UINT);
	return ct_basic(L.tg->size_ptr == L.tg->size_long ? CT_ULONG : CT_ULLONG);
}

static int
wcode(unsigned bytes)
{
	return bytes == 1 ? 0 : bytes == 2 ? 1 : bytes == 4 ? 2 : bytes == 8 ? 3 : -1;
}

/* the width code of a value of type t and whether it is signed; -1: a type
 * with no value in a register */
static int
tw(uint32_t t, int *sgn)
{
	ty_t s;

	t = ct_unqual(t);
	if (sgn)
		*sgn = 0;
	if (isptr(t))
		return wcode(L.tg->size_ptr);
	if (CT.kind[t] == CT_FLOAT || CT.kind[t] == CT_DOUBLE)
		return CT.kind[t] == CT_FLOAT ? 2 : 3;	/* the bits */
	if (!ct_is_int(t))
		return -1;
	s = ct_scalar(t);
	if (s == 0)
		return -1;
	if (sgn)
		*sgn = TYK(s) == K_SINT;
	if (TYK(s) == K_BOOL)
		return 0;
	return TYW(s) % 8 ? -1 : wcode(TYW(s) / 8);
}

static int
need(uint32_t t, int *sgn, const char *what)
{
	int w = tw(t, sgn);

	if (w < 0) {
		struct sbuf b = {0};

		ct_str(&b, t, "");
		refuse("%s of type %s", what, sb_str(&b));
	}
	return w;
}

static int
isbool(uint32_t t)
{
	return CT.kind[ct_unqual(t)] == CT_BOOL;
}

/* float or double: binary32 or binary64, its bits in a register */
static int
isflt(uint32_t t)
{
	int k = CT.kind[ct_unqual(t)];

	return k == CT_FLOAT || k == CT_DOUBLE;
}

/* the bits of v as a value of the floating type t */
static uint64_t
fbits(uint32_t t, double v)
{
	uint64_t u = 0;

	if (CT.kind[ct_unqual(t)] == CT_FLOAT) {
		float f = (float)v;
		uint32_t b;

		memcpy(&b, &f, sizeof b);
		u = b;
	} else {
		memcpy(&u, &v, sizeof u);
	}
	return u;
}

/* a struct or a union: its value is the address of its bytes */
static int
isagg(uint32_t t)
{
	int k = CT.kind[ct_unqual(t)];

	return k == CT_STRUCT || k == CT_UNION;
}

static uint32_t
objsize(uint32_t t, const char *what)
{
	t = ct_unqual(t);
	if (CT.kind[t] == CT_VOID || CT.kind[t] == CT_FUNC)
		return 1;		/* GNU C's arithmetic on void * */
	if (CT.size[t] == 0 || (CT.kind[t] == CT_ARRAY && CT.count[t] < 0))
		refuse("%s of a type with no size", what);
	return CT.size[t];
}

/* the value in r, of type from, as a value of type to; s is free */
static void
conv(uint32_t r, uint32_t from, uint32_t to, uint32_t s)
{
	int fs, ts, fw, tw_;

	if (CT.kind[ct_unqual(to)] == CT_VOID || CT.kind[ct_unqual(from)] == CT_VOID)
		return;
	if (isagg(from) && isagg(to) && ct_unqual(from) == ct_unqual(to))
		return;			/* the same bytes */
	fw = need(from, &fs, "a conversion from a value");
	tw_ = need(to, &ts, "a conversion to a value");
	if (isflt(from) && isflt(to)) {
		if (tw_ != fw)
			word(O_FCVT, tw_, r, r, 0);
		return;
	}
	if (isflt(to)) {
		/* an integer's value at 64 bits, then rounded */
		if (fs && fw < 3)
			word(O_SEXT, fw, r, r, 0);
		word(fs ? O_ITOF : O_UTOF, tw_, r, r, 0);
		return;
	}
	if (isflt(from)) {
		if (isbool(to)) {
			imm32(O_LI, s, 0);
			word(O_FNE, fw, r, r, s);
			return;
		}
		/* toward zero at 64 bits, then the type's low bits */
		word(ts ? O_FTOI : O_FTOU, fw, r, r, 0);
		if (tw_ < 3)
			word(O_ZEXT, tw_, r, r, 0);
		return;
	}
	if (isbool(to)) {
		if (!isbool(from)) {
			imm32(O_LI, s, 0);
			word(O_NE, fw, r, r, s);
		}
		return;
	}
	if (tw_ < fw) {
		word(O_ZEXT, tw_, r, r, 0);
	} else if (tw_ > fw && fs) {
		word(O_SEXT, fw, r, r, 0);
		if (tw_ < 3)
			word(O_ZEXT, tw_, r, r, 0);
	}
}

/* ---- objects ---- */

static uint32_t
frame_alloc(uint32_t size, uint32_t align)
{
	uint32_t at;

	if (align == 0)
		align = 1;
	at = (L.floc + align - 1) / align * align;
	L.floc = at + size;
	return at;
}

static int64_t
local_off(uint32_t s)
{
	return 8 + 8ll * (L.pass == 2 ? L.saves[L.fi] : 0) + L.symoff[s];
}

/* the frame offset, from r255, of an object placed at frame_alloc's at */
static int64_t
frame_off(uint32_t at)
{
	return 8 + 8ll * (L.pass == 2 ? L.saves[L.fi] : 0) + at;
}

/* a struct or union parameter is the address of the caller's copy, in its
 * slot */
static int
byref(uint32_t s)
{
	return S_.kind[s] == CS_PARAM && isagg(S_.ty[s]);
}

static uint32_t
data_alloc(uint32_t s)
{
	uint32_t t = S_.ty[s], size = objsize(t, "an object"), al = CT.align[ct_unqual(t)];
	uint32_t at;

	if (al == 0)
		al = 1;
	if (!L.hasinit[s]) {
		if (al > BSS_ALIGN)
			refuse("the object %s, aligned to %u bytes: the zeroed data after the image is aligned to %u",
			    sym_str(S_.name[s]), al, BSS_ALIGN);
		at = (L.nbss + al - 1) / al * al;
		if ((uint64_t)at + size > 0xffffffffu)
			refuse("the zeroed data past 4 GiB with %s", sym_str(S_.name[s]));
		L.nbss = at + size;
		L.inbss[s] = 1;
		return at;
	}
	at = (L.ndata + al - 1) / al * al;
	if (at + size > L.cdata) {
		uint32_t old = L.cdata;

		L.cdata = newcap(L.cdata, at + size);
		L.data = xrealloc(L.data, L.cdata);
		memset(L.data + old, 0, L.cdata - old);
	}
	L.ndata = at + size;
	return at;
}

static uint32_t
data_room(uint32_t size, uint32_t al)
{
	uint32_t at = (L.ndata + al - 1) / al * al;

	if (at + size > L.cdata) {
		uint32_t old = L.cdata;

		L.cdata = newcap(L.cdata, at + size);
		L.data = xrealloc(L.data, L.cdata);
		memset(L.data + old, 0, L.cdata - old);
	}
	L.ndata = at + size;
	return at;
}

/* the bytes of the string literal n and their number, the final 0 with them */
static const char *
string(uint32_t n, uint32_t *len)
{
	static struct sbuf sb;

	sb_clear(&sb);
	if (!cf_str_bytes(L.u, A_.t0[n], A_.t1[n], &sb))
		refuse("a string literal with a prefix or an escape not known");
	*len = (uint32_t)sb.n + 1;
	sb_putc(&sb, 0);
	return sb.p;
}

/* a string literal is an object of its own in the data */
static uint64_t
string_addr(uint32_t n)
{
	if (L.stroff[n] == NOOFF) {
		uint32_t len;
		const char *s = string(n, &len);

		L.stroff[n] = data_room(len, 1);
		memcpy(L.data + L.stroff[n], s, len);
	}
	return L.base + 8ull * L.codewords + L.stroff[n];
}

/* an array of characters from a string literal: its bytes, to at most the
 * array's size (the final 0 has no place in char a[3] = "abc") */
static const char *
string_init(uint32_t t, uint32_t n, uint32_t *len)
{
	const char *s = string(n, len);

	if (CT.size[ct_unqual(CT.base[t])] != 1)
		refuse("a string literal for an array that is not of characters");
	if (CT.count[t] >= 0 && *len > (uint32_t)CT.count[t]) {
		if (*len - 1 > (uint32_t)CT.count[t])
			refuse("a string literal longer than its array");
		*len = (uint32_t)CT.count[t];
	}
	return s;
}

/* the place of __xcc_ctors in the data, which the lowering defines: the
 * address of each constructor in the order they run, then 0, for the start
 * of the program to call (tools/xcc/README.md, "Constructors") */
static uint32_t
ctors_off(void)
{
	if (L.ctoroff == 0) {
		uint32_t ps = L.tg->size_ptr, size = (L.nctor + 1) * ps;
		uint32_t at = (L.ndata + ps - 1) / ps * ps;

		if (at + size > L.cdata) {
			uint32_t old = L.cdata;

			L.cdata = newcap(L.cdata, at + size);
			L.data = xrealloc(L.data, L.cdata);
			memset(L.data + old, 0, L.cdata - old);
		}
		L.ndata = at + size;
		L.ctoroff = at + 1;
	}
	return L.ctoroff - 1;
}

/* __xcc_ctors' entries, once the code's labels are known */
static void
ctors_fill(void)
{
	uint32_t i, k, ps = L.tg->size_ptr, at;

	if (L.ctoroff == 0)
		return;
	at = L.ctoroff - 1;
	for (i = 0; i < L.nctor; i++) {
		uint64_t a = L.base + 8ull * L.lab[L.units[L.ctor_unit[i]].fnlab[L.ctor_sym[i]]];

		for (k = 0; k < ps; k++)
			L.data[at + i * ps + k] = (uint8_t)(a >> (8 * k));
	}
	memset(L.data + at + L.nctor * ps, 0, ps);
}

/* the constructors (a function with __attribute__((constructor)) that a
 * unit defines), in the order they run: by priority, the ones without one
 * last, then in the order of the units and of their definitions */
static void
ctor_order(void)
{
	uint32_t k, j, i;

	for (k = 0; k < L.nunit; k++) {
		struct cf_unit *u = L.units[k].u;

		for (j = 0; j < u->A.d[0]; j++) {
			uint32_t n = u->A.lst[u->top + j], s;

			if (u->A.kind[n] != CA_FUNC)
				continue;
			s = (uint32_t)u->A.iv[n];
			if (!u->S.ctor[s])
				continue;
			L.ctor_unit = xrealloc(L.ctor_unit, (L.nctor + 1) * sizeof *L.ctor_unit);
			L.ctor_sym = xrealloc(L.ctor_sym, (L.nctor + 1) * sizeof *L.ctor_sym);
			/* insertion, stable: after every one of a priority not above */
			for (i = L.nctor; i > 0 &&
			    L.units[L.ctor_unit[i - 1]].u->S.ctor[L.ctor_sym[i - 1]] > u->S.ctor[s]; i--) {
				L.ctor_unit[i] = L.ctor_unit[i - 1];
				L.ctor_sym[i] = L.ctor_sym[i - 1];
			}
			L.ctor_unit[i] = k;
			L.ctor_sym[i] = s;
			L.nctor++;
		}
	}
}

/* each thread-local object a unit defines, its place in a thread's block:
 * those with an initialiser first (their values are the image's copy, which
 * each thread starts from), then the others, which start at zero */
static void
tls_layout(void)
{
	uint32_t k, i, n, pass;
	uint8_t **init = xcalloc(L.nunit, sizeof *init);

	L.tlsalign = 1;
	for (k = 0; k < L.nunit; k++) {
		struct cf_unit *u = L.units[k].u;

		init[k] = xcalloc(u->S.n + 1, 1);
		for (n = 1; n < u->A.n; n++)
			if ((u->A.kind[n] == CA_DECL || u->A.kind[n] == CA_GDECL) &&
			    u->A.a[n] && u->S.tls[u->A.iv[n]])
				init[k][u->A.iv[n]] = 1;
	}
	for (pass = 0; pass < 2; pass++) {
		for (k = 0; k < L.nunit; k++) {
			enter(k);
			for (i = 1; i < S_.n; i++) {
				uint32_t dk = L.units[k].def[i], t = S_.ty[i], size, al;

				if (!S_.tls[i] || S_.kind[i] != CS_GLOBAL || init[k][i] != (pass == 0))
					continue;
				if (S_.stclass[i] == 's' ? 0 : dk == 0 || L.defs[dk].unit != k ||
				    L.defs[dk].sym != i)
					continue;	/* another unit's, or none's */
				L.fname = sym_str(S_.name[i]);
				size = objsize(t, "a thread-local object");
				al = CT.align[ct_unqual(t)];
				if (al > 64)
					refuse("aligned to %u bytes, above the 64 of a thread's block", al);
				if (al > L.tlsalign)
					L.tlsalign = al;
				L.symoff[i] = (L.ntls + al - 1) / al * al;
				L.ntls = L.symoff[i] + size;
			}
		}
		if (pass == 0)
			L.ntinit = L.ntls;
	}
	L.fname = NULL;
	L.tls = xcalloc(L.ntinit + 1, 1);
	for (k = 0; k < L.nunit; k++)
		free(init[k]);
	free(init);
}

/* where the zeroed data starts: after the image's words (the code, the data
 * the first pass left, the thread copies), at BSS_ALIGN; the first pass's
 * value is not used (an address is one li in both) */
static uint64_t
bss_base(void)
{
	uint64_t end = L.base + 8ull * (L.codewords + (L.ndata_fixed + 7) / 8 + (L.ntinit + 7) / 8);

	return (end + BSS_ALIGN - 1) / BSS_ALIGN * BSS_ALIGN;
}

static uint64_t
data_addr(uint32_t s)
{
	uint32_t dk = L.units[L.cur].def[s];

	if (dk && (L.defs[dk].unit != L.cur || L.defs[dk].sym != s)) {
		/* another unit's object, or this unit's under another symbol */
		uint32_t cur = L.cur;
		uint64_t a;

		enter(L.defs[dk].unit);
		a = data_addr(L.defs[dk].sym);
		enter(cur);
		return a;
	}
	if (S_.tls[s])
		refuse("the thread-local %s's address taken as a constant: each thread has its own",
		    sym_str(S_.name[s]));
	if (dk == 0 && S_.stclass[s] != 's') {
		if (strcmp(sym_str(S_.name[s]), "__xcc_ctors") == 0)
			return L.base + 8ull * L.codewords + ctors_off();
		if (!L.keep_going)
			refuse("the object %s, which no file defines", sym_str(S_.name[s]));
		undefined(S_.name[s]);
		return L.base;
	}
	if (L.symoff[s] == NOOFF)
		L.symoff[s] = data_alloc(s);
	if (L.inbss[s])
		return bss_base() + L.symoff[s];
	return L.base + 8ull * L.codewords + L.symoff[s];
}

static int host_object_p(uint32_t s);
static uint32_t host_object(uint32_t s);

/* the place of the thread-local s in each thread's block (laid out by
 * tls_layout before the code), its unit's or the one of the unit that
 * defines it; 0 for a name no unit defines, with -k */
static uint32_t
tls_off(uint32_t s)
{
	uint32_t dk = L.units[L.cur].def[s];

	if (dk && (L.defs[dk].unit != L.cur || L.defs[dk].sym != s)) {
		uint32_t cur = L.cur, off;

		enter(L.defs[dk].unit);
		off = tls_off(L.defs[dk].sym);
		enter(cur);
		return off;
	}
	if (L.symoff[s] == NOOFF) {
		if (host_object_p(s))
			(void)host_object(s);	/* refused, by name */
		if (!L.keep_going)
			refuse("the thread-local object %s, which no file defines", sym_str(S_.name[s]));
		undefined(S_.name[s]);
		return 0;
	}
	return L.symoff[s];
}

/* ---- calls of the host (CC_LOWER_HOST, --native) ----
 * A function no unit defines is the host's: a call of it is hcall K, K its
 * entry in the image's host table, which says its name and its signature,
 * "r:aa...": the result's class then each argument's, i an integer or a
 * pointer, f a float, d a double, v no result (tools/xcc/README.md). An
 * ahead-of-time object calls it by the SysV convention from that. */
static char
host_class(uint32_t t, int result)
{
	uint32_t u = ct_unqual(t);

	if (result && CT.kind[u] == CT_VOID)
		return 'v';
	if (isflt(t))
		return CT.size[u] == 4 ? 'f' : CT.size[u] == 8 ? 'd' : 0;
	/* SysV leaves the bits of rax above a narrower result unset: the caller extends it by its class */
	if (result && ct_is_int(u) && CT.size[u] < 8) {
		int sg = ct_is_signed(u);

		return CT.size[u] == 1 ? (sg ? 'b' : 'B') : CT.size[u] == 2 ? (sg ? 'h' : 'H') : (sg ? 'w' : 'W');
	}
	if ((CT.kind[u] == CT_PTR || ct_is_int(u)) && CT.size[u] <= 8)
		return 'i';
	return 0;
}

/* the signature of the function type ft in the host table's letters into sig (2 + 2 + MAXARG bytes) -> 0, or
 * why it has none: 1 variable arguments, 2 more than MAXARG, 3 its result, 4 + i its argument i */
static uint32_t
fn_sig(uint32_t ft, char *sig)
{
	uint32_t i, k = 0;

	if (CT.variadic[ft])
		return 1;
	if (CT.nf[ft] > MAXARG)
		return 2;
	if (!(sig[k++] = host_class(CT.base[ft], 1)))
		return 3;
	sig[k++] = ':';
	for (i = 0; i < CT.nf[ft]; i++)
		if (!(sig[k++] = host_class(CT.fty[CT.fst[ft] + i], 0)))
			return 4 + i;
	sig[k] = 0;
	return 0;
}

/* the host table's entry of the function s of type ft, made at its first call */
static uint32_t
host_index(uint32_t s, uint32_t ft)
{
	char sig[2 + 2 + MAXARG];
	uint32_t i, name = S_.name[s], why = fn_sig(ft, sig);

	if (why == 1)
		refuse("a call of the host function %s, which takes variable arguments: their classes are not in "
		    "its type", sym_str(name));
	if (why == 2)
		refuse("a call of the host function %s with %u arguments: a host call takes %d", sym_str(name),
		    CT.nf[ft], MAXARG);
	if (why == 3)
		refuse("a call of the host function %s, whose result is no integer, pointer or floating value",
		    sym_str(name));
	if (why >= 4)
		refuse("a call of the host function %s, whose argument %u is no integer, pointer or floating "
		    "value", sym_str(name), why - 3);
	for (i = 0; i < L.nhost; i++)
		if (L.hostname[i] == name) {
			if (strcmp(L.hostsig[i], sig) != 0)
				refuse("the host function %s is called as %s here and as %s before: one host "
				    "function, one signature", sym_str(name), sig, L.hostsig[i]);
			return i;
		}
	if (L.hostoff != NOOFF)
		refuse("the host function %s, first called in the second pass", sym_str(name));
	if (L.nhost == L.chost) {
		L.chost = newcap(L.chost, L.nhost + 1);
		L.hostname = xrealloc(L.hostname, L.chost * sizeof *L.hostname);
		L.hostsig = xrealloc(L.hostsig, L.chost * sizeof *L.hostsig);
	}
	L.hostname[L.nhost] = name;
	L.hostsig[L.nhost] = xstrdup(sig);
	return L.nhost++;
}

/* an object no unit defines, with --native: the host's */
static int
host_object_p(uint32_t s)
{
	return L.host && S_.kind[s] == CS_GLOBAL && S_.stclass[s] != 's' && L.units[L.cur].def[s] == 0 &&
	    strcmp(sym_str(S_.name[s]), "__xcc_ctors") != 0;
}

/* the host table's entry of the object s, made at its first use: its signature "*", its third word the
 * object's address, which an ahead-of-time object's link fills; the code reads the address there */
static uint32_t
host_object(uint32_t s)
{
	uint32_t i, name = S_.name[s];

	if (S_.tls[s])
		refuse("the host's thread-local object %s: each host thread has its own, and the image reaches a "
		    "host object through one word of its host table", sym_str(name));
	for (i = 0; i < L.nhost; i++)
		if (L.hostname[i] == name) {
			if (strcmp(L.hostsig[i], "*") != 0)
				refuse("the host name %s, a function called as %s, used as an object", sym_str(name),
				    L.hostsig[i]);
			return i;
		}
	if (L.hostoff != NOOFF)
		refuse("the host object %s, first used in the second pass", sym_str(name));
	if (L.nhost == L.chost) {
		L.chost = newcap(L.chost, L.nhost + 1);
		L.hostname = xrealloc(L.hostname, L.chost * sizeof *L.hostname);
		L.hostsig = xrealloc(L.hostsig, L.chost * sizeof *L.hostsig);
	}
	L.hostname[L.nhost] = name;
	L.hostsig[L.nhost] = xstrdup("*");
	return L.nhost++;
}

/* the address of the word of host entry k that holds a host object's address (the base in the first pass,
 * before the table has its place) */
static uint64_t
host_slot(uint32_t k)
{
	return L.hostoff == NOOFF ? L.base : L.base + 8ull * L.codewords + L.hostoff + 24ull * k + 16;
}

/* the host table in the data, at the end of the first pass: the entries,
 * then each name's and signature's bytes, which the entries point at once
 * the code's size is known (host_fill) */
static void
host_layout(void)
{
	uint32_t i;

	L.hostoff = data_room(24 * L.nhost, 8);
	for (i = 0; i < L.nhost; i++) {
		const char *n = sym_str(L.hostname[i]);
		uint32_t a = data_room((uint32_t)strlen(n) + 1, 1), b;

		memcpy(L.data + a, n, strlen(n) + 1);
		b = data_room((uint32_t)strlen(L.hostsig[i]) + 1, 1);
		memcpy(L.data + b, L.hostsig[i], strlen(L.hostsig[i]) + 1);
		/* the strings' offsets, kept in the entries until host_fill */
		memcpy(L.data + L.hostoff + 24 * i, &a, 4);
		memcpy(L.data + L.hostoff + 24 * i + 8, &b, 4);
	}
}

static void
host_fill(void)
{
	uint64_t at = L.base + 8ull * L.codewords;
	uint32_t i, k, a, b;

	for (i = 0; i < L.nhost; i++) {
		uint8_t *e = L.data + L.hostoff + 24 * i;
		uint64_t v[3];

		memcpy(&a, e, 4);
		memcpy(&b, e + 8, 4);
		v[0] = at + a, v[1] = at + b, v[2] = 0;
		for (k = 0; k < 24; k++)
			e[k] = (uint8_t)(v[k / 8] >> (8 * (k % 8)));
	}
}

/* the label of the function s, its unit's or the one of the unit that
 * defines it; 0 for a name no unit defines, with -k */
static uint32_t
fnlabel(uint32_t s)
{
	if (L.fnlab[s] == 0) {
		if (!L.keep_going)
			refuse("the function %s, which no file defines", sym_str(S_.name[s]));
		undefined(S_.name[s]);
	}
	return L.fnlab[s];
}

static int const_addr(uint32_t n, uint64_t *v);

/* the address of the lvalue n with static storage, known when the image is
 * laid out: 0 if it is not one */
static int
lvalue_addr(uint32_t n, uint64_t *v)
{
	uint32_t s, f, a, b;
	int64_t k;

	switch (A_.kind[n]) {
	case CA_ID:
		s = (uint32_t)A_.iv[n];
		if (S_.kind[s] == CS_GLOBAL && S_.tls[s]) {
			L.tls_const = s;	/* each thread's own: not a constant */
			return 0;
		}
		if (S_.kind[s] == CS_GLOBAL && host_object_p(s)) {
			L.host_const = s;	/* known when the program runs */
			return 0;
		}
		if (S_.kind[s] == CS_GLOBAL) {
			*v = data_addr(s);
			return 1;
		}
		if (S_.kind[s] == CS_FUNC) {
			*v = L.base + 8ull * L.lab[fnlabel(s)];
			return 1;
		}
		return 0;
	case CA_STR:
		*v = string_addr(n);
		return 1;
	case CA_INDEX:
		a = A_.a[n];
		b = A_.b[n];
		if (!isptr(A_.ty[a])) {
			a = A_.b[n];
			b = A_.a[n];
		}
		if (!const_addr(a, v) || !cf_const_int(L.u, b, &k))
			return 0;
		*v += (uint64_t)k * objsize(A_.ty[n], "an element");
		return 1;
	case CA_MEMBER: case CA_ARROW:
		f = (uint32_t)A_.iv[n];
		if (CT.fbits[f])
			return 0;
		if (!(A_.kind[n] == CA_ARROW ? const_addr(A_.a[n], v) : lvalue_addr(A_.a[n], v)))
			return 0;
		*v += CT.foff[f];
		return 1;
	case CA_DEREF:
		return const_addr(A_.a[n], v);
	case CA_CAST:
		if (isptr(A_.ty[A_.a[n]]) && CT.kind[ct_unqual(A_.ty[A_.a[n]])] != CT_PTR)
			return lvalue_addr(A_.a[n], v);
		return 0;
	}
	return 0;
}

/* an address constant ([C23] 6.6): its value when the image is laid out (the
 * second pass); 0 if n is not one */
static int
const_addr(uint32_t n, uint64_t *v)
{
	uint32_t a, b, t = CT.kind[ct_unqual(A_.ty[n])];
	int64_t k;

	/* an array or a function that decays, with no cast in the tree (an
	 * initialiser's element) */
	if (t == CT_ARRAY || t == CT_FUNC)
		return lvalue_addr(n, v);
	switch (A_.kind[n]) {
	case CA_STR:
		*v = string_addr(n);
		return 1;
	case CA_ADDR:
		return lvalue_addr(A_.a[n], v);
	case CA_CAST:
		/* an array or a function that decays, a pointer converted */
		if (isptr(A_.ty[A_.a[n]]) && CT.kind[ct_unqual(A_.ty[A_.a[n]])] != CT_PTR)
			return lvalue_addr(A_.a[n], v);
		if (!isptr(A_.ty[n]) && tw(A_.ty[n], NULL) != wcode(L.tg->size_ptr))
			return 0;
		if (const_addr(A_.a[n], v))
			return 1;
		if (isptr(A_.ty[n]) && cf_const_int(L.u, A_.a[n], &k)) {
			*v = (uint64_t)k;
			return 1;
		}
		return 0;
	case CA_BIN:
		if (A_.iv[n] != '+' && A_.iv[n] != '-')
			return 0;
		a = A_.a[n];
		b = A_.b[n];
		if (!isptr(A_.ty[a])) {
			if (A_.iv[n] == '-')
				return 0;
			a = A_.b[n];
			b = A_.a[n];
		}
		if (!isptr(A_.ty[a]) || isptr(A_.ty[b]) || !const_addr(a, v) ||
		    !cf_const_int(L.u, b, &k))
			return 0;
		k *= (int64_t)objsize(CT.base[ct_unqual(A_.ty[a])], "pointer arithmetic");
		*v += (uint64_t)(A_.iv[n] == '-' ? -k : k);
		return 1;
	}
	return 0;
}

/* the value of the arithmetic constant expression n ([C23] 6.6), rounded to
 * its type at each step as the program would round it: 0 if n is not one */
static int
const_flt(uint32_t n, double *v)
{
	uint32_t t = ct_unqual(A_.ty[n]), a = A_.a[n];
	double x, y;
	int64_t k;

	if (ct_is_int(t) && cf_const_int(L.u, n, &k)) {
		*v = ct_is_signed(t) ? (double)k : (double)(uint64_t)k;
		return 1;
	}
	switch (A_.kind[n]) {
	case CA_FNUM:
		x = A_.fv[n];
		break;
	case CA_CAST: case CA_PLUS:
		if (ct_is_int(ct_unqual(A_.ty[a])) && cf_const_int(L.u, a, &k)) {
			/* an integer converted once, not through a double */
			int sg = ct_is_signed(ct_unqual(A_.ty[a]));

			if (CT.kind[t] == CT_FLOAT)
				x = sg ? (float)k : (float)(uint64_t)k;
			else
				x = sg ? (double)k : (double)(uint64_t)k;
			break;
		}
		if (!const_flt(a, &x))
			return 0;
		break;
	case CA_NEG:
		if (!const_flt(a, &x))
			return 0;
		x = -x;
		break;
	case CA_BIN:
		if (!const_flt(a, &x) || !const_flt(A_.b[n], &y))
			return 0;
		switch (A_.iv[n]) {
		case '+': x = x + y; break;
		case '-': x = x - y; break;
		case '*': x = x * y; break;
		case '/': x = x / y; break;
		default: return 0;
		}
		break;
	default:
		return 0;
	}
	if (CT.kind[t] == CT_FLOAT)
		x = (float)x;
	else if (CT.kind[t] != CT_DOUBLE)
		return 0;
	*v = x;
	return 1;
}

/* the subobject k of an object of type t (C23 6.7.11): its type, and its
 * offset in *off; CC_NONE past the last. A union has one subobject in order,
 * its first member, and each by its designator; a scalar is its own only. */
static uint32_t
subobject(uint32_t t, uint32_t k, uint32_t *off, int designated)
{
	uint32_t f;

	t = ct_unqual(t);
	*off = 0;
	if (CT.kind[t] == CT_ARRAY) {
		if (CT.count[t] >= 0 && (int64_t)k >= CT.count[t])
			return CC_NONE;
		*off = k * objsize(CT.base[t], "an element");
		return ct_unqual(CT.base[t]);
	}
	if (isagg(t)) {
		if (k >= CT.nf[t] || (CT.kind[t] == CT_UNION && k > 0 && !designated))
			return CC_NONE;
		f = CT.fst[t] + k;
		if (CT.fbits[f])
			refuse("a bit-field");
		*off = CT.foff[f];
		return ct_unqual(CT.fty[f]);
	}
	return k == 0 ? t : CC_NONE;
}

/* whether the element e initialises a subobject of type t whole: braces, a
 * string for an array, a struct or union of t's own type, or any scalar;
 * else it initialises t's first scalar, and the elements after it the next
 * ones (braces left out) */
static int
whole(uint32_t t, uint32_t e)
{
	t = ct_unqual(t);
	if (A_.kind[e] == CA_INIT)
		return 1;
	if (CT.kind[t] == CT_ARRAY)
		return A_.kind[e] == CA_STR;
	if (isagg(t))
		return isagg(A_.ty[e]) && ct_unqual(A_.ty[e]) == t;
	return 1;
}

static void init_data(uint32_t t, uint32_t n, uint32_t off);
static void init_local(uint32_t t, uint32_t n, int64_t off, int d);

/*
 * The braced list n for an object of type t at off: each element to the
 * subobject it initialises (C23 6.7.11), by init_data (local 0) or
 * init_local (local 1, d its depth). The place of the next element is a
 * stack of the aggregates entered, each with its next subobject: an element
 * without braces for an aggregate enters it, and the ones after it go on
 * there; an aggregate whose subobjects are all given is left; a designator
 * enters from the top, and the next element follows the one it names.
 */
static void
init_list(uint32_t t, uint32_t n, uint32_t off, int local, int d)
{
	enum { DEEP = 64 };
	uint32_t ty[DEEP], next[DEEP], at[DEEP], i, st = CC_NONE, so, to = 0;
	int depth = 1;

	ty[0] = ct_unqual(t);
	next[0] = 0;
	at[0] = off;
	for (i = 0; i < A_.b[n]; i++) {
		uint32_t e = A_.lst[A_.a[n] + i], dn = A_.d[e];

		if (dn) {
			depth = 1;
			for (; dn; dn = A_.a[dn]) {
				uint32_t k = (uint32_t)A_.iv[dn], pt = ty[depth - 1];

				if ((A_.c[dn] == '[') != (CT.kind[pt] == CT_ARRAY) ||
				    (st = subobject(pt, k, &so, 1)) == CC_NONE)
					refuse("a designator past the end of what it names, or of the wrong kind");
				next[depth - 1] = k + 1;
				to = at[depth - 1] + so;
				if (A_.a[dn]) {
					if (depth == DEEP)
						refuse("designators %d deep", DEEP);
					ty[depth] = st;
					next[depth] = 0;
					at[depth] = to;
					depth++;
				}
			}
		} else {
			for (;;) {
				if (depth == 0) {
					int k = CT.kind[ty[0]];

					refuse(k == CT_ARRAY ? "more initialisers than elements" : isagg(ty[0]) ?
					    "more initialisers than members" : "more than one initialiser of a scalar");
				}
				st = subobject(ty[depth - 1], next[depth - 1], &so, 0);
				if (st != CC_NONE)
					break;
				depth--;
			}
			next[depth - 1]++;
			to = at[depth - 1] + so;
		}
		while (!whole(st, e)) {
			if (depth == DEEP)
				refuse("braces left out %d deep", DEEP);
			ty[depth] = st;
			next[depth] = 1;
			at[depth] = to;
			depth++;
			if ((st = subobject(ty[depth - 1], 0, &so, 0)) == CC_NONE)
				refuse("an element for an aggregate with nothing in it");
			to += so;
		}
		if (local)
			init_local(st, e, to, d);
		else
			init_data(st, e, to);
	}
}

/* an initialiser of an object with static storage: constants, by position */
static void
init_data(uint32_t t, uint32_t n, uint32_t off)
{
	uint32_t i;
	int64_t v;

	t = ct_unqual(t);
	if (A_.kind[n] == CA_INIT) {
		init_list(t, n, off, 0, 0);
		return;
	}
	if (CT.kind[t] == CT_ARRAY && A_.kind[n] == CA_STR) {
		uint32_t len;
		const char *s = string_init(t, n, &len);

		memcpy((L.in_tls ? L.tls : L.data) + off, s, len);
		return;
	}
	if (CT.kind[t] == CT_ARRAY || isagg(t))
		refuse("a struct or union of static storage from an expression, which is no constant");
	need(t, NULL, "an initialiser of a static object");
	if (isflt(t)) {
		double f;

		if (!const_flt(n, &f))
			refuse("an initialiser of a static object that is not an arithmetic constant");
		v = (int64_t)fbits(t, f);
	} else if (!cf_const_int(L.u, n, &v)) {
		uint64_t a;

		L.tls_const = 0;
		L.host_const = 0;
		if ((!isptr(t) && tw(t, NULL) != wcode(L.tg->size_ptr)) || !const_addr(n, &a)) {
			if (L.host_const)
				refuse("an initialiser of a static object with the address of the host object %s, "
				    "which is known only when the program runs", sym_str(S_.name[L.host_const]));
			if (L.tls_const)
				refuse("an initialiser of a static object with the address of the "
				    "thread-local %s, which each thread has its own of",
				    sym_str(S_.name[L.tls_const]));
			refuse("an initialiser of a static object that is neither an integer "
			    "constant nor an address constant");
		}
		v = (int64_t)a;
	}
	for (i = 0; i < CT.size[t]; i++)
		(L.in_tls ? L.tls : L.data)[off + i] = (uint8_t)((uint64_t)v >> (8 * i));
}

/* ---- objects in registers ----
 *
 * A scalar parameter or local object whose address is not taken can live in
 * a register for as long as it is live. Each node of a function gets a
 * position in the order of the text. An object is live from its declaration
 * to its last use; a use inside a loop that the declaration is outside of
 * keeps it live to the end of that loop. The positions follow the order in
 * which gen() works an expression out, so that a read after a call in the
 * code is after it here too. A use counts 8 times more for each
 * loop around it. A call inside the live range costs a store and a load, with
 * the same weight, since the callee has the same registers and the caller
 * keeps what is live. The objects with the largest gain get registers first;
 * two objects share a register when their live ranges do not meet. An object
 * with no gain, or with no register left, stays in the frame.
 */
static struct {
	uint32_t *sym, n, cap;		/* the candidates of the function */
	uint32_t *cpos, ncall, ccall;	/* each call's position and weight */
	uint64_t *cw;
	uint32_t counter;
	uint32_t *lname, *lpos, nlab, clab;	/* the labels seen so far */
} AN;

static int
candidate(uint32_t s)
{
	uint32_t t = ct_unqual(S_.ty[s]);
	int k = CT.kind[t];

	return (S_.kind[s] == CS_LOCAL || S_.kind[s] == CS_PARAM) && !S_.addr_taken[s] &&
	    k != CT_ARRAY && k != CT_FUNC && tw(t, NULL) >= 0 &&
	    !(CT.qual[S_.ty[s]] & CQ_VOLATILE);
}

static void
an_add(uint32_t s, uint32_t pos)
{
	if (AN.n == AN.cap) {
		AN.cap = newcap(AN.cap, AN.n + 1);
		AN.sym = xrealloc(AN.sym, AN.cap * sizeof *AN.sym);
	}
	AN.sym[AN.n++] = s;
	L.sdecl[s] = L.shi[s] = pos;
	L.sweight[s] = 0;
	L.symreg[s] = 1;		/* a candidate, until the choice */
}

static uint64_t
weight(int depth)
{
	return 1ull << (3 * (depth > 6 ? 6 : depth));
}

static void
an_walk(uint32_t n, int depth)
{
	uint32_t pos, i, s, st;
	int k;

	if (n == 0)
		return;
	pos = ++AN.counter;
	L.npos[n] = pos;
	k = A_.kind[n];
	switch (k) {
	case CA_NUM: case CA_FNUM: case CA_CHARLIT: case CA_STR: case CA_SIZEOF_T:
	case CA_BREAK: case CA_CONTINUE: case CA_EMPTY: case CA_TYPEDEF:
		return;
	case CA_LABEL:
		if (AN.nlab == AN.clab) {
			AN.clab = newcap(AN.clab, AN.nlab + 1);
			AN.lname = xrealloc(AN.lname, AN.clab * sizeof *AN.lname);
			AN.lpos = xrealloc(AN.lpos, AN.clab * sizeof *AN.lpos);
		}
		AN.lname[AN.nlab] = (uint32_t)A_.iv[n];
		AN.lpos[AN.nlab++] = pos;
		an_walk(A_.a[n], depth);
		return;
	case CA_GOTO:
		/* a goto back to a label is a loop: what is used after the
		 * label and declared before it is live to the goto */
		for (i = 0; i < AN.nlab; i++)
			if (AN.lname[i] == (uint32_t)A_.iv[n])
				for (st = 0; st < AN.n; st++) {
					s = AN.sym[st];
					if (L.shi[s] >= AN.lpos[i] && L.sdecl[s] < AN.lpos[i])
						L.shi[s] = pos;
				}
		return;
	case CA_ID:
		s = (uint32_t)A_.iv[n];
		if (L.symreg[s]) {
			L.shi[s] = pos;
			L.sweight[s] += weight(depth);
		}
		return;
	case CA_DECL: case CA_GDECL:
		s = (uint32_t)A_.iv[n];
		if (candidate(s) && !(A_.a[n] && (A_.kind[A_.a[n]] == CA_INIT ||
		    A_.kind[A_.a[n]] == CA_STR)))
			an_add(s, pos);
		an_walk(A_.a[n], depth);
		if (L.symreg[s] && A_.a[n])
			L.sweight[s] += weight(depth);
		return;
	case CA_BLOCK: case CA_INIT:
		for (i = 0; i < A_.b[n]; i++)
			an_walk(A_.lst[A_.a[n] + i], depth);
		return;
	case CA_CALL:
		/* in the order call() works them out: the arguments, then
		 * the callee */
		for (i = 0; i < A_.c[n]; i++)
			an_walk(A_.lst[A_.b[n] + i], depth);
		an_walk(A_.a[n], depth);
		/* the call itself comes after its arguments */
		L.npos[n] = ++AN.counter;
		if (AN.ncall == AN.ccall) {
			AN.ccall = newcap(AN.ccall, AN.ncall + 1);
			AN.cpos = xrealloc(AN.cpos, AN.ccall * sizeof *AN.cpos);
			AN.cw = xrealloc(AN.cw, AN.ccall * sizeof *AN.cw);
		}
		AN.cpos[AN.ncall] = L.npos[n];
		AN.cw[AN.ncall++] = weight(depth);
		return;
	case CA_WHILE: case CA_DO: case CA_FOR:
		if (k == CA_FOR) {
			an_walk(A_.a[n], depth);
			st = ++AN.counter;
			an_walk(A_.b[n], depth + 1);
			an_walk(A_.c[n], depth + 1);
			an_walk(A_.d[n], depth + 1);
		} else {
			st = pos;
			an_walk(A_.a[n], depth + 1);
			an_walk(A_.b[n], depth + 1);
		}
		/* what is used in the loop and declared before it is live to
		 * the loop's end: the next turn reads it */
		for (i = 0; i < AN.n; i++) {
			s = AN.sym[i];
			if (L.shi[s] >= st && L.sdecl[s] < st)
				L.shi[s] = AN.counter;
		}
		return;
	case CA_COND: case CA_IF:
		an_walk(A_.a[n], depth);
		an_walk(A_.b[n], depth);
		an_walk(A_.c[n], depth);
		return;
	case CA_INDEX:
		/* as addr() does: the pointer first, also in i[p] */
		if (!isptr(A_.ty[A_.a[n]])) {
			an_walk(A_.b[n], depth);
			an_walk(A_.a[n], depth);
			return;
		}
		an_walk(A_.a[n], depth);
		an_walk(A_.b[n], depth);
		return;
	case CA_BIN: case CA_LAND: case CA_LOR: case CA_ASSIGN: case CA_COMMA:
	case CA_SWITCH:
		an_walk(A_.a[n], depth);
		an_walk(A_.b[n], depth);
		return;
	}
	an_walk(A_.a[n], depth);
}

/* the registers of function fn's objects */
/* a candidate's place in the order registers are given: the largest gain
 * first, equal gains in the order of declaration */
struct an_rank {
	uint64_t gain;
	uint32_t at;
};

static int
an_rank_cmp(const void *x, const void *y)
{
	const struct an_rank *a = x, *b = y;

	if (a->gain != b->gain)
		return a->gain > b->gain ? -1 : 1;
	return a->at < b->at ? -1 : a->at > b->at;
}

/* the first of the n sorted values v that is above x */
static uint32_t
above(const uint32_t *v, uint32_t n, uint32_t x)
{
	uint32_t lo = 0, hi = n;

	while (lo < hi) {
		uint32_t mid = lo + (hi - lo) / 2;

		if (v[mid] <= x)
			lo = mid + 1;
		else
			hi = mid;
	}
	return lo;
}

/* each object register's live ranges in the function being analysed,
 * disjoint, in the order of their starts */
static struct {
	uint32_t *lo, *hi, *k, n, cap;	/* k: the entry in L.regsym */
} RI[R_OBJ_END - R_OBJ];

static void
analyse(uint32_t fn)
{
	uint32_t i, j, r;
	static uint64_t *pre;		/* the calls' costs, summed up to each */
	static uint32_t cpre;
	static struct an_rank *rank;
	static uint32_t crank;

	AN.n = AN.ncall = AN.counter = AN.nlab = 0;
	for (i = 0; i < A_.d[fn]; i++) {
		uint32_t ps = A_.lst[A_.c[fn] + i];

		if (candidate(ps))
			an_add(ps, 0);
	}
	an_walk(A_.a[fn], 0);
	L.fregs[L.fi] = L.nregsym;
	/* the gain: the uses, less a store and a load at each call it is
	 * live at; the calls' positions rise, so the ones in a range are a
	 * difference of sums */
	if (AN.ncall + 1 > cpre) {
		cpre = newcap(cpre, AN.ncall + 1);
		pre = xrealloc(pre, cpre * sizeof *pre);
	}
	pre[0] = 0;
	for (j = 0; j < AN.ncall; j++)
		pre[j + 1] = pre[j] + 2 * AN.cw[j];
	if (AN.n > crank) {
		crank = newcap(crank, AN.n);
		rank = xrealloc(rank, crank * sizeof *rank);
	}
	for (i = 0; i < AN.n; i++) {
		uint32_t s = AN.sym[i];
		uint64_t cost = pre[above(AN.cpos, AN.ncall, L.shi[s])] -
		    pre[above(AN.cpos, AN.ncall, L.sdecl[s])];

		L.symreg[s] = 0;
		L.sweight[s] = L.sweight[s] > cost ? L.sweight[s] - cost : 0;
		rank[i].gain = L.sweight[s];
		rank[i].at = i;
	}
	qsort(rank, AN.n, sizeof *rank, an_rank_cmp);
	for (r = R_OBJ; r < R_OBJ_END; r++)
		RI[r - R_OBJ].n = 0;
	/* each in turn the lowest register none of whose ranges meets its own */
	for (i = 0; i < AN.n; i++) {
		uint32_t s = AN.sym[rank[i].at], k = 0;

		if (L.sweight[s] == 0)
			continue;
		for (r = R_OBJ; r < R_OBJ_END; r++) {
			k = above(RI[r - R_OBJ].lo, RI[r - R_OBJ].n, L.shi[s]);
			if (k == 0 || RI[r - R_OBJ].hi[k - 1] < L.sdecl[s])
				break;
		}
		if (r == R_OBJ_END)
			continue;
		{
			uint32_t *n = &RI[r - R_OBJ].n, *cap = &RI[r - R_OBJ].cap;

			if (*n == *cap) {
				*cap = newcap(*cap, *n + 1);
				RI[r - R_OBJ].lo = xrealloc(RI[r - R_OBJ].lo, *cap * sizeof *RI[r - R_OBJ].lo);
				RI[r - R_OBJ].hi = xrealloc(RI[r - R_OBJ].hi, *cap * sizeof *RI[r - R_OBJ].hi);
				RI[r - R_OBJ].k = xrealloc(RI[r - R_OBJ].k, *cap * sizeof *RI[r - R_OBJ].k);
			}
			memmove(RI[r - R_OBJ].lo + k + 1, RI[r - R_OBJ].lo + k, (*n - k) * sizeof (uint32_t));
			memmove(RI[r - R_OBJ].hi + k + 1, RI[r - R_OBJ].hi + k, (*n - k) * sizeof (uint32_t));
			memmove(RI[r - R_OBJ].k + k + 1, RI[r - R_OBJ].k + k, (*n - k) * sizeof (uint32_t));
			RI[r - R_OBJ].lo[k] = L.sdecl[s];
			RI[r - R_OBJ].hi[k] = L.shi[s];
			RI[r - R_OBJ].k[k] = L.nregsym;
			(*n)++;
		}
		L.symreg[s] = (uint8_t)r;
		if (L.nregsym == L.cregsym) {
			L.cregsym = newcap(L.cregsym, L.nregsym + 1);
			L.regsym = xrealloc(L.regsym, L.cregsym * sizeof *L.regsym);
		}
		L.regsym[L.nregsym++] = s;
	}
	/* the entries by register, for keep() */
	for (r = R_OBJ; r <= R_OBJ_END; r++) {
		L.kfirst[L.fi * (R_OBJ_END - R_OBJ + 1) + (r - R_OBJ)] = L.nkept;
		if (r == R_OBJ_END)
			break;
		if (L.nkept + RI[r - R_OBJ].n > L.ckept) {
			L.ckept = newcap(L.ckept, L.nkept + RI[r - R_OBJ].n);
			L.kept = xrealloc(L.kept, L.ckept * sizeof *L.kept);
		}
		memcpy(L.kept + L.nkept, RI[r - R_OBJ].k, RI[r - R_OBJ].n * sizeof *L.kept);
		L.nkept += RI[r - R_OBJ].n;
	}
	L.fi++;
	L.fregs[L.fi] = L.nregsym;
}

static void inl_own(uint32_t s, uint8_t *r, uint32_t *off);

/* the function's object s, in its register, to its frame slot (op O_ST) or
 * back (O_LD): its own, where a body of the function in place has bound s
 * again (inl_own) */
static void
keep_one(uint32_t s, int op)
{
	uint8_t r;
	uint32_t off, now = L.symoff[s];
	int64_t at;

	inl_own(s, &r, &off);
	L.symoff[s] = off;
	at = local_off(s);
	L.symoff[s] = now;
	mem(op, tw(S_.ty[s], NULL), r, R_SP, at);
}

/* the objects in registers that are live at the call n: kept in their
 * frame slots while the callee runs */
static void
keep(uint32_t n, int op)
{
	/* a call in a body in place is where the caller's call is */
	uint32_t k, p = L.ninl ? L.inl[0].pos : L.npos[n], live[R_OBJ_END - R_OBJ], nlive = 0, r, i;
	const uint32_t *first = L.kfirst + L.fi * (R_OBJ_END - R_OBJ + 1);

	if (L.fregs[L.fi + 1] - L.fregs[L.fi] <= R_OBJ_END - R_OBJ) {
		for (k = L.fregs[L.fi]; k < L.fregs[L.fi + 1]; k++) {
			uint32_t s = L.regsym[k];

			if (L.sdecl[s] < p && p <= L.shi[s])
				keep_one(s, op);
		}
		return;
	}
	/* more objects than registers: in each register's ranges, the last
	 * that starts before p is the one that can hold it (they are
	 * disjoint); then in the order of regsym, as above */
	for (r = 0; r < R_OBJ_END - R_OBJ; r++) {
		uint32_t lo = first[r], hi = first[r + 1];

		while (lo < hi) {
			uint32_t mid = lo + (hi - lo) / 2;

			if (L.sdecl[L.regsym[L.kept[mid]]] < p)
				lo = mid + 1;
			else
				hi = mid;
		}
		if (lo > first[r] && p <= L.shi[L.regsym[L.kept[lo - 1]]]) {
			for (i = nlive; i > 0 && live[i - 1] > L.kept[lo - 1]; i--)
				live[i] = live[i - 1];
			live[i] = L.kept[lo - 1];
			nlive++;
		}
	}
	for (i = 0; i < nlive; i++)
		keep_one(L.regsym[live[i]], op);
}

/* ---- expressions ---- */

static void gen(uint32_t n, int d);
static void stmt(uint32_t n);
static void compound(uint32_t n, int d);
static void labels(uint32_t n);
static void init_local(uint32_t t, uint32_t n, int64_t off, int d);

#define R(d) ((uint32_t)(R_T + (d)))

static void
deep(int d)
{
	if (d + 5 > MAXD)
		refuse("an expression deeper than %d values", MAXD - 5);
}

static int64_t addr_off(uint32_t n, int d);

/* R(d) plus off, as an offset a load or a store takes: off, or 0 with off
 * added to R(d) when it is past 16 bits */
static int64_t
disp(int64_t off, int d)
{
	if (off >= -32768 && off <= 32767)
		return off;
	konst(R(d + 1), (uint64_t)off);
	word(O_ADD, wcode(L.tg->size_ptr), R(d), R(d), R(d + 1));
	return 0;
}

/* the address of an lvalue to R(d) */
static void
addr(uint32_t n, int d)
{
	int64_t off = addr_off(n, d);

	if (off)
		mem(O_ADDI, 0, R(d), R(d), off);
}

/* the address of an lvalue as R(d) plus a constant from -32768 to 32767,
 * which a load or a store takes as its offset -> that constant: a member's
 * offset and a constant index are not added by words of their own */
static int64_t
addr_off(uint32_t n, int d)
{
	uint32_t s, f;
	int64_t off = 0, k;

	deep(d);
	switch (A_.kind[n]) {
	case CA_ID:
		s = (uint32_t)A_.iv[n];
		switch (S_.kind[s]) {
		case CS_LOCAL: case CS_PARAM:
			if (byref(s))
				mem(O_LD, wcode(L.tg->size_ptr), R(d), R_SP, local_off(s));
			else
				mem(O_ADDI, 0, R(d), R_SP, local_off(s));
			return 0;
		case CS_GLOBAL:
			if (S_.tls[s]) {
				int64_t toff = tls_off(s);

				if (toff <= 32767) {
					mem(O_ADDI, 0, R(d), R_TP, toff);
				} else {
					konst(R(d), (uint64_t)toff);
					word(O_ADD, wcode(L.tg->size_ptr), R(d), R(d), R_TP);
				}
				return 0;
			}
			if (host_object_p(s)) {
				address(R(d), host_slot(host_object(s)));
				mem(O_LD, wcode(L.tg->size_ptr), R(d), R(d), 0);
				return 0;
			}
			address(R(d), data_addr(s));
			return 0;
		case CS_FUNC:
			address(R(d), L.base + 8ull * L.lab[fnlabel(s)]);
			return 0;
		}
		break;
	case CA_DEREF:
		gen(A_.a[n], d);
		return 0;
	case CA_STR:
		address(R(d), string_addr(n));
		return 0;
	case CA_INDEX: {
		uint32_t a = A_.a[n], b = A_.b[n], size;

		if (!isptr(A_.ty[a])) {		/* i[p] */
			a = A_.b[n];
			b = A_.a[n];
		}
		size = objsize(A_.ty[n], "an element");
		gen(a, d);
		/* a constant index, as the pointer-sized integer conv() would make it */
		if (cf_const_int(L.u, b, &k) && (ct_is_signed(ct_unqual(A_.ty[b])) || k >= 0) &&
		    k >= -32768 && k <= 32767)
			return disp(k * (int64_t)size, d);
		gen(b, d + 1);
		conv(R(d + 1), A_.ty[b], ptrint(), R(d + 2));
		if (size != 1) {
			konst(R(d + 2), size);
			word(O_MUL, wcode(L.tg->size_ptr), R(d + 1), R(d + 1), R(d + 2));
		}
		word(O_ADD, wcode(L.tg->size_ptr), R(d), R(d), R(d + 1));
		return 0;
	}
	case CA_MEMBER: case CA_ARROW:
		f = (uint32_t)A_.iv[n];
		if (CT.fbits[f])
			refuse("a bit-field");
		if (A_.kind[n] == CA_ARROW)
			gen(A_.a[n], d);
		else
			off = addr_off(A_.a[n], d);
		return disp(off + CT.foff[f], d);
	case CA_CAST:
		/* an array or a function that decays */
		if (isptr(A_.ty[A_.a[n]]) && CT.kind[ct_unqual(A_.ty[A_.a[n]])] != CT_PTR)
			return addr_off(A_.a[n], d);
		break;
	case CA_COMPOUND:
		compound(n, d);
		return 0;
	}
	/* a struct or union that is not an object (a call's result, a?b:c, an
	 * assignment): its value is the address of its bytes */
	if (isagg(A_.ty[n])) {
		gen(n, d);
		return 0;
	}
	refuse("the address of this kind of expression (%d)", A_.kind[n]);
	return 0;
}

/* an object of type t at the address R(d) + off: its value, or for an array,
 * a struct or a function the address itself */
static void
load(uint32_t t, int d, int64_t off)
{
	int k = CT.kind[ct_unqual(t)];

	if (k == CT_ARRAY || k == CT_FUNC || k == CT_STRUCT || k == CT_UNION) {
		if (off)
			mem(O_ADDI, 0, R(d), R(d), off);
		return;
	}
	mem(O_LD, need(t, NULL, "a value"), R(d), R(d), off);
}

/* whether the scalar n is not zero, to R(d): its value, or for a floating
 * one 1 or 0 (-0 is zero, a NaN is not) */
static void
truth(uint32_t n, int d)
{
	gen(n, d);
	if (isflt(A_.ty[n])) {
		imm32(O_LI, R(d + 1), 0);
		word(O_FNE, tw(A_.ty[n], NULL), R(d), R(d), R(d + 1));
	}
}

/* what ++ and -- add to an object of type t: a pointer's element size, 1
 * or 1.0 */
static uint64_t
step(uint32_t t)
{
	if (isptr(t))
		return objsize(CT.base[ct_unqual(t)], "pointer arithmetic");
	return isflt(t) ? fbits(t, 1.0) : 1;
}

/* SIZE bytes from the address in src to the address in dst, in the widest
 * accesses ALIGN allows; dst and src are read only, R(d) to R(d + 4) are
 * free. A copy above 128 bytes is a loop. */
static void
copy(uint32_t dst, uint32_t src, uint32_t size, uint32_t align, int d)
{
	int w = align >= 8 ? 3 : align >= 4 ? 2 : align >= 2 ? 1 : 0;
	uint32_t step = 1u << w, at = 0, n = size >> w;

	deep(d + 5);
	if (size > 128) {
		uint32_t top = newlab();

		move(R(d + 2), dst);
		move(R(d + 3), src);
		konst(R(d + 1), n);
		imm32(O_LI, R(d + 4), 1);
		setlab(top);
		mem(O_LD, w, R(d), R(d + 3), 0);
		mem(O_ST, w, R(d), R(d + 2), 0);
		mem(O_ADDI, 0, R(d + 2), R(d + 2), step);
		mem(O_ADDI, 0, R(d + 3), R(d + 3), step);
		word(O_SUB, 3, R(d + 1), R(d + 1), R(d + 4));
		branch(O_BNZ, R(d + 1), top);
		at = n << w;
		dst = R(d + 2);
		src = R(d + 3);
		size -= at;
		at = 0;
	}
	while (at < size) {
		while ((1u << w) > size - at)
			w--;
		mem(O_LD, w, R(d), src, at);
		mem(O_ST, w, R(d), dst, at);
		at += 1u << w;
	}
}

/* whether conv() writes an instruction for this pair of types */
static int
converts(uint32_t from, uint32_t to)
{
	int fs, fw, tw_;

	if (CT.kind[ct_unqual(to)] == CT_VOID || CT.kind[ct_unqual(from)] == CT_VOID)
		return 0;
	if (isagg(from) && isagg(to) && ct_unqual(from) == ct_unqual(to))
		return 0;
	fw = need(from, &fs, "a conversion from a value");
	tw_ = need(to, NULL, "a conversion to a value");
	if (isflt(from) || isflt(to))
		return !(isflt(from) && isflt(to) && fw == tw_);
	if (isbool(to))
		return !isbool(from);
	return tw_ < fw || (tw_ > fw && fs);
}

/* the value in src as a value of type to: src itself where no instruction
 * is needed (src can be an object's register, which is not written), else
 * dst */
static uint32_t
cv(uint32_t src, uint32_t dst, uint32_t from, uint32_t to, uint32_t s)
{
	if (!converts(from, to))
		return src;
	move(dst, src);
	conv(dst, from, to, s);
	return dst;
}

/* an expression's value: the register of an object that lives in one, with
 * no instruction, else R(d) */
static uint32_t
val(uint32_t n, int d)
{
	if (A_.kind[n] == CA_ID && L.symreg[A_.iv[n]])
		return L.symreg[A_.iv[n]];
	gen(n, d);
	return R(d);
}

/* an operand that nothing can change or clobber: the other operand can be
 * read first */
static int
simple(uint32_t n)
{
	return A_.kind[n] == CA_NUM || A_.kind[n] == CA_CHARLIT || A_.kind[n] == CA_ID;
}

/* op on the value in ra of type ta and the value in rb of type tb, to R(d);
 * R(d + 1) and R(d + 2) are free. The result's type. ra and rb are read
 * only. */
static uint32_t
binary(int64_t op, uint32_t ta, uint32_t tb, int d, uint32_t ra, uint32_t rb)
{
	uint32_t a = ra, b = rb, o = R(d), s = R(d + 2), tu;
	int pw = wcode(L.tg->size_ptr), w, sg;

	if ((op == '+' || op == '-') && isptr(ta) && !isptr(tb)) {
		uint32_t size = objsize(CT.base[ct_unqual(ta)], "pointer arithmetic");

		b = cv(b, R(d + 1), tb, ptrint(), s);
		if (size != 1) {
			konst(s, size);
			word(O_MUL, pw, R(d + 1), b, s);
			b = R(d + 1);
		}
		word(op == '+' ? O_ADD : O_SUB, pw, o, a, b);
		return CT.kind[ct_unqual(ta)] == CT_PTR ? ta : ct_ptr(CT.base[ct_unqual(ta)]);
	}
	if (op == '+' && isptr(tb) && !isptr(ta)) {
		uint32_t size = objsize(CT.base[ct_unqual(tb)], "pointer arithmetic");

		a = cv(a, o, ta, ptrint(), s);
		if (size != 1) {
			konst(s, size);
			word(O_MUL, pw, o, a, s);
			a = o;
		}
		word(O_ADD, pw, o, a, b);
		return CT.kind[ct_unqual(tb)] == CT_PTR ? tb : ct_ptr(CT.base[ct_unqual(tb)]);
	}
	if (op == '-' && isptr(ta) && isptr(tb)) {
		uint32_t size = objsize(CT.base[ct_unqual(ta)], "pointer arithmetic");

		word(O_SUB, pw, o, a, b);
		if (size != 1) {
			konst(s, size);
			word(O_DIVS, pw, o, o, s);
		}
		return ct_basic(L.tg->size_ptr == L.tg->size_int ? CT_INT :
		    L.tg->size_ptr == L.tg->size_long ? CT_LONG : CT_LLONG);
	}
	switch (op) {
	case CO_SHL: case CO_SHR:
		tu = ct_promote(ta);
		a = cv(a, o, ta, tu, s);
		w = need(tu, &sg, "a shift");
		word(op == CO_SHL ? O_SHL : sg ? O_SHRS : O_SHRU, w, o, a, b);
		return tu;
	case '<': case '>': case CO_LE: case CO_GE: case CO_EQ: case CO_NE:
		if (isptr(ta) || isptr(tb)) {
			tu = ptrint();
			if (!isptr(ta))
				a = cv(a, o, ta, tu, s);
			if (!isptr(tb))
				b = cv(b, R(d + 1), tb, tu, s);
		} else {
			tu = ct_usual(ta, tb);
			a = cv(a, o, ta, tu, s);
			b = cv(b, R(d + 1), tb, tu, s);
		}
		w = need(tu, &sg, "a comparison");
		if (isflt(tu)) {
			switch (op) {
			case '<': word(O_FLT, w, o, a, b); break;
			case '>': word(O_FLT, w, o, b, a); break;
			case CO_LE: word(O_FLE, w, o, a, b); break;
			case CO_GE: word(O_FLE, w, o, b, a); break;
			case CO_EQ: word(O_FEQ, w, o, a, b); break;
			default: word(O_FNE, w, o, a, b); break;
			}
			return ct_basic(CT_INT);
		}
		switch (op) {
		case '<': word(sg ? O_LTS : O_LTU, w, o, a, b); break;
		case '>': word(sg ? O_LTS : O_LTU, w, o, b, a); break;
		case CO_LE: word(sg ? O_LES : O_LEU, w, o, a, b); break;
		case CO_GE: word(sg ? O_LES : O_LEU, w, o, b, a); break;
		case CO_EQ: word(O_EQ, w, o, a, b); break;
		default: word(O_NE, w, o, a, b); break;
		}
		return ct_basic(CT_INT);
	}
	tu = ct_usual(ta, tb);
	a = cv(a, o, ta, tu, s);
	b = cv(b, R(d + 1), tb, tu, s);
	w = need(tu, &sg, "arithmetic");
	if (isflt(tu)) {
		switch (op) {
		case '+': word(O_FADD, w, o, a, b); break;
		case '-': word(O_FSUB, w, o, a, b); break;
		case '*': word(O_FMUL, w, o, a, b); break;
		case '/': word(O_FDIV, w, o, a, b); break;
		default: refuse("the operator %lld on a floating value", (long long)op);
		}
		return tu;
	}
	switch (op) {
	case '+': word(O_ADD, w, o, a, b); break;
	case '-': word(O_SUB, w, o, a, b); break;
	case '*': word(O_MUL, w, o, a, b); break;
	case '/': word(sg ? O_DIVS : O_DIVU, w, o, a, b); break;
	case '%': word(sg ? O_REMS : O_REMU, w, o, a, b); break;
	case '&': word(O_AND, w, o, a, b); break;
	case '|': word(O_OR, w, o, a, b); break;
	case '^': word(O_XOR, w, o, a, b); break;
	default: refuse("the operator %lld", (long long)op);
	}
	return tu;
}

static uint32_t argpromote(uint32_t t);

/* the bytes an argument of type t takes in the area of variable arguments,
 * after the default promotions (an array or a string literal is its
 * address): a multiple of 8 */
static uint32_t
va_slot(uint32_t t)
{
	if (!isagg(t))
		t = argpromote(t);
	return (objsize(t, "a variable argument") + 7) / 8 * 8;
}

/* a call of __xcc_va_area(), what <stdarg.h>'s va_start reads: the address
 * of the current function's variable arguments, from its slot */
static int
va_area(uint32_t n, int d)
{
	uint32_t callee = A_.a[n];

	if (A_.kind[callee] != CA_ID || S_.kind[A_.iv[callee]] != CS_FUNC ||
	    strcmp(sym_str(S_.name[A_.iv[callee]]), "__xcc_va_area") != 0 ||
	    L.units[L.cur].def[A_.iv[callee]] != 0)
		return 0;
	if (!CT.variadic[L.fty])
		refuse("va_start in a function without variable arguments");
	mem(O_LD, 3, R(d), R_SP, frame_off(L.fva));
	return 1;
}

/* an argument with no parameter's type: the default argument promotions
 * ([C23] 6.5.3.3): the integer promotions, a float to a double */
static uint32_t
argpromote(uint32_t t)
{
	if (isptr(t))
		return ptrint();
	if (CT.kind[ct_unqual(t)] == CT_FLOAT)
		return ct_basic(CT_DOUBLE);
	return ct_promote(t);
}

/* the named argument i of the call n of a function of type ft, as its
 * parameter's type has it, to R(d); a struct or union is the address of a
 * copy the callee owns (a call's result or a compound literal is one
 * already) */
static void
argument(uint32_t n, uint32_t ft, uint32_t i, int d)
{
	uint32_t a = A_.lst[A_.b[n] + i];
	uint32_t pt = i < CT.nf[ft] ? CT.fty[CT.fst[ft] + i] : argpromote(A_.ty[a]);

	if (isagg(pt)) {
		uint32_t t = ct_unqual(pt);

		gen(a, d);
		if (A_.kind[a] != CA_CALL && A_.kind[a] != CA_COMPOUND) {
			int64_t off = frame_off(frame_alloc(CT.size[t], CT.align[t]));

			mem(O_ADDI, 0, R(d + 1), R_SP, off);
			copy(R(d + 1), R(d), CT.size[t], CT.align[t], d + 2);
			move(R(d), R(d + 1));
		}
		return;
	}
	need(pt, NULL, "an argument");
	gen(a, d);
	conv(R(d), A_.ty[a], pt, R(d + 1));
}

/* a call of __xcc_sys(k, a0, ..., a5), <xcc/sys.h>: the bitcode's sys
 * instruction (src/isa/cbc/sys.lisp), k a constant, the arguments in r0 to
 * r5, the result in r0; the registers kept as across a call, since the call
 * may write any (its declared effects) */
static int
sys_call(uint32_t n, int d)
{
	uint32_t callee = A_.a[n], na = A_.c[n], ft, i;
	int64_t k;
	int j;

	if (A_.kind[callee] != CA_ID || S_.kind[A_.iv[callee]] != CS_FUNC ||
	    strcmp(sym_str(S_.name[A_.iv[callee]]), "__xcc_sys") != 0 ||
	    L.units[L.cur].def[A_.iv[callee]] != 0)
		return 0;
	ft = ct_unqual(A_.ty[callee]);
	if (na < 1 || na > 7)
		refuse("__xcc_sys with %u arguments: it takes the call's number and at most 6", na);
	if (!cf_const_int(L.u, A_.lst[A_.b[n]], &k) || k < 0 || k > 0x7fffffff)
		refuse("__xcc_sys's call number is not a constant from 0 to 2^31 - 1");
	deep(d + (int)na + 1);
	for (i = 1; i < na; i++)
		argument(n, ft, i, d + (int)i - 1);
	for (j = 0; j < d; j++)
		mem(O_ST, 3, R(j), R_SP, 8 + 8 * j);
	if ((uint32_t)d > L.fsave)
		L.fsave = (uint32_t)d;
	keep(n, O_ST);
	for (i = 1; i < na; i++)
		move(i - 1, R(d + (int)i - 1));
	imm32(O_SYS, 0, k);
	move(R(d), 0);
	keep(n, O_LD);
	for (j = 0; j < d; j++)
		mem(O_LD, 3, R(j), R_SP, 8 + 8 * j);
	return 1;
}

/* setjmp and longjmp ([C23] 7.13), which no file defines: lowered in place.
 * setjmp(b) keeps in b the stack pointer and the address of the code after
 * it, with the values below its depth kept in frame places of its own (a
 * call after it keeps its values in the frame's first slots, and a longjmp
 * from that call comes back here); it gives 0. longjmp(b, v) puts them back
 * and goes there, giving v, or 1 for a v of 0. Objects in registers come
 * back as they were at the setjmp: those changed since are indeterminate in
 * C (7.13.2.1), the volatile ones live in the frame. sigsetjmp and
 * siglongjmp ([POSIX]) are the same: a program of xcc has no signal mask
 * (no sigprocmask), so sigsetjmp's second argument, evaluated, has none to
 * keep. */
static int
jmp_call(uint32_t n, int d)
{
	uint32_t callee = A_.a[n], na = A_.c[n], back, kept;
	const char *name;
	int j, pw = wcode(L.tg->size_ptr);

	if (A_.kind[callee] != CA_ID || S_.kind[A_.iv[callee]] != CS_FUNC ||
	    L.units[L.cur].def[A_.iv[callee]] != 0)
		return 0;
	name = sym_str(S_.name[A_.iv[callee]]);
	if (strcmp(name, "setjmp") == 0 || strcmp(name, "_setjmp") == 0 || strcmp(name, "sigsetjmp") == 0) {
		uint32_t want = name[0] == 's' && name[1] == 'i' ? 2 : 1;

		if (na != want)
			refuse("%s with %u arguments: it takes %u", name, na, want);
		deep(d + 3);
		gen(A_.lst[A_.b[n]], d);
		if (want == 2)
			gen(A_.lst[A_.b[n] + 1], d + 1);
		kept = d ? frame_alloc(8 * (uint32_t)d, 8) : 0;
		for (j = 0; j < d; j++)
			mem(O_ST, 3, R(j), R_SP, frame_off(kept + 8 * (uint32_t)j));
		keep(n, O_ST);
		back = newlab();
		mem(O_ST, pw, R_SP, R(d), 0);
		address(R(d + 1), L.base + 8ull * L.lab[back]);
		mem(O_ST, pw, R(d + 1), R(d), L.tg->size_ptr);
		imm32(O_LI, 0, 0);
		setlab(back);
		move(R(d), 0);
		keep(n, O_LD);
		for (j = 0; j < d; j++)
			mem(O_LD, 3, R(j), R_SP, frame_off(kept + 8 * (uint32_t)j));
		return 1;
	}
	if (strcmp(name, "longjmp") == 0 || strcmp(name, "_longjmp") == 0 || strcmp(name, "siglongjmp") == 0) {
		uint32_t one = newlab();

		if (na != 2)
			refuse("%s with %u arguments: it takes two", name, na);
		deep(d + 4);
		gen(A_.lst[A_.b[n]], d);
		gen(A_.lst[A_.b[n] + 1], d + 1);
		conv(R(d + 1), A_.ty[A_.lst[A_.b[n] + 1]], ct_basic(CT_INT), R(d + 2));
		move(0, R(d + 1));
		branch(O_BNZ, 0, one);
		imm32(O_LI, 0, 1);
		setlab(one);
		mem(O_LD, pw, R(d + 2), R(d), L.tg->size_ptr);
		mem(O_LD, pw, R_SP, R(d), 0);
		word(O_JR, 0, 0, R(d + 2), 0);
		return 1;
	}
	return 0;
}

/* a call of __xcc_sqrt(x), which no file defines (tools/xcc/libc/math.c's
 * sqrt): the bitcode's fsqrt64 */
static int
sqrt_call(uint32_t n, int d)
{
	uint32_t callee = A_.a[n], a;

	if (A_.kind[callee] != CA_ID || S_.kind[A_.iv[callee]] != CS_FUNC ||
	    L.units[L.cur].def[A_.iv[callee]] != 0 ||
	    strcmp(sym_str(S_.name[A_.iv[callee]]), "__xcc_sqrt") != 0)
		return 0;
	if (A_.c[n] != 1)
		refuse("__xcc_sqrt with %u arguments: it takes one", A_.c[n]);
	a = A_.lst[A_.b[n]];
	gen(a, d);
	conv(R(d), A_.ty[a], ct_basic(CT_DOUBLE), R(d + 1));
	word(O_FSQRT, 3, R(d), R(d), 0);
	return 1;
}

/* the name of the call n's callee when it is a function that no file
 * defines (a built-in the lowering knows); NULL otherwise */
static const char *
builtin_name(uint32_t n)
{
	uint32_t callee = A_.a[n];

	if (A_.kind[callee] != CA_ID || S_.kind[A_.iv[callee]] != CS_FUNC ||
	    L.units[L.cur].def[A_.iv[callee]] != 0)
		return NULL;
	return sym_str(S_.name[A_.iv[callee]]);
}

/* a call of __builtin_isgreater ... __builtin_isunordered, what <math.h>'s
 * isgreater ... isunordered are ([C23] 7.12.17): each operand worked out
 * once, both in the type of their usual arithmetic conversions, then the
 * bitcode's floating comparisons, which raise nothing */
static int
fcmp_call(uint32_t n, int d)
{
	static const char *const names[] = {
		"__builtin_isgreater", "__builtin_isgreaterequal", "__builtin_isless",
		"__builtin_islessequal", "__builtin_islessgreater", "__builtin_isunordered"
	};
	const char *name = builtin_name(n);
	uint32_t a, b, ta, tb, tu;
	int k, w;

	if (name == NULL)
		return 0;
	for (k = 0; k < 6 && strcmp(name, names[k]) != 0; k++)
		;
	if (k == 6)
		return 0;
	if (A_.c[n] != 2)
		refuse("%s with %u arguments: it takes two", name, A_.c[n]);
	a = A_.lst[A_.b[n]];
	b = A_.lst[A_.b[n] + 1];
	ta = A_.ty[a];
	tb = A_.ty[b];
	tu = ct_is_arith(ta) && ct_is_arith(tb) ? ct_usual(ta, tb) : CC_NONE;
	if (tu == CC_NONE || !isflt(tu)) {
		struct sbuf sa = {0}, sb = {0};

		ct_str(&sa, ta, "");
		ct_str(&sb, tb, "");
		refuse("%s of a %s and a %s: it compares real floating values", name,
		    sb_str(&sa), sb_str(&sb));
	}
	w = need(tu, NULL, "a comparison");
	deep(d + 3);
	gen(a, d);
	conv(R(d), ta, tu, R(d + 1));
	gen(b, d + 1);
	conv(R(d + 1), tb, tu, R(d + 2));
	switch (k) {
	case 0: word(O_FLT, w, R(d), R(d + 1), R(d)); break;
	case 1: word(O_FLE, w, R(d), R(d + 1), R(d)); break;
	case 2: word(O_FLT, w, R(d), R(d), R(d + 1)); break;
	case 3: word(O_FLE, w, R(d), R(d), R(d + 1)); break;
	case 4:
		word(O_FLT, w, R(d + 2), R(d), R(d + 1));
		word(O_FLT, w, R(d), R(d + 1), R(d));
		word(O_OR, 3, R(d), R(d), R(d + 2));
		break;
	default:
		word(O_FNE, w, R(d), R(d), R(d));
		word(O_FNE, w, R(d + 1), R(d + 1), R(d + 1));
		word(O_OR, 3, R(d), R(d), R(d + 1));
		break;
	}
	return 1;
}

/* a call of __builtin_bswap16, 32 or 64, which no file defines: its
 * argument's bytes in the other order, by shifts and masks that swap ever
 * wider halves (the bitcode has no byte swap; the host's pair may find one) */
static int
bswap_call(uint32_t n, int d)
{
	const char *name = builtin_name(n);
	uint32_t x = R(d), t = R(d + 1), m = R(d + 2), sh = R(d + 3);
	uint32_t ft = ct_unqual(A_.ty[A_.a[n]]);
	uint64_t mask;
	unsigned bits, s;

	if (name == NULL)
		return 0;
	if (strcmp(name, "__builtin_bswap16") == 0)
		bits = 16;
	else if (strcmp(name, "__builtin_bswap32") == 0)
		bits = 32;
	else if (strcmp(name, "__builtin_bswap64") == 0)
		bits = 64;
	else
		return 0;
	if (A_.c[n] != 1)
		refuse("%s with %u arguments: it takes one", name, A_.c[n]);
	if (CT.kind[ft] == CT_PTR)
		ft = ct_unqual(CT.base[ft]);
	deep(d + 4);
	argument(n, ft, 0, d);
	/* step s: x = (x >> s & M) | (x & M) << s, M every other s bits */
	for (s = 8; s < bits; s *= 2) {
		unsigned i;

		mask = 0;
		for (i = 0; i < bits; i += 2 * s)
			mask |= ((1ull << s) - 1) << i;
		konst(m, mask);
		konst(sh, s);
		word(O_SHRU, 3, t, x, sh);
		word(O_AND, 3, t, t, m);
		word(O_AND, 3, x, x, m);
		word(O_SHL, 3, x, x, sh);
		word(O_OR, 3, x, x, t);
	}
	return 1;
}

/* GCC's memory orders (__ATOMIC_RELAXED ... __ATOMIC_SEQ_CST), a bit each
 * in an operation's set of those it takes */
enum { MO_RELAXED, MO_CONSUME, MO_ACQUIRE, MO_RELEASE, MO_ACQ_REL, MO_SEQ_CST };
#define MO_ANY 0x3fu
#define MO_LOAD (1u << MO_RELAXED | 1u << MO_CONSUME | 1u << MO_ACQUIRE | 1u << MO_SEQ_CST)
#define MO_STORE (1u << MO_RELAXED | 1u << MO_RELEASE | 1u << MO_SEQ_CST)
static const char *const mo_name[] = {
	"__ATOMIC_RELAXED", "__ATOMIC_CONSUME", "__ATOMIC_ACQUIRE", "__ATOMIC_RELEASE",
	"__ATOMIC_ACQ_REL", "__ATOMIC_SEQ_CST"
};

/* the argument i of the call n, a memory order: a constant of the set ok */
static int
mo_arg(uint32_t n, uint32_t i, const char *name, unsigned ok)
{
	int64_t v;

	if (!cf_const_int(L.u, A_.lst[A_.b[n] + i], &v))
		refuse("%s's memory order (argument %u) is not a constant", name, i + 1);
	if (v < MO_RELAXED || v > MO_SEQ_CST)
		refuse("%s's memory order is %lld, not one of 0 (__ATOMIC_RELAXED) to 5 (__ATOMIC_SEQ_CST)",
		    name, (long long)v);
	if (!(ok >> v & 1))
		refuse("%s takes no %s", name, mo_name[v]);
	return (int)v;
}

/* the type that the call n's first argument points to, for the atomic
 * operation name: an integer or a pointer, 1, 2, 4 or 8 bytes */
static uint32_t
atomic_type(uint32_t n, const char *name, int *w)
{
	uint32_t t = ct_unqual(A_.ty[A_.lst[A_.b[n]]]), b;

	if (CT.kind[t] != CT_PTR && CT.kind[t] != CT_ARRAY)
		refuse("%s's first argument is not a pointer", name);
	b = ct_unqual(CT.base[t]);
	*w = tw(b, NULL);
	if (*w < 0 || isflt(b)) {
		struct sbuf sb = {0};

		ct_str(&sb, b, "");
		refuse("%s on a %s: it takes an integer or a pointer of 1, 2, 4 or 8 bytes", name,
		    sb_str(&sb));
	}
	return b;
}

/* the call n's argument i as a value of type t in R(d) (s free); by its
 * address, a value of type t read from there */
static void
atomic_value(uint32_t n, uint32_t i, uint32_t t, int w, int d, int byref)
{
	uint32_t a = A_.lst[A_.b[n] + i];

	gen(a, d);
	if (byref)
		mem(O_LD, w, R(d), R(d), 0);
	else
		conv(R(d), A_.ty[a], t, R(d + 1));
}

/*
 * A call of one of GCC's __atomic built-ins, which no file defines: on the
 * bitcode's atomic instructions (src/isa/cbc). A load is ld when relaxed,
 * else lda; a store st when relaxed, stl when release, stl then fence when
 * seq_cst; an exchange, a fetch-and-op and a compare-and-exchange are
 * amo* and cas, sequentially consistent whatever the order asks; nand and
 * sub, which have no amo, are a cas loop and the add of the negation; a
 * thread fence is fence above relaxed. The order is a constant, one the
 * operation takes; the value is an integer or a pointer of 1 to 8 bytes.
 */
static int
atomic_call(uint32_t n, int d)
{
	static const char *const rmw[] = {"add", "sub", "and", "or", "xor", "nand"};
	static const int amo[] = {O_AMOADD, O_AMOADD, O_AMOAND, O_AMOOR, O_AMOXOR, 0};
	static const int alu[] = {O_ADD, O_SUB, O_AND, O_OR, O_XOR, O_AND};
	const char *name = builtin_name(n), *op;
	uint32_t na = A_.c[n], t, P = R(d), V = R(d + 1), X = R(d + 2), Y = R(d + 3), Z = R(d + 4);
	int w, k, mo, fetch_first = 0, byref;

	if (name == NULL || strncmp(name, "__atomic_", 9) != 0)
		return 0;
	op = name + 9;
	deep(d + 6);
#define NARGS(k_) do { if (na != (k_)) refuse("%s with %u arguments: it takes %d", name, na, (k_)); } while (0)
	if (!strcmp(op, "thread_fence") || !strcmp(op, "signal_fence")) {
		NARGS(1);
		if (mo_arg(n, 0, name, MO_ANY) != MO_RELAXED)
			word(O_FENCE, 0, 0, 0, 0);
		return 1;
	}
	if (!strcmp(op, "always_lock_free") || !strcmp(op, "is_lock_free")) {
		int64_t size;

		NARGS(2);
		if (!cf_const_int(L.u, A_.lst[A_.b[n]], &size))
			refuse("%s's size is not a constant", name);
		imm32(O_LI, R(d), size == 1 || size == 2 || size == 4 || size == 8);
		return 1;
	}
	if (!strcmp(op, "test_and_set") || !strcmp(op, "clear")) {
		int clear = op[0] == 'c';

		NARGS(2);
		mo = mo_arg(n, 1, name, clear ? MO_STORE : MO_ANY);
		gen(A_.lst[A_.b[n]], d);
		imm32(O_LI, V, !clear);
		if (clear) {
			word(mo == MO_RELAXED ? O_ST : O_STL, 0, 0, P, V);
			if (mo == MO_SEQ_CST)
				word(O_FENCE, 0, 0, 0, 0);
			return 1;
		}
		word(O_AMOXCHG, 0, X, P, V);
		imm32(O_LI, V, 0);
		word(O_NE, 0, R(d), X, V);
		return 1;
	}
	t = atomic_type(n, name, &w);
	if (!strcmp(op, "load_n") || !strcmp(op, "load")) {
		byref = op[4] == 0;
		NARGS(byref ? 3 : 2);
		mo = mo_arg(n, byref ? 2 : 1, name, MO_LOAD);
		gen(A_.lst[A_.b[n]], d);
		if (mo == MO_RELAXED)
			mem(O_LD, w, X, P, 0);
		else
			word(O_LDA, w, X, P, 0);
		if (byref) {			/* where it goes, above X */
			gen(A_.lst[A_.b[n] + 1], d + 3);
			mem(O_ST, w, X, Y, 0);
		} else {
			move(R(d), X);
		}
		return 1;
	}
	if (!strcmp(op, "store_n") || !strcmp(op, "store")) {
		byref = op[5] == 0;
		NARGS(3);
		mo = mo_arg(n, 2, name, MO_STORE);
		gen(A_.lst[A_.b[n]], d);
		atomic_value(n, 1, t, w, d + 1, byref);
		if (mo == MO_RELAXED) {
			mem(O_ST, w, V, P, 0);
		} else {
			word(O_STL, w, 0, P, V);
			if (mo == MO_SEQ_CST)
				word(O_FENCE, 0, 0, 0, 0);
		}
		return 1;
	}
	if (!strcmp(op, "exchange_n") || !strcmp(op, "exchange")) {
		byref = op[8] == 0;
		NARGS(byref ? 4 : 3);
		(void)mo_arg(n, byref ? 3 : 2, name, MO_ANY);
		gen(A_.lst[A_.b[n]], d);
		atomic_value(n, 1, t, w, d + 1, byref);
		word(O_AMOXCHG, w, X, P, V);
		if (byref) {
			gen(A_.lst[A_.b[n] + 2], d + 3);
			mem(O_ST, w, X, Y, 0);
		} else {
			move(R(d), X);
		}
		return 1;
	}
	if (!strcmp(op, "compare_exchange_n") || !strcmp(op, "compare_exchange")) {
		uint32_t done = newlab();
		int64_t weak;

		byref = op[16] == 0;
		NARGS(6);
		/* a weak one may fail for no reason: the strong one is one */
		if (!cf_const_int(L.u, A_.lst[A_.b[n] + 3], &weak))
			refuse("%s's weak (argument 4) is not a constant", name);
		mo = mo_arg(n, 4, name, MO_ANY);
		(void)mo_arg(n, 5, name, MO_LOAD);
		(void)mo;
		/* P the object, V where the expected value is, X the desired;
		 * Y the value expected, then the one found; Z the expected */
		gen(A_.lst[A_.b[n]], d);
		gen(A_.lst[A_.b[n] + 1], d + 1);
		atomic_value(n, 2, t, w, d + 2, byref);
		mem(O_LD, w, Y, V, 0);
		move(Z, Y);
		word(O_CAS, w, Y, P, X);
		word(O_EQ, w, R(d), Y, Z);
		branch(O_BNZ, R(d), done);
		mem(O_ST, w, Y, V, 0);
		setlab(done);
		return 1;
	}
	for (k = 0; k < 6; k++) {
		size_t l = strlen(rmw[k]);

		if (!strncmp(op, "fetch_", 6) && !strcmp(op + 6, rmw[k])) {
			fetch_first = 1;
			break;
		}
		if (!strncmp(op, rmw[k], l) && !strcmp(op + l, "_fetch"))
			break;
	}
	if (k == 6)
		return 0;			/* another name: no file defines it */
	NARGS(3);
	(void)mo_arg(n, 2, name, MO_ANY);
	gen(A_.lst[A_.b[n]], d);
	atomic_value(n, 1, t, w, d + 1, 0);
	if (amo[k]) {
		if (k == 1) {			/* sub: the add of the negation */
			imm32(O_LI, Y, 0);
			word(O_SUB, w, Y, Y, V);
			word(O_AMOADD, w, X, P, Y);
		} else {
			word(amo[k], w, X, P, V);
		}
		if (fetch_first)
			move(R(d), X);
		else
			word(alu[k], w, R(d), X, V);
		return 1;
	}
	/* nand: X the value seen, Y ~(X & V), until the cas finds X there */
	{
		uint32_t again = newlab();

		mem(O_LD, w, X, P, 0);
		setlab(again);
		word(O_AND, w, Y, X, V);
		konst(Z, ~0ull);
		word(O_XOR, w, Y, Y, Z);
		move(Z, X);
		word(O_CAS, w, X, P, Y);
		word(O_EQ, w, Z, X, Z);
		branch(O_BZ, Z, again);
		move(R(d), fetch_first ? X : Y);
	}
	return 1;
#undef NARGS
}

/* ---- inlining ----
 *
 * A call of a function of this unit with always_inline, declared static
 * inline with a body of at most INL_SMALL nodes, or static with one of at most
 * INL_STATIC, is lowered in place: each
 * argument is worked out to the value register its parameter then is (to a
 * frame slot, for a parameter whose address is taken or a struct's address),
 * the body's statements work above them (L.db), each of its scalar objects
 * takes the next register, and a return gives the result to the call's
 * register (an aggregate to a frame place, whose address it is) and goes to
 * the body's end. A call in the body keeps the caller's objects as the call
 * in place would (keep); a static object of the body is one, placed once
 * (data_addr); its labels are code labels of this place alone (gfirst). It
 * stays a call when the body calls setjmp, when the function takes variable
 * arguments or
 * more than MAXARG, when it is INL_SELF deep in its own bodies or bodies are
 * INL_NEST deep, or when its registers would pass the deepest value; for an
 * always_inline function the second pass says so in a note.
 */
struct inl_scan {
	uint32_t nodes, decls;
	int bad;
};

/* n's nodes and objects into sc, and whether something keeps it a call ->
 * how many value registers above its own depth its working out may take (a
 * bound: 4 for each level, and a child's place among its siblings) */
static uint32_t
inl_scan(uint32_t n, struct inl_scan *sc)
{
	uint32_t kids[3], nk = 0, i, m = 0, b;
	const char *name;

	if (n == 0)
		return 0;
	sc->nodes++;
	switch (A_.kind[n]) {
	case CA_NUM: case CA_FNUM: case CA_CHARLIT: case CA_STR: case CA_SIZEOF_T: case CA_ID:
	case CA_BREAK: case CA_CONTINUE: case CA_EMPTY: case CA_TYPEDEF:
		return 2;
	case CA_GOTO:
		return 2;
	case CA_DECL: case CA_GDECL:
		/* a static object stays one: its declaration in each body in place places it once (data_addr) */
		if (S_.kind[A_.iv[n]] == CS_LOCAL)
			sc->decls++;
		return 4 + inl_scan(A_.a[n], sc);
	case CA_BLOCK: case CA_INIT:
		for (i = 0; i < A_.b[n]; i++) {
			b = inl_scan(A_.lst[A_.a[n] + i], sc);
			m = b > m ? b : m;
		}
		return 4 + m;
	case CA_CALL:
		name = A_.kind[A_.a[n]] == CA_ID && S_.kind[A_.iv[A_.a[n]]] == CS_FUNC ?
		    sym_str(S_.name[A_.iv[A_.a[n]]]) : "";
		if (strcmp(name, "setjmp") == 0 || strcmp(name, "_setjmp") == 0 || strcmp(name, "sigsetjmp") == 0)
			sc->bad = 1;
		for (i = 0; i < A_.c[n]; i++) {
			b = i + inl_scan(A_.lst[A_.b[n] + i], sc);
			m = b > m ? b : m;
		}
		b = A_.c[n] + inl_scan(A_.a[n], sc);
		m = b > m ? b : m;
		return 4 + (m > A_.c[n] + 1 ? m : A_.c[n] + 1);
	case CA_WHILE: case CA_DO: case CA_FOR: case CA_COND: case CA_IF:
		kids[nk++] = A_.a[n];
		kids[nk++] = A_.b[n];
		if (A_.kind[n] == CA_FOR || A_.kind[n] == CA_COND || A_.kind[n] == CA_IF)
			kids[nk++] = A_.c[n];
		if (A_.kind[n] == CA_FOR)
			m = inl_scan(A_.d[n], sc);
		break;
	case CA_INDEX: case CA_BIN: case CA_LAND: case CA_LOR: case CA_ASSIGN: case CA_COMMA:
	case CA_SWITCH:
		kids[nk++] = A_.a[n];
		kids[nk++] = A_.b[n];
		break;
	default:
		kids[nk++] = A_.a[n];
		break;
	}
	for (i = 0; i < nk; i++) {
		b = i + inl_scan(kids[i], sc);
		m = b > m ? b : m;
	}
	return 4 + m;
}

/* s's register r and frame place off for as long as the body in place is
 * lowered; inl_unbind gives back each register and place changed since
 * mark. A body of the function itself (INL_SELF) binds the function's own
 * objects again: keep finds their own with inl_own */
static void
inl_bind(uint32_t s, uint32_t r, uint32_t off)
{
	if (L.nisym == L.cisym) {
		L.cisym = newcap(L.cisym, L.nisym + 1);
		L.isym = xrealloc(L.isym, L.cisym * sizeof *L.isym);
		L.ireg = xrealloc(L.ireg, L.cisym);
		L.ioff = xrealloc(L.ioff, L.cisym * sizeof *L.ioff);
	}
	L.isym[L.nisym] = s;
	L.ioff[L.nisym] = L.symoff[s];
	L.ireg[L.nisym++] = L.symreg[s];
	L.symreg[s] = (uint8_t)r;
	L.symoff[s] = off;
}

static void
inl_unbind(uint32_t mark)
{
	while (L.nisym > mark) {
		L.nisym--;
		L.symreg[L.isym[L.nisym]] = L.ireg[L.nisym];
		L.symoff[L.isym[L.nisym]] = L.ioff[L.nisym];
	}
}

/* the function's own register and frame place of its object s, which a
 * body of the function in place may have bound again: the first binding
 * hid them */
static void
inl_own(uint32_t s, uint8_t *r, uint32_t *off)
{
	uint32_t i;

	for (i = 0; i < L.nisym; i++)
		if (L.isym[i] == s) {
			*r = L.ireg[i];
			*off = L.ioff[i];
			return;
		}
	*r = L.symreg[s];
	*off = L.symoff[s];
}

/* a note of the second pass, for an always_inline function that stays a call */
static void
inl_note(uint32_t s, const char *why)
{
	if (L.pass == 2 && (S_.inl[s] & CS_INL_ALWAYS))
		sb_printf(L.note, "%s%s: in %s, the call of %s stays a call: %s", L.note->n ? "\n" : "",
		    L.u->path, L.fname ? L.fname : "?", sym_str(S_.name[s]), why);
}

/* the call n, at depth d, lowered in place: 1, or 0 for a call */
static int
inl_call(uint32_t n, int d)
{
	uint32_t callee = A_.a[n], s, fn, ft, np, i, rt, mark = L.nisym, regs, self = 0;
	uint32_t ngoto = L.ngoto, gfirst = L.gfirst;
	struct inl_scan sc = {0};
	struct linl *in;
	int db = L.db, k;
	char why[96];

	if (A_.kind[callee] != CA_ID || S_.kind[A_.iv[callee]] != CS_FUNC)
		return 0;
	s = (uint32_t)A_.iv[callee];
	fn = S_.decl[s];
	if (fn == 0 || A_.kind[fn] != CA_FUNC || (S_.inl[s] & CS_INL_NEVER) ||
	    (!(S_.inl[s] & (CS_INL_ALWAYS | CS_INL_KEYWORD)) && S_.stclass[s] != 's'))
		return 0;
	ft = ct_unqual(S_.ty[s]);
	np = A_.d[fn];
	rt = CT.base[ft];
	regs = inl_scan(A_.a[fn], &sc);
	if (!(S_.inl[s] & CS_INL_ALWAYS) && (S_.stclass[s] != 's' ||
	    sc.nodes > ((S_.inl[s] & CS_INL_KEYWORD) ? INL_SMALL : INL_STATIC)))
		return 0;
	if (sc.bad || CT.variadic[ft] || np > MAXARG || np != A_.c[n]) {
		inl_note(s, sc.bad ? "its body calls setjmp" :
		    "it takes variable arguments, or more than 8");
		return 0;
	}
	for (k = 0; k < L.ninl; k++)
		self += L.inl[k].sym == s;
	if (self >= INL_SELF || L.ninl == INL_NEST) {
		snprintf(why, sizeof why, "%s %d deep", self >= INL_SELF ? "it is in its own bodies" :
		    "bodies in place are", self >= INL_SELF ? INL_SELF : INL_NEST);
		inl_note(s, why);
		return 0;
	}
	if ((uint32_t)d + np + sc.decls + regs + 5 > MAXD) {
		snprintf(why, sizeof why, "its body would take value registers to %u, past %d",
		    (uint32_t)d + np + sc.decls + regs, MAXD - 5);
		inl_note(s, why);
		return 0;
	}
	deep(d + (int)np + 1);
	for (i = 0; i < np; i++)
		argument(n, ft, i, d + (int)i);
	for (i = 0; i < np; i++) {
		uint32_t ps = A_.lst[A_.c[fn] + i];

		if (S_.addr_taken[ps] || byref(ps) || !candidate(ps)) {
			int w = byref(ps) ? wcode(L.tg->size_ptr) : need(S_.ty[ps], NULL, "a parameter");

			inl_bind(ps, 0, frame_alloc(1u << w, 1u << w));
			mem(O_ST, w, R(d + (int)i), R_SP, local_off(ps));
		} else {
			inl_bind(ps, R(d + (int)i), L.symoff[ps]);
		}
	}
	in = &L.inl[L.ninl];
	in->sym = s;
	in->fty = ft;
	in->lab = newlab();
	in->res = isagg(rt) ? frame_alloc(CT.size[ct_unqual(rt)], CT.align[ct_unqual(rt)]) : 0;
	in->pos = L.ninl ? L.inl[0].pos : L.npos[n];
	in->d = d;
	L.ninl++;
	L.db = d + (int)np;
	/* the body's labels are its own: a name the caller or another body uses too is another place */
	L.gfirst = L.ngoto;
	labels(A_.a[fn]);
	stmt(A_.a[fn]);
	setlab(in->lab);
	if (isagg(rt))
		mem(O_ADDI, 0, R(d), R_SP, frame_off(in->res));
	L.ninl--;
	L.db = db;
	L.ngoto = ngoto;
	L.gfirst = gfirst;
	inl_unbind(mark);
	return 1;
}

/* return a; in a body in place: its value to the call's register, an
 * aggregate's to the call's frame place, then to the body's end */
static void
inl_return(uint32_t a)
{
	const struct linl *in = &L.inl[L.ninl - 1];
	uint32_t rt = CT.base[in->fty];

	if (a) {
		if (isagg(rt)) {
			gen(a, L.db);
			mem(O_ADDI, 0, R(L.db + 1), R_SP, frame_off(in->res));
			copy(R(L.db + 1), R(L.db), CT.size[ct_unqual(rt)], CT.align[ct_unqual(rt)], L.db + 2);
		} else if (CT.kind[ct_unqual(rt)] != CT_VOID) {
			move(R(in->d), cv(val(a, L.db), R(L.db), A_.ty[a], rt, R(L.db + 1)));
		} else {
			gen(a, L.db);
		}
	}
	branch(O_BR, 0, in->lab);
}

static void
call(uint32_t n, int d)
{
	uint32_t callee = A_.a[n], ft = ct_unqual(A_.ty[callee]), na = A_.c[n], i;
	uint32_t direct = 0, named, nreg, area = 0, at, rt, res = 0, hk = 0;
	int j, direct_call, host_call;

	if (va_area(n, d) || sys_call(n, d) || jmp_call(n, d) || sqrt_call(n, d) ||
	    fcmp_call(n, d) || bswap_call(n, d) || atomic_call(n, d) || inl_call(n, d))
		return;
	if (CT.kind[ft] == CT_PTR)
		ft = ct_unqual(CT.base[ft]);
	if (CT.kind[ft] != CT_FUNC)
		refuse("a call of what is not a function");
	rt = CT.base[ft];
	/* the first MAXARG named arguments in registers; the other named
	 * ones, then the variable ones, in an area of the frame whose address
	 * is in R_VA */
	named = CT.variadic[ft] && CT.nf[ft] < na ? CT.nf[ft] : na;
	nreg = named > MAXARG ? MAXARG : named;
	if (CT.kind[ct_unqual(rt)] != CT_VOID && !isagg(rt))
		need(rt, NULL, "a function's result");
	deep(d + (int)nreg + 1);
	for (i = 0; i < nreg; i++)
		argument(n, ft, i, d + (int)i);
	if (nreg < na) {
		uint32_t size = 8 * (named - nreg);

		for (i = named; i < na; i++)
			size += va_slot(A_.ty[A_.lst[A_.b[n] + i]]);
		area = frame_alloc(size, 8);
		at = area;
		for (i = nreg; i < named; i++) {
			argument(n, ft, i, d + (int)nreg);
			mem(O_ST, 3, R(d + (int)nreg), R_SP, frame_off(at));
			at += 8;
		}
		for (i = named; i < na; i++) {
			uint32_t a = A_.lst[A_.b[n] + i], t = A_.ty[a];
			int dv = d + (int)nreg;

			if (isagg(t)) {
				gen(a, dv);
				mem(O_ADDI, 0, R(dv + 1), R_SP, frame_off(at));
				copy(R(dv + 1), R(dv), CT.size[ct_unqual(t)],
				    CT.align[ct_unqual(t)], dv + 2);
			} else {
				uint32_t pt = argpromote(t);

				need(pt, NULL, "a variable argument");
				gen(a, dv);
				conv(R(dv), t, pt, R(dv + 1));
				mem(O_ST, 3, R(dv), R_SP, frame_off(at));
			}
			at += va_slot(t);
		}
	}
	direct_call = A_.kind[callee] == CA_ID && S_.kind[A_.iv[callee]] == CS_FUNC;
	host_call = direct_call && L.host && L.fnlab[A_.iv[callee]] == 0;
	if (host_call) {
		if (isagg(rt))
			refuse("a call of the host function %s, which returns a struct", sym_str(S_.name[A_.iv[callee]]));
		hk = host_index((uint32_t)A_.iv[callee], ft);
	} else if (direct_call)
		direct = fnlabel((uint32_t)A_.iv[callee]);
	else
		gen(callee, d + (int)nreg);
	if (isagg(rt))
		res = frame_alloc(CT.size[ct_unqual(rt)], CT.align[ct_unqual(rt)]);
	/* the values below d are in use: the callee has the same registers */
	for (j = 0; j < d; j++)
		mem(O_ST, 3, R(j), R_SP, 8 + 8 * j);
	if ((uint32_t)d > L.fsave)
		L.fsave = (uint32_t)d;
	keep(n, O_ST);
	for (i = 0; i < nreg; i++)
		move(i, R(d + (int)i));
	if (nreg < na)
		mem(O_ADDI, 0, R_VA, R_SP, frame_off(area));
	if (isagg(rt))
		mem(O_ADDI, 0, R_RES, R_SP, frame_off(res));
	if (host_call)
		imm32(O_HCALL, 0, (int64_t)hk);
	else if (direct_call)
		branch(O_CALL, 0, direct);
	else
		word(O_CALLR, 0, 0, R(d + (int)nreg), 0);
	move(R(d), 0);
	keep(n, O_LD);
	for (j = 0; j < d; j++)
		mem(O_LD, 3, R(j), R_SP, 8 + 8 * j);
}

/* the value of an expression to R(d), zero-extended from its type's width */
static void
gen(uint32_t n, int d)
{
	uint32_t t = A_.ty[n], a = A_.a[n], b = A_.b[n], l1, l2, tr;
	int k = A_.kind[n], w, sg;
	int64_t off, kv;

	deep(d);
	/* an integer constant expression: its value, not the words that work it out */
	if ((k == CA_BIN || k == CA_NEG || k == CA_BNOT || k == CA_LNOT || k == CA_CAST || k == CA_PLUS ||
	    k == CA_COND || k == CA_LAND || k == CA_LOR) && ct_is_int(ct_unqual(t)) && !isbool(t) &&
	    cf_const_int(L.u, n, &kv)) {
		w = need(t, NULL, "a constant");
		konst(R(d), w == 3 ? (uint64_t)kv : (uint64_t)kv & ((1ull << (8 << w)) - 1));
		return;
	}
	switch (k) {
	case CA_NUM: case CA_CHARLIT:
		w = need(t, NULL, "a constant");
		konst(R(d), w == 3 ? (uint64_t)A_.iv[n] :
		    (uint64_t)A_.iv[n] & ((1ull << (8 << w)) - 1));
		return;
	case CA_ID:
		if (S_.kind[A_.iv[n]] == CS_ENUMC) {
			w = need(t, NULL, "a constant");
			konst(R(d), w == 3 ? (uint64_t)S_.val[A_.iv[n]] :
			    (uint64_t)S_.val[A_.iv[n]] & ((1ull << (8 << w)) - 1));
			return;
		}
		if (L.symreg[A_.iv[n]]) {
			move(R(d), L.symreg[A_.iv[n]]);
			return;
		}
		if ((S_.kind[A_.iv[n]] == CS_LOCAL || S_.kind[A_.iv[n]] == CS_PARAM) &&
		    tw(t, NULL) >= 0 && !isptr(t)) {
			mem(O_LD, tw(t, NULL), R(d), R_SP, local_off((uint32_t)A_.iv[n]));
			return;
		}
		load(t, d, addr_off(n, d));
		return;
	case CA_INDEX: case CA_MEMBER: case CA_ARROW: case CA_DEREF:
		load(t, d, addr_off(n, d));
		return;
	case CA_ADDR:
		addr(a, d);
		return;
	case CA_CALL:
		call(n, d);
		return;
	case CA_CAST:
		if (isptr(A_.ty[a]) && CT.kind[ct_unqual(A_.ty[a])] != CT_PTR &&
		    A_.kind[a] != CA_CALL) {
			addr(a, d);
			conv(R(d), ptrint(), t, R(d + 1));
			return;
		}
		gen(a, d);
		conv(R(d), A_.ty[a], t, R(d + 1));
		return;
	case CA_PLUS:
		gen(a, d);
		conv(R(d), A_.ty[a], t, R(d + 1));
		return;
	case CA_NEG: case CA_BNOT:
		gen(a, d);
		conv(R(d), A_.ty[a], t, R(d + 1));
		w = need(t, NULL, "arithmetic");
		if (isflt(t)) {
			/* the sign bit flipped, a NaN's too ([C23] F.3) */
			konst(R(d + 1), 1ull << ((8u << w) - 1));
			word(O_XOR, w, R(d), R(d), R(d + 1));
			return;
		}
		imm32(O_LI, R(d + 1), k == CA_NEG ? 0 : -1);
		if (k == CA_NEG)
			word(O_SUB, w, R(d), R(d + 1), R(d));
		else
			word(O_XOR, w, R(d), R(d), R(d + 1));
		return;
	case CA_LNOT:
		gen(a, d);
		w = need(A_.ty[a], NULL, "a test");
		imm32(O_LI, R(d + 1), 0);
		word(isflt(A_.ty[a]) ? O_FEQ : O_EQ, w, R(d), R(d), R(d + 1));
		return;
	case CA_BIN: {
		uint32_t ra, rb, x = a, tu = ct_usual(A_.ty[a], A_.ty[b]);
		int64_t m = 0;

		/* x & 0xff, 0xffff or 0xffffffff in a wider type: x's low bits zero-extended, no mask in a register */
		if (A_.iv[n] == '&' && ct_is_int(ct_unqual(tu)) && !isbool(tu) &&
		    (cf_const_int(L.u, b, &m) || (cf_const_int(L.u, a, &m) && (x = b, 1))) &&
		    (m == 0xff || m == 0xffff || m == 0xffffffffll) &&
		    (m == 0xff ? 0 : m == 0xffff ? 1 : 2) < need(tu, NULL, "a mask")) {
			gen(x, d);
			conv(R(d), A_.ty[x], tu, R(d + 1));
			word(O_ZEXT, m == 0xff ? 0 : m == 0xffff ? 1 : 2, R(d), R(d), 0);
			conv(R(d), tu, t, R(d + 1));
			return;
		}
		/* the left operand's register is read after the right one
		 * is worked out: only where that changes nothing */
		if (simple(b)) {
			ra = val(a, d);
		} else {
			gen(a, d);
			ra = R(d);
		}
		rb = val(b, d + 1);
		tr = binary(A_.iv[n], A_.ty[a], A_.ty[b], d, ra, rb);
		conv(R(d), tr, t, R(d + 1));
		return;
	}
	case CA_LAND: case CA_LOR:
		l1 = newlab();
		l2 = newlab();
		need(A_.ty[a], NULL, "a test");
		need(A_.ty[b], NULL, "a test");
		truth(a, d);
		branch(k == CA_LAND ? O_BZ : O_BNZ, R(d), l1);
		truth(b, d);
		branch(k == CA_LAND ? O_BZ : O_BNZ, R(d), l1);
		imm32(O_LI, R(d), k == CA_LAND ? 1 : 0);
		branch(O_BR, 0, l2);
		setlab(l1);
		imm32(O_LI, R(d), k == CA_LAND ? 0 : 1);
		setlab(l2);
		return;
	case CA_COND:
		l1 = newlab();
		l2 = newlab();
		need(A_.ty[a], NULL, "a test");
		truth(a, d);
		branch(O_BZ, R(d), l1);
		gen(b, d);
		conv(R(d), A_.ty[b], t, R(d + 1));
		branch(O_BR, 0, l2);
		setlab(l1);
		gen(A_.c[n], d);
		conv(R(d), A_.ty[A_.c[n]], t, R(d + 1));
		setlab(l2);
		return;
	case CA_COMMA:
		gen(a, d);
		gen(b, d);
		return;
	case CA_ASSIGN:
		if (isagg(A_.ty[a])) {
			uint32_t ta = ct_unqual(A_.ty[a]);

			addr(a, d);
			gen(b, d + 1);
			copy(R(d), R(d + 1), CT.size[ta], CT.align[ta], d + 2);
			return;
		}
		w = need(A_.ty[a], NULL, "an assignment to an object");
		if (A_.kind[a] == CA_ID && L.symreg[A_.iv[a]]) {
			uint32_t r = L.symreg[A_.iv[a]];

			if (A_.iv[n] == '=' || A_.iv[n] == 0) {
				gen(b, d);
				conv(R(d), A_.ty[b], A_.ty[a], R(d + 1));
			} else {
				uint32_t ra = r, rb;

				if (!simple(b)) {
					move(R(d), r);
					ra = R(d);
				}
				rb = val(b, d + 1);
				tr = binary(A_.iv[n], A_.ty[a], A_.ty[b], d, ra, rb);
				conv(R(d), tr, A_.ty[a], R(d + 1));
			}
			move(r, R(d));
			return;
		}
		off = addr_off(a, d);
		if (A_.iv[n] == '=' || A_.iv[n] == 0) {
			gen(b, d + 1);
			conv(R(d + 1), A_.ty[b], A_.ty[a], R(d + 2));
		} else {
			mem(O_LD, w, R(d + 1), R(d), off);
			gen(b, d + 2);
			tr = binary(A_.iv[n], A_.ty[a], A_.ty[b], d + 1, R(d + 1), R(d + 2));
			conv(R(d + 1), tr, A_.ty[a], R(d + 2));
		}
		mem(O_ST, w, R(d + 1), R(d), off);
		move(R(d), R(d + 1));
		return;
	case CA_PREINC: case CA_PREDEC: case CA_POSTINC: case CA_POSTDEC:
		w = need(A_.ty[a], &sg, "an increment of an object");
		if (isbool(A_.ty[a]))
			refuse("an increment of a bool");
		if (A_.kind[a] == CA_ID && L.symreg[A_.iv[a]]) {
			uint32_t r = L.symreg[A_.iv[a]];

			move(R(d + 1), r);
			konst(R(d + 2), step(A_.ty[a]));
			word(isflt(A_.ty[a]) ? (k == CA_PREINC || k == CA_POSTINC ? O_FADD : O_FSUB) :
			    k == CA_PREINC || k == CA_POSTINC ? O_ADD : O_SUB, w, r,
			    R(d + 1), R(d + 2));
			move(R(d), k == CA_PREINC || k == CA_PREDEC ? r : R(d + 1));
			return;
		}
		off = addr_off(a, d);
		mem(O_LD, w, R(d + 1), R(d), off);
		konst(R(d + 2), step(A_.ty[a]));
		word(isflt(A_.ty[a]) ? (k == CA_PREINC || k == CA_POSTINC ? O_FADD : O_FSUB) :
		    k == CA_PREINC || k == CA_POSTINC ? O_ADD : O_SUB, w, R(d + 3),
		    R(d + 1), R(d + 2));
		mem(O_ST, w, R(d + 3), R(d), off);
		move(R(d), k == CA_PREINC || k == CA_PREDEC ? R(d + 3) : R(d + 1));
		return;
	case CA_STR:
		addr(n, d);
		return;
	case CA_COMPOUND:
		compound(n, d);
		load(t, d, 0);
		return;
	case CA_FNUM:
		need(t, NULL, "a constant");
		konst(R(d), fbits(t, A_.fv[n]));
		return;
	}
	refuse("this kind of expression (%d)", k);
}

/* ---- statements ---- */

/* SIZE zero bytes at frame offset off, in the widest accesses ALIGN allows;
 * R(d) to R(d + 3) are free. Above 128 bytes, a loop. */
static void
zero_fill(int64_t off, uint32_t size, uint32_t align, int d)
{
	int w = align >= 8 ? 3 : align >= 4 ? 2 : align >= 2 ? 1 : 0;
	uint32_t at = 0, n = size >> w;
	uint32_t base = R_SP;

	deep(d + 4);
	imm32(O_LI, R(d), 0);
	if (size > 128) {
		uint32_t top = newlab();

		mem(O_ADDI, 0, R(d + 1), R_SP, off);
		konst(R(d + 2), n);
		imm32(O_LI, R(d + 3), 1);
		setlab(top);
		mem(O_ST, w, R(d), R(d + 1), 0);
		mem(O_ADDI, 0, R(d + 1), R(d + 1), 1u << w);
		word(O_SUB, 3, R(d + 2), R(d + 2), R(d + 3));
		branch(O_BNZ, R(d + 2), top);
		base = R(d + 1);
		off = 0;
		size -= n << w;
	}
	while (at < size) {
		while ((1u << w) > size - at)
			w--;
		mem(O_ST, w, R(d), base, off + at);
		at += 1u << w;
	}
}

/* an initialiser of a local object at frame offset off; R(d) up are free */
static void
init_local(uint32_t t, uint32_t n, int64_t off, int d)
{
	uint32_t i;

	t = ct_unqual(t);
	if (A_.kind[n] == CA_INIT) {
		init_list(t, n, (uint32_t)off, 1, d);
		return;
	}
	if (CT.kind[t] == CT_ARRAY && A_.kind[n] == CA_STR) {
		uint32_t len;
		const char *s = string_init(t, n, &len);

		for (i = 0; i < len; i++) {
			imm32(O_LI, R(d), (unsigned char)s[i]);
			mem(O_ST, 0, R(d), R_SP, off + i);
		}
		return;
	}
	if (isagg(t) && isagg(A_.ty[n]) && ct_unqual(A_.ty[n]) == t) {
		/* a struct or union from an expression of its type */
		gen(n, d);
		mem(O_ADDI, 0, R(d + 1), R_SP, off);
		copy(R(d + 1), R(d), CT.size[t], CT.align[t], d + 2);
		return;
	}
	if (CT.kind[t] == CT_ARRAY || isagg(t))
		refuse("an initialiser of an aggregate without braces");
	need(t, NULL, "an initialiser of an object");
	gen(n, d);
	conv(R(d), A_.ty[n], t, R(d + 1));
	mem(O_ST, tw(t, NULL), R(d), R_SP, off);
}

/* a compound literal: an object of its own in the frame, its address to
 * R(d) */
static void
compound(uint32_t n, int d)
{
	uint32_t t = ct_unqual(A_.ty[n]), init = A_.a[n];
	int64_t off = frame_off(frame_alloc(objsize(t, "a compound literal"), CT.align[t]));

	if (A_.kind[init] == CA_INIT || A_.kind[init] == CA_STR)
		zero_fill(off, CT.size[t], CT.align[t], d);
	init_local(t, init, off, d);
	mem(O_ADDI, 0, R(d), R_SP, off);
}

/* an object of static or thread storage s of type t: its place, and its
 * initialiser init (0: none) in the data or, thread-local, in the block's
 * initial values */
static void
static_init(uint32_t s, uint32_t t, uint32_t init)
{
	if (S_.tls[s]) {
		uint32_t off = tls_off(s);

		if (init) {
			L.in_tls = 1;
			init_data(t, init, off);
			L.in_tls = 0;
		}
		return;
	}
	/* a static in a block has this one declaration, before any use; a
	 * file's object, every declaration of its unit (find_defs) */
	if (init)
		L.hasinit[s] = 1;
	(void)data_addr(s);
	if (init)
		init_data(t, init, L.symoff[s]);
}

static void
decl(uint32_t n)
{
	uint32_t s = (uint32_t)A_.iv[n], t = S_.ty[s], init = A_.a[n];

	if (S_.kind[s] == CS_GLOBAL) {		/* static storage in a block */
		static_init(s, t, init);
		return;
	}
	if (S_.kind[s] != CS_LOCAL)
		return;				/* a function, an enum constant */
	if (L.ninl) {
		/* an inlined body's object: the next value register, else the frame
		 * (inl_fits counted it); its frame place is its own, the function's
		 * object of the name (a body of itself) keeps its own (inl_bind) */
		uint32_t off = frame_alloc(objsize(t, "an object"), CT.align[ct_unqual(t)]);

		if (candidate(s) && !(init && (A_.kind[init] == CA_INIT || A_.kind[init] == CA_STR))) {
			inl_bind(s, R(L.db), off);
			L.db++;
		} else {
			inl_bind(s, 0, off);
		}
	} else {
		L.symoff[s] = frame_alloc(objsize(t, "an object"), CT.align[ct_unqual(t)]);
	}
	if (init == 0)
		return;
	if (L.symreg[s]) {
		gen(init, L.db);
		conv(R(L.db), A_.ty[init], t, R(L.db + 1));
		move(L.symreg[s], R(L.db));
		return;
	}
	/* the members with no initialiser are zero */
	if (A_.kind[init] == CA_INIT || A_.kind[init] == CA_STR)
		zero_fill(local_off(s), CT.size[ct_unqual(t)], CT.align[ct_unqual(t)], L.db);
	init_local(t, init, local_off(s), L.db);
}

/* a label for each case and default of the switch whose body is n */
static void
cases(uint32_t n, int d, uint32_t *deflab)
{
	uint32_t i;

	if (n == 0)
		return;
	switch (A_.kind[n]) {
	case CA_BLOCK:
		for (i = 0; i < A_.b[n]; i++)
			cases(A_.lst[A_.a[n] + i], d, deflab);
		return;
	case CA_CASE:
		L.caselab[n] = newlab();
		konst(R(d + 1), (uint64_t)A_.iv[n] & 0xffffffffffffffffull);
		word(O_EQ, 3, R(d + 1), R(d), R(d + 1));
		branch(O_BNZ, R(d + 1), L.caselab[n]);
		cases(A_.a[n], d, deflab);
		return;
	case CA_DEFAULT:
		L.caselab[n] = *deflab = newlab();
		cases(A_.a[n], d, deflab);
		return;
	case CA_IF:
		cases(A_.b[n], d, deflab);
		cases(A_.c[n], d, deflab);
		return;
	case CA_WHILE:
		cases(A_.b[n], d, deflab);
		return;
	case CA_DO: case CA_LABEL:
		cases(A_.a[n], d, deflab);
		return;
	case CA_FOR:
		cases(A_.d[n], d, deflab);
		return;
	}
}

/* a label of the code for each label statement in n, by its name */
static void
labels(uint32_t n)
{
	uint32_t i;

	if (n == 0)
		return;
	switch (A_.kind[n]) {
	case CA_BLOCK:
		for (i = 0; i < A_.b[n]; i++)
			labels(A_.lst[A_.a[n] + i]);
		return;
	case CA_LABEL:
		for (i = L.gfirst; i < L.ngoto; i++)
			if (L.gname[i] == (uint32_t)A_.iv[n])
				refuse("the label %s twice", sym_str((uint32_t)A_.iv[n]));
		if (L.ngoto == L.cgoto) {
			L.cgoto = newcap(L.cgoto, L.ngoto + 1);
			L.gname = xrealloc(L.gname, L.cgoto * sizeof *L.gname);
			L.glab = xrealloc(L.glab, L.cgoto * sizeof *L.glab);
		}
		L.gname[L.ngoto] = (uint32_t)A_.iv[n];
		L.glab[L.ngoto++] = newlab();
		labels(A_.a[n]);
		return;
	case CA_IF:
		labels(A_.b[n]);
		labels(A_.c[n]);
		return;
	case CA_WHILE: case CA_SWITCH:
		labels(A_.b[n]);
		return;
	case CA_DO: case CA_CASE: case CA_DEFAULT:
		labels(A_.a[n]);
		return;
	case CA_FOR:
		labels(A_.d[n]);
		return;
	}
}

/* the code label of the label statement named name */
static uint32_t
goto_label(uint32_t name)
{
	uint32_t i;

	for (i = L.gfirst; i < L.ngoto; i++)
		if (L.gname[i] == name)
			return L.glab[i];
	refuse("a goto to %s, which is no label of this function", sym_str(name));
}

/* the register with a condition's value */
static uint32_t
test(uint32_t n)
{
	need(A_.ty[n], NULL, "a test");
	if (isflt(A_.ty[n])) {
		truth(n, L.db);
		return R(L.db);
	}
	return val(n, L.db);
}

static void
stmt(uint32_t n)
{
	uint32_t a, b, l1, l2, l3, i;

	if (n == 0)
		return;
	a = A_.a[n];
	b = A_.b[n];
	if (A_.kind[n] < CA_BLOCK) {
		gen(n, L.db);
		return;
	}
	switch (A_.kind[n]) {
	case CA_BLOCK:
		for (i = 0; i < b; i++)
			stmt(A_.lst[a + i]);
		return;
	case CA_EXPR:
		if (a)
			gen(a, L.db);
		return;
	case CA_EMPTY: case CA_TYPEDEF:
		return;
	case CA_DECL: case CA_GDECL:
		decl(n);
		return;
	case CA_IF:
		l1 = newlab();
		l2 = newlab();
		branch(O_BZ, test(a), l1);
		stmt(b);
		if (A_.c[n])
			branch(O_BR, 0, l2);
		setlab(l1);
		stmt(A_.c[n]);
		setlab(l2);
		return;
	case CA_WHILE: case CA_DO: case CA_FOR: {
		uint32_t cond = A_.kind[n] == CA_DO ? b : A_.kind[n] == CA_FOR ? b : a;
		uint32_t body = A_.kind[n] == CA_DO ? a : A_.kind[n] == CA_FOR ? A_.d[n] : b;

		uint32_t l4;

		l1 = newlab();		/* the body */
		l2 = newlab();		/* continue: a for's step, else the test */
		l3 = newlab();		/* break */
		l4 = newlab();		/* the test */
		if (L.nbrk == 64 || L.ncnt == 64)
			refuse("loops nested deeper than 64");
		if (A_.kind[n] == CA_FOR)
			stmt(a);
		if (A_.kind[n] != CA_DO)
			branch(O_BR, 0, l4);
		setlab(l1);
		L.brk[L.nbrk++] = l3;
		L.cnt[L.ncnt++] = l2;
		stmt(body);
		L.nbrk--;
		L.ncnt--;
		setlab(l2);
		if (A_.kind[n] == CA_FOR && A_.c[n])
			gen(A_.c[n], L.db);
		setlab(l4);
		if (cond) {
			branch(O_BNZ, test(cond), l1);
		} else {
			branch(O_BR, 0, l1);
		}
		setlab(l3);
		return;
	}
	case CA_RETURN:
		if (L.ninl) {
			inl_return(a);
			return;
		}
		if (a) {
			uint32_t rt = CT.base[L.fty];

			if (isagg(rt)) {
				/* to where the caller's R_RES said, whose
				 * address is the result */
				gen(a, 0);
				mem(O_LD, 3, R(1), R_SP, frame_off(L.fres));
				copy(R(1), R(0), CT.size[ct_unqual(rt)],
				    CT.align[ct_unqual(rt)], 2);
				move(0, R(1));
			} else if (CT.kind[ct_unqual(rt)] != CT_VOID) {
				move(0, cv(val(a, 0), R(0), A_.ty[a], rt, R(1)));
			} else {
				gen(a, 0);
			}
		}
		branch(O_BR, 0, L.retlab);
		return;
	case CA_BREAK:
		if (L.nbrk == 0)
			refuse("a break outside a loop or a switch");
		branch(O_BR, 0, L.brk[L.nbrk - 1]);
		return;
	case CA_CONTINUE:
		if (L.ncnt == 0)
			refuse("a continue outside a loop");
		branch(O_BR, 0, L.cnt[L.ncnt - 1]);
		return;
	case CA_SWITCH: {
		uint32_t deflab = 0, tp = ct_promote(A_.ty[a]);
		int sg;

		l3 = newlab();
		if (L.nbrk == 64)
			refuse("loops nested deeper than 64");
		need(tp, &sg, "a switch");
		gen(a, L.db);
		conv(R(L.db), A_.ty[a], tp, R(L.db + 1));
		/* each case's constant is compared as a 64-bit value: the
		 * controlling value gets its sign above its width */
		if (sg && tw(tp, NULL) < 3)
			word(O_SEXT, tw(tp, NULL), R(L.db), R(L.db), 0);
		cases(b, L.db, &deflab);
		branch(O_BR, 0, deflab ? deflab : l3);
		L.brk[L.nbrk++] = l3;
		stmt(b);
		L.nbrk--;
		setlab(l3);
		return;
	}
	case CA_CASE: case CA_DEFAULT:
		if (L.caselab[n] == 0)
			refuse("a case outside a switch");
		setlab(L.caselab[n]);
		stmt(a);
		return;
	case CA_LABEL:
		setlab(goto_label((uint32_t)A_.iv[n]));
		stmt(a);
		return;
	case CA_GOTO:
		branch(O_BR, 0, goto_label((uint32_t)A_.iv[n]));
		return;
	}
	refuse("this kind of statement (%d)", A_.kind[n]);
}

static void
function(uint32_t fn)
{
	uint32_t s = (uint32_t)A_.iv[fn], np = A_.d[fn], i, frame;

	L.fname = sym_str(S_.name[s]);
	/* a refusal (-k) may have left a body in place */
	L.ninl = 0;
	L.db = 0;
	inl_unbind(0);
	L.fty = ct_unqual(A_.ty[fn]);
	L.floc = 0;
	L.fsave = 0;
	L.nbrk = L.ncnt = 0;
	if (CT.kind[ct_unqual(CT.base[L.fty])] != CT_VOID && !isagg(CT.base[L.fty]))
		need(CT.base[L.fty], NULL, "a function's result");
	setlab(L.fnlab[s]);
	L.retlab = newlab();
	L.ngoto = L.gfirst = 0;
	labels(A_.a[fn]);
	frame = L.pass == 2 ? (8 + 8 * L.saves[L.fi] + L.locs[L.fi] + 15) / 16 * 16 : 16;
	if (L.pass == 2 && L.lst)
		sb_printf(L.lst, "%s:\n", L.fname);
	mem(O_ADDI, 0, R_SP, R_SP, -(int64_t)frame);
	mem(O_ST, 3, R_LR, R_SP, 0);
	for (i = 0; i < np; i++) {
		uint32_t ps = A_.lst[A_.c[fn] + i], pt = S_.ty[ps];
		int w = byref(ps) ? wcode(L.tg->size_ptr) : need(pt, NULL, "a parameter");

		L.symoff[ps] = frame_alloc(1u << w, 1u << w);
		if (i >= MAXARG) {
			/* from the caller's area, a slot of 8 bytes each */
			mem(O_LD, w, R(0), R_VA, 8 * (int64_t)(i - MAXARG));
			if (L.symreg[ps])
				move(L.symreg[ps], R(0));
			else
				mem(O_ST, w, R(0), R_SP, local_off(ps));
		} else if (L.symreg[ps]) {
			move(L.symreg[ps], i);
		} else {
			mem(O_ST, w, i, R_SP, local_off(ps));
		}
	}
	if (isagg(CT.base[L.fty])) {
		L.fres = frame_alloc(8, 8);
		mem(O_ST, 3, R_RES, R_SP, frame_off(L.fres));
	}
	if (CT.variadic[L.fty]) {
		/* the variable arguments follow the named ones past MAXARG */
		L.fva = frame_alloc(8, 8);
		if (np > MAXARG)
			mem(O_ADDI, 0, R_VA, R_VA, 8 * (int64_t)(np - MAXARG));
		mem(O_ST, 3, R_VA, R_SP, frame_off(L.fva));
	}
	stmt(A_.a[fn]);
	setlab(L.retlab);
	mem(O_LD, 3, R_LR, R_SP, 0);
	mem(O_ADDI, 0, R_SP, R_SP, frame);
	word(O_JR, 0, 0, R_LR, 0);
	if (L.pass == 1) {
		L.locs[L.fi] = L.floc;
		L.saves[L.fi] = L.fsave;
		if ((8 + 8ull * L.fsave + L.floc + 15) / 16 * 16 > 32752 && !L.big[L.fi]) {
			L.big[L.fi] = 1;
			L.big_new = 1;
		}
	}
	L.fi++;
	L.fname = NULL;
}

/* an object with static storage at the top level: its place and its
 * initialiser */
static void
global(uint32_t n)
{
	uint32_t s = (uint32_t)A_.iv[n];

	if (S_.kind[s] != CS_GLOBAL || (S_.stclass[s] == 'e' && A_.a[n] == 0))
		return;
	L.fname = sym_str(S_.name[s]);		/* what a refusal names */
	static_init(s, S_.ty[s], A_.a[n]);
	L.fname = NULL;
}

/* fn(n) with -k: a refusal is said, the words of n go, the next item is
 * lowered */
static void
guarded(void (*fn)(uint32_t), uint32_t n)
{
	jmp_buf outer;
	uint32_t nw = L.nw, fi = L.fi, cur = L.cur;
	int isfn = A_.kind[n] == CA_FUNC;

	if (!L.keep_going) {
		fn(n);
		return;
	}
	memcpy(outer, L.jb, sizeof outer);
	if (setjmp(L.jb) == 0) {
		fn(n);
	} else {
		enter(cur);
		L.nw = nw;
		if (isfn)
			L.fi = fi + 1;
		L.fname = NULL;
		if (L.pass == 2) {
			L.nrefused++;
			L.nrefused_fn += isfn;
		}
	}
	memcpy(L.jb, outer, sizeof outer);
}

static void
top(uint32_t n, int what)
{
	uint32_t i;

	switch (A_.kind[n]) {
	case CA_BLOCK:
		for (i = 0; i < A_.b[n]; i++)
			top(A_.lst[A_.a[n] + i], what);
		return;
	case CA_FUNC:
		if (!L.live[A_.iv[n]])
			return;
		if (what == 0)
			L.fnlab[A_.iv[n]] = newlab();
		else if (what == 1)
			guarded(function, n);
		else if (what == 3)
			analyse(n);
		return;
	case CA_DECL: case CA_GDECL:
		if (what == 2)
			guarded(global, n);
		return;
	}
}

/* every top-level item of every unit, for what (top()) */
static void
each_top(int what)
{
	uint32_t k, i;

	for (k = 0; k < L.nunit; k++) {
		enter(k);
		for (i = 0; i < A_.d[0]; i++) {
			uint32_t n = A_.lst[L.u->top + i];

			if (!(L.u->tk.fl[A_.t0[n]] & CTF_BUILTIN))
				top(n, what);
		}
	}
}

/* the definition of the name (an interned name): its entry of L.defs, 0 for
 * none; one step, since a program of thousands of names with linkage asks
 * once for each */
static uint32_t
def_find(uint32_t name)
{
	uint32_t j;

	if (L.cdefh == 0)
		return 0;
	for (j = (name * 2654435761u) & (L.cdefh - 1); L.defh[j]; j = (j + 1) & (L.cdefh - 1))
		if (L.defs[L.defh[j]].name == name)
			return L.defh[j];
	return 0;
}

static void
def_add(uint32_t d)
{
	uint32_t j, k;

	if (2 * (L.ndef + 1) > L.cdefh) {
		uint32_t *old = L.defh, cap = L.cdefh;

		L.cdefh = cap ? 2 * cap : 1024;
		L.defh = xcalloc(L.cdefh, sizeof *L.defh);
		for (k = 0; k < cap; k++)
			if (old[k])
				for (j = (L.defs[old[k]].name * 2654435761u) & (L.cdefh - 1); ; j = (j + 1) & (L.cdefh - 1))
					if (!L.defh[j]) {
						L.defh[j] = old[k];
						break;
					}
		free(old);
	}
	for (j = (L.defs[d].name * 2654435761u) & (L.cdefh - 1); L.defh[j]; j = (j + 1) & (L.cdefh - 1))
		;
	L.defh[j] = d;
}

/* the definitions with external linkage of unit k's top-level item n */
static void
find_defs(uint32_t n, struct sbuf *err)
{
	uint32_t i, s, j;
	int is_def;

	switch (A_.kind[n]) {
	case CA_BLOCK:
		for (i = 0; i < A_.b[n]; i++)
			find_defs(A_.lst[A_.a[n] + i], err);
		return;
	case CA_FUNC:
		is_def = 1;
		break;
	case CA_DECL: case CA_GDECL:
		is_def = S_.kind[A_.iv[n]] == CS_GLOBAL &&
		    (S_.stclass[A_.iv[n]] != 'e' || A_.a[n] != 0);
		if (A_.a[n] != 0 && S_.kind[A_.iv[n]] == CS_GLOBAL)
			L.hasinit[A_.iv[n]] = 1;
		break;
	default:
		return;
	}
	s = (uint32_t)A_.iv[n];
	if (!is_def || S_.stclass[s] == 's')
		return;
	if ((j = def_find(S_.name[s])) != 0) {
		if (L.defs[j].unit == L.cur && L.defs[j].sym == s)
			return;		/* int x; ... int x = 1; */
		sb_printf(err, "%s%s: %s is defined here and in %s", err->n ? "\n" : "",
		    L.u->path, sym_str(S_.name[s]), L.units[L.defs[j].unit].u->path);
		return;
	}
	if (L.ndef == L.cdef) {
		L.cdef = newcap(L.cdef, L.ndef + 1);
		L.defs = xrealloc(L.defs, L.cdef * sizeof *L.defs);
	}
	L.defs[L.ndef].name = S_.name[s];
	L.defs[L.ndef].unit = L.cur;
	L.defs[L.ndef++].sym = s;
	def_add(L.ndef - 1);
}

/* ---- the static functions a program reaches ----
 * From every function with linkage, every constructor and every declaration with an initialiser, through the
 * names their tokens hold, the static functions they reach (a name its scope gives to something else counts
 * too: a superset). The others are not lowered, so a name only they use need not be defined: the inline
 * functions of a header that a unit never calls. */
static uint32_t *reach_stack, reach_n, reach_cap;

static void
reach_push(uint32_t n)
{
	if (reach_n == reach_cap) {
		reach_cap = reach_cap ? 2 * reach_cap : 256;
		reach_stack = xrealloc(reach_stack, reach_cap * sizeof *reach_stack);
	}
	reach_stack[reach_n++] = n;
}

/* the names the tokens of node n hold, against map (cap entries: a unit's static function's CA_FUNC node + 1,
 * by its name): each one not reached yet is, and its body is scanned in turn */
static void
reach_scan(uint32_t n, const uint32_t *map, uint32_t cap)
{
	uint32_t t, j;

	for (t = A_.t0[n]; t <= A_.t1[n]; t++) {
		if (L.u->tk.kind[t] != CK_ID)
			continue;
		for (j = (L.u->tk.sym[t] * 2654435761u) & (cap - 1); map[j]; j = (j + 1) & (cap - 1)) {
			uint32_t fn = map[j] - 1, s = (uint32_t)A_.iv[fn];

			if (S_.name[s] == L.u->tk.sym[t]) {
				if (!L.live[s]) {
					L.live[s] = 1;
					reach_push(fn);
				}
				break;
			}
		}
	}
}

/* does declaration n initialise something (a '=' among its tokens)? */
static int
reach_inits(uint32_t n)
{
	uint32_t t;

	for (t = A_.t0[n]; t <= A_.t1[n]; t++)
		if (L.u->tk.kind[t] == CK_PUNCT && strcmp(sym_str(L.u->tk.sym[t]), "=") == 0)
			return 1;
	return 0;
}

/* the roots among top-level item n (a CA_BLOCK's items in turn), and each static function into map */
static void
reach_roots(uint32_t n, uint32_t *map, uint32_t cap, int roots)
{
	uint32_t i, s, j;

	switch (A_.kind[n]) {
	case CA_BLOCK:
		for (i = 0; i < A_.b[n]; i++)
			reach_roots(A_.lst[A_.a[n] + i], map, cap, roots);
		return;
	case CA_FUNC:
		s = (uint32_t)A_.iv[n];
		if (!roots) {
			if (S_.stclass[s] == 's') {
				for (j = (S_.name[s] * 2654435761u) & (cap - 1); map[j]; j = (j + 1) & (cap - 1))
					;
				map[j] = n + 1;
			}
		} else if ((S_.stclass[s] != 's' || S_.ctor[s]) && !L.live[s]) {
			L.live[s] = 1;
			reach_push(n);
		}
		return;
	case CA_DECL: case CA_GDECL:
		if (roots && reach_inits(n))
			reach_push(n);
		return;
	}
}

/* every unit's functions marked reached or not -> how many are not */
static uint32_t
reach_statics(void)
{
	uint32_t k, i, cap, nstatic, ndead = 0, *map;

	for (k = 0; k < L.nunit; k++) {
		enter(k);
		nstatic = 0;
		for (i = 1; i < S_.n; i++)
			nstatic += S_.kind[i] == CS_FUNC;
		for (cap = 16; cap < 2 * nstatic + 2; cap *= 2)
			;
		map = xcalloc(cap, sizeof *map);
		for (i = 0; i < A_.d[0]; i++)
			if (!(L.u->tk.fl[A_.t0[A_.lst[L.u->top + i]]] & CTF_BUILTIN))
				reach_roots(A_.lst[L.u->top + i], map, cap, 0);
		for (i = 0; i < A_.d[0]; i++)
			if (!(L.u->tk.fl[A_.t0[A_.lst[L.u->top + i]]] & CTF_BUILTIN))
				reach_roots(A_.lst[L.u->top + i], map, cap, 1);
		while (reach_n > 0)
			reach_scan(reach_stack[--reach_n], map, cap);
		for (i = 0; i < cap; i++)
			if (map[i] && !L.live[A_.iv[map[i] - 1]])
				ndead++;
		free(map);
	}
	return ndead;
}

static void *
table(uint32_t n, size_t size, int fill)
{
	void *p = xmalloc((n + 1) * size);

	memset(p, fill, (n + 1) * size);
	return p;
}

/* the units as one image at base: 1, or 0 with the reasons in err. The
 * words are the code, then the data as little-endian 64-bit words. A name
 * with external linkage stands for the one definition of it in the units. */
int
cc_lower(struct cf_unit **units, uint32_t nunit, const struct cc_target *tg,
    uint64_t base, struct cc_image *img, struct sbuf *listing, struct sbuf *err,
    int flags)
{
	uint32_t i, k, j, nfn = 0, ndead;

	memset(&L, 0, sizeof L);
	L.tg = tg;
	L.base = base;
	L.lst = listing;
	L.err = err;
	L.note = err;
	L.keep_going = (flags & CC_LOWER_KEEP_GOING) != 0;
	L.host = (flags & CC_LOWER_HOST) != 0;
	L.code_page = (flags & (CC_LOWER_HOST | CC_LOWER_CODE_PAGE)) != 0;
	L.hostoff = NOOFF;
	if (tg->big_endian) {
		sb_printf(L.err, "%s: not lowered: a big-endian target", units[0]->path);
		return 0;
	}
	L.nunit = nunit;
	L.units = xcalloc(nunit, sizeof *L.units);
	L.ndef = L.cdef = 1;			/* entry 0: no definition */
	L.defs = xcalloc(1, sizeof *L.defs);
	for (k = 0; k < nunit; k++) {
		struct cf_unit *u = units[k];
		struct lunit *lu = &L.units[k];

		lu->u = u;
		lu->symoff = table(u->S.n, sizeof *lu->symoff, 0xff);
		lu->fnlab = table(u->S.n, sizeof *lu->fnlab, 0);
		lu->caselab = table(u->A.n, sizeof *lu->caselab, 0);
		lu->stroff = table(u->A.n, sizeof *lu->stroff, 0xff);
		lu->symreg = table(u->S.n, sizeof *lu->symreg, 0);
		lu->hasinit = table(u->S.n, sizeof *lu->hasinit, 0);
		lu->inbss = table(u->S.n, sizeof *lu->inbss, 0);
		lu->sdecl = table(u->S.n, sizeof *lu->sdecl, 0);
		lu->shi = table(u->S.n, sizeof *lu->shi, 0);
		lu->sweight = table(u->S.n, sizeof *lu->sweight, 0);
		lu->npos = table(u->A.n, sizeof *lu->npos, 0);
		lu->def = table(u->S.n, sizeof *lu->def, 0);
		lu->live = table(u->S.n, sizeof *lu->live, 0);
		for (j = 0; j < u->A.d[0]; j++)
			if (u->A.kind[u->A.lst[u->top + j]] == CA_FUNC)
				nfn++;
		enter(k);
		for (j = 0; j < u->A.d[0]; j++) {
			uint32_t n = u->A.lst[u->top + j];

			if (!(u->tk.fl[u->A.t0[n]] & CTF_BUILTIN))
				find_defs(n, L.err);
		}
	}
	if (L.err->n)
		return 0;
	/* each name with external linkage to its definition */
	for (k = 0; k < nunit; k++) {
		struct cf_syms *S = &units[k]->S;

		for (i = 1; i < S->n; i++)
			if ((S->kind[i] == CS_FUNC || S->kind[i] == CS_GLOBAL) &&
			    S->stclass[i] != 's')
				L.units[k].def[i] = def_find(S->name[i]);
	}
	L.locs = xcalloc(nfn + 1, sizeof *L.locs);
	L.saves = xcalloc(nfn + 1, sizeof *L.saves);
	L.big = xcalloc(nfn + 1, 1);
	L.fregs = xcalloc(nfn + 2, sizeof *L.fregs);
	L.kfirst = xcalloc((size_t)(nfn + 1) * (R_OBJ_END - R_OBJ + 1), sizeof *L.kfirst);
	if (setjmp(L.jb))
		return 0;
	tls_layout();
	ctor_order();
	ndead = reach_statics();
	if (flags & CC_LOWER_REGS)
		each_top(3);
	for (L.pass = 1; L.pass <= 2; L.pass++) {
		L.nw = 0;
		L.nlab = 0;
		L.fi = 0;
		each_top(0);
		/* a function another unit defines: that unit's label */
		for (k = 0; k < nunit; k++) {
			struct cf_syms *S = &units[k]->S;

			for (i = 1; i < S->n; i++) {
				uint32_t dk = L.units[k].def[i];

				if (S->kind[i] == CS_FUNC && dk && L.units[k].fnlab[i] == 0)
					L.units[k].fnlab[i] =
					    L.units[L.defs[dk].unit].fnlab[L.defs[dk].sym];
			}
		}
		each_top(1);
		each_top(2);
		if (L.nctor)
			(void)ctors_off();
		ctors_fill();
		if (L.nhost && L.hostoff == NOOFF && !L.big_new)
			host_layout();
		if (L.pass == 1 && L.big_new) {
			/* pass 1 again, the big frames' words long from the start */
			L.big_new = 0;
			L.pass = 0;
			continue;
		}
		if (L.pass == 1) {
			/* with --native and in the link the data starts on the page after the code's last, so
			 * that an ahead-of-time runtime can make the code's pages executable apart from the
			 * data's (tools/cbcaot/runtime.c) */
			L.codewords = L.code_page ? (L.nw + 511) / 512 * 512 : L.nw;
			L.ndata_fixed = L.ndata;
		}
	}
	if (L.ndata != L.ndata_fixed)
		refuse("the data grew in the second pass: %u bytes, %u in the first", L.ndata, L.ndata_fixed);
	if (L.nw > L.codewords)
		refuse("the code grew in the second pass: %u words, past the %u the first left it", L.nw,
		    L.codewords);
	if (L.keep_going) {
		for (i = 0; i < L.nundef; i++)
			sb_printf(L.err, "%sundefined: %s", L.err->n ? "\n" : "",
			    sym_str(L.undef[i]));
		sb_printf(L.err, "%s%u of %u functions lowered, %u names undefined",
		    L.err->n ? "\n" : "", nfn - ndead - L.nrefused_fn, nfn - ndead, L.nundef);
		return L.nrefused == 0 && L.nundef == 0;
	}
	/* the public functions and objects, then the data after the code */
	img->nsym = 0;
	for (k = 0; k < nunit; k++)
		img->nsym += units[k]->S.n;
	img->sym = xcalloc(img->nsym + 2, sizeof *img->sym);
	img->nsym = 0;
	for (k = 0; k < nunit; k++) {
		struct cf_syms *S = &units[k]->S;

		for (i = 1; i < S->n; i++) {
			/* a static function too, local: the host may be given its address (an ahead-of-time
			 * object's way in, tools/cbcaot/runtime.c) and a profile names it; a thread-local
			 * object has no address but its place in each thread's block */
			int local = S->stclass[i] == 's' && S->kind[i] == CS_FUNC && L.units[k].fnlab[i] != 0;

			if ((S->stclass[i] == 's' && !local) || S->tls[i] ||
			    (!local && (L.units[k].def[i] == 0 || L.defs[L.units[k].def[i]].unit != k ||
			    L.defs[L.units[k].def[i]].sym != i)))
				continue;
			img->sym[img->nsym].name = sym_str(S->name[i]);
			img->sym[img->nsym].sig = "";
			img->sym[img->nsym].local = local;
			if (S->kind[i] == CS_FUNC) {
				char sig[2 + 2 + MAXARG];

				enter(k);
				if (fn_sig(ct_unqual(S->ty[i]), sig) == 0)
					img->sym[img->nsym].sig = xstrdup(sig);
				img->sym[img->nsym].addr = base + 8ull *
				    L.lab[L.units[k].fnlab[i]];
				img->sym[img->nsym++].func = 1;
			} else if (L.units[k].symoff[i] != NOOFF) {
				/* an object nothing initialises is in the zeroed bytes after the words (data_addr) */
				img->sym[img->nsym].addr = L.units[k].inbss[i] ? bss_base() + L.units[k].symoff[i] :
				    base + 8ull * L.codewords + L.units[k].symoff[i];
				img->sym[img->nsym++].func = 0;
			}
		}
	}
	if (L.ctoroff) {
		img->sym[img->nsym].name = "__xcc_ctors";
		img->sym[img->nsym].sig = "";
		img->sym[img->nsym++].addr = base + 8ull * L.codewords + L.ctoroff - 1;
	}
	if (L.nhost)
		host_fill();
	/* the code, the data, then the thread-local objects' initial values */
	img->ncode = L.nw;
	img->nword = L.codewords + (L.ndata + 7) / 8 + (L.ntinit + 7) / 8;
	img->word = xcalloc(img->nword + 1, sizeof *img->word);
	memcpy(img->word, L.w, L.nw * sizeof *L.w);
	for (i = 0; i < L.ndata; i++)
		img->word[L.codewords + i / 8] |= (uint64_t)L.data[i] << (8 * (i % 8));
	j = L.codewords + (L.ndata + 7) / 8;
	for (i = 0; i < L.ntinit; i++)
		img->word[j + i / 8] |= (uint64_t)L.tls[i] << (8 * (i % 8));
	img->tls_init = L.ntinit ? base + 8ull * j : 0;
	img->tls_init_size = L.ntinit;
	img->tls_size = (L.ntls + L.tlsalign - 1) / L.tlsalign * L.tlsalign;
	img->tls_align = L.tlsalign;
	img->bss = L.nbss ? bss_base() + L.nbss - (base + 8ull * img->nword) : 0;
	img->hosts = L.nhost ? base + 8ull * L.codewords + L.hostoff : 0;
	img->nhosts = L.nhost;
	img->host_name = xcalloc(L.nhost + 1, sizeof *img->host_name);
	img->host_sig = xcalloc(L.nhost + 1, sizeof *img->host_sig);
	for (i = 0; i < L.nhost; i++) {
		img->host_name[i] = sym_str(L.hostname[i]);
		img->host_sig[i] = L.hostsig[i];
	}
	img->base = base;
	return 1;
}
