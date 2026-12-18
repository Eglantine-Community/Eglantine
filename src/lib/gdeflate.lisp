;;;; gdeflate.lisp - GDeflate tile streams: 32 DEFLATE lanes per 64 KiB tile, decoded guest to guest (package LIB).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Ported from two Apache-2.0 sources, read verbatim:
;;;; - GDeflate, microsoft/DirectStorage at 1a68f632f0c88cb69d393b02343d0f5bddc932a7, folder GDeflate/GDeflate:
;;;;   TileStream.h (the 8-byte header), config.h (kGDeflateId 4, kDefaultTileSize 64 KiB) and GDeflateDecompress.cpp
;;;;   (the tile table and the size of each tile). [GDEFLATE]
;;;; - libdeflate's GDeflate decoder, NVIDIA/libdeflate at 8ba9502fb30d2bf728592d121f0d402e40c8cb05, lib/
;;;;   gdeflate_decompress_template.h (the lanes, the refills, the deferred copies, the stored block) and
;;;;   lib/deflate_constants.h (NUM_STREAMS 32, LOW_WATERMARK_BITS 32, BITS_PER_PACKET 32). [LIBDEFLATE-GDEFLATE]
;;;; Copyright lines kept: Copyright (c) 2020, 2021, 2022 NVIDIA CORPORATION & AFFILIATES. All rights reserved.;
;;;; Copyright (c) Microsoft Corporation. All rights reserved.; Copyright 2016 Eric Biggers (the template's base).
;;;; The comments name the reference's macro where a step follows it (ENSURE_BITS, ADVANCE, POP_BITS, DO_COPY).
;;;;
;;;; The tile header (8 bytes, little-endian): id (4), magic (id ^ 0xFF), numTiles (u16), then a u32 whose low two
;;;; bits are tileSizeIdx and whose next 18 bits are lastTileSize (0: the last tile is full). The table after it holds
;;;; numTiles u32: entry 0 is the last tile's compressed length, entry k >= 1 is the start of tile k (relative to the
;;;; first byte after the table). Tile k runs to the start of tile k+1; the reference reads tileSizeIdx nowhere.
;;;;
;;;; Lanes: each tile is 32 bit streams served in 32-bit packets in the order the reader asks for them. A block's
;;;; header, its dynamic table header and the stored block's LEN sit in lane 0; every other symbol is one turn of the
;;;; lane the turn falls on. A length code's distance comes at that lane's next turn (one rotation later), so a lane
;;;; holds a deferred copy until then. A stored block's bytes are one per turn, round-robin from lane 0.
;;;;
;;;; Differences by design: a tile must decode to exactly its size (64 KiB, the last tile's lastTileSize), where the
;;;; reference writes the room it is given and reports the count; a repeat code past the table's end is refused (the
;;;; reference has slack there); a pop past the packets read is refused as corrupt (the reference reads on); bits past
;;;; the tile's end read as zero (the reference reads the next bytes; a valid stream's popped bits are inside its tile).
;;;; The stored block has no byte alignment and no NLEN, as the reference's reader and writer both have it, although
;;;; the README says the header is byte aligned (*(unverified: the README and the code disagree; the code is followed)*).
;;;; Two references read the tile table differently: Blackwall's io/dstorage_codec.cpp takes every entry as an end
;;;; offset, which the reference above does not (the entry 0 rule). That reading is not followed.
;;;;
;;;; Limits: a decoder that is bit by bit (one pop per code bit), the 288 and 32 symbols of the fixed and dynamic
;;;; tables, a tile of up to 64 KiB, a stream of up to 65535 tiles.

(in-package :lib)

(declaim (type (simple-array u32 (16)) *gd-lcount* *gd-dcount* *gd-pcount* *gd-offs*)
         (type (simple-array u32 (288)) *gd-lsym*)
         (type (simple-array u32 (32)) *gd-dsym*)
         (type (simple-array u32 (19)) *gd-psym*)
         (type (simple-array u8 (320)) *gd-lens*)
         (type (simple-array u8 (19)) *gd-plens*)
         (type (simple-array u64 (32)) *gd-bitbuf*)
         (type (simple-array s32 (32)) *gd-bitsleft*)
         (type (simple-array u32 (32)) *gd-copy-len* *gd-copy-out*)
         (type u32 *gd-idx* *gd-is-copy* *gd-in* *gd-in-end* *gd-out* *gd-cap* *gd-pos*)
         (type s32 *gd-fail*))

;; the decoder state: the lanes (libdeflate's struct gdeflate_state), the Huffman tables of the block, and the tile
(defparameter *gd-lcount* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *gd-lsym* (make-array 288 :element-type 'u32 :initial-element 0))
(defparameter *gd-dcount* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *gd-dsym* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gd-pcount* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *gd-psym* (make-array 19 :element-type 'u32 :initial-element 0))
(defparameter *gd-offs* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *gd-lens* (make-array 320 :element-type 'u8 :initial-element 0))
(defparameter *gd-plens* (make-array 19 :element-type 'u8 :initial-element 0))
(defparameter *gd-bitbuf* (make-array 32 :element-type 'u64 :initial-element 0))
(defparameter *gd-bitsleft* (make-array 32 :element-type 's32 :initial-element 0))
(defparameter *gd-copy-len* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gd-copy-out* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gd-idx* 0)
(defparameter *gd-is-copy* 0)
(defparameter *gd-in* 0)
(defparameter *gd-in-end* 0)
(defparameter *gd-out* 0)
(defparameter *gd-cap* 0)
(defparameter *gd-pos* 0)
(defparameter *gd-fail* 0)

(defun gd-set-fail (code)
  "the first failure of a tile is kept: CODE (a negative fmt-e code)"
  (declare (type s32 code))
  (when (= *gd-fail* 0) (setq *gd-fail* code))
  nil)

(defun gd-byte (ea)
  "the byte at EA, or 0 past the tile's end"
  (declare (type u32 ea))
  (if (< ea *gd-in-end*) (mem-read 8 ea) 0))

(defun gd-packet (ea)
  "the 32-bit packet at EA, little-endian (get_unaligned_le32 of the reference's refill)"
  (declare (type u32 ea))
  (let ((p (logior (gd-byte ea) (ash (gd-byte (+ ea 1)) 8) (ash (gd-byte (+ ea 2)) 16) (ash (gd-byte (+ ea 3)) 24))))
    (declare (type u64 p))
    p))

(defun gd-ensure ()
  "ENSURE_BITS(LOW_WATERMARK_BITS) on the current lane: one packet when it holds fewer than 32 bits"
  (let ((k *gd-idx*))
    (declare (type u32 k))
    (when (< (aref *gd-bitsleft* k) 32)
      (setf (aref *gd-bitbuf* k) (logior (aref *gd-bitbuf* k) (ash (gd-packet *gd-in*) (aref *gd-bitsleft* k))))
      (setq *gd-in* (+ *gd-in* 4))
      (setf (aref *gd-bitsleft* k) (+ (aref *gd-bitsleft* k) 32))))
  nil)

(defun gd-pop (n)
  "POP_BITS(n) on the current lane: the next N bits, LSB first; a pop past the bits held is corrupt"
  (declare (type u32 n))
  (let* ((k *gd-idx*)
         (b (aref *gd-bitbuf* k))
         (v (logand b (- (ash 1 n) 1))))
    (declare (type u32 k) (type u64 b v))
    (setf (aref *gd-bitbuf* k) (ash b (- n)))
    (setf (aref *gd-bitsleft* k) (- (aref *gd-bitsleft* k) n))
    (when (< (aref *gd-bitsleft* k) 0) (gd-set-fail -5))
    v))

(defun gd-advance ()
  "ADVANCE(): refill the current lane if it is low, move to the next lane, and rotate the deferred copy flags"
  (gd-ensure)
  (setq *gd-idx* (mod (+ *gd-idx* 1) 32))
  (setq *gd-is-copy* (logior (ash *gd-is-copy* -1) (ash (logand *gd-is-copy* 1) 31)))
  nil)

(defmacro gd-build (count sym lens base n)
  "a canonical code over N lengths from LENS at BASE (RFC 1951 3.2.2, as puff builds it): the counts per length and
   the symbols in code order; an over-subscribed code is corrupt, an incomplete one is kept"
  `(progn
     (dotimes (l 16) (setf (aref ,count l) 0))
     (dotimes (i ,n)
       (let ((l (aref ,lens (+ ,base i))))
         (setf (aref ,count l) (+ (aref ,count l) 1))))
     (let ((left 1))
       (declare (type s32 left))
       (dotimes (l 15)
         (setq left (- (* left 2) (aref ,count (+ l 1))))
         (when (< left 0) (gd-set-fail -2))))
     (setf (aref ,count 0) 0)
     (setf (aref *gd-offs* 1) 0)
     (dotimes (l 14)
       (setf (aref *gd-offs* (+ l 2)) (+ (aref *gd-offs* (+ l 1)) (aref ,count (+ l 1)))))
     (dotimes (i ,n)
       (let ((l (aref ,lens (+ ,base i))))
         (when (/= l 0)
           (setf (aref ,sym (aref *gd-offs* l)) i)
           (setf (aref *gd-offs* l) (+ (aref *gd-offs* l) 1)))))
     nil))

(defmacro gd-huff (count sym)
  "one symbol of a canonical code, a bit at a time from the current lane (puff's decode): the symbol, or -1"
  `(let ((code 0) (fst 0) (index 0) (res -1))
     (declare (type s32 code fst index res))
     (block huff
       (dotimes (j 15)
         (setq code (logior code (gd-pop 1)))
         (let ((cnt (aref ,count (+ j 1))))
           (declare (type s32 cnt))
           (when (< (- code cnt) fst)
             (setq res (aref ,sym (+ index (- code fst))))
             (return-from huff))
           (setq index (+ index cnt))
           (setq fst (ash (+ fst cnt) 1))
           (setq code (ash code 1)))))
     res))

(defun gd-dynamic ()
  "a dynamic block's header (lane 0: HLIT, HDIST, HCLEN), its code length code (round-robin from lane 0), and the
   literal and distance tables (RFC 1951 3.2.7, GDeflate's 'Dynamic Huffman compressed blocks')"
  (let* ((nlit (+ (gd-pop 5) 257))
         (ndist (+ (gd-pop 5) 1))
         (nprec (+ (gd-pop 4) 4))
         (total (+ nlit ndist)))
    (declare (type u32 nlit ndist nprec total))
    (gd-ensure)
    (dotimes (j 19) (setf (aref *gd-plens* j) 0))
    (dotimes (i nprec)
      (setf (aref *gd-plens* (aref *inf-clen-order* i)) (gd-pop 3))
      (gd-advance))
    (gd-build *gd-pcount* *gd-psym* *gd-plens* 0 19)
    (when (/= *gd-fail* 0) (return-from gd-dynamic nil))
    (setq *gd-idx* 0)
    (let ((i 0))
      (declare (type u32 i))
      (loop
        (when (>= i total) (return))
        (let ((presym (gd-huff *gd-pcount* *gd-psym*)))
          (declare (type s32 presym))
          (when (< presym 0) (gd-set-fail -5) (return))
          (cond ((< presym 16)
                 (setf (aref *gd-lens* i) presym)
                 (setq i (+ i 1))
                 (gd-advance))
                (t
                 (let ((val 0) (rep 0))
                   (declare (type u32 val rep))
                   (cond ((= presym 16)
                          (when (= i 0) (gd-set-fail -2) (return))
                          (setq val (aref *gd-lens* (- i 1)))
                          (setq rep (+ 3 (gd-pop 2))))
                         ((= presym 17)
                          (setq rep (+ 3 (gd-pop 3))))
                         (t
                          (setq rep (+ 11 (gd-pop 7)))))
                   (when (> (+ i rep) total) (gd-set-fail -2) (return))
                   (dotimes (j rep) (setf (aref *gd-lens* (+ i j)) val))
                   (setq i (+ i rep))
                   (gd-advance)))))))
    (when (/= *gd-fail* 0) (return-from gd-dynamic nil))
    (gd-build *gd-lcount* *gd-lsym* *gd-lens* 0 nlit)
    (gd-build *gd-dcount* *gd-dsym* *gd-lens* nlit ndist)
    nil))

(defun gd-static ()
  "the fixed tables of RFC 1951 3.2.6 (the lengths of 288 literal and length codes, 32 distances)"
  (dotimes (i 144) (setf (aref *gd-lens* i) 8))
  (dotimes (i 112) (setf (aref *gd-lens* (+ 144 i)) 9))
  (dotimes (i 24) (setf (aref *gd-lens* (+ 256 i)) 7))
  (dotimes (i 8) (setf (aref *gd-lens* (+ 280 i)) 8))
  (dotimes (i 32) (setf (aref *gd-lens* (+ 288 i)) 5))
  (gd-build *gd-lcount* *gd-lsym* *gd-lens* 0 288)
  (gd-build *gd-dcount* *gd-dsym* *gd-lens* 288 32)
  nil)

(defun gd-stored ()
  "a stored block: LEN (16 bits, lane 0, as the reference reads it), then LEN bytes, one per turn from lane 0"
  (let ((len (gd-pop 16)))
    (declare (type u32 len))
    (when (> len (- *gd-cap* *gd-pos*))
      (gd-set-fail -6)
      (return-from gd-stored nil))
    (dotimes (j len)
      (mem-write 8 (+ *gd-out* *gd-pos*) (gd-pop 8))
      (setq *gd-pos* (+ *gd-pos* 1))
      (gd-advance))
    nil))

(defun gd-copy ()
  "DO_COPY: the distance of the current lane's deferred copy, then its bytes (the source is earlier output of this tile)"
  (let* ((len (aref *gd-copy-len* *gd-idx*))
         (dst (aref *gd-copy-out* *gd-idx*))
         (dsym (gd-huff *gd-dcount* *gd-dsym*)))
    (declare (type u32 len dst) (type s32 dsym))
    (when (or (< dsym 0) (>= dsym 30))
      (gd-set-fail -5)
      (return-from gd-copy nil))
    (let ((offset (+ (aref *inf-dist-base* dsym) (gd-pop (aref *inf-dist-extra* dsym)))))
      (declare (type u32 offset))
      (when (> offset dst)
        (gd-set-fail -5)
        (return-from gd-copy nil))
      (dotimes (j len)
        (mem-write 8 (+ *gd-out* dst j) (mem-read 8 (+ *gd-out* (+ (- dst offset) j)))))
      nil)))

(defun gd-symbols ()
  "the turns of one Huffman block, from lane 0 (RESET) to its end-of-block symbol. Each lane either takes a literal or
   length code, or, when it holds a deferred copy, the copy's distance. The end-of-block code is not advanced past:
   the block's last round (gd-block-done) starts on its lane."
  (setq *gd-idx* 0)
  (loop
    (when (/= *gd-fail* 0) (return))
    (cond ((= (logand *gd-is-copy* 1) 0)
           (let ((sym (gd-huff *gd-lcount* *gd-lsym*)))
             (declare (type s32 sym))
             (cond ((< sym 0) (gd-set-fail -5) (return))
                   ((< sym 256)
                    (when (>= *gd-pos* *gd-cap*) (gd-set-fail -6) (return))
                    (mem-write 8 (+ *gd-out* *gd-pos*) sym)
                    (setq *gd-pos* (+ *gd-pos* 1))
                    (gd-advance))
                   ((= sym 256) (return))
                   ((> sym 285) (gd-set-fail -5) (return))
                   (t
                    (let* ((li (- sym 257))
                           (len (+ (aref *inf-len-base* li) (gd-pop (aref *inf-len-extra* li)))))
                      (declare (type u32 li len))
                      (when (> len (- *gd-cap* *gd-pos*))
                        (gd-set-fail -6)
                        (return))
                      (setf (aref *gd-copy-len* *gd-idx*) len)
                      (setf (aref *gd-copy-out* *gd-idx*) *gd-pos*)
                      (setq *gd-is-copy* (logior *gd-is-copy* 1))
                      (setq *gd-pos* (+ *gd-pos* len))
                      (gd-advance))))))
          (t
           (gd-copy)
           (when (/= *gd-fail* 0) (return))
           (setq *gd-is-copy* (logand *gd-is-copy* (lognot 1)))
           (gd-advance))))
  nil)

(defun gd-block-done ()
  "the block's last round: each lane's pending copy in lane order from the end-of-block lane, then one advance each"
  (dotimes (n 32)
    (when (= (logand *gd-is-copy* 1) 1)
      (gd-copy)
      (when (/= *gd-fail* 0) (return-from gd-block-done nil))
      (setq *gd-is-copy* (logand *gd-is-copy* (lognot 1))))
    (gd-advance))
  nil)

(defun gd-tile (in n out cap)
  "one tile of N bytes at IN, decoded into CAP bytes at OUT -> the bytes written, or a negative fmt-e code.
   The lanes start as the reference's init loop starts them: one packet each, lane 0 current."
  (declare (type u32 in n out cap))
  (setq *gd-in* in *gd-in-end* (+ in n) *gd-out* out *gd-cap* cap *gd-pos* 0 *gd-fail* 0
        *gd-idx* 0 *gd-is-copy* 0)
  (dotimes (k 32)
    (setf (aref *gd-bitbuf* k) 0)
    (setf (aref *gd-bitsleft* k) 0)
    (setf (aref *gd-copy-len* k) 0))
  (dotimes (k 32) (gd-advance))
  (loop
    (setq *gd-idx* 0)
    (let ((final (gd-pop 1))
          (btype (gd-pop 2)))
      (declare (type u32 final btype))
      (gd-ensure)
      (cond ((= btype 0) (gd-stored))
            ((= btype 2) (gd-dynamic) (gd-symbols))
            ((= btype 1) (gd-static) (gd-symbols))
            (t (gd-set-fail -5)))
      (when (/= *gd-fail* 0) (return-from gd-tile *gd-fail*))
      (gd-block-done)
      (when (/= *gd-fail* 0) (return-from gd-tile *gd-fail*))
      (when (= final 1) (return-from gd-tile *gd-pos*)))))

(defun gdeflate-decode (src n dst max)
  "the GDeflate tile stream of N bytes at SRC, decoded into at most MAX bytes at DST -> the bytes written (the tile
   sizes of the header), or a negative fmt-e code: a header that is not GDeflate's, a table or a tile out of the
   stream, a room too small (fmt-e-space), or a tile that does not decode to its size"
  (declare (type u32 src n dst max))
  (when (< n 8) (return-from gdeflate-decode fmt-e-format))
  (let* ((id (mem-read 8 src))
         (magic (mem-read 8 (+ src 1)))
         (tiles (+ (mem-read 8 (+ src 2)) (* 256 (mem-read 8 (+ src 3)))))
         (lastf (logand (ash (le32 (+ src 4)) -2) #x3FFFF))
         (lastsize (if (= lastf 0) 65536 lastf))
         (tbl (+ src 8))
         (data (+ tbl (* 4 tiles)))
         (total (+ (* (- tiles 1) 65536) lastsize)))
    (declare (type u32 id magic tiles lastf lastsize tbl data total))
    (when (or (/= id 4) (/= magic (logxor id #xFF)) (= tiles 0) (> lastf 65536))
      (return-from gdeflate-decode fmt-e-format))
    (when (> data (+ src n)) (return-from gdeflate-decode fmt-e-format))
    (when (> total max) (return-from gdeflate-decode fmt-e-space))
    (let ((avail (- (+ src n) data)))
      (declare (type u32 avail))
      (dotimes (i tiles)
        (let* ((start (if (= i 0) 0 (le32 (+ tbl (* 4 i)))))
               (len 0))
          (declare (type u32 start len))
          (if (< i (- tiles 1))
              (let ((next (le32 (+ tbl (* 4 (+ i 1))))))
                (declare (type u32 next))
                (when (< next start) (return-from gdeflate-decode fmt-e-format))
                (setq len (- next start)))
              (setq len (le32 tbl)))
          (when (> (+ start len) avail) (return-from gdeflate-decode fmt-e-format))
          (let* ((expect (if (< i (- tiles 1)) 65536 lastsize))
                 (got (gd-tile (+ data start) len (+ dst (* i 65536)) expect)))
            (declare (type u32 expect) (type s32 got))
            (when (< got 0) (return-from gdeflate-decode got))
            (when (/= got expect) (return-from gdeflate-decode fmt-e-format)))))
      total)))
