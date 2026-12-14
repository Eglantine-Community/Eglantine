/* SPDX-License-Identifier: GPL-3.0-or-later */
/*
 * cpu.c: -march, -mtune and -mcpu (README.md, "The CPU of the link").
 *
 * The x86 features and the levels are data: a feature has its name (the x86
 * forms' :cpuid keyword, as cmake/hostcpu.c prints it), the CPUID bit that
 * gives it ([SDM] Vol. 2A, CPUID), the state of the OS it needs, and the
 * macros GCC defines for it; a level has its features and its own macros, as
 * cmake/buildmodel.cmake (the psABI's levels, [X86PSABI]) and
 * src/isa/x86/files.cmake (the IA-32 names of cmake/i386host.cmake) name
 * them. The macros are those GCC 16.2.1 defines for each name ([GCC16]).
 * -march=native reads CPUID, and its core comes from the family and the
 * model as GCC's cpuinfo.h names them ([GCC15-CPUINFO]), for the cores that
 * a cost model exists for (cmake/costauto.cmake); another CPU is the highest
 * level that its features meet.
 *
 * A core name is the tree's cost models' (#1895): cpumodel.h, which
 * cpumodel.cmake writes from src/isa/x86/cost, src/isa/a64/cost.lisp,
 * src/core/cost/generic.lisp and cmake/costauto.cmake, so that no model is
 * defined twice. -march=CORE takes the features of the model named for that
 * core; -mtune and -mcpu name the model their choices are priced by.
 */
#include <string.h>

#include "cc.h"
#include "cpumodel.h"

#define NMODEL (sizeof cc_models / sizeof cc_models[0])
#define NGCC (sizeof cc_gccnames / sizeof cc_gccnames[0])

/* the register of a CPUID leaf; the state of the OS a feature needs: XCR0
 * [2:1] for the VEX forms, and XCR0 [7:5] too for the EVEX ones ([SDM],
 * as cmake/hostcpu.c says) */
enum { EAX, EBX, ECX, EDX };
enum { ST_NONE, ST_YMM, ST_ZMM };

static const struct cc_feat {
	const char *name;
	uint32_t leaf;
	uint8_t sub, reg, bit, state;
	const char *macros;	/* GCC's, a space between two */
} feats[] = {
	{"mmx", 1, 0, EDX, 23, ST_NONE, "__MMX__"},
	{"fxsr", 1, 0, EDX, 24, ST_NONE, "__FXSR__"},
	{"sse", 1, 0, EDX, 25, ST_NONE, "__SSE__"},
	{"sse2", 1, 0, EDX, 26, ST_NONE, "__SSE2__"},
	{"sse3", 1, 0, ECX, 0, ST_NONE, "__SSE3__"},
	{"pclmulqdq", 1, 0, ECX, 1, ST_NONE, "__PCLMUL__"},
	{"ssse3", 1, 0, ECX, 9, ST_NONE, "__SSSE3__"},
	{"fma", 1, 0, ECX, 12, ST_YMM, "__FMA__"},
	{"sse4-1", 1, 0, ECX, 19, ST_NONE, "__SSE4_1__"},
	{"sse4-2", 1, 0, ECX, 20, ST_NONE, "__SSE4_2__ __CRC32__"},
	{"movbe", 1, 0, ECX, 22, ST_NONE, "__MOVBE__"},
	{"popcnt", 1, 0, ECX, 23, ST_NONE, "__POPCNT__"},
	{"aes", 1, 0, ECX, 25, ST_NONE, "__AES__"},
	{"xsave", 1, 0, ECX, 26, ST_NONE, "__XSAVE__"},
	{"avx", 1, 0, ECX, 28, ST_YMM, "__AVX__"},
	{"f16c", 1, 0, ECX, 29, ST_YMM, "__F16C__"},
	{"rdrand", 1, 0, ECX, 30, ST_NONE, "__RDRND__"},
	{"bmi1", 7, 0, EBX, 3, ST_NONE, "__BMI__"},
	{"avx2", 7, 0, EBX, 5, ST_YMM, "__AVX2__"},
	{"bmi2", 7, 0, EBX, 8, ST_NONE, "__BMI2__"},
	{"avx512f", 7, 0, EBX, 16, ST_ZMM, "__AVX512F__"},
	{"avx512dq", 7, 0, EBX, 17, ST_ZMM, "__AVX512DQ__"},
	{"rdseed", 7, 0, EBX, 18, ST_NONE, "__RDSEED__"},
	{"adx", 7, 0, EBX, 19, ST_NONE, "__ADX__"},
	{"clwb", 7, 0, EBX, 24, ST_NONE, "__CLWB__"},
	{"avx512cd", 7, 0, EBX, 28, ST_ZMM, "__AVX512CD__"},
	{"sha", 7, 0, EBX, 29, ST_NONE, "__SHA__"},
	{"avx512bw", 7, 0, EBX, 30, ST_ZMM, "__AVX512BW__"},
	{"avx512vl", 7, 0, EBX, 31, ST_ZMM, "__AVX512VL__"},
	{"avx512vbmi", 7, 0, ECX, 1, ST_ZMM, "__AVX512VBMI__"},
	{"avx512vbmi2", 7, 0, ECX, 6, ST_ZMM, "__AVX512VBMI2__"},
	{"gfni", 7, 0, ECX, 8, ST_NONE, "__GFNI__"},
	{"vaes", 7, 0, ECX, 9, ST_YMM, "__VAES__"},
	{"vpclmulqdq", 7, 0, ECX, 10, ST_YMM, "__VPCLMULQDQ__"},
	/* the rest of cmake/hostcpu.c's, so that xcc --host-cpu says what it says; GCC 16 has no macro for hle */
	{"hle", 7, 0, EBX, 4, ST_NONE, ""},
	{"rtm", 7, 0, EBX, 11, ST_NONE, "__RTM__"},
	{"rdpid", 7, 0, ECX, 22, ST_NONE, "__RDPID__"},
	{"cldemote", 7, 0, ECX, 25, ST_NONE, "__CLDEMOTE__"},
	{"movdiri", 7, 0, ECX, 27, ST_NONE, "__MOVDIRI__"},
	{"serialize", 7, 0, EDX, 14, ST_NONE, "__SERIALIZE__"},
	{"avx-vnni", 7, 1, EAX, 4, ST_YMM, "__AVXVNNI__"},
	{"avx-ifma", 7, 1, EAX, 23, ST_YMM, "__AVXIFMA__"},
	{"avx-vnni-int8", 7, 1, EDX, 4, ST_YMM, "__AVXVNNIINT8__"},
	{"avx-vnni-int16", 7, 1, EDX, 10, ST_YMM, "__AVXVNNIINT16__"},
	{"avx512bitalg", 7, 0, ECX, 12, ST_ZMM, "__AVX512BITALG__"},
	{"avx512vpopcntdq", 7, 0, ECX, 14, ST_ZMM, "__AVX512VPOPCNTDQ__"},
	{"sahf", 0x80000001u, 0, ECX, 0, ST_NONE, "__LAHF_SAHF__"},
	{"lzcnt", 0x80000001u, 0, ECX, 5, ST_NONE, "__LZCNT__"},
	{"prefetchw", 0x80000001u, 0, ECX, 8, ST_NONE, "__PRFCHW__"},
	{"3dnow-a", 0x80000001u, 0, EDX, 30, ST_NONE, "__3dNOW_A__"},
	{"3dnow", 0x80000001u, 0, EDX, 31, ST_NONE, "__3dNOW__"},
};
#define NFEAT (sizeof feats / sizeof feats[0])

/* the names -march takes. lm: the level has long mode (x86-64), so a target
 * of 64 bits takes it; one without is refused there, as GCC refuses it */
#define V1 "mmx fxsr sse sse2"
#define V2 V1 " sse3 ssse3 sse4-1 sse4-2 popcnt sahf"
#define V3 V2 " avx avx2 bmi1 bmi2 f16c fma lzcnt movbe xsave"
#define V4 V3 " avx512f avx512bw avx512cd avx512dq avx512vl"
#define I586 "__i586 __i586__ __pentium __pentium__"
#define I686 "__i686 __i686__ __pentiumpro __pentiumpro__"
static const struct cc_level {
	const char *name;
	uint8_t lm;
	const char *feats, *macros;
} levels[] = {
	{"x86-64", 1, V1, "__k8 __k8__"},
	{"x86-64-v2", 1, V2, "__k8 __k8__"},
	{"x86-64-v3", 1, V3, "__k8 __k8__"},
	{"x86-64-v4", 1, V4, "__k8 __k8__"},
	{"i386", 0, "", ""},
	{"i486", 0, "", "__i486 __i486__"},
	{"pentium", 0, "", I586},
	{"pentium-mmx", 0, "mmx", I586 " __pentium_mmx__"},
	{"pentiumpro", 0, "", I686},
	{"pentium2", 0, "mmx fxsr", I686},
	{"pentium3", 0, "mmx fxsr sse", I686},
	{"k8-sse3", 1, "mmx fxsr sse sse2 sse3 3dnow 3dnow-a", "__k8 __k8__"},
};
#define NLEVEL (sizeof levels / sizeof levels[0])

/* the cores of -march=native that a cost model exists for (cmake/costauto.cmake), by the vendor, the family
 * and a range of models, from GCC's cpuinfo.h ([GCC15-CPUINFO]); need: a feature the core has where the model
 * alone does not say, NULL for none. The first that matches */
static const struct cc_core {
	const char *vendor;
	uint32_t family, lo, hi;
	const char *need, *name;
} cores[] = {
	{"AuthenticAMD", 0x17, 0x00, 0x1f, NULL, "znver1"},
	{"AuthenticAMD", 0x17, 0x20, 0x2f, "clwb", "znver2"},
	{"AuthenticAMD", 0x17, 0x20, 0x2f, NULL, "znver1"},
	{"AuthenticAMD", 0x17, 0x30, 0xff, NULL, "znver2"},
	{"AuthenticAMD", 0x19, 0x00, 0x0f, NULL, "znver3"},
	{"AuthenticAMD", 0x19, 0x10, 0x1f, NULL, "znver4"},
	{"AuthenticAMD", 0x19, 0x60, 0xaf, NULL, "znver4"},
	{"AuthenticAMD", 0x19, 0x00, 0xff, "avx512f", "znver4"},
	{"AuthenticAMD", 0x19, 0x00, 0xff, "vaes", "znver3"},
	{"AuthenticAMD", 0x1a, 0x00, 0x77, NULL, "znver5"},
	{"GenuineIntel", 6, 0x4e, 0x4e, NULL, "skylake"},
	{"GenuineIntel", 6, 0x5e, 0x5e, NULL, "skylake"},
	{"GenuineIntel", 6, 0x8e, 0x8e, NULL, "skylake"},
	{"GenuineIntel", 6, 0x9e, 0x9e, NULL, "skylake"},
	{"GenuineIntel", 6, 0xa5, 0xa6, NULL, "skylake"},
	{"GenuineIntel", 6, 0x55, 0x55, NULL, "skylake-avx512"},
	{"GenuineIntel", 6, 0x97, 0x97, NULL, "alderlake"},
	{"GenuineIntel", 6, 0x9a, 0x9a, NULL, "alderlake"},
	{"GenuineIntel", 6, 0xaa, 0xaa, NULL, "alderlake"},
	{"GenuineIntel", 6, 0xac, 0xac, NULL, "alderlake"},
	{"GenuineIntel", 6, 0xb7, 0xb7, NULL, "alderlake"},
	{"GenuineIntel", 6, 0xba, 0xba, NULL, "alderlake"},
	{"GenuineIntel", 6, 0xbe, 0xbf, NULL, "alderlake"},
	{"GenuineIntel", 6, 0x8f, 0x8f, NULL, "sapphirerapids"},
	{"GenuineIntel", 6, 0xcf, 0xcf, NULL, "sapphirerapids"},
};
#define NCORE (sizeof cores / sizeof cores[0])

static int
feat_index(const char *name, size_t n)
{
	size_t k;

	for (k = 0; k < NFEAT; k++)
		if (strlen(feats[k].name) == n && strncmp(feats[k].name, name, n) == 0)
			return (int)k;
	return -1;
}

static uint64_t
feat_set(const char *list)
{
	uint64_t m = 0;
	const char *s = list, *e;
	int k;

	while (*s) {
		while (*s == ' ')
			s++;
		for (e = s; *e && *e != ' '; e++)
			;
		if (e > s && (k = feat_index(s, (size_t)(e - s))) >= 0)
			m |= 1ull << k;
		s = e;
	}
	return m;
}

/* the cost model of ISA (x86, a64) that NAME names: the model itself, the
 * core it is named for, or a GCC core name of cmake/costauto.cmake's table;
 * generic for any ISA. NULL for none */
static const struct cc_model *
model_find(const char *name, const char *isa)
{
	size_t k;

	for (k = 0; k < NMODEL; k++) {
		const struct cc_model *m = &cc_models[k];

		if ((strcmp(m->isa, isa) == 0 || strcmp(m->isa, "generic") == 0) &&
		    (strcmp(m->name, name) == 0 || (m->alias && strcmp(m->alias, name) == 0)))
			return m;
	}
	if (strcmp(isa, "x86") == 0)
		for (k = 0; k < NGCC; k++)
			if (strcmp(cc_gccnames[k].name, name) == 0)
				return model_find(cc_gccnames[k].model, isa);
	return NULL;
}

/* the cost models of ISA and the core names they are named for, a ", " between two, into B; with TUNE
 * (-mtune's, not -march's) generic first and cmake/costauto.cmake's other core names last */
static void
model_names(struct sbuf *b, const char *isa, int tune)
{
	size_t k;

	if (tune)
		sb_puts(b, "generic");
	for (k = 0; k < NMODEL; k++)
		if (strcmp(cc_models[k].isa, isa) == 0) {
			sb_printf(b, "%s%s", sb_str(b)[0] ? ", " : "", cc_models[k].name);
			if (cc_models[k].alias && strcmp(cc_models[k].alias, cc_models[k].name) != 0)
				sb_printf(b, " (%s)", cc_models[k].alias);
		}
	if (tune && strcmp(isa, "x86") == 0)
		for (k = 0; k < NGCC; k++) {
			const struct cc_model *m = model_find(cc_gccnames[k].model, isa);

			/* a name the models above do not already give */
			if (strcmp(m->name, cc_gccnames[k].name) != 0 &&
			    (m->alias == NULL || strcmp(m->alias, cc_gccnames[k].name) != 0))
				sb_printf(b, ", %s", cc_gccnames[k].name);
		}
}

/* the ISA of the cost models of a target: x86, a64, or NULL for none */
const char *
cc_model_isa(const struct cc_target *tg)
{
	if (tg->x86)
		return "x86";
	if (strncmp(tg->name, "aarch64", 7) == 0)
		return "a64";
	return NULL;
}

/* ---- CPUID: only where the compiler that built xcc has it ---- */
#if (defined(__x86_64__) || defined(__i386__)) && defined(__GNUC__)
#include <cpuid.h>
#define CC_HAS_CPUID 1

static void
cpuid(uint32_t leaf, uint32_t sub, uint32_t r[4])
{
	unsigned a = 0, b = 0, c = 0, d = 0;

	__cpuid_count(leaf, sub, a, b, c, d);
	r[0] = a, r[1] = b, r[2] = c, r[3] = d;
}

static uint64_t
xgetbv0(void)
{
	uint32_t lo, hi;

	__asm__ volatile(".byte 0x0f, 0x01, 0xd0" : "=a"(lo), "=d"(hi) : "c"(0));
	return ((uint64_t)hi << 32) | lo;
}

static int
probe(struct cc_cpu *c)
{
	uint32_t r[4], max, maxx, l1[4];
	uint64_t x = 0;
	size_t k;
	int ymm, zmm;

	cpuid(0, 0, r);
	max = r[0];
	memcpy(c->vendor, &r[1], 4);
	memcpy(c->vendor + 4, &r[3], 4);
	memcpy(c->vendor + 8, &r[2], 4);
	c->vendor[12] = 0;
	cpuid(1, 0, l1);
	cpuid(0x80000000u, 0, r);
	maxx = r[0];
	/* the family and the model with their extended fields ([SDM] Vol. 2A, CPUID, Figure 3-6) */
	c->family = (l1[0] >> 8) & 15;
	c->model = (l1[0] >> 4) & 15;
	if (c->family == 15)
		c->family += (l1[0] >> 20) & 255;
	if (c->family == 6 || c->family >= 15)
		c->model |= ((l1[0] >> 16) & 15) << 4;
	if ((l1[2] >> 27) & 1)
		x = xgetbv0();
	ymm = (x & 6) == 6;
	zmm = ymm && (x & 0xE0) == 0xE0;
	c->feat = 0;
	for (k = 0; k < NFEAT; k++) {
		const struct cc_feat *f = &feats[k];

		if (f->leaf >= 0x80000000u ? f->leaf > maxx : f->leaf > max)
			continue;
		cpuid(f->leaf, f->sub, r);
		if (!((r[f->reg] >> f->bit) & 1))
			continue;
		if ((f->state == ST_YMM && !ymm) || (f->state == ST_ZMM && !zmm))
			continue;
		c->feat |= 1ull << k;
	}
	return 1;
}
#else
#define CC_HAS_CPUID 0
static int
probe(struct cc_cpu *c)
{
	(void)c;
	return 0;
}
#endif

/* the highest x86-64 level whose features the set holds, else the highest IA-32 name's; -1 for none */
static int
level_met(uint64_t feat)
{
	int k, lm = -1, ia = -1;

	for (k = 0; k < (int)NLEVEL; k++) {
		if ((feat_set(levels[k].feats) & ~feat) != 0 || strcmp(levels[k].name, "k8-sse3") == 0)
			continue;
		if (strncmp(levels[k].name, "x86-64", 6) == 0)
			lm = k;
		else
			ia = k;
	}
	return lm >= 0 ? lm : ia;
}

/* the core of a probed CPU, NULL for none in the table */
static const char *
core_of(const struct cc_cpu *c)
{
	size_t k;

	for (k = 0; k < NCORE; k++) {
		const struct cc_core *e = &cores[k];
		int need = e->need ? feat_index(e->need, strlen(e->need)) : -1;

		if (strcmp(e->vendor, c->vendor) == 0 && e->family == c->family && c->model >= e->lo &&
		    c->model <= e->hi && (need < 0 || (c->feat >> need) & 1))
			return e->name;
	}
	return NULL;
}

int
cc_cpu_resolve(struct cc_cpu *c, const char *march, const struct cc_target *tg, struct sbuf *err)
{
	size_t k;

	memset(c, 0, sizeof *c);
	if (tg->x86 == 0) {
		sb_printf(err, "-march=%s: xcc knows the CPUs of the x86 targets only, and the target is %s", march,
		    tg->name);
		return 0;
	}
	if (strcmp(march, "native") == 0) {
		if (!CC_HAS_CPUID || !probe(c)) {
			sb_printf(err, "-march=native: this xcc cannot read CPUID (the C compiler that built it has no "
			    "<cpuid.h>): name a level (x86-64, x86-64-v2 to v4, or an IA-32 name)");
			return 0;
		}
		c->native = 1;
		c->core = core_of(c);
		c->level = level_met(c->feat);
		c->name = c->core ? c->core : c->level >= 0 ? levels[c->level].name : "i386";
		return 1;
	}
	for (k = 0; k < NLEVEL; k++)
		if (strcmp(levels[k].name, march) == 0) {
			if (tg->x86 == 64 && !levels[k].lm) {
				sb_printf(err, "-march=%s: that CPU has no long mode, and the target %s is of 64 bits "
				    "(-m32 chooses i386-sysv)", march, tg->name);
				return 0;
			}
			c->level = (int)k;
			c->name = levels[k].name;
			/* LAHF and SAHF are always there out of long mode; CPUID says so for long mode only ([SDM] Vol. 2A, LAHF) */
			c->feat = feat_set(levels[k].feats) | (tg->x86 == 32 ? feat_set("sahf") : 0);
			return 1;
		}
	/* a core: the features its cost model lists, over the x86-64 baseline. Only a model named for the
	 * core gives them: another core's model (alderlake's is goldencove's) may list a feature it lacks */
	{
		const struct cc_model *m = model_find(march, "x86");
		const char *s, *e;

		if (m && (strcmp(m->name, march) == 0 || (m->alias && strcmp(m->alias, march) == 0)) &&
		    strcmp(m->isa, "x86") == 0) {
			if (tg->x86 == 32) {
				sb_printf(err, "-march=%s: a core of long mode, and the target %s is of 32 bits", march,
				    tg->name);
				return 0;
			}
			c->feat = feat_set(V1);
			for (s = m->feats; *s; s = e) {
				int f;

				while (*s == ' ')
					s++;
				for (e = s; *e && *e != ' '; e++)
					;
				if (e == s)
					break;
				if ((f = feat_index(s, (size_t)(e - s))) < 0) {
					sb_printf(err, "-march=%s: its cost model %s lists the feature %.*s, which xcc's table "
					    "(tools/xcc/cpu.c) does not have", march, m->name, (int)(e - s), s);
					return 0;
				}
				c->feat |= 1ull << f;
			}
			c->name = march;
			c->core = march;
			c->level = level_met(c->feat);
			return 1;
		}
		if (m) {
			struct sbuf names = {0};

			model_names(&names, "x86", 0);
			sb_printf(err, "-march=%s: its cost model is %s (cmake/costauto.cmake), which does not give this "
			    "core's features: give -march a level or the core of a model (%s), and -mtune=%s", march,
			    m->name, sb_str(&names), march);
			return 0;
		}
	}
	{
		struct sbuf names = {0};

		model_names(&names, "x86", 0);
		sb_printf(err, "-march=%s: xcc does not know this CPU. It takes native, x86-64, x86-64-v2, x86-64-v3, "
		    "x86-64-v4, i386, i486, pentium, pentium-mmx, pentiumpro, pentium2, pentium3, k8-sse3 and the "
		    "cores of the cost models (src/isa/x86/cost): %s", march, sb_str(&names));
	}
	return 0;
}

/* the cost model of -mtune=NAME for the ISA's target (NULL: none given) and the CPU: the model of the
 * core, native's, or generic-cpu; NULL for a name xcc does not know, and ERR says which it knows */
const char *
cc_tune_model(const char *mtune, const struct cc_cpu *c, const char *isa, struct sbuf *err)
{
	const struct cc_model *m;
	const char *core = cc_tune_resolve(mtune, c);
	size_t k;

	/* a level is no core, as GCC's -mtune says ([GCC16]) */
	if (isa && (strncmp(core, "x86-64", 6) != 0 || mtune == NULL) && (m = model_find(core, isa)) != NULL)
		return m->name;
	if (mtune == NULL || strcmp(mtune, "native") == 0)
		return "generic-cpu";
	if (isa && strcmp(isa, "x86") == 0)
		for (k = 0; k < NLEVEL; k++)
			if (strcmp(levels[k].name, mtune) == 0 && strncmp(mtune, "x86-64", 6) != 0)
				return "generic-cpu";
	if (err) {
		struct sbuf names = {0};

		if (isa == NULL) {
			sb_printf(err, "-mtune=%s: xcc knows the cost models of the x86 and AArch64 targets only", mtune);
			return NULL;
		}
		model_names(&names, isa, 1);
		sb_printf(err, "-mtune=%s: no cost model's core of that name. xcc takes native, %s%s", mtune,
		    sb_str(&names), strcmp(isa, "x86") == 0 ? " and an IA-32 name" : "");
	}
	return NULL;
}

const char *
cc_tune_resolve(const char *mtune, const struct cc_cpu *c)
{
	if (mtune == NULL)
		return c->core ? c->core : "generic"; /* -march=CORE tunes for it, as GCC's ([GCC16]) */
	if (strcmp(mtune, "native") == 0) {
		struct cc_cpu p;

		memset(&p, 0, sizeof p);
		if (c->native)
			return c->core ? c->core : "generic";
		if (CC_HAS_CPUID && probe(&p) && core_of(&p))
			return core_of(&p);
		return "generic";
	}
	return mtune;
}

/* a macro of a name: "__NAME" and "__NAME__", '-' as '_', as GCC writes them for a core */
static void
core_macros(struct sbuf *b, const char *name)
{
	const char *s;
	int k;

	for (k = 0; k < 2; k++) {
		sb_puts(b, "#define __");
		for (s = name; *s; s++)
			sb_putc(b, *s == '-' ? '_' : *s);
		sb_puts(b, k ? "__ 1\n" : " 1\n");
	}
}

static void
macro_list(struct sbuf *b, const char *list)
{
	const char *s = list, *e;

	while (*s) {
		while (*s == ' ')
			s++;
		for (e = s; *e && *e != ' '; e++)
			;
		if (e > s)
			sb_printf(b, "#define %.*s 1\n", (int)(e - s), s);
		s = e;
	}
}

void
cc_cpu_defines(struct sbuf *b, const struct cc_cpu *c, const struct cc_target *tg)
{
	size_t k;

	if (c->core) {
		core_macros(b, c->core);
	} else if (c->level >= 0) {
		macro_list(b, levels[c->level].macros);
	}
	for (k = 0; k < NFEAT; k++)
		if ((c->feat >> k) & 1)
			macro_list(b, feats[k].macros);
	/* the floating operations of a 64-bit target are SSE's (the psABI); IA-32's are the x87's ([GCC16]) */
	if (tg->x86 == 64) {
		if (c->feat & feat_set("sse"))
			sb_puts(b, "#define __SSE_MATH__ 1\n");
		if (c->feat & feat_set("sse2"))
			sb_puts(b, "#define __SSE2_MATH__ 1\n");
	}
}

void
cc_cpu_features(struct sbuf *b, const struct cc_cpu *c)
{
	size_t k;
	int first = 1;

	for (k = 0; k < NFEAT; k++)
		if ((c->feat >> k) & 1) {
			sb_printf(b, "%s%s", first ? "" : ",", feats[k].name);
			first = 0;
		}
}

/* xcc --host-cpu: this CPU as cmake/hostcpu.c writes it, for cmake/hostcpu.cmake where the C compiler is xcc
 * (a program of xcc cannot read CPUID yet, Q1): "vendor V", "family F", "model M", then "feature NAME" for each
 * feature it has and its OS saves. 0 where this xcc cannot read CPUID */
int
cc_cpu_host(struct sbuf *b)
{
	struct cc_cpu c;
	size_t k;

	memset(&c, 0, sizeof c);
	if (!CC_HAS_CPUID || !probe(&c))
		return 0;
	sb_printf(b, "vendor %s\nfamily %u\nmodel %u\n", c.vendor, (unsigned)c.family, (unsigned)c.model);
	for (k = 0; k < NFEAT; k++) {
		/* the features hostcpu.c does not write */
		static const char *const not_there[] = {"mmx", "fxsr", "sahf", "3dnow", "3dnow-a", "vpclmulqdq", NULL};
		size_t j;

		for (j = 0; not_there[j] && strcmp(not_there[j], feats[k].name) != 0; j++)
			;
		if (((c.feat >> k) & 1) && not_there[j] == NULL)
			sb_printf(b, "feature %s\n", feats[k].name);
	}
	return 1;
}
