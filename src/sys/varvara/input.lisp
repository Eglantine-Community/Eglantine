;;;; input.lisp - Varvara's Controller and Mouse devices, from the host's pad, keyboard and pointer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [VARVARA] "Controller" (#x80): #x82 button, the buttons held: #x01 A,
;;;; #x02 B, #x04 Select, #x08 Start, #x10 Up, #x20 Down, #x40 Left, #x80
;;;; Right; #x83 key, the character of a key pressed, 0 again after the
;;;; vector ran ("The key port is set to zero after the vector is called").
;;;; The vector runs at each change of the buttons and at each key.
;;;;
;;;; The buttons are the host pad's (port 0: cross A, circle B, select,
;;;; start, the directions) and the keys [UXN11] gives them (get_button):
;;;; left Ctrl A, Alt B, left Shift Select, Home Start, the arrows. A key's
;;;; character is its ASCII on a US layout, with Shift (*our choice*: the
;;;; host gives HID usages, [HID-UT]), Enter #x0d, Tab #x09, Backspace #x08,
;;;; Escape #x1b and Delete #x7f. The buttons are read once a frame, so two
;;;; changes in one frame are one.
;;;;
;;;; [VARVARA] "Mouse" (#x90): #x92 x, #x94 y, #x96 state (bit 0 the left
;;;; button, bit 2 the right one). The host's pointer is its touch
;;;; (host-pointer): panel 0 the left button, panel 1 the right one, and a
;;;; position only while a button is held, scaled to the screen. The vector
;;;; runs once a frame when the position or the state changed. Moves with no
;;;; button and the scroll (#x9a, #x9c) are not given (README.md).

(in-package :sys.varvara)

(declaim (type u8 *key-buttons*) (type u64 *mouse-last*))
(defparameter *key-buttons* 0)          ; the buttons the keyboard holds
(defparameter *mouse-last* 0)           ; the last frame's state and position

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; HID usages 04h-38h ([HID-UT] page 7) as US characters, unshifted and shifted
  (defparameter *usage-chars*
    '((#x04 "abcdefghijklmnopqrstuvwxyz" "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
      (#x1e "1234567890" "!@#$%^&*()")
      (#x2c " -=[]\\" " _+{}|")
      (#x33 ";'`,./" ":\"~<>?")))
  (defun usage-table (shifted)
    (let ((v (make-list 128 :initial-element 0)))
      (dolist (e *usage-chars*)
        (loop for c across (if shifted (third e) (second e)) for u from (first e)
              do (setf (nth u v) (char-code c))))
      (setf (nth #x28 v) #x0d (nth #x29 v) #x1b (nth #x2a v) #x08 (nth #x2b v) #x09 (nth #x4c v) #x7f)
      v)))

(defmacro def-usage-table (name shifted)
  `(progn (defparameter ,name (make-array 128 :element-type 'u8 :initial-contents ',(usage-table shifted)))
          (declaim (type (simple-array u8 (128)) ,name))))
(def-usage-table *usage-plain* nil)
(def-usage-table *usage-shift* t)

(defun key-button (usage)
  "the Controller's button of HID USAGE, or 0"
  (declare (type u32 usage))
  (case usage
    (#x52 #x10) (#x51 #x20) (#x50 #x40) (#x4f #x80)
    (#xe0 #x01) ((#xe2 #xe6) #x02) (#xe1 #x04) (#x4a #x08)
    (otherwise 0)))

(defun controller-frame ()
  "the keys' events, then the buttons: the vector at each key and each change"
  (let ((vector (uxn-dev16 #x80)))
    (loop
      (let ((e (host-key-event)))
        (when (= e 0) (return))
        (let* ((usage (logand e #xffff)) (press (logbitp 16 e)) (b (key-button usage)))
          (if press
              (setq *key-buttons* (logior *key-buttons* b))
              (setq *key-buttons* (logand *key-buttons* (logxor b #xff))))
          (when (and press (< usage 128))
            (let ((c (if (or (logbitp 25 e) (logbitp 29 e))
                         (aref *usage-shift* usage)
                         (aref *usage-plain* usage))))
              (when (/= c 0)
                (uxn-set-dev8 #x83 c)
                (vv-eval vector)
                (uxn-set-dev8 #x83 0)))))))
    (let ((buttons (logior *key-buttons*
                           (pad-map (host-pad-state 0) (cross 0) (circle 1) (select 2) (start 3)
                                    (up 4) (down 5) (left 6) (right 7)))))
      (when (/= buttons (uxn-dev8 #x82))
        (uxn-set-dev8 #x82 buttons)
        (vv-eval vector))))
  nil)

(defun mouse-frame ()
  (let* ((p0 (host-pointer 0)) (p1 (host-pointer 1))
         (state (logior (if (logbitp 32 p0) 1 0) (if (logbitp 32 p1) 4 0)))
         (p (if (logbitp 32 p0) p0 p1))
         (now (logior state (ash (logand p #xffffffff) 8))))
    (declare (type u64 p0 p1 p now) (type u8 state))
    (when (/= now *mouse-last*)
      (setq *mouse-last* now)
      (when (/= state 0)
        (uxn-set-dev16 #x92 (ash (* (logand (ash p -16) #xffff) *screen-w*) -16))
        (uxn-set-dev16 #x94 (ash (* (logand p #xffff) *screen-h*) -16)))
      (uxn-set-dev8 #x96 state)
      (vv-eval (uxn-dev16 #x90))))
  nil)
