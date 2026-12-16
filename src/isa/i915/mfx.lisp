;;;; mfx.lisp - the MFX engine's H.264 and JPEG commands as mappings from the descriptions' fields (the media back end).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/media.md, "The i915 MFX back end". The video engine's commands are genxml's (gen/cmds.lisp), but for
;;;; the two JPEG commands genxml has wrong on gen 9, which are the PRM's here (DEFMFX-CMD, below); the
;;;; bitstreams' fields are the descriptions' (src/lib/mediafmt/h264.lisp: the SPS, the PPS and the slice header;
;;;; jpeg.lisp: the frame and scan headers, DQT, DHT; parsed by what tools/isagen/mfmt.lisp derives). What is
;;;; between the two is a mapping: which field of the description, or of the decoding process's state, each
;;;; field of a command takes. It is data here; tools/isagen/mfx.lisp makes a C function a mapping (mfxm_<name>)
;;;; that writes the command with every other field at its genxml default. Not loaded in the kit: only the
;;;; generator loads it.
;;;;
;;;;   (defmfx-map NAME "COMMAND" ((ARG "C type") ...) (FIELD EXPR) (FIELD SUBFIELD EXPR) (FIELD (I N [AT]) EXPR) ...)
;;;;
;;;; A FIELD is genxml's name of a top-level field; with SUBFIELD, a field of the struct it holds; with (I N AT),
;;;; a field of a group, its elements 0 to N - 1 (N at most the group's count), element AT (default I, an index
;;;; past the group's elements writes nothing) set to EXPR for each I. EXPR: an integer; a string, a value the
;;;; field names (genxml's <value>); ARG.FIELD, a member of an argument (dashes for C's underscores:
;;;; sps.pic-width-in-mbs-minus1); I; (aref ARG.FIELD EXPR), an element of an array member; (:table NAME EXPR), an
;;;; element of a description's table (mfmt.h's mfmt_tab_<name>); (+ - * floor mod logand logior ash = /= < <= >
;;;; >= and or not if). The H.264 arguments: SPS, PPS and SH are the derived parser's structures (struct mfmt_h264_sps,
;;;; mfmt_h264_pps, mfmt_h264_slice_header); PIC and SL the decoding process's values that are no single field of
;;;; the stream (struct mfxd_pic, mfxd_slice in tools/ctil/resolute/media/medmfx.c): sizes in macroblocks, the
;;;; surface's layout, where a slice's data is and where its next slice starts. Which field means what:
;;;; genxml's names ([MESAINTEL] gen90.xml); the long-format choices follow Intel's VA-API driver ([IVAAPI]
;;;; gen8_mfd.c, gen9_mfd.c) and Mesa's anv ([MESAANV] genX_cmd_video.c, the gen 12 form of the same commands);
;;;; media_mfx holds each to libavcodec's decode, bit for bit. The JPEG arguments are the derived parser's
;;;; (struct mfmt_jpeg_sos) and the back end's values for a picture, a table and a scan (struct mfxd_jpeg,
;;;; mfxd_jpeg_qm, mfxd_jpeg_huff, mfxd_scan in medmfx.c); the commands' meaning is the PRM's ([KBLPRM2A] the
;;;; commands, [KBLPRM8] "JPEG Decoder Commands" and "JPEG Bitstream Formats"), media_mfx_jpeg holds the decode to
;;;; libavcodec's.

(in-package :isa.i915)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *mfx-maps* nil "((name command args sets) ...), in the order defined"))

(defmacro defmfx-map (name command args &rest sets)
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (setq *mfx-maps* (append (remove ',name *mfx-maps* :key #'first) (list (list ',name ,command ',args ',sets))))
     ',name))

;; a command as the PRM lays it out on the generations its :gens lists, where genxml's form is wrong there: the
;; same form as genxml.lisp's DEFI915-CMD, and genxml's forms of the command lose those generations
(defmacro defmfx-cmd (name &rest args)
  (multiple-value-bind (plist items) (i915-split-options args)
    `(eval-when (:compile-toplevel :load-toplevel :execute)
       (setq *i915-cmds*
             (mapcar (lambda (f)
                       (if (string= (first f) ,name)
                           (let ((p (copy-list (second f))))
                             (setf (getf p :gens) (set-difference (getf p :gens) ',(getf plist :gens)))
                             (list* (first f) p (cddr f)))
                           f))
                     *i915-cmds*))
       (push '(,name (:source "the PRM's, src/isa/i915/mfx.lisp" ,@plist) ,@items) *i915-cmds*)
       ,name)))

;; the pipe for an H.264 decode: VLD in the long format (the slice header's fields given here, not parsed by the
;; engine), the loop filter's output or the picture before it (PIC.ILDB: a slice of the picture filters)
(defmfx-map avc-pipe "MFX_PIPE_MODE_SELECT" ((pic "const struct mfxd_pic *"))
  ("Standard Select" "AVC")
  ("Codec Select" "Decode")
  ("Pre Deblocking Output Enable" (not pic.ildb))
  ("Post Deblocking Output Enable" pic.ildb)
  ("Decoder Mode Select" "VLD Mode")
  ("Decoder Short Format Mode" "Long Format Driver Interface"))

;; the decoded picture: NV12 (4:2:0, Cb and Cr interleaved), tiled Y-major, the chroma's rows after the luma's
(defmfx-map avc-surface "MFX_SURFACE_STATE" ((pic "const struct mfxd_pic *"))
  ("Surface ID" "Reference Picture")
  ("Width" (- (* pic.width-mbs 16) 1))
  ("Height" (- (* pic.height-mbs 16) 1))
  ("Tile Walk" "YMAJOR")
  ("Tiled Surface" 1)
  ("Surface Pitch" (- pic.pitch 1))
  ("Interleave Chroma" 1)
  ("Surface Format" "PLANAR_420_8")
  ("Y Offset for U(Cb)" pic.cb-rows)
  ("Y Offset for V(Cr)" pic.cb-rows))

;; the picture's state from the SPS and PPS ([H264] 7.4.2.1.1, 7.4.2.2); frames only (frame_mbs_only_flag: the
;; back end refuses field pictures and MBAFF)
(defmfx-map avc-img "MFX_AVC_IMG_STATE"
    ((sps "const struct mfmt_h264_sps *") (pps "const struct mfmt_h264_pps *") (sh "const struct mfmt_h264_slice_header *")
     (pic "const struct mfxd_pic *"))
  ("Frame Size" (* pic.width-mbs pic.height-mbs))
  ("Frame Width" (- pic.width-mbs 1))
  ("Frame Height" (- pic.height-mbs 1))
  ("Image Structure" "Frame Picture")
  ("Weighted BiPrediction IDC" pps.weighted-bipred-idc)
  ("Weighted Prediction Enable" pps.weighted-pred-flag)
  ("First Chroma QP Offset" pps.chroma-qp-index-offset)
  ("Second Chroma QP Offset" (if pps.extension-present pps.second-chroma-qp-index-offset pps.chroma-qp-index-offset))
  ("Field Picture" 0)
  ("MBAFF Mode" 0)
  ("Frame MB Only" sps.frame-mbs-only-flag)
  ("8x8 IDCT Transform Mode" pps.transform-8x8-mode-flag)
  ("Direct 8x8 Inference" sps.direct-8x8-inference-flag)
  ("Constrained Intra Prediction" pps.constrained-intra-pred-flag)
  ("Non-Reference Picture" (= pic.nal-ref-idc 0))
  ("Entropy Coding Sync Enable" pps.entropy-coding-mode-flag)       ; genxml's name for entropy_coding_mode_flag
  ("Chroma Format IDC" sps.chroma-format-idc)
  ("Number of Active Reference Pictures from L0" (+ pps.num-ref-idx-l0-default-active-minus1 1))
  ("Number of Active Reference Pictures from L1" (+ pps.num-ref-idx-l1-default-active-minus1 1))
  ("Number of Reference Frames" pic.refs)
  ("Initial QP Value" pps.pic-init-qp-minus26)
  ("Pic Order Present" pps.bottom-field-pic-order-in-frame-present-flag)
  ("Delta Pic Order Always Zero" sps.delta-pic-order-always-zero-flag)
  ("Pic Order Count Type" sps.pic-order-cnt-type)
  ("Deblocking Filter Control Present" pps.deblocking-filter-control-present-flag)
  ("Redundant Pic Count Present" pps.redundant-pic-cnt-present-flag)
  ("Log2 Max Frame Number" sps.log2-max-frame-num-minus4)
  ("Log2 Max Pic Order Count LSB" sps.log2-max-pic-order-cnt-lsb-minus4)
  ("Current Picture Frame Number" sh.frame-num))

;; a slice's state from its header ([H264] 7.4.3); SL gives the active list sizes (0 where the slice type has
;; no list) and where the next slice starts (the picture's end after the last)
(defmfx-map avc-slice "MFX_AVC_SLICE_STATE"
    ((pps "const struct mfmt_h264_pps *") (sh "const struct mfmt_h264_slice_header *") (pic "const struct mfxd_pic *")
     (sl "const struct mfxd_slice *"))
  ("Slice Type" sh.kind)                                            ; 0 P, 1 B, 2 I: genxml's values are [H264]'s
  ("Log2 Weight Denominator Luma" sh.pwt-luma-log2-weight-denom)
  ("Log2 Weight Denominator Chroma" sh.pwt-chroma-log2-weight-denom)
  ("Number of Reference Pictures in Inter-prediction List 0" sl.l0)
  ("Number of Reference Pictures in Inter-prediction List 1" sl.l1)
  ("Slice Alpha C0 Offset Div2" sh.slice-alpha-c0-offset-div2)
  ("Slice Beta Offset Div2" sh.slice-beta-offset-div2)
  ("Slice Quantization Parameter" (+ 26 pps.pic-init-qp-minus26 sh.slice-qp-delta))
  ("CABAC Init IDC" sh.cabac-init-idc)
  ("Disable Deblocking Filter Indicator" sh.disable-deblocking-filter-idc)
  ("Direct Prediction Type" sh.direct-spatial-mv-pred-flag)
  ("Slice Start MB Number" sh.first-mb-in-slice)
  ("Slice Horizontal Position" (mod sh.first-mb-in-slice pic.width-mbs))
  ("Slice Vertical Position" (floor sh.first-mb-in-slice pic.width-mbs))
  ("Next Slice Horizontal Position" (mod sl.next-mb pic.width-mbs))
  ("Next Slice Vertical Position" (floor sl.next-mb pic.width-mbs))
  ("Last Slice Group" sl.last))

;; a slice's data: its NAL unit from its header byte, where the first macroblock's bits start (after the
;; header, the emulation prevention bytes in it counted, CABAC's alignment; SL.FIRST-BIT)
(defmfx-map avc-bsd "MFD_AVC_BSD_OBJECT" ((sl "const struct mfxd_slice *"))
  ("Indirect BSD Data Length" sl.bytes)
  ("Indirect BSD Data Start Address" sl.offset)
  ("Inline Data" "First MB Bit Offset" (logand sl.first-bit 7))
  ("Inline Data" "Last Slice" sl.last)
  ("Inline Data" "Fix Prev MB Skipped" 1)
  ;; a damaged macroblock concealed as Mesa's anv does it ([MESAANV] genX_cmd_video.c): no effect on a whole
  ;; stream
  ("Inline Data" "Intra Prediction Error Control" 1)
  ("Inline Data" "Intra 8x8/4x4 Prediction Error Concealment Control" 1)
  ("Inline Data" "I Slice Concealment Mode" "Intra Concealment")
  ("Inline Data" "First MB Byte Offset of Slice Data or Slice Header" (ash sl.first-bit -3)))

;;; ---- JPEG: baseline and extended sequential DCT, Huffman, 8-bit samples ([T81] Annex F; jpeg.lisp's headers)

;; Genxml's gen 9 MFX_JPEG_HUFF_TABLE_STATE ([MESAINTEL] gen9.xml) is 831 dwords long, its AC_BITS 16 bits apart in
;; groups of 8: it copied the PRM's header (DWord Length 033Dh), whose own table ends at dword 52. The PRM's table
;; ([KBLPRM2A] pp. 812-813): dword 1 the table's id (1 bit: 0 Y; 1, the other, Cb's and Cr's: [IVAAPI]
;; MFX_HUFFTABLE_ID_UV), dwords 2-4 the DC table's counts of codes of lengths 1-12 (a byte each), 5-7 its values
;; (12), 8-11 the AC table's counts of lengths 1-16, 12-51 its values (160) and dword 52's low half the last 2:
;; 53 dwords, as [IVAAPI] gen8_mfd_jpeg_huff_table_state writes them.
(defmfx-cmd "MFX_JPEG_HUFF_TABLE_STATE" :length 53 :bias 2 :engine "video" :gens (90)
  ("DWord Length" 0 11 "uint" :default 51)
  ("SubOpcode B" 16 20 "uint" :default 2)
  ("SubOpcode A" 21 23 "uint" :default 0)
  ("Media Command Opcode" 24 26 "uint" :default 7)
  ("Pipeline" 27 28 "uint" :default 2)
  ("Command Type" 29 31 "uint" :default 3)
  ("Huffman Table ID" 32 32 "uint" :values (("Y" 0) ("UV" 1)))
  (:group 64 12 8
    ("DC_BITS" 0 7 "uint"))
  (:group 160 12 8
    ("DC_HUFFVAL" 0 7 "uint"))
  (:group 256 16 8
    ("AC_BITS" 0 7 "uint"))
  (:group 384 160 8
    ("AC_HUFFVAL" 0 7 "uint"))
  (:group 1664 2 8
    ("AC_HUFFVAL2" 0 7 "uint")))

;; Genxml's gen 9 MFX_JPEG_PIC_STATE lays the encoder's fields over the decoder's at the same bits and names no
;; value of the decoder's. The decoder's fields ([KBLPRM2A] pp. 814-820, "Exists If: //Decoder Only"), with their
;; values.
(defmfx-cmd "MFX_JPEG_PIC_STATE" :length 3 :bias 2 :engine "video" :gens (90)
  ("DWord Length" 0 11 "uint" :default 1)
  ("SubOpcode B" 16 20 "uint" :default 0)
  ("SubOpcode A" 21 23 "uint" :default 0)
  ("Media Command Opcode" 24 26 "uint" :default 7)
  ("Pipeline" 27 28 "uint" :default 2)
  ("Command Type" 29 31 "uint" :default 3)
  ("Input Format YUV" 32 34 "uint" :values (("YUV400" 0) ("YUV420" 1) ("YUV422H_2Y" 2) ("YUV444" 3) ("YUV411" 4)
                                             ("YUV422V_2Y" 5) ("YUV422H_4Y" 6) ("YUV422V_4Y" 7)))
  ("Rotation" 36 37 "uint" :values (("no rotation" 0) ("clockwise 90" 1) ("counter-clockwise 90" 2) ("180" 3)))
  ("Output Format YUV" 40 43 "uint" :values (("planar" 0) ("NV12" 1) ("UYVY" 2) ("YUY2" 3)))
  ("Average Down Sampling" 48 48 "uint")
  ("Vertical Down-Sampling Enable" 49 49 "bool")
  ("Horizontal Down-Sampling Enable" 50 50 "bool")
  ("Vertical Up-Sampling Enable" 52 52 "bool")
  ("Frame Width In Blocks Minus 1" 64 76 "uint")
  ("Frame Height In Blocks Minus 1" 80 92 "uint")
  ("Output Pixel Normalize" 93 93 "uint"))

;; The MCU structures of a frame of three components the engine decodes ([KBLPRM8] p. 103, the chroma types'
;; table): Input Format YUV's value, then H1 H2 H3 and V1 V2 V3, the frame header's sampling factors of its
;; components in order. A frame of one component is YUV400 whatever its factors (its scans are non-interleaved:
;; an MCU is one block, [T81] A.2.2); any other frame is refused.
(defparameter *mfx-jpeg-mcus*
  '(("YUV420" 2 1 1 2 1 1) ("YUV422H_2Y" 2 1 1 1 1 1) ("YUV444" 1 1 1 1 1 1) ("YUV411" 4 1 1 1 1 1)
    ("YUV422V_2Y" 1 1 1 2 1 1) ("YUV422H_4Y" 2 1 1 2 2 2) ("YUV422V_4Y" 2 2 2 2 1 1)))

;; the pipe for a JPEG decode: VLD, the only mode for JPEG ([KBLPRM8] p. 9), the picture as decoded (the
;; pre-deblocking output: JPEG has no loop filter; [IVAAPI] gen8_mfd_jpeg_decode_init)
(defmfx-map jpeg-pipe "MFX_PIPE_MODE_SELECT" ()
  ("Standard Select" "JPEG")
  ("Codec Select" "Decode")
  ("Pre Deblocking Output Enable" 1)
  ("Decoder Mode Select" "VLD Mode")
  ("Decoder Short Format Mode" "Long Format Driver Interface"))

;; the decoded picture as IMC3 ([KBLPRM2A] MFX_SURFACE_STATE, p. 876: "For JPEG decoder, only IMC1 and IMC3 are
;; supported"): Y, Cb, Cr, each a plane of the surface's pitch from a row of its own, tiled Y-major, the
;; interleave off; grey a plane of Y8 (pp. 879-880: the format "the same format as JPEG_PIC_STATE"); its size
;; whole MCUs (p. 878: "JPEG - multiple of integral MCU")
(defmfx-map jpeg-surface "MFX_SURFACE_STATE" ((pic "const struct mfxd_jpeg *"))
  ("Surface ID" "Reference Picture")
  ("Width" (- (* pic.wblocks 8) 1))
  ("Height" (- (* pic.hblocks 8) 1))
  ("Tile Walk" "YMAJOR")
  ("Tiled Surface" 1)
  ("Surface Pitch" (- pic.pitch 1))
  ("Interleave Chroma" 0)
  ("Surface Format" (if (= pic.mcu 0) "Y8_UNORM" "PLANAR_420_8"))
  ("Y Offset for U(Cb)" pic.cb-rows)
  ("Y Offset for V(Cr)" pic.cr-rows))

;; the picture: its MCU structure (PIC.MCU, from *MFX-JPEG-MCUS*), written as planes as decoded (no rotation,
;; no up- or down-sampling, no range change), its size in blocks (PIC.WBLOCKS and HBLOCKS, pp. 819-820's rule)
(defmfx-map jpeg-pic "MFX_JPEG_PIC_STATE" ((pic "const struct mfxd_jpeg *"))
  ("Input Format YUV" pic.mcu)
  ("Rotation" "no rotation")
  ("Output Format YUV" "planar")
  ("Frame Width In Blocks Minus 1" (- pic.wblocks 1))
  ("Frame Height In Blocks Minus 1" (- pic.hblocks 1)))

;; a component's quantisation table: the DQT's elements, given in zig-zag order (jpeg.lisp's q), taken by the
;; engine as "an 8x8 matrix in raster order" of bytes ([KBLPRM2A] MFX_QM_STATE, p. 871; the PRM lists the JPEG
;; kinds for the encoder, [IVAAPI] gen8_mfd_jpeg_qm_state loads them for the decoder); QM.KIND the component (0
;; Y, 1 Cb, 2 Cr)
(defmfx-map jpeg-qm "MFX_QM_STATE" ((qm "const struct mfxd_jpeg_qm *"))
  ("JPEG" qm.kind)
  ("Forward Quantizer Matrix" (k 64 (:table jpeg-zigzag k)) (aref qm.q k)))

;; a Huffman table of the engine's two: the DHT's DC table's counts of codes of lengths 1-12 and its values,
;; the AC table's counts of lengths 1-16 and its values, in the stream's order ([KBLPRM2A] pp. 812-813)
(defmfx-map jpeg-huff "MFX_JPEG_HUFF_TABLE_STATE" ((ht "const struct mfxd_jpeg_huff *"))
  ("Huffman Table ID" ht.id)
  ("DC_BITS" (i 12) (aref ht.dc-l i))
  ("DC_HUFFVAL" (i 12) (aref ht.dc-val i))
  ("AC_BITS" (i 16) (aref ht.ac-l i))
  ("AC_HUFFVAL" (i 160) (aref ht.ac-val i))
  ("AC_HUFFVAL2" (i 2) (aref ht.ac-val (+ i 160))))

;; a scan ([KBLPRM2A] MFD_JPEG_BSD_OBJECT, pp. 703-705; genxml's layout is the PRM's): its entropy-coded data
;; in the staging, from the byte after its header to the marker that ends it ([KBLPRM8] "JPEG Bitstream
;; Formats": "starts right at the very first MCU data of each Scan"), from the picture's first MCU, its MCUs, its
;; components (SC.COMPONENTS: bit 0 the frame's first, Y; 1 Cb; 2 Cr), interleaved when more than one, the
;; restart interval in MCUs (DRI's Ri, 0 for none)
(defmfx-map jpeg-bsd "MFD_JPEG_BSD_OBJECT" ((sos "const struct mfmt_jpeg_sos *") (sc "const struct mfxd_scan *"))
  ("Indirect Data Length" sc.bytes)
  ("Indirect Data Start Address" sc.offset)
  ("Scan Vertical Position" 0)
  ("Scan Horizontal Position" 0)
  ("MCU Count" sc.mcus)
  ("Scan Components" sc.components)
  ("Interleaved" (> sos.ns 1))
  ("Restart Interval" sc.restart))
