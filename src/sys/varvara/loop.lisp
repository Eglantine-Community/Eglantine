;;;; loop.lisp - Varvara's boot and frames: the ROM loaded, the reset vector, the console's input, the vectors of a frame.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Boot ([UXN11] main, system_boot): the memory and the devices cleared,
;;;; the screen 512 x 320, the ROM's bytes from #0100 (past 65280 bytes, on
;;;; into the next banks), Console/type 1 when there are arguments, and the
;;;; reset vector at #0100. Then, when the console's vector is set, each
;;;; argument's bytes reach it with type 2, each followed by a line feed,
;;;; type 3 between two arguments and 4 after the last ([VARVARA]
;;;; "Console": "no-queue(0), stdin(1), argument(2), argument-spacer(3),
;;;; end(4)").
;;;;
;;;; A frame (1/60 s): a vector cut by its slice (state.lisp) goes on first;
;;;; then the input's bytes (--input) reach the console's vector, type 1, a
;;;; slice of them a frame, and after the last a line feed with type 4 (once;
;;;; without --input at the first frame); then the controller, the mouse,
;;;; and the screen's vector; then the picture is shown.
;;;;
;;;; The run ends at the halt (System/state not 0 at a vector's end), its
;;;; exit status state's low 7 bits, or when no vector can run again
;;;; (VV-IDLE-P): no screen, controller or mouse vector, and the console's
;;;; input ended. That end comes after a frame (main.lisp), so a picture drawn
;;;; by the reset vector alone is shown.

(in-package :sys.varvara)

(declaim (type u8 *input-ended*))
(defparameter *input-ended* 0)

(defun vv-power-on ()
  (dotimes (i (* +uxn-banks+ #x10000)) (uxn-set-ram8 i 0))
  (uxn-reset *cpu*)
  (setq *insns* 0 *frames* 0 *vectors* 0 *halted* 0 *busy* 0 *input-ended* 0 *audio-notes* 0
        *screen-w* 0 *screen-h* 0 *rx* 0 *ry* 0 *ra* 0 *rmx* 0 *rmy* 0 *rma* 0 *rml* 0 *rdx* 0 *rdy* 0
        *key-buttons* 0 *mouse-last* 0)
  (dotimes (i 2) (file-reset i) (setf (aref *f-named* i) 0))
  (screen-colorize)
  (screen-resize 512 320)
  nil)

(defun vv-load-rom (h)
  "the ROM of host file H from #0100 -> its size, or -1 when it does not fit the 16 banks"
  (declare (type s32 h))
  (let ((size (host-file-size (wrap 32 h))))
    (if (or (< size 0) (> size (- (* +uxn-banks+ #x10000) #x100)))
        -1
        (progn (host-file-read (wrap 32 h) 0 (+ +uxn-ram+ #x100) (wrap 32 size))
               size))))

(defun console-in (c type)
  (declare (type u8 c type))
  (uxn-set-dev8 #x12 c)
  (uxn-set-dev8 #x17 type)
  (vv-eval (uxn-dev16 #x10))
  nil)

(defun vv-boot (has-args)
  "the reset vector, then the arguments to the console (host arguments from *ARG-FIRST*)"
  (declare (type u8 has-args))
  (uxn-set-dev8 #x17 has-args)
  (vv-eval #x100)
  ;; a reset vector longer than a slice ends before the arguments, as a vector ends before an event
  (loop (when (= *busy* 0) (return)) (vv-continue))
  (when (and (/= has-args 0) (/= (uxn-dev16 #x10) 0))
    (let ((i *arg-first*))
      (loop
        (let ((n (host-arg i +stage+ #xff00)))
          (when (<= n 0) (return))
          (dotimes (k n) (console-in (mem-read 8 (+ +stage+ k)) 2))
          (let ((last (<= (host-arg (+ i 1) +stage+ #xff00) 0)))
            (console-in 10 (if last 4 3))
            (when last (return)))
          (setq i (+ i 1))))))
  nil)

(defun console-frame ()
  (when (= *input-ended* 0)
    (if (and (>= *in-handle* 0) (< *in-at* *in-size*))
        (let ((n (min 4096 (- *in-size* *in-at*))))
          (host-file-read (wrap 32 *in-handle*) *in-at* +stage+ (wrap 32 n))
          ;; a byte whose vector runs past its slice is the last of the frame
          (let ((k 0))
            (declare (type u64 k))
            (loop (when (or (>= k n) (= *busy* 1) (= *halted* 1)) (return))
                  (console-in (mem-read 8 (+ +stage+ k)) 1)
                  (setq k (+ k 1)))
            (setq *in-at* (+ *in-at* k))))
        (progn
          (setq *input-ended* 1)
          (when (= *no-input-end* 0) (console-in 10 4)))))
  nil)

(defun vv-frame ()
  "a frame: the vector cut by a slice goes on, then the input, the controller, the mouse, the screen's vector"
  (if (= *busy* 1)
      (vv-continue)
      (progn
        (console-frame)
        (controller-frame)
        (mouse-frame)
        (vv-eval (uxn-dev16 #x20))))
  (when (= *busy* 0)
    (setq *frames* (+ *frames* 1))
    (picture-frame-end *frames* 1 vv-show *hash-every* vv-frame-hash (vv-size)))
  nil)

(defun vv-idle-p ()
  "no vector can run again"
  (and (= *busy* 0) (= *input-ended* 1)
       (= (uxn-dev16 #x20) 0) (= (uxn-dev16 #x80) 0) (= (uxn-dev16 #x90) 0)))

(defun vv-exit-code () (logand (uxn-dev8 #x0f) #x7f))
