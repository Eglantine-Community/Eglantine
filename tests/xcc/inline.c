/* SPDX-License-Identifier: GPL-3.0-or-later */
/* tools/xcc's inlining (lower.c, "inlining"): calls of always_inline functions and of small static inline
 * ones lowered in place, each answer the one a call gives: struct arguments and results, locals and a loop,
 * a parameter assigned or whose address is taken, several returns, a switch, a narrow result, bodies in
 * bodies, a call in a body while the caller's objects are live, a recursion cut, a pointer to an
 * always_inline function, one inside a loop, labels and gotos in bodies in bodies. check(k) is one answer each
 * (driver.c). */
#include <stdint.h>

#define ALWAYS static inline __attribute__((always_inline))

struct u128 {
	uint64_t lo, hi;
};

ALWAYS uint64_t twice(uint64_t v) { return v * 2; }

ALWAYS struct u128
mk(uint64_t hi, uint64_t lo)
{
	struct u128 r;

	r.lo = lo;
	r.hi = hi;
	return r;
}

ALWAYS struct u128
add(struct u128 a, struct u128 b)
{
	struct u128 r;

	r.lo = a.lo + b.lo;
	r.hi = a.hi + b.hi + (r.lo < a.lo);
	return r;
}

static inline int32_t clamp(int32_t v, int32_t lo, int32_t hi) { return v < lo ? lo : v > hi ? hi : v; }

ALWAYS int32_t
sum_to(int32_t n)
{
	int32_t s = 0, i;

	for (i = 1; i <= n; i++)
		s += i;
	return s;
}

ALWAYS int32_t bump(int32_t *p) { return ++*p; }

ALWAYS int32_t
assigns(int32_t x)
{
	x += 5;
	x *= 2;
	return x;
}

ALWAYS int32_t
addr_param(int32_t x)
{
	int32_t *p = &x;

	*p += 1;
	return x;
}

ALWAYS uint64_t nested(uint64_t v) { return twice(twice(v)) + 1; }

/* static inline, not always_inline: its recursion is cut silently */
static inline int32_t fact(int32_t n) { return n <= 1 ? 1 : n * fact(n - 1); }

ALWAYS int32_t
early(int32_t v)
{
	if (v < 0)
		return -1;
	if (v == 0)
		return 0;
	return 1;
}

ALWAYS void store(int32_t *p, int32_t v) { *p = v; }

static __attribute__((noinline)) int32_t never(int32_t v) { return v + 7; }

ALWAYS int32_t calls_out(int32_t v) { return never(v) * 2; }

ALWAYS int32_t
with_switch(int32_t v)
{
	switch (v) {
	case 1:
		return 10;
	case 2:
		return 20;
	default:
		break;
	}
	return 30;
}

ALWAYS int8_t narrow(int32_t v) { return (int8_t)v; }

ALWAYS double half(double x) { return x / 2.0; }

static uint64_t (*volatile twice_ptr)(uint64_t) = twice;

/* static, not declared inline, small: lowered in place too */
static int32_t sq_plus(int32_t v) { return v * v + 1; }

/* a static object in a body in place: one object for every place */
static inline int32_t *
tally(void)
{
	static int32_t n;

	return &n;
}

static int32_t
tally_twice(void)
{
	++*tally();
	++*tally();
	return *tally();
}

/* labels and gotos in a body in place, as generated C writes them: a loop by a goto back, a way out by one
 * forward; labels_twice's labels, of the same names, are other places, and so are those of each body in it */
ALWAYS int32_t
gcd_goto(int32_t a, int32_t b)
{
	int32_t t;

	if (b == 0)
		goto B2;
B4:;
	t = a % b;
	a = b;
	b = t;
	if (b != 0)
		goto B4;
B2:;
	return a;
}

ALWAYS int32_t
labels_twice(int32_t n)
{
	int32_t acc = 0;

B4:;
	acc += gcd_goto(n * 6, 9) + gcd_goto(n, 0);
	if (--n > 0)
		goto B4;
	goto B2;
B2:;
	return acc;
}

/* objects live across a body in place that makes a call */
static int32_t
live_across(int32_t a)
{
	int32_t b = a * 3, c = a + 7, d = a ^ 5;
	int32_t r = calls_out(a);

	return r + b + c + d;
}

static int32_t
in_loop(void)
{
	int32_t i, acc = 0;

	for (i = 0; i < 10; i++)
		acc += clamp(i * 3, 2, 20);
	return acc;
}

/* a static function in place in its own body (INL_SELF deep), its object n
 * live across the call that stays a call: the call keeps the function's own
 * n, not the n of the body in place (each body's n is its own) */
static int32_t
self_twice(int32_t k)
{
	int32_t n = 0;

	if (k == 0)
		return 1;
	n += self_twice(k - 1);
	n += self_twice(k - 1);
	return n;
}

const int ncheck = 22;

uint64_t
check(int k)
{
	struct u128 s;
	int32_t v = 41, w = 0;

	switch (k) {
	case 0: return twice(21);
	case 1:
		s = add(mk(1, ~(uint64_t)0), mk(2, 1));
		return s.hi * 1000 + s.lo;
	case 2: return (uint64_t)(clamp(-5, 0, 10) + clamp(50, 0, 10) * 100 + clamp(7, 0, 10) * 10000);
	case 3: return (uint64_t)sum_to(100);
	case 4:
		bump(&v);
		return (uint64_t)v;
	case 5: return (uint64_t)assigns(3);
	case 6: return (uint64_t)addr_param(9);
	case 7: return nested(5);
	case 8: return (uint64_t)fact(6);
	case 9: return (uint64_t)(int64_t)(early(-3) * 100 + early(0) * 10 + early(9));
	case 10:
		store(&w, 77);
		return (uint64_t)w;
	case 11: return (uint64_t)live_across(4);
	case 12: return (uint64_t)(with_switch(1) + with_switch(2) + with_switch(9));
	case 13: return (uint64_t)(int64_t)narrow(200);
	case 14: return (uint64_t)((twice_ptr == twice) * 100 + twice_ptr(8));
	case 15: return (uint64_t)(half(9.0) * 10);
	case 16: return twice(twice(twice(twice(twice(twice(1))))));
	case 17: return (uint64_t)in_loop();
	case 18: return (uint64_t)(sq_plus(7) + sq_plus(-3));
	case 19: tally_twice(); return (uint64_t)tally_twice();
	case 20: return (uint64_t)(labels_twice(4) * 100 + gcd_goto(84, 36));
	case 21: return (uint64_t)(self_twice(3) * 100 + self_twice(5));
	}
	return 0;
}
