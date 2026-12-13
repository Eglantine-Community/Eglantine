;;;; sysdata.lisp - the system data a program opens by its id: the MiiModel made in code, any other an empty archive.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; Copyright 2026 the ScarletNX contributors
;;;; Ported from ScarletNX's src/nx/hle/filesystem/fs.c ([SCARLETNX]:
;;;; archive_node, filesrom_init).
;;;;
;;;; fsp-srv's OpenDataStorageByDataId (src/os/horizon/service/fsp.lisp)
;;;; gives an IStorage of a system archive's RomFS image:
;;;;
;;;;   * MiiModel (0100000000000802): the Mii parts src/lib/mii makes
;;;;     (file.lisp's six files), laid out in a RomFS here at the first open,
;;;;     so that a program without Miis never makes them. A game that draws
;;;;     Miis reads its heads' parts from it.
;;;;   * Any other: an archive with no file (said, with its id), as the
;;;;     console's would be to a program that finds nothing it looks for.
;;;;
;;;; The image is romfs.lisp's format (the header, the folder and file hash
;;;; tables and tables, the data at a multiple of 200h), every file in its
;;;; root folder, each file's data at a multiple of 16; a file whose bytes
;;;; are an earlier one's (MM-MODEL-SAME: the SRGB copies) shares them. It
;;;; stays in the staging area until it is reset (the machine's boot).
;;;; Not ported: a console's own system data from the player's dump.

(in-package :os.horizon.fs)

(defconstant +sysdata-miimodel+ #x0100000000000802)
(defconstant +sd-none+ 0)
(defconstant +sd-miimodel+ 1)
(defconstant +sd-empty+ 2)

(declaim (type u32 *sd-image* *sd-size* *sd-empty* *sd-empty-size* *sd-at*)
         (type (simple-array u32 (6)) *sd-file-at* *sd-file-size*))
(defparameter *sd-image* 0)                        ; the MiiModel's image, made at its first open
(defparameter *sd-size* 0)
(defparameter *sd-empty* 0)                        ; the empty archive's
(defparameter *sd-empty-size* 0)
(defparameter *sd-at* 0)                           ; the image being made
(defparameter *sd-file-at* (make-array 6 :element-type 'u32 :initial-element 0))
(defparameter *sd-file-size* (make-array 6 :element-type 'u32 :initial-element 0))

(defun sysdata-reset ()
  "the images forgotten: the staging area they were in is reset"
  (setq *sd-image* 0 *sd-size* 0 *sd-empty* 0 *sd-empty-size* 0)
  nil)

(defun sd-32 (off v)
  (declare (type u32 off v))
  (dotimes (i 4) (mem-write 8 (+ *sd-at* off i) (ldb (byte 8 (* 8 i)) v))))
(defun sd-64 (off v)
  (declare (type u32 off v))
  (sd-32 off v)
  (sd-32 (+ off 4) 0))

(defun sd-hash (ea len)
  "the RomFS hash of the LEN bytes at EA, a name in the root folder (at table offset 0)"
  (declare (type u32 ea len))
  (let ((h (logxor 0 123456789)))
    (declare (type u32 h))
    (dotimes (i len) (setq h (logxor (rotr 32 h 5) (mem-read 8 (+ ea i)))))
    h))

(defun sd-build (count)
  "a RomFS image of COUNT files (0: none; 6: the MiiModel's) in the staging area -> its address (its size in
   *SD-SIZE*, or *SD-EMPTY-SIZE* for none), or 0 when the staging area has no room for it"
  (declare (type u32 count))
  (let* ((top *stage-top*) (names (stage-alloc (* 6 32))) (dbuckets (romfs-buckets 1)) (fbuckets (romfs-buckets count))
         (dhash #x50) (dtab (+ dhash (* 4 dbuckets))) (fhash (+ dtab rom-dir-entry)) (ftab (+ fhash (* 4 fbuckets)))
         (fsize 0) (room 0) (fdata 0) (dsize 0) (image 0))
    (declare (type u32 top names dbuckets fbuckets dhash dtab fhash ftab fsize room fdata dsize image))
    (dotimes (i count)
      (let ((len (mm-model-name i (+ names (* 32 i)))))
        (declare (type u32 len))
        (setq fsize (+ fsize (name-entry rom-file-entry len)))
        (when (= (mm-model-same i) i) (setq room (+ (logand (+ room 15) (lognot 15)) (mm-model-file i 0))))))
    (setq fdata (logand (+ ftab fsize #x1FF) (lognot #x1FF)) image (stage-alloc (+ fdata room)))
    (if (= image 0)
        (progn (setq *stage-top* top) 0)
        (progn
          (setq *sd-at* image)
          (dotimes (i (+ fdata room)) (mem-write 8 (+ image i) 0))
          ;; the files' bytes, each right after the one before
          (dotimes (i count)
            (let ((same (mm-model-same i)))
              (declare (type u32 same))
              (if (/= same i)
                  (setf (aref *sd-file-at* i) (aref *sd-file-at* same)
                        (aref *sd-file-size* i) (aref *sd-file-size* same))
                  (progn
                    (setq dsize (logand (+ dsize 15) (lognot 15)))
                    (setf (aref *sd-file-at* i) dsize
                          (aref *sd-file-size* i) (mm-model-file i (+ image fdata dsize)))
                    (setq dsize (+ dsize (aref *sd-file-size* i)))))))
          (dotimes (i dbuckets) (sd-32 (+ dhash (* 4 i)) rom-none))
          (dotimes (i fbuckets) (sd-32 (+ fhash (* 4 i)) rom-none))
          ;; the root folder, its files from table offset 0
          (sd-32 (+ dhash (* 4 (mod (sd-hash names 0) dbuckets))) 0)
          (sd-32 dtab 0) (sd-32 (+ dtab 4) rom-none) (sd-32 (+ dtab 8) rom-none)
          (sd-32 (+ dtab 12) (if (= count 0) rom-none 0)) (sd-32 (+ dtab 16) rom-none) (sd-32 (+ dtab 20) 0)
          (let ((off 0))
            (declare (type u32 off))
            (dotimes (i count)
              (let* ((nm (+ names (* 32 i))) (len (mm-model-name i nm)) (e (+ ftab off))
                     (b (mod (sd-hash nm len) fbuckets)) (next (+ off (name-entry rom-file-entry len))))
                (declare (type u32 nm len e b next))
                (sd-32 e 0)                         ; the root folder
                (sd-32 (+ e 4) (if (< (+ i 1) count) next rom-none))
                (sd-64 (+ e 8) (aref *sd-file-at* i))
                (sd-64 (+ e 16) (aref *sd-file-size* i))
                (dotimes (k 4) (mem-write 8 (+ image e 24 k) (mem-read 8 (+ image fhash (* 4 b) k))))
                (sd-32 (+ fhash (* 4 b)) off)
                (sd-32 (+ e 28) len)
                (dotimes (k len) (mem-write 8 (+ image e rom-file-entry k) (mem-read 8 (+ nm k))))
                (setq off next))))
          (sd-64 0 #x50) (sd-64 8 dhash) (sd-64 16 (* 4 dbuckets)) (sd-64 24 dtab) (sd-64 32 rom-dir-entry)
          (sd-64 40 fhash) (sd-64 48 (* 4 fbuckets)) (sd-64 56 ftab) (sd-64 64 fsize) (sd-64 72 fdata)
          (if (= count 0) (setq *sd-empty-size* (+ fdata dsize)) (setq *sd-size* (+ fdata dsize)))
          image))))

(defun sysdata-open (data-id)
  "the system data DATA-ID's image made if it is not yet -> +SD-MIIMODEL+ or +SD-EMPTY+, or +SD-NONE+ when the
   staging area has no room for it (said)"
  (declare (type u64 data-id))
  (if (= data-id +sysdata-miimodel+)
      (progn
        (when (= *sd-image* 0)
          (setq *sd-image* (sd-build mm-model-files))
          (if (= *sd-image* 0)
              (say 0 "fs: the system data 0100000000000802 (MiiModel) could not be made: the staging area has no "
                   "room for its six files")
              (say 1 "fs: the system data 0100000000000802 (MiiModel) is the kit's own Mii parts, made in code ("
                   (udec *sd-size*) " bytes)")))
        (if (= *sd-image* 0) +sd-none+ +sd-miimodel+))
      (progn
        (say 1 "fs: the system data " (hex data-id 16) " is none the kit has: an archive with no file")
        (when (= *sd-empty* 0) (setq *sd-empty* (sd-build 0)))
        (if (= *sd-empty* 0) +sd-none+ +sd-empty+))))

(defun sysdata-size (which)
  (declare (type u32 which))
  (if (= which +sd-miimodel+) *sd-size* *sd-empty-size*))

(defun sysdata-read (which off dst size)
  "SIZE bytes at OFF of the image WHICH (inside it) to the wide space at DST"
  (declare (type u32 which) (type u64 off dst size))
  (copy-to-wide (+ (if (= which +sd-miimodel+) *sd-image* *sd-empty*) (wrap 32 off)) dst size))
