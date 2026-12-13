;;;; db.lisp - the Miis the consoles share: the database, the default Miis, CharInfo, the 3DS's form.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; Copyright 2026 the ScarletNX contributors
;;;; Ported from ScarletNX's src/common/utilities/mii_db.c and
;;;; src/3ds/services/mii_selector.c ([SCARLETNX]), the six default Miis
;;;; from Eden (src/core/hle/service/mii/types/raw_data.cpp):
;;;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;;;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project (GPL-2.0-or-later)
;;;; and the colours of the 3DS's form from the same file's FromVer3 tables:
;;;; SPDX-FileCopyrightText: Ryujinx Team and Contributors (MIT)
;;;;
;;;; A Mii is the same face on the 3DS, the Wii U and the Switch: the same
;;;; parts by the same numbers, in other bytes. The kit keeps ScarletNX's
;;;; database of eleven Miis by their fields, and gives each in the form a
;;;; machine asks:
;;;;
;;;;   * (mii-build fields at name names common): *MII-CI*, the Switch's
;;;;     nn::mii::CharInfo (88 bytes) of the fields at AT, under the create
;;;;     id *MII-ID* (src/os/horizon/service/mii.lisp: mii:u and mii:e).
;;;;   * (mii-ctr-build listed): *MII-CTR*, database Mii LISTED in the 3DS's
;;;;     form (5Ch bytes, 3dbrew's "Mii": version 3, made on a 3DS, its
;;;;     fields at their bits; src/sys/ctr/service/applets.lisp: the Mii
;;;;     selector). Its author is left empty: the console's user name is the
;;;;     3DS's to write. (mii-ctr-crc) its CRC-16 as the Mii selector's result
;;;;     carries it, over the Mii and two bytes of zeros.
;;;;
;;;; The database's fields are in the 3DS's colours (0 to 7), but for
;;;; ScarletNX's own three (the first, MII-DB-OWN), which are in the
;;;; Switch's common colours (0 to 99): the 3DS's form takes those down by
;;;; the FromVer3 tables, as a Switch's Mii becomes a 3DS one (Baguette's
;;;; crimson hair and red eyes, which the 3DS has not, become its red and
;;;; brown, as ScarletNX's 3DS Mii selector gives her).

(in-package :lib.mii)

(defconstant mii-fields 49)
(defconstant mii-db-count 11)
(defconstant mii-db-own 3)                         ; the first three: ScarletNX's own, in the Switch's colours
(defconstant mii-defaults 6)
(defconstant mii-charinfo 88)                      ; nn::mii::CharInfo's bytes
(defconstant mii-name 16)                          ; CharInfo's nickname, UTF-16, after the create id
(defconstant mii-type 43)                          ; CharInfo's type: a special Mii's differs

;; the fields of a Mii, as mii_db.c lists them (colours in the 3DS's numbering): face type, color, wrinkle,
;; makeup; hair type, color, flip; eye type, color, scale, aspect, rotate, x, y; eyebrow type, color, scale,
;; aspect, rotate, x, y; nose type, scale, y; mouth type, color, scale, aspect, y; mustache type, beard type,
;; beard color, mustache scale, mustache y; glasses type, color, scale, y; mole type, scale, x, y; height,
;; weight, gender, favorite color, region move, font region, type. The tables below are generated from
;; mii_db.c: each field's place in CharInfo, the kind of its colour (1 face, 2 hair, 3 eye, 4 mouth, 5
;; glasses), the defaults, and the database's create ids, names and fields.
(declaim (type (simple-array (unsigned-byte 8) (294)) *mii-defaults*)
         (type (simple-array (unsigned-byte 8) (176)) *mii-db-ids*)
         (type (simple-array (unsigned-byte 8) (121)) *mii-db-names*)
         (type (simple-array (unsigned-byte 8) (539)) *mii-db-fields*)
         (type (simple-array (unsigned-byte 8) (49)) *mii-char-offset* *mii-color-kind* *mii-given*)
         (type (simple-array (unsigned-byte 8) (88)) *mii-ci*)
         (type (simple-array (unsigned-byte 8) (16)) *mii-id*))
;; the six default Miis' fields, 49 each, in the order of mii-db.c's comment (MII-FIELDS)
(defparameter *mii-defaults*
  (make-array 294 :element-type '(unsigned-byte 8) :initial-contents
   '(0 4 0 0 68 0 0 2 0 4 3 4 2 12 6 0 4 3 6 2 10 1 4 9 23 0 4 3 13 0 0 0 4 10 0 0 4 10 0 4 2 20 64 64 0 4 0 0 0
     0 0 0 0 55 6 0 2 4 4 3 4 2 12 6 6 4 3 6 2 10 1 4 9 23 0 4 3 13 0 0 0 4 10 0 0 4 10 0 4 2 20 64 64 0 5 0 0 0
     0 1 0 0 33 1 0 2 0 4 3 4 2 12 6 1 4 3 6 2 10 1 4 9 23 0 4 3 13 0 0 0 4 10 0 0 4 10 0 4 2 20 64 64 0 0 0 0 0
     0 2 0 0 24 0 0 4 0 4 3 3 2 12 0 0 4 3 6 2 10 1 4 9 23 0 4 3 13 0 0 0 4 10 0 0 4 10 0 4 2 20 64 64 1 2 0 0 0
     0 0 0 0 14 7 0 4 5 4 3 3 2 12 0 7 4 3 6 2 10 1 4 9 23 0 4 3 13 0 0 0 4 10 0 0 4 10 0 4 2 20 64 64 1 6 0 0 0
     0 0 0 0 12 1 0 4 0 4 3 3 2 12 0 1 4 3 6 2 10 1 4 9 23 0 4 3 13 0 0 0 4 10 0 0 4 10 0 4 2 20 64 64 1 7 0 0 0)))
(defparameter *mii-db-ids*
  (make-array 176 :element-type '(unsigned-byte 8) :initial-contents
   '(169 54 154 52 217 197 78 36 160 230 231 74 119 246 205 89
     46 28 82 173 10 217 74 50 149 47 200 245 180 98 191 10
     4 67 225 112 119 8 69 35 146 203 105 226 242 221 158 88
     93 184 230 137 243 173 74 184 166 75 164 146 206 184 247 237
     216 176 128 30 234 193 69 208 179 217 79 178 54 34 200 229
     246 112 66 24 14 239 65 42 158 193 173 235 180 147 162 196
     142 11 25 29 179 203 76 117 184 225 54 238 229 83 110 173
     252 181 208 200 228 46 66 86 164 183 126 82 44 79 42 47
     25 35 235 179 241 165 74 112 172 64 220 193 85 86 48 210
     192 44 116 25 190 210 67 158 157 81 212 49 232 41 224 48
     175 98 39 181 203 102 70 26 146 52 88 136 58 14 22 224)))
;; the names, 11 bytes each, NUL-padded: Baguette, Leek Girl, Phone Girl, Alex, Sam, Kai, Robin, Jamie, Taylor, Morgan, Riley
(defparameter *mii-db-names*
  (make-array 121 :element-type '(unsigned-byte 8) :initial-contents
   '(66 97 103 117 101 116 116 101 0 0 0
     76 101 101 107 32 71 105 114 108 0 0
     80 104 111 110 101 32 71 105 114 108 0
     65 108 101 120 0 0 0 0 0 0 0
     83 97 109 0 0 0 0 0 0 0 0
     75 97 105 0 0 0 0 0 0 0 0
     82 111 98 105 110 0 0 0 0 0 0
     74 97 109 105 101 0 0 0 0 0 0
     84 97 121 108 111 114 0 0 0 0 0
     77 111 114 103 97 110 0 0 0 0 0
     82 105 108 101 121 0 0 0 0 0 0)))
(defparameter *mii-db-fields*
  (make-array 539 :element-type '(unsigned-byte 8) :initial-contents
   '(0 0 0 0 112 34 0 28 29 4 3 4 2 12 1 34 4 3 6 2 10 1 4 9 22 21 4 3 13 0 0 34 4 10 0 8 4 10 0 4 2 20 50 64 1 0 0 0 0
     0 0 0 0 126 61 0 35 60 4 3 4 2 12 0 61 4 3 6 2 10 1 4 9 19 21 4 3 13 0 0 61 4 10 0 8 4 10 0 4 2 20 70 50 1 6 0 0 0
     0 0 0 0 84 85 0 59 90 4 3 4 2 12 19 85 4 3 6 2 10 1 4 9 20 21 4 3 13 0 0 85 4 10 0 8 4 10 0 4 2 20 62 56 1 2 0 0 0
     1 1 0 0 33 1 0 2 4 4 3 4 2 12 6 1 4 3 6 2 10 1 4 9 23 0 4 3 13 0 0 1 4 10 0 0 4 10 0 4 2 20 72 60 0 0 0 0 0
     0 0 0 0 12 6 1 4 5 4 3 3 2 12 0 6 4 3 6 2 10 1 4 9 23 1 4 3 13 0 0 6 4 10 0 0 4 10 0 4 2 20 58 56 1 6 0 0 0
     2 2 0 0 7 0 0 0 0 4 3 4 2 12 3 0 4 3 6 2 10 5 4 9 11 0 4 3 13 1 2 0 4 10 0 0 4 10 0 4 2 20 80 76 0 8 0 0 0
     3 3 0 0 90 4 0 13 1 4 3 3 2 12 10 4 4 3 6 2 10 2 4 9 1 2 4 3 13 0 0 4 4 10 1 1 4 10 0 4 2 20 50 64 1 10 0 0 0
     4 5 0 0 112 3 1 19 2 4 3 4 2 12 15 3 4 3 6 2 10 8 4 9 6 0 4 3 13 0 0 3 4 10 0 0 4 10 0 4 2 20 96 40 0 3 0 0 0
     5 4 0 0 45 2 0 27 3 4 3 3 2 12 20 2 4 3 6 2 10 3 4 9 30 3 4 3 13 0 0 2 4 10 0 0 4 10 0 4 2 20 64 64 1 1 0 0 0
     6 0 0 0 128 7 0 40 5 4 3 4 2 12 22 7 4 3 6 2 10 12 4 9 17 0 4 3 13 2 0 7 4 10 5 3 4 10 0 4 2 20 40 88 0 5 0 0 0
     8 1 0 0 77 5 1 50 2 4 3 3 2 12 12 5 4 3 6 2 10 6 4 9 34 4 4 3 13 0 0 5 4 10 0 0 4 10 0 4 2 20 70 52 1 9 0 0 0)))
(defparameter *mii-char-offset*
  (make-array 49 :element-type '(unsigned-byte 8) :initial-contents
   '(45 46 47 48 49 50 51 52 53 54 55 56 57 58 59 60 61 62 63 64 65 66 67 68 69 70 71 72 73 76 75 74 77 78 79 80 81 82 83 84 85 86 41 42 40 39 44 38 43)))
(defparameter *mii-color-kind*
  (make-array 49 :element-type '(unsigned-byte 8) :initial-contents
   '(0 1 0 0 0 2 0 0 3 0 0 0 0 0 0 2 0 0 0 0 0 0 0 0 0 4 0 0 0 0 0 2 0 0 0 5 0 0 0 0 0 0 0 0 0 0 0 0 0)))
(defparameter *mii-ci* (make-array 88 :element-type '(unsigned-byte 8) :initial-element 0))
;; a Mii a machine makes (a random one: src/os/horizon/service/mii.lisp), its fields in MII-FIELDS' order
(defparameter *mii-given* (make-array 49 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *mii-id* (make-array 16 :element-type '(unsigned-byte 8) :initial-element 0))

(defun mii-color (kind v)
  "a 3DS colour V of KIND as the Switch numbers it (0: none)"
  (declare (type (unsigned-byte 8) kind v))
  (case kind
    (1 (if (< v 6) v 0))                                       ; face: the same six
    (2 (cond ((= v 0) 8) ((< v 8) v) (t 0)))                   ; hair: black is 8
    (3 (if (< v 6) (+ v 8) 0))                                 ; eye: 8 to 13
    (4 (if (< v 5) (+ v 19) 0))                                ; mouth: 19 to 23
    (5 (cond ((= v 0) 8) ((< v 6) (+ v 13)) (t 0)))            ; glasses: 8, then 14 to 18, then 0
    (t v)))

;; "no name", the name of a Mii that has none, in ASCII
(declaim (type (simple-array (unsigned-byte 8) (7)) *mii-no-name*))
(defparameter *mii-no-name*
  (make-array 7 :element-type '(unsigned-byte 8) :initial-contents '(110 111 32 110 97 109 101)))

(defun mii-build (fields at name names common)
  "*MII-CI*: the CharInfo of the fields at AT of FIELDS (*MII-DEFAULTS* 0, *MII-DB-FIELDS* 1, *MII-GIVEN* 2),
   the create id *MII-ID*, the name at NAME of NAMES (1: *MII-DB-NAMES*, 0: \"no name\"), the colours as given
   when COMMON"
  (declare (type (unsigned-byte 32) fields at name names common))
  (dotimes (i mii-charinfo) (setf (aref *mii-ci* i) 0))
  (dotimes (i 16) (setf (aref *mii-ci* i) (aref *mii-id* i)))
  (if (= names 1)
      (dotimes (i 11) (setf (aref *mii-ci* (+ mii-name (* 2 i))) (aref *mii-db-names* (+ name i))))
      (dotimes (i 7) (setf (aref *mii-ci* (+ mii-name (* 2 i))) (aref *mii-no-name* i))))
  (dotimes (i mii-fields)
    (let ((v (case fields
               (0 (aref *mii-defaults* (+ at i)))
               (1 (aref *mii-db-fields* (+ at i)))
               (t (aref *mii-given* (+ at i))))))
      (declare (type (unsigned-byte 8) v))
      (setf (aref *mii-ci* (aref *mii-char-offset* i))
            (if (= common 1) v (mii-color (aref *mii-color-kind* i) v)))))
  nil)

;;; ---- the 3DS's form ------------------------------------------------------------------------------

(defconstant mii-ctr-size #x5C)                    ; 3dbrew's Mii: the bytes the Mii selector gives
(defconstant mii-ctr-fields 47)
;; the database's fields (MII-FIELDS' order) the 3DS's form keeps: the first 46 as they are; then the favourite
;; flag, the console's personal Mii's (the first of the database)
;; each field's first bit, from the form's first byte (little-endian within each of its words: the bytes at 30h
;; to 33h, the 32-bit eye and eyebrow words at 34h and 38h, the 16-bit ones from 3Ch to 46h, height and width at
;; 2Eh, the 16-bit word at 18h), and its bits [SCARLETNX src/3ds/services/mii_selector.c]
(declaim (type (simple-array (unsigned-byte 16) (47)) *mii-ctr-bit*)
         (type (simple-array (unsigned-byte 8) (47)) *mii-ctr-width*)
         (type (simple-array (unsigned-byte 8) (10)) *mii-v3-face*)
         (type (simple-array (unsigned-byte 8) (100)) *mii-v3-hair* *mii-v3-eye* *mii-v3-mouth* *mii-v3-glass*)
         (type (simple-array (unsigned-byte 8) (94)) *mii-ctr*))
(defparameter *mii-ctr-bit*
  (make-array 47 :element-type '(unsigned-byte 16)
   :initial-contents '(#x181 #x185 #x188 #x18c #x190 #x198 #x19b #x1a0 #x1a6 #x1a9 #x1ad #x1b0 #x1b5 #x1b9
                       #x1c0 #x1c5 #x1c8 #x1cc #x1d0 #x1d5 #x1d9 #x1e0 #x1e5 #x1e9 #x1f0 #x1f6 #x1f9 #x1fd
                       #x200 #x205 #x210 #x213 #x216 #x21a #x220 #x224 #x227 #x22b #x230 #x231 #x235 #x23a
                       #x170 #x178 #x0c0 #x0ca #x0ce)))
(defparameter *mii-ctr-width*
  (make-array 47 :element-type '(unsigned-byte 8)
   :initial-contents '(4 3 4 4 8 3 1 6 3 4 3 5 4 5 5 3 4 3 5 4 5 5 4 5 6 3 4 3 5 3 3 3 4 5 4 3 4 5 1 4 5 5
                       8 8 1 4 1)))
;; a common colour as the 3DS's: the faceline's (of 10), the hair's (the eyebrows' and the beard's too), the eyes',
;; the mouth's and the glasses' (of 100) [EDEN raw_data.cpp, FromVer3*Table]
(defparameter *mii-v3-face*
  (make-array 10 :element-type '(unsigned-byte 8) :initial-contents '(0 1 2 3 4 5 0 1 5 5)))
(defparameter *mii-v3-hair*
  (make-array 100 :element-type '(unsigned-byte 8) :initial-contents
   '(0 1 2 3 4 5 6 7 0 4 3 5 4 4 6 2 0 6 4 3 2 2 7 3 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 4 4 4 4 4 4 4 0 0 4 4 4 4 4
     4 0 0 0 4 4 4 4 4 4 5 5 5 4 4 4 4 4 4 4 5 7 5 7 7 7 7 7 6 7 7 7 7 7 3 7 7 7 7 7 0 4 4 4 4)))
(defparameter *mii-v3-eye*
  (make-array 100 :element-type '(unsigned-byte 8) :initial-contents
   '(0 2 2 2 1 3 2 3 0 1 2 3 4 5 2 2 4 2 1 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 2 0 0 4 4 4 4 4 4 4 1 0 4 4 4 4 4
     4 4 0 5 5 5 5 5 5 5 5 5 5 5 5 5 5 5 5 5 5 3 3 3 3 3 3 3 3 2 2 3 3 3 3 2 2 2 2 2 1 1 1 1 1 1)))
(defparameter *mii-v3-mouth*
  (make-array 100 :element-type '(unsigned-byte 8) :initial-contents
   '(4 4 4 4 4 4 4 3 4 4 4 4 4 4 4 1 4 4 4 0 1 2 3 4 4 2 3 3 4 4 4 4 1 4 4 2 3 3 4 4 4 4 4 4 4 3 3 3 4 4 4 3 3 3
     3 3 4 4 4 4 4 3 3 3 3 4 4 4 4 3 3 3 3 3 3 4 4 3 3 3 3 3 3 4 3 3 3 3 3 4 0 3 3 3 3 4 3 3 3 3)))
(defparameter *mii-v3-glass*
  (make-array 100 :element-type '(unsigned-byte 8) :initial-contents
   '(0 1 1 1 5 1 1 4 0 5 1 1 3 5 1 2 3 4 5 4 2 2 4 4 2 2 2 2 2 2 2 2 2 2 2 2 2 2 3 3 3 3 3 3 3 3 3 3 3 3 3 3 3 3
     3 3 0 0 0 5 5 5 5 5 5 0 5 5 5 5 5 5 5 5 5 5 5 5 5 5 5 5 5 1 4 4 4 4 4 4 4 4 4 4 5 5 5 5 5 5)))
;; the form, and two bytes of zeros after it for its CRC (MII-CTR-CRC)
(defparameter *mii-ctr* (make-array 94 :element-type '(unsigned-byte 8) :initial-element 0))

(defun mii-v3-color (field v)
  "the common colour V of field FIELD (MII-FIELDS' order) as the 3DS's"
  (declare (type (unsigned-byte 32) field v))
  (case field
    (1 (if (< v 10) (aref *mii-v3-face* v) 0))
    ((5 15 31) (if (< v 100) (aref *mii-v3-hair* v) 0))       ; hair, eyebrows, beard
    (8 (if (< v 100) (aref *mii-v3-eye* v) 0))
    (25 (if (< v 100) (aref *mii-v3-mouth* v) 0))
    (35 (if (< v 100) (aref *mii-v3-glass* v) 0))
    (t v)))

(defun mii-ctr-build (listed)
  "*MII-CTR*: database Mii LISTED in the 3DS's form, made on ScarletNX's console (its system ID and its maker's
   address), its Mii ID Baguette's (a Mii that is not special, made 2026-11-03), two seconds later for each Mii
   after her; the first is the console's personal Mii (favourite); no author"
  (declare (type (unsigned-byte 32) listed))
  (dotimes (i 94) (setf (aref *mii-ctr* i) 0))
  (setf (aref *mii-ctr* 0) 3 (aref *mii-ctr* 3) #x30)
  (let ((id (+ #x9FD5F480 listed)))
    (declare (type (unsigned-byte 32) id))
    (dotimes (i 4)
      (setf (aref *mii-ctr* (+ 4 i)) (ldb (byte 8 (* 8 i)) #x41ABB381)
            (aref *mii-ctr* (+ 8 i)) (ldb (byte 8 (* 8 i)) #xD30CFEF9)
            (aref *mii-ctr* (+ 12 i)) (ldb (byte 8 (- 24 (* 8 i))) id)
            (aref *mii-ctr* (+ 16 i)) (ldb (byte 8 (* 8 i)) #xF1E80D26)))
    (setf (aref *mii-ctr* 20) #x9D (aref *mii-ctr* 21) #xDF))
  (dotimes (i 10)
    (setf (aref *mii-ctr* (+ #x1A (* 2 i))) (aref *mii-db-names* (+ (* listed 11) i))))
  (dotimes (f mii-ctr-fields)
    (let ((v (cond ((= f 46) (if (= listed 0) 1 0))
                   ((< listed mii-db-own) (mii-v3-color f (aref *mii-db-fields* (+ (* listed mii-fields) f))))
                   (t (aref *mii-db-fields* (+ (* listed mii-fields) f))))))
      (declare (type (unsigned-byte 32) v))
      (dotimes (b (aref *mii-ctr-width* f))
        (when (logbitp b v)
          (let ((at (+ (aref *mii-ctr-bit* f) b)))
            (declare (type (unsigned-byte 32) at))
            (setf (aref *mii-ctr* (ash at -3)) (logior (aref *mii-ctr* (ash at -3)) (ash 1 (logand at 7)))))))))
  nil)

(defun mii-ctr-crc ()
  "CRC-16/XMODEM (polynomial 1021h, from 0) of *MII-CTR* and the two bytes of zeros after it: the Mii's checksum"
  (let ((crc 0))
    (declare (type (unsigned-byte 32) crc))
    (dotimes (i (+ mii-ctr-size 2))
      (setq crc (logxor crc (ash (aref *mii-ctr* i) 8)))
      (dotimes (j 8)
        (setq crc (logand (logxor (ash crc 1) (if (logbitp 15 crc) #x1021 0)) #xFFFF))))
    crc))
