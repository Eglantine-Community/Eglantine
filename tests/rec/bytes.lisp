;;;; bytes.lisp - each block's host bytes hashed as it is committed (the rec_bytes tests)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded after the recompiler and before a rec test's program: every block the
;;;; program's run commits prints one line,
;;;;
;;;;   bytes KEY LEN HASH
;;;;
;;;; KEY the guest key (its address, or its mode and address: rec-block-begin) or
;;;; the local code's pc, LEN its bytes, HASH their FNV-1a (64 bits). The host
;;;; addresses the host layer notes (src/rec/emit.lisp, rec-bytes-address: a
;;;; runtime entry, a link cell, a table of the run) hash as zeros, so the lines
;;;; are the same in every run and on every machine: the tests pin their x86
;;;; selection to the x86-64-v3 level and the x86v3 cost model (XSPE_X86_BYTES,
;;;; tests/CMakeLists.txt), not the building CPU's. A change in what an emitter
;;;; writes changes the line of each block it is in: the golden files name the
;;;; blocks a change of the host layer touches.
;;;; The program's own lines are not compared (lowcmp.cmake, ONLY): its own
;;;; test does that.

(in-package :rec)

(defconstant +bytes-notes+ 256 "the host addresses one block may hold")
(declaim (type (simple-array u32 (256)) *bytes-at*)
         (type (simple-array u8 (256)) *bytes-len*)
         (type u32 *bytes-notes*))
(defparameter *bytes-at* (make-array 256 :element-type 'u32 :initial-element 0)
  "where each noted host address starts in *rec-code*")
(defparameter *bytes-len* (make-array 256 :element-type 'u8 :initial-element 0)
  "its bytes")
(defparameter *bytes-notes* 0 "the notes of the block being written")
(declaim (type u8 *bytes-lost*))
(defparameter *bytes-lost* 0 "1: the block holds more host addresses than +bytes-notes+ (its line says so)")

(defun rec-bytes-address (n)
  "the N bytes before *rec-pos* hold a host address: noted. A note before the last one is of a new block (a
   block's positions only grow): the old notes go"
  (declare (type u8 n))
  (let ((at (- *rec-pos* n)))
    (declare (type u32 at))
    (when (and (> *bytes-notes* 0) (<= at (aref *bytes-at* (- *bytes-notes* 1))))
      (setq *bytes-notes* 0 *bytes-lost* 0))
    (if (>= *bytes-notes* +bytes-notes+)
        (setq *bytes-lost* 1)           ; the block's line says so
        (progn (setf (aref *bytes-at* *bytes-notes*) at (aref *bytes-len* *bytes-notes*) n)
               (setq *bytes-notes* (+ *bytes-notes* 1)))))
  nil)

(defun rec-bytes-block (key)
  "the line of the block in *rec-code* (*rec-pos* bytes) for KEY; its notes go"
  (declare (type u64 key))
  (let ((h #xCBF29CE484222325) (k 0) (skip 0))
    (declare (type u64 h) (type u32 k skip))
    (dotimes (i *rec-pos*)
      (when (and (< k *bytes-notes*) (= i (aref *bytes-at* k)))
        (setq skip (aref *bytes-len* k) k (+ k 1)))
      (let ((b (if (> skip 0) 0 (aref *rec-code* i))))
        (declare (type u8 b))
        (when (> skip 0) (setq skip (- skip 1)))
        (setq h (wrap 64 (* (logxor h b) #x100000001B3)))))
    (host-write-string "bytes ") (host-write-hex key 16)
    (host-write-string " ") (host-write-dec *rec-pos*)
    (host-write-string " ") (host-write-hex h 16)
    (when (= *bytes-lost* 1) (host-write-string " notes-lost"))
    (host-newline))
  (setq *bytes-notes* 0 *bytes-lost* 0)
  nil)
