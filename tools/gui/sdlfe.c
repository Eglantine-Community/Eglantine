/* SPDX-License-Identifier: GPL-3.0-or-later
   sdlfe.c: the SDL parts that dumb.c and xmb.c share (sdlfe.h). */
#include "port.h"
#include "sdlfe.h"
#include "cmk.h"
#include "ftext.h"

#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef GUI_HAVE_ICON
#include "xspe_icon.h"
#endif

double sv_now(void) { return (double)SDL_GetTicks() / 1000.0; }

int sv_hot_at(const SvHot *hot, int from, int n, int x, int y)
{
	for (int i = n - 1; i >= from; i--)
		if (sv_inside(hot[i].r, x, y))
			return hot[i].id;
	return 0;
}

double sv_scale(SDL_Window *win, double override_scale)
{
	if (override_scale > 0)
		return override_scale;
	double s = win ? SDL_GetWindowDisplayScale(win) : 1.0;
	return s > 0 ? s : 1.0;
}

Rect sv_safe_area(const SdlView *v)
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

void sv_set_icon(SDL_Window *win)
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

int sv_open(SdlView *v, const SvArgs *o, const char *prog, int gamepad, double *scale_out)
{
	char err[2048];
	if (ft_init(o->font, err, sizeof err)) {
		fprintf(stderr, "%s: %s\n", prog, err);
		return -1;
	}
	/* no _NET_WM_BYPASS_COMPOSITOR on X11: KWin suspends compositing while such a window is open and flashes black on close */
	SDL_SetHint(SDL_HINT_VIDEO_X11_NET_WM_BYPASS_COMPOSITOR, "0");
	/* --shot draws without the user's display: SDL's offscreen driver, unless SDL_VIDEODRIVER names one */
	if (o->shot && !getenv("SDL_VIDEODRIVER"))
		SDL_SetHint(SDL_HINT_VIDEO_DRIVER, "offscreen");
	if (!SDL_Init(SDL_INIT_VIDEO)) {
		fprintf(stderr, "%s: SDL could not open the screen: %s\n", prog, SDL_GetError());
		ft_done();
		return -1;
	}
	if (gamepad && !o->shot && !SDL_InitSubSystem(SDL_INIT_GAMEPAD))
		fprintf(stderr, "%s: no gamepads: %s\n", prog, SDL_GetError());
	sv_pick_init();
	Uint32 wflags = SDL_WINDOW_RESIZABLE;
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
	wflags |= SDL_WINDOW_FULLSCREEN;
#endif
	v->win = SDL_CreateWindow("xspe", o->w, o->h, wflags);
	if (!v->win) {
		fprintf(stderr, "%s: SDL could not open a window: %s\n", prog, SDL_GetError());
		sv_pick_done();
		SDL_Quit();
		ft_done();
		return -1;
	}
	sv_set_icon(v->win);
	if (scale_out)
		*scale_out = sv_scale(v->win, o->scale);
#ifdef SIGPIPE /* Windows has none: a pipe that closed is an error of the write */
	signal(SIGPIPE, SIG_IGN);
#endif
	return 0;
}

void sv_close(SdlView *v)
{
	free(v->own);
	free(v->prev);
	v->own = v->prev = NULL;
	v->prev_w = v->prev_h = 0;
	if (v->win) {
		SDL_DestroyWindow(v->win);
		v->win = NULL;
	}
	sv_pick_done();
	SDL_Quit();
	ft_done();
}

/* ---- the canvas on the window ---- */

int sv_begin(SdlView *v, SDL_Surface **sp)
{
	SDL_Surface *s = SDL_GetWindowSurface(v->win);
	*sp = s;
	int w = s ? s->w : v->cv.w, h = s ? s->h : v->cv.h, resized = 0;
	if (w < 1)
		w = 1;
	if (h < 1)
		h = 1;
	int direct = s && s->w == w && s->h == h && s->format == SDL_PIXELFORMAT_XRGB8888 && s->pitch == w * 4 &&
		     !SDL_MUSTLOCK(s);
	if (w != v->cv.w || h != v->cv.h) {
		free(v->prev);
		v->prev = NULL;
		v->prev_w = v->prev_h = 0;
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

void sv_snapshot(SdlView *v)
{
	if (!v->cv.px || v->cv.w <= 0 || v->cv.h <= 0)
		return;
	size_t bytes = (size_t)v->cv.w * (size_t)v->cv.h * sizeof *v->cv.px;
	if (!v->prev || v->prev_w != v->cv.w || v->prev_h != v->cv.h) {
		free(v->prev);
		v->prev = xmalloc(bytes);
		v->prev_w = v->cv.w, v->prev_h = v->cv.h;
	}
	memcpy(v->prev, v->cv.px, bytes);
}

void sv_present(SdlView *v, SDL_Surface *s)
{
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

int sv_shot_write(const Canvas *c, const char *path, const char *prog)
{
	if (cv_write_ppm(c, path)) {
		fprintf(stderr, "%s: cannot write %s\n", prog, path);
		return 1;
	}
	return 0;
}

/* ---- the file dialogs ---- */

static SDL_Mutex *pick_lock;
static char pick_path[PATH_MAX];
static int pick_state; /* 1: a path, 2: cancelled, 3: an error */
static Uint32 pick_event;

void sv_pick_init(void)
{
	if (!pick_lock)
		pick_lock = SDL_CreateMutex();
	pick_event = SDL_RegisterEvents(1);
}

void sv_pick_done(void)
{
	if (pick_lock) {
		SDL_DestroyMutex(pick_lock);
		pick_lock = NULL;
	}
	pick_state = 0;
}

Uint32 sv_pick_event(void) { return pick_event; }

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

void sv_pick(Fe *a, SDL_Window *win, int folder)
{
	const char *start = a->pick_key[0] ? NULL : a->games[0] ? a->games : getenv("HOME");
	if (folder)
		SDL_ShowOpenFolderDialog(picked, NULL, win, start, false);
	else
		SDL_ShowOpenFileDialog(picked, NULL, win, NULL, 0, start, false);
}

int sv_pick_take(Fe *a)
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

void sv_click(int x, int y)
{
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

void sv_choose_default(Fe *f)
{
	if (f->cur >= 0)
		return;
	for (int i = 0; i < f->nmach; i++)
		if (!f->machs[i].refused[0]) {
			fe_choose(f, i);
			return;
		}
}

/* ---- the command line ---- */

static void usage(FILE *f, const char *prog, const char *screens, const char *dialogs)
{
	fprintf(f,
		"usage: %s [--src DIR] [--games DIR] [--conf FILE] [--font FILE] [--scale F]   the window (SDL 3)\n"
		"       %s --shot FILE.ppm [--screen %s] [--machine M]\n"
		"           [--mode M] [--more] [--dialog %s] [--game N] [--log FILE] [--size WxH]\n"
		"           [--click X,Y]... [--key NAME]... [--wait MS] [--dump FILE]   the window drawn into a PPM\n"
		"           file (SDL's offscreen driver unless SDL_VIDEODRIVER says another): the presses and the keys\n"
		"           in turn, then WAIT ms (400). --dump FILE (xmb): what the screen shows, as text\n"
		"       %s --build MACHINE [MODE] [--src DIR] [--out DIR] [--jobs N] [--vk-limits spec|device]\n"
		"           [-D NAME=VALUE]...   the build without a window, as gui --build\n"
		"       %s --accuracy MACHINE [MODE] [--src DIR]   print the accuracy preset and CMake options\n"
		"       %s --sync [ensure|clone|update|status] [--src DIR] [--url URL] [--branch NAME]   sync sources\n"
		"       %s --machine-options MACHINE FEATURES   the console's own options, read from its description\n"
		"       %s --options MACHINE [MODE] [--format lh|gui|panel]   the build's options, as gui --options\n"
		"       %s -P SCRIPT | -E COMMAND...   the build's own `cmake -P` and `cmake -E`\n"
		"The source tree is --src, else the working folder or one above it that has src/sys, else ./src or\n"
		"<program>/src (auto-cloned when libgit2 is built in), else the tree the program was built in.\n"
		"The games folder is --games, else the one chosen last time.\n"
		"The choices are kept in --conf FILE, else $XDG_CONFIG_HOME/xspe/%s.cfg (~/.config/xspe/%s.cfg).\n"
		"--shot reads them only from --conf, and never writes them.\n",
		prog, prog, screens, dialogs, prog, prog, prog, prog, prog, prog, prog, prog);
}

int sv_args(int argc, char **argv, const char *prog, const char *screens, const char *dialogs, SvArgs *o)
{
	self_path(argv[0], o->self, sizeof o->self);
	/* the build calls this program as cmake: -P SCRIPT, -E COMMAND, and -DNAME=VALUE... -P SCRIPT (as gui) */
	if (argc > 1 && argv[1][0] == '-' && argv[1][1] && strchr("DPE", argv[1][1]))
		return cmk_main(argc, argv, o->self);
	const char *out = NULL, *vk = "spec", *optfmt = NULL, *mopt_m = NULL, *mopt_f = NULL;
	const char *sync_act = NULL, *sync_url = NULL, *sync_branch = NULL, *acc_m = NULL, *acc_mode = NULL;
	int build = 0, jobs = 0, vkset = 0, ndefs = 0;
	if (!o->w)
		o->w = 1280, o->h = 760;
	o->wait_ms = 400;
	int rc = -1;
	const char **defs = calloc((size_t)argc + 1, sizeof *defs);
	for (int i = 1; i < argc; i++) {
		const char *s = argv[i];
		int more_args = i + 1 < argc;
		if (!strcmp(s, "--help") || !strcmp(s, "-h")) {
			usage(stdout, prog, screens, dialogs);
			rc = 0;
			goto out;
		} else if (!strcmp(s, "--src") && more_args) {
			o->src = argv[++i];
		} else if (!strcmp(s, "--out") && more_args) {
			out = argv[++i];
		} else if (!strcmp(s, "--jobs") && more_args) {
			jobs = atoi(argv[++i]);
		} else if (!strcmp(s, "--vk-limits") && more_args) {
			vk = argv[++i], vkset = 1;
		} else if (!strncmp(s, "-D", 2) && (s[2] || more_args)) {
			const char *d = s[2] ? s + 2 : argv[++i];
			if (!strchr(d, '=')) {
				fprintf(stderr, "%s: -D wants NAME=VALUE, not %s\n", prog, d);
				rc = 2;
				goto out;
			}
			defs[ndefs++] = d;
		} else if (!strcmp(s, "--build") && more_args) {
			build = 1;
			o->machine = argv[++i];
			if (i + 1 < argc && argv[i + 1][0] != '-')
				o->mode = argv[++i];
		} else if (!strcmp(s, "--machine-options") && i + 2 < argc) {
			mopt_m = argv[++i];
			mopt_f = argv[++i];
		} else if (!strcmp(s, "--accuracy") && more_args) {
			acc_m = argv[++i];
			if (i + 1 < argc && argv[i + 1][0] != '-')
				acc_mode = argv[++i];
		} else if (!strcmp(s, "--sync")) {
			if (i + 1 < argc && argv[i + 1][0] != '-')
				sync_act = argv[++i];
			else
				sync_act = "ensure";
		} else if (!strcmp(s, "--url") && more_args) {
			sync_url = argv[++i];
		} else if (!strcmp(s, "--branch") && more_args) {
			sync_branch = argv[++i];
		} else if (!strcmp(s, "--options") && more_args) {
			/* the build's options, as gui --options (the GPU back ends of More are read so) */
			build = 2;
			o->machine = argv[++i];
			if (i + 1 < argc && argv[i + 1][0] != '-')
				o->mode = argv[++i];
			optfmt = optfmt ? optfmt : "lh";
			vkset = vkset ? vkset : 2;
		} else if (!strcmp(s, "--format") && more_args) {
			optfmt = argv[++i];
		} else if (!strcmp(s, "--conf") && more_args) {
			o->conf = argv[++i];
		} else if (!strcmp(s, "--games") && more_args) {
			o->games = argv[++i];
		} else if (!strcmp(s, "--font") && more_args) {
			o->font = argv[++i];
		} else if (!strcmp(s, "--scale") && more_args) {
			o->scale = atof(argv[++i]);
		} else if (!strcmp(s, "--shot") && more_args) {
			o->shot = argv[++i];
		} else if (!strcmp(s, "--screen") && more_args) {
			o->screen = argv[++i];
		} else if (!strcmp(s, "--machine") && more_args) {
			o->machine = argv[++i];
		} else if (!strcmp(s, "--mode") && more_args) {
			o->mode = argv[++i];
		} else if (!strcmp(s, "--more")) {
			o->more = 1;
		} else if (!strcmp(s, "--dialog") && more_args) {
			o->dialog = argv[++i];
		} else if (!strcmp(s, "--game") && more_args) {
			o->game = atoi(argv[++i]);
		} else if (!strcmp(s, "--log") && more_args) {
			o->logp = argv[++i];
		} else if (!strcmp(s, "--wait") && more_args) {
			o->wait_ms = atoi(argv[++i]);
		} else if (!strcmp(s, "--click") && more_args) {
			if (o->nclick < SV_MAXCLICK &&
			    sscanf(argv[++i], "%d,%d", &o->click_xy[2 * o->nclick], &o->click_xy[2 * o->nclick + 1]) == 2) {
				if (o->nstep < (int)(sizeof o->step / sizeof o->step[0]))
					o->step[o->nstep++] =
						(SvStep){o->click_xy[2 * o->nclick], o->click_xy[2 * o->nclick + 1], NULL};
				o->nclick++;
			}
		} else if (!strcmp(s, "--key") && more_args) {
			if (o->nstep < (int)(sizeof o->step / sizeof o->step[0]))
				o->step[o->nstep++] = (SvStep){0, 0, argv[i + 1]};
			i++;
		} else if (!strcmp(s, "--dump") && more_args) {
			o->dump = argv[++i];
		} else if (!strcmp(s, "--size") && more_args) {
			if (sscanf(argv[++i], "%dx%d", &o->w, &o->h) != 2 || o->w < 320 || o->h < 240) {
				fprintf(stderr, "%s: --size wants WxH, at least 320x240\n", prog);
				rc = 2;
				goto out;
			}
		} else {
			fprintf(stderr, "%s: %s is not an option here\n", prog, s);
			usage(stderr, prog, screens, dialogs);
			rc = 2;
			goto out;
		}
	}
	if (o->dump && !o->shot)
		o->shot = ""; /* the run of --shot, with no picture written */
	if (o->src) {
		if (resolve_src_path(o->src, o->srcbuf, sizeof o->srcbuf) < 0) {
			fprintf(stderr, "%s: %s: %s\n", prog, o->src, strerror(errno));
			rc = 1;
			goto out;
		}
	} else {
		default_src_for(o->self, o->srcbuf, sizeof o->srcbuf);
	}
	if (sync_act) {
		rc = front_sync(sync_act, sync_url, o->srcbuf, sync_branch);
		goto out;
	}
	if (acc_m) {
		if (!is_tree(o->srcbuf)) {
			fprintf(stderr, "%s: %s is not an xspe source tree (no CMakeLists.txt and src/sys): give --src\n",
				prog, o->srcbuf);
			rc = 1;
			goto out;
		}
		rc = front_accuracy_report(o->srcbuf, acc_m, acc_mode);
		goto out;
	}
	if (mopt_m) {
		rc = front_machine_options(o->srcbuf, mopt_m, mopt_f);
		goto out;
	}
	if (build) {
		if (!is_tree(o->srcbuf)) {
			fprintf(stderr, "%s: %s is not an xspe source tree (no CMakeLists.txt and src/sys): give --src\n",
				prog, o->srcbuf);
			rc = 1;
			goto out;
		}
		rc = front_build(o->self, o->srcbuf, o->machine, o->mode, out, jobs, vk, vkset, 0, defs,
				 build == 2 ? optfmt : NULL);
	}
out:
	free(defs);
	return rc;
}
