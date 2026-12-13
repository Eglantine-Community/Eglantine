/* SPDX-License-Identifier: GPL-3.0-or-later
   plat.h: the GUI's back ends, what the window needs of a system: a screen to show the picture on, and the
   keyboard, the mouse and the time. vga.c is the one back end, MS-DOS's under a DPMI host (DJGPP: mode 13h,
   320x200 in 256 colours); the X11 and Win32 ones went when xmb became the GUI. */
#ifndef GUI_PLAT_H
#define GUI_PLAT_H

#include "draw.h"

/* the keys the GUI reads beside the characters */
enum {
	K_NONE,
	K_LEFT = 0x100,
	K_RIGHT,
	K_UP,
	K_DOWN,
	K_HOME,
	K_END,
	K_PGUP,
	K_PGDN,
	K_BACKSPACE,
	K_DELETE,
	K_RETURN,
	K_TAB,
	K_ESCAPE
};

enum { EV_NONE, EV_PRESS, EV_RELEASE, EV_MOTION, EV_WHEEL, EV_KEY, EV_RESIZE, EV_EXPOSE, EV_QUIT };

typedef struct {
	int type;
	int x, y;     /* EV_PRESS, EV_RELEASE, EV_MOTION, EV_WHEEL */
	int dir;      /* EV_WHEEL: -1 up, 1 down */
	int key;      /* EV_KEY: a K_ code, or 0 for text alone */
	char text[8]; /* EV_KEY: the characters typed */
	int ntext;
	int w, h;     /* EV_RESIZE */
} Ev;

typedef struct Plat Plat;

/* the screen: a window W x H (X11), or the VGA mode (DOS, which sets *w and *h to its own); NULL with the reason
   on stderr when there is none */
Plat *plat_open(int *w, int *h, const char *title);
/* R of the picture onto the screen */
void plat_present(Plat *p, const Canvas *c, Rect r);
/* wait up to TIMEOUT ms (-1: no limit) for an event or for one of the NFDS descriptors to be readable: 1 with
   *ev set, 0 on a timeout or a descriptor (ready[i] set for each readable one) */
int plat_wait(Plat *p, const int *fds, int nfds, int timeout_ms, Ev *ev, int *ready);
/* the descriptor of the display's connection, for children not to keep (-1: none) */
int plat_fd(Plat *p);
void plat_close(Plat *p);
/* 0 while the window is not shown (iconified): nothing to animate */
int plat_visible(Plat *p);
/* the screen's own font, 8 rows a character for the characters 0 to 127, or NULL to keep font.h's */
const unsigned char *plat_font8(Plat *p);
/* a picture of few colours: the screen's palette (256 entries, 0x00RRGGBB), or NULL for true colour */
const uint32_t *plat_palette(Plat *p);

#endif
