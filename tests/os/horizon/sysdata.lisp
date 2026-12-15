;;;; sysdata.lisp - the system data a program opens by its id (src/os/horizon/fs/sysdata.lisp): the MiiModel's RomFS and an empty one.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Lowered to C (lower_horizon_sysdata; the MiiModel's six files take seconds there, minutes evaluated). The
;;;; MiiModel's image as the RomFS's format has it: its header, the root folder, its six files in the SDK's names,
;;;; each in the file table's chain and its hash bucket, its data at a multiple of 16 inside the image, the file's
;;;; own header (NFTR or NFSR, its size), the SRGB textures the Linear ones' bytes; then an id the kit has none of:
;;;; a RomFS with no file. fs.lisp reads the empty one through fsp-srv's OpenDataStorageByDataId.
(in-package :os.horizon.fs)

(declaim (type u32 *st-fails*))
(defparameter *st-fails* 0)

(defun st-check (what ok)
  (host-write-string what)
  (if ok (host-write-string ": ok") (progn (setq *st-fails* (+ *st-fails* 1)) (host-write-string ": WRONG")))
  (host-newline))

(defun st32 (ea) (declare (type u32 ea)) (logior (mem-read 8 ea) (ash (mem-read 8 (+ ea 1)) 8)
                                                 (ash (mem-read 8 (+ ea 2)) 16) (ash (mem-read 8 (+ ea 3)) 24)))

(defmacro st-name-is (ea len text)
  `(and (= ,len ,(length text))
        ,@(loop for i below (length text) collect `(= (mem-read 8 (+ ,ea ,i)) ,(char-code (char text i))))))

(defun st-name (i ea len)
  "1 when the LEN bytes at EA are file I's name in the SDK's order"
  (declare (type u32 i ea len))
  (case i
    (0 (st-name-is ea len "NXTextureLowLinear.dat")) (1 (st-name-is ea len "NXTextureLowSRGB.dat"))
    (2 (st-name-is ea len "NXTextureMidLinear.dat")) (3 (st-name-is ea len "NXTextureMidSRGB.dat"))
    (4 (st-name-is ea len "ShapeMid.dat")) (t (st-name-is ea len "ShapeHigh.dat"))))

(define-entry main "main" ()
  (stage-reset)
  (sysdata-reset)
  (st-check "the MiiModel, 0100000000000802: made" (= (sysdata-open #x0100000000000802) +sd-miimodel+))
  (let* ((m *sd-image*) (size (sysdata-size +sd-miimodel+)) (ftab (st32 (+ m 56))) (fdata (st32 (+ m 72)))
         (fhash (st32 (+ m 40))) (buckets (floor (st32 (+ m 48)) 4)) (off 0) (names t) (data t) (chained t)
         (heads t))
    (declare (type u32 m size ftab fdata fhash buckets off))
    (st-check "its header: 50h, the tables in order, the data at a multiple of 200h past them"
              (and (= (st32 m) #x50) (= (st32 (+ m 8)) #x50) (< (st32 (+ m 24)) fhash) (< fhash ftab)
                   (= (logand fdata #x1FF) 0) (>= fdata (+ ftab (st32 (+ m 64)))) (= buckets 7)))
    (st-check "the root folder, its files from table offset 0"
              (let ((d (+ m (st32 (+ m 24))))) (and (= (st32 (+ d 4)) #xFFFFFFFF) (= (st32 (+ d 12)) 0))))
    (dotimes (i 6)
      (let* ((e (+ m ftab off)) (len (st32 (+ e 28))) (at (st32 (+ e 8))) (n (st32 (+ e 16))) (f (+ m fdata at)))
        (declare (type u32 e len at n f))
        (unless (st-name i (+ e 32) len) (setq names nil))
        ;; the data inside the image at 16, the file's own header with its size: NFTR or NFSR
        (unless (and (= (logand at 15) 0) (<= (+ fdata at n) size) (= (st32 (+ f 8)) n)
                     (= (st32 f) (if (< i 4) #x5254464E #x5253464E)))
          (setq data nil))
        (let ((next (st32 (+ e 4))))
          (declare (type u32 next))
          (if (< i 5)
              (progn (unless (= next (+ off 32 (logand (+ len 3) (lognot 3)))) (setq chained nil)) (setq off next))
              (unless (= next #xFFFFFFFF) (setq chained nil))))))
    ;; each file's entry in its name's bucket: the chain from the bucket's head reaches it
    (let ((o 0))
      (declare (type u32 o))
      (dotimes (i 6)
        (let* ((e (+ m ftab o)) (len (st32 (+ e 28))) (h (logxor 0 123456789)) (found nil))
          (declare (type u32 e len h))
          (dotimes (k len) (setq h (logxor (rotr 32 h 5) (mem-read 8 (+ e 32 k)))))
          (let ((c (st32 (+ m fhash (* 4 (mod h buckets))))))
            (declare (type u32 c))
            (loop while (and (not found) (/= c #xFFFFFFFF))
                  do (if (= c o) (setq found t) (setq c (st32 (+ m ftab c 24))))))
          (unless found (setq heads nil))
          (setq o (st32 (+ e 4))))))
    (st-check "six files in the SDK's names" names)
    (st-check "their data at 16 in the image, each the file its header says (NFTR, NFSR)" data)
    (st-check "the file table's chain, the last with none after it" chained)
    (st-check "each file in its name's hash bucket" heads)
    ;; the SRGB textures share the Linear ones' data
    (let* ((e0 (+ m ftab)) (e1 (+ e0 32 (logand (+ (st32 (+ e0 28)) 3) (lognot 3)))))
      (declare (type u32 e0 e1))
      (st-check "the Low SRGB file the Low Linear one's bytes"
                (and (= (st32 (+ e0 8)) (st32 (+ e1 8))) (= (st32 (+ e0 16)) (st32 (+ e1 16)))))))
  (st-check "the same id again: the image already made" (= (sysdata-open #x0100000000000802) +sd-miimodel+))
  (st-check "NgWord2, 0100000000000823: made" (= (sysdata-open #x0100000000000823) +sd-ngword2+))
  (let* ((m *sd-ngword2*) (size (sysdata-size +sd-ngword2+)) (ftab (st32 (+ m 56))) (fdata (st32 (+ m 72)))
         (fhash (st32 (+ m 40))) (buckets (floor (st32 (+ m 48)) 4)) (off 0) (ac-ok t) (ver-ok nil)
         (heads t))
    (declare (type u32 m size ftab fdata fhash buckets off))
    (st-check "NgWord2 header and root dir valid"
              (and (= (st32 m) #x50) (= (logand fdata #x1FF) 0) (> size fdata) (= (st32 (+ m (st32 (+ m 24)) 12)) 0)))
    (dotimes (i +ngword2-files+)
      (let* ((e (+ m ftab off)) (len (st32 (+ e 28))) (at (st32 (+ e 8))) (n (st32 (+ e 16))) (f (+ m fdata at))
             (h (logxor 0 123456789)) (found nil))
        (declare (type u32 e len at n f h))
        (dotimes (k len) (setq h (logxor (rotr 32 h 5) (mem-read 8 (+ e 32 k)))))
        (let ((c (st32 (+ m fhash (* 4 (mod h buckets))))))
          (declare (type u32 c))
          (loop while (and (not found) (/= c #xFFFFFFFF))
                do (if (= c off) (setq found t) (setq c (st32 (+ m ftab c 24))))))
        (unless found (setq heads nil))
        (if (< i +ngword2-ac-count+)
            (unless (and (= n +ngword2-ac-size+) (= (mem-read 8 f) #x1F) (= (mem-read 8 (+ f 1)) #x8B))
              (setq ac-ok nil))
            (when (and (st-name-is (+ e 32) len "version.dat")
                       (= n 4) (= (mem-read 8 f) 0) (= (mem-read 8 (+ f 1)) 0)
                       (= (mem-read 8 (+ f 2)) 0) (= (mem-read 8 (+ f 3)) #x1A))
              (setq ver-ok t)))
        (setq off (st32 (+ e 4)))))
    (st-check "NgWord2 has 51 gzip ac_* files, version.dat, and all in buckets"
              (and (= off #xFFFFFFFF) ac-ok ver-ok heads)))
  (st-check "another id: an archive with no file" (= (sysdata-open #x0100000000000824) +sd-empty+))
  (let ((m *sd-empty*))
    (declare (type u32 m))
    (st-check "its root folder has no file, its size its data's start"
              (and (= (st32 (+ m 64)) 0) (= (st32 (+ m (st32 (+ m 24)) 12)) #xFFFFFFFF)
                   (= (sysdata-size +sd-empty+) (st32 (+ m 72))) (= (st32 (+ m 72)) #x200))))
  (if (= *st-fails* 0)
      (host-write-string "all ok")
      (progn (host-write-udec *st-fails*) (host-write-string " WRONG")))
  (host-newline))
