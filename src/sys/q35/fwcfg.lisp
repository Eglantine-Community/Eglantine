;;;; fwcfg.lisp - the Q35 machine's fw_cfg: its ports and the items it gives the firmware.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The device is src/dev/misc/fwcfg's, at QEMU's x86 ports ([QEMU-FWCFG]: the
;;;; selector 510h, the data 511h, the DMA address 514h-51Bh). The items,
;;;; made at boot in the staging area, are those of [QEMU-FWCFG] and of a
;;;; QEMU 11.1.2 q35 run ([QEMU-Q35] runs *unverified* for the keys past
;;;; the specification's):
;;;;
;;;;   0000h  "QEMU"                 0001h  ID: 3 (traditional and DMA)
;;;;   0002h  UUID: 16 zero bytes    0003h  RAM's size (64 bits)
;;;;   0004h  nographic (16 bits): 0 0005h  the CPUs (16 bits): 1
;;;;   000Eh  the boot menu: 0       000Fh  the CPUs at most (16 bits): 1
;;;;   8002h  IRQ0 override (32 bits): 1
;;;;   files: etc/e820 (RAM below 4 GiB, type 1, 20 bytes an entry)
;;;;
;;;; Not given yet: ACPI tables (etc/acpi/*, etc/table-loader), SMBIOS
;;;; (etc/smbios/*), bootorder, option ROMs (genroms/*): SeaBIOS makes its
;;;; own SMBIOS and MP tables and falls back to the CMOS boot order.

(in-package :sys.q35)

(declaim (type fwcfg *fwcfg*))
(defparameter *fwcfg* (make-fwcfg))

(define-q35-ports fwcfg (#x510 #x511) (#x514 #x51B))

(defun fwcfg-port-read (port size)
  (declare (type u32 port size))
  (cond ((= port #x511) (fwcfg-data-read *fwcfg*))
        ((and (= port #x514) (= size 4)) (fwcfg-dma-read *fwcfg* 0))
        ((and (= port #x518) (= size 4)) (fwcfg-dma-read *fwcfg* 1))
        (t 0)))

(defun fwcfg-port-write (port size v)
  (declare (type u32 port size v))
  (cond ((and (= port #x510) (>= size 2)) (fwcfg-select *fwcfg* (logand v #xFFFF)))
        ((and (= port #x514) (= size 4)) (fwcfg-dma-write *fwcfg* 0 v))
        ;; the low half starts the operation: what it writes is memory the CPU may run (the decode cache)
        ((and (= port #x518) (= size 4)) (fwcfg-dma-write *fwcfg* 1 v) (map-changed))
        (t nil))
  nil)

(defmacro stage-string (s)
  "the NUL-terminated bytes of literal S in the staging area -> their flat address"
  (let ((ea (gensym "EA")))
    `(let ((,ea (stage-alloc ,(+ 1 (length s)))))
       (declare (type u32 ,ea))
       ,@(loop for c across s for k from 0 collect `(mem-write 8 (+ ,ea ,k) ,(char-code c)))
       (mem-write 8 (+ ,ea ,(length s)) 0)
       ,ea)))

(defun fw-item (key size v)
  "item KEY: SIZE bytes (2, 4, 8) of V, little-endian"
  (declare (type u32 key size) (type u64 v))
  (let ((ea (stage-alloc size)))
    (declare (type u32 ea))
    (dotimes (k size) (mem-write 8 (+ ea k) (ldb (byte 8 (* 8 k)) v)))
    (fwcfg-add *fwcfg* key ea size))
  nil)

(defun fwcfg-items ()
  "the items, made again in the staging area (machine-boot resets it first)"
  (fwcfg-clear *fwcfg*)
  (fwcfg-reset *fwcfg*)
  (fwcfg-set-wide-memory *fwcfg* (ram-end))
  (let ((sig (stage-string "QEMU")))
    (declare (type u32 sig))
    (fwcfg-add *fwcfg* 0 sig 4))
  (fw-item 1 4 3)
  (let ((uuid (stage-alloc 16)))
    (declare (type u32 uuid))
    (dotimes (k 16) (mem-write 8 (+ uuid k) 0))
    (fwcfg-add *fwcfg* 2 uuid 16))
  (fw-item 3 8 *ram-size*)
  (fw-item 4 2 0)
  (fw-item 5 2 1)
  (fw-item #xE 2 0)
  (fw-item #xF 2 1)
  (fw-item #x8002 4 1)
  ;; etc/e820: struct { u64 address; u64 length; u32 type; } ([QEMU-FWCFG]'s "etc/e820" *unverified*)
  ;; the RAM below 4 GiB, and the RAM from 4 GiB when there is some (QEMU's q35 says both so)
  (let ((e (stage-alloc 40)) (n (if (> *ram-high* #x100000000) 2 1)))
    (declare (type u32 e n))
    (mem-write 64 e 0 :le)
    (mem-write 64 (+ e 8) *ram-top* :le)
    (mem-write 32 (+ e 16) 1 :le)
    (mem-write 64 (+ e 20) #x100000000 :le)
    (mem-write 64 (+ e 28) (- *ram-high* #x100000000) :le)
    (mem-write 32 (+ e 36) 1 :le)
    (fwcfg-add-file *fwcfg* (stage-string "etc/e820") e (* 20 n)))
  nil)
