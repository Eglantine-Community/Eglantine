/* SPDX-License-Identifier: GPL-3.0-or-later
   ftlay.c: the lines of xmb's text (ftext.h), the same for each source of letters (ftext.c's FreeType, bfont.c's
   8x8 font): UTF-8, the widths, a line cut with "...", and the words wrapped into lines. */
#include "port.h"
#include "ftext.h"

#include <string.h>

/* the next character of S (N bytes left) as a code point, and its length */
uint32_t ft_utf8(const unsigned char *s, int n, int *len)
{
	unsigned c = s[0];
	int k = c < 0x80 ? 1 : (c & 0xe0) == 0xc0 ? 2 : (c & 0xf0) == 0xe0 ? 3 : (c & 0xf8) == 0xf0 ? 4 : 0;
	if (!k || k > n) {
		*len = 1;
		return 0xfffd;
	}
	uint32_t cp = k == 1 ? c : c & (0xff >> (k + 1));
	for (int i = 1; i < k; i++) {
		if ((s[i] & 0xc0) != 0x80) {
			*len = 1;
			return 0xfffd;
		}
		cp = cp << 6 | (s[i] & 0x3f);
	}
	*len = k;
	return cp;
}

int ft_width(const char *s, int n, int face, int px)
{
	if (n < 0)
		n = (int)strlen(s);
	int w = 0;
	for (int i = 0; i < n;) {
		int len;
		uint32_t cp = ft_utf8((const unsigned char *)s + i, n - i, &len);
		w += ft_adv(cp, face, px);
		i += len;
	}
	return w;
}

static int ft_draw_fit_n(Canvas *c, int x, int y, int w, const char *s, int n, int face, int px, uint32_t col, int a)
{
	if (w <= 0)
		return 0;
	if (ft_width(s, n, face, px) <= w)
		return ft_draw(c, x, y, s, n, face, px, col, a);
	int dots = ft_width("...", 3, face, px), k = 0, used = 0;
	if (dots > w)
		return 0;
	while (k < n) {
		int len;
		uint32_t cp = ft_utf8((const unsigned char *)s + k, n - k, &len);
		int gw = ft_adv(cp, face, px);
		if (used + gw + dots > w)
			break;
		used += gw;
		k += len;
	}
	int d = ft_draw(c, x, y, s, k, face, px, col, a);
	return d + ft_draw(c, x + d, y, "...", 3, face, px, col, a);
}

int ft_draw_fit(Canvas *c, int x, int y, int w, const char *s, int face, int px, uint32_t col, int a)
{
	return ft_draw_fit_n(c, x, y, w, s, (int)strlen(s), face, px, col, a);
}

static int draw_wrap_impl(Canvas *c, int x, int y, int w, const char *s, int face, int px, uint32_t col, int a,
			  int maxlines, int centre)
{
	int lh = ft_line(face, px), y0 = y, lines = 0;
	if (w <= 0)
		return 0;
	while (*s) {
		/* single-pass UTF-8 word wrap: longest run of words that fits, or one word cut on a code point boundary */
		const char *nl = strchr(s, '\n');
		int n = nl ? (int)(nl - s) : (int)strlen(s);
		int i = 0, used = 0, last_sp = -1, last_sp_w = 0, cut = 0, cut_w = 0, overflow = 0;
		while (i < n) {
			int len;
			uint32_t cp = ft_utf8((const unsigned char *)s + i, n - i, &len);
			int gw = ft_adv(cp, face, px);
			if (s[i] == ' ' && used <= w)
				last_sp = i, last_sp_w = used;
			if (used + gw > w) {
				overflow = 1;
				break;
			}
			used += gw;
			i += len;
			cut = i;
			cut_w = used;
		}
		int take = overflow ? (last_sp > 0 ? last_sp : (cut > 0 ? cut : i)) : n;
		int lw = overflow ? (last_sp > 0 ? last_sp_w : cut_w) : used;
		if (overflow && take == 0 && n > 0) {
			/* even one glyph is wider than W: still advance by one UTF-8 code point so the loop ends */
			int len;
			ft_utf8((const unsigned char *)s, n, &len);
			take = len;
			lw = ft_width(s, take, face, px);
		}
		lines++;
		if (maxlines && lines == maxlines && take < n) {
			int dx = centre ? x + (w - ft_draw_fit_n(NULL, 0, 0, w, s, n, face, px, col, a)) / 2 : x;
			ft_draw_fit_n(c, dx, y, w, s, n, face, px, col, a);
			return y + lh - y0;
		}
		int dx = centre ? x + (w - lw) / 2 : x;
		ft_draw(c, dx, y, s, take, face, px, col, a);
		y += lh;
		s += take;
		while (*s == ' ')
			s++;
		if (*s == '\n' && take == n)
			s++;
	}
	return y - y0;
}

int ft_draw_wrap(Canvas *c, int x, int y, int w, const char *s, int face, int px, uint32_t col, int a,
		 int maxlines)
{
	return draw_wrap_impl(c, x, y, w, s, face, px, col, a, maxlines, 0);
}

int ft_draw_wrap_centre(Canvas *c, int x, int y, int w, const char *s, int face, int px, uint32_t col, int a,
			int maxlines)
{
	return draw_wrap_impl(c, x, y, w, s, face, px, col, a, maxlines, 1);
}
