;;;; pfs.lisp - a partition's file table, PFS0 (an NSP's, an ExeFS's) or HFS0 (a gamecard's), staged.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; ([HACTOOL] pfs0.h, hfs0.h, xci.c; [SWITCHBREW] "NCA".) A partition
;;;; starts with its table: the magic, the number of files, the size of the
;;;; string table, a reserved word; an entry for each file (PFS0: 18h bytes,
;;;; HFS0: 40h), each the file's offset and size (u64s), its name's offset
;;;; in the string table (u32), then the PFS0's reserved word or the HFS0's
;;;; hashed size, reserved word and SHA-256; then the string table, the
;;;; names ending in NUL. A file's offset counts from the end of the table.
;;;; Every number is little-endian.
;;;;
;;;; The table is staged whole (PFS-STAGE: a partition in a host file or in
;;;; an NCA's section, read through the caller's reader); the functions
;;;; below read it where it is staged.

(in-package :os.horizon)

;; the little-endian u16, u32 and u64 at F + OFF of the flat space
(defmacro at16 (f off) `(bswap 16 (mem-read 16 (+ ,f ,off))))
(defmacro at32 (f off) `(bswap 32 (mem-read 32 (+ ,f ,off))))
(defmacro at64 (f off) `(bswap 64 (mem-read 64 (+ ,f ,off))))

(defconstant pfs-files-max 4096)      ; more files than a dump's partition has: past it the table is not one
(defconstant pfs-strings-max #x100000)

(defun pfs-entry-bytes (p)
  "the bytes of an entry of the table staged at P: 18h for a PFS0, 40h for an HFS0, 0 for neither"
  (declare (type u32 p))
  (cond ((bytes= p "PFS0") #x18) ((bytes= p "HFS0") #x40) (t 0)))

(defun pfs-count (p)
  (declare (type u32 p))
  (at32 p 4))

(defun pfs-table-bytes (p)
  "the bytes of the table whose first 10h bytes are staged at P: the header, the entries and the strings; 0 when
   it is not a table, or one past the limits"
  (declare (type u32 p))
  (let ((e (pfs-entry-bytes p)) (n (at32 p 4)) (s (at32 p 8)))
    (declare (type u32 e n s))
    (if (or (= e 0) (> n pfs-files-max) (> s pfs-strings-max)) 0 (+ #x10 (* n e) s))))

(defun pfs-entry (p i)
  "the address of entry I of the table at P"
  (declare (type u32 p i))
  (+ p #x10 (* i (pfs-entry-bytes p))))

(defun pfs-file-offset (p i)
  "file I's offset from the partition's start: past the table"
  (declare (type u32 p i))
  (+ (pfs-table-bytes p) (at64 (pfs-entry p i) 0)))

(defun pfs-file-size (p i)
  (declare (type u32 p i))
  (at64 (pfs-entry p i) 8))

(defun pfs-file-name (p i)
  "the address of file I's name (it ends in a NUL)"
  (declare (type u32 p i))
  (+ p #x10 (* (pfs-count p) (pfs-entry-bytes p)) (at32 (pfs-entry p i) #x10)))

(defun pfs-name-length (p i)
  (declare (type u32 p i))
  (let ((strings (+ p #x10 (* (pfs-count p) (pfs-entry-bytes p)))) (at (at32 (pfs-entry p i) #x10)))
    (declare (type u32 strings at))
    (if (>= at (at32 p 8)) 0 (cstr-len (+ strings at) (- (at32 p 8) at)))))

(defun pfs-find (p name nlen)
  "the file of the table at P named by the NLEN bytes at NAME -> its index, or the count when there is none"
  (declare (type u32 p name nlen))
  (let ((n (pfs-count p)) (found (pfs-count p)))
    (declare (type u32 n found))
    (dotimes (i n)
      (when (and (= found n) (= (pfs-name-length p i) nlen))
        (let ((at (pfs-file-name p i)) (same 1))
          (declare (type u32 at same))
          (dotimes (k nlen) (when (/= (mem-read 8 (+ at k)) (mem-read 8 (+ name k))) (setq same 0)))
          (when (= same 1) (setq found i)))))
    found))

(defmacro pfs-name-ends (p i suffix)
  "T when file I's name ends in the literal SUFFIX, without case"
  (let ((n (gensym "N")) (a (gensym "A")))
    `(let ((,n (pfs-name-length ,p ,i)) (,a (pfs-file-name ,p ,i)))
       (declare (type u32 ,n ,a))
       (and (>= ,n ,(length suffix))
            ,@(loop for c across suffix for k from 0
                    collect `(= (upcase8 (mem-read 8 (+ ,a (- ,n ,(- (length suffix) k))))) ,(char-code (char-upcase c))))))))

(defmacro pfs-stage (read src off)
  "the table of the partition at OFF of SRC staged, read by (READ src off ea n) -> 0 or -1: its address, or 0 when it
   is not a table or cannot be read"
  (let ((h (gensym "H")) (n (gensym "N")) (p (gensym "P")) (s (gensym "S")) (o (gensym "O")))
    `(let* ((,s ,src) (,o ,off) (,h (stage-alloc #x10)))
       (declare (type u32 ,h))
       (if (or (= ,h 0) (/= (,read ,s ,o ,h #x10) 0) (= (pfs-table-bytes ,h) 0))
           0
           (let* ((,n (pfs-table-bytes ,h)) (,p (stage-alloc ,n)))
             (declare (type u32 ,n ,p))
             (if (or (= ,p 0) (/= (,read ,s ,o ,p ,n) 0)) 0 ,p))))))
