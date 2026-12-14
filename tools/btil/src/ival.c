/* Fixed-width (1024-bit) two's complement integers for transpile-time
 * arithmetic: exact for every value the description handles, which includes
 * all (unsigned-byte 512) vector values (a zmm's, its masks) and their
 * products by small factors.
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#include "lisp.h"

#include <math.h>
#include <string.h>

#define W IV_WORDS
#define TOP(a) ((a).w[W - 1] >> 63)

/* a word's leading zeros (not 0) and set bits: the compiler's instruction where it has one */
#if defined(__GNUC__)
#define CLZ64(x) __builtin_clzll(x)
#define POPCOUNT64(x) __builtin_popcountll(x)
#else
static int CLZ64(uint64_t x)
{
	int n = 0;
	while (!(x >> 63)) {
		x <<= 1;
		n++;
	}
	return n;
}
static int POPCOUNT64(uint64_t x)
{
	int n = 0;
	for (; x; x &= x - 1)
		n++;
	return n;
}
#endif

iv iv_from_i64(int64_t v)
{
	iv r;
	int i;
	r.w[0] = (uint64_t)v;
	for (i = 1; i < W; i++)
		r.w[i] = v < 0 ? ~(uint64_t)0 : 0;
	return r;
}

iv iv_from_u64(uint64_t v)
{
	iv r;
	memset(&r, 0, sizeof r);
	r.w[0] = v;
	return r;
}

int iv_negp(iv a) { return (int)TOP(a); }

int iv_sign(iv a)
{
	int i;
	if (TOP(a))
		return -1;
	for (i = 0; i < W; i++)
		if (a.w[i])
			return 1;
	return 0;
}

int iv_cmp(iv a, iv b)
{
	int i;
	if (TOP(a) != TOP(b))
		return TOP(a) ? -1 : 1;
	for (i = W - 1; i >= 0; i--)
		if (a.w[i] != b.w[i])
			return a.w[i] < b.w[i] ? -1 : 1;
	return 0;
}

int iv_eq(iv a, iv b) { return memcmp(&a, &b, sizeof a) == 0; }

int iv_fits_i64(iv a)
{
	int i;
	uint64_t ext = (a.w[0] >> 63) ? ~(uint64_t)0 : 0;
	for (i = 1; i < W; i++)
		if (a.w[i] != ext)
			return 0;
	return 1;
}

int iv_fits_u64(iv a)
{
	int i;
	for (i = 1; i < W; i++)
		if (a.w[i])
			return 0;
	return 1;
}

int64_t iv_to_i64(iv a) { return (int64_t)a.w[0]; }
uint64_t iv_lo(iv a) { return a.w[0]; }

static iv uadd(iv a, iv b)
{
	iv r;
	uint64_t c = 0;
	int i;
	for (i = 0; i < W; i++) {
		uint64_t s = a.w[i] + c;
		uint64_t c1 = s < c;
		r.w[i] = s + b.w[i];
		c = c1 + (r.w[i] < s);
	}
	return r;
}

iv iv_not(iv a)
{
	int i;
	for (i = 0; i < W; i++)
		a.w[i] = ~a.w[i];
	return a;
}

static int is_min(iv a)
{
	int i;
	if (a.w[W - 1] != (uint64_t)1 << 63)
		return 0;
	for (i = 0; i < W - 1; i++)
		if (a.w[i])
			return 0;
	return 1;
}

iv iv_neg(iv a, int *ovf)
{
	if (is_min(a))
		*ovf = 1;
	return uadd(iv_not(a), iv_from_u64(1));
}

iv iv_add(iv a, iv b, int *ovf)
{
	iv r = uadd(a, b);
	if (TOP(a) == TOP(b) && TOP(r) != TOP(a))
		*ovf = 1;
	return r;
}

iv iv_sub(iv a, iv b, int *ovf)
{
	iv r = uadd(uadd(a, iv_not(b)), iv_from_u64(1));
	if (TOP(a) != TOP(b) && TOP(r) != TOP(a))
		*ovf = 1;
	return r;
}

static iv uabs(iv a)
{
	int o = 0;
	return TOP(a) ? iv_neg(a, &o) : a;
}

/* 64x64 -> 128 */
static void mul64(uint64_t a, uint64_t b, uint64_t *lo, uint64_t *hi)
{
	uint64_t a0 = a & 0xffffffffu, a1 = a >> 32;
	uint64_t b0 = b & 0xffffffffu, b1 = b >> 32;
	uint64_t p00 = a0 * b0, p01 = a0 * b1, p10 = a1 * b0, p11 = a1 * b1;
	uint64_t mid = (p00 >> 32) + (p01 & 0xffffffffu) + (p10 & 0xffffffffu);
	*lo = (p00 & 0xffffffffu) | (mid << 32);
	*hi = p11 + (p01 >> 32) + (p10 >> 32) + (mid >> 32);
}

iv iv_mul(iv a, iv b, int *ovf)
{
	int neg = TOP(a) != TOP(b), i, j, o = 0;
	iv x = uabs(a), y = uabs(b), r;
	uint64_t prod[2 * W];
	memset(prod, 0, sizeof prod);
	for (i = 0; i < W; i++) {
		uint64_t carry = 0;
		for (j = 0; j < W; j++) {
			uint64_t lo, hi, t;
			mul64(x.w[i], y.w[j], &lo, &hi);
			t = prod[i + j] + lo;
			hi += t < lo;
			t += carry;
			hi += t < carry;
			prod[i + j] = t;
			carry = hi;
		}
		prod[i + W] += carry;
	}
	for (i = W; i < 2 * W; i++)
		if (prod[i])
			*ovf = 1;
	memcpy(r.w, prod, sizeof r.w);
	if (TOP(r) && !(neg && is_min(r)))
		*ovf = 1;
	return neg ? iv_neg(r, &o) : r;
}

static int ucmp(iv a, iv b)
{
	int i;
	for (i = W - 1; i >= 0; i--)
		if (a.w[i] != b.w[i])
			return a.w[i] < b.w[i] ? -1 : 1;
	return 0;
}

static iv ushl1(iv a, int bit)
{
	int i;
	for (i = W - 1; i > 0; i--)
		a.w[i] = (a.w[i] << 1) | (a.w[i - 1] >> 63);
	a.w[0] = (a.w[0] << 1) | (uint64_t)bit;
	return a;
}

static void udivmod(iv n, iv d, iv *q, iv *r)
{
	int i, top = W - 1, small = 1;
	memset(q, 0, sizeof *q);
	memset(r, 0, sizeof *r);
	while (top > 0 && !n.w[top])
		top--;
	for (i = 1; i < W; i++)
		if (d.w[i])
			small = 0;
	/* a dividend and a divisor of one word each by the machine's division (most of what a build divides), and
	 * the bits above the dividend's highest word not shifted in one at a time: they are zeros */
	if (top == 0 && small) {
		q->w[0] = n.w[0] / d.w[0];
		r->w[0] = n.w[0] % d.w[0];
		return;
	}
	for (i = 64 * top + 63; i >= 0; i--) {
		*r = ushl1(*r, (int)((n.w[i / 64] >> (i % 64)) & 1));
		*q = ushl1(*q, 0);
		if (ucmp(*r, d) >= 0) {
			*r = uadd(*r, uadd(iv_not(d), iv_from_u64(1)));
			q->w[0] |= 1;
		}
	}
}

iv iv_div(iv a, iv b, int floor, iv *rem, int *ovf)
{
	iv q, r, qs, rs;
	int o = 0;
	int nq = TOP(a) != TOP(b);
	if (iv_sign(b) == 0) {
		*ovf = 1;
		return iv_from_i64(0);
	}
	udivmod(uabs(a), uabs(b), &q, &r);
	if (TOP(q) && !(nq && is_min(q)))
		*ovf = 1;
	qs = nq ? iv_neg(q, &o) : q;
	rs = TOP(a) ? iv_neg(r, &o) : r;
	if (floor && iv_sign(rs) != 0 && TOP(rs) != TOP(b)) {
		qs = iv_sub(qs, iv_from_i64(1), ovf);
		rs = iv_add(rs, b, ovf);
	}
	if (rem)
		*rem = rs;
	return qs;
}

iv iv_and(iv a, iv b)
{
	int i;
	for (i = 0; i < W; i++)
		a.w[i] &= b.w[i];
	return a;
}

iv iv_or(iv a, iv b)
{
	int i;
	for (i = 0; i < W; i++)
		a.w[i] |= b.w[i];
	return a;
}

iv iv_xor(iv a, iv b)
{
	int i;
	for (i = 0; i < W; i++)
		a.w[i] ^= b.w[i];
	return a;
}

iv iv_sar(iv a, int n)
{
	iv r;
	int i, ws = n / 64, bs = n % 64;
	uint64_t ext = TOP(a) ? ~(uint64_t)0 : 0;
	if (n >= 64 * W)
		return iv_from_i64(TOP(a) ? -1 : 0);
	for (i = 0; i < W; i++) {
		uint64_t lo = i + ws < W ? a.w[i + ws] : ext;
		uint64_t hi = i + ws + 1 < W ? a.w[i + ws + 1] : ext;
		r.w[i] = bs ? (lo >> bs) | (hi << (64 - bs)) : lo;
	}
	return r;
}

iv iv_shl(iv a, int n, int *ovf)
{
	iv r;
	int i, ws = n / 64, bs = n % 64;
	if (n == 0)
		return a;
	if (n >= 64 * W) {
		if (iv_sign(a))
			*ovf = 1;
		return iv_from_i64(0);
	}
	for (i = W - 1; i >= 0; i--) {
		uint64_t hi = i - ws >= 0 ? a.w[i - ws] : 0;
		uint64_t lo = i - ws - 1 >= 0 ? a.w[i - ws - 1] : 0;
		r.w[i] = bs ? (hi << bs) | (lo >> (64 - bs)) : hi;
	}
	if (!iv_eq(iv_sar(r, n), a))
		*ovf = 1;
	return r;
}

int iv_bit(iv a, int n)
{
	if (n >= 64 * W)
		return (int)TOP(a);
	return (int)((a.w[n / 64] >> (n % 64)) & 1);
}

/* by words, not bits: the lowering asks for the length of each literal it writes */
int iv_length(iv a)
{
	int i;
	if (TOP(a))
		a = iv_not(a);
	for (i = W - 1; i >= 0; i--)
		if (a.w[i])
			return 64 * i + 64 - CLZ64(a.w[i]);
	return 0;
}

int iv_logcount(iv a)
{
	int i, c = 0;
	if (TOP(a))
		a = iv_not(a);
	for (i = 0; i < W; i++)
		c += POPCOUNT64(a.w[i]);
	return c;
}

char *iv_to_str(iv a, int radix, char *buf)
{
	char tmp[64 * IV_WORDS + 8];
	int n = 0, neg = (int)TOP(a), i, top = W - 1;
	iv x = uabs(a);
	/* the words above the highest one set are not divided, and once the value fits a word the machine's
	 * division gives the rest (the lowering writes most literals so) */
	for (;;) {
		uint64_t rem = 0;
		while (top > 0 && !x.w[top])
			top--;
		if (top == 0) {
			uint64_t v = x.w[0];
			do {
				tmp[n++] = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"[v % (uint64_t)radix];
				v /= (uint64_t)radix;
			} while (v);
			break;
		}
		for (i = top; i >= 0; i--) {
			/* divide the 64-bit word with the running remainder by radix,
			 * 32 bits at a time so nothing exceeds 64 bits */
			uint64_t hi = (rem << 32) | (x.w[i] >> 32);
			uint64_t qh = hi / (uint64_t)radix;
			uint64_t lo;
			rem = hi % (uint64_t)radix;
			lo = (rem << 32) | (x.w[i] & 0xffffffffu);
			x.w[i] = (qh << 32) | (lo / (uint64_t)radix);
			rem = lo % (uint64_t)radix;
		}
		tmp[n++] = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"[rem];
	}
	{
		char *p = buf;
		if (neg)
			*p++ = '-';
		while (n)
			*p++ = tmp[--n];
		*p = 0;
	}
	return buf;
}

/* A as a double, or as a single (SINGLE) held in a double, rounded once: the top 64 bits of its magnitude with a
   sticky bit for the bits under them (an odd value rounds as the whole one does, 64 bits being more than 2 past the
   53 of a double), converted, then scaled by the power of 2 shifted out. Before, each word was added to the sum
   of those above it, rounded each time: 2^74 + 2^50 + 1 came out as the single 2^74 */
static double iv_round(iv a, int single)
{
	iv x = uabs(a);
	uint64_t top;
	int i = W - 1, n = 0, j, shift = 0;
	double v;
	while (i > 0 && x.w[i] == 0)
		i--;
	top = x.w[i];
	if (i > 0) {
		uint64_t sticky = 0;
		while (!(top >> (63 - n)))
			n++;
		if (n)
			top = top << n | x.w[i - 1] >> (64 - n);
		sticky = n ? x.w[i - 1] << n : x.w[i - 1];
		for (j = 0; j < i - 1; j++)
			sticky |= x.w[j];
		top |= (uint64_t)(sticky != 0);
		shift = 64 * i - n;
	}
	v = single ? (double)ldexpf((float)top, shift) : ldexp((double)top, shift);
	return TOP(a) ? -v : v;
}

double iv_to_double(iv a) { return iv_round(a, 0); }
float iv_to_float(iv a) { return (float)iv_round(a, 1); }
