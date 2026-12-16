/* SPDX-License-Identifier: GPL-3.0-or-later
   metro.c: xmb's flat drawing with alpha (metro.h). Each dot is blended in integers: 8 bits a channel. */
#include "port.h"
#include "metro.h"

#include <stdlib.h>

const uint32_t mt_accent[3] = {M_VIOLET, M_YELLOW, M_GREEN};

int mt_layer = 255;

uint32_t mt_mix(uint32_t b, uint32_t c, int t)
{
	if (t <= 0)
		return b;
	if (t >= 255)
		return c;
	uint32_t rb = ((b & 0xff00ff) * (uint32_t)(255 - t) + (c & 0xff00ff) * (uint32_t)t) >> 8 & 0xff00ff;
	uint32_t g = ((b & 0xff00) * (uint32_t)(255 - t) + (c & 0xff00) * (uint32_t)t) >> 8 & 0xff00;
	return rb | g;
}

static int opacity(int a)
{
	a = a * mt_layer / 255;
	return a < 0 ? 0 : a > 255 ? 255 : a;
}

static int clip(const Canvas *c, Rect *r)
{
	int x0 = r->x > c->clip.x ? r->x : c->clip.x;
	int y0 = r->y > c->clip.y ? r->y : c->clip.y;
	int x1 = r->x + r->w < c->clip.x + c->clip.w ? r->x + r->w : c->clip.x + c->clip.w;
	int y1 = r->y + r->h < c->clip.y + c->clip.h ? r->y + r->h : c->clip.y + c->clip.h;
	if (x1 <= x0 || y1 <= y0)
		return 0;
	*r = (Rect){x0, y0, x1 - x0, y1 - y0};
	return 1;
}

void mt_fill(Canvas *c, Rect r, uint32_t col, int a)
{
	a = opacity(a);
	if (!a || !clip(c, &r))
		return;
	for (int y = r.y; y < r.y + r.h; y++) {
		uint32_t *p = c->px + (size_t)y * (size_t)c->w + r.x;
		if (a == 255)
			for (int x = 0; x < r.w; x++)
				p[x] = col;
		else
			for (int x = 0; x < r.w; x++)
				p[x] = mt_mix(p[x], col, a);
	}
}

void mt_frame(Canvas *c, Rect r, int t, uint32_t col, int a)
{
	mt_fill(c, (Rect){r.x, r.y, r.w, t}, col, a);
	mt_fill(c, (Rect){r.x, r.y + r.h - t, r.w, t}, col, a);
	mt_fill(c, (Rect){r.x, r.y + t, t, r.h - 2 * t}, col, a);
	mt_fill(c, (Rect){r.x + r.w - t, r.y + t, t, r.h - 2 * t}, col, a);
}

void mt_dot(Canvas *c, int x, int y, uint32_t col, int a)
{
	if (x < c->clip.x || y < c->clip.y || x >= c->clip.x + c->clip.w || y >= c->clip.y + c->clip.h)
		return;
	uint32_t *p = c->px + (size_t)y * (size_t)c->w + x;
	*p = mt_mix(*p, col, opacity(a));
}

void mt_line(Canvas *c, int x0, int y0, int x1, int y1, int t, uint32_t col, int a)
{
	int dx = abs(x1 - x0), dy = abs(y1 - y0), n = dx > dy ? dx : dy;
	for (int i = 0; i <= n; i++) {
		int x = n ? x0 + (x1 - x0) * i / n : x0, y = n ? y0 + (y1 - y0) * i / n : y0;
		/* the squares overlap: below 255 a dot is blended more than once, so the line is a little darker */
		mt_fill(c, (Rect){x - t / 2, y - t / 2, t, t}, col, a);
	}
}

void mt_over(Canvas *c, const uint32_t *src, int a)
{
	a = a < 0 ? 0 : a > 255 ? 255 : a;
	if (!a)
		return;
	size_t n = (size_t)c->w * (size_t)c->h;
	for (size_t i = 0; i < n; i++)
		c->px[i] = mt_mix(c->px[i], src[i], a);
}

void mt_image(Canvas *c, const uint32_t *img, int iw, int ih, Rect r, int a)
{
	a = opacity(a);
	Rect d = r;
	if (!a || !img || iw < 1 || ih < 1 || r.w < 1 || r.h < 1 || !clip(c, &d))
		return;
	for (int y = d.y; y < d.y + d.h; y++) {
		/* the dot's centre in the picture, 16.16 */
		int fy = (int)(((y - r.y + 0.5) * ih / r.h - 0.5) * 65536);
		int y0 = fy < 0 ? 0 : fy >> 16, wy = fy < 0 ? 0 : (fy >> 8) & 255, y1 = y0 + 1 < ih ? y0 + 1 : ih - 1;
		uint32_t *p = c->px + (size_t)y * (size_t)c->w;
		for (int x = d.x; x < d.x + d.w; x++) {
			int fx = (int)(((x - r.x + 0.5) * iw / r.w - 0.5) * 65536);
			int x0 = fx < 0 ? 0 : fx >> 16, wx = fx < 0 ? 0 : (fx >> 8) & 255, x1 = x0 + 1 < iw ? x0 + 1 : iw - 1;
			uint32_t q[4] = {img[(size_t)y0 * iw + x0], img[(size_t)y0 * iw + x1], img[(size_t)y1 * iw + x0],
					 img[(size_t)y1 * iw + x1]};
			int k[4] = {(256 - wx) * (256 - wy), wx * (256 - wy), (256 - wx) * wy, wx * wy};
			/* the four dots weighted by their alpha (premultiplied), then the colour back from it */
			unsigned al = 0, ch[3] = {0, 0, 0};
			for (int i = 0; i < 4; i++) {
				unsigned qa = q[i] >> 24, w = (unsigned)k[i] * qa;
				al += w;
				ch[0] += w * (q[i] >> 16 & 255), ch[1] += w * (q[i] >> 8 & 255), ch[2] += w * (q[i] & 255);
			}
			if (!al)
				continue;
			uint32_t col = (ch[0] / al) << 16 | (ch[1] / al) << 8 | ch[2] / al;
			int t = (int)((al >> 16) * (unsigned)a / 255);
			if (t > 0)
				p[x] = mt_mix(p[x], col, t > 255 ? 255 : t);
		}
	}
}

double mt_ease(double t)
{
	if (t <= 0)
		return 0;
	if (t >= 1)
		return 1;
	return t * t * (3 - 2 * t);
}
