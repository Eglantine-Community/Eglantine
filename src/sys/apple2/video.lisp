;;;; video.lisp - Apple II 280x192 Text, Lo-Res, Hi-Res and Mixed mode renderer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.apple2)

(declaim (type (simple-array u32 (16)) *a2-lores-rgb*)
         (type (simple-array u32 (53760)) *a2-fb*)
         (type u8 *sw-text* *sw-mixed* *sw-page2* *sw-hires*))

;; Authentic Apple II 16-colour Lo-Res NTSC palette (#x00RRGGBB)
(defparameter *a2-lores-rgb*
  (make-array 16 :element-type 'u32
              :initial-contents
              '(#x000000 #xDD0033 #x000099 #xDD22DD
                #x007722 #x555555 #x2222FF #x66AAFF
                #x885500 #xFF6600 #xAAAAAA #xFF9988
                #x11DD00 #xFFFF00 #x44FF99 #xFFFFFF)))

(defparameter *a2-fb* (make-array 53760 :element-type 'u32 :initial-element 0))

(defparameter *sw-text* 1)
(defparameter *sw-mixed* 0)
(defparameter *sw-page2* 0)
(defparameter *sw-hires* 0)

(defun a2-video-reset ()
  (setq *sw-text* 1 *sw-mixed* 0 *sw-page2* 0 *sw-hires* 0)
  (dotimes (i 53760) (setf (aref *a2-fb* i) 0))
  nil)

(defun a2-text-row-addr (row)
  "Apple II non-linear text/lo-res row address (Page 1 = 0400h, Page 2 = 0800h)"
  (declare (type u8 row))
  (let ((base (if (= *sw-page2* 1) #x0800 #x0400))
        (g (ash row -3))
        (r (logand row 7)))
    (declare (type u16 base) (type u8 g r))
    (+ base (ash r 7) (* g 40))))

(defun a2-hires-line-addr (y)
  "Apple II non-linear hi-res scanline address (Page 1 = 2000h, Page 2 = 4000h)"
  (declare (type u16 y))
  (let ((base (if (= *sw-page2* 1) #x4000 #x2000))
        (sub (logand y 7))
        (row (logand (ash y -3) 7))
        (grp (ash y -6)))
    (declare (type u16 base sub row grp))
    (+ base (ash sub 10) (ash row 7) (* grp 40))))

(defun a2-glyph-row (ch gy)
  "compact 5x7 Apple II character bitmap row (bits 4..0 = pixels left..right)"
  (declare (type u8 ch gy))
  (let ((c (logand ch #x3F)))
    (declare (type u8 c))
    (cond
      ((or (= gy 7) (= c #x20)) 0)      ; blank row 7 and space
      ((= c #x01) (case gy (0 #x04) (1 #x0A) (2 #x11) (3 #x1F) (4 #x11) (5 #x11) (t #x11))) ; A
      ((= c #x08) (case gy (3 #x1F) (t #x11))) ; H
      ((= c #x09) (case gy ((0 6) #x0E) (t #x04))) ; I
      ((= c #x10) (case gy (0 #x1E) (1 #x11) (2 #x11) (3 #x1E) (t #x10))) ; P
      ((= c #x18) (case gy ((0 6) #x11) ((1 5) #x0A) ((2 4) #x04) (t #x04))) ; X
      ((= c #x23) (case gy ((1 5) #x1F) (t #x0A))) ; #
      ((= c #x2A) (case gy (3 #x1F) ((1 5) #x15) (t #x0E))) ; *
      ((and (>= c #x30) (<= c #x39)) (case gy ((0 6) #x0E) (t #x11))) ; 0..9 box
      (t (case gy ((0 6) #x1F) (t #x15)))))) ; generic visible glyph

(defun a2-render-text-line (y)
  (declare (type u16 y))
  (let* ((row (ash y -3))
         (gy (logand y 7))
         (addr (a2-text-row-addr row))
         (row-off (* y +screen-w+))
         (flash-inv (if (logbitp 4 *frames*) 1 0)))
    (declare (type u8 row gy flash-inv) (type u16 addr) (type u32 row-off))
    (dotimes (col 40)
      (let* ((ch (mem-read 8 (+ +ram+ addr col)))
             (inv (cond ((< ch #x40) 1)
                        ((< ch #x80) flash-inv)
                        (t 0)))
             (bits (a2-glyph-row ch gy))
             (xbase (* col 7)))
        (declare (type u8 ch inv bits) (type u32 xbase))
        (dotimes (px 7)
          (let* ((on (if (and (>= px 1) (<= px 5) (logbitp (- 5 px) bits)) 1 0))
                 (lit (if (= inv 1) (logxor on 1) on))
                 (rgb (if (= lit 1) #x00FF66 #x000000)))
            (declare (type u8 on lit) (type u32 rgb))
            (setf (aref *a2-fb* (+ row-off xbase px)) rgb))))))
  nil)

(defun a2-render-lores-line (y)
  (declare (type u16 y))
  (let* ((row (ash y -3))
         (bot (if (>= (logand y 7) 4) 1 0))
         (addr (a2-text-row-addr row))
         (row-off (* y +screen-w+)))
    (declare (type u8 row bot) (type u16 addr) (type u32 row-off))
    (dotimes (col 40)
      (let* ((b (mem-read 8 (+ +ram+ addr col)))
             (cidx (if (= bot 1) (ash b -4) (logand b #x0F)))
             (rgb (aref *a2-lores-rgb* cidx))
             (xbase (* col 7)))
        (declare (type u8 b cidx) (type u32 rgb xbase))
        (dotimes (px 7)
          (setf (aref *a2-fb* (+ row-off xbase px)) rgb)))))
  nil)

(defun a2-render-hires-line (y)
  (declare (type u16 y))
  (let* ((addr (a2-hires-line-addr y))
         (row-off (* y +screen-w+)))
    (declare (type u16 addr) (type u32 row-off))
    (dotimes (col 40)
      (let* ((b (mem-read 8 (+ +ram+ addr col)))
             (pal (if (logbitp 7 b) 1 0))
             (xbase (* col 7)))
        (declare (type u8 b pal) (type u32 xbase))
        (dotimes (px 7)
          (let* ((cur (if (logbitp px b) 1 0))
                 (prev (if (and (> px 0) (logbitp (- px 1) b)) 1 0))
                 (next (if (and (< px 6) (logbitp (+ px 1) b)) 1 0))
                 (x (+ xbase px))
                 (odd (logand x 1))
                 (rgb (cond
                        ((= cur 0) #x000000)
                        ((or (= prev 1) (= next 1)) #xFFFFFF)
                        ((= pal 0) (if (= odd 1) #x11DD00 #xDD22DD))
                        (t (if (= odd 1) #xFF6600 #x2222FF)))))
            (declare (type u8 cur prev next odd) (type u32 x rgb))
            (setf (aref *a2-fb* (+ row-off x)) rgb))))))
  nil)

(defun a2-render-line (y)
  (declare (type u16 y))
  (when (< y +screen-h+)
    (cond
      ((or (= *sw-text* 1) (and (= *sw-mixed* 1) (>= y 160)))
       (a2-render-text-line y))
      ((= *sw-hires* 1)
       (a2-render-hires-line y))
      (t
       (a2-render-lores-line y))))
  nil)

(defun a2-pixel (x y)
  (declare (type u32 x y))
  (if (and (< x +screen-w+) (< y +screen-h+))
      (aref *a2-fb* (+ (* y +screen-w+) x))
      0))
