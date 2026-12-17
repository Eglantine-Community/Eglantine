;;;; dispmem.lisp - display memory shown in place: the window samples a display buffer in guest memory, no copy.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; HOST-FMEM-DISPLAY (src/core/mem.lisp) and HOST-SCR-GUEST (src/present/vdhosts.lisp), lowered to C on the unix
;;;; resolute with the screen resolute and the wayland_raw window, against the test's own server
;;;; (tests/window/dispmem.cmake: tests/window/wayland.c's server, never the session's compositor). The program
;;;; declares 1 MiB at 10000000h its display memory, writes two display buffers of 64 x 32 X8R8G8B8 (the bytes X R G
;;;; B, DRM_FORMAT_BGRX8888) with rows of 256 bytes, and shows each in place. Then it writes buffer 0 again with
;;;; other pixels and shows it again: the server must see the new pixels in the buffer it imported the first time,
;;;; which only the guest's own pages can give it. The server checks every pixel (wayland.c, check_picture).
;;;; A show of a buffer that the window holds still is refused (HOST-SCR-GUEST-HELD says when it is given back).
;;;; The program's exit status is 1 when a show was not in place, or a held buffer was shown.
(in-package :core)

(defhost host-scr-open ((width u32) (height u32) (mode u32)) s32 -2)
(defhost host-scr-guest ((ea u32) (width u32) (height u32) (pitch u32) (fourcc u32) (buf u32)) s32 0)
(defhost host-scr-guest-held ((buf u32)) s32 0)
(defhost host-scr-poll () s32 0)
(defhost host-scr-close () nil nil)
(defhost host-sleep-usec ((us u64)) nil nil)

(defconstant +disp+ #x10000000)
(defconstant +buf0+ #x10001000)
(defconstant +buf1+ #x10003000)
(defconstant +bx24+ #x34325842)

(defun show (what v)
  (declare (type (signed-byte 32) v))
  (host-write-string what)
  (host-write-string " ")
  (host-write-dec v)
  (host-newline))

(defun paint (ea k)
  "a display buffer of 64 x 32 at EA, rows of 256 bytes: pixel (x, y) the bytes 0, x+K, y, x^y"
  (declare (type u32 ea k))
  (dotimes (y 32)
    (dotimes (x 64)
      (mem-write 32 (+ ea (* y 256) (* x 4))
                 (logior (ash (logand (+ x k) 255) 16) (ash y 8) (logand (logxor x y) 255)) :be))))

(defun show-when-free (ea buf)
  "display buffer BUF shown in place once the window gave it back, the window's events read between tries -> 1"
  (declare (type u32 ea buf))
  (let ((r 0))
    (declare (type (signed-byte 32) r))
    (dotimes (i 400)
      (when (= r 0)
        (host-scr-poll)
        (setq r (host-scr-guest ea 64 32 256 +bx24+ buf))
        (when (= r 0) (host-sleep-usec 2000))))
    r))

(define-entry main "main" ()
  (host-fmem-display +disp+ #x100000)
  (paint +buf0+ 0)
  (paint +buf1+ 16)
  (show "open" (host-scr-open 64 32 1))
  (let ((a (show-when-free +buf0+ 0)) (b (show-when-free +buf1+ 1)) (c 0) (d 0))
    (declare (type (signed-byte 32) a b c d))
    (show "buffer 0 in place" a)
    (show "buffer 1 in place" b)
    ;; buffer 0 again, other pixels, once the window gave it back (as a game waits for the flip): the window must
    ;; give it back, the next buffer shown
    (dotimes (i 400)
      (when (= (host-scr-guest-held 0) 1) (host-sleep-usec 2000)))
    (show "buffer 0 held after the wait" (host-scr-guest-held 0))
    (paint +buf0+ 32)
    (setq c (show-when-free +buf0+ 0))
    (show "buffer 0 again in place" c)
    ;; buffer 0 at once again: the window holds it (it gives a buffer back when the next one is shown), so it is not
    ;; shown in place: the caller would copy it
    (setq d (host-scr-guest +buf0+ 64 32 256 +bx24+ 0))
    (show "buffer 0 shown while held" d)
    (dotimes (i 20) (host-scr-poll) (host-sleep-usec 2000))
    (host-scr-close)
    (host-exit-status (if (and (= a 1) (= b 1) (= c 1) (= d 0)) 0 1))))

#-ctil (main)
