;;;; jpeg.lisp - JPEG's markers and table segments, as data ([T81] Annex B; JFIF's APP0, [JFIF]).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The interchange format of [T81] B.1-B.2 transcribed (syntax.lisp's vocabulary): the markers (B.1.1.3,
;;;; Table B.1), which of them begin a segment with a length (B.1.1.4), the frame header (B.2.2), the scan
;;;; header (B.2.3), the table and miscellaneous segments (B.2.4: DQT B.2.4.1, DHT B.2.4.2, DRI B.2.4.4) and
;;;; JFIF's APP0 ([JFIF] 1.02, "JPEG File Interchange Format"). Segments are byte-aligned, multi-byte values
;;;; big-endian (B.1.1.1). The framing also says where a scan's entropy-coded data ends (B.1.1.5: FF00h stuffing,
;;;; the RSTm markers inside it); what that data holds (F.1.2 Huffman, F.1.4 arithmetic) is the derived decoder's
;;;; (docs/media.md). The quantisation and Huffman tables are kept as the segments give them, in zig-zag order
;;;; (A.3.6), for a video engine that takes them (src/isa/i915/mfx.lisp).

(in-package :lib)

(defmediaframing jpeg-markers
  :spec "[T81] B.1.1.3, B.1.1.4, Table B.1"
  :kind :markers :prefix #xFF                ; a marker: FFh (any number of fill FFh, B.1.1.2), then its code
  ;; the codes with no segment after them: TEM, RSTm, SOI, EOI (B.1.1.4)
  :standalone (#x01 #xD0 #xD1 #xD2 #xD3 #xD4 #xD5 #xD6 #xD7 #xD8 #xD9)
  ;; the rest begin a segment of a 16-bit length Lx that counts itself
  :length-bytes 2
  :names ((#xC0 "SOF0" "baseline DCT, Huffman") (#xC1 "SOF1" "extended sequential DCT, Huffman")
          (#xC2 "SOF2" "progressive DCT, Huffman") (#xC3 "SOF3" "lossless, Huffman")
          (#xC4 "DHT" "Huffman tables") (#xC5 "SOF5" "differential sequential DCT, Huffman")
          (#xC6 "SOF6" "differential progressive DCT, Huffman") (#xC7 "SOF7" "differential lossless, Huffman")
          (#xC8 "JPG" "reserved for JPEG extensions")
          (#xC9 "SOF9" "extended sequential DCT, arithmetic") (#xCA "SOF10" "progressive DCT, arithmetic")
          (#xCB "SOF11" "lossless, arithmetic") (#xCC "DAC" "arithmetic conditioning")
          (#xCD "SOF13" "differential sequential DCT, arithmetic")
          (#xCE "SOF14" "differential progressive DCT, arithmetic")
          (#xCF "SOF15" "differential lossless, arithmetic")
          (#xD8 "SOI") (#xD9 "EOI") (#xDA "SOS") (#xDB "DQT") (#xDC "DNL") (#xDD "DRI") (#xDE "DHP")
          (#xDF "EXP") (#xE0 "APP0") (#xFE "COM"))
  :dispatch ((#xC0 jpeg-sof) (#xC1 jpeg-sof) (#xC2 jpeg-sof) (#xC3 jpeg-sof) (#xC5 jpeg-sof) (#xC6 jpeg-sof)
             (#xC7 jpeg-sof) (#xC9 jpeg-sof) (#xCA jpeg-sof) (#xCB jpeg-sof) (#xCD jpeg-sof) (#xCE jpeg-sof)
             (#xCF jpeg-sof) (#xC4 jpeg-dht) (#xDB jpeg-dqt) (#xDA jpeg-sos) (#xDD jpeg-dri) (#xE0 jpeg-app0))
  :stop #xDA                                  ; the headers end at the first scan
  ;; inside a scan's entropy-coded data (B.1.1.5): FFh then 00h is the data byte FFh, the RSTm markers separate
  ;; its restart intervals (F.1.2.3), and any other marker ends it
  :stuffing #x00 :in-scan (#xD0 #xD1 #xD2 #xD3 #xD4 #xD5 #xD6 #xD7))

;; the zig-zag sequence (A.3.6, Figure A.6): the place in the 8x8 block, raster order, of a table's or a
;; scan's k-th coefficient
(defmediatable jpeg-zigzag
  :spec "[T81] A.3.6, Figure A.6" :dims (64)
  :values (0 1 8 16 9 2 3 10 17 24 32 25 18 11 4 5 12 19 26 33 40 48 41 34 27 20 13 6 7 14 21 28
           35 42 49 56 57 50 43 36 29 22 15 23 30 37 44 51 58 59 52 45 38 31 39 46 53 60 61 54 47 55 62 63))

;; the frame header: the picture's size and its components' sampling and quantisation tables (B.2.2)
(defmediasyntax jpeg-sof (:spec "[T81] B.2.2, Figure B.3" :root t :layer :bytes)
  (lf (u 16) :min 8)
  (p (u 8) :doc "sample precision: 8 or 12 for DCT, 2-16 lossless")
  (y (u 16) :doc "lines (0: a DNL segment gives them)")
  (x (u 16) :min 1 :doc "samples a line")
  (nf (u 8) :min 1 :max 4)
  (:check (= lf (+ 8 (* 3 nf))))
  (:repeat (i nf :max 4)
    (c (u 8) :doc "component identifier")
    (h (u 4) :min 1 :max 4)
    (v (u 4) :min 1 :max 4)
    (tq (u 8) :max 3)))

;; the scan header: its components' Huffman tables and the spectral selection (B.2.3)
(defmediasyntax jpeg-sos (:spec "[T81] B.2.3, Figure B.4" :root t :layer :bytes)
  (ls (u 16))
  (ns (u 8) :min 1 :max 4)
  (:check (= ls (+ 6 (* 2 ns))))
  (:repeat (j ns :max 4)
    (cs (u 8))
    (td (u 4) :max 3)
    (ta (u 4) :max 3))
  (ss (u 8) :max 63)
  (se (u 8) :max 63)
  (ah (u 4))
  (al (u 4)))

;; quantisation tables, as many as the segment holds (B.2.4.1), one for each of the four destinations at most:
;; table n's precision pq[n] (0: 8-bit elements, 1: 16-bit), its destination tq[n] and its 64 elements q[n][k]
;; in zig-zag order
(defmediasyntax jpeg-dqt (:spec "[T81] B.2.4.1, Figure B.6" :root t :layer :bytes)
  (lq (u 16))
  (:while (> (:bits-left) 0) :index n :max 4 :count tables
    (pq (u 4) :max 1)
    (tq (u 4) :max 3)
    (:repeat (k 64 :max 64)
      (q (u (if pq 16 8)) :min 1))))

;; Huffman tables, as many as the segment holds (B.2.4.2), one for each of the eight destinations (DC and AC,
;; four each) at most: table n's class tc[n] (0 DC, 1 AC), its destination th[n], the counts l[n][i] of its codes
;; of length i + 1, and its values val[n][k] in the order of their codes; codes, the values of the segment
(defmediasyntax jpeg-dht (:spec "[T81] B.2.4.2, Figure B.7" :root t :layer :bytes)
  (lh (u 16))
  (:let codes 0 :keep t)
  (:while (> (:bits-left) 0) :index n :max 8 :count tables
    (tc (u 4) :max 1)
    (th (u 4) :max 3)
    (:let mt 0)
    (:repeat (i 16 :max 16)
      (l (u 8))
      (:set mt (+ mt l)))
    (:check (<= mt 256))
    (:repeat (k mt :max 256)
      (val (u 8)))
    (:set codes (+ codes mt))))

(defmediasyntax jpeg-dri (:spec "[T81] B.2.4.4, Figure B.9" :root t :layer :bytes)
  (lr (u 16) :equal 4)
  (ri (u 16)))

(defmediasyntax jpeg-app0 (:spec "[JFIF] 1.02, the JFIF APP0 marker" :root t :layer :bytes)
  (lp (u 16) :min 2)
  (:when (>= lp 16)
    (identifier (u 32) :doc "4A464946h, \"JFIF\" (then a zero byte)")
    (:when (= identifier #x4A464946)
      (zero (u 8) :equal 0)
      (version (u 16))
      (units (u 8) :max 2)
      (xdensity (u 16))
      (ydensity (u 16))
      (xthumbnail (u 8))
      (ythumbnail (u 8)))))
