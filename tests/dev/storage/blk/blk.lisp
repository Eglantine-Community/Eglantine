;;;; blk.lisp - tests of the block medium's writes: the overlay's file, its next run, in place, a commit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each step stands for a run of the kit: the medium opened over the image, the wide space's map empty, BLK-STORE
;;;; with its choice. The image blk-t.img has 8 blocks of 512 bytes, block N all the byte "1" + N:
;;;;  1. the first run: a new overlay's file blk-t.img.xov takes block 2's write; the image keeps its bytes;
;;;;  2. the next run loads it: block 2 as written, 1 block;
;;;;  3. written in place while the overlay is not committed: refused, no writes;
;;;;  4. a commit: block 2 into the image, the file removed, a new one made;
;;;;  5. a commit (of no blocks) and in place: block 5 written into the image, no overlay's file left;
;;;;  6. an overlay's file of another image's size: left as it is, the writes last the run.
;;;; The files are removed at the start and at the end.

(in-package :dev.storage.blk)

(declaim (type blk *m*) (type u32 *fails* *nm* *nm2* *nx* *nx2* *buf*))
(defparameter *m* (make-blk))
(defparameter *fails* 0)
(defparameter *nm* 0)     ; "blk-t.img"
(defparameter *nx* 0)     ; "blk-t.img.xov"
(defparameter *nm2* 0)    ; "blk-u.img"
(defparameter *nx2* 0)    ; "blk-u.img.xov"
(defparameter *buf* 0)    ; 4096 flat bytes

(defconstant +base+ #x1000000000)          ; the overlay's base in the wide space

(defun chk (what got want)
  (declare (type u64 got want))
  (host-write-string (if (= got want) "ok " "FAIL ")) (host-write-string what) (host-write-string ": ")
  (host-write-hex got 2)
  (unless (= got want)
    (host-write-string " want ") (host-write-hex want 2)
    (setq *fails* (+ *fails* 1)))
  (host-newline))

(defun fill-buf (v n)
  (declare (type u32 v n))
  (dotimes (i n) (mem-write 8 (+ *buf* i) v)))

(defun same-p (v n)
  "1 when the N bytes of the buffer are all V"
  (declare (type u32 v n))
  (let ((ok 1))
    (declare (type u32 ok))
    (dotimes (i n) (unless (= (mem-read 8 (+ *buf* i)) v) (setq ok 0)))
    ok))

(defun exists (p n)
  "1 when the host file named by the N bytes at P is there"
  (declare (type u32 p n))
  (let ((h (host-file-open p n)))
    (declare (type (signed-byte 32) h))
    (if (< h 0) 0 (progn (host-file-close (wrap 32 h)) 1))))

(defun image-block (p n k)
  "block K of the image named by the N bytes at P, read straight from the host file, all one byte -> it, else FFFFh"
  (declare (type u32 p n k))
  (let ((h (host-file-open p n)))
    (declare (type (signed-byte 32) h))
    (fill-buf 0 512)
    (host-file-read (wrap 32 h) (* k 512) *buf* 512)
    (host-file-close (wrap 32 h))
    (if (= (same-p (mem-read 8 *buf*) 512) 1) (mem-read 8 *buf*) #xFFFF)))

(defun make-image (p n blocks)
  "the image named by the N bytes at P: BLOCKS blocks, block K all the byte \"1\" + K"
  (declare (type u32 p n blocks))
  (let ((h (host-file-create p n)))
    (declare (type (signed-byte 32) h))
    (dotimes (k blocks)
      (fill-buf (+ 49 k) 512)
      (host-file-write (wrap 32 h) (* k 512) *buf* 512))
    (host-file-close (wrap 32 h))))

(defun run-start (m p n rw commit)
  "a run: the medium over the image, an empty map, BLK-STORE -> its answer"
  (declare (type blk m) (type u32 p n rw commit))
  (wmem-write 8 (+ +base+ +blk-overlay-map+) 0 :le)
  (blk-open m p n 512)
  (blk-set-overlay m +base+)
  (blk-store m p n rw commit))

(defun read-block (m k)
  "block K through the medium, all one byte -> it, else FFFFh"
  (declare (type blk m) (type u32 k))
  (fill-buf 0 512)
  (blk-read m k *buf*)
  (if (= (same-p (mem-read 8 *buf*) 512) 1) (mem-read 8 *buf*) #xFFFF))

(defun write-block (m k v)
  (declare (type blk m) (type u32 k v))
  (fill-buf v 512)
  (blk-write m k *buf*))

(defun clean ()
  (host-file-remove *nm* 9) (host-file-remove *nx* 13) (host-file-remove *nm2* 9) (host-file-remove *nx2* 13))

(define-entry main "main" ()
  (host-wmem-reserve 40)
  (setq *nm* (stage-alloc 16) *nx* (stage-alloc 16) *nm2* (stage-alloc 16) *nx2* (stage-alloc 16)
        *buf* (stage-alloc 4096))
  (put-literal *nm* "blk-t.img") (put-literal *nx* "blk-t.img.xov")
  (put-literal *nm2* "blk-u.img") (put-literal *nx2* "blk-u.img.xov")
  (clean)
  (make-image *nm* 9 8)
  (let ((m *m*))
    ;; 1. the first run
    (chk "1. a new overlay's file" (run-start m *nm* 9 0 0) +blk-store-new+)
    (write-block m 2 90)
    (chk "1. block 2 as written (Z)" (read-block m 2) 90)
    (chk "1. block 3 the image's (4)" (read-block m 3) 52)
    (blk-close m)
    (chk "1. the image's block 2 kept (3)" (image-block *nm* 9 2) 51)
    (chk "1. blk-t.img.xov made" (exists *nx* 13) 1)
    ;; 2. the next run
    (chk "2. the overlay's file loaded" (run-start m *nm* 9 0 0) +blk-store-loaded+)
    (chk "2. 1 block written" (blk-written m) 1)
    (chk "2. block 2 from the file (Z)" (read-block m 2) 90)
    (chk "2. block 1 the image's (2)" (read-block m 1) 50)
    (blk-close m)
    ;; 3. in place with an overlay not committed
    (chk "3. in place, the overlay not committed: refused" (run-start m *nm* 9 1 0) +blk-store-refused+)
    (chk "3. no writes" (if (blk-writable-p m) 1 0) 0)
    (blk-close m)
    ;; 4. a commit, then a new overlay's file
    (chk "4. committed, a new overlay's file" (run-start m *nm* 9 0 1) +blk-store-new+)
    (chk "4. the image's block 2 committed (Z)" (image-block *nm* 9 2) 90)
    (chk "4. block 2 through the medium (Z)" (read-block m 2) 90)
    (chk "4. no block written in the new file" (blk-written m) 0)
    (blk-close m)
    ;; 5. a commit and in place
    (chk "5. committed, then in place" (run-start m *nm* 9 1 1) +blk-store-rw+)
    (chk "5. no overlay's file left" (exists *nx* 13) 0)
    (write-block m 5 87)
    (chk "5. block 5 through the medium (W)" (read-block m 5) 87)
    (blk-close m)
    (chk "5. the image's block 5 written (W)" (image-block *nm* 9 5) 87)
    (chk "5. its block 6 kept (7)" (image-block *nm* 9 6) 55)
    ;; 6. an overlay's file of another image
    (make-image *nm2* 9 2)
    (chk "6. blk-u.img's overlay made" (run-start m *nm2* 9 0 0) +blk-store-new+)
    (blk-close m)
    (make-image *nm2* 9 3)
    (chk "6. blk-u.img of 3 blocks: the overlay's file does not fit, the run's" (run-start m *nm2* 9 0 0) +blk-store-run+)
    (write-block m 0 81)
    (chk "6. block 0 as written in the run (Q)" (read-block m 0) 81)
    (blk-close m)
    (chk "6. blk-u.img.xov left" (exists *nx2* 13) 1))
  (clean)
  (host-write-string "failures: ") (host-write-udec *fails*) (host-newline))

#-ctil (main)
