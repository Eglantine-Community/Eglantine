;;;; hidpc.lisp - the PC keyboard's scan code set 1: each usage's code, and the inverse a host's decoder reads.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Both sides of a PC keyboard read this table: a guest's keyboard (src/dev/input/ps2's KBC-HID, set 1 untranslated) and a
;;;; host's (the dos back end, whose 8042 gives set 1 as the BIOS leaves it translating; hidset1.h is the inverse,
;;;; made by tools/isagen/set1.lisp). The input paths (hidpath.lisp, docs/hid.md "Paths") compose the host's decode
;;;; with a guest's encode at build time from it.

(in-package :lib)

;;; each HID usage's ([HID-UT] page 07h, 0 to E7h) set-1 make code, bit 8 the E0h prefix, 0 none. Made from
;;; [KEYCODEMAPDB] data/keymaps.csv's columns "USB Keycodes" and "AT set1 keycode" (the first row of each usage);
;;; Pause (E1h 1Dh 45h) and Print Screen's fake shifts are sequences a decoder knows apart
(declaim (type (simple-array u32 (232)) *hid-set1*))
(eval-when (:compile-toplevel :load-toplevel :execute)
(defparameter *hid-set1* (make-array 232 :element-type 'u32 :initial-contents
  '(#x000 #x000 #x000 #x000 #x01E #x030 #x02E #x020 #x012 #x021 #x022 #x023
    #x017 #x024 #x025 #x026 #x032 #x031 #x018 #x019 #x010 #x013 #x01F #x014
    #x016 #x02F #x011 #x02D #x015 #x02C #x002 #x003 #x004 #x005 #x006 #x007
    #x008 #x009 #x00A #x00B #x01C #x001 #x00E #x00F #x039 #x00C #x00D #x01A
    #x01B #x02B #x02B #x027 #x028 #x029 #x033 #x034 #x035 #x03A #x03B #x03C
    #x03D #x03E #x03F #x040 #x041 #x042 #x043 #x044 #x057 #x058 #x054 #x046
    #x146 #x152 #x147 #x149 #x153 #x14F #x151 #x14D #x14B #x150 #x148 #x045
    #x135 #x037 #x04A #x04E #x11C #x04F #x050 #x051 #x04B #x04C #x04D #x047
    #x048 #x049 #x052 #x053 #x056 #x15D #x15E #x059 #x05D #x05E #x05F #x055
    #x103 #x177 #x104 #x05A #x074 #x179 #x06D #x06F #x064 #x175 #x11E #x10C
    #x168 #x105 #x107 #x13C #x178 #x065 #x141 #x120 #x130 #x12E #x000 #x000
    #x000 #x07E #x000 #x073 #x070 #x07D #x079 #x07B #x05C #x000 #x000 #x000
    #x072 #x071 #x078 #x077 #x076 #x000 #x000 #x000 #x000 #x000 #x000 #x000
    #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000
    #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000
    #x000 #x000 #x176 #x17B #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000
    #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000
    #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000
    #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x000 #x01D #x02A #x038 #x15B
    #x11D #x036 #x138 #x15C))))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *hid-set1-replies* '(#x00 #xEE #xFA #xFC #xFD #xFE #xFF)
    "a PC keyboard's replies and errors in its byte stream, which a decoder drops (hiddos.c kb_byte)")

  (defun hid-set1-inverse ()
    "a 256-vector: E0h seen x 128 + a set-1 code's low 7 bits -> its usage, 0 none (the first usage of a code wins:
     two usages share some codes, 31h and 32h the ISO key; E0h 37h is Print Screen, as the dos back end reads it)"
    (let ((v (make-array 256 :initial-element 0)))
      (dotimes (u (length *hid-set1*))
        (let ((c (aref *hid-set1* u)))
          (when (and (/= c 0) (< (logand c #xFF) 128))
            (let ((i (+ (if (logbitp 8 c) 128 0) (logand c #x7F))))
              (when (= (aref v i) 0) (setf (aref v i) u))))))
      (setf (aref v (+ 128 #x37)) #x46)
      v)))

;; (hid-set1-step ST B (U DOWN) FORM...): one byte B of a set-1 stream through the decode, its prefix state in the
;; place ST (bit 0 an E0h seen, bits 1-2 the bytes of E1h's Pause still to come); FORMs run with U, the key's index
;; E0h seen x 256 + B (a composed table's index), and DOWN 1 for a make, for every byte that ends a key but Pause's
(defmacro hid-set1-step (st b (u down) &body forms)
  (let ((s (gensym "S")) (bb (gensym "B")))
    `(let ((,s ,st) (,bb ,b))
       (declare (type u32 ,s ,bb))
       (cond ((> ,s 1) (setf ,st (- ,s 2)))
             ((= ,bb #xE0) (setf ,st 1))
             ((= ,bb #xE1) (setf ,st 4))
             (t (setf ,st 0)
                (let ((,u (logior (ash (logand ,s 1) 8) ,bb)) (,down (if (logbitp 7 ,bb) 0 1)))
                  (declare (type u32 ,u ,down) (ignorable ,down))
                  ,@forms))))))
