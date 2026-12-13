/* SPDX-License-Identifier: GPL-3.0-or-later
   sdlfe.c: xmb's back end on SDL 3 (xplat.h): the window, its canvas, the keys, the mouse, the gamepads, the
   file dialogs and the time. The letters are ftext.c's (FreeType). */
#include "port.h"
#include "xplat.h"
#include "ftext.h"

#include <SDL3/SDL.h>

#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef GUI_HAVE_ICON
#include "xspe_icon.h"
#endif

/* the window and its canvas: CV.px is the window's own surface when its format is the canvas's, else OWN, which
   xp_present blits. PAD: the gamepad, PADX and PADY: its left stick's direction now */
struct XpView {
	SDL_Window *win;
	Canvas cv;
	uint32_t *own;
	SDL_Surface *surf;
	SDL_Gamepad *pad;
	int padx, pady;
};

const char xp_name[] = "SDL 3";

double xp_now(void) { return (double)SDL_GetTicks() / 1000.0; }
void xp_delay(int ms) { SDL_Delay((Uint32)ms); }
Canvas *xp_canvas(XpView *v) { return &v->cv; }
void xp_colours(XpView *v, const uint32_t *col, int n) { (void)v, (void)col, (void)n; } /* true colour */

double xp_scale(XpView *v, double override_scale)
{
	if (override_scale > 0)
		return override_scale;
	double s = v && v->win ? SDL_GetWindowDisplayScale(v->win) : 1.0;
	return s > 0 ? s : 1.0;
}

Rect xp_safe_area(XpView *v)
{
	Rect r = {0, 0, v->cv.w, v->cv.h};
	SDL_Rect s;
	if (v->win && SDL_GetWindowSafeArea(v->win, &s) && s.w > 0 && s.h > 0) {
		int x0 = s.x < 0 ? 0 : s.x, y0 = s.y < 0 ? 0 : s.y;
		int x1 = s.x + s.w > v->cv.w ? v->cv.w : s.x + s.w;
		int y1 = s.y + s.h > v->cv.h ? v->cv.h : s.y + s.h;
		if (x1 > x0 && y1 > y0)
			r = (Rect){x0, y0, x1 - x0, y1 - y0};
	}
	return r;
}

static void set_icon(SDL_Window *win)
{
#ifdef GUI_HAVE_ICON
	if (!win)
		return;
	SDL_IOStream *io = SDL_IOFromConstMem(xspe_icon_png, sizeof xspe_icon_png);
	if (!io)
		return;
	SDL_Surface *icon = SDL_LoadPNG_IO(io, true);
	if (icon) {
		SDL_SetWindowIcon(win, icon);
		SDL_DestroySurface(icon);
	}
#else
	(void)win;
#endif
}

static void pick_init(void);
static void pick_done(void);

XpView *xp_open(const XpArgs *o, const char *prog, double *scale_out)
{
	char err[2048];
	if (ft_init(o->font, err, sizeof err)) {
		fprintf(stderr, "%s: %s\n", prog, err);
		return NULL;
	}
	XpView *v = xmalloc(sizeof *v);
	memset(v, 0, sizeof *v);
	/* no _NET_WM_BYPASS_COMPOSITOR on X11: KWin suspends compositing while such a window is open and flashes black on close */
	SDL_SetHint(SDL_HINT_VIDEO_X11_NET_WM_BYPASS_COMPOSITOR, "0");
	/* --shot draws without the user's display: SDL's offscreen driver, unless SDL_VIDEODRIVER names one */
	if (o->shot && !getenv("SDL_VIDEODRIVER"))
		SDL_SetHint(SDL_HINT_VIDEO_DRIVER, "offscreen");
	if (!SDL_Init(SDL_INIT_VIDEO)) {
		fprintf(stderr, "%s: SDL could not open the screen: %s\n", prog, SDL_GetError());
		ft_done();
		free(v);
		return NULL;
	}
	if (!o->shot && !SDL_InitSubSystem(SDL_INIT_GAMEPAD))
		fprintf(stderr, "%s: no gamepads: %s\n", prog, SDL_GetError());
	pick_init();
	Uint32 wflags = SDL_WINDOW_RESIZABLE;
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
	wflags |= SDL_WINDOW_FULLSCREEN;
#endif
	v->win = SDL_CreateWindow("xspe", o->w, o->h, wflags);
	if (!v->win) {
		fprintf(stderr, "%s: SDL could not open a window: %s\n", prog, SDL_GetError());
		pick_done();
		SDL_Quit();
		ft_done();
		free(v);
		return NULL;
	}
	set_icon(v->win);
	v->cv.w = o->w, v->cv.h = o->h;
	if (scale_out)
		*scale_out = xp_scale(v, o->scale);
#ifdef SIGPIPE /* Windows has none: a pipe that closed is an error of the write */
	signal(SIGPIPE, SIG_IGN);
#endif
	return v;
}

void xp_close(XpView *v)
{
	if (v->pad)
		SDL_CloseGamepad(v->pad);
	free(v->own);
	if (v->win)
		SDL_DestroyWindow(v->win);
	pick_done();
	SDL_Quit();
	ft_done();
	free(v);
}

/* ---- the canvas on the window ---- */

int xp_begin(XpView *v)
{
	SDL_Surface *s = SDL_GetWindowSurface(v->win);
	v->surf = s;
	int w = s ? s->w : v->cv.w, h = s ? s->h : v->cv.h, resized = 0;
	if (w < 1)
		w = 1;
	if (h < 1)
		h = 1;
	int direct = s && s->w == w && s->h == h && s->format == SDL_PIXELFORMAT_XRGB8888 && s->pitch == w * 4 &&
		     !SDL_MUSTLOCK(s);
	if (w != v->cv.w || h != v->cv.h || !v->cv.px) {
		free(v->own);
		v->own = NULL;
		resized = 1;
	}
	if (direct) {
		v->cv.px = s->pixels;
	} else {
		if (!v->own)
			v->own = xmalloc((size_t)w * (size_t)h * 4);
		v->cv.px = v->own;
	}
	v->cv.w = w, v->cv.h = h;
	return resized;
}

void xp_present(XpView *v)
{
	SDL_Surface *s = v->surf;
	if (!s)
		return;
	if (v->cv.px != s->pixels) {
		SDL_Surface *f = SDL_CreateSurfaceFrom(v->cv.w, v->cv.h, SDL_PIXELFORMAT_XRGB8888, v->cv.px, v->cv.w * 4);
		if (f) {
			SDL_BlitSurface(f, NULL, s, NULL);
			SDL_DestroySurface(f);
		}
	}
	SDL_UpdateWindowSurface(v->win);
}

/* ---- the file dialogs ---- */

static SDL_Mutex *pick_lock;
static char pick_path[PATH_MAX];
static int pick_state; /* 1: a path, 2: cancelled, 3: an error */
static Uint32 pick_event;

static void pick_init(void)
{
	if (!pick_lock)
		pick_lock = SDL_CreateMutex();
	pick_event = SDL_RegisterEvents(1);
}

static void pick_done(void)
{
	if (pick_lock) {
		SDL_DestroyMutex(pick_lock);
		pick_lock = NULL;
	}
	pick_state = 0;
}

static void SDLCALL picked(void *user, const char *const *files, int filter)
{
	(void)user, (void)filter;
	if (!pick_lock)
		return;
	SDL_LockMutex(pick_lock);
	if (!files) {
		pick_state = 3;
		snprintf(pick_path, sizeof pick_path, "%s", SDL_GetError());
	} else if (!files[0]) {
		pick_state = 2;
	} else {
		pick_state = 1;
		snprintf(pick_path, sizeof pick_path, "%s", files[0]);
#ifdef _WIN32
		for (char *c = pick_path; *c; c++) /* the tree's paths have / between their names (win/winport.c) */
			if (*c == '\\')
				*c = '/';
#endif
	}
	SDL_UnlockMutex(pick_lock);
	SDL_Event e;
	SDL_zero(e);
	e.type = pick_event;
	SDL_PushEvent(&e);
}

void xp_pick(Fe *a, XpView *v, int folder)
{
	const char *start = a->pick_key[0] ? NULL : a->games[0] ? a->games : getenv("HOME");
	if (folder)
		SDL_ShowOpenFolderDialog(picked, NULL, v->win, start, false);
	else
		SDL_ShowOpenFileDialog(picked, NULL, v->win, NULL, 0, start, false);
}

int xp_pick_take(Fe *a)
{
	if (!pick_lock)
		return FE_PICK_NONE;
	char path[PATH_MAX];
	SDL_LockMutex(pick_lock);
	int st = pick_state;
	pick_state = 0;
	snprintf(path, sizeof path, "%s", pick_path);
	SDL_UnlockMutex(pick_lock);
	return fe_picked(a, st, path);
}

void xp_click(XpView *v, int x, int y)
{
	(void)v;
	SDL_Event e;
	SDL_zero(e);
	e.type = SDL_EVENT_MOUSE_MOTION;
	e.motion.x = (float)x, e.motion.y = (float)y;
	SDL_PushEvent(&e);
	SDL_zero(e);
	e.type = SDL_EVENT_MOUSE_BUTTON_DOWN;
	e.button.button = SDL_BUTTON_LEFT, e.button.down = true, e.button.x = (float)x, e.button.y = (float)y;
	SDL_PushEvent(&e);
	e.type = SDL_EVENT_MOUSE_BUTTON_UP;
	e.button.down = false;
	SDL_PushEvent(&e);
}

/* ---- the events, as xplat.h's ---- */

static int key_of(SDL_Keycode k, SDL_Keymod mod)
{
	switch (k) {
	case SDLK_LEFT: return K_LEFT;
	case SDLK_RIGHT: return K_RIGHT;
	case SDLK_UP: return K_UP;
	case SDLK_DOWN: return K_DOWN;
	case SDLK_PAGEUP: return K_PGUP;
	case SDLK_PAGEDOWN: return K_PGDN;
	case SDLK_HOME: return K_HOME;
	case SDLK_END: return K_END;
	case SDLK_RETURN:
	case SDLK_KP_ENTER:
	case SDLK_SPACE: return K_OK;
	case SDLK_ESCAPE:
	case SDLK_BACKSPACE:
	case SDLK_AC_BACK: return K_BACK;
	case SDLK_TAB: return (mod & SDL_KMOD_SHIFT) ? K_LEFT : K_RIGHT;
	}
	return -1;
}

static int button_of(int b)
{
	switch (b) {
	case SDL_GAMEPAD_BUTTON_DPAD_LEFT: return K_LEFT;
	case SDL_GAMEPAD_BUTTON_DPAD_RIGHT: return K_RIGHT;
	case SDL_GAMEPAD_BUTTON_DPAD_UP: return K_UP;
	case SDL_GAMEPAD_BUTTON_DPAD_DOWN: return K_DOWN;
	case SDL_GAMEPAD_BUTTON_LEFT_SHOULDER: return K_PGUP;
	case SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER: return K_PGDN;
	case SDL_GAMEPAD_BUTTON_SOUTH:
	case SDL_GAMEPAD_BUTTON_START: return K_OK;
	case SDL_GAMEPAD_BUTTON_EAST:
	case SDL_GAMEPAD_BUTTON_BACK: return K_BACK;
	}
	return -1;
}

/* SDL's event E as *X -> 1, or 0 when xmb does not take it */
static int take(XpView *v, const SDL_Event *e, XpEv *x)
{
	memset(x, 0, sizeof *x);
	switch (e->type) {
	case SDL_EVENT_QUIT:
	case SDL_EVENT_WINDOW_CLOSE_REQUESTED: x->type = XE_QUIT; return 1;
	case SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED: x->type = XE_SCALE; return 1;
	case SDL_EVENT_WINDOW_MOUSE_LEAVE: x->type = XE_LEAVE; return 1;
	case SDL_EVENT_KEY_DOWN:
		x->type = XE_KEY, x->key = key_of(e->key.key, e->key.mod);
		return x->key >= 0;
	case SDL_EVENT_MOUSE_BUTTON_DOWN:
		if (e->button.button == SDL_BUTTON_X1) {
			x->type = XE_KEY, x->key = K_BACK;
			return 1;
		}
		x->type = XE_DOWN, x->x = (int)e->button.x, x->y = (int)e->button.y;
		return e->button.button == SDL_BUTTON_LEFT;
	case SDL_EVENT_MOUSE_MOTION:
		x->type = XE_MOVE, x->x = (int)e->motion.x, x->y = (int)e->motion.y;
		return 1;
	case SDL_EVENT_MOUSE_BUTTON_UP:
		x->type = XE_UP, x->x = (int)e->button.x, x->y = (int)e->button.y;
		x->touch = e->button.which == SDL_TOUCH_MOUSEID;
		return e->button.button == SDL_BUTTON_LEFT;
	case SDL_EVENT_MOUSE_WHEEL:
		x->type = XE_WHEEL, x->wx = e->wheel.x, x->wy = e->wheel.y;
		return 1;
	case SDL_EVENT_GAMEPAD_ADDED:
		if (!v->pad)
			v->pad = SDL_OpenGamepad(e->gdevice.which);
		return 0;
	case SDL_EVENT_GAMEPAD_REMOVED:
		if (v->pad && SDL_GetGamepadID(v->pad) == e->gdevice.which) {
			SDL_CloseGamepad(v->pad);
			v->pad = NULL;
		}
		return 0;
	case SDL_EVENT_GAMEPAD_BUTTON_DOWN:
		x->type = XE_KEY, x->key = button_of(e->gbutton.button);
		return x->key >= 0;
	case SDL_EVENT_GAMEPAD_AXIS_MOTION: {
		/* the left stick as the arrows: one key each time it leaves the middle */
		int val = e->gaxis.value, dir = val > 20000 ? 1 : val < -20000 ? -1 : 0, key = -1;
		if (e->gaxis.axis == SDL_GAMEPAD_AXIS_LEFTX) {
			if (dir && dir != v->padx)
				key = dir > 0 ? K_RIGHT : K_LEFT;
			v->padx = dir;
		} else if (e->gaxis.axis == SDL_GAMEPAD_AXIS_LEFTY) {
			if (dir && dir != v->pady)
				key = dir > 0 ? K_DOWN : K_UP;
			v->pady = dir;
		}
		x->type = XE_KEY, x->key = key;
		return key >= 0;
	}
	default:
		if (pick_event && e->type == pick_event) {
			x->type = XE_PICKED;
			return 1;
		}
		return 0;
	}
}

int xp_poll(XpView *v, XpEv *x)
{
	SDL_Event e;
	while (SDL_PollEvent(&e))
		if (take(v, &e, x))
			return 1;
	return 0;
}

int xp_wait(XpView *v, XpEv *x, int ms)
{
	SDL_Event e;
	if (!SDL_WaitEventTimeout(&e, ms))
		return 0;
	return take(v, &e, x) || xp_poll(v, x);
}
