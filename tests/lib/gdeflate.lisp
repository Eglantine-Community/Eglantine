;;;; gdeflate.lisp - lib's GDeflate tile decoder (src/lib/gdeflate.lisp) on tile streams this test builds.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Evaluated (lib_gdeflate) and lowered (lower_lib_gdeflate); both print the same. The streams are built here by an
;;;; encoder that follows the reader's own schedule (each turn's bits go to the lane the turn falls on, and the 32-bit
;;;; packets are served in the order the reader refills), so a mistake in the lane order shows as a wrong byte, not as
;;;; a stream that agrees with the decoder by construction only where both are wrong the same way. Its schedule is
;;;; written from the same verbatim sources as the decoder ([GDEFLATE], [LIBDEFLATE-GDEFLATE]); no console's or
;;;; reference's output is used. Cases: one stored block (100 bytes); two tiles, the first two stored blocks, the last
;;;; one; a fixed block of two literals and a length-4 match whose distance is decoded in the block's last round; and
;;;; refusals (a bad magic, a truncated header, a room too small). The golden is the kit's output only.
(in-package :lib)

(defconstant gt-lane-bits 20000)
(defconstant gt-ev-max 80000)

(declaim (type (simple-array u8 (640000)) *gt-bits*)
         (type (simple-array u32 (32)) *gt-nbits* *gt-pk*)
         (type (simple-array s32 (32)) *gt-bl*)
         (type (simple-array u8 (80000)) *gt-ev-lane* *gt-ev-n* *gt-ev-kind*)
         (type u32 *gt-nev* *gt-npk* *gt-fails*))

(defparameter *gt-bits* (make-array 640000 :element-type 'u8 :initial-element 0))
(defparameter *gt-nbits* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gt-pk* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gt-bl* (make-array 32 :element-type 's32 :initial-element 0))
(defparameter *gt-ev-lane* (make-array 80000 :element-type 'u8 :initial-element 0))
(defparameter *gt-ev-n* (make-array 80000 :element-type 'u8 :initial-element 0))
(defparameter *gt-ev-kind* (make-array 80000 :element-type 'u8 :initial-element 0))
(defparameter *gt-nev* 0)
(defparameter *gt-npk* 0)
(defparameter *gt-fails* 0)

;; the encoder's pass 1: the bits of each lane in the order the reader pops them, and the events of the reader:
;; (lane, n, kind): n bits popped from the lane, then (kind 1) an ENSURE on it, which is the packet refill the reader does
(defun gt-raw (lane value nbits)
  "NBITS of VALUE appended to LANE, least significant first (the header fields, LEN, a stored byte, extra bits)"
  (declare (type u32 lane value nbits))
  (dotimes (j nbits)
    (setf (aref *gt-bits* (+ (* lane gt-lane-bits) (aref *gt-nbits* lane)))
          (logand (ash value (- j)) 1))
    (setf (aref *gt-nbits* lane) (+ (aref *gt-nbits* lane) 1)))
  nil)

(defun gt-code (lane code nbits)
  "a Huffman code of NBITS appended to LANE, most significant bit first (RFC 1951 3.1.1)"
  (declare (type u32 lane code nbits))
  (dotimes (j nbits)
    (gt-raw lane (logand (ash code (- (- nbits 1 j))) 1) 1))
  nil)

(defun gt-event (lane n kind)
  (declare (type u32 lane n kind))
  (setf (aref *gt-ev-lane* *gt-nev*) lane
        (aref *gt-ev-n* *gt-nev*) n
        (aref *gt-ev-kind* *gt-nev*) kind)
  (setq *gt-nev* (+ *gt-nev* 1))
  nil)

(defun gt-tile-begin ()
  "a tile starts as the reader's init: one packet for each lane, lane 0 current"
  (dotimes (k 32)
    (setf (aref *gt-nbits* k) 0 (aref *gt-pk* k) 0 (aref *gt-bl* k) 0))
  (setq *gt-nev* 0 *gt-npk* 0)
  (dotimes (k 32) (gt-event k 0 1))
  nil)

(defun gt-stored-block (src len final)
  "a stored block of LEN bytes at SRC: the header and LEN in lane 0, one byte a turn from lane 0, then the block's last
   round (32 advances from the lane the bytes end on)"
  (declare (type u32 src len final))
  (gt-raw 0 final 1)
  (gt-raw 0 0 2)
  (gt-event 0 3 0)
  (gt-event 0 0 1)
  (gt-raw 0 len 16)
  (gt-event 0 16 0)
  (dotimes (k len)
    (let ((lane (mod k 32)))
      (gt-raw lane (mem-read 8 (+ src k)) 8)
      (gt-event lane 8 1)))
  (dotimes (j 32) (gt-event (mod (+ len j) 32) 0 1))
  nil)

(defun gt-emit (lane out)
  "packet number pk[LANE] of LANE's bits (zero past its end), little-endian, at OUT + 4 * the packets so far"
  (declare (type u32 lane out))
  (let ((v 0) (base (aref *gt-pk* lane)))
    (declare (type u32 v base))
    (dotimes (j 32)
      (let ((idx (+ (* base 32) j)))
        (declare (type u32 idx))
        (when (< idx (aref *gt-nbits* lane))
          (setq v (logior v (ash (aref *gt-bits* (+ (* lane gt-lane-bits) idx)) j))))))
    (dotimes (b 4)
      (mem-write 8 (+ out (* 4 *gt-npk*) b) (logand (ash v (- (* 8 b))) #xFF)))
    (setf (aref *gt-pk* lane) (+ (aref *gt-pk* lane) 1))
    (setq *gt-npk* (+ *gt-npk* 1))
    nil))

(defun gt-serialize (out)
  "pass 2: the events in order; an ENSURE on a lane that holds fewer than 32 bits serves it its next packet. OUT gets
   the tile's packets -> the tile's length in bytes"
  (declare (type u32 out))
  (dotimes (i *gt-nev*)
    (let* ((lane (aref *gt-ev-lane* i))
           (n (aref *gt-ev-n* i))
           (kind (aref *gt-ev-kind* i)))
      (declare (type u32 lane n kind))
      (setf (aref *gt-bl* lane) (- (aref *gt-bl* lane) n))
      (when (and (= kind 1) (< (aref *gt-bl* lane) 32))
        (gt-emit lane out)
        (setf (aref *gt-bl* lane) (+ (aref *gt-bl* lane) 32)))))
  (* 4 *gt-npk*))

(defun gt-stream (src n dst)
  "the stored-block stream of N bytes at SRC into DST: tiles of 64 KiB, each in blocks of at most 60000 bytes, with the
   header and table of [GDEFLATE]'s TileStream.h and GDeflateDecompress.cpp -> the stream's length"
  (declare (type u32 src n dst))
  (let* ((tiles (ceiling n 65536))
         (lastf (mod n 65536))
         (data (+ dst 8 (* 4 tiles)))
         (cursor data)
         (last-len 0))
    (declare (type u32 tiles lastf data cursor last-len))
    (mem-write 8 dst 4)
    (mem-write 8 (+ dst 1) #xFB)
    (mem-write 8 (+ dst 2) (logand tiles #xFF))
    (mem-write 8 (+ dst 3) (ash tiles -8))
    (let ((flags (logior 1 (ash lastf 2))))
      (declare (type u32 flags))
      (dotimes (b 4) (mem-write 8 (+ dst 4 b) (logand (ash flags (- (* 8 b))) #xFF))))
    (dotimes (i tiles)
      (let* ((start (- cursor data))
             (tsize (min 65536 (- n (* i 65536))))
             (off 0))
        (declare (type u32 start tsize off))
        (gt-tile-begin)
        (loop
          (when (>= off tsize) (return))
          (let* ((len (min 60000 (- tsize off))))
            (declare (type u32 len))
            (gt-stored-block (+ src (* i 65536) off) len (if (= (+ off len) tsize) 1 0))
            (setq off (+ off len))))
        (let ((tlen (gt-serialize cursor)))
          (declare (type u32 tlen))
          (when (> i 0)
            (dotimes (b 4) (mem-write 8 (+ dst 8 (* 4 i) b) (logand (ash start (- (* 8 b))) #xFF))))
          (setq last-len tlen)
          (setq cursor (+ cursor tlen)))))
    (dotimes (b 4) (mem-write 8 (+ dst 8 b) (logand (ash last-len (- (* 8 b))) #xFF)))
    (- cursor dst)))

(defun gt-fixed-match (dst)
  "one fixed block at DST: literal 'A', literal 'B', a length 4 whose distance 2 is decoded in the last round, then
   the end of block. The output is ABABAB -> the stream's length"
  (declare (type u32 dst))
  (gt-tile-begin)
  (gt-raw 0 1 1)
  (gt-raw 0 1 2)
  (gt-event 0 3 0)
  (gt-event 0 0 1)
  (gt-code 0 #x71 8)
  (gt-event 0 8 1)
  (gt-code 1 #x72 8)
  (gt-event 1 8 1)
  (gt-code 2 2 7)
  (gt-event 2 7 1)
  (gt-code 3 0 7)
  (gt-event 3 7 0)
  (dotimes (j 32)
    (let ((lane (mod (+ 3 j) 32)))
      (when (= lane 2)
        (gt-code 2 1 5)
        (gt-event 2 5 0))
      (gt-event lane 0 1)))
  (let ((tlen (gt-serialize (+ dst 12))))
    (declare (type u32 tlen))
    (mem-write 8 dst 4)
    (mem-write 8 (+ dst 1) #xFB)
    (mem-write 8 (+ dst 2) 1)
    (mem-write 8 (+ dst 3) 0)
    (dotimes (b 4) (mem-write 8 (+ dst 4 b) (logand (ash (logior 1 (ash 6 2)) (- (* 8 b))) #xFF)))
    (dotimes (b 4) (mem-write 8 (+ dst 8 b) (logand (ash tlen (- (* 8 b))) #xFF)))
    (+ 12 tlen)))

(defun gt-check (what got want-n ok-p)
  "one case said: its decoded length, and whether its bytes are as the test made them"
  (declare (type u32 want-n) (type s32 got))
  (host-write-string what)
  (host-write-string ": ")
  (host-write-udec want-n)
  (host-write-string " bytes, ")
  (if (and (= got want-n) (= ok-p 1))
      (host-write-string "ok")
      (progn (setq *gt-fails* (+ *gt-fails* 1)) (host-write-string "WRONG")))
  (host-newline)
  nil)

(defun gt-same (a b n)
  "1 when the N bytes at A and at B are equal"
  (declare (type u32 a b n))
  (dotimes (i n)
    (when (/= (mem-read 8 (+ a i)) (mem-read 8 (+ b i))) (return-from gt-same 0)))
  1)

(defun gt-refused (what code want)
  "a refusal said: CODE is WANT (a negative fmt-e code)"
  (declare (type s32 code want))
  (host-write-string what)
  (host-write-string ": ")
  (if (= code want)
      (host-write-string "refused, ok")
      (progn (setq *gt-fails* (+ *gt-fails* 1)) (host-write-string "WRONG")))
  (host-newline)
  nil)

(define-entry main "main" ()
  (stage-reset)
  (setq *gt-fails* 0)
  (let* ((src (stage-alloc 70000))
         (dst (stage-alloc 300000))
         (back (stage-alloc 70000)))
    (declare (type u32 src dst back))
    (dotimes (i 70000) (mem-write 8 (+ src i) (mod (+ (* i 7) 3) 256)))
    ;; one stored block of 100 bytes
    (let* ((sl (gt-stream src 100 dst))
           (got (gdeflate-decode dst sl back 100)))
      (declare (type u32 sl) (type s32 got))
      (gt-check "one stored block" got 100 (if (= got 100) (gt-same src back 100) 0)))
    ;; two tiles: 65536 bytes in two stored blocks, then 1000 bytes in one
    (let* ((sl (gt-stream src 66536 dst))
           (got (gdeflate-decode dst sl back 66536)))
      (declare (type u32 sl) (type s32 got))
      (gt-check "two tiles of stored blocks" got 66536 (if (= got 66536) (gt-same src back 66536) 0)))
    ;; a fixed block: literals A and B, a length-4 match at distance 2 (its distance in the block's last round)
    (let* ((sl (gt-fixed-match dst))
           (got (gdeflate-decode dst sl back 6)))
      (declare (type u32 sl) (type s32 got))
      (gt-check "a fixed block with a deferred match" got 6
                (if (and (= got 6)
                         (= (mem-read 8 back) 65) (= (mem-read 8 (+ back 1)) 66)
                         (= (mem-read 8 (+ back 2)) 65) (= (mem-read 8 (+ back 3)) 66)
                         (= (mem-read 8 (+ back 4)) 65) (= (mem-read 8 (+ back 5)) 66))
                    1 0)))
    ;; refusals: a bad magic, a truncated header, a room too small
    (let* ((sl (gt-stream src 100 dst)))
      (declare (type u32 sl))
      (mem-write 8 (+ dst 1) #x00)
      (gt-refused "a bad magic" (gdeflate-decode dst sl back 100) -2)
      (mem-write 8 (+ dst 1) #xFB)
      (gt-refused "a truncated header" (gdeflate-decode dst 7 back 100) -2)
      (gt-refused "a room of 99 for 100 bytes" (gdeflate-decode dst sl back 99) -6))
    (if (= *gt-fails* 0)
        (host-write-string "all ok")
        (progn (host-write-udec *gt-fails*) (host-write-string " WRONG")))
    (host-newline)))
