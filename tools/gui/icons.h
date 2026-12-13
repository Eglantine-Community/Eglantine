/* SPDX-License-Identifier: GPL-3.0-or-later
   icons.h: the icons of xmb's games (README.md, "The cross-bar GUI"). A game's icon comes from the extension of
   its file name only: the program never opens or reads a game's file. The icons are drawn in code, with
   rectangles and letters; there are no image files. */
#ifndef GUI_ICONS_H
#define GUI_ICONS_H

#include <stdint.h>

#include "draw.h"
#include "front.h"

/* the kinds and the extensions of game files: front.h (IC_*, GameExt, game_ext) */

/* the kind's words ("Disc image", "Package", ...) */
const char *icon_words(int kind);
/* the icon of KIND in R, with the extension EXT in capitals under the picture; T is 0 to 255, the highlight */
void icon_draw(Canvas *c, Rect r, int kind, const char *ext, int t);

#endif
