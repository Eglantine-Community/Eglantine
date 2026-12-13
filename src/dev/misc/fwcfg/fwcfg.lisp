;;;; fwcfg.lisp - QEMU's firmware configuration device: the selector, the data register, the file directory, the DMA interface.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From [QEMU-FWCFG] (QEMU 11.1.2's docs/specs/fw_cfg): a 16-bit selector
;;;; chooses an item by its key and sets the data offset to 0; each read of
;;;; the data register gives the item's next byte (0 past its end). Key 19h
;;;; is the file directory: a big-endian count, then for each item of key
;;;; 20h and up its size (32 bits, big-endian), key (16 bits, big-endian),
;;;; 2 reserved bytes and its name (56 bytes, NUL terminated). Reading the
;;;; DMA address register gives "QEMU CFG"; writing a FWCfgDmaAccess's
;;;; physical address to it (big-endian, the low half last, which starts
;;;; the operation) runs it: control (bit 3 select: the key in bits 31:16,
;;;; bit 1 read, bit 2 skip, bit 4 write, bit 0 error), length, address,
;;;; all big-endian. The control word is written 0 when done, or with the
;;;; error bit. Writes to an item are refused (an error): no item here is
;;;; writable.
;;;;
;;;; The items are the machine's: each is its key and the flat address and
;;;; size of its bytes (FWCFG-ADD), a file also the flat address of its
;;;; name (FWCFG-ADD-FILE). Physical memory is the flat space as src/dev
;;;; devices see it (FWCFG-SET-MEMORY: physical address A below LIMIT is
;;;; flat address FLAT + A).

(in-package :dev.misc.fwcfg)

(defconstant +fwcfg-items+ 64)
(defconstant +key-file-dir+ #x19)
(defconstant +key-file-first+ #x20)
(defconstant +rf-write+ 0)
(defconstant +rf-memory+ 1)

(defmacro item-array (type) `(make-array +fwcfg-items+ :element-type ',type :initial-element 0))

(defstruct (fwcfg (:include dev) (:conc-name fwcfg-))
  (key (item-array u32) :type (simple-array u32 (64)))
  (ea (item-array u32) :type (simple-array u32 (64)))
  (size (item-array u32) :type (simple-array u32 (64)))
  (name (item-array u32) :type (simple-array u32 (64)))     ; a file's name, its flat address (0: not a file)
  (count 0 :type u32)
  (files 0 :type u32)
  (sel 0 :type u32)            ; the key selected
  (item 0 :type (signed-byte 32))   ; its index, -1 for none (-2: the file directory)
  (off 0 :type u32)
  (dmahi 0 :type u32)          ; the DMA address's high half, written first
  (mem 0 :type u32) (limit 0 :type u64) (wide 0 :type u8)   ; WIDE 1: memory is the wide space at its address
  (dmas 0 :type u64))          ; DMA operations run

(defun fwcfg-clear (f)
  "no items"
  (declare (type fwcfg f))
  (setf (fwcfg-count f) 0 (fwcfg-files f) 0)
  nil)

(defun fwcfg-reset (f)
  (declare (type fwcfg f))
  (setf (fwcfg-sel f) 0 (fwcfg-item f) -1 (fwcfg-off f) 0 (fwcfg-dmahi f) 0)
  nil)

(defun fwcfg-set-memory (f flat limit)
  "DMA's memory: physical address A below LIMIT is the flat address FLAT + A"
  (declare (type fwcfg f) (type u32 flat) (type u64 limit))
  (setf (fwcfg-mem f) flat (fwcfg-limit f) limit (fwcfg-wide f) 0)
  nil)

(defun fwcfg-set-wide-memory (f limit)
  "DMA's memory: physical address A below LIMIT is the wide space's A (a machine whose RAM is there: the Q35)"
  (declare (type fwcfg f) (type u64 limit))
  (setf (fwcfg-mem f) 0 (fwcfg-limit f) limit (fwcfg-wide f) 1)
  nil)

(defun dma-get32 (f a)
  (declare (type fwcfg f) (type u64 a))
  (if (= (fwcfg-wide f) 1) (wmem-read 32 a :le) (mem-read 32 (wrap 32 (+ (fwcfg-mem f) a)) :le)))

(defun dma-put32 (f a v)
  (declare (type fwcfg f) (type u64 a) (type u32 v))
  (if (= (fwcfg-wide f) 1) (wmem-write 32 a v :le) (mem-write 32 (wrap 32 (+ (fwcfg-mem f) a)) v :le))
  nil)

(defun dma-put8 (f a v)
  (declare (type fwcfg f) (type u64 a) (type u32 v))
  (if (= (fwcfg-wide f) 1) (wmem-write 8 a v) (mem-write 8 (wrap 32 (+ (fwcfg-mem f) a)) v))
  nil)

(defun fwcfg-add (f key ea size)
  "item KEY: SIZE bytes at flat address EA"
  (declare (type fwcfg f) (type u32 key ea size))
  (let ((i (fwcfg-count f)))
    (declare (type u32 i))
    (when (< i +fwcfg-items+)
      (setf (aref (fwcfg-key f) i) key (aref (fwcfg-ea f) i) ea (aref (fwcfg-size f) i) size (aref (fwcfg-name f) i) 0
            (fwcfg-count f) (+ i 1))))
  nil)

(defun fwcfg-add-file (f name ea size)
  "a file item named by the NUL-terminated bytes at flat address NAME: SIZE bytes at EA -> its key"
  (declare (type fwcfg f) (type u32 name ea size))
  (let ((key (+ +key-file-first+ (fwcfg-files f))) (i (fwcfg-count f)))
    (declare (type u32 key i))
    (when (< i +fwcfg-items+)
      (fwcfg-add f key ea size)
      (setf (aref (fwcfg-name f) i) name (fwcfg-files f) (+ (fwcfg-files f) 1)))
    key))

(defun find-item (f key)
  (declare (type fwcfg f) (type u32 key))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (if (= key +key-file-dir+)
        -2
        (progn
          (dotimes (i (fwcfg-count f)) (when (and (< r 0) (= (aref (fwcfg-key f) i) key)) (setq r i)))
          r))))

(defun fwcfg-select (f key)
  "the selector written KEY (its bits 13:0 with bit 15, the architecture's)"
  (declare (type fwcfg f) (type u32 key))
  (let ((k (logand key #xBFFF)))
    (declare (type u32 k))
    (setf (fwcfg-sel f) k (fwcfg-item f) (find-item f k) (fwcfg-off f) 0))
  nil)

(defun dir-byte (f o)
  "byte O of the file directory"
  (declare (type fwcfg f) (type u32 o))
  (if (< o 4)
      (ldb (byte 8 (* 8 (- 3 o))) (fwcfg-files f))
      (let* ((e (floor (- o 4) 64)) (p (mod (- o 4) 64)) (i 0) (n 0))
        (declare (type u32 e p i n))
        ;; the E-th file among the items
        (setq i +fwcfg-items+)
        (dotimes (k (fwcfg-count f))
          (when (/= (aref (fwcfg-name f) k) 0)
            (when (and (= n e) (= i +fwcfg-items+)) (setq i k))
            (setq n (+ n 1))))
        (cond ((>= i +fwcfg-items+) 0)
              ((< p 4) (ldb (byte 8 (* 8 (- 3 p))) (aref (fwcfg-size f) i)))
              ((< p 6) (ldb (byte 8 (* 8 (- 5 p))) (aref (fwcfg-key f) i)))
              ((< p 8) 0)
              (t (let ((name (aref (fwcfg-name f) i)) (z 0))
                   (declare (type u32 name z))
                   ;; the name up to its NUL, then zeros
                   (dotimes (k (- p 8)) (when (= (mem-read 8 (+ name k)) 0) (setq z 1)))
                   (if (= z 1) 0 (mem-read 8 (+ name (- p 8))))))))))

(defun item-byte (f o)
  "byte O of the selected item, 0 past its end"
  (declare (type fwcfg f) (type u32 o))
  (let ((i (fwcfg-item f)))
    (declare (type (signed-byte 32) i))
    (cond ((= i -2) (if (< o (+ 4 (* 64 (fwcfg-files f)))) (dir-byte f o) 0))
          ((< i 0) 0)
          ((< o (aref (fwcfg-size f) i)) (mem-read 8 (+ (aref (fwcfg-ea f) i) o)))
          (t 0))))

(defun fwcfg-data-read (f)
  "a byte read from the data register"
  (declare (type fwcfg f))
  (prog1 (item-byte f (fwcfg-off f))
    (setf (fwcfg-off f) (wrap 32 (+ (fwcfg-off f) 1)))))

(defun fwcfg-dma-read (f half)
  "the DMA address register's half HALF (0 the high, at 514h; 1 the low) as the port reads it: \"QEMU CFG\""
  (declare (type fwcfg f) (type u32 half) (ignorable f))
  (if (= half 0) #x554D4551 #x47464320))

(defun in-mem-p (f a n)
  (declare (type fwcfg f) (type u64 a n))
  (and (< a (fwcfg-limit f)) (<= n (- (fwcfg-limit f) a))))

(defun be32-at (f a)
  (declare (type fwcfg f) (type u64 a))
  (dev-bswap32 (dma-get32 f a)))

(defun run-dma (f a)
  "the FWCfgDmaAccess at physical address A"
  (declare (type fwcfg f) (type u64 a))
  (setf (fwcfg-dmas f) (+ (fwcfg-dmas f) 1))
  (if (not (in-mem-p f a 16))
      (dev-refuse f +rf-memory+ "fwcfg: a DMA access structure at " (hex a 16) " is outside memory")
      (let* ((ctl (be32-at f a)) (len (be32-at f (+ a 4)))
             (dst (logior (ash (be32-at f (+ a 8)) 32) (be32-at f (+ a 12)))) (err 0))
        (declare (type u32 ctl len err) (type u64 dst))
        (when (logbitp 3 ctl) (fwcfg-select f (ash ctl -16)))
        (cond ((logbitp 1 ctl)
               (if (not (in-mem-p f dst len))
                   (setq err 1)
                   (dotimes (k len)
                     (dma-put8 f (+ dst k) (item-byte f (+ (fwcfg-off f) k)))))
               (setf (fwcfg-off f) (wrap 32 (+ (fwcfg-off f) len))))
              ((logbitp 4 ctl)
               (dev-refuse f +rf-write+ "fwcfg: a DMA write to item " (hex (fwcfg-sel f) 4) ": no item is writable")
               (setq err 1))
              ((logbitp 2 ctl) (setf (fwcfg-off f) (wrap 32 (+ (fwcfg-off f) len))))
              (t nil))
        (dma-put32 f a (if (= err 1) (dev-bswap32 1) 0))))
  nil)

(defun fwcfg-dma-write (f half v)
  "the DMA address register's half HALF (0 high, 1 low) written V as the port takes it (the bytes in memory order:
   big-endian); the low half runs the operation"
  (declare (type fwcfg f) (type u32 half v))
  (if (= half 0)
      (setf (fwcfg-dmahi f) (dev-bswap32 v))
      (progn
        (run-dma f (logior (ash (fwcfg-dmahi f) 32) (dev-bswap32 v)))
        (setf (fwcfg-dmahi f) 0)))
  nil)
