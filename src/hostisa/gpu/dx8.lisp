;;;; dx8.lisp - Direct3D 8 (XSPE_GPU=dx8, Windows 98's DirectX 8.1) as the frame's command ISA: declared and measured.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hostisa.md. Direct3D 8 is a host-only API (no guest of ours speaks it): its calls are this table. The
;;;; device is d3d8.dll's, loaded at run time; a window of win_gdi's (src/hostisa/window/win_gdi.lisp) is its device
;;;; window. Declared only: no resolute drives it yet, and XSPE_GPU does not take dx8 (docs/hostisa.md, "The back
;;;; ends"). Its draws are to come from the abstract graphics state (src/core/gfx.lisp) matched onto D3D8's
;;;; fixed-function stages by the shared matcher (src/isel/prove.lisp CONFIG-MATCH), not from a pair of a guest's.
;;;;
;;;; The costs: tests/hostisa/d3d8cal.c, on the D600 (Pentium M 1.4 GHz, Intel 855GM, ialmdd.dll, Windows 98 SE,
;;;; DirectX 8.1, its display 1024 x 768 at 32 bits, D3DFMT_X8R8G8B8), 2026-12-14: means and the 99th percentile of
;;;; 200, ns. Windowed, a lockable back buffer of the picture's size, D3DSWAPEFFECT_COPY:
;;;;   lock-copy  240 x 160 into the back buffer 361140 (p99 373791); 640 x 480 3796811 (3944921)
;;;;   present    240 x 160 to 240 x 160 212528 (218744); to 480 x 320 1214582 (1235354); 640 x 480 1:1 2021082
;;;;              (2052498): a blit to the primary surface, about 6 ns a pixel of the window, the GDI's price
;;;;   the show   lock-copy then present, 240 x 160 at 2x: 1376854 (1445717), against StretchBlt's 571989
;;;; A textured quad (a 256 x 256 managed texture, DrawPrimitiveUP, Present 1:1 at 480 x 320): 2010564 (2042442);
;;;; the same full-screen, 640 x 480 exclusive, Present a flip: 3658324 (p99 29731474). On this machine no way of
;;;; D3D8 shows a picture made on the CPU for less than the GDI does; what it can win is the drawing itself.

(in-package :isel)

(defhostisa d3d8
  :row ("XSPE_GPU" "dx8")
  :clock :monotonic
  :presents t
  :resources ((device :queue) (back :surface) (tex :slots 1))
  :scanout (:issue ("lock-rect" "present")))

(defhostcmd d3d8 lock-rect
  :kind :sync :writes (back)
  :cost (:cpu 361140 :p99 373791))             ; GetBackBuffer, LockRect, 240 x 160 rows, UnlockRect (d3d8cal)

(defhostcmd d3d8 present
  :kind :sync :reads (back)
  :cost (:cpu 1214582 :p99 1235354))           ; Present, windowed, 240 x 160 to 480 x 320 (d3d8cal)

(defhostcmd d3d8 draw-quad
  :kind :work :reads (tex) :writes (back)
  :cost (:cpu 2010564 :p99 2042442))           ; texture LockRect, one DrawPrimitiveUP quad, Present 1:1 (d3d8cal)
