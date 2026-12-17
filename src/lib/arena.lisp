;;;; arena.lisp - guest address arenas: a range cut into granules, allocated first fit at an alignment.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; An arena is a range of guest addresses cut into granules of 2^SHIFT
;;;; bytes (4 KiB, 64 KiB, ...), at most ARENA-MAX-GRANULES of them. LEN
;;;; holds an allocation's length in granules at its first granule; USED
;;;; marks every granule in use. It says which addresses are handed out:
;;;; the machine maps all of guest memory, so nothing is mapped here.
;;;;
;;;;   (arena-alloc a size align)  SIZE bytes, rounded up to granules, at an
;;;;                               address ALIGN-aligned (at least a granule)
;;;;                               from the arena's base, first fit -> the
;;;;                               address, 0 when there is no room
;;;;   (arena-take a addr size)    the granules of [ADDR, ADDR+SIZE) as one
;;;;                               allocation, when ADDR is on a granule and
;;;;                               all of them are free -> ADDR, else 0
;;;;   (arena-free a addr)         the allocation that starts at ADDR given
;;;;                               back -> its size in bytes, 0 for none
;;;;   (arena-owns a addr)         ADDR starts an allocation
;;;;   (arena-holds a addr)        ADDR lies inside an allocation
;;;;   (arena-start a addr)        the start of the allocation ADDR lies in,
;;;;                               0 for none
;;;;
;;;; Its users: the PS3's LV2 and HLE (src/sys/ps3/lv2/alloc.lisp) and the
;;;; Xbox Series X|S's XMem (src/os/xbox/hle/xmem.lisp).

(in-package :lib)

(defconstant arena-max-granules 32768)

(defstruct (arena (:conc-name arena-))
  (base 0 :type (unsigned-byte 32))
  (shift 12 :type (unsigned-byte 8))          ; granule = 2^shift bytes
  (count 0 :type (unsigned-byte 32))          ; granules in the arena
  (used-bytes 0 :type (unsigned-byte 32))
  (len (make-array 32768 :element-type '(unsigned-byte 16) :initial-element 0)
   :type (simple-array (unsigned-byte 16) (32768)))
  (used (make-array 32768 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (32768))))

(defun arena-size (a)
  (declare (type arena a))
  (ash (arena-count a) (arena-shift a)))

(defun arena-reset (a)
  (declare (type arena a))
  (setf (arena-used-bytes a) 0)
  (dotimes (i (min (arena-count a) arena-max-granules))
    (setf (aref (arena-len a) i) 0
          (aref (arena-used a) i) 0)))

(defun arena-mark (a i n)
  "granules I to I+N-1 of A one allocation"
  (declare (type arena a) (type (unsigned-byte 32) i n))
  (dotimes (k n) (setf (aref (arena-used a) (+ i k)) 1))
  (setf (aref (arena-len a) i) n)
  (setf (arena-used-bytes a) (+ (arena-used-bytes a) (ash n (arena-shift a))))
  nil)

(defun arena-run-free (a i n)
  "T when granules I to I+N-1 of A are all free"
  (declare (type arena a) (type (unsigned-byte 32) i n))
  (let ((free 1) (j 0))
    (declare (type (unsigned-byte 32) j) (type (unsigned-byte 1) free))
    (loop while (and (= free 1) (< j n)) do
      (when (/= (aref (arena-used a) (+ i j)) 0) (setq free 0))
      (setq j (+ j 1)))
    (= free 1)))

(defun arena-alloc (a size align)
  "-> the guest address of SIZE bytes (rounded up to granules) aligned to
   ALIGN (at least a granule), or 0 when there is no room"
  (declare (type arena a) (type (unsigned-byte 32) size align))
  (let* ((shift (arena-shift a))
         (n (ash (+ size (- (ash 1 shift) 1)) (- shift)))
         (step (max 1 (ash align (- shift))))
         (i 0))
    (declare (type (unsigned-byte 32) n step i))
    (when (or (= n 0) (> n (arena-count a)) (> n #xFFFF))
      (return-from arena-alloc 0))
    (loop while (<= (+ i n) (arena-count a)) do
      (when (arena-run-free a i n)
        (arena-mark a i n)
        (return-from arena-alloc (+ (arena-base a) (ash i shift))))
      (setq i (+ i step)))
    0))

(defun arena-take (a addr size)
  "the granules of [ADDR, ADDR+SIZE) one allocation of A when ADDR is on a granule and they are free -> ADDR, else 0"
  (declare (type arena a) (type (unsigned-byte 32) addr size))
  (let* ((shift (arena-shift a))
         (n (ash (+ size (- (ash 1 shift) 1)) (- shift))))
    (declare (type (unsigned-byte 32) n))
    (if (or (= n 0) (> n #xFFFF) (< addr (arena-base a))
            (/= (logand (- addr (arena-base a)) (- (ash 1 shift) 1)) 0)
            (> (+ (ash (- addr (arena-base a)) (- shift)) n) (arena-count a)))
        0
        (let ((i (ash (- addr (arena-base a)) (- shift))))
          (declare (type (unsigned-byte 32) i))
          (if (arena-run-free a i n)
              (progn (arena-mark a i n) addr)
              0)))))

(defun arena-owns (a addr)
  "T when ADDR is the start of an allocation of A"
  (declare (type arena a) (type (unsigned-byte 32) addr))
  (and (>= addr (arena-base a))
       (< (- addr (arena-base a)) (arena-size a))
       (= (logand (- addr (arena-base a)) (- (ash 1 (arena-shift a)) 1)) 0)
       (/= (aref (arena-len a) (ash (- addr (arena-base a)) (- (arena-shift a)))) 0)))

(defun arena-free (a addr)
  "free the allocation starting at ADDR; -> its size in bytes, 0 if none"
  (declare (type arena a) (type (unsigned-byte 32) addr))
  (if (not (arena-owns a addr))
      0
      (let* ((i (ash (- addr (arena-base a)) (- (arena-shift a))))
             (n (aref (arena-len a) i)))
        (dotimes (k n) (setf (aref (arena-used a) (+ i k)) 0))
        (setf (aref (arena-len a) i) 0)
        (setf (arena-used-bytes a) (- (arena-used-bytes a) (ash n (arena-shift a))))
        (ash n (arena-shift a)))))

(defun arena-holds (a addr)
  "T when ADDR lies inside an allocation of A"
  (declare (type arena a) (type (unsigned-byte 32) addr))
  (and (>= addr (arena-base a))
       (< (- addr (arena-base a)) (arena-size a))
       (/= (aref (arena-used a) (ash (- addr (arena-base a)) (- (arena-shift a)))) 0)))

(defun arena-start (a addr)
  "the start of the allocation of A that ADDR lies in, 0 for none"
  (declare (type arena a) (type (unsigned-byte 32) addr))
  (if (not (arena-holds a addr))
      0
      (let ((i (ash (- addr (arena-base a)) (- (arena-shift a)))))
        (declare (type (unsigned-byte 32) i))
        ;; back to the nearest start: the granules between it and I are its own
        (loop while (and (> i 0) (= (aref (arena-len a) i) 0)) do (setq i (- i 1)))
        (+ (arena-base a) (ash i (arena-shift a))))))
