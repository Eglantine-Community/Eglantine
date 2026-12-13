;;;; blk.lisp - a block medium: a host image, raw or Android sparse, read on demand, under a write overlay.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The blocks of every device over an image (an SD card and its eMMC,
;;;; src/dev/storage/sdcard; an ATA disk and an ATAPI drive, src/dev/storage/ata) come from
;;;; here; each device keeps its own capacity and how its addresses map to
;;;; the medium's blocks of BS bytes (BLK-OPEN).
;;;;
;;;;   * The image is a host file: a raw image (block 0 first; past its end
;;;;     the medium reads zeros), or an Android sparse image ([SIMG]:
;;;;     img2simg's output), which holds only the blocks with data and gives
;;;;     the whole capacity in its header, so a large medium costs only its
;;;;     data. A sparse image's chunks are indexed when it is opened (in
;;;;     staging): RAW (the blocks in the file), FILL (a 32-bit pattern),
;;;;     DONT_CARE (zeros); CRC32 chunks hold no blocks. BLK-BYTES is the raw
;;;;     image's size or the sparse image's capacity.
;;;;   * The overlay holds what is written (BLK-WRITE), in the wide space from
;;;;     the base the machine gives (BLK-SET-OVERLAY): block N at BASE + N x
;;;;     BS, a bit a block from BASE + +BLK-OVERLAY-MAP+ saying it was written.
;;;;     The wide space is sparse: only the blocks written take memory, and
;;;;     nothing reaches the host's disk: the image is never written, and the
;;;;     writes last the run. A medium over +BLK-OVERLAY-MAX+ bytes takes no
;;;;     overlay (its device says so); without one the device refuses writes.
;;;;   * Two devices may share one medium (BLK-SHARE: an eMMC in a window of
;;;;     the SD card's image): the same image, index and overlay.

(in-package :dev.storage.blk)

(defconstant +simg-magic+ #xED26FF3A)
(defconstant +simg-raw+ #xCAC1)
(defconstant +simg-fill+ #xCAC2)
(defconstant +simg-crc32+ #xCAC4)
(defconstant +blk-overlay-map+ #x2000000000)  ; the written bits, 128 GiB above the overlay's base
(defconstant +blk-overlay-max+ #x2000000000)  ; the largest medium an overlay takes

(defstruct (blk (:conc-name blk-))
  (file -1 :type (signed-byte 32))        ; the image's host handle, -1 none
  (bytes 0 :type (unsigned-byte 64))      ; the raw image's size, or the sparse image's capacity
  (bs 512 :type (unsigned-byte 32))       ; the block size of BLK-READ and BLK-WRITE
  (sparse 0 :type (unsigned-byte 32))     ; 1: an Android sparse image
  (index 0 :type (unsigned-byte 32))      ; its chunks' index in the flat space, 32 bytes each
  (chunks 0 :type (unsigned-byte 32))     ; the chunks indexed
  (overlay 0 :type (unsigned-byte 64))    ; the write overlay's base in the wide space, 0 none
  (written 0 :type (unsigned-byte 64)))   ; blocks written to the overlay

(defun blk-sparse-index (m h)
  "index the Android sparse image open as H ([SIMG]: a 28-byte header, then chunks of a 12-byte header and
   their data) -> its capacity in bytes, 0 when it is not one this reads"
  (declare (type blk m) (type (signed-byte 32) h))
  (let ((hd (stage-alloc 64)))
    (host-file-read h 0 hd 28)
    (let ((fhs (mem-read 16 (+ hd 8) :le)) (chs (mem-read 16 (+ hd 10) :le))
          (bsz (mem-read 32 (+ hd 12) :le)) (blks (mem-read 32 (+ hd 16) :le))
          (n (mem-read 32 (+ hd 20) :le)))
      (if (or (/= (mem-read 16 (+ hd 4) :le) 1) (< fhs 28) (< chs 12) (= bsz 0) (/= (mod bsz 512) 0)
              (> n #x100000))
          (progn (say 0 "blk: an Android sparse image this does not read: version " (udec (mem-read 16 (+ hd 4) :le))
                      ", headers of " (udec fhs) " and " (udec chs) " bytes, blocks of " (udec bsz) " bytes, "
                      (udec n) " chunks (read: version 1, headers of 28 and 12 bytes at least, blocks of a"
                      " multiple of 512 bytes, a million chunks at most)")
                 0)
          (let ((ix (stage-alloc (* 32 (max n 1)))) (foff fhs) (coff 0) (k 0))
            (dotimes (i n)
              (host-file-read h foff hd 12)
              (let ((type (mem-read 16 hd :le)) (tot (mem-read 32 (+ hd 8) :le))
                    (len (* (mem-read 32 (+ hd 4) :le) bsz)))
                (unless (= type +simg-crc32+)
                  (mem-write 64 (+ ix (* 32 k)) coff :le)
                  (mem-write 64 (+ ix (* 32 k) 8) len :le)
                  (mem-write 32 (+ ix (* 32 k) 16) type :le)
                  (if (= type +simg-fill+)
                      (progn (host-file-read h (+ foff chs) hd 4)
                             (mem-write 64 (+ ix (* 32 k) 24) (mem-read 32 hd :le) :le))
                      (mem-write 64 (+ ix (* 32 k) 24) (+ foff chs) :le))
                  (setq coff (+ coff len) k (+ k 1)))
                (setq foff (+ foff tot))))
            (setf (blk-index m) ix (blk-chunks m) k (blk-sparse m) 1)
            (* bsz blks))))))

(defun blk-open (m path len bs)
  "the medium's image: the host file named by the LEN bytes at flat PATH, raw or an Android sparse image, in
   blocks of BS bytes (a multiple of 512) -> 1, 0 when it cannot be opened or read, or is empty (the medium's
   image is then the one it had)"
  (declare (type blk m) (type u32 path len bs))
  (let ((h (host-file-open path len)))
    (if (< h 0)
        0
        (let ((magic (stage-alloc 64)) (n (host-file-size h)))
          (setf (blk-sparse m) 0 (blk-chunks m) 0)
          (host-file-read h 0 magic 4)
          (when (and (>= n 28) (= (mem-read 32 magic :le) +simg-magic+))
            (setq n (blk-sparse-index m h)))
          (if (= n 0)
              (progn (host-file-close h) 0)
              (progn (setf (blk-file m) h (blk-bytes m) n (blk-bs m) bs) 1))))))

(defun blk-close (m)
  "no image: the host file closed"
  (declare (type blk m))
  (when (>= (blk-file m) 0) (host-file-close (blk-file m)))
  (setf (blk-file m) -1 (blk-bytes m) 0 (blk-sparse m) 0 (blk-chunks m) 0)
  nil)

(defun blk-present-p (m)
  (declare (type blk m))
  (>= (blk-file m) 0))

(defun blk-set-overlay (m base)
  "the write overlay at BASE in the wide space (sparse: nothing taken until written); 0: none"
  (declare (type blk m) (type u64 base))
  (setf (blk-overlay m) base)
  nil)

(defun blk-share (m src)
  "medium M the same as SRC: its image, index and overlay (an eMMC in the SD card's image)"
  (declare (type blk m src))
  (setf (blk-file m) (blk-file src) (blk-bytes m) (blk-bytes src) (blk-bs m) (blk-bs src) (blk-sparse m) (blk-sparse src)
        (blk-index m) (blk-index src) (blk-chunks m) (blk-chunks src) (blk-overlay m) (blk-overlay src))
  nil)

;;; ---- the blocks: the image under the overlay ------------------------------------------------------

(defun blk-written-p (m n)
  (declare (type blk m) (type u64 n))
  (and (/= (blk-overlay m) 0)
       (logbitp (logand n 7) (wmem-read 8 (+ (blk-overlay m) +blk-overlay-map+ (ash n -3)) :le))))

(defun blk-chunk-of (m off)
  "the index entry of the chunk holding byte OFF of a sparse image, its flat address; 0 when none does"
  (declare (type blk m) (type u64 off))
  (let ((lo 0) (hi (blk-chunks m)) (ix (blk-index m)))
    (loop while (< lo hi) do
      (let* ((mid (ash (+ lo hi) -1)) (e (+ ix (* 32 mid))) (start (mem-read 64 e :le)))
        (cond ((< off start) (setq hi mid))
              ((>= off (+ start (mem-read 64 (+ e 8) :le))) (setq lo (+ mid 1)))
              (t (setq lo mid hi mid)))))
    (if (and (< lo (blk-chunks m))
             (let ((e (+ ix (* 32 lo)))) (and (>= off (mem-read 64 e :le))
                                               (< off (+ (mem-read 64 e :le) (mem-read 64 (+ e 8) :le))))))
        (+ ix (* 32 lo))
        0)))

(defun blk-sparse-read (m off ea)
  "the 512 bytes at byte OFF of a sparse image (a chunk is whole blocks of a multiple of 512) to flat EA"
  (declare (type blk m) (type u64 off) (type u32 ea))
  (let ((e (blk-chunk-of m off)))
    (if (= e 0)
        (dotimes (i 512) (mem-write 8 (+ ea i) 0))
        (let ((type (mem-read 32 (+ e 16) :le)) (d (mem-read 64 (+ e 24) :le)))
          (cond ((= type +simg-raw+) (host-file-read (blk-file m) (+ d (- off (mem-read 64 e :le))) ea 512))
                ((= type +simg-fill+) (dotimes (i 512) (mem-write 8 (+ ea i) (ldb (byte 8 (* 8 (logand i 3))) d))))
                (t (dotimes (i 512) (mem-write 8 (+ ea i) 0)))))))
  nil)

(defun blk-read (m n ea)
  "block N (BS bytes) to the flat space at EA: the overlay's when written there, else the image's (zeros past a
   raw image's end and where a sparse image has no data)"
  (declare (type blk m) (type u64 n) (type u32 ea))
  (let* ((bs (blk-bs m)) (off (* n bs)))
    (cond ((blk-written-p m n)
           (dotimes (i bs) (mem-write 8 (+ ea i) (wmem-read 8 (+ (blk-overlay m) off i)))))
          ((= (blk-sparse m) 1)
           (dotimes (k (floor bs 512)) (blk-sparse-read m (+ off (* 512 k)) (+ ea (* 512 k)))))
          (t (dotimes (i bs) (mem-write 8 (+ ea i) 0))
             (when (< off (blk-bytes m))
               (host-file-read (blk-file m) off ea (min bs (- (blk-bytes m) off)))))))
  nil)

(defun blk-write (m n ea)
  "BS bytes at flat EA to block N, in the overlay (the device checked there is one)"
  (declare (type blk m) (type u64 n) (type u32 ea))
  (let* ((bs (blk-bs m)) (base (blk-overlay m)) (off (* n bs)))
    (dotimes (i bs) (wmem-write 8 (+ base off i) (mem-read 8 (+ ea i))))
    (unless (blk-written-p m n)
      (setf (blk-written m) (+ (blk-written m) 1))
      (let ((mp (+ base +blk-overlay-map+ (ash n -3))))
        (wmem-write 8 mp (logior (wmem-read 8 mp :le) (ash 1 (logand n 7))) :le))))
  nil)
