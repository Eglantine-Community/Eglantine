;;;; pflash.lisp - tests of the CFI flash: read array, status, program, block erase, read only, OVMF's probe.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A flash of the test's own, 8 KiB of the staging area; the commands are
;;;; [QEMU-PFLASH]'s. OVMF's probe of its variable store (edk2's
;;;; QemuFlashFvbServicesRuntimeDxe, QemuFlashDetected) writes 70h and
;;;; reads the status where a byte of the array was, then 50h and FFh.

(in-package :dev.storage.pflash)

(declaim (type pflash *f*) (type u32 *fails* *ea*))
(defparameter *f* (make-pflash))
(defparameter *fails* 0)
(defparameter *ea* #x10000)

(defun chk (what got want)
  (declare (type u64 got want))
  (host-write-string (if (= got want) "ok " "FAIL ")) (host-write-string what) (host-write-string ": ")
  (host-write-hex got 8)
  (unless (= got want)
    (host-write-string " want ") (host-write-hex want 8)
    (setq *fails* (+ *fails* 1)))
  (host-newline))

(defun main ()
  (dotimes (k #x2000) (mem-write 8 (+ *ea* k) (logand k #xFF)))
  (pflash-attach *f* *ea* #x2000 0)
  (pflash-reset *f*)
  (chk "array" (pflash-read *f* #x1234 4) #x37363534)
  ;; OVMF's probe: a flash, not RAM or ROM
  (pflash-write *f* #x10 1 #x70)
  (chk "status in the array's place" (pflash-read *f* #x10 1) #x80)
  (chk "status twice in 32 bits" (pflash-read *f* #x10 4) #x800080)
  (pflash-write *f* #x10 1 #x50)
  (chk "after 50h, the array" (pflash-read *f* #x10 1) #x10)
  ;; a program
  (pflash-write *f* #x100 1 #x10)
  (pflash-write *f* #x100 1 #xA5)
  (chk "status after a program" (pflash-read *f* #x100 1) #x80)
  (pflash-write *f* 0 1 #xFF)
  (chk "programmed" (pflash-read *f* #x100 1) #xA5)
  ;; a block erase of the second block
  (pflash-write *f* #x1800 1 #x20)
  (pflash-write *f* #x1800 1 #xD0)
  (pflash-write *f* 0 1 #xFF)
  (chk "erased" (pflash-read *f* #x1000 4) #xFFFFFFFF)
  (chk "erased to the block's end" (pflash-read *f* #x1FFC 4) #xFFFFFFFF)
  (chk "the first block kept" (pflash-read *f* #xFFC 4) #xFFFEFDFC)
  (chk "writes" (pflash-writes *f*) 2)
  ;; read only: the program fails in the status, the array kept
  (pflash-attach *f* *ea* #x2000 1)
  (pflash-write *f* #x200 1 #x40)
  (pflash-write *f* #x200 1 0)
  (chk "read-only status" (pflash-read *f* #x200 1) #x90)
  (pflash-write *f* 0 1 #x50)
  (chk "read-only array" (pflash-read *f* #x200 1) 0)
  (host-write-string "failures: ") (host-write-udec *fails*)
  (host-newline))

#-ctil (main)
