;;;; mxdx12.lisp - Maxwell (Switch) -> DXIL + Direct3D 12 lowering: shaders, CBVs, draws, clears, textures.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Translates SM53 shaders to DXIL (isel:define-dxil-translator mxdxil) and
;;;; lowers Maxwell 3D draws, clears, render targets, textures, samplers, and
;;;; constant/vertex/index inputs onto src/present/dx12*.lisp. Thin Switch
;;;; machine hooks (mx-event, mx-show, mx-wrote, mx-flush-targets) live in
;;;; src/sys/nx/gpudx12.lisp.

(defpackage :mxdx12
  (:use :cl :core :lib :dev.gpu.nvgpu :isa.nvsass)
  (:import-from :isel
    #:+mxgfx-va-limit+ #:mxgfx-valid-va-p #:mxgfx-clamp-span
    #:mxgfx-texfmt-num-kind #:mxgfx-attr-types #:mxgfx-bound-rt-types
    #:mxgfx-read8 #:mxgfx-read16 #:mxgfx-read32 #:mxgfx-read64
    #:mxgfx-bytes-hash #:mxgfx-program-hash #:mxgfx-target-span #:mxgfx-sph-prepare
    #:mxgfx-tex-shape #:mxgfx-tex-comps #:mxgfx-stencil-offset
    #:mxgfx-stencil-component #:mxgfx-reads-stencil-p #:mxgfx-ds-repack-p #:mxgfx-ds-repack-bits
    #:mxgfx-depth-bpp #:mxgfx-depth-wb-info #:mxgfx-wb-depth-texel #:mxgfx-wb-stencil-texel
    #:mxgfx-depth-swizzle-component #:mxgfx-map-swizzle
    #:mxgfx-guest-put #:mxgfx-put-bl-slice #:mxgfx-put-linear-slice #:mxgfx-bswap-copy
    #:mxgfx-tex-level-geom #:mxgfx-tex-level-bytes #:mxgfx-tex-layer-bytes
    #:mxgfx-tex-src-va #:mxgfx-unit-handle #:mxgfx-stage-unit-range #:mxgfx-prog-key
    #:mxgfx-part-words #:mxgfx-pack-unit-word #:mxgfx-tex-dim-kind #:mxgfx-tex-view-type
    #:mxgfx-tex-cache-key #:mxgfx-put-stencil-slice #:mxgfx-wb-color-texel #:mxgfx-do-wb-pixels
    #:mxgfx-surface-row-bytes #:mxgfx-tex-layers #:mxgfx-unit-dim-ok-p
    #:mxgfx-tsc-sampler-key #:mxgfx-with-clamped-sampler
    #:gpu-gfx-normalize-viewports #:gpu-tex-levels #:gpu-bl-level-bh #:gpu-bl-level-bd)
  (:import-from :dev.gpu.nvgpu
    #:*mx-gfx* #:*mx-tsc* #:mx-derive-texture #:mx-pack-stage-tex-key #:mx-say-once
    #:mx-tex-block-rows #:mx-tex-row-bytes)
  (:export
    #:mx-dx12-clear #:mx-dx12-draw #:mx-dx12-target-at
    #:mx-dx12-wrote #:mx-dx12-before-read #:mx-dx12-flush-targets
    #:*mx-dx12-last-image* #:*mx-dx12-root-sig*
    #:*mx-dx12-unshaded* #:*mx-dx12-drawn* #:*mx-dx12-why* #:*mx-dx12-mask*
    #:*mx-dx12-tex-refused* #:*mx-dx12-tex-made*))

(in-package :mxdx12)

;;; ---- the build's DXIL translator (MXDXIL) of its SASS model ----------------------------------------------------
;;; SM53's (the Switch) with its bindless handle tracker; or SM86's (the Switch 2, whose nvsass pair is this file too:
;;; src/isel/files.cmake) from the declaration it shares with SPIR-V (sm86spv.lisp, DEFINE-SM86-TRANSLATOR)

(defmacro isel::mx-dx12-sm53 (sm53 &optional sm86)
  "SM53 in a build of the SASS model SM53, else SM86"
  (if (gethash 'isa.nvsass::sm53 core::*isas*) sm53 sm86))

;; UNVERIFIED on RTX 4090: iscadd-r, iscadd-c, and iscadd32i bindless handle tracking
;; untested live (iscadd-i bindless PS handle verified in present_mxdx12_gpu).
(isel::mx-dx12-sm53
 (isel:define-handle-tracker mx-dx12-track-handle
   :isa isa.nvsass::sm53 :decode isa.nvsass::sm53-decode
   :guard isa.nvsass::sm53-guard :skip isa.nvsass::sm53-sched-p
   :arrays ((isa.nvsass::*sm53-cb* 16384))))

(in-package :isel)

(mx-dx12-sm53
 (define-dxil-translator mxdxil :isa isa.nvsass::sm53
  :hosts (:dxil-float-flush-any :dxil-float-any)
  :decode isa.nvsass::sm53-decode
  :guard isa.nvsass::sm53-guard
  :skip isa.nvsass::sm53-sched-p
  :combine isa.nvsass::*sm53-modifier-sets*
  :io (:in isa.nvsass::ain :out isa.nvsass::aout :handles isa.nvsass::th)
  :track-handle mxdx12::mx-dx12-track-handle
  :arrays ((isa.nvsass::*sm53-cb* :bank-words 16384 :banks 15))
  :names (isa.nvsass::exit isa.nvsass::nop isa.nvsass::depbar
          isa.nvsass::mov-r isa.nvsass::mov-c isa.nvsass::mov-i isa.nvsass::mov32i
          isa.nvsass::iadd-r isa.nvsass::iadd-c isa.nvsass::iadd-i isa.nvsass::iadd32i
          isa.nvsass::iadd3-r isa.nvsass::iadd3-c isa.nvsass::iadd3-i
          isa.nvsass::iscadd-r isa.nvsass::iscadd-c isa.nvsass::iscadd-i isa.nvsass::iscadd32i
          isa.nvsass::lop-r isa.nvsass::lop-c isa.nvsass::lop-i isa.nvsass::lop32i
          isa.nvsass::lop3-r isa.nvsass::lop3-c isa.nvsass::lop3-i
          isa.nvsass::sel-r isa.nvsass::sel-c isa.nvsass::sel-i
          isa.nvsass::iset-r isa.nvsass::iset-c isa.nvsass::iset-i
          isa.nvsass::isetp-r isa.nvsass::isetp-c isa.nvsass::isetp-i
          isa.nvsass::imnmx-r isa.nvsass::imnmx-c isa.nvsass::imnmx-i
          isa.nvsass::shl-r isa.nvsass::shl-c isa.nvsass::shl-i
          isa.nvsass::shr-r isa.nvsass::shr-c isa.nvsass::shr-i
          isa.nvsass::shf-li isa.nvsass::shf-rr isa.nvsass::shf-ri
          isa.nvsass::popc-r isa.nvsass::popc-c isa.nvsass::popc-i
          isa.nvsass::flo-r isa.nvsass::flo-c isa.nvsass::flo-i
          isa.nvsass::bfe-i isa.nvsass::bfi-i isa.nvsass::prmt-i
          isa.nvsass::imul-r isa.nvsass::imul-c isa.nvsass::imul-i isa.nvsass::imul32i
          isa.nvsass::imad-r isa.nvsass::imad-rc isa.nvsass::imad-cr isa.nvsass::imad-i isa.nvsass::imad32i
          isa.nvsass::xmad-r isa.nvsass::xmad-rc isa.nvsass::xmad-cr isa.nvsass::xmad-i
          isa.nvsass::lea-lr isa.nvsass::lea-lc isa.nvsass::lea-li isa.nvsass::lea-hr isa.nvsass::lea-hc
          isa.nvsass::icmp-r isa.nvsass::icmp-rc isa.nvsass::icmp-cr isa.nvsass::icmp-i
          isa.nvsass::i2i-r isa.nvsass::i2i-c isa.nvsass::i2i-i
          isa.nvsass::i2f-r isa.nvsass::i2f-c isa.nvsass::i2f-i
          isa.nvsass::pset isa.nvsass::psetp isa.nvsass::cset isa.nvsass::csetp
          ;; UNVERIFIED on RTX 4090: p2r-r, p2r-c, and r2p-c verified in isel_sm53dxil_xl (dxc/dxil.dll)
          ;; only; r2p-r and p2r-i verified live on RTX 4090 in present_mxdx12_gpu.
          isa.nvsass::p2r-r isa.nvsass::p2r-c isa.nvsass::p2r-i
          isa.nvsass::r2p-r isa.nvsass::r2p-c isa.nvsass::r2p-i
          isa.nvsass::bra isa.nvsass::brx isa.nvsass::jmp isa.nvsass::jmx
          isa.nvsass::ssy isa.nvsass::sync isa.nvsass::pbk isa.nvsass::brk
          isa.nvsass::cal isa.nvsass::jcal isa.nvsass::pret isa.nvsass::ret
          isa.nvsass::pcnt isa.nvsass::pexit isa.nvsass::cont isa.nvsass::kil
          isa.nvsass::bar isa.nvsass::membar isa.nvsass::cctl isa.nvsass::cctll isa.nvsass::bpt
          isa.nvsass::fadd-r isa.nvsass::fadd-c isa.nvsass::fadd-i isa.nvsass::fadd32i
          isa.nvsass::fmul-r isa.nvsass::fmul-c isa.nvsass::fmul-i isa.nvsass::fmul32i
          isa.nvsass::ffma-r isa.nvsass::ffma-rc isa.nvsass::ffma-cr isa.nvsass::ffma-i isa.nvsass::ffma32i
          isa.nvsass::fmnmx-r isa.nvsass::fmnmx-c isa.nvsass::fmnmx-i
          isa.nvsass::fset-r isa.nvsass::fset-c isa.nvsass::fset-i
          isa.nvsass::fsetp-r isa.nvsass::fsetp-c isa.nvsass::fsetp-i
          isa.nvsass::fcmp-r isa.nvsass::fcmp-rc isa.nvsass::fcmp-cr isa.nvsass::fcmp-i
          isa.nvsass::fchk-r isa.nvsass::fchk-c isa.nvsass::fchk-i
          isa.nvsass::rro-r isa.nvsass::rro-c isa.nvsass::rro-i isa.nvsass::mufu
          isa.nvsass::f2f-r isa.nvsass::f2f-c isa.nvsass::f2f-i isa.nvsass::f2i-r isa.nvsass::f2i-c isa.nvsass::f2i-i
          isa.nvsass::ldc isa.nvsass::al2p isa.nvsass::ald isa.nvsass::ast isa.nvsass::ipa isa.nvsass::isberd
          isa.nvsass::texs isa.nvsass::tlds isa.nvsass::tld4s
          isa.nvsass::tex isa.nvsass::tld isa.nvsass::tld4 isa.nvsass::txq
          isa.nvsass::tex-b isa.nvsass::tld-b isa.nvsass::tld4-b isa.nvsass::txq-b))
 (define-sm86-translator mxdxil :ir :dxil))

(in-package :mxdx12)

;;; ---- diagnostics, translator state, and root signature lifecycle --------------------------------------------

(defmacro +mx-dx12-cb-banks+ () 15)
(defmacro +mx-dx12-writeback-size+ () (* 16 1024 1024))
(defmacro +mx-dx12-tile-px+ () 512)
(defmacro mx-dx12-valid-va-p (addr) `(/= (mxgfx-valid-va-p ,addr) 0))

(declaim (type (unsigned-byte 64) *mx-dx12-root-sig* *mx-dx12-saved-root-sig*
               *mx-dx12-unshaded* *mx-dx12-drawn* *mx-dx12-sync-gen*
               *mx-dx12-tex-refused* *mx-dx12-tex-made*)
         (type (simple-array (unsigned-byte 64) (10)) *mx-dx12-why*)
         (type (simple-array (unsigned-byte 64) (2)) *mx-dx12-mask*)
         (type (simple-array (unsigned-byte 32) (2)) *mx-dx12-entry*)
         (type (unsigned-byte 32) *mx-dx12-last-image*)
         (type gfx *mx-dx12-gfx*))

(defparameter *mx-dx12-root-sig* 0)
(defparameter *mx-dx12-saved-root-sig* 0)
(defparameter *mx-dx12-unshaded* 0)
(defparameter *mx-dx12-drawn* 0)
(defparameter *mx-dx12-sync-gen* 1)
(defparameter *mx-dx12-last-image* 0)
(defparameter *mx-dx12-tex-refused* 0)
(defparameter *mx-dx12-tex-made* 0)
;; 0=missing stage, 1=header/SPH, 2=translator/bank-range/target-format, 3=dx12pso/pass, 4=vertex/index,
;; 5=cbv/upload, 6=target, 7=texture, 8=integer-texture
(defparameter *mx-dx12-why* (make-array 10 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mx-dx12-mask* (make-array 2 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mx-dx12-entry* (make-array 2 :element-type '(unsigned-byte 32) :initial-element 0))

(defvar *mx-dx12-xl* (isel::make-mxdxil-xl))
(defvar *mx-dx12-sph-a* (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-sph-b* (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-sph* (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-gfx* (make-gfx))

(defun mx-dx12-unshaded (why)
  "record a refused DX12 draw by reason WHY"
  (declare (type (unsigned-byte 8) why))
  (setq *mx-dx12-unshaded* (+ *mx-dx12-unshaded* 1))
  (when (< why 10)
    (setf (aref *mx-dx12-why* why) (+ (aref *mx-dx12-why* why) 1)))
  (when (mx-say-once 46)
    (say 0 "maxwell dx12: a draw was refused (reason " (dec why) ")"))
  nil)

(defun present::present-gpu-open (p)
  "install the 15-bank VS/PS CBV + 20-unit SRV/Sampler root signature on DX12 presenter P"
  (declare (type present:present p))
  (present:texcache-reset)
  (setq *mx-dx12-sync-gen* 1 *mx-dx12-last-image* 0)
  (multiple-value-bind (rs saved) (present:present-dx12-build-gfx-root-sig p (+mx-dx12-cb-banks+) 20)
    (declare (type (unsigned-byte 64) rs saved))
    (setq *mx-dx12-root-sig* rs *mx-dx12-saved-root-sig* saved))
  nil)

(defun present::present-gpu-close (p)
  "release DX12 shader/texture/target/unit caches and custom root signature on P"
  (declare (type present:present p))
  (present:present-dx12-gpu-teardown p *mx-dx12-root-sig* *mx-dx12-saved-root-sig*)
  (setq *mx-dx12-sync-gen* 1 *mx-dx12-last-image* 0 *mx-dx12-root-sig* 0 *mx-dx12-saved-root-sig* 0)
  nil)

;;; ---- SM53 / SM86 -> DXIL translation & program cache --------------------------------------------------------

;; the SPH v4 headers of a Switch 2 build's program and its VertexA
(declaim (type (simple-array (unsigned-byte 32) (32)) *mx-dx12-sph4-a* *mx-dx12-sph4-b*))
(defvar *mx-dx12-sph4-a* (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-sph4-b* (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0))

(defun mx-dx12-load (x stage a b half)
  "program B of STAGE (and VertexA A) into translator X: its stage interface from its header (SPH v3 on SM53, v4 on
   SM86) and its instructions, A's then B's, HALF words each -> 1, or 0 when a header refuses or is unmapped"
  (declare (type (unsigned-byte 8) stage) (type (unsigned-byte 64) a b) (type (unsigned-byte 32) half))
  (let ((k (if (= a 0) 0 1)) (code (isel::mxdxil-code x)) (ent (isel::mxdxil-part-entry x)) (end (isel::mxdxil-part-end x)))
    (declare (type (unsigned-byte 32) k))
    (isel::mx-dx12-sm53
     (if (= (mxgfx-sph-prepare a b *mx-dx12-sph-a* *mx-dx12-sph-b* *mx-dx12-sph* stage (isel::mxdxil-iface x)
                               (isel::mxdxil-in-map x) (isel::mxdxil-in-scale x) (isel::mxdxil-out-word x)
                               (isel::mxdxil-out-reg x))
            0)
         0
         (progn (unless (= a 0) (mx-load-shader-part a code ent end 0 0 half))
                (mx-load-shader-part b code ent end k (* k half) half)
                (setf (isel::mxdxil-parts x) (+ k 1))
                1))
     (if (or (/= (mx-sph4-read b *mx-dx12-sph4-b*) 0) (/= (mx-load-code128 b code (* k half) half) 0)
             (and (= a 0) (= (isel::mxdxil-setup-sph4 x *mx-dx12-sph4-b* stage 1) 0))
             (and (/= a 0) (or (/= (mx-sph4-read a *mx-dx12-sph4-a*) 0) (/= (mx-load-code128 a code 0 half) 0)
                               (= (isel::mxdxil-setup-dual-vs x *mx-dx12-sph4-a* 0 half *mx-dx12-sph4-b* half (* 2 half))
                                  0))))
         0
         (progn (when (= a 0) (setf (aref ent 0) 0 (aref end 0) half)) 1)))))

(defun mx-dx12-translate (stage a b base-key tex-types)
  "translate Maxwell program of STAGE at GPU VA B (plus optional VertexA A) into *PROGS* -> entry index"
  (declare (type (unsigned-byte 8) stage) (type (unsigned-byte 64) a b tex-types) (type (unsigned-byte 32) base-key))
  (let* ((x *mx-dx12-xl*) (half (if (= a 0) 4096 2048)) (h 0))
    (declare (type (unsigned-byte 32) half) (type (unsigned-byte 64) h))
    (multiple-value-bind (ubase ucount) (mxgfx-stage-unit-range stage)
      (declare (type (unsigned-byte 32) ubase ucount))
      (setf (isel::mxdxil-stage x) stage
            (isel::mxdxil-in-attr-types x) (if (= stage (gfx-code shade-stage vertex)) base-key 0)
            (isel::mxdxil-out-rt-types x) (if (= stage (gfx-code shade-stage fragment)) base-key 0)
            (isel::mxdxil-tex-types x) tex-types (isel::mxdxil-unit-base x) ubase (isel::mxdxil-unit-count x) ucount))
    (if (= (mx-dx12-load x stage a b half) 0)
        (setf (isel::mxdxil-why x) 255)
        (let ((len (isel::mxdxil-translate-parts x 0)))
          (declare (type (unsigned-byte 32) len))
          (when (> len 0)
            (if (/= (logand (isel::mxdxil-bank-mask x) #xFFFF8000) 0)
                (setf (isel::mxdxil-why x) 253)
                (progn
                  (setq h (present:host-dx12p-shader-make (isel::mxdxil-words x) len))
                  (if (= h 0) (setf (isel::mxdxil-why x) 254) (present:present-register-shader h len nil)))))))
    (let* ((k (if (= a 0) 0 1))
           (wa (if (= a 0) 0 (mxgfx-part-words 0 (aref (isel::mxdxil-part-last x) 0))))
           (wb (if (= (isel::mxdxil-why x) 255)
                   (isel::mx-dx12-sm53 20 32)
                   (mxgfx-part-words (aref (isel::mxdxil-part-entry x) k) (aref (isel::mxdxil-part-last x) k))))
           (idx (present::progs-store b a stage (mxgfx-prog-key stage base-key tex-types)
                                      (mxgfx-program-hash b wb a wa) 0 0 h
                                      (ldb (byte 32 0) (isel::mxdxil-bank-mask x)) (logior wb (ash wa 32)))))
      (declare (type (unsigned-byte 32) k wa wb idx))
      (when (and (/= present::*progs-evicted* 0) (/= present::*progs-evicted* h))
        (present:present-retire-shader present:*present* present::*progs-evicted*))
      (when (/= h 0)
        (let ((ubase (isel::mxdxil-unit-base x)) (ucnt (min 20 (isel::mxdxil-unit-count x))))
          (declare (type (unsigned-byte 32) ubase ucnt))
          (dotimes (u ucnt)
            (let ((slot (+ ubase u)) (tw (aref (isel::mxdxil-tex-word x) u)))
              (declare (type (unsigned-byte 32) slot tw))
              (when (and (< slot 20) (/= tw #xFFFFFFFF) (logbitp slot (isel::mxdxil-tex-used x)))
                (present::progs-set-unit
                 idx slot (mxgfx-pack-unit-word tw (aref (isel::mxdxil-tex-flags x) slot)
                                                (aref (isel::mxdxil-tex-dim x) slot)))
                (present::progs-set-unit-bindless idx slot (aref (isel::mxdxil-tex-bindless x) u)))))))
      idx)))

(defun mx-dx12-program (stage base-key tex-types)
  "cached or newly translated DX12 shader handle for STAGE of *MX-GFX* keyed by BASE-KEY and TEX-TYPES, 0 on failure"
  (declare (type (unsigned-byte 8) stage) (type (unsigned-byte 32) base-key) (type (unsigned-byte 64) tex-types))
  (let* ((gfx *mx-gfx*) (b (gs program stage identity)) (a (gs program stage prefix)))
    (declare (type (unsigned-byte 64) b a))
    (present::progs-resolve b a stage (mxgfx-prog-key stage base-key tex-types) mxgfx-program-hash
                            (mx-dx12-translate stage a b base-key tex-types)
                            *mx-dx12-mask* *mx-dx12-entry* (isel::mxdxil-why *mx-dx12-xl*) mx-dx12-unshaded)))

;;; ---- render targets, clears, and guest writeback ---------------------------------------------------------------

(defun mx-dx12-target-bpp (mxfmt depth-p)
  "guest bytes per pixel for target format MXFMT"
  (declare (type (unsigned-byte 32) mxfmt))
  (if depth-p (mxgfx-depth-bpp mxfmt) (max 1 (isa.dx12:dx12-format-host-bytes mxfmt :color))))

(defun mx-dx12-writeback-slot (p slot)
  "copy dirty color or depth/stencil render target SLOT from DX12 back into guest RAM in tiles"
  (declare (type present:present p) (type (unsigned-byte 32) slot))
  (let* ((rc present:*rtcache*) (depth-p (/= (aref (present:rtc-depth-p rc) slot) 0)))
    (present:with-rtcache-slot (rc slot img gva w h mxfmt dxgifmt layout pitch tile bh bd linear-p)
      (when (mx-dx12-valid-va-p gva)
        (let* ((bpp (mx-dx12-target-bpp mxfmt depth-p))
               (wb (mxgfx-surface-row-bytes w pitch linear-p bpp)))
          (declare (type (unsigned-byte 32) bpp wb))
          (flet ((frame () (present:present-frame p))
                 (flush () (present:present-flush p)))
            (if depth-p
                (let ((d32f (= dxgifmt (isa.dx12:dx12-value "DXGI_FORMAT_D32_FLOAT_S8X24_UINT"))))
                  (multiple-value-bind (zcode d-hbpp s-hbpp) (mxgfx-depth-wb-info mxfmt)
                    (declare (type (unsigned-byte 32) zcode d-hbpp s-hbpp))
                    (when (> d-hbpp 0)
                      (mxgfx-do-wb-pixels ((+mx-dx12-tile-px+) (+mx-dx12-tile-px+) img w h d-hbpp 0 gva bpp wb bh bd linear-p dst px
                                           frame present:host-dx12p-read-image-rect flush present:present-wait)
                        (mxgfx-wb-depth-texel zcode dst (present:host-dx12p-get (* d-hbpp px) d-hbpp) d32f)))
                    (when (> s-hbpp 0)
                      (mxgfx-do-wb-pixels ((+mx-dx12-tile-px+) (+mx-dx12-tile-px+) img w h 1 1 gva bpp wb bh bd linear-p dst px
                                           frame present:host-dx12p-read-image-rect flush present:present-wait)
                        (mxgfx-wb-stencil-texel zcode dst (present:host-dx12p-get px 1)))))
                  (present:rtcache-finish-writeback slot gva))
                (let* ((xfm (isa.dx12:dx12-format-transform mxfmt :color))
                       (max-t (max 64 (min (+mx-dx12-tile-px+)
                                           (floor (+mx-dx12-writeback-size+) (max 1 (* bpp (+mx-dx12-tile-px+))))))))
                  (declare (type (unsigned-byte 32) xfm max-t))
                  (when (and (/= bpp 0) (/= xfm 1))
                    (mxgfx-do-wb-pixels ((+mx-dx12-tile-px+) max-t img w h bpp 0 gva bpp wb bh bd linear-p dst px
                                         frame present:host-dx12p-read-image-rect flush present:present-wait)
                      (mxgfx-wb-color-texel bpp xfm present:host-dx12p-get dst (* bpp px)))
                    (present:rtcache-finish-writeback slot gva)))))))))
  nil)

(defun mx-dx12-sync-targets (p gva bytes)
  "write back dirty DX12 render targets overlapping [GVA, GVA + BYTES) (all when BYTES = 0)"
  (declare (type present:present p) (type (unsigned-byte 64) gva bytes))
  (when (/= (present:pr-open p) 0)
    (present:do-rtcache-overlapping (i gva bytes :dirty-only t) (mx-dx12-writeback-slot p i)))
  nil)

(defun mx-dx12-before-read (gva bytes)
  "flush and write back dirty DX12 render targets overlapping guest read [GVA, GVA + BYTES)"
  (declare (type (unsigned-byte 64) gva bytes))
  (when present:*present* (mx-dx12-sync-targets present:*present* gva bytes))
  nil)

(defun mx-dx12-flush-targets (p)
  "write back all dirty DX12 render targets to guest RAM and flush pending commands"
  (declare (type present:present p))
  (when (/= (present:pr-open p) 0) (mx-dx12-sync-targets p 0 0) (present:present-flush p))
  nil)

(defun mx-dx12-wrote (gva bytes)
  "invalidate cached DX12 render targets whose guest span overlaps write [GVA, GVA + BYTES)"
  (declare (type (unsigned-byte 64) gva bytes))
  (present:present-invalidate-targets gva bytes))

;; the presenter's targets by address (PRESENT-TARGET-OF): a Maxwell surface's guest span, linear or block-linear,
;; and the writeback of a written target whose slot another surface takes, with its cached views dropped
;; UNVERIFIED on RTX 4090: X8Z24_X16V8S8 (#x1D) and byte-swapped B8G8R8A8 (#x47, xfm=4) render targets.
(defun present::present-target-span (width height pitch layout tile-mode format depth-p)
  (declare (type (unsigned-byte 32) width height pitch format) (type (unsigned-byte 8) layout tile-mode depth-p))
  (mxgfx-target-span width height pitch layout tile-mode (mx-dx12-target-bpp format (= depth-p 1))))

(defun present::present-target-evicted (p slot address)
  (declare (type present:present p) (type (unsigned-byte 32) slot) (type (unsigned-byte 64) address))
  (let ((rc present:*rtcache*))
    (when (and (/= (aref (present:rtc-dirty rc) slot) 0) (/= (aref (present:rtc-address rc) slot) address))
      (mx-dx12-writeback-slot p slot))
    (present:present-srvs-drop (aref (present:rtc-image rc) slot)))
  nil)

(defun mx-dx12-target-at (address)
  "most recent DX12 image matching guest GPU address ADDRESS -> image id or 0"
  (declare (type (unsigned-byte 64) address))
  (present:rtcache-at address))

(defun mx-dx12-clear (p ch)
  "a Maxwell 3D clear event on the DX12 presenter: PRESENT-CLEAR of *MX-GFX*, without its targets outside the GPU's
   address space"
  (declare (type present:present p) (type (unsigned-byte 32) ch))
  (when (dev.gpu.nvgpu::mx-render-on-p ch)
    (let ((pg *mx-dx12-gfx*))
      (present::present-copy-gfx pg *mx-gfx*)
      (dotimes (i 8)
        (unless (mx-dx12-valid-va-p (gfx-ref pg attachment i address)) (setf (gfx-ref pg attachment i address) 0)))
      (unless (mx-dx12-valid-va-p (gfx-ref pg depth-attachment address)) (setf (gfx-ref pg depth-attachment address) 0))
      (let ((img (present:present-clear p pg)))
        (declare (type (unsigned-byte 32) img))
        (unless (= img 0) (setq *mx-dx12-last-image* img)))))
  nil)

;;; ---- textures and samplers (t0..t19, s0..s19) ---------------------------------------------------------------

(defun mx-dx12-tex-refuse (gfx u why)
  "record texture refusal on unit U -> 0"
  (declare (type gfx gfx) (type (unsigned-byte 32) u) (type (unsigned-byte 8) why))
  (setf (gs texture u enable) 0)
  (setq *mx-dx12-tex-refused* (+ *mx-dx12-tex-refused* 1))
  (when (mx-say-once (+ 56 why))
    (case why
      (0 (say 0 "maxwell dx12: texture format unsupported or needs repack (counted)"))
      (1 (say 0 "maxwell dx12: invalid cube texture dimensions (counted)"))
      (2 (say 0 "maxwell dx12: texture exceeds 16 MiB upload window (counted)"))
      (otherwise (say 0 "maxwell dx12: DX12 upload ring exhausted during texture upload (counted)"))))
  0)

(defun mx-dx12-tex-dxf (code comps)
  "host DXGI format for guest texture CODE (TIC COMPONENTS COMPS), preserving native depth/stencil formats"
  (declare (type (unsigned-byte 32) code comps))
  (case comps
    ((#x29 #x2A #x2B) (isa.dx12:dx12-value "DXGI_FORMAT_D24_UNORM_S8_UINT"))
    (#x2F (isa.dx12:dx12-value "DXGI_FORMAT_D32_FLOAT"))
    (#x30 (isa.dx12:dx12-value "DXGI_FORMAT_D32_FLOAT_S8X24_UINT"))
    (#x3A (isa.dx12:dx12-value "DXGI_FORMAT_D16_UNORM"))
    (otherwise (isa.dx12:dx12-format-of code :texture))))

(defun mx-dx12-host-tex-dxf (code comps srgb)
  "resolve base host DXGI format for texture CODE / COMPS with optional SRGB flag"
  (declare (type (unsigned-byte 32) code comps) (type (unsigned-byte 8) srgb))
  (let* ((dxf0 (mx-dx12-tex-dxf code comps)) (sdxf (if (/= srgb 0) (isa.dx12:dx12-srgb-format dxf0) 0)))
    (declare (type (unsigned-byte 32) dxf0 sdxf))
    (if (/= sdxf 0) sdxf dxf0)))

(defun mx-dx12-put-xfm-texels (at level-gva lw lh z0 batch-d bl lwb lrows lbh lbd lpitch
                               gbytes comps code xfm ds-repack copy-bpp)
  (declare (type (unsigned-byte 32) at lw lh z0 batch-d lwb lrows lbh lbd lpitch gbytes comps code xfm copy-bpp)
           (type (unsigned-byte 64) level-gva))
  (dotimes (zi batch-d)
    (let ((z (+ z0 zi)))
      (declare (type (unsigned-byte 32) z))
      (dotimes (y lh)
        (dotimes (x lw)
          (let ((src (mxgfx-tex-src-va level-gva x y z gbytes lwb lrows lpitch bl lbh lbd))
                (uoff (wrap 32 (+ at (* copy-bpp (+ x (* y lw) (* zi lw lh)))))))
            (declare (type (unsigned-byte 64) src) (type (unsigned-byte 32) uoff))
            (cond (ds-repack
                   (present:present-put32 uoff (mxgfx-ds-repack-bits comps (mxgfx-read32 src))))
                  ((= xfm 1)
                   (macrolet ((rd (bytes off)
                                (case bytes
                                  (1 `(mxgfx-read8 (wrap 64 (+ src ,off))))
                                  (2 `(mxgfx-read16 (wrap 64 (+ src ,off))))
                                  (4 `(mxgfx-read32 (wrap 64 (+ src ,off))))
                                  (8 `(mxgfx-read64 (wrap 64 (+ src ,off))))))
                              (wr (bytes off val)
                                (case bytes
                                  (1 `(when (< ,off copy-bpp) (present:present-put8 (wrap 32 (+ uoff ,off)) ,val)))
                                  (2 `(when (<= (+ ,off 2) copy-bpp) (present:present-put16 (wrap 32 (+ uoff ,off)) ,val)))
                                  (4 `(when (<= (+ ,off 4) copy-bpp) (present:present-put32 (wrap 32 (+ uoff ,off)) ,val)))
                                  (8 `(let ((v64 ,val))
                                        (when (<= (+ ,off 4) copy-bpp)
                                          (present:present-put32 (wrap 32 (+ uoff ,off)) (ldb (byte 32 0) v64)))
                                        (when (<= (+ ,off 8) copy-bpp)
                                          (present:present-put32 (wrap 32 (+ uoff ,off 4)) (ldb (byte 32 32) v64))))))))
                     (isa.dx12:dx12-repack code :texture rd wr)))
                  (t
                   (mxgfx-bswap-copy copy-bpp xfm present:present-put8 mxgfx-read8 uoff src))))))))
  nil)

;; a texture being uploaded (PRESENT-TEXTURE-UPLOAD): its Maxwell layout, and its current level's
(defstruct (mx-dx12-tex (:conc-name mxt-))
  (gva 0 :type (unsigned-byte 64)) (layer-stride 0 :type (unsigned-byte 64))
  (level-off 0 :type (unsigned-byte 64)) (level-gva 0 :type (unsigned-byte 64))
  (code 0 :type (unsigned-byte 32)) (comps 0 :type (unsigned-byte 32))
  (w 0 :type (unsigned-byte 32)) (h 0 :type (unsigned-byte 32)) (d 0 :type (unsigned-byte 32))
  (bl 0 :type (unsigned-byte 8)) (bh 0 :type (unsigned-byte 32)) (bd 0 :type (unsigned-byte 32))
  (pitch 0 :type (unsigned-byte 32)) (xfm 0 :type (unsigned-byte 32)) (copy-bpp 0 :type (unsigned-byte 32))
  (ds-repack 0 :type (unsigned-byte 8)) (gbytes 0 :type (unsigned-byte 32)) (st-off 0 :type (signed-byte 32))
  (lw 0 :type (unsigned-byte 32)) (lh 0 :type (unsigned-byte 32)) (lwb 0 :type (unsigned-byte 32))
  (lrows 0 :type (unsigned-byte 32)) (lbh 0 :type (unsigned-byte 32)) (lbd 0 :type (unsigned-byte 32))
  (lpitch 0 :type (unsigned-byte 32)))
(declaim (type mx-dx12-tex *mx-dx12-tex*))
(defparameter *mx-dx12-tex* (make-mx-dx12-tex))

(defun present::present-texture-level (layer level)
  (declare (type (unsigned-byte 32) layer level))
  (let* ((x *mx-dx12-tex*) (bl (/= (mxt-bl x) 0)))
    (setf (mxt-level-off x)
          (if (= level 0) 0
              (+ (mxt-level-off x) (mxgfx-tex-level-bytes (mxt-comps x) (mxt-w x) (mxt-h x) (mxt-d x) bl
                                                          (mxt-pitch x) (mxt-bh x) (mxt-bd x) (- level 1)))))
    (multiple-value-bind (lw lh ld lwb lrows) (mxgfx-tex-level-geom (mxt-comps x) (mxt-w x) (mxt-h x) (mxt-d x) level)
      (declare (type (unsigned-byte 32) lw lh ld lwb lrows))
      (setf (mxt-lw x) lw (mxt-lh x) lh (mxt-lwb x) lwb (mxt-lrows x) lrows
            (mxt-lbh x) (if bl (gpu-bl-level-bh lrows (mxt-bh x)) 0)
            (mxt-lbd x) (if bl (gpu-bl-level-bd (mxt-d x) (mxt-bd x) level) 0)
            (mxt-lpitch x) (if (= (mxt-pitch x) 0) lwb (mxt-pitch x))
            (mxt-level-gva x) (wrap 64 (+ (mxt-gva x) (* layer (mxt-layer-stride x)) (mxt-level-off x))))
      (values lw lh ld (if (/= (mxt-xfm x) 0) (* lw (mxt-copy-bpp x)) lwb) lrows))))

(defun present::present-texture-put (at layer level z count)
  (declare (type (unsigned-byte 32) at layer level z count) (ignore layer level))
  (let* ((x *mx-dx12-tex*) (gva (mxt-level-gva x)) (lwb (mxt-lwb x)) (lrows (mxt-lrows x)))
    (declare (type (unsigned-byte 64) gva) (type (unsigned-byte 32) lwb lrows))
    (cond ((/= (mxt-xfm x) 0)
           (mx-dx12-put-xfm-texels at gva (mxt-lw x) (mxt-lh x) z count (/= (mxt-bl x) 0) lwb lrows (mxt-lbh x)
                                   (mxt-lbd x) (mxt-lpitch x) (mxt-gbytes x) (mxt-comps x) (mxt-code x) (mxt-xfm x)
                                   (/= (mxt-ds-repack x) 0) (mxt-copy-bpp x)))
          ((/= (mxt-bl x) 0)
           (mxgfx-put-bl-slice present:present-put32 present:present-put8 at gva lwb lrows z count lrows
                               (mxt-lbh x) (mxt-lbd x)))
          (t
           (mxgfx-put-linear-slice present:present-put32 present:present-put8 at gva z count lrows lwb (mxt-lpitch x)))))
  nil)

(defun present::present-texture-stencil-put (at layer level z count)
  (declare (type (unsigned-byte 32) at layer level z count) (ignore layer level))
  (let ((x *mx-dx12-tex*))
    (mxgfx-put-stencil-slice present:present-put8 at (mxt-level-gva x) z count (mxt-lw x) (mxt-lh x) (mxt-gbytes x)
                             (mxt-lwb x) (mxt-lrows x) (mxt-lpitch x) (/= (mxt-bl x) 0) (mxt-lbh x) (mxt-lbd x)
                             (mxt-st-off x)))
  nil)

(defun mx-dx12-texture-at (p ch u handle)
  "resolve or upload guest texture unit U from HANDLE -> DX12 image id, or 0"
  (declare (type present:present p) (type (unsigned-byte 32) ch u handle))
  (let ((gfx *mx-gfx*))
    (when (= (mx-derive-texture ch u handle) 0) (return-from mx-dx12-texture-at 0))
    (multiple-value-bind (d3 is-cube) (mxgfx-tex-shape (gs texture u kind))
      (let* ((code (gs texture u format)) (raw-d (gs texture u depth))
             (d (if d3 raw-d 1)) (layers (mxgfx-tex-layers d3 is-cube raw-d))
             (comps (mxgfx-tex-comps code)) (ds-repack (mxgfx-ds-repack-p comps))
             (srgb-bit (if (/= (gs texture u srgb) 0) 1 0))
             (host-dxf (mx-dx12-host-tex-dxf code comps srgb-bit))
             (xfm (if ds-repack 1 (isa.dx12:dx12-format-transform code :texture)))
             (w (gs texture u width)) (h (gs texture u height))
             (levels (gpu-tex-levels w h d is-cube (gs texture u levels)))
             (wb (mx-tex-row-bytes comps w)) (rows (mx-tex-block-rows comps h))
             (bl (= (gs texture u layout) (gfx-code texture-layout block-linear)))
             (tile (gs texture u tile-mode)) (bh (logand tile 15)) (bd (ash tile -4))
             (pitch (gs texture u pitch)) (gva (gs texture u address))
             (layer-stride (if (or (= host-dxf 0) (= w 0) (= h 0) (= wb 0) (= rows 0))
                               0 (mxgfx-tex-layer-bytes comps w h d levels bl pitch bh bd)))
             (size (* (wrap 64 layers) layer-stride))
             (gbytes (if (= w 0) 0 (floor wb w)))
             (d32s8 (= host-dxf (isa.dx12:dx12-value "DXGI_FORMAT_D32_FLOAT_S8X24_UINT")))
             (copy-bpp (if ds-repack 4 (if (/= xfm 0) (if d32s8 4 (isa.dx12:dx12-format-host-bytes code :texture)) 0)))
             (st-off (mxgfx-stencil-offset comps))
             (has-ds-stencil (if (and (/= st-off -1)
                                      (or (= host-dxf (isa.dx12:dx12-value "DXGI_FORMAT_D24_UNORM_S8_UINT")) d32s8))
                                 1 0))
             (host-wb (if (/= xfm 0) (* w copy-bpp) wb)))
        (declare (type (unsigned-byte 32) code raw-d d layers xfm host-dxf comps
                       w h levels wb rows tile bh bd pitch gbytes copy-bpp host-wb)
                 (type (unsigned-byte 8) srgb-bit has-ds-stencil) (type (signed-byte 32) st-off)
                 (type (unsigned-byte 64) gva layer-stride size))
        (cond ((or (not (mx-dx12-valid-va-p gva))
                   (= host-dxf 0) (= w 0) (= h 0) (= wb 0) (= rows 0) (= size 0)
                   (> size (- +mxgfx-va-limit+ gva))
                   (and (/= xfm 0) (or (= gbytes 0) (= copy-bpp 0))))
               (return-from mx-dx12-texture-at (mx-dx12-tex-refuse gfx u 0)))
              ((and is-cube (or (/= w h) (/= raw-d 1)))
               (return-from mx-dx12-texture-at (mx-dx12-tex-refuse gfx u 1)))
              ((not (present:present-tex-slice-fits-p host-wb rows w h has-ds-stencil))
               (return-from mx-dx12-texture-at (mx-dx12-tex-refuse gfx u 2))))
        (let ((i (present::texcache-find gva code w h d levels (gs texture u layout)
                                         (mxgfx-tex-cache-key tile layers srgb-bit is-cube) pitch size)))
          (declare (type (unsigned-byte 32) i))
          (unless (= present::*texcache-evicted* 0)
            (present:present-srvs-drop present::*texcache-evicted*)
            (present:host-dx12p-image-free present::*texcache-evicted*))
          (present:texcache-recheck-hash i size *mx-dx12-sync-gen* (mxgfx-bytes-hash gva size))
          (when (= present::*texcache-fresh* 1)
            (let ((x *mx-dx12-tex*))
              (setf (mxt-gva x) gva (mxt-layer-stride x) layer-stride (mxt-code x) code (mxt-comps x) comps
                    (mxt-w x) w (mxt-h x) h (mxt-d x) d (mxt-bl x) (if bl 1 0) (mxt-bh x) bh (mxt-bd x) bd
                    (mxt-pitch x) pitch (mxt-xfm x) xfm (mxt-copy-bpp x) copy-bpp (mxt-ds-repack x) (if ds-repack 1 0)
                    (mxt-gbytes x) gbytes (mxt-st-off x) st-off))
            (multiple-value-bind (ok why)
                (present:present-texture-upload p i w h (if is-cube 1 d) layers levels host-dxf
                                                (mxgfx-tex-dim-kind d3 is-cube) has-ds-stencil)
              (declare (type (unsigned-byte 32) ok) (type (unsigned-byte 8) why))
              (when (= ok 0) (return-from mx-dx12-texture-at (mx-dx12-tex-refuse gfx u why))))
            (present:texcache-set-check-serial i *mx-dx12-sync-gen*)
            (present:texcache-set-hash i (if (<= size (* 4 1024 1024)) (mxgfx-bytes-hash gva size) 0))
            (setq *mx-dx12-tex-made* (+ *mx-dx12-tex-made* 1)))
          (present::texcache-image i))))))

(defun mx-dx12-sampler (p u force-cmp &optional (int-p 0))
  "the sampler of *MX-GFX*'s sampler U (PRESENT-SAMPLER, keyed by the TSC), clamped when INT-P /= 0"
  (declare (type present:present p) (type (unsigned-byte 32) u) (type (unsigned-byte 8) force-cmp int-p))
  (let ((gfx *mx-gfx*))
    (mxgfx-with-clamped-sampler gfx u force-cmp int-p
      (present:present-sampler p gfx u (if (/= int-p 0) 0 force-cmp) (mxgfx-tsc-sampler-key force-cmp int-p *mx-tsc*)))))

(defun mx-dx12-stage-tex-key (ch stage entry)
  "packed 2-bit per-unit integer texture numeric kind (1=uint, 2=sint) for active units of STAGE in ENTRY"
  (declare (type (unsigned-byte 32) ch entry) (type (unsigned-byte 8) stage))
  (let ((gfx *mx-gfx*))
    (mx-pack-stage-tex-key (stage u word (present::progs-unit entry u)
                            (if (= stage (gfx-code shade-stage vertex)) 32 0))
      (let ((flags (ldb (byte 8 16) word)) (dim (ldb (byte 8 24) word)))
        (declare (type (unsigned-byte 32) flags dim))
        (if (or (and (logtest flags +shade-sample-array+) (/= dim (gfx-code shade-dim dim-2d)))
                (= (mx-derive-texture ch u (mxgfx-unit-handle gfx ch stage (present::progs-unit-bindless entry u) word)) 0))
            0
            (let* ((code (gs texture u format)) (comps (mxgfx-tex-comps code))
                   (tdxf (present:rtcache-host-fmt (present:rtcache-at (gs texture u address))))
                   (dxf (if (and (or (= comps #x0D) (= comps #x0E))
                                 (= tdxf (isa.dx12:dx12-value "DXGI_FORMAT_D24_UNORM_S8_UINT")))
                            tdxf (mx-dx12-tex-dxf code comps))))
              (declare (type (unsigned-byte 32) code comps tdxf dxf))
              (if (and (/= (present:present-stencil-srv-format dxf) 0) (mxgfx-reads-stencil-p gfx u comps))
                  1 (mxgfx-texfmt-num-kind code))))))))

(defun mx-dx12-unit (p ch stage entry u word)
  "resolve unit U for program ENTRY (STAGE) into *PRESENT-UNITS* -> 0 or refusal reason (7)"
  (declare (type present:present p) (type (unsigned-byte 32) ch entry u word) (type (unsigned-byte 8) stage))
  (let* ((gfx *mx-gfx*) (flags (ldb (byte 8 16) word)) (dim (ldb (byte 8 24) word))
         (shadow (logtest flags +shade-sample-shadow+))
         (is-array (logtest flags +shade-sample-array+))
         (image (if (and is-array (/= dim (gfx-code shade-dim dim-2d)))
                    0
                    (mx-dx12-texture-at p ch u (mxgfx-unit-handle gfx ch stage (present::progs-unit-bindless entry u) word)))))
    (declare (type (unsigned-byte 32) flags dim image))
    (when (= image 0) (return-from mx-dx12-unit 7))
    (multiple-value-bind (d3 is-cube) (mxgfx-tex-shape (gs texture u kind))
      (let* ((code (gs texture u format)) (comps (mxgfx-tex-comps code))
             (host-dxf (mx-dx12-host-tex-dxf code comps (if (/= (gs texture u srgb) 0) 1 0)))
             (tdxf (present:rtcache-host-fmt image))
             (base-dxf (if (and (/= tdxf 0) (isa.dx12:dx12-depth-format-p tdxf)) tdxf host-dxf))
             (depth (isa.dx12:dx12-depth-format-p base-dxf))
             (st-dxf (present:present-stencil-srv-format base-dxf))
             (reads-stencil (and depth (/= st-dxf 0) (mxgfx-reads-stencil-p gfx u comps)))
             (int-p (if (or reads-stencil (/= (mxgfx-texfmt-num-kind code) 0)) 1 0))
             (mapping (if depth
                          (mxgfx-map-swizzle gfx u s isa.dx12:dx12-shader-component-mapping
                            (mxgfx-depth-swizzle-component s (mxgfx-stencil-component comps) reads-stencil))
                          (present:present-dx12-tex-swizzle code gfx u)))
             (levels (gpu-tex-levels (gs texture u width) (gs texture u height)
                                     (gs texture u depth) is-cube (gs texture u levels))))
        (declare (type (unsigned-byte 8) int-p)
                 (type (unsigned-byte 32) code comps host-dxf tdxf base-dxf st-dxf mapping levels))
        (if (or (and shadow (or (not depth) (/= int-p 0)))
                (not (mxgfx-unit-dim-ok-p d3 is-cube is-array dim)))
            7
            (let ((srv (present:present-srv image (if reads-stencil st-dxf base-dxf)
                                            (mxgfx-tex-view-type d3 is-cube is-array) mapping levels))
                  (smp (mx-dx12-sampler p u (if shadow 1 0) int-p)))
              (declare (type (unsigned-byte 32) srv smp))
              (if (or (= srv 0) (= smp 0)) 7 (progn (present:present-unit-bind u srv smp) 0))))))))

(defun mx-dx12-units (p ch)
  "resolve all active VS/PS texture units for the current draw -> 0 or refusal reason"
  (declare (type present:present p) (type (unsigned-byte 32) ch))
  (let ((e0 (aref *mx-dx12-entry* 0)) (e1 (aref *mx-dx12-entry* 1)))
    (declare (type (unsigned-byte 32) e0 e1))
    (present:present-units-unbind)
    (dotimes (u 20 0)
      (let* ((w0 (present::progs-unit e0 u)) (vs-p (/= w0 #xFFFFFFFF))
             (w (if vs-p w0 (present::progs-unit e1 u))))
        (declare (type (unsigned-byte 32) w0 w))
        (if (= w #xFFFFFFFF)
            (present:present-unit-bind u 0 0)
            (let ((why (mx-dx12-unit p ch (if vs-p (gfx-code shade-stage vertex) (gfx-code shade-stage fragment))
                                     (if vs-p e0 e1) u w)))
              (declare (type (unsigned-byte 32) why))
              (unless (= why 0) (return-from mx-dx12-units why))))))))

;;; ---- constant buffers, vertex/index inputs, and draw ----------------------------------------------------------

;; the presenter's draw (PRESENT-DRAW): guest bytes through the GPU's address space (MXGFX-GUEST-PUT, unmapped pages
;; read as zero; MXGFX-READ8), and the machine's bindings once the pipeline is bound: the constant buffers (the texture
;; units are bound to the presenter by MX-DX12-UNITS)
(defun present::present-guest-put (at address bytes)
  (declare (type (unsigned-byte 32) at bytes) (type (unsigned-byte 64) address))
  (if (mx-dx12-valid-va-p address)
      (progn (mxgfx-guest-put present:present-put32 present:present-put8 at address bytes) 1)
      0))

(defun present::present-guest-get (address bytes)
  (declare (type (unsigned-byte 64) address) (type (unsigned-byte 32) bytes))
  (if (mx-dx12-valid-va-p address)
      (let ((s present::*present-guest-scratch*))
        (dotimes (k bytes) (setf (aref s k) (mxgfx-read8 (wrap 64 (+ address k)))))
        1)
      0))

(defun present::present-draw-bind (p g)
  "the constant buffers in the GPU's address space (to its end) of bind groups 0 (vertex, root slots 0..14) and 4
   (pixel, 15..29) the programs read"
  (declare (type present:present p) (type gfx g))
  (dotimes (e 90)
    (let ((addr (gfx-ref g constant-buffer e address)))
      (setf (gfx-ref g constant-buffer e size)
            (if (mx-dx12-valid-va-p addr) (mxgfx-clamp-span addr (gfx-ref g constant-buffer e size)) 0))))
  (if (and (= (present:present-bind-constants p g 0 (+mx-dx12-cb-banks+) (aref *mx-dx12-mask* 0) 0) 1)
           (= (present:present-bind-constants p g (* 18 4) (+mx-dx12-cb-banks+) (aref *mx-dx12-mask* 1) 15) 1))
      1
      0))

(defun mx-dx12-targets-in-space (gfx)
  "1 when the draw's targets are in the GPU's address space, else the refusal: 6 a colour target, 3 depth"
  (declare (type gfx gfx))
  (dotimes (c (min 8 (gs color-target count)))
    (unless (or (= (gfx-ref gfx attachment c address) 0) (= (gs color-target c format) 0)
                (mx-dx12-valid-va-p (gfx-ref gfx attachment c address)))
      (return-from mx-dx12-targets-in-space 6)))
  (if (or (not (gfx-depth-state-info gfx)) (mx-dx12-valid-va-p (gs depth-attachment address))) 1 3))

(defun mx-dx12-draw (p ch)
  "execute a Maxwell 3D draw event through the DX12 presenter"
  (declare (type present:present p) (type (unsigned-byte 32) ch))
  (unless (dev.gpu.nvgpu::mx-render-on-p ch) (return-from mx-dx12-draw nil))
  (present:present-frame p)
  (setq *mx-dx12-sync-gen* (+ *mx-dx12-sync-gen* 1))
  (let* ((gfx *mx-gfx*)
         (attr-types (ldb (byte 32 0) (mxgfx-attr-types gfx)))
         (rt-types (mxgfx-bound-rt-types gfx))
         (vs 0)
         (ps 0))
    (declare (type (unsigned-byte 32) attr-types rt-types) (type (unsigned-byte 64) vs ps))
    (flet ((resolve-stage (stage base-key slot)
             (declare (type (unsigned-byte 8) stage) (type (unsigned-byte 32) base-key slot))
             (let ((prog (mx-dx12-program stage base-key 0)))
               (declare (type (unsigned-byte 64) prog))
               (when (= prog 0) (return-from resolve-stage 0))
               (let ((tk (mx-dx12-stage-tex-key ch stage (aref *mx-dx12-entry* slot))))
                 (declare (type (unsigned-byte 64) tk))
                 (if (= tk 0) prog (mx-dx12-program stage base-key tk))))))
      (setq vs (resolve-stage (gfx-code shade-stage vertex) attr-types 0))
      (when (= vs 0) (return-from mx-dx12-draw nil))
      (setq ps (resolve-stage (gfx-code shade-stage fragment) rt-types 1))
      (when (= ps 0) (return-from mx-dx12-draw nil)))
    (let ((pg *mx-dx12-gfx*) (va (mx-dx12-targets-in-space gfx)))
      (declare (type (unsigned-byte 32) va))
      (present::present-copy-gfx pg gfx)
      (unless (= va 1) (mx-dx12-unshaded va) (return-from mx-dx12-draw nil))
      (let ((u-rc (mx-dx12-units p ch)))
        (declare (type (unsigned-byte 32) u-rc))
        (unless (= u-rc 0) (mx-dx12-unshaded u-rc) (return-from mx-dx12-draw nil)))
      (gpu-gfx-normalize-viewports pg)
      (gfx-clamp-scissors pg gfx (max 1 (gfx-ref gfx pass width)) (max 1 (gfx-ref gfx pass height)))
      (multiple-value-bind (why img) (present:present-draw p pg vs ps)
        (declare (type (unsigned-byte 32) why img))
        (unless (= img 0) (setq *mx-dx12-last-image* img))
        (if (= why 1) (setq *mx-dx12-drawn* (+ *mx-dx12-drawn* 1)) (mx-dx12-unshaded why)))))
  nil)
