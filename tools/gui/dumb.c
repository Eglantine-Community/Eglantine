/* SPDX-License-Identifier: GPL-3.0-or-later
   dumb.c: the dumb GUI (README.md, "The dumb GUI"): xspe's kit builder for people who know little about computers.
   It does what gui.c's window does: choose a console and a mode, build the kit, show the log; and it keeps a
   library of games. The words are plain, the basic choices come first, and the details are behind one "More".
   SDL 3 gives the window and the input; the pictures are drawn in software (metro.c, ftext.c, icons.c) into
   32-bit pixels, which go to SDL's window surface. The look is flat: large tiles, large letters, a small palette,
   short fades. The logic is gui.c's: mach.c reads the consoles, front.c finds the kits and runs the children,
   and the build is this program again with --build (build.c), so this program is also the build's `cmake -P`
   and `cmake -E` (cmk.c). */
#include "port.h"
#include "front.h"
#include "proc.h"
#include "cmk.h"
#include "mach.h"
#include "draw.h"
#include "metro.h"
#include "ftext.h"
#include "icons.h"
#include "mopts.h"
#include "sdlfe.h"

#include <ctype.h>
#include <errno.h>
#include <limits.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <SDL3/SDL.h>

/* ---- the state ---- */

enum { SC_HOME, SC_CONSOLES, SC_CONSOLE, SC_BUILD, SC_GAMES, SC_LOG, NSCREENS };
enum { DL_NONE, DL_PLAY, DL_QUIT, DL_MSG, DL_NEED, DL_SYNC };

/* what can be pressed: a kind and an index make an id */
enum {
	I_BACK = 1, I_GAMES, I_CONSOLES, I_LOG, I_PROGRESS, I_STOPGAME, I_TILE, I_MORE, I_MODE, I_MAKE, I_TOGAMES,
	I_VK, I_JOBSDN, I_JOBSUP, I_STOP, I_RETRY, I_GAME, I_CHOOSE, I_KIT, I_CANCEL, I_OK, I_QUIT, I_CLEAR, I_GPU,
	I_KOPT, I_SYNC
};
#define ID(k, i) ((k) << 16 | ((i) & 0xffff))

enum { MAXHOT = 1024, MAXHOV = 64 };

typedef struct {
	SdlView v; /* the window, its canvas, and the last screen, which fades out (sdlfe.h) */
	double scale, scale_override;
	int quit, redraw;
	Rect pg;           /* the page: the safe area less the margins */
	int narrow;        /* a page under 640 points wide: a phone held upright */
	int y0, content_h; /* the page's top as it is scrolled, and how high its content is */
	Rect logr;         /* the log's place in the last picture: the wheel and a drag over it move its lines */
	int logwheel, loglh;
	int held, dragging, drag_y0, drag_s0, drag_log, drag_top0; /* a drag that scrolls: a finger, or a mouse */

	/* the controls of the last picture, the pointer and the keys */
	SvHot hot[MAXHOT];
	int nhot, modal; /* modal: the first control that a press can reach (a dialog's) */
	int mx, my, down_id, click_id, hover_id, focus_id, back, wheel;
	struct {
		int id;
		double v;
	} hov[MAXHOV];
	int nhov;
	int press_id;
	double press_t;

	int scr, next;
	double trans_t; /* when the screen changed; < 0: no fade */
	int dlg, dlg_open;
	double dlg_v, last_t;
	int scroll[NSCREENS], more[NSCREENS];
	char toast[256];
	double toast_t;

	int nclick, click_xy[2 * SV_MAXCLICK]; /* --shot: presses to make, in turn */


	Fe f; /* the shell (front.h): the consoles, kits, games, children, configuration */
} App;

static int S(const App *a, double v) { return (int)(v * a->scale + 0.5); }

/* ---- the controls: each picture records them, and the next press is tested against that record ---- */

static int hot_at(const App *a, int x, int y)
{
	return sv_hot_at(a->hot, a->modal, a->nhot, x, y);
}

/* the highlight of ID, 0 to 255: the pointer on it (with its fade) or the keyboard's focus */
static int hl(const App *a, int id)
{
	for (int i = 0; i < a->nhov; i++)
		if (a->hov[i].id == id)
			return (int)(a->hov[i].v * 255);
	return 0;
}

/* the press of ID, 0 to 255: held, then a short flash after it is let go */
static int pressed(const App *a, int id)
{
	if (id == a->down_id && id)
		return 255;
	if (id != a->press_id)
		return 0;
	double t = 1 - (sv_now() - a->press_t) / 0.25;
	return t > 0 ? (int)(t * 255) : 0;
}

/* ID at R in this picture: 1 when it was pressed */
static int hot(App *a, int id, Rect r)
{
	if (a->nhot < MAXHOT)
		a->hot[a->nhot++] = (SvHot){id, r};
	return a->click_id == id;
}

/* the fades of the highlights toward their targets: 1 while one moves */
static int hov_step(App *a, double dt)
{
	int moving = 0;
	int want[2] = {a->hover_id, a->focus_id};
	for (int k = 0; k < 2; k++) {
		if (!want[k])
			continue;
		int found = 0;
		for (int i = 0; i < a->nhov; i++)
			found |= a->hov[i].id == want[k];
		if (!found && a->nhov < MAXHOV)
			a->hov[a->nhov].id = want[k], a->hov[a->nhov++].v = 0;
	}
	for (int i = 0; i < a->nhov;) {
		double target = a->hov[i].id == a->hover_id || a->hov[i].id == a->focus_id ? 1 : 0;
		double v = a->hov[i].v, step = dt / 0.12;
		v = v < target ? (v + step > target ? target : v + step) : (v - step < target ? target : v - step);
		a->hov[i].v = v;
		if (v != target)
			moving = 1;
		if (v <= 0 && target == 0)
			a->hov[i] = a->hov[--a->nhov];
		else
			i++;
	}
	return moving;
}

static void go(App *a, int scr) { a->next = scr; }

/* a flat button: COL filled (0: the panel's grey), the label in the middle; 1 when pressed */
static int button(App *a, int id, Rect r, const char *label, uint32_t col, int enabled)
{
	Canvas *c = &a->v.cv;
	if (!enabled) {
		mt_fill(c, r, M_LINE, 255);
		int px = S(a, 17), tw = ft_width(label, -1, FT_BOLD, px);
		ft_draw(c, r.x + (r.w - tw) / 2, r.y + (r.h - ft_line(FT_BOLD, px)) / 2, label, -1, FT_BOLD, px, M_OFF,
			255);
		return 0;
	}
	int clicked = hot(a, id, r);
	uint32_t base = col ? col : M_PANEL;
	uint32_t f = mt_mix(base, 0xffffff, hl(a, id) * 45 / 255);
	f = mt_mix(f, 0x000000, pressed(a, id) * 70 / 255);
	mt_fill(c, r, f, 255);
	if (!col)
		mt_frame(c, r, S(a, 2), mt_mix(M_LINE, 0xffffff, hl(a, id) * 120 / 255), 255);
	if (id == a->focus_id)
		mt_frame(c, (Rect){r.x - S(a, 3), r.y - S(a, 3), r.w + S(a, 6), r.h + S(a, 6)}, S(a, 2), M_TEXT, 255);
	int px = S(a, 17), tw = ft_width(label, -1, FT_BOLD, px);
	ft_draw(c, r.x + (r.w - tw) / 2, r.y + (r.h - ft_line(FT_BOLD, px)) / 2, label, -1, FT_BOLD, px,
		col ? M_INK : M_TEXT, 255);
	return clicked;
}

/* a tile: its colour, with the highlight and the press; the caller draws what is on it. 1 when pressed */
static int tile(App *a, int id, Rect r, uint32_t col)
{
	Canvas *c = &a->v.cv;
	int clicked = hot(a, id, r);
	int h = hl(a, id), p = pressed(a, id);
	uint32_t f = mt_mix(mt_mix(col, 0xffffff, h * 30 / 255), 0x000000, p * 70 / 255);
	mt_fill(c, r, f, 255);
	if (h)
		mt_frame(c, r, S(a, 3), 0xffffff, h * 160 / 255);
	if (id == a->focus_id)
		mt_frame(c, (Rect){r.x - S(a, 4), r.y - S(a, 4), r.w + S(a, 8), r.h + S(a, 8)}, S(a, 2), M_TEXT, 255);
	return clicked;
}

/* a chevron, open (pointing down) or closed (pointing right), centred at (x, y) */
static void chevron(App *a, int x, int y, int open, uint32_t col)
{
	int s = S(a, 5), t = S(a, 2) > 1 ? S(a, 2) : 1;
	if (open) {
		mt_line(&a->v.cv, x - s, y - s / 2, x, y + s / 2, t, col, 255);
		mt_line(&a->v.cv, x, y + s / 2, x + s, y - s / 2, t, col, 255);
	} else {
		mt_line(&a->v.cv, x - s / 2, y - s, x + s / 2, y, t, col, 255);
		mt_line(&a->v.cv, x + s / 2, y, x - s / 2, y + s, t, col, 255);
	}
}

/* the one "More" of a screen: it opens and closes the details */
static int more_control(App *a, int x, int y)
{
	int id = ID(I_MORE, a->scr), px = S(a, 17);
	const char *l = a->more[a->scr] ? "Less" : "More";
	int w = ft_width(l, -1, FT_REG, px) + S(a, 40), h = S(a, 36);
	Rect r = {x, y, w, h};
	int clicked = hot(a, id, r);
	int k = hl(a, id) * 50 / 255 + pressed(a, id) * 40 / 255;
	if (k)
		mt_fill(&a->v.cv, r, 0xffffff, k);
	if (id == a->focus_id)
		mt_frame(&a->v.cv, r, S(a, 2), M_TEXT, 255);
	chevron(a, x + S(a, 14), y + h / 2, a->more[a->scr], M_DIM);
	ft_draw(&a->v.cv, x + S(a, 28), y + (h - ft_line(FT_REG, px)) / 2, l, -1, FT_REG, px, M_DIM, 255);
	if (clicked)
		a->more[a->scr] ^= 1;
	return h;
}

/* a check mark in a box of S dots at (x, y) */
static void check(App *a, int x, int y, int s, uint32_t col)
{
	int t = s / 6 > 1 ? s / 6 : 2;
	mt_line(&a->v.cv, x + s / 8, y + s / 2, x + s * 3 / 8, y + s * 3 / 4, t, col, 255);
	mt_line(&a->v.cv, x + s * 3 / 8, y + s * 3 / 4, x + s * 7 / 8, y + s / 4, t, col, 255);
}

/* the room of the page: the window's safe area (a phone's notch and bars) less the margins. Narrow: under 640
   points wide, as a phone held upright; the controls then stack, and the grids have fewer columns */
static void page_room(App *a)
{
	Rect r = sv_safe_area(&a->v);
	a->narrow = r.w < S(a, 640);
	int mx = a->narrow ? S(a, 16) : S(a, 40), my = a->narrow ? S(a, 12) : S(a, 28);
	a->pg = (Rect){r.x + mx, r.y + my, r.w - 2 * mx, r.h - 2 * my};
}

/* the top of a screen at a->y0: the back button (BACK) and the title. AW > 0: a place for the screen's own
   action, AW wide, into *ACT: at the right of the title, or under it on a narrow screen. The y under all */
static int header(App *a, const char *title, int back, int aw, Rect *act)
{
	Canvas *c = &a->v.cv;
	int x = a->pg.x, y = a->y0, px = a->narrow ? S(a, 30) : S(a, 40), lh = ft_line(FT_LIGHT, px);
	int ah = S(a, 44);
	if (back) {
		int s = S(a, 44), id = ID(I_BACK, 0);
		Rect r = {x, y + (lh - s) / 2, s, s};
		if (hot(a, id, r))
			a->back = 1;
		int h = hl(a, id), p = pressed(a, id);
		mt_frame(c, r, S(a, 2), mt_mix(M_DIM, 0xffffff, h), 255);
		if (h || p)
			mt_fill(c, (Rect){r.x + S(a, 2), r.y + S(a, 2), r.w - S(a, 4), r.h - S(a, 4)}, 0xffffff,
				h * 40 / 255 + p * 60 / 255);
		if (id == a->focus_id)
			mt_frame(c, (Rect){r.x - S(a, 4), r.y - S(a, 4), r.w + S(a, 8), r.h + S(a, 8)}, S(a, 2), M_TEXT, 255);
		int cx = r.x + s / 2, cy = r.y + s / 2, k = S(a, 9), t = S(a, 3);
		mt_line(c, cx - k, cy, cx + k, cy, t, M_TEXT, 255);
		mt_line(c, cx - k, cy, cx - k / 3, cy - k * 2 / 3, t, M_TEXT, 255);
		mt_line(c, cx - k, cy, cx - k / 3, cy + k * 2 / 3, t, M_TEXT, 255);
		x += s + S(a, 16);
	}
	int room = a->pg.x + a->pg.w - x;
	if (aw > 0 && !a->narrow) {
		room -= aw + S(a, 16);
		*act = (Rect){a->pg.x + a->pg.w - aw, y + (lh - ah) / 2, aw, ah};
	}
	ft_draw_fit(c, x, y, room, title, FT_LIGHT, px, M_TEXT, 255);
	y += lh + S(a, a->narrow ? 12 : 20);
	if (aw > 0 && a->narrow) {
		*act = (Rect){a->pg.x, y, aw < a->pg.w ? aw : a->pg.w, ah};
		y += ah + S(a, 12);
	}
	return y;
}

/* the build's bar in R: its part done, or a block that moves while it configures */
static void progress_bar(App *a, Rect r, uint32_t col)
{
	Canvas *c = &a->v.cv;
	mt_fill(c, r, M_LINE, 255);
	if (a->f.phase == B_STEPS && a->f.total > 0) {
		int step = a->f.step < 0 ? 0 : a->f.step > a->f.total ? a->f.total : a->f.step;
		mt_fill(c, (Rect){r.x, r.y, (int)((long)r.w * step / a->f.total), r.h}, col, 255);
	} else if (a->f.phase == B_CONFIG) {
		double t = fmod(sv_now() * 0.5, 1.25) - 0.25;
		int bw = r.w / 5;
		Rect b = {r.x + (int)(t * r.w), r.y, bw, r.h};
		Canvas k = *c;
		k.clip = r;
		mt_fill(&k, b, col, 255);
	} else if (a->f.phase == B_DONE || a->f.phase == B_FAILED || a->f.phase == B_STOPPED) {
		mt_fill(c, r, a->f.phase == B_DONE ? M_GREEN : a->f.phase == B_FAILED ? M_RED : M_OFF, 255);
	}
}

/* the columns of a grid in the page's width, each at least MINW wide, and their width into *TW */
static int grid(const App *a, int minw, int g, int *tw)
{
	int cols = (a->pg.w + g) / (minw + g);
	cols = cols < 1 ? 1 : cols;
	*tw = (a->pg.w - (cols - 1) * g) / cols;
	return cols;
}

/* ---- the screens ---- */

/* a console on the Consoles screen: the consoles of games first; the other machines, and those not finished,
   behind More */
static void draw_home(App *a)
{
	Canvas *c = &a->v.cv;
	int x0 = a->pg.x, w = a->pg.w, y = a->y0 + S(a, 8), big = a->narrow ? S(a, 48) : S(a, 64);
	ft_draw(c, x0, y, "xspe", -1, FT_LIGHT, big, M_TEXT, 255);
	y += ft_line(FT_LIGHT, big);
	y += ft_draw_wrap(c, x0, y, w, "Play the games of other consoles on this computer.", FT_REG, S(a, 20), M_DIM,
			  255, 2);
	y += S(a, a->narrow ? 20 : 36);

	/* the tiles: two wide ones, then square ones; on a narrow screen a wide tile is the page's width and two
	   square tiles share a row */
	int ready = fe_count_ready(&a->f), g = S(a, 10);
	int wide = a->narrow ? w : (S(a, 380) < w ? S(a, 380) : w), sq = a->narrow ? (w - g) / 2 : S(a, 186);
	int wide_h = a->narrow ? S(a, 132) : S(a, 186), sq_h = a->narrow ? (sq < S(a, 160) ? sq : S(a, 160)) : S(a, 186);
	struct {
		int id;
		const char *title;
		char sub[160];
		uint32_t col;
		int w, h;
	} t[6];
	int n = 0;
	t[n].id = ID(I_GAMES, 0), t[n].title = "Games", t[n].col = M_VIOLET, t[n].w = wide, t[n].h = wide_h;
	if (a->f.games[0])
		snprintf(t[n].sub, sizeof t[n].sub, "%d game%s", a->f.ng, a->f.ng == 1 ? "" : "s");
	else
		snprintf(t[n].sub, sizeof t[n].sub, "Choose your games folder");
	n++;
	t[n].id = ID(I_CONSOLES, 0), t[n].title = "Consoles", t[n].col = M_GREEN, t[n].w = wide, t[n].h = wide_h;
	snprintf(t[n].sub, sizeof t[n].sub, ready == 1 ? "1 ready to play" : "%d ready to play", ready);
	n++;
	if (a->f.phase != B_NONE) {
		char tt[128];
		fe_title(&a->f.machs[a->f.bmach], tt, sizeof tt);
		t[n].id = ID(I_PROGRESS, 0), t[n].title = "Making", t[n].col = M_YELLOW, t[n].w = sq, t[n].h = sq_h;
		snprintf(t[n].sub, sizeof t[n].sub, "%s", tt);
		n++;
	}
	if (a->f.r.pid) {
		t[n].id = ID(I_STOPGAME, 0), t[n].title = "Stop the game", t[n].col = M_RED, t[n].w = sq, t[n].h = sq_h;
		snprintf(t[n].sub, sizeof t[n].sub, "%s", a->f.rgame);
		n++;
	}
	t[n].id = ID(I_LOG, 0), t[n].title = "Messages", t[n].col = M_MIST, t[n].w = sq, t[n].h = sq_h;
	snprintf(t[n].sub, sizeof t[n].sub, a->f.nlog ? "%d lines" : "Nothing yet", a->f.nlog);
	n++;
	if (xspe_sync_supported()) {
		char sbuf[128];
		t[n].id = ID(I_SYNC, 0);
		t[n].title = a->f.s.pid ? "Stop update" : a->f.nmach ? "Update xspe" : "Download xspe";
		t[n].col = a->f.s.pid ? M_YELLOW : a->f.nmach ? M_MIST : M_GREEN;
		t[n].w = sq, t[n].h = sq_h;
		snprintf(t[n].sub, sizeof t[n].sub, "%s", fe_sync_phase_words(&a->f, sbuf, sizeof sbuf));
		n++;
	}
	int x = x0, rowh = 0;
	for (int i = 0; i < n; i++) {
		if (x + t[i].w > x0 + w && x > x0)
			x = x0, y += rowh + g, rowh = 0;
		Rect r = {x, y, t[i].w, t[i].h};
		rowh = r.h > rowh ? r.h : rowh;
		if (tile(a, t[i].id, r, t[i].col)) {
			int k = t[i].id >> 16;
			if (k == I_GAMES)
				go(a, SC_GAMES);
			else if (k == I_CONSOLES)
				go(a, SC_CONSOLES);
			else if (k == I_LOG)
				go(a, SC_LOG);
			else if (k == I_PROGRESS)
				go(a, SC_BUILD);
			else if (k == I_STOPGAME && a->f.r.pid)
				child_kill(a->f.r.pid);
			else if (k == I_SYNC) {
				if (a->f.s.pid)
					fe_sync_stop(&a->f);
				else
					fe_sync_start(&a->f, "ensure");
			}
		}
		int pad = S(a, 14);
		ft_draw_fit(c, r.x + pad, r.y + pad, r.w - 2 * pad, t[i].sub, FT_REG, S(a, 16), M_INK, 200);
		int px = a->narrow && r.w < S(a, 200) ? S(a, 20) : S(a, 24);
		ft_draw_fit(c, r.x + pad, r.y + r.h - pad - ft_line(FT_REG, px), r.w - 2 * pad, t[i].title, FT_REG, px,
			    M_INK, 255);
		if ((t[i].id >> 16) == I_PROGRESS)
			progress_bar(a, (Rect){r.x + pad, r.y + r.h / 2, r.w - 2 * pad, S(a, 6)}, M_INK);
		x += t[i].w + g;
	}
	y += rowh + S(a, 28);
	const char *hint = !ready ? "Start with Consoles: choose a console, then press Make it."
		      : !a->f.games[0] ? "Next, choose Games and show xspe the folder that has your games."
				     : "Choose Games, then choose a game to play it.";
	y += ft_draw_wrap(c, x0, y, w, hint, FT_REG, S(a, 18), M_DIM, 255, 3);
	a->content_h = y - a->y0;
}

static void draw_consoles(App *a)
{
	Canvas *c = &a->v.cv;
	Rect act;
	int y = header(a, "Consoles", 1, S(a, 110), &act), x0 = a->pg.x, w = a->pg.w;
	int all = a->more[SC_CONSOLES];
	more_control(a, act.x, act.y + (act.h - S(a, 36)) / 2);
	const char *words = all ? "All the machines that xspe knows. The grey ones are not finished, and cannot be "
				  "made yet."
				: "Choose a console. A tick shows that it is ready to play. More shows the other machines.";
	y += ft_draw_wrap(c, x0, y, w, words, FT_REG, S(a, 17), M_DIM, 255, 3) + S(a, 12);
	int tw, th = a->narrow ? S(a, 108) : S(a, 124), g = S(a, 10);
	int cols = grid(a, a->narrow ? S(a, 150) : S(a, 220), g, &tw);
	int j = 0;
	for (int i = 0; i < a->f.nmach; i++) {
		const MachInfo *m = &a->f.machs[i];
		if (!fe_listed(&a->f, i, all))
			continue;
		Rect r = {x0 + j % cols * (tw + g), y + j / cols * (th + g), tw, th};
		j++;
		if (r.y + r.h < 0 || r.y > c->h)
			continue;
		uint32_t col = m->refused[0] ? M_LINE : mt_accent[i % 3], ink = m->refused[0] ? M_DIM : M_INK;
		if (tile(a, ID(I_TILE, i), r, col)) {
			fe_choose(&a->f, i);
			go(a, SC_CONSOLE);
		}
		char t[128];
		fe_title(m, t, sizeof t);
		int pad = S(a, 12), px = a->narrow ? S(a, 16) : S(a, 18);
		ft_draw_wrap(c, r.x + pad, r.y + pad, r.w - 2 * pad, t, FT_BOLD, px, ink, 255, 2);
		const char *st = m->refused[0] ? "Not finished" : fe_kit_for(&a->f, m->name, NULL) ? "Ready" : "Not made yet";
		int spx = S(a, 15), sx = r.x + pad;
		if (!m->refused[0] && fe_kit_for(&a->f, m->name, NULL)) {
			check(a, sx, r.y + r.h - pad - S(a, 18), S(a, 18), ink);
			sx += S(a, 24);
		}
		ft_draw(c, sx, r.y + r.h - pad - ft_line(FT_REG, spx), st, -1, FT_REG, spx, ink, 230);
	}
	y += (j + cols - 1) / cols * (th + g);
	a->content_h = y - a->y0;
}

/* a line of the details: the label at the left, or over the value on a narrow screen */
static void detail(App *a, int x, int *y, int w, const char *label, const char *value)
{
	int px = S(a, 15), lw = S(a, 190);
	ft_draw(&a->v.cv, x, *y, label, -1, FT_REG, px, M_DIM, 255);
	if (a->narrow)
		*y += ft_line(FT_REG, px), lw = 0;
	*y += ft_draw_wrap(&a->v.cv, x + lw, *y, w - lw, value, FT_REG, px, M_TEXT, 255, 3) + S(a, 8);
}

static void draw_console(App *a)
{
	Canvas *c = &a->v.cv;
	if (a->f.cur < 0) {
		go(a, SC_CONSOLES);
		return;
	}
	const MachInfo *m = &a->f.machs[a->f.cur];
	char t[128];
	fe_title(m, t, sizeof t);
	int y = header(a, t, 1, 0, NULL), x0 = a->pg.x, w = a->pg.w;
	const char *mode = fe_cur_mode(&a->f);
	const char *kit = m->refused[0] ? NULL : fe_kit_for(&a->f, m->name, mode);
	int building = a->f.b.pid != 0, mine = building && a->f.bmach == a->f.cur;
	/* what it is now */
	const char *state = m->refused[0] ? "This console is not finished yet."
			    : mine	  ? "It is being made now."
			    : kit	  ? "Ready to play."
				      : "Not made yet.";
	int spx = a->narrow ? S(a, 22) : S(a, 26), sx = x0;
	if (kit && !mine) {
		check(a, x0, y + S(a, 4), spx, M_GREEN);
		sx += spx + S(a, 10);
	}
	y += ft_draw_wrap(c, sx, y, x0 + w - sx, state, FT_REG, spx, M_TEXT, 255, 2) + S(a, 6);
	const char *why = m->refused[0] ? "xspe describes some of its parts, but not all of them. Look at it again "
					  "after the next update of xspe."
			  : kit ? "You can play its games now. Make it again after you update xspe."
				: "Before you can play its games, xspe makes an emulator for it on this computer. This "
				  "takes some minutes.";
	y += ft_draw_wrap(c, x0, y, w, why, FT_REG, S(a, 17), M_DIM, 255, 4) + S(a, 22);

	/* the accuracy mode, when there is a choice */
	if (!m->refused[0] && m->nmodes > 1) {
		y += ft_draw_wrap(c, x0, y, w, "Accuracy", FT_BOLD, S(a, 18), M_TEXT, 255, 2) + S(a, 10);
		int ow = a->narrow ? w : S(a, 270), oh = a->narrow ? S(a, 102) : S(a, 118), g = S(a, 10), x = x0;
		for (int i = 0; i < m->nmodes; i++) {
			if (x + ow > x0 + w && x > x0)
				x = x0, y += oh + g;
			Rect r = {x, y, ow, oh};
			int on = i == a->f.modei;
			if (tile(a, ID(I_MODE, i), r, on ? M_VIOLET : M_PANEL) && !building) {
				a->f.modei = i;
				a->f.kitname[0] = 0;
			}
			if (!on)
				mt_frame(c, r, S(a, 2), M_LINE, 255);
			int pad = S(a, 12);
			ft_draw(c, r.x + pad, r.y + pad, fe_mode_title(m->modes[i]), -1, FT_BOLD, S(a, 18), on ? M_INK : M_TEXT,
				255);
			ft_draw_wrap(c, r.x + pad, r.y + pad + S(a, 28), r.w - 2 * pad, fe_mode_words(m->modes[i]), FT_REG,
				     S(a, 14), on ? M_INK : M_DIM, 255, 4);
			x += ow + g;
		}
		y += oh + S(a, 24);
	}

	/* the actions: side by side, or one under the other on a narrow screen */
	int bh = S(a, 52), bw = a->narrow ? w : S(a, 200), x = x0;
#define NEXT_BUTTON() (a->narrow ? (y += bh + S(a, 10)) : (x += bw + S(a, 12)))
	if (!m->refused[0]) {
		if (mine) {
			if (button(a, ID(I_PROGRESS, 0), (Rect){x, y, bw, bh}, "See the progress", M_YELLOW, 1))
				go(a, SC_BUILD);
			NEXT_BUTTON();
		} else {
			const char *l = kit ? "Make it again" : "Make it";
			if (button(a, ID(I_MAKE, 0), (Rect){x, y, bw, bh}, l, kit ? 0 : M_VIOLET, !building)) {
				fe_build_start(&a->f);
				go(a, SC_BUILD);
			}
			NEXT_BUTTON();
		}
		if (kit && !mine) {
			if (button(a, ID(I_TOGAMES, 0), (Rect){x, y, bw, bh}, "Play a game", M_GREEN, 1))
				go(a, SC_GAMES);
			NEXT_BUTTON();
		}
		if (!a->narrow)
			y += bh + S(a, 10);
		if (building && !mine)
			y += ft_draw_wrap(c, x0, y, w, "Another console is being made now. Wait for it to finish.", FT_REG,
					  S(a, 15), M_DIM, 255, 2);
	}
#undef NEXT_BUTTON
	y += S(a, 14);

	/* the details */
	y += more_control(a, x0 - S(a, 6), y) + S(a, 8);
	if (!a->more[SC_CONSOLE]) {
		a->content_h = y - a->y0;
		return;
	}
	char out[PATH_MAX], v[PATH_MAX + 64];
	default_out(a->f.src, m->name, mode, out, sizeof out);
	if (!m->refused[0]) {
		/* the kit's name, from the CMake files as the build reads them: asked once for each console and mode */
		fe_kit_name(&a->f, m, mode);
	}
	snprintf(v, sizeof v, "%s — %s", fe_mode_title(mode), fe_mode_relaxations(mode));
	detail(a, x0, &y, w, "Accuracy", v);
	snprintf(v, sizeof v, "%s (the mode %s)", m->name, mode);
	detail(a, x0, &y, w, "Short name", v);
	if (m->refused[0]) {
		detail(a, x0, &y, w, "What is missing", m->refused);
		a->content_h = y - a->y0;
		return;
	}
	detail(a, x0, &y, w, "Emulator file", a->f.kitname[0] ? a->f.kitname : "(not known)");
	detail(a, x0, &y, w, "Folder", out);
	detail(a, x0, &y, w, "Source", a->f.src);
	/* the Vulkan limits: the specification's, or this computer's GPU's */
	int px = S(a, 15), bh2 = S(a, 40), lw = a->narrow ? 0 : S(a, 190);
	ft_draw(c, x0, y + (a->narrow ? 0 : S(a, 8)), "Graphics limits", -1, FT_REG, px, M_DIM, 255);
	if (a->narrow)
		y += ft_line(FT_REG, px) + S(a, 4);
	const char *vl[2] = {"Standard", "This computer's"};
	int bx = x0 + lw;
	for (int i = 0; i < 2; i++) {
		int vw = ft_width(vl[i], -1, FT_BOLD, S(a, 17)) + S(a, 32);
		if (button(a, ID(I_VK, i), (Rect){bx, y, vw, bh2}, vl[i], a->f.vkdev == i ? M_VIOLET : 0, !building))
			a->f.vkdev = i;
		bx += vw + S(a, 6);
	}
	y += bh2 + S(a, 12);
	ft_draw(c, x0, y + (a->narrow ? 0 : S(a, 8)), "Jobs at once", -1, FT_REG, px, M_DIM, 255);
	if (a->narrow)
		y += ft_line(FT_REG, px) + S(a, 4);
	bx = x0 + lw;
	if (button(a, ID(I_JOBSDN, 0), (Rect){bx, y, bh2, bh2}, "-", 0, !building && a->f.jobs > 1))
		a->f.jobs--;
	char nj[16];
	snprintf(nj, sizeof nj, "%d", a->f.jobs);
	int nw = ft_width(nj, -1, FT_BOLD, S(a, 17));
	ft_draw(c, bx + bh2 + S(a, 28) - nw / 2, y + (bh2 - ft_line(FT_BOLD, S(a, 17))) / 2, nj, -1, FT_BOLD, S(a, 17),
		M_TEXT, 255);
	if (button(a, ID(I_JOBSUP, 0), (Rect){bx + bh2 + S(a, 56), y, bh2, bh2}, "+", 0, !building && a->f.jobs < 256))
		a->f.jobs++;
	y += bh2 + S(a, 24);

	/* the GPU back end: those that the CMake files take for this console and this computer; the default is
	   theirs */
	fe_opts_request(&a->f);
	y += ft_draw_wrap(c, x0, y, w, "Graphics driver", FT_BOLD, S(a, 18), M_TEXT, 255, 1) + S(a, 4);
	char gkey[64];
	snprintf(gkey, sizeof gkey, "gpu.%s", m->name);
	const char *gsel = fe_conf_get(&a->f, gkey);
	if (a->f.ostate == 1) {
		y += ft_draw_wrap(c, x0, y, w, "Looking at what this computer can use. This takes some seconds...",
				  FT_REG, S(a, 15), M_DIM, 255, 2) + S(a, 12);
	} else if (a->f.ostate == 3) {
		char e[700];
		snprintf(e, sizeof e, "xspe could not read the choices: %s", a->f.oerr);
		y += ft_draw_wrap(c, x0, y, w, e, FT_REG, S(a, 15), M_DIM, 255, 4) + S(a, 12);
	} else if (a->f.ostate == 2) {
		y += ft_draw_wrap(c, x0, y, w, "The usual one is chosen for you. Change it only if a helper tells you to.",
				  FT_REG, S(a, 15), M_DIM, 255, 2) + S(a, 8);
		int gx = x0;
		for (int i = 0; i < a->f.ngpu; i++) {
			if (!a->f.gpuok[i])
				continue;
			char l[96];
			int def = !strcmp(a->f.gpuv[i], a->f.gpudef);
			snprintf(l, sizeof l, "%s%s", fe_gpu_words(a->f.gpuv[i]), def ? " (usual)" : "");
			int on = gsel ? !strcmp(gsel, a->f.gpuv[i]) : def;
			int gw = ft_width(l, -1, FT_BOLD, S(a, 17)) + S(a, 32);
			gw = gw > w ? w : gw;
			if (gx + gw > x0 + w && gx > x0)
				gx = x0, y += bh2 + S(a, 8);
			if (button(a, ID(I_GPU, i), (Rect){gx, y, gw, bh2}, l, on ? M_VIOLET : 0, !building))
				fe_conf_put(&a->f, gkey, def ? NULL : a->f.gpuv[i]);
			gx += gw + S(a, 8);
		}
		y += bh2 + S(a, 12);
		if (gsel && kit)
			y += ft_draw_wrap(c, x0, y, w, "Make it again to use the driver you chose.", FT_REG, S(a, 15),
					  M_DIM, 255, 2) + S(a, 8);
	}
	y += S(a, 12);

	/* the console's own options, from its description: before and after it is made. An option that only
	   other modes need is not shown; one that this mode needs comes first */
	y += ft_draw_wrap(c, x0, y, w, "Files and options of this console", FT_BOLD, S(a, 18), M_TEXT, 255, 1) +
	     S(a, 4);
	fe_mo_refresh(&a->f, m, mode, kit);
	int mbit = mopts_mode_bit(mode), needed_here, shown = fe_opts_shown(&a->f, mode, &needed_here);
	if (a->f.mostate == 0)
		y += ft_draw_wrap(c, x0, y, w, "Reading them...", FT_REG, S(a, 15), M_DIM, 255, 1) + S(a, 12);
	else if (a->f.mostate == 2) {
		char e[700];
		snprintf(e, sizeof e, "xspe could not read them: %s", a->f.moerr);
		y += ft_draw_wrap(c, x0, y, w, e, FT_REG, S(a, 15), M_DIM, 255, 4) + S(a, 12);
	} else if (!shown)
		y += ft_draw_wrap(c, x0, y, w, "This console needs nothing more.", FT_REG, S(a, 15), M_DIM, 255, 2) +
		     S(a, 12);
	else
		y += ft_draw_wrap(c, x0, y, w,
				  needed_here ? "You can leave all of these as they are, except a file marked Needed."
					      : "You can leave all of these as they are.",
				  FT_REG, S(a, 15), M_DIM, 255, 2) + S(a, 8);
	for (int pass = 0; a->f.mostate == 1 && pass < 2; pass++)
		for (int i = 0; i < a->f.mo.n; i++) {
			const MOpt *o = &a->f.mo.v[i];
			int needed = (o->needs & mbit) != 0;
			if (o->kind == MO_OTHER || (o->needs && !needed) || needed != (pass == 0))
				continue;
			char key[160];
			snprintf(key, sizeof key, "opt.%s.%s.%s", m->name, mode, o->name);
			const char *v = fe_conf_get(&a->f, key);
			if (needed) {
				int nw = ft_width("Needed", -1, FT_BOLD, S(a, 13)) + S(a, 12);
				mt_fill(c, (Rect){x0, y, nw, S(a, 22)}, v ? M_GREEN : M_YELLOW, 255);
				ft_draw(c, x0 + S(a, 6), y + (S(a, 22) - ft_line(FT_BOLD, S(a, 13))) / 2, "Needed", -1, FT_BOLD,
					S(a, 13), M_INK, 255);
				y += S(a, 28);
			}
			y += ft_draw_wrap(c, x0, y, w, o->what, FT_REG, S(a, 15), M_TEXT, 255, 3) + S(a, 4);
			int bx2 = x0, bw2 = S(a, 120);
			if (o->kind == MO_FLAG) {
				if (button(a, ID(I_KOPT, 3 * i), (Rect){bx2, y, bw2, bh2}, "Off", v ? 0 : M_VIOLET, 1))
					fe_conf_put(&a->f, key, NULL);
				if (button(a, ID(I_KOPT, 3 * i + 1), (Rect){bx2 + bw2 + S(a, 8), y, bw2, bh2}, "On",
					   v ? M_VIOLET : 0, 1))
					fe_conf_put(&a->f, key, "1");
			} else {
				/* a file, a folder, or either: chosen in SDL's dialog, or taken out */
				int pick = mopts_path_pick(o), nbtn = 0;
				if (pick == MO_PICK_EITHER) {
					int bw_pick = S(a, 136);
					if (button(a, ID(I_KOPT, 3 * i), (Rect){bx2, y, bw_pick, bh2}, "Choose file",
						   needed && !v ? M_VIOLET : 0, 1)) {
						snprintf(a->f.pick_key, sizeof a->f.pick_key, "%s", key);
						a->f.need_go = 0;
						sv_pick(&a->f, a->v.win, 0);
					}
					if (button(a, ID(I_KOPT, 3 * i + 1),
						   (Rect){bx2 + bw_pick + S(a, 8), y, bw_pick, bh2}, "Choose folder", 0, 1)) {
						snprintf(a->f.pick_key, sizeof a->f.pick_key, "%s", key);
						a->f.need_go = 0;
						sv_pick(&a->f, a->v.win, 1);
					}
					nbtn = 2;
					if (v && button(a, ID(I_KOPT, 3 * i + 2),
							(Rect){bx2 + 2 * (bw_pick + S(a, 8)), y, bw2, bh2}, "Clear", 0, 1))
						fe_conf_put(&a->f, key, NULL);
					int tx = bx2 + 2 * (bw_pick + S(a, 8)) + (v ? bw2 + S(a, 8) : 0);
					const char *base = v ? strrchr(v, '/') : NULL;
					const char *shown_v = v ? (base ? base + 1 : v) : "Not chosen";
					if (x0 + w - tx < S(a, 80)) {
						y += bh2 + S(a, 6);
						ft_draw_fit(c, x0, y, w, shown_v, FT_REG, S(a, 15), v ? M_TEXT : M_DIM, 255);
						y += ft_line(FT_REG, S(a, 15));
						bh2 = 0;
					} else {
						ft_draw_fit(c, tx, y + (bh2 - ft_line(FT_REG, S(a, 15))) / 2, x0 + w - tx, shown_v,
							    FT_REG, S(a, 15), v ? M_TEXT : M_DIM, 255);
					}
				} else {
					if (button(a, ID(I_KOPT, 3 * i), (Rect){bx2, y, bw2, bh2}, "Choose",
						   needed && !v ? M_VIOLET : 0, 1)) {
						snprintf(a->f.pick_key, sizeof a->f.pick_key, "%s", key);
						a->f.need_go = 0;
						sv_pick(&a->f, a->v.win, pick == MO_PICK_DIR);
					}
					nbtn = 1;
					if (v && button(a, ID(I_KOPT, 3 * i + 1), (Rect){bx2 + bw2 + S(a, 8), y, bw2, bh2},
							"Clear", 0, 1))
						fe_conf_put(&a->f, key, NULL);
					int tx = bx2 + (v ? nbtn + 1 : nbtn) * (bw2 + S(a, 8));
					const char *base = v ? strrchr(v, '/') : NULL;
					const char *shown_v = v ? (base ? base + 1 : v) : "Not chosen";
					if (x0 + w - tx < S(a, 80)) {
						y += bh2 + S(a, 6);
						ft_draw_fit(c, x0, y, w, shown_v, FT_REG, S(a, 15), v ? M_TEXT : M_DIM, 255);
						y += ft_line(FT_REG, S(a, 15));
						bh2 = 0; /* already advanced past the button row */
					} else {
						ft_draw_fit(c, tx, y + (bh2 - ft_line(FT_REG, S(a, 15))) / 2, x0 + w - tx, shown_v,
							    FT_REG, S(a, 15), v ? M_TEXT : M_DIM, 255);
					}
				}
			}
			y += (bh2 ? bh2 : 0) + S(a, 6);
			bh2 = S(a, 40);
			ft_draw_fit(c, x0, y, w, o->name, FT_MONO, S(a, 12), M_OFF, 255);
			y += ft_line(FT_MONO, S(a, 12)) + S(a, 10);
		}
	a->content_h = y - a->y0;
}

/* the log in R: the wheel or a drag over it moves its lines, and it follows the end while it is at the end */
static void draw_log(App *a, Rect r)
{
	Canvas *c = &a->v.cv;
	a->logr = r;
	mt_fill(c, r, M_PANEL, 255);
	int px = a->narrow ? S(a, 12) : S(a, 13), lh = ft_line(FT_MONO, px), pad = S(a, 10);
	a->loglh = lh;
	int rows = (r.h - 2 * pad) / lh;
	if (rows < 1)
		return;
	if (a->logwheel) {
		a->f.logtop -= a->logwheel * 3;
		a->f.follow = 0;
	}
	int max = a->f.nlog - rows > 0 ? a->f.nlog - rows : 0;
	if (a->f.logtop < 0)
		a->f.logtop = 0;
	if (a->f.follow || a->f.logtop >= max)
		a->f.logtop = max, a->f.follow = 1;
	Canvas k = *c;
	k.clip = (Rect){r.x + pad, r.y + pad, r.w - 2 * pad, r.h - 2 * pad};
	static const uint32_t kc[] = {0xd8d8d8, M_VIOLET, M_GREEN, M_RED, M_YELLOW, M_GREEN};
	for (int i = 0; i < rows && a->f.logtop + i < a->f.nlog; i++) {
		const LogLine *l = &a->f.log[a->f.logtop + i];
		ft_draw(&k, r.x + pad, r.y + pad + i * lh, l->s, -1, FT_MONO, px, kc[l->kind], 255);
	}
	if (!a->f.nlog)
		ft_draw(&k, r.x + pad, r.y + pad, "No messages yet.", -1, FT_REG, S(a, 15), M_DIM, 255);
	/* where the view is in the whole log */
	if (a->f.nlog > rows) {
		int th = r.h * rows / a->f.nlog, minth = S(a, 16);
		if (th < minth)
			th = minth;
		if (th > r.h)
			th = r.h;
		int ty = r.y + (r.h - th) * a->f.logtop / (max ? max : 1);
		mt_fill(c, (Rect){r.x + r.w - S(a, 4), ty, S(a, 4), th}, M_DIM, 160);
	}
}

/* the log from Y to the bottom of the page, at least MINH high */
static void log_to_bottom(App *a, int y, int minh)
{
	int h = a->pg.y + a->pg.h - y;
	h = h < minh ? minh : h;
	draw_log(a, (Rect){a->pg.x, y, a->pg.w, h});
	a->content_h = y + h - a->y0;
}

static void draw_build(App *a)
{
	Canvas *c = &a->v.cv;
	char t[128], h[160], buf[96];
	fe_title(&a->f.machs[a->f.bmach], t, sizeof t);
	snprintf(h, sizeof h, "Making %s", t);
	int y = header(a, h, 1, 0, NULL), x0 = a->pg.x, w = a->pg.w;
	int px = a->narrow ? S(a, 22) : S(a, 26);
	y += ft_draw_wrap(c, x0, y, w, fe_phase_words(&a->f, buf, sizeof buf), FT_REG, px, M_TEXT, 255, 2) + S(a, 14);
	progress_bar(a, (Rect){x0, y, w, S(a, 8)}, M_VIOLET);
	y += S(a, 8) + S(a, 12);
	const char *sub = a->f.phase == B_FAILED ? "Press More to see what went wrong. You can also try again."
			  : a->f.phase == B_DONE ? "Choose Play a game to start one."
			  : a->f.phase == B_STOPPED ? "Nothing was lost. Press Try again to go on."
						  : a->f.lastline;
	if (a->f.phase >= B_DONE)
		y += ft_draw_wrap(c, x0, y, w, sub, FT_REG, S(a, 17), M_DIM, 255, 3);
	else
		y += (ft_draw_fit(c, x0, y, w, sub, FT_MONO, S(a, 13), M_DIM, 255), ft_line(FT_MONO, S(a, 13)));
	y += S(a, 16);
	int bh = S(a, 52), bw = a->narrow ? w : S(a, 200);
	if (a->f.b.pid) {
		if (button(a, ID(I_STOP, 0), (Rect){x0, y, bw, bh}, "Stop", M_RED, 1))
			fe_build_stop(&a->f);
	} else if (a->f.phase == B_DONE) {
		if (button(a, ID(I_TOGAMES, 0), (Rect){x0, y, bw, bh}, "Play a game", M_GREEN, 1))
			go(a, SC_GAMES);
	} else if (button(a, ID(I_RETRY, 0), (Rect){x0, y, bw, bh}, "Try again", M_VIOLET, 1)) {
		a->f.cur = a->f.bmach;
		fe_build_start(&a->f);
	}
	y += bh + S(a, 18);
	y += more_control(a, x0 - S(a, 6), y) + S(a, 8);
	if (a->more[SC_BUILD])
		log_to_bottom(a, y, S(a, 200));
	else
		a->content_h = y - a->y0;
}

static void draw_messages(App *a)
{
	Rect act;
	int y = header(a, "Messages", 1, S(a, 120), &act);
	if (button(a, ID(I_CLEAR, 0), act, "Clear", 0, a->f.nlog > 0))
		fe_log_clear(&a->f);
	y += ft_draw_wrap(&a->v.cv, a->pg.x, y, a->pg.w,
			  "What xspe and the consoles wrote. Someone who helps you can read it to find a problem.",
			  FT_REG, S(a, 17), M_DIM, 255, 3) +
	     S(a, 10);
	log_to_bottom(a, y, S(a, 200));
}

static void draw_games(App *a)
{
	Canvas *c = &a->v.cv;
	Rect act;
	int y = header(a, "Games", 1, a->narrow ? a->pg.w : S(a, 200), &act), x0 = a->pg.x, w = a->pg.w;
	if (button(a, ID(I_CHOOSE, 0), act, a->f.games[0] ? "Change folder" : "Choose folder", a->f.games[0] ? 0 : M_VIOLET,
		   1))
{
		a->f.pick_key[0] = 0;
		sv_pick(&a->f, a->v.win, 1);
	}
	if (!a->f.games[0]) {
		y += ft_draw_wrap(c, x0, y, w,
				  "Choose the folder that has your games. xspe only lists them: it does not change or move "
				  "them.",
				  FT_REG, S(a, 20), M_DIM, 255, 4);
		a->content_h = y - a->y0;
		return;
	}
	char line[PATH_MAX + 64];
	snprintf(line, sizeof line, "%d %s in %s", a->f.ng, a->f.ng == 1 ? "game" : "games", a->f.games);
	y += ft_draw_wrap(c, x0, y, w, line, FT_REG, S(a, 17), M_DIM, 255, 2) + S(a, 12);
	if (!a->f.ng) {
		y += ft_draw_wrap(c, x0, y, w,
				  "No games were found here. xspe looks for these files: .iso .cue .bin .chd .cso .pkg .vpk "
				  ".nsp .cia .xci .nes .gb .gbc .gba .nds .3ds .z64 .n64 .v64 .md .gen .smd .a26 .elf .self "
				  ".nro .nso .xbe .exe .dol .pbp .jar .swf",
				  FT_REG, S(a, 17), M_DIM, 255, 6);
		a->content_h = y - a->y0;
		return;
	}
	int tw, g = S(a, 12);
	int cols = grid(a, a->narrow ? S(a, 140) : S(a, 168), g, &tw);
	int ic = tw, th = ic + S(a, 64);
	for (int i = 0; i < a->f.ng; i++) {
		Rect r = {x0 + i % cols * (tw + g), y + i / cols * (th + g), tw, th};
		if (r.y + r.h < 0 || r.y > c->h)
			continue;
		int id = ID(I_GAME, i);
		if (tile(a, id, r, M_PANEL)) {
			a->f.gsel = i;
			a->dlg = DL_PLAY, a->dlg_open = 1;
		}
		icon_draw(c, (Rect){r.x, r.y, ic, ic}, a->f.gv[i].ext->kind, a->f.gv[i].ext->ext, hl(a, id));
		int pad = S(a, 8);
		ft_draw_wrap(c, r.x + pad, r.y + ic + pad, r.w - 2 * pad, a->f.gv[i].name, FT_REG, S(a, 15), M_TEXT, 255, 2);
		if (hl(a, id))
			mt_frame(c, r, S(a, 3), 0xffffff, hl(a, id) * 160 / 255);
	}
	y += (a->f.ng + cols - 1) / cols * (th + g);
	a->content_h = y - a->y0;
}

/* ---- the dialogs ---- */

/* the consoles that are ready, those that the game's extension hints at first (their count into *HINTED) */
static void draw_dialog(App *a)
{
	Canvas *c = &a->v.cv;
	int al = (int)(mt_ease(a->dlg_v) * 255);
	mt_fill(c, (Rect){0, 0, c->w, c->h}, 0x000000, al * 150 / 255);
	a->modal = a->nhot; /* only the dialog's controls can be pressed */
	mt_layer = al;
	int pw = a->pg.w < S(a, 640) ? a->pg.w : S(a, 640), pad = a->narrow ? S(a, 18) : S(a, 28);
	int bh = S(a, 48), is = a->narrow ? S(a, 72) : S(a, 96), kh = S(a, 54), kg = S(a, 8);
	int choices[64], nc = 0, nh = 0;
	const Game *g = a->dlg == DL_PLAY && a->f.gsel >= 0 && a->f.gsel < a->f.ng ? &a->f.gv[a->f.gsel] : NULL;
	/* the panel's height from what is in it */
	int ph = 2 * pad + bh + S(a, 200);
	if (g) {
		nc = fe_play_choices(&a->f, g, choices, a->narrow ? 4 : 6, &nh);
		ph = 2 * pad + is + S(a, 20) + S(a, 34) + (nc ? nc * (kh + kg) : S(a, 60)) + S(a, 12) + bh;
	}
	/* the panel slides up a little as it fades in */
	int dy = (int)((1 - mt_ease(a->dlg_v)) * S(a, 24));
	int py = a->pg.y + (a->pg.h - ph) / 2;
	py = py < a->pg.y ? a->pg.y : py;
	Rect p = {a->pg.x + (a->pg.w - pw) / 2, py + dy, pw, ph};
	mt_fill(c, p, M_PANEL, 255);
	mt_fill(c, (Rect){p.x, p.y, p.w, S(a, 4)}, a->dlg == DL_QUIT ? M_RED : M_VIOLET, 255);
	int x = p.x + pad, y = p.y + pad, w = p.w - 2 * pad, by = p.y + p.h - pad - bh;
	int bw = a->narrow ? (w - S(a, 10)) / 2 : S(a, 160);
	if (g) {
		icon_draw(c, (Rect){x, y, is, is}, g->ext->kind, g->ext->ext, 0);
		int tx = x + is + S(a, 16);
		int ty = y + ft_draw_wrap(c, tx, y, w - is - S(a, 16), g->name, FT_BOLD, S(a, a->narrow ? 20 : 24), M_TEXT,
					  255, 2);
		char k[64];
		snprintf(k, sizeof k, "%s (.%s)", icon_words(g->ext->kind), g->ext->ext);
		ft_draw_fit(c, tx, ty + S(a, 4), w - is - S(a, 16), k, FT_REG, S(a, 15), M_DIM, 255);
		y += is + S(a, 20);
		if (!nc) {
			ft_draw_wrap(c, x, y, w, "No console is ready yet. Make one first: choose Consoles.", FT_REG,
				     S(a, 17), M_DIM, 255, 3);
			if (button(a, ID(I_CONSOLES, 1), (Rect){x, by, bw, bh}, "Consoles", M_GREEN, a->dlg_open)) {
				a->dlg_open = 0;
				go(a, SC_CONSOLES);
			}
		} else {
			ft_draw_fit(c, x, y, w, a->f.r.pid ? "A game is running. Stop it first, on the start screen."
							  : "Play it with:",
				    FT_REG, S(a, 17), M_DIM, 255);
			y += S(a, 34);
			for (int i = 0; i < nc; i++) {
				const MachInfo *m = &a->f.machs[choices[i]];
				char t[128];
				fe_title(m, t, sizeof t);
				Rect r = {x, y, w, kh};
				int sug = i < nh; /* the extension names this console */
				if (button(a, ID(I_KIT, choices[i]), r, "", sug ? M_VIOLET : 0, a->dlg_open && !a->f.r.pid)) {
					a->dlg_open = 0;
					fe_game_start(&a->f, a->f.gsel, fe_kit_for(&a->f, m->name, NULL), t);
				}
				int px = S(a, 18), sw = 0;
				if (sug) {
					const char *s = "Suggested";
					sw = ft_width(s, -1, FT_REG, S(a, 14)) + S(a, 16);
					ft_draw(c, r.x + r.w - sw, r.y + (r.h - ft_line(FT_REG, S(a, 14))) / 2, s, -1, FT_REG,
						S(a, 14), M_INK, 200);
				}
				ft_draw_fit(c, r.x + S(a, 16), r.y + (r.h - ft_line(FT_BOLD, px)) / 2, r.w - S(a, 32) - sw, t,
					    FT_BOLD, px, a->f.r.pid ? M_OFF : sug ? M_INK : M_TEXT, 255);
				y += kh + kg;
			}
		}
		if (button(a, ID(I_CANCEL, 0), (Rect){p.x + p.w - pad - bw, by, bw, bh}, "Cancel", 0, a->dlg_open))
			a->dlg_open = 0;
	} else if (a->dlg == DL_NEED) {
		/* a file, folder, or either that the kit's mode needs (its :needs): asked for before the game starts */
		int pick = fe_need_pick_mode(&a->f);
		const char *heading = pick == MO_PICK_EITHER ? "One file or folder first"
				      : pick == MO_PICK_DIR  ? "One folder first"
							     : "One file first";
		const char *what_noun = pick == MO_PICK_EITHER ? "file or folder"
					: pick == MO_PICK_DIR  ? "folder"
							       : "file";
		ft_draw(c, x, y, heading, -1, FT_LIGHT, S(a, 30), M_TEXT, 255);
		y += ft_line(FT_LIGHT, S(a, 30)) + S(a, 8);
		char t[512];
		snprintf(t, sizeof t,
			 "%s needs a %s from your own console before a game can start. Choose it once or open Console settings.",
			 a->f.need_cons, what_noun);
		y += ft_draw_wrap(c, x, y, w, t, FT_REG, S(a, 17), M_TEXT, 255, 4) + S(a, 8);
		y += ft_draw_wrap(c, x, y, w, a->f.need.what, FT_REG, S(a, 15), M_DIM, 255, 3) + S(a, 4);
		ft_draw_fit(c, x, y, w, a->f.need.name, FT_MONO, S(a, 12), M_OFF, 255);
		int gap = S(a, 10);
		if (pick == MO_PICK_EITHER) {
			int bw4 = (w - 3 * gap) / 4;
			if (button(a, ID(I_OK, 1), (Rect){x, by, bw4, bh}, "Choose file", M_VIOLET, a->dlg_open)) {
				snprintf(a->f.pick_key, sizeof a->f.pick_key, "%s", a->f.need_key);
				a->f.need_go = 1;
				a->dlg_open = 0;
				sv_pick(&a->f, a->v.win, 0);
			}
			if (button(a, ID(I_OK, 3), (Rect){x + bw4 + gap, by, bw4, bh}, "Choose folder", 0, a->dlg_open)) {
				snprintf(a->f.pick_key, sizeof a->f.pick_key, "%s", a->f.need_key);
				a->f.need_go = 1;
				a->dlg_open = 0;
				sv_pick(&a->f, a->v.win, 1);
			}
			if (button(a, ID(I_CONSOLES, 2), (Rect){x + 2 * (bw4 + gap), by, bw4, bh}, "Settings", 0,
				   a->dlg_open)) {
				a->dlg_open = 0;
				a->f.need_go = 0;
				if (fe_need_open_console(&a->f))
					go(a, SC_CONSOLE);
			}
			if (button(a, ID(I_CANCEL, 0), (Rect){x + 3 * (bw4 + gap), by, bw4, bh}, "Cancel", 0, a->dlg_open))
				a->dlg_open = 0, a->f.need_go = 0;
		} else {
			int bw3 = (w - 2 * gap) / 3;
			if (button(a, ID(I_OK, 1), (Rect){x, by, bw3, bh},
				   pick == MO_PICK_DIR ? "Choose folder" : "Choose file", M_VIOLET, a->dlg_open)) {
				snprintf(a->f.pick_key, sizeof a->f.pick_key, "%s", a->f.need_key);
				a->f.need_go = 1;
				a->dlg_open = 0;
				sv_pick(&a->f, a->v.win, pick == MO_PICK_DIR);
			}
			if (button(a, ID(I_CONSOLES, 2), (Rect){x + bw3 + gap, by, bw3, bh}, "Console settings", 0,
				   a->dlg_open)) {
				a->dlg_open = 0;
				a->f.need_go = 0;
				if (fe_need_open_console(&a->f))
					go(a, SC_CONSOLE);
			}
			if (button(a, ID(I_CANCEL, 0), (Rect){x + 2 * (bw3 + gap), by, bw3, bh}, "Cancel", 0, a->dlg_open))
				a->dlg_open = 0, a->f.need_go = 0;
		}
	} else if (a->dlg == DL_QUIT) {
		ft_draw(c, x, y, "Quit xspe?", -1, FT_LIGHT, S(a, 30), M_TEXT, 255);
		y += ft_line(FT_LIGHT, S(a, 30)) + S(a, 8);
		const char *w2 = a->f.b.pid && a->f.r.pid ? "A console is being made, and a game is running. Both will stop."
				 : a->f.b.pid	      ? "A console is being made. It will stop, and you can make it "
							"again later."
				 : a->f.r.pid	      ? "A game is running. It will stop."
							      : "Nothing is running now.";
		ft_draw_wrap(c, x, y, w, w2, FT_REG, S(a, 17), M_DIM, 255, 4);
		if (button(a, ID(I_QUIT, 0), (Rect){x, by, bw, bh}, "Quit", M_RED, a->dlg_open))
			a->quit = 1;
		if (button(a, ID(I_CANCEL, 0), (Rect){x + bw + S(a, 10), by, bw, bh}, "Keep going", 0, a->dlg_open))
			a->dlg_open = 0;
	} else if (a->dlg == DL_SYNC) {
		ft_draw(c, x, y, "Download xspe sources?", -1, FT_LIGHT, S(a, 30), M_TEXT, 255);
		y += ft_line(FT_LIGHT, S(a, 30)) + S(a, 8);
		ft_draw_wrap(c, x, y, w, a->f.msg, FT_REG, S(a, 17), M_DIM, 255, 5);
		if (button(a, ID(I_OK, 2), (Rect){x, by, bw, bh}, "Download", M_VIOLET, a->dlg_open)) {
			a->dlg_open = 0;
			fe_sync_start(&a->f, "ensure");
		}
		if (button(a, ID(I_CANCEL, 0), (Rect){x + bw + S(a, 10), by, bw, bh}, "Later", 0, a->dlg_open))
			a->dlg_open = 0;
	} else {
		ft_draw_wrap(c, x, y, w, a->f.msg, FT_REG, S(a, 17), M_TEXT, 255, 6);
		if (button(a, ID(I_OK, 0), (Rect){p.x + p.w - pad - bw, by, bw, bh}, "OK", M_VIOLET, a->dlg_open))
			a->dlg_open = 0;
	}
	mt_layer = 255;
}

/* ---- a picture ---- */

static int parent(const App *a)
{
	switch (a->scr) {
	case SC_CONSOLE:
		return SC_CONSOLES;
	case SC_BUILD:
		return SC_CONSOLE;
	default:
		return SC_HOME;
	}
}

static void frame(App *a)
{
	double t = sv_now(), dt = t - a->last_t;
	a->last_t = t;
	if (dt > 0.1)
		dt = 0.1;
	Canvas *c = &a->v.cv;
	cv_noclip(c);
	a->nhot = a->modal = 0;
	mt_layer = 255;
	mt_fill(c, (Rect){0, 0, c->w, c->h}, M_BG, 255);
	page_room(a);
	/* the wheel moves the log under the pointer, else the page */
	if (a->wheel && a->dlg == DL_NONE) {
		if (sv_inside(a->logr, a->mx, a->my))
			a->logwheel = a->wheel;
		else
			a->scroll[a->scr] -= a->wheel * S(a, 60);
	}
	if (a->scroll[a->scr] < 0)
		a->scroll[a->scr] = 0;
	a->y0 = a->pg.y - a->scroll[a->scr];
	a->logr = (Rect){0, 0, 0, 0};
	a->content_h = 0;
	if (a->back && a->dlg != DL_NONE) {
		a->dlg_open = 0;
		a->back = 0;
	}
	switch (a->scr) {
	case SC_HOME:
		draw_home(a);
		break;
	case SC_CONSOLES:
		draw_consoles(a);
		break;
	case SC_CONSOLE:
		draw_console(a);
		break;
	case SC_BUILD:
		draw_build(a);
		break;
	case SC_GAMES:
		draw_games(a);
		break;
	case SC_LOG:
		draw_messages(a);
		break;
	}
	a->logwheel = 0;
	/* the page does not scroll past its end: the next picture shows the clamped place */
	int smax = a->content_h - a->pg.h > 0 ? a->content_h - a->pg.h : 0;
	if (a->scroll[a->scr] > smax)
		a->scroll[a->scr] = smax, a->redraw = 1;
	/* the dialog fades in while it is open, and out when it closes */
	if (a->dlg != DL_NONE) {
		double v = a->dlg_v + (a->dlg_open ? dt : -dt) / 0.18;
		a->dlg_v = v < 0 ? 0 : v > 1 ? 1 : v;
		/* a dialog that has faded out is gone before the picture, so that its controls are not recorded */
		if (!a->dlg_open && a->dlg_v <= 0)
			a->dlg = DL_NONE, a->redraw = 1;
		else
			draw_dialog(a);
	}
	/* a short message at the bottom, for 4 s, fading at both ends */
	double ta = t - a->toast_t;
	if (a->toast[0] && ta < 4) {
		int al = (int)(255 * (ta < 0.2 ? ta / 0.2 : ta > 3.6 ? (4 - ta) / 0.4 : 1));
		int px = S(a, 17), w = ft_width(a->toast, -1, FT_REG, px) + S(a, 40), h = S(a, 48);
		if (w > c->w - S(a, 40))
			w = c->w - S(a, 40);
		Rect r = {(c->w - w) / 2, c->h - h - S(a, 24), w, h};
		mt_fill(c, r, 0x000000, al * 220 / 255);
		mt_fill(c, (Rect){r.x, r.y, S(a, 4), r.h}, M_VIOLET, al);
		ft_draw_fit(c, r.x + S(a, 20), r.y + (h - ft_line(FT_REG, px)) / 2, w - S(a, 40), a->toast, FT_REG, px,
			    M_TEXT, al);
	} else {
		a->toast[0] = 0;
	}
	/* the screen before fades out over this one */
	if (a->trans_t >= 0) {
		double k = (t - a->trans_t) / 0.22;
		if (k >= 1 || !a->v.prev)
			a->trans_t = -1;
		else
			mt_over(c, a->v.prev, (int)(255 * (1 - mt_ease(k))));
	}
	if (a->back) {
		a->back = 0;
		if (a->scr != SC_HOME)
			go(a, parent(a));
	}
	a->click_id = 0;
	a->wheel = 0;
	if (a->next != a->scr) {
		/* this picture is the one that fades out */
		sv_snapshot(&a->v);
		a->scr = a->next;
		a->trans_t = t;
		a->focus_id = 0;
		a->hover_id = 0;
		a->redraw = 1;
		if (a->scr == SC_CONSOLES || a->scr == SC_HOME)
			fe_find_kits(&a->f);
		return;
	}
	int h = hot_at(a, a->mx, a->my);
	if (h != a->hover_id)
		a->hover_id = h, a->redraw = 1;
	if (hov_step(a, dt))
		a->redraw = 1;
}

/* 1 while a picture changes by itself: a fade, a highlight, the build's bar, a message */
static int animating(const App *a)
{
	if (a->trans_t >= 0 || (a->dlg != DL_NONE && (a->dlg_open ? a->dlg_v < 1 : a->dlg_v > 0)))
		return 1;
	if (a->toast[0] || (a->press_id && sv_now() - a->press_t < 0.3))
		return 1;
	if (a->f.phase == B_CONFIG && (a->scr == SC_BUILD || a->scr == SC_HOME))
		return 1;
	for (int i = 0; i < a->nhov; i++)
		if (a->hov[i].v > 0 && a->hov[i].v < 1)
			return 1;
	return 0;
}

/* the canvas onto the window (sdlfe.c); a new size ends a fade */
static void canvas_for(App *a, SDL_Surface **sp)
{
	if (sv_begin(&a->v, sp))
		a->trans_t = -1;
}

/* ---- the input ---- */

static void focus_step(App *a, int d)
{
	int n = a->nhot - a->modal;
	if (n <= 0)
		return;
	int k = -1;
	for (int i = a->modal; i < a->nhot; i++)
		if (a->hot[i].id == a->focus_id)
			k = i - a->modal;
	k = k < 0 ? (d > 0 ? 0 : n - 1) : (k + d + n) % n;
	a->focus_id = a->hot[a->modal + k].id;
}

static void on_event(App *a, const SDL_Event *e)
{
	switch (e->type) {
	case SDL_EVENT_QUIT:
	case SDL_EVENT_WINDOW_CLOSE_REQUESTED:
		if (a->f.b.pid || a->f.r.pid)
			a->dlg = DL_QUIT, a->dlg_open = 1;
		else
			a->quit = 1;
		break;
	case SDL_EVENT_MOUSE_MOTION:
		a->mx = (int)e->motion.x, a->my = (int)e->motion.y;
		if (a->held && !a->dragging && abs(a->my - a->drag_y0) > S(a, 12) && a->dlg == DL_NONE) {
			/* a press that moves is a drag: it scrolls, and presses nothing */
			a->dragging = 1;
			a->down_id = 0;
		}
		if (a->dragging) {
			int dy = a->my - a->drag_y0;
			if (a->drag_log && a->loglh > 0) {
				a->f.logtop = a->drag_top0 - dy / a->loglh;
				a->f.follow = 0;
			} else {
				a->scroll[a->scr] = a->drag_s0 - dy;
			}
		}
		break;
	case SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED:
		a->scale = sv_scale(a->v.win, a->scale_override);
		break;
	case SDL_EVENT_WINDOW_MOUSE_LEAVE:
		a->mx = a->my = -1;
		break;
	case SDL_EVENT_MOUSE_BUTTON_DOWN:
		if (e->button.button == SDL_BUTTON_LEFT) {
			a->mx = (int)e->button.x, a->my = (int)e->button.y;
			a->down_id = hot_at(a, a->mx, a->my);
			a->held = 1, a->dragging = 0, a->drag_y0 = a->my;
			a->drag_s0 = a->scroll[a->scr], a->drag_top0 = a->f.logtop;
			a->drag_log = sv_inside(a->logr, a->mx, a->my);
		} else if (e->button.button == SDL_BUTTON_X1) {
			a->back = 1;
		}
		break;
	case SDL_EVENT_MOUSE_BUTTON_UP:
		if (e->button.button == SDL_BUTTON_LEFT) {
			a->mx = (int)e->button.x, a->my = (int)e->button.y;
			int h = hot_at(a, a->mx, a->my);
			if (h && h == a->down_id && !a->dragging) {
				a->click_id = h;
				a->press_id = h, a->press_t = sv_now();
			}
			a->down_id = 0;
			a->held = a->dragging = 0;
			/* a finger leaves no pointer behind: nothing stays highlighted */
			if (e->button.which == SDL_TOUCH_MOUSEID)
				a->hover_id = 0, a->mx = a->my = -1;
		}
		break;
	case SDL_EVENT_MOUSE_WHEEL:
		a->wheel += e->wheel.y > 0 ? 1 : e->wheel.y < 0 ? -1 : 0;
		break;
	case SDL_EVENT_KEY_DOWN:
		switch (e->key.key) {
		case SDLK_ESCAPE:
		case SDLK_BACKSPACE:
		case SDLK_AC_BACK: /* Android's back button */
			a->back = 1;
			break;
		case SDLK_TAB:
			focus_step(a, e->key.mod & SDL_KMOD_SHIFT ? -1 : 1);
			break;
		case SDLK_RIGHT:
		case SDLK_DOWN:
			focus_step(a, 1);
			break;
		case SDLK_LEFT:
		case SDLK_UP:
			focus_step(a, -1);
			break;
		case SDLK_RETURN:
		case SDLK_KP_ENTER:
		case SDLK_SPACE:
			if (a->focus_id)
				a->click_id = a->focus_id, a->press_id = a->focus_id, a->press_t = sv_now();
			break;
		case SDLK_PAGEUP:
			a->wheel += 5;
			break;
		case SDLK_PAGEDOWN:
			a->wheel -= 5;
			break;
		}
		break;
	default:
		if (e->type == sv_pick_event() && sv_pick_take(&a->f) == FE_PICK_GAMES)
			a->scroll[SC_GAMES] = 0;
		break;
	}
	a->redraw = 1;
}

/* what the shell asks (front.h): its dialog */
static void take_ask(App *a)
{
	if (!a->f.ask)
		return;
	a->dlg = a->f.ask == FE_ASK_NEED ? DL_NEED : a->f.ask == FE_ASK_SYNC ? DL_SYNC : DL_MSG, a->dlg_open = 1;
	a->f.ask = FE_ASK_NONE;
	a->redraw = 1;
}

static void say(void *ui, const char *s, int kind)
{
	App *a = ui;
	if (kind == FE_SAY_BUILD && a->scr == SC_BUILD)
		return; /* the build's screen says it */
	snprintf(a->toast, sizeof a->toast, "%s", s);
	a->toast_t = sv_now();
}

/* the window's loop; SHOT: run WAIT ms after the presses, then write the picture to SHOT (a PPM) and stop */
static int run(App *a, const char *shot, int wait_ms)
{
	int nc = 0, frames = 0;
	double end = -1;
	while (!a->quit) {
		SDL_Surface *s;
		SDL_Event e;
		while (SDL_PollEvent(&e))
			on_event(a, &e);
		if (fe_read_children(&a->f))
			a->redraw = 1;
		take_ask(a);
		if (a->redraw || animating(a)) {
			a->redraw = 0;
			canvas_for(a, &s);
			frame(a);
			if (a->redraw && a->trans_t >= 0) /* the new screen at once, under the old one's fade */
				frame(a);
			sv_present(&a->v, s);
			frames++;
		}
		if (shot) {
			/* the presses one at a time, each after a picture of the screen it reaches */
			int still = a->trans_t < 0 && (a->dlg == DL_NONE || (a->dlg_open && a->dlg_v >= 1));
			if (nc < a->nclick && frames > 0 && still) {
				sv_click(a->click_xy[2 * nc], a->click_xy[2 * nc + 1]);
				nc++;
				continue;
			}
			if (nc == a->nclick && end < 0)
				end = sv_now() + wait_ms / 1000.0;
			if (end >= 0 && sv_now() >= end) {
				canvas_for(a, &s);
				frame(a);
				return sv_shot_write(&a->v.cv, shot, "dumb");
			}
		}
		int ms = animating(a) || shot ? 16 : a->f.b.pid || a->f.r.pid || a->f.s.pid ? 50 : -1;
		if (a->toast[0] && ms < 0)
			ms = 100;
		if (SDL_WaitEventTimeout(&e, ms))
			on_event(a, &e);
	}
	fe_quit(&a->f);
	return 0;
}

/* ---- the program ---- */

int main(int argc, char **argv)
{
	App *a = calloc(1, sizeof *a);
	SvArgs o = {0};
	int rc = sv_args(argc, argv, "dumb", "home|consoles|console|build|games|log", "play|quit", &o);
	if (rc >= 0) {
		free(a);
		return rc;
	}
	const char *shot = o.shot, *screen = o.screen;
	a->nclick = o.nclick;
	memcpy(a->click_xy, o.click_xy, sizeof a->click_xy);
	a->scale_override = o.scale;
	/* deprecated (README.md, "Deprecated front ends"): the tools of the command line stay */
	if (!shot)
		fprintf(stderr, "dumb: this window is deprecated: xmb replaces it (tools/gui/README.md, \"Deprecated "
				"front ends\")\n");
	if (sv_open(&a->v, &o, "dumb", 0, &a->scale) < 0) {
		free(a);
		return 1;
	}
	a->f.say = say, a->f.ui = a;
	fe_init(&a->f, "dumb", o.self, o.srcbuf, o.conf, !shot || o.conf, !shot, o.games);
	a->trans_t = -1;
	a->last_t = sv_now();
	a->redraw = 1;
	take_ask(a);
	fe_choose_name(&a->f, o.machine, o.mode);
	if (screen) {
		static const char *const names[NSCREENS] = {"home", "consoles", "console", "build", "games", "log"};
		for (int i = 0; i < NSCREENS; i++)
			if (!strcmp(screen, names[i]))
				a->scr = a->next = i;
		if (a->scr == SC_CONSOLE)
			sv_choose_default(&a->f);
	}
	a->more[a->scr] = o.more;
	if (o.logp && fe_load_log(&a->f, o.logp))
		fprintf(stderr, "dumb: %s: %s\n", o.logp, strerror(errno));
	if (o.dialog) {
		a->dlg = !strcmp(o.dialog, "quit") ? DL_QUIT : DL_PLAY;
		a->dlg_open = 1;
		a->f.gsel = o.game;
	}
	rc = run(a, shot, o.wait_ms);
	sv_close(&a->v);
	free(a);
	return rc;
}
