/* SPDX-License-Identifier: GPL-3.0-or-later
   voyager.c: Voyager 1 for the Welcome tab: a mesh made here from cylinders, a dish and boxes, turned, projected
   and filled triangle by triangle with a depth buffer and flat shading, all on the CPU.

   The shape *(unverified: the sizes and the layout are from memory of NASA/JPL's descriptions of the
   spacecraft, not checked against a drawing; it is a picture, nothing reads it)*: a ten-sided bus 1.78 m across
   and 0.47 m high; on it the high-gain antenna, a dish 3.66 m across, with its subreflector on three struts;
   the science boom on one side, with the scan platform and its cameras at the end; the boom of the three
   radioisotope generators (RTGs) on the other; the magnetometer boom, 13 m long; and the two 10 m antennas of
   the plasma wave and radio astronomy instruments, in a V. The dish looks at +Z (towards the Earth). */
#include "port.h"
#include "voyager.h"

#include <math.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
	double x, y, z;
} V3;

typedef struct {
	V3 p[3];
	uint32_t col;
} Tri;

typedef struct {
	Tri *t;
	int n, cap;
} Mesh;

static V3 v3(double x, double y, double z) { return (V3){x, y, z}; }
static V3 add(V3 a, V3 b) { return v3(a.x + b.x, a.y + b.y, a.z + b.z); }
static V3 sub(V3 a, V3 b) { return v3(a.x - b.x, a.y - b.y, a.z - b.z); }
static V3 mul(V3 a, double k) { return v3(a.x * k, a.y * k, a.z * k); }
static double dot(V3 a, V3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V3 cross(V3 a, V3 b) { return v3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x); }

static V3 norm(V3 a)
{
	double l = sqrt(dot(a, a));
	return l > 0 ? mul(a, 1 / l) : a;
}

static void tri(Mesh *m, V3 a, V3 b, V3 c, uint32_t col)
{
	if (m->n == m->cap) {
		m->cap = m->cap ? 2 * m->cap : 1024;
		m->t = realloc(m->t, (size_t)m->cap * sizeof *m->t);
		if (!m->t)
			abort();
	}
	m->t[m->n++] = (Tri){{a, b, c}, col};
}

static void quad(Mesh *m, V3 a, V3 b, V3 c, V3 d, uint32_t col)
{
	tri(m, a, b, c, col);
	tri(m, a, c, d, col);
}

/* two vectors across the axis D */
static void basis(V3 d, V3 *u, V3 *w)
{
	V3 t = fabs(d.z) < 0.9 ? v3(0, 0, 1) : v3(1, 0, 0);
	*u = norm(cross(d, t));
	*w = norm(cross(d, *u));
}

/* a cylinder from A to B, radius R, N sides, its ends closed */
static void cylinder(Mesh *m, V3 a, V3 b, double r, int n, uint32_t col)
{
	V3 d = norm(sub(b, a)), u, w;
	basis(d, &u, &w);
	for (int i = 0; i < n; i++) {
		double t0 = 2 * M_PI * i / n, t1 = 2 * M_PI * (i + 1) / n;
		V3 o0 = add(mul(u, r * cos(t0)), mul(w, r * sin(t0)));
		V3 o1 = add(mul(u, r * cos(t1)), mul(w, r * sin(t1)));
		quad(m, add(a, o0), add(a, o1), add(b, o1), add(b, o0), col);
		tri(m, a, add(a, o1), add(a, o0), col);
		tri(m, b, add(b, o0), add(b, o1), col);
	}
}

static void box(Mesh *m, V3 c, V3 h, uint32_t col)
{
	V3 p[8];
	for (int i = 0; i < 8; i++)
		p[i] = v3(c.x + (i & 1 ? h.x : -h.x), c.y + (i & 2 ? h.y : -h.y), c.z + (i & 4 ? h.z : -h.z));
	static const int f[6][4] = {{0, 1, 3, 2}, {4, 6, 7, 5}, {0, 4, 5, 1}, {2, 3, 7, 6}, {0, 2, 6, 4}, {1, 5, 7, 3}};
	for (int i = 0; i < 6; i++)
		quad(m, p[f[i][0]], p[f[i][1]], p[f[i][2]], p[f[i][3]], col);
}

/* a truss boom from A to B: three thin rods */
static void truss(Mesh *m, V3 a, V3 b, double r, uint32_t col)
{
	V3 d = norm(sub(b, a)), u, w;
	basis(d, &u, &w);
	for (int i = 0; i < 3; i++) {
		double t = 2 * M_PI * i / 3;
		V3 o = add(mul(u, r * cos(t)), mul(w, r * sin(t)));
		cylinder(m, add(a, o), add(b, o), 0.012, 4, col);
	}
}

enum {
	COL_DISH = 0xe8e8e0,
	COL_BUS = 0x8a7a52,  /* the bus's blankets */
	COL_GOLD = 0xc8a040,
	COL_BOOM = 0x9a9a9a,
	COL_DARK = 0x404048,
	COL_RTG = 0x707070,
	COL_WHITE = 0xf0f0f0
};

static void build(Mesh *m)
{
	/* the bus: ten sides, 1.78 m across, 0.47 m high, under the dish */
	double br = 0.89, z0 = -0.47, z1 = 0.0;
	for (int i = 0; i < 10; i++) {
		double t0 = 2 * M_PI * i / 10, t1 = 2 * M_PI * (i + 1) / 10;
		V3 a = v3(br * cos(t0), br * sin(t0), z0), b = v3(br * cos(t1), br * sin(t1), z0);
		V3 c = v3(br * cos(t1), br * sin(t1), z1), d = v3(br * cos(t0), br * sin(t0), z1);
		quad(m, a, b, c, d, i & 1 ? COL_BUS : COL_GOLD);
		tri(m, v3(0, 0, z0), b, a, COL_DARK);
		tri(m, v3(0, 0, z1), d, c, COL_DARK);
	}
	/* the propellant tank's dome below the bus and the thrusters' frame */
	cylinder(m, v3(0, 0, z0), v3(0, 0, z0 - 0.35), 0.35, 12, COL_DARK);
	/* the high-gain antenna: a paraboloid 3.66 m across, 0.5 m deep, its vertex on the bus */
	double R = 1.83, depth = 0.5, zv = 0.25;
	int rings = 6, segs = 32;
	for (int k = 0; k < rings; k++) {
		double r0 = R * k / rings, r1 = R * (k + 1) / rings;
		double h0 = zv + depth * (r0 / R) * (r0 / R), h1 = zv + depth * (r1 / R) * (r1 / R);
		for (int i = 0; i < segs; i++) {
			double t0 = 2 * M_PI * i / segs, t1 = 2 * M_PI * (i + 1) / segs;
			V3 a = v3(r0 * cos(t0), r0 * sin(t0), h0), b = v3(r0 * cos(t1), r0 * sin(t1), h0);
			V3 c = v3(r1 * cos(t1), r1 * sin(t1), h1), d = v3(r1 * cos(t0), r1 * sin(t0), h1);
			uint32_t col = (k + i / 4) & 1 ? COL_DISH : 0xd8d8d0;
			if (k == 0)
				tri(m, a, c, d, col);
			else
				quad(m, a, b, c, d, col);
		}
	}
	cylinder(m, v3(0, 0, z1), v3(0, 0, zv), 0.3, 10, COL_DARK);
	/* the subreflector at the focus, on three struts from the rim */
	V3 focus = v3(0, 0, zv + R * R / (4 * depth));
	cylinder(m, focus, add(focus, v3(0, 0, 0.12)), 0.22, 12, COL_WHITE);
	for (int i = 0; i < 3; i++) {
		double t = 2 * M_PI * i / 3 + M_PI / 6;
		cylinder(m, v3(R * 0.95 * cos(t), R * 0.95 * sin(t), zv + depth * 0.9), focus, 0.02, 4, COL_BOOM);
	}
	cylinder(m, v3(0, 0, zv), focus, 0.08, 8, COL_WHITE);
	/* the science boom along +X, with the scan platform and its two cameras at its end */
	V3 sb0 = v3(br, 0, -0.25), sb1 = v3(br + 2.3, 0, -0.25);
	truss(m, sb0, sb1, 0.08, COL_BOOM);
	box(m, add(sb1, v3(0.0, 0, -0.1)), v3(0.25, 0.2, 0.22), COL_DARK);
	cylinder(m, add(sb1, v3(-0.05, -0.15, -0.3)), add(sb1, v3(-0.05, -0.15, -0.9)), 0.09, 10, COL_WHITE);
	cylinder(m, add(sb1, v3(0.12, 0.12, -0.3)), add(sb1, v3(0.12, 0.12, -0.7)), 0.07, 10, COL_WHITE);
	box(m, add(sb0, v3(1.2, 0, 0.0)), v3(0.18, 0.18, 0.18), COL_GOLD); /* the cosmic ray instrument's box */
	/* the RTG boom along -X, the three generators on it, finned */
	V3 rb0 = v3(-br, 0, -0.3), rb1 = v3(-br - 2.0, 0, -0.3);
	truss(m, rb0, rb1, 0.07, COL_BOOM);
	for (int i = 0; i < 3; i++) {
		V3 c0 = v3(-br - 0.55 - 0.5 * i, 0, -0.3), c1 = add(c0, v3(-0.42, 0, 0));
		cylinder(m, c0, c1, 0.2, 6, COL_RTG);
		for (int f = 0; f < 6; f++) {
			double t = 2 * M_PI * f / 6;
			V3 o = v3(0, 0.33 * cos(t), 0.33 * sin(t)), q = v3(0, 0.18 * cos(t), 0.18 * sin(t));
			quad(m, add(c0, q), add(c1, q), add(c1, o), add(c0, o), COL_DARK);
		}
	}
	/* the magnetometer boom, 13 m, from the bus along -Y */
	V3 mb0 = v3(0, -br, -0.2), mb1 = v3(0.6, -br - 13.0, -0.4);
	truss(m, mb0, mb1, 0.1, COL_BOOM);
	box(m, add(mb0, mul(sub(mb1, mb0), 0.45)), v3(0.08, 0.08, 0.08), COL_WHITE);
	box(m, mb1, v3(0.09, 0.09, 0.09), COL_WHITE);
	/* the two 10 m antennas of the plasma wave and radio astronomy instruments, in a V */
	V3 pr = v3(-0.5, 0.75, -0.47);
	cylinder(m, pr, add(pr, v3(-4.5, 6.0, -6.6)), 0.02, 4, COL_BOOM);
	cylinder(m, pr, add(pr, v3(3.0, 7.0, -6.6)), 0.02, 4, COL_BOOM);
}

static Mesh voy;

/* deterministic stars: a small linear congruential generator, so each picture is the same */
static uint32_t lcg(uint32_t *s)
{
	*s = *s * 1664525u + 1013904223u;
	return *s >> 8;
}

void voyager_draw(Canvas *c, Rect r, double angle)
{
	if (!voy.n)
		build(&voy);
	cv_clip(c, r);
	cv_fill(c, r.x, r.y, r.w, r.h, 0x05070e);
	uint32_t s = 12345;
	for (int i = 0; i < r.w * r.h / 900; i++) {
		int x = r.x + (int)(lcg(&s) % (uint32_t)r.w), y = r.y + (int)(lcg(&s) % (uint32_t)r.h);
		uint32_t b = 90 + lcg(&s) % 160;
		cv_fill(c, x, y, 1, 1, b << 16 | b << 8 | (b + 20 > 255 ? 255 : b + 20));
	}
	float *zb = malloc((size_t)r.w * (size_t)r.h * sizeof *zb);
	if (!zb) {
		cv_noclip(c);
		return;
	}
	for (int i = 0; i < r.w * r.h; i++)
		zb[i] = 1e30f;
	/* turned about the spacecraft's Z (the dish's axis, up on the screen), seen a little from above */
	double ca = cos(angle), sa = sin(angle), tilt = 0.45, ct = cos(tilt), st = sin(tilt);
	V3 centre = v3(0, -1.0, -0.6); /* near the bus: the long booms run out of the picture */
	V3 light = norm(v3(-0.5, 0.6, 0.8));
	double dist = 14.0, f = (r.w < r.h ? r.w : r.h) * 1.9;
	for (int t = 0; t < voy.n; t++) {
		V3 p[3];
		double sx[3], sy[3], sz[3];
		for (int k = 0; k < 3; k++) {
			V3 q = sub(voy.t[t].p[k], centre);
			V3 a = v3(q.x * ca - q.y * sa, q.x * sa + q.y * ca, q.z);
			/* the view: Y into the screen tipped by the tilt; screen x = a.x, up = Z */
			V3 b = v3(a.x, a.y * ct - a.z * st, a.y * st + a.z * ct);
			p[k] = b;
			double depthv = dist + b.y;
			sx[k] = r.x + r.w / 2.0 + f * b.x / depthv;
			sy[k] = r.y + r.h / 2.0 - f * b.z / depthv;
			sz[k] = depthv;
		}
		V3 n = norm(cross(sub(p[1], p[0]), sub(p[2], p[0])));
		/* both faces lit: the light's angle to the face, whichever side shows */
		V3 lv = v3(light.x, light.y * ct - light.z * st, light.y * st + light.z * ct);
		double lum = 0.25 + 0.75 * fabs(dot(n, lv));
		uint32_t col = voy.t[t].col;
		uint32_t rr = (uint32_t)((col >> 16 & 0xff) * lum), gg = (uint32_t)((col >> 8 & 0xff) * lum),
			 bb = (uint32_t)((col & 0xff) * lum);
		uint32_t px = rr << 16 | gg << 8 | bb;
		/* fill the triangle: its box, each dot's barycentric weights */
		double minx = sx[0] < sx[1] ? sx[0] : sx[1];
		if (sx[2] < minx) minx = sx[2];
		double maxx = sx[0] > sx[1] ? sx[0] : sx[1];
		if (sx[2] > maxx) maxx = sx[2];
		double miny = sy[0] < sy[1] ? sy[0] : sy[1];
		if (sy[2] < miny) miny = sy[2];
		double maxy = sy[0] > sy[1] ? sy[0] : sy[1];
		if (sy[2] > maxy) maxy = sy[2];
		int x0 = (int)floor(minx), x1 = (int)ceil(maxx), y0 = (int)floor(miny), y1 = (int)ceil(maxy);
		if (x0 < r.x)
			x0 = r.x;
		if (y0 < r.y)
			y0 = r.y;
		if (x1 > r.x + r.w - 1)
			x1 = r.x + r.w - 1;
		if (y1 > r.y + r.h - 1)
			y1 = r.y + r.h - 1;
		double area = (sx[1] - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (sy[1] - sy[0]);
		if (fabs(area) < 1e-9)
			continue;
		for (int y = y0; y <= y1; y++)
			for (int x = x0; x <= x1; x++) {
				double px_ = x + 0.5, py_ = y + 0.5;
				double w0 = ((sx[1] - px_) * (sy[2] - py_) - (sx[2] - px_) * (sy[1] - py_)) / area;
				double w1 = ((sx[2] - px_) * (sy[0] - py_) - (sx[0] - px_) * (sy[2] - py_)) / area;
				double w2 = 1 - w0 - w1;
				if (w0 < 0 || w1 < 0 || w2 < 0)
					continue;
				float z = (float)(w0 * sz[0] + w1 * sz[1] + w2 * sz[2]);
				float *zp = &zb[(size_t)(y - r.y) * (size_t)r.w + (size_t)(x - r.x)];
				if (z < *zp) {
					*zp = z;
					c->px[(size_t)y * (size_t)c->w + (size_t)x] = px;
				}
			}
	}
	free(zb);
	cv_noclip(c);
}
