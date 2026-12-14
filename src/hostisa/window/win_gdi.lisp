;;;; win_gdi.lisp - the win_gdi window back end (XSPE_WINDOW_HOST=win_gdi) showing a picture in memory: the GDI alone.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hostisa.md. window/winwin.c with CTIL_WINDOW_GDI, Windows 95's calls (Windows 98's host): the picture is a
;;;; DIB section [W32-DIB], and win_pic_show is StretchBlt to the window's DC and GdiFlush, a strict primitive that
;;;; returns when the copy is done. The GDI has no vblank and Windows 98 no compositor: no wait, no stamp; the
;;;; schedule paces (the :pace anchor). The pump's poll is PeekMessageA on the pump thread (the window's messages are
;;;; read there, never on the run's thread: win_pump only posts).
;;;;
;;;; The costs: tests/hostisa/gdical.c, on the D600 (Pentium M 1.4 GHz, Windows 98 SE, its display 1024 x 768 at 32
;;;; bits), 2026-12-14: means and the 99th percentile of 300, ns. A 240 x 160 picture to a client area of 240 x 160
;;;; 189745 (p99 198629); to 480 x 320 571989 (596724); 640 x 480 to 640 x 480 2085052 (2350022): the price follows
;;;; the window's pixels, about 6 ns a pixel. :cost is the 2x show of the GBA's picture, a window's usual size; a
;;;; display of 16 or 24 bits adds a conversion on each show, not measured here.

(in-package :isel)

(defhostisa win-gdi
  :row ("XSPE_WINDOW_HOST" "win_gdi")
  :clock :monotonic
  :shows-picture t
  :resources ((dib :surface))
  :scanout (:poll peek-message :issue stretch-blt))

(defhostcmd win-gdi stretch-blt
  :kind :sync :reads (dib)
  :cost (:cpu 571989 :p99 596724))             ; StretchBlt + GdiFlush, 240 x 160 to 480 x 320 (gdical, above)

(defhostcmd win-gdi peek-message
  :kind :poll
  :cost (:cpu 3899 :p99 6705))                 ; PeekMessageA, none there (gdical)
