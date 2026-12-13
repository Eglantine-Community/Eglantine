/* SPDX-License-Identifier: GPL-3.0-or-later
   sdlfe.h: what the two SDL front ends (dumb.c, xmb.c) share and front.c cannot hold, because it is SDL's: the
   canvas on the window, the file dialogs, the presses of --shot, and the command line with its tools (--build,
   --options, -P, -E, --machine-options). */
#ifndef GUI_SDLFE_H
#define GUI_SDLFE_H

#include "draw.h"
#include "front.h"

#include <SDL3/SDL.h>

/* the canvas onto the window: SDL's window surface when it is 32-bit XRGB (no copy), else its own pixels and a
   blit. PREV: the last picture, allocated lazily by sv_snapshot for a cross-screen fade */
typedef struct {
	SDL_Window *win;
	Canvas cv;
	uint32_t *own, *prev;
	int prev_w, prev_h;
} SdlView;

/* a hit-test rectangle recorded during a frame */
typedef struct {
	int id;
	Rect r;
} SvHot;

/* the command line of an SDL front end */
enum { SV_MAXCLICK = 16 };

/* a step of --shot or --dump, in the order of the command line: a press at (X, Y), or a key (KEY: its name) */
typedef struct {
	int x, y;
	const char *key;
} SvStep;

typedef struct {
	const char *src, *shot, *games, *font, *logp, *screen, *dialog, *machine, *mode, *conf, *dump;
	int w, h, wait_ms, more, game, nclick, click_xy[2 * SV_MAXCLICK];
	int nstep;
	SvStep step[SV_MAXCLICK * 4]; /* --click and --key, in turn (xmb) */
	double scale;
	char srcbuf[PATH_MAX], self[PATH_MAX];
} SvArgs;

/* seconds since SDL started, point-in-rect test, and reverse hit-test over HOT[from..n) */
double sv_now(void);
static inline int sv_inside(Rect r, int x, int y)
{
	return x >= r.x && y >= r.y && x < r.x + r.w && y < r.y + r.h;
}
int sv_hot_at(const SvHot *hot, int from, int n, int x, int y);

/* start FreeType, SDL 3 (video, plus gamepads when GAMEPAD && !o->shot), file dialogs, window, icon and scale.
   0 on success, -1 on failure (reason printed to stderr, partial state cleaned up) */
int sv_open(SdlView *v, const SvArgs *o, const char *prog, int gamepad, double *scale_out);
/* free buffers, destroy window, quit SDL and FreeType */
void sv_close(SdlView *v);
/* the window's scale (OVERRIDE when > 0, else SDL's display scale, clamped to 1) */
double sv_scale(SDL_Window *win, double override_scale);
/* the window's safe area (a phone's notch and bars), or the full canvas when unavailable */
Rect sv_safe_area(const SdlView *v);

/* the canvas for the next picture, and the window's surface (NULL: none) -> 1 when its size changed */
int sv_begin(SdlView *v, SDL_Surface **sp);
/* copy the current canvas into v->prev for a screen-fade transition */
void sv_snapshot(SdlView *v);
void sv_present(SdlView *v, SDL_Surface *s);
/* write C as a PPM to PATH, printing an error for PROG on failure -> 0 or 1 */
int sv_shot_write(const Canvas *c, const char *path, const char *prog);
/* set the window's icon from dist/mascot.svg when built with GUI_HAVE_ICON */
void sv_set_icon(SDL_Window *win);

/* the file dialogs answer on their own thread, maybe: the answer waits for the loop, which gets the event
   sv_pick_event() and calls sv_pick_take */
void sv_pick_init(void);
void sv_pick_done(void);
Uint32 sv_pick_event(void);
/* the dialog for a->pick_key: a folder (FOLDER) or a file; for the games (pick_key "") it starts in their folder */
void sv_pick(Fe *a, SDL_Window *win, int folder);
/* the answer, given to fe_picked -> FE_PICK_* */
int sv_pick_take(Fe *a);

/* a press of the left button at (X, Y), as --click makes it */
void sv_click(int x, int y);
/* if no console is chosen yet, pick the first finished one */
void sv_choose_default(Fe *f);

/* PROG's command line: the window's options into O -> -1, or the exit status when it was a tool's (the build,
   the options, cmake -P/-E, --machine-options, --help) or wrong. SCREENS: the names of --screen, DIALOGS: those
   of --dialog, for --help. W, H: the size of the window when --size does not give one */
int sv_args(int argc, char **argv, const char *prog, const char *screens, const char *dialogs, SvArgs *o);

#endif
