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
    #:mxgfx-write8 #:mxgfx-write16 #:mxgfx-write32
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
    #:*mx-gfx* #:*mx-tic* #:*mx-tsc* #:mx-derive-texture #:mx-pack-stage-tex-key #:mx-say-once
    #:mx-pool-read #:mx-tic-texture #:mx-tsc-sampler
    #:mx-tex-block-rows #:mx-tex-row-bytes)
  (:export
    #:mx-dx12-clear #:mx-dx12-draw #:mx-dx12-compute-launch #:mx-dx12-target-at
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
 (define-sm86-translator mxdxil :ir :dxil :float-model :unsafe :code-words 16384
   :combine isa.nvsass::*sm86-dxil-modifier-sets*
   :custom ((isa.nvsass::s2r mxdxil-c-s2r)
            (isa.nvsass::s2ur mxdxil-c-s2ur)
            (isa.nvsass::bar mxdxil-c-bar)
            (isa.nvsass::lds mxdxil-c-lds)
            (isa.nvsass::sts mxdxil-c-sts)
            (isa.nvsass::sts-nou mxdxil-c-sts-nou)
            (isa.nvsass::hmma mxdxil-c-hmma)
            (isa.nvsass::ldsm mxdxil-c-ldsm)
            (isa.nvsass::movm mxdxil-c-movm)
            (isa.nvsass::shfl-ii mxdxil-c-shfl-ii)
            (isa.nvsass::sust-p mxdxil-c-sust-p)
            (isa.nvsass::hfma2-ir mxdxil-c-hfma2-ir)
            (isa.nvsass::imad-hi-ir mxdxil-c-imad-hi-ir)
            (isa.nvsass::shf-ir mxdxil-c-shf-ir)
            (isa.nvsass::imnmx-rr mxdxil-c-imnmx-rr)
            (isa.nvsass::lea-rr mxdxil-c-lea-rr)
            (isa.nvsass::uimad-wide-ir mxdxil-c-uimad-wide-ir)
            (isa.nvsass::i2fp-rr mxdxil-c-i2fp-rr)
            (isa.nvsass::i2fp-ur mxdxil-c-i2fp-ur)
            (isa.nvsass::imnmx-cr mxdxil-c-imnmx-cr)
            (isa.nvsass::ushf-ir mxdxil-c-ushf-ir)
            (isa.nvsass::uiadd3-rr mxdxil-c-uiadd3-rr)
            (isa.nvsass::iadd3-cr mxdxil-c-iadd3-cr)
            (isa.nvsass::stg mxdxil-c-stg)
            (isa.nvsass::stg-nou mxdxil-c-stg-nou)
            (isa.nvsass::tex mxdxil-c-tex))
   :pre-finish mxdxil-c-pre-finish
   :entry mxdxil-c-entry))

(in-package :mxdx12)

;;; ---- diagnostics, translator state, and root signature lifecycle --------------------------------------------

(defmacro +mx-dx12-cb-banks+ () 15)
(defmacro +mx-dx12-window-bytes+ () (* 128 1024 1024))
(defmacro +mx-dx12-uav-root+ () 32)
(defmacro +mx-dx12-writeback-size+ () (* 16 1024 1024))
(defmacro +mx-dx12-tile-px+ () 512)
(defmacro mx-dx12-valid-va-p (addr) `(/= (mxgfx-valid-va-p ,addr) 0))

(declaim (type (unsigned-byte 64) *mx-dx12-root-sig* *mx-dx12-saved-root-sig* *mx-dx12-unshaded* *mx-dx12-drawn*
               *mx-dx12-sync-gen* *mx-dx12-tex-refused* *mx-dx12-tex-made*
               *mx-dx12-window* *mx-dx12-window-va*)
         (type (unsigned-byte 32) *mx-dx12-window-state* *mx-dx12-window-cursor*)
         (type (simple-array (unsigned-byte 32) (16)) *mx-dx12-copy-win* *mx-dx12-copy-up* *mx-dx12-copy-len*)
         (type (simple-array (unsigned-byte 64) (10)) *mx-dx12-why*)
         (type (simple-array (unsigned-byte 64) (2)) *mx-dx12-mask*)
         (type (simple-array (unsigned-byte 32) (2)) *mx-dx12-entry*)
         (type (simple-array (unsigned-byte 32) (20)) *mx-dx12-sph-a* *mx-dx12-sph-b* *mx-dx12-sph*)
         (type (simple-array (unsigned-byte 32) (32)) *mx-dx12-sph4-a* *mx-dx12-sph4-b*)
         (type (unsigned-byte 32) *mx-dx12-last-image* *mx-dx12-dummy*) (type gfx *mx-dx12-gfx*))

(defparameter *mx-dx12-root-sig* 0) (defparameter *mx-dx12-saved-root-sig* 0)
(defparameter *mx-dx12-dummy* 0)
(defparameter *mx-dx12-window* 0) (defparameter *mx-dx12-window-va* 0)
(defparameter *mx-dx12-window-state* 0) (defparameter *mx-dx12-window-cursor* 0)
(defvar *mx-dx12-copy-win* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-copy-up* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-copy-len* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-unshaded* 0) (defparameter *mx-dx12-drawn* 0)
(defparameter *mx-dx12-sync-gen* 1) (defparameter *mx-dx12-last-image* 0)
(defparameter *mx-dx12-tex-refused* 0) (defparameter *mx-dx12-tex-made* 0)
;; 0=missing stage, 1=header/SPH, 2=translator/bank-range/target-format, 3=dx12pso/pass, 4=vertex/index,
;; 5=cbv/upload, 6=target, 7=texture, 8=integer-texture
(defparameter *mx-dx12-why* (make-array 10 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mx-dx12-mask* (make-array 2 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mx-dx12-entry* (make-array 2 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-xl* (isel::make-mxdxil-xl))
(defvar *mx-dx12-sph-a* (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-sph-b* (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-sph* (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-sph4-a* (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-sph4-b* (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-dx12-gfx* (make-gfx))

(defun mx-dx12-unshaded (why)
  "record a refused DX12 draw by reason WHY"
  (declare (type (unsigned-byte 8) why))
  (setq *mx-dx12-unshaded* (+ *mx-dx12-unshaded* 1))
  (when (< why 10) (setf (aref *mx-dx12-why* why) (+ (aref *mx-dx12-why* why) 1)))
  (when (mx-say-once 46) (say 0 "maxwell dx12: a draw was refused (reason " (dec why) ")"))
  nil)

(defun mx-dx12-dummy-image (p)
  "the cached 1x1 RGBA8 image sampled for a null texture header -> its image id, or 0"
  (declare (type present:present p))
  (unless (= *mx-dx12-dummy* 0)
    (return-from mx-dx12-dummy-image *mx-dx12-dummy*))
  (let ((img (present:present-target 1 1 (isa.dx12:dx12-value "DXGI_FORMAT_R8G8B8A8_UNORM"))))
    (declare (type (unsigned-byte 32) img))
    (when (= img 0)
      (return-from mx-dx12-dummy-image 0))
    (present:present-target-use img 1)
    (setq *mx-dx12-dummy* img)
    img))

(defun mx-dx12-storage-table (stage)
  "Byte offset of STAGE's 16 storage-buffer descriptors in NVN's driver constant bank 0."
  (declare (type (unsigned-byte 32) stage))
  (case stage (0 #x110) (3 #x210) (4 #x310) (2 #x410) (1 #x510) (otherwise #x310)))

(defun mx-dx12-window-stage (p off addr csz stage)
  "Copy ADDR's bound storage buffers for STAGE into the shared UAV window and patch their descriptors in the
   bank-0 copy at upload offset OFF -> 1, or 0 on upload/window exhaustion."
  (declare (type present:present p) (type (unsigned-byte 32) off csz stage) (type (unsigned-byte 64) addr))
  (let* ((table (mx-dx12-storage-table stage))
         (n 0) (ok 1)
         (win-copy *mx-dx12-copy-win*) (up-copy *mx-dx12-copy-up*) (len-copy *mx-dx12-copy-len*))
    (declare (type (unsigned-byte 32) table n ok))
    (dotimes (k 16)
      (when (and (= ok 1) (<= (+ table (* 16 k) 12) csz))
        (let* ((base (wrap 64 (+ addr table (* 16 k))))
               (lo (mxgfx-read32 base))
               (hi (mxgfx-read32 (wrap 64 (+ base 4))))
               (dsz (mxgfx-read32 (wrap 64 (+ base 8))))
               (daddr (logior (wrap 64 lo) (ash (wrap 64 hi) 32))))
          (declare (type (unsigned-byte 32) lo hi dsz) (type (unsigned-byte 64) base daddr))
          (when (and (/= daddr 0) (/= dsz 0))
            (let* ((asize (logand (+ dsz 255) (lognot 255)))
                   (wcur *mx-dx12-window-cursor*))
              (declare (type (unsigned-byte 32) asize wcur))
              (if (or (> dsz (- (+mx-dx12-window-bytes+) 4096))
                      (> (+ wcur asize) (+mx-dx12-window-bytes+)))
                  (setq ok 0)
                  (let ((up (present:present-reserve-upload p asize 256 0)))
                    (declare (type (unsigned-byte 32) up))
                    (if (= up #xFFFFFFFF)
                        (setq ok 0)
                        (progn
                          (if (= (present::present-guest-put up daddr dsz) 1)
                              (let ((z dsz))
                                (declare (type (unsigned-byte 32) z))
                                (loop while (and (< z asize) (/= (logand z 3) 0))
                                      do (present:present-put8 (wrap 32 (+ up z)) 0) (setq z (+ z 1)))
                                (loop while (< z asize)
                                      do (present:present-put32 (wrap 32 (+ up z)) 0) (setq z (+ z 4))))
                              (let ((z 0))
                                (declare (type (unsigned-byte 32) z))
                                (loop while (< z asize)
                                      do (present:present-put32 (wrap 32 (+ up z)) 0) (setq z (+ z 4)))))
                          (present:present-put32 (wrap 32 (+ off table (* 16 k))) (wrap 32 wcur))
                          (present:present-put32 (wrap 32 (+ off table (* 16 k) 4)) 0)
                          (setf (aref win-copy n) wcur (aref up-copy n) up (aref len-copy n) asize)
                          (setq n (+ n 1) *mx-dx12-window-cursor* (+ wcur asize)))))))))))
    (when (= ok 1)
      (let ((cmd (present:pr-cmd p)) (uav *mx-dx12-window*)
            (copy-dest (isa.dx12:dx12-value "D3D12_RESOURCE_STATE_COPY_DEST"))
            (uav-state (isa.dx12:dx12-value "D3D12_RESOURCE_STATE_UNORDERED_ACCESS")))
        (declare (type (unsigned-byte 64) cmd uav) (type (unsigned-byte 32) copy-dest uav-state))
        (when (and (/= n 0) (/= uav 0) (/= cmd 0))
          (let ((st *mx-dx12-window-state*))
            (declare (type (unsigned-byte 32) st))
            (when (/= st copy-dest)
              (isa.dx12:host-dx12-cmd-resource-barrier-transition cmd uav st copy-dest #xFFFFFFFF)
              (setq st copy-dest))
            (let ((src (present:host-dx12p-upload-buffer 0)))
              (declare (type (unsigned-byte 64) src))
              (dotimes (i n)
                (isa.dx12:host-dx12-cmd-copy-buffer-region
                 cmd uav (wrap 64 (aref win-copy i)) src (wrap 64 (aref up-copy i)) (wrap 64 (aref len-copy i)))))
            (isa.dx12:host-dx12-cmd-resource-barrier-transition cmd uav copy-dest uav-state #xFFFFFFFF)
            (setq *mx-dx12-window-state* uav-state)))))
    ok))

(defun mx-dx12-window-bind (p)
  "Ensure the UAV window is in UNORDERED_ACCESS and bind it at the graphics root UAV parameter."
  (declare (type present:present p))
  (let ((cmd (present:pr-cmd p)) (uav *mx-dx12-window*)
        (uav-state (isa.dx12:dx12-value "D3D12_RESOURCE_STATE_UNORDERED_ACCESS")))
    (declare (type (unsigned-byte 64) cmd uav) (type (unsigned-byte 32) uav-state))
    (when (or (= uav 0) (= cmd 0))
      (return-from mx-dx12-window-bind 0))
    (unless (= *mx-dx12-window-state* uav-state)
      (isa.dx12:host-dx12-cmd-resource-barrier-transition cmd uav *mx-dx12-window-state* uav-state #xFFFFFFFF)
      (setq *mx-dx12-window-state* uav-state))
    (isa.dx12:host-dx12-cmd-set-graphics-root-unordered-access-view
     cmd (+mx-dx12-uav-root+) *mx-dx12-window-va*)
    1))

(defun mx-dx12-bind-bank0 (p g e root stage)
  "Stage constant bank 0 (constant buffer E of G) into upload offset, patch its storage-buffer descriptors for
   STAGE, and bind it to graphics root slot ROOT -> 1 or 0."
  (declare (type present:present p) (type gfx g)
           (type (unsigned-byte 32) e root stage))
  (let* ((addr (gfx-ref g constant-buffer e address))
         (csz (min #x10000 (gfx-ref g constant-buffer e size))))
    (declare (type (unsigned-byte 64) addr) (type (unsigned-byte 32) csz))
    (if (or (= addr 0) (= csz 0))
        (let ((zoff (present::present-zero-cbv p)))
          (declare (type (unsigned-byte 32) zoff))
          (when (= zoff #xFFFFFFFF) (return-from mx-dx12-bind-bank0 0))
          (present:present-bind-cbv root zoff)
          1)
        (let ((off (present:present-reserve-upload p (gfx-align-up-u32 csz 256) 256 0)))
          (declare (type (unsigned-byte 32) off))
          (when (= off #xFFFFFFFF) (return-from mx-dx12-bind-bank0 0))
          (if (= (present::present-guest-put off addr csz) 1)
              (progn
                (loop for k from (logand csz (lognot 3)) below (gfx-align-up-u32 csz 256) by 4
                      do (present:present-put32 (wrap 32 (+ off k)) 0))
                (when (= (mx-dx12-window-stage p off addr csz stage) 0)
                  (return-from mx-dx12-bind-bank0 0))
                (present:present-bind-cbv root off)
                1)
              (let ((zoff (present::present-zero-cbv p)))
                (declare (type (unsigned-byte 32) zoff))
                (when (= zoff #xFFFFFFFF) (return-from mx-dx12-bind-bank0 0))
                (present:present-bind-cbv root zoff)
                1))))))

(defun mx-dx12-bind-constants-window (p g mask0 mask1)
  "Bind VS/PS constant buffers in G, mapping driver-bank storage buffers through the DX12 UAV window."
  (declare (type present:present p) (type gfx g) (type (unsigned-byte 64) mask0 mask1))
  (setq *mx-dx12-window-cursor* 0)
  (if (and (= (present:present-bind-constants p g 0 (+mx-dx12-cb-banks+) (logand mask0 (lognot 1)) 0) 1)
           (= (present:present-bind-constants p g (* 18 4) (+mx-dx12-cb-banks+) (logand mask1 (lognot 1)) 15) 1)
           (= (if (/= (logand mask0 1) 0) (mx-dx12-bind-bank0 p g 0 0 0) 1) 1)
           (= (if (/= (logand mask1 1) 0) (mx-dx12-bind-bank0 p g (* 18 4) 15 1) 1) 1)
           (= (mx-dx12-window-bind p) 1))
      1 0))

(defun present::present-gpu-open (p)
  (declare (type present:present p))
  (present:texcache-reset)
  (setq *mx-dx12-sync-gen* 1 *mx-dx12-last-image* 0 *mx-dx12-dummy* 0)
  (when (/= *mx-dx12-window* 0)
    (isa.dx12:host-dx12-release *mx-dx12-window*)
    (setq *mx-dx12-window* 0 *mx-dx12-window-va* 0))
  (let* ((dev (present:pr-device p))
         (heap (isa.dx12:dx12-value "D3D12_HEAP_TYPE_DEFAULT"))
         (flags (isa.dx12:dx12-value "D3D12_RESOURCE_FLAG_ALLOW_UNORDERED_ACCESS"))
         (state (isa.dx12:dx12-value "D3D12_RESOURCE_STATE_COMMON"))
         (w (isa.dx12:host-dx12-create-committed-buffer
             dev heap (+mx-dx12-window-bytes+) flags state)))
    (declare (type (unsigned-byte 64) dev heap flags state w))
    (when (/= w 0)
      (setq *mx-dx12-window* w
            *mx-dx12-window-va* (isa.dx12:host-dx12-resource-gpu-virtual-address w)
            *mx-dx12-window-state* state)))
  (multiple-value-bind (rs saved) (present:present-dx12-build-gfx-root-sig p (+mx-dx12-cb-banks+) 20)
    (declare (type (unsigned-byte 64) rs saved))
    (setq *mx-dx12-root-sig* rs *mx-dx12-saved-root-sig* saved))
  (mx-dx12-comp-open)
  nil)

(defun present::present-gpu-close (p)
  (declare (type present:present p))
  (mx-dx12-comp-close)
  (present:present-dx12-gpu-teardown p *mx-dx12-root-sig* *mx-dx12-saved-root-sig*)
  (when (/= *mx-dx12-window* 0)
    (isa.dx12:host-dx12-release *mx-dx12-window*))
  (when (/= *mx-dx12-dummy* 0)
    (present:present-target-free *mx-dx12-dummy*))
  (setq *mx-dx12-sync-gen* 1 *mx-dx12-last-image* 0 *mx-dx12-dummy* 0
        *mx-dx12-window* 0 *mx-dx12-window-va* 0 *mx-dx12-window-state* 0
        *mx-dx12-root-sig* 0 *mx-dx12-saved-root-sig* 0)
  nil)

;;; ---- SM53 / SM86 -> DXIL translation & program cache --------------------------------------------------------

(defun mx-dx12-load (x stage a b half)
  "load stage program B (and VertexA A) into X (SPH v3 on SM53, v4 on SM86) -> 1 or 0 on refusal/unmapped"
  (declare (type (unsigned-byte 8) stage) (type (unsigned-byte 64) a b) (type (unsigned-byte 32) half))
  (let ((k (if (= a 0) 0 1)) (code (isel::mxdxil-code x)) (ent (isel::mxdxil-part-entry x)) (end (isel::mxdxil-part-end x)))
    (declare (type (unsigned-byte 32) k))
    (isel::mx-dx12-sm53
     (if (= (mxgfx-sph-prepare a b *mx-dx12-sph-a* *mx-dx12-sph-b* *mx-dx12-sph* stage (isel::mxdxil-iface x)
                               (isel::mxdxil-in-map x) (isel::mxdxil-in-scale x) (isel::mxdxil-out-word x)
                               (isel::mxdxil-out-reg x)) 0)
         0
         (progn (unless (= a 0) (mx-load-shader-part a code ent end 0 0 half))
                (mx-load-shader-part b code ent end k (* k half) half)
                (setf (isel::mxdxil-parts x) (+ k 1)) 1))
     (if (or (/= (mx-sph4-read b *mx-dx12-sph4-b*) 0) (/= (mx-load-code128 b code (* k half) half) 0)
             (and (= a 0) (= (isel::mxdxil-setup-sph4 x *mx-dx12-sph4-b* stage 1) 0))
             (and (/= a 0) (or (/= (mx-sph4-read a *mx-dx12-sph4-a*) 0) (/= (mx-load-code128 a code 0 half) 0)
                               (= (isel::mxdxil-setup-dual-vs x *mx-dx12-sph4-a* 0 half *mx-dx12-sph4-b* half (* 2 half)) 0))))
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
                (progn (setq h (present:host-dx12p-shader-make (isel::mxdxil-words x) len))
                       (if (= h 0) (setf (isel::mxdxil-why x) 254) (present:present-register-shader h len nil)))))))
    (let* ((k (if (= a 0) 0 1))
           (wa (if (= a 0) 0 (mxgfx-part-words 0 (aref (isel::mxdxil-part-last x) 0))))
           (wb (if (= (isel::mxdxil-why x) 255) (isel::mx-dx12-sm53 20 32)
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
  "cached or newly translated DX12 shader handle for STAGE of *MX-GFX* -> handle or 0"
  (declare (type (unsigned-byte 8) stage) (type (unsigned-byte 32) base-key) (type (unsigned-byte 64) tex-types))
  (let* ((gfx *mx-gfx*) (b (gs program stage identity)) (a (gs program stage prefix)))
    (declare (type (unsigned-byte 64) b a))
    (present::progs-resolve b a stage (mxgfx-prog-key stage base-key tex-types) mxgfx-program-hash
                            (mx-dx12-translate stage a b base-key tex-types)
                            *mx-dx12-mask* *mx-dx12-entry* (isel::mxdxil-why *mx-dx12-xl*) mx-dx12-unshaded)))

;;; ---- render targets, clears, and guest writeback ---------------------------------------------------------------

(defun mx-dx12-target-bpp (mxfmt depth-p)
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
          (flet ((frame () (present:present-frame p)) (flush () (present:present-flush p)))
            (macrolet ((wb-pass (max-t hbpp plane &body body)
                         `(mxgfx-do-wb-pixels (w ,max-t img w h ,hbpp ,plane gva bpp wb bh bd linear-p
                                               dst px frame present:host-dx12p-read-image-rect flush present:present-wait)
                            ,@body)))
              (if depth-p
                  (let ((d32f (= dxgifmt (isa.dx12:dx12-value "DXGI_FORMAT_D32_FLOAT_S8X24_UINT"))))
                    (multiple-value-bind (zcode d-hbpp s-hbpp) (mxgfx-depth-wb-info mxfmt)
                      (declare (type (unsigned-byte 32) zcode d-hbpp s-hbpp))
                      (when (> d-hbpp 0)
                        (wb-pass (max 1 (min h (floor (+mx-dx12-writeback-size+)
                                                      (max 1 (* d-hbpp (max 1 w))))))
                                 d-hbpp 0
                          (mxgfx-wb-depth-texel zcode dst (present:host-dx12p-get (* d-hbpp px) d-hbpp) d32f)))
                      (when (> s-hbpp 0)
                        (wb-pass (max 1 (min h (floor (+mx-dx12-writeback-size+)
                                                      (max 1 (* 1 (max 1 w))))))
                                 1 1
                          (mxgfx-wb-stencil-texel zcode dst (present:host-dx12p-get px 1)))))
                    (present:rtcache-finish-writeback slot gva))
                  (let* ((xfm (isa.dx12:dx12-format-transform mxfmt :color))
                         (max-t (max 1 (min h (floor (+mx-dx12-writeback-size+)
                                                     (max 1 (* bpp (max 1 w))))))))
                    (declare (type (unsigned-byte 32) xfm max-t))
                    (when (and (/= bpp 0) (/= xfm 1))
                      (wb-pass max-t bpp 0 (mxgfx-wb-color-texel bpp xfm present:host-dx12p-get dst (* bpp px)))
                      (present:rtcache-finish-writeback slot gva))))))))))
  nil)

(defun mx-dx12-sync-targets (p gva bytes)
  (declare (type present:present p) (type (unsigned-byte 64) gva bytes))
  (when (/= (present:pr-open p) 0)
    (present:do-rtcache-overlapping (i gva bytes :dirty-only t) (mx-dx12-writeback-slot p i)))
  nil)

(defun mx-dx12-before-read (gva bytes)
  (declare (type (unsigned-byte 64) gva bytes))
  (when present:*present* (mx-dx12-sync-targets present:*present* gva bytes)) nil)

(defun mx-dx12-flush-targets (p)
  "Flush pending DX12 commands; dirty render targets stay cached and are written back before guest-memory reads or
   eviction."
  (declare (type present:present p))
  (when (/= (present:pr-open p) 0) (present:present-flush p)) nil)

(defun mx-dx12-wrote (gva bytes)
  (declare (type (unsigned-byte 64) gva bytes))
  (present:present-invalidate-targets gva bytes))

(defun mx-dx12-target-at (address)
  (declare (type (unsigned-byte 64) address))
  (present:rtcache-at address))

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

(defun mx-dx12-clear (p ch)
  "execute a Maxwell 3D clear event on the DX12 presenter, omitting targets outside the GPU address space"
  (declare (type present:present p) (type (unsigned-byte 32) ch))
  (when (dev.gpu.nvgpu::mx-render-on-p ch)
    (let ((pg *mx-dx12-gfx*))
      (present::present-copy-gfx pg *mx-gfx*)
      (dotimes (i 8) (unless (mx-dx12-valid-va-p (gfx-ref pg attachment i address)) (setf (gfx-ref pg attachment i address) 0)))
      (unless (mx-dx12-valid-va-p (gfx-ref pg depth-attachment address)) (setf (gfx-ref pg depth-attachment address) 0))
      (let ((img (present:present-clear p pg)))
        (declare (type (unsigned-byte 32) img))
        (unless (= img 0) (setq *mx-dx12-last-image* img)))))
  nil)

;;; ---- textures and samplers (t0..t19, s0..s19) ---------------------------------------------------------------

(defun mx-dx12-tex-refuse (gfx u why)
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

(defun mx-dx12-tex-dxf (code comps &optional (srgb 0))
  "resolve host DXGI format for guest texture CODE / TIC COMPS with optional SRGB flag"
  (declare (type (unsigned-byte 32) code comps) (type (unsigned-byte 8) srgb))
  (let* ((dxf0 (case comps
                 ((#x29 #x2A #x2B) (isa.dx12:dx12-value "DXGI_FORMAT_D24_UNORM_S8_UINT"))
                 (#x2F (isa.dx12:dx12-value "DXGI_FORMAT_D32_FLOAT"))
                 (#x30 (isa.dx12:dx12-value "DXGI_FORMAT_D32_FLOAT_S8X24_UINT"))
                 (#x3A (isa.dx12:dx12-value "DXGI_FORMAT_D16_UNORM"))
                 (otherwise (isa.dx12:dx12-format-of code :texture))))
         (sdxf (if (/= srgb 0) (isa.dx12:dx12-srgb-format dxf0) 0)))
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
            (cond (ds-repack (present:present-put32 uoff (mxgfx-ds-repack-bits comps (mxgfx-read32 src))))
                  ((= xfm 1)
                   (macrolet ((rd (bytes off)
                                `(,(ecase bytes (1 'mxgfx-read8) (2 'mxgfx-read16) (4 'mxgfx-read32) (8 'mxgfx-read64))
                                  (wrap 64 (+ src ,off))))
                              (wr (bytes off val)
                                (if (= bytes 8)
                                    `(let ((v64 ,val))
                                       (when (<= (+ ,off 4) copy-bpp) (present:present-put32 (wrap 32 (+ uoff ,off)) (ldb (byte 32 0) v64)))
                                       (when (<= (+ ,off 8) copy-bpp) (present:present-put32 (wrap 32 (+ uoff ,off 4)) (ldb (byte 32 32) v64))))
                                    `(when (<= (+ ,off ,bytes) copy-bpp)
                                       (,(ecase bytes (1 'present:present-put8) (2 'present:present-put16) (4 'present:present-put32))
                                        (wrap 32 (+ uoff ,off)) ,val)))))
                     (isa.dx12:dx12-repack code :texture rd wr)))
                  (t (mxgfx-bswap-copy copy-bpp xfm present:present-put8 mxgfx-read8 uoff src))))))))
  nil)

(defstruct (mx-dx12-tex (:conc-name mxt-))
  (gva 0 :type (unsigned-byte 64)) (layer-stride 0 :type (unsigned-byte 64))
  (level-off 0 :type (unsigned-byte 64)) (level-gva 0 :type (unsigned-byte 64))
  (code 0 :type (unsigned-byte 32)) (comps 0 :type (unsigned-byte 32)) (w 0 :type (unsigned-byte 32))
  (h 0 :type (unsigned-byte 32)) (d 0 :type (unsigned-byte 32)) (bh 0 :type (unsigned-byte 32))
  (bd 0 :type (unsigned-byte 32)) (pitch 0 :type (unsigned-byte 32)) (xfm 0 :type (unsigned-byte 32))
  (copy-bpp 0 :type (unsigned-byte 32)) (gbytes 0 :type (unsigned-byte 32)) (lw 0 :type (unsigned-byte 32))
  (lh 0 :type (unsigned-byte 32)) (lwb 0 :type (unsigned-byte 32)) (lrows 0 :type (unsigned-byte 32))
  (lbh 0 :type (unsigned-byte 32)) (lbd 0 :type (unsigned-byte 32)) (lpitch 0 :type (unsigned-byte 32))
  (bl 0 :type (unsigned-byte 8)) (ds-repack 0 :type (unsigned-byte 8)) (st-off 0 :type (signed-byte 32)))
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
           (mxgfx-put-bl-slice present:present-put32 present:present-put8 at gva lwb lrows z count lrows (mxt-lbh x) (mxt-lbd x)))
          (t (mxgfx-put-linear-slice present:present-put32 present:present-put8 at gva z count lrows lwb (mxt-lpitch x)))))
  nil)

(defun present::present-texture-stencil-put (at layer level z count)
  (declare (type (unsigned-byte 32) at layer level z count) (ignore layer level))
  (let ((x *mx-dx12-tex*))
    (mxgfx-put-stencil-slice present:present-put8 at (mxt-level-gva x) z count (mxt-lw x) (mxt-lh x) (mxt-gbytes x)
                             (mxt-lwb x) (mxt-lrows x) (mxt-lpitch x) (/= (mxt-bl x) 0) (mxt-lbh x) (mxt-lbd x) (mxt-st-off x)))
  nil)

(defun mx-dx12-texture-fetch (p u)
  "resolve or upload guest texture unit U from already-derived *MX-GFX* state -> DX12 image id, or 0"
  (declare (type present:present p) (type (unsigned-byte 32) u))
  (let ((gfx *mx-gfx*))
    (when (= (gs texture u address) 0)
      (return-from mx-dx12-texture-fetch (mx-dx12-dummy-image p)))
    (multiple-value-bind (d3 is-cube) (mxgfx-tex-shape (gs texture u kind))
      (let* ((code (gs texture u format)) (raw-d (gs texture u depth)) (d (if d3 raw-d 1))
             (layers (mxgfx-tex-layers d3 is-cube raw-d)) (comps (mxgfx-tex-comps code))
             (ds-repack (mxgfx-ds-repack-p comps)) (srgb-bit (if (/= (gs texture u srgb) 0) 1 0))
             (host-dxf (mx-dx12-tex-dxf code comps srgb-bit))
             (xfm (if ds-repack 1 (isa.dx12:dx12-format-transform code :texture)))
             (w (gs texture u width)) (h (gs texture u height))
             (levels (gpu-tex-levels w h d is-cube (gs texture u levels)))
             (wb (mx-tex-row-bytes comps w)) (rows (mx-tex-block-rows comps h))
             (bl (= (gs texture u layout) (gfx-code texture-layout block-linear)))
             (tile (gs texture u tile-mode)) (bh (logand tile 15)) (bd (ash tile -4))
             (pitch (gs texture u pitch)) (gva (gs texture u address))
             (layer-stride (if (or (= host-dxf 0) (= w 0) (= h 0) (= wb 0) (= rows 0))
                               0 (mxgfx-tex-layer-bytes comps w h d levels bl pitch bh bd)))
             (size (* (wrap 64 layers) layer-stride)) (gbytes (if (= w 0) 0 (floor wb w)))
             (d32s8 (= host-dxf (isa.dx12:dx12-value "DXGI_FORMAT_D32_FLOAT_S8X24_UINT")))
             (copy-bpp (if ds-repack 4 (if (/= xfm 0) (if d32s8 4 (isa.dx12:dx12-format-host-bytes code :texture)) 0)))
             (st-off (mxgfx-stencil-offset comps))
             (has-st (if (and (/= st-off -1) (or (= host-dxf (isa.dx12:dx12-value "DXGI_FORMAT_D24_UNORM_S8_UINT")) d32s8)) 1 0))
             (host-wb (if (/= xfm 0) (* w copy-bpp) wb)))
        (declare (type (unsigned-byte 32) code raw-d d layers xfm host-dxf comps w h levels wb rows tile bh bd pitch gbytes copy-bpp host-wb)
                 (type (unsigned-byte 8) srgb-bit has-st) (type (signed-byte 32) st-off)
                 (type (unsigned-byte 64) gva layer-stride size))
        (cond ((or (not (mx-dx12-valid-va-p gva)) (= host-dxf 0) (= w 0) (= h 0) (= wb 0) (= rows 0) (= size 0)
                   (> size (- +mxgfx-va-limit+ gva)) (and (/= xfm 0) (or (= gbytes 0) (= copy-bpp 0))))
               (return-from mx-dx12-texture-fetch (mx-dx12-tex-refuse gfx u 0)))
              ((and is-cube (or (/= w h) (/= raw-d 1))) (return-from mx-dx12-texture-fetch (mx-dx12-tex-refuse gfx u 1)))
              ((not (present:present-tex-slice-fits-p host-wb rows w h has-st)) (return-from mx-dx12-texture-fetch (mx-dx12-tex-refuse gfx u 2))))
        (when (and (= (gs texture u kind) (gfx-code texture-kind d2))
                   (= d 1) (= layers 1) (= levels 1))
          (let* ((rc present:*rtcache*)
                 (slot (present:rtcache-find-match gva w h host-dxf)))
            (declare (type (unsigned-byte 32) slot))
            (when (< slot (array-dimension (present:rtc-image rc) 0))
              (let ((rt (aref (present:rtc-image rc) slot)))
                (declare (type (unsigned-byte 32) rt))
                (when (and (/= rt 0)
                           (= (aref (present:rtc-depth-p rc) slot) 0)
                           (= (aref (present:rtc-layout rc) slot) (gs texture u layout))
                           (= (aref (present:rtc-pitch rc) slot) pitch)
                           (= (aref (present:rtc-tile-mode rc) slot) tile)
                           (not (present:rtcache-attached-p gfx rt)))
                  (return-from mx-dx12-texture-fetch rt))))))
        (mx-dx12-sync-targets p gva size)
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
                                                (mxgfx-tex-dim-kind d3 is-cube) has-st)
              (declare (type (unsigned-byte 32) ok) (type (unsigned-byte 8) why))
              (when (= ok 0) (return-from mx-dx12-texture-fetch (mx-dx12-tex-refuse gfx u why))))
            (present:texcache-set-check-serial i *mx-dx12-sync-gen*)
            (present:texcache-set-hash i (if (<= size (* 4 1024 1024)) (mxgfx-bytes-hash gva size) 0))
            (setq *mx-dx12-tex-made* (+ *mx-dx12-tex-made* 1)))
          (present::texcache-image i))))))

(defun mx-dx12-texture-at (p ch u handle)
  "resolve or upload guest texture unit U from HANDLE -> DX12 image id, or 0"
  (declare (type present:present p) (type (unsigned-byte 32) ch u handle))
  (when (= (mx-derive-texture ch u handle) 0)
    (return-from mx-dx12-texture-at 0))
  (mx-dx12-texture-fetch p u))

(defun mx-dx12-stage-tex-key (ch stage entry)
  "packed 2-bit per-unit integer texture numeric kind (1=uint, 2=sint) for active units of STAGE in ENTRY"
  (declare (type (unsigned-byte 32) ch entry) (type (unsigned-byte 8) stage))
  (let ((gfx *mx-gfx*))
    (mx-pack-stage-tex-key (stage u word (present::progs-unit entry u) (if (= stage (gfx-code shade-stage vertex)) 32 0))
      (let ((flags (ldb (byte 8 16) word)) (dim (ldb (byte 8 24) word)))
        (declare (type (unsigned-byte 32) flags dim))
        (if (or (and (logtest flags +shade-sample-array+) (/= dim (gfx-code shade-dim dim-2d)))
                (= (mx-derive-texture ch u (mxgfx-unit-handle gfx ch stage (present::progs-unit-bindless entry u) word)) 0))
            0
            (let* ((code (gs texture u format)) (comps (mxgfx-tex-comps code))
                   (tdxf (present:rtcache-host-fmt (present:rtcache-at (gs texture u address))))
                   (dxf (if (and (or (= comps #x0D) (= comps #x0E)) (= tdxf (isa.dx12:dx12-value "DXGI_FORMAT_D24_UNORM_S8_UINT")))
                            tdxf (mx-dx12-tex-dxf code comps))))
              (declare (type (unsigned-byte 32) code comps tdxf dxf))
              (if (and (/= (present:present-stencil-srv-format dxf) 0) (mxgfx-reads-stencil-p gfx u comps))
                  1 (mxgfx-texfmt-num-kind code))))))))

(defun mx-dx12-unit (p ch stage entry u word)
  "resolve unit U for program ENTRY (STAGE) into *PRESENT-UNITS* -> 0 or refusal reason (7)"
  (declare (type present:present p) (type (unsigned-byte 32) ch entry u word) (type (unsigned-byte 8) stage))
  (let* ((gfx *mx-gfx*) (flags (ldb (byte 8 16) word)) (dim (ldb (byte 8 24) word))
         (shadow (logtest flags +shade-sample-shadow+)) (is-array (logtest flags +shade-sample-array+))
         (image (if (and is-array (/= dim (gfx-code shade-dim dim-2d))) 0
                    (mx-dx12-texture-at p ch u (mxgfx-unit-handle gfx ch stage (present::progs-unit-bindless entry u) word)))))
    (declare (type (unsigned-byte 32) flags dim image))
    (when (= image 0) (return-from mx-dx12-unit 7))
    (multiple-value-bind (d3 is-cube) (mxgfx-tex-shape (gs texture u kind))
      (let* ((code (gs texture u format)) (comps (mxgfx-tex-comps code))
             (host-dxf (if (= image *mx-dx12-dummy*)
                           (isa.dx12:dx12-value "DXGI_FORMAT_R8G8B8A8_UNORM")
                           (mx-dx12-tex-dxf code comps (if (/= (gs texture u srgb) 0) 1 0))))
             (tdxf (present:rtcache-host-fmt image))
             (base-dxf (if (and (/= tdxf 0) (isa.dx12:dx12-depth-format-p tdxf)) tdxf host-dxf))
             (depth (isa.dx12:dx12-depth-format-p base-dxf))
             (st-dxf (present:present-stencil-srv-format base-dxf))
             (reads-st (and depth (/= st-dxf 0) (mxgfx-reads-stencil-p gfx u comps)))
             (int-p (if (or reads-st (/= (mxgfx-texfmt-num-kind code) 0)) 1 0))
             (mapping (if depth
                          (mxgfx-map-swizzle gfx u s isa.dx12:dx12-shader-component-mapping
                            (mxgfx-depth-swizzle-component s (mxgfx-stencil-component comps) reads-st))
                          (present:present-dx12-tex-swizzle code gfx u)))
             (levels (gpu-tex-levels (gs texture u width) (gs texture u height) (gs texture u depth) is-cube (gs texture u levels))))
        (declare (type (unsigned-byte 8) int-p) (type (unsigned-byte 32) code comps host-dxf tdxf base-dxf st-dxf mapping levels))
        (if (or (and shadow (or (not depth) (/= int-p 0))) (not (mxgfx-unit-dim-ok-p d3 is-cube is-array dim)))
            7
            (let* ((fc (if shadow 1 0))
                   (srv (present:present-srv image (if reads-st st-dxf base-dxf) (mxgfx-tex-view-type d3 is-cube is-array) mapping levels))
                   (smp (mxgfx-with-clamped-sampler gfx u fc int-p
                          (present:present-sampler p gfx u (if (/= int-p 0) 0 fc) (mxgfx-tsc-sampler-key fc int-p *mx-tsc*)))))
              (declare (type (unsigned-byte 8) fc) (type (unsigned-byte 32) srv smp))
              (if (or (= srv 0) (= smp 0)) 7 (progn (present:present-unit-bind u srv smp) 0))))))))

(defun mx-dx12-units (p ch)
  "resolve all active VS/PS texture units for the current draw -> 0 or refusal reason"
  (declare (type present:present p) (type (unsigned-byte 32) ch))
  (let ((e0 (aref *mx-dx12-entry* 0)) (e1 (aref *mx-dx12-entry* 1)))
    (declare (type (unsigned-byte 32) e0 e1))
    (present:present-units-unbind)
    (dotimes (u 20 0)
      (let* ((w0 (present::progs-unit e0 u)) (vs-p (/= w0 #xFFFFFFFF)) (w (if vs-p w0 (present::progs-unit e1 u))))
        (declare (type (unsigned-byte 32) w0 w))
        (if (= w #xFFFFFFFF)
            (present:present-unit-bind u 0 0)
            (let ((why (mx-dx12-unit p ch (if vs-p (gfx-code shade-stage vertex) (gfx-code shade-stage fragment)) (if vs-p e0 e1) u w)))
              (declare (type (unsigned-byte 32) why))
              (unless (= why 0) (return-from mx-dx12-units why))))))))

;;; ---- constant buffers, vertex/index inputs, and draw ----------------------------------------------------------

(defun present::present-guest-put (at address bytes)
  (declare (type (unsigned-byte 32) at bytes) (type (unsigned-byte 64) address))
  (if (mx-dx12-valid-va-p address) (progn (mxgfx-guest-put present:present-put32 present:present-put8 at address bytes) 1) 0))

(defun present::present-guest-get (address bytes)
  (declare (type (unsigned-byte 64) address) (type (unsigned-byte 32) bytes))
  (if (mx-dx12-valid-va-p address)
      (let ((s present::*present-guest-scratch*))
        (dotimes (k bytes 1) (setf (aref s k) (mxgfx-read8 (wrap 64 (+ address k))))))
      0))

(defun present::present-draw-bind (p g)
  "bind constant buffers in the GPU address space for VS (root 0..14) and PS (root 15..29) and the UAV window"
  (declare (type present:present p) (type gfx g))
  (dotimes (e 90)
    (let ((addr (gfx-ref g constant-buffer e address)))
      (setf (gfx-ref g constant-buffer e size)
            (if (mx-dx12-valid-va-p addr) (mxgfx-clamp-span addr (gfx-ref g constant-buffer e size)) 0))))
  (if (= (mx-dx12-bind-constants-window p g (aref *mx-dx12-mask* 0) (aref *mx-dx12-mask* 1)) 1)
      1 0))

(defun mx-dx12-targets-in-space (gfx)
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
  (let* ((gfx *mx-gfx*) (vs 0) (ps 0))
    (declare (type (unsigned-byte 64) vs ps))
    (flet ((resolve-stage (stage base-key slot)
             (declare (type (unsigned-byte 8) stage) (type (unsigned-byte 32) base-key slot))
             (let ((prog (mx-dx12-program stage base-key 0)))
               (declare (type (unsigned-byte 64) prog))
               (when (= prog 0) (return-from resolve-stage 0))
               (let ((tk (mx-dx12-stage-tex-key ch stage (aref *mx-dx12-entry* slot))))
                 (declare (type (unsigned-byte 64) tk))
                 (if (= tk 0) prog (mx-dx12-program stage base-key tk))))))
      (setq vs (resolve-stage (gfx-code shade-stage vertex) (ldb (byte 32 0) (mxgfx-attr-types gfx)) 0))
      (when (= vs 0) (return-from mx-dx12-draw nil))
      (setq ps (resolve-stage (gfx-code shade-stage fragment) (mxgfx-bound-rt-types gfx) 1))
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

;;; ---- NVN2 compute dispatch (SM86 -> DXIL -> Direct3D 12) ------------------------------------------------------

(defconstant +mx-dx12-comp-c0-magic+ #x4E564E32)
(defconstant +mx-dx12-comp-progs+ 128)
(defconstant +mx-dx12-comp-slots+ 20)
(defconstant +mx-dx12-comp-u0-bytes+ (* 128 1024 1024))
(defconstant +mx-dx12-comp-u1-bytes+ (* 128 1024 1024))
(defconstant +mx-dx12-comp-rb-bytes+ (* 128 1024 1024))
(defconstant +mx-dx12-comp-cbuf-size+ 8448)

(declaim (type (unsigned-byte 64) *mx-dx12-comp-rs* *mx-dx12-comp-u0* *mx-dx12-comp-u0-va*
               *mx-dx12-comp-u1* *mx-dx12-comp-u1-va* *mx-dx12-comp-rb*)
         (type (unsigned-byte 32) *mx-dx12-comp-u0-state* *mx-dx12-comp-u1-state*
               *mx-dx12-comp-prog-n* *mx-dx12-comp-refused*
               *mx-dx12-comp-c0-up* *mx-dx12-comp-b1-up* *mx-dx12-comp-tex-mask*
               *mx-dx12-comp-scratch-word* *mx-dx12-comp-img-on*
               *mx-dx12-comp-img-win* *mx-dx12-comp-img-copy* *mx-dx12-comp-img-up*
               *mx-dx12-comp-img-w* *mx-dx12-comp-img-h* *mx-dx12-comp-img-flags*
               *mx-dx12-comp-img-wb* *mx-dx12-comp-img-code*)
         (type (unsigned-byte 64) *mx-dx12-comp-img-gva* *mx-dx12-comp-img-size*)
         (type (simple-array (unsigned-byte 64) (128)) *mx-dx12-comp-prog-code* *mx-dx12-comp-prog-shader*
               *mx-dx12-comp-prog-pso*)
         (type (simple-array (unsigned-byte 32) (128)) *mx-dx12-comp-prog-bytes* *mx-dx12-comp-prog-tx*
               *mx-dx12-comp-prog-ty* *mx-dx12-comp-prog-tz* *mx-dx12-comp-prog-len*
               *mx-dx12-comp-prog-tex-used* *mx-dx12-comp-prog-img-tw*)
         (type (simple-array (unsigned-byte 32) (2560)) *mx-dx12-comp-prog-tex-word*)
         (type (simple-array (unsigned-byte 8) (2560)) *mx-dx12-comp-prog-tex-dim* *mx-dx12-comp-prog-tex-flags*
               *mx-dx12-comp-prog-tex-need-smp* *mx-dx12-comp-prog-tex-need-cmp*)
         (type (simple-array (unsigned-byte 32) (20)) *mx-dx12-comp-srvs* *mx-dx12-comp-smps*)
         (type (simple-array (unsigned-byte 8) (16)) *mx-dx12-comp-ssbo-on*)
         (type (simple-array (unsigned-byte 64) (16)) *mx-dx12-comp-ssbo-gva* *mx-dx12-comp-ssbo-total*)
         (type (simple-array (unsigned-byte 32) (16)) *mx-dx12-comp-ssbo-win* *mx-dx12-comp-ssbo-copy*
               *mx-dx12-comp-ssbo-up*)
         (type (simple-array (unsigned-byte 8) (65536)) *mx-dx12-comp-copy-buf*))
(defparameter *mx-dx12-comp-rs* 0)
(defparameter *mx-dx12-comp-u0* 0)
(defparameter *mx-dx12-comp-u0-va* 0)
(defparameter *mx-dx12-comp-u0-state* 0)
(defparameter *mx-dx12-comp-u1* 0)
(defparameter *mx-dx12-comp-u1-va* 0)
(defparameter *mx-dx12-comp-u1-state* 0)
(defparameter *mx-dx12-comp-rb* 0)
(defparameter *mx-dx12-comp-prog-n* 0)
(defparameter *mx-dx12-comp-refused* 0)
(defparameter *mx-dx12-comp-c0-up* 0)
(defparameter *mx-dx12-comp-b1-up* 0)
(defparameter *mx-dx12-comp-tex-mask* 0)
(defparameter *mx-dx12-comp-scratch-word* 0)
(defparameter *mx-dx12-comp-img-on* 0)
(defparameter *mx-dx12-comp-img-gva* 0)
(defparameter *mx-dx12-comp-img-size* 0)
(defparameter *mx-dx12-comp-img-win* 0)
(defparameter *mx-dx12-comp-img-copy* 0)
(defparameter *mx-dx12-comp-img-up* 0)
(defparameter *mx-dx12-comp-img-w* 0)
(defparameter *mx-dx12-comp-img-h* 0)
(defparameter *mx-dx12-comp-img-flags* 0)
(defparameter *mx-dx12-comp-img-wb* 0)
(defparameter *mx-dx12-comp-img-code* 0)
(defparameter *mx-dx12-comp-prog-code* (make-array 128 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mx-dx12-comp-prog-bytes* (make-array 128 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-comp-prog-tx* (make-array 128 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-comp-prog-ty* (make-array 128 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-comp-prog-tz* (make-array 128 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-comp-prog-shader* (make-array 128 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mx-dx12-comp-prog-pso* (make-array 128 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mx-dx12-comp-prog-len* (make-array 128 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-comp-prog-tex-used* (make-array 128 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-comp-prog-img-tw* (make-array 128 :element-type '(unsigned-byte 32) :initial-element #xFFFFFFFF))
(defparameter *mx-dx12-comp-prog-tex-word* (make-array 2560 :element-type '(unsigned-byte 32) :initial-element #xFFFFFFFF))
(defparameter *mx-dx12-comp-prog-tex-dim* (make-array 2560 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *mx-dx12-comp-prog-tex-flags* (make-array 2560 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *mx-dx12-comp-prog-tex-need-smp* (make-array 2560 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *mx-dx12-comp-prog-tex-need-cmp* (make-array 2560 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *mx-dx12-comp-srvs* (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-comp-smps* (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-comp-ssbo-on* (make-array 16 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *mx-dx12-comp-ssbo-gva* (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mx-dx12-comp-ssbo-total* (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mx-dx12-comp-ssbo-win* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-comp-ssbo-copy* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-comp-ssbo-up* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-dx12-comp-copy-buf* (make-array 65536 :element-type '(unsigned-byte 8) :initial-element 0))
(defvar *mx-dx12-comp-gfx* (make-gfx))

(defun mx-dx12-comp-refuse (why)
  (declare (type (unsigned-byte 32) why))
  (setq *mx-dx12-comp-refused* (+ *mx-dx12-comp-refused* 1))
  (when (= *mx-dx12-comp-refused* 1)
    (say 0 "maxwell dx12: a compute dispatch was refused (reason " (udec why) ")"))
  0)

(defun mx-dx12-comp-root-sig (p)
  "create the compute root signature (b0/b1 CBV, u0/u1 UAV, t0..t19 SRV, s0..s19 sampler)"
  (declare (type present:present p))
  (let ((ar (present:pr-arena p)))
    (isa.dx12:dx12a-reset ar)
    (let* ((params (isa.dx12:dx12-alloc ar "Dx12RootParamDesc" 6))
           (srv-range (isa.dx12:dx12-alloc ar "Dx12DescriptorRangeDesc"))
           (smp-range (isa.dx12:dx12-alloc ar "Dx12DescriptorRangeDesc"))
           (desc (isa.dx12:dx12-alloc ar "Dx12RootSignatureDesc")))
      (declare (type (unsigned-byte 64) params srv-range smp-range desc))
      (when (/= (isa.dx12:dx12a-overflow ar) 0)
        (isa.dx12:dx12a-reset ar)
        (return-from mx-dx12-comp-root-sig 0))
      (dotimes (i 2)
        (isa.dx12:dx12-set ar "Dx12RootParamDesc" (isa.dx12:dx12-elt "Dx12RootParamDesc" params i)
                           :parameter-type 2
                           :shader-visibility (isa.dx12:dx12-value "D3D12_SHADER_VISIBILITY_ALL")
                           :ranges 0 :num-ranges 0 :shader-register i :register-space 0 :num-32bit-values 0))
      (dotimes (i 2)
        (isa.dx12:dx12-set ar "Dx12RootParamDesc" (isa.dx12:dx12-elt "Dx12RootParamDesc" params (+ i 2))
                           :parameter-type (isa.dx12:dx12-value "D3D12_ROOT_PARAMETER_TYPE_UAV")
                           :shader-visibility (isa.dx12:dx12-value "D3D12_SHADER_VISIBILITY_ALL")
                           :ranges 0 :num-ranges 0 :shader-register i :register-space 0 :num-32bit-values 0))
      (isa.dx12:dx12-set ar "Dx12DescriptorRangeDesc" srv-range
                         :range-type 0 :num-descriptors 20 :base-shader-register 0
                         :register-space 0 :offset-from-table-start 0)
      (isa.dx12:dx12-set ar "Dx12DescriptorRangeDesc" smp-range
                         :range-type 3 :num-descriptors 20 :base-shader-register 0
                         :register-space 0 :offset-from-table-start 0)
      (isa.dx12:dx12-set ar "Dx12RootParamDesc" (isa.dx12:dx12-elt "Dx12RootParamDesc" params 4)
                         :parameter-type 0
                         :shader-visibility (isa.dx12:dx12-value "D3D12_SHADER_VISIBILITY_ALL")
                         :ranges srv-range :num-ranges 1 :shader-register 0 :register-space 0 :num-32bit-values 0)
      (isa.dx12:dx12-set ar "Dx12RootParamDesc" (isa.dx12:dx12-elt "Dx12RootParamDesc" params 5)
                         :parameter-type 0
                         :shader-visibility (isa.dx12:dx12-value "D3D12_SHADER_VISIBILITY_ALL")
                         :ranges smp-range :num-ranges 1 :shader-register 0 :register-space 0 :num-32bit-values 0)
      (isa.dx12:dx12-set ar "Dx12RootSignatureDesc" desc
                         :parameters params :num-parameters 6 :static-samplers 0 :num-static-samplers 0 :flags 0)
      (let ((rs (isa.dx12:host-dx12-create-root-signature (present:pr-device p) desc)))
        (declare (type (unsigned-byte 64) rs))
        (isa.dx12:dx12a-reset ar)
        (when (= rs 0) (mx-dx12-comp-refuse 1))
        rs))))

(defun mx-dx12-comp-ensure-resources (p)
  (declare (type present:present p))
  (when (= *mx-dx12-comp-rs* 0)
    (setq *mx-dx12-comp-rs* (mx-dx12-comp-root-sig p)))
  (when (= *mx-dx12-comp-rs* 0)
    (return-from mx-dx12-comp-ensure-resources 0))
  (when (= *mx-dx12-comp-u0* 0)
    (let* ((dev (present:pr-device p))
           (heap (isa.dx12:dx12-value "D3D12_HEAP_TYPE_DEFAULT"))
           (rbheap (isa.dx12:dx12-value "D3D12_HEAP_TYPE_READBACK"))
           (uav (isa.dx12:dx12-value "D3D12_RESOURCE_FLAG_ALLOW_UNORDERED_ACCESS"))
           (common (isa.dx12:dx12-value "D3D12_RESOURCE_STATE_COMMON"))
           (copy-dest (isa.dx12:dx12-value "D3D12_RESOURCE_STATE_COPY_DEST"))
           (u0 (isa.dx12:host-dx12-create-committed-buffer dev heap +mx-dx12-comp-u0-bytes+ uav common))
           (u1 (isa.dx12:host-dx12-create-committed-buffer dev heap +mx-dx12-comp-u1-bytes+ uav common))
           (rb (isa.dx12:host-dx12-create-committed-buffer dev rbheap +mx-dx12-comp-rb-bytes+ 0 copy-dest)))
      (declare (type (unsigned-byte 64) dev u0 u1 rb)
               (type (unsigned-byte 32) heap rbheap uav common copy-dest))
      (when (or (= u0 0) (= u1 0) (= rb 0))
        (when (/= u0 0) (isa.dx12:host-dx12-release u0))
        (when (/= u1 0) (isa.dx12:host-dx12-release u1))
        (when (/= rb 0) (isa.dx12:host-dx12-release rb))
        (return-from mx-dx12-comp-ensure-resources (mx-dx12-comp-refuse 2)))
      (setq *mx-dx12-comp-u0* u0 *mx-dx12-comp-u0-va* (isa.dx12:host-dx12-resource-gpu-virtual-address u0)
            *mx-dx12-comp-u0-state* common
            *mx-dx12-comp-u1* u1 *mx-dx12-comp-u1-va* (isa.dx12:host-dx12-resource-gpu-virtual-address u1)
            *mx-dx12-comp-u1-state* common
            *mx-dx12-comp-rb* rb)))
  1)

(defun mx-dx12-comp-close ()
  "release compute resources and cached shader/PSO handles"
  (let ((n *mx-dx12-comp-prog-n*))
    (declare (type (unsigned-byte 32) n))
    (dotimes (i n)
      (let ((pso (aref *mx-dx12-comp-prog-pso* i))
            (h (aref *mx-dx12-comp-prog-shader* i)))
        (declare (type (unsigned-byte 64) pso h))
        (when (/= pso 0) (isa.dx12:host-dx12-release pso))
        (when (/= h 0) (present:host-dx12p-shader-free h))
        (setf (aref *mx-dx12-comp-prog-pso* i) 0
              (aref *mx-dx12-comp-prog-shader* i) 0
              (aref *mx-dx12-comp-prog-code* i) 0))))
  (when (/= *mx-dx12-comp-rb* 0) (isa.dx12:host-dx12-release *mx-dx12-comp-rb*))
  (when (/= *mx-dx12-comp-u0* 0) (isa.dx12:host-dx12-release *mx-dx12-comp-u0*))
  (when (/= *mx-dx12-comp-u1* 0) (isa.dx12:host-dx12-release *mx-dx12-comp-u1*))
  (when (/= *mx-dx12-comp-rs* 0) (isa.dx12:host-dx12-release *mx-dx12-comp-rs*))
  (setq *mx-dx12-comp-prog-n* 0 *mx-dx12-comp-rs* 0
        *mx-dx12-comp-u0* 0 *mx-dx12-comp-u0-va* 0 *mx-dx12-comp-u0-state* 0
        *mx-dx12-comp-u1* 0 *mx-dx12-comp-u1-va* 0 *mx-dx12-comp-u1-state* 0
        *mx-dx12-comp-rb* 0 *mx-dx12-comp-tex-mask* 0)
  nil)

(defun mx-dx12-comp-open ()
  (setq *mx-dx12-comp-prog-n* 0 *mx-dx12-comp-refused* 0 *mx-dx12-comp-tex-mask* 0)
  nil)

(defun mx-dx12-comp-find-prog (code cbytes tx ty tz)
  (declare (type (unsigned-byte 64) code) (type (unsigned-byte 32) cbytes tx ty tz))
  (let ((n *mx-dx12-comp-prog-n*))
    (declare (type (unsigned-byte 32) n))
    (dotimes (i n +mx-dx12-comp-progs+)
      (when (and (= (aref *mx-dx12-comp-prog-code* i) code)
                 (= (aref *mx-dx12-comp-prog-bytes* i) cbytes)
                 (= (aref *mx-dx12-comp-prog-tx* i) tx)
                 (= (aref *mx-dx12-comp-prog-ty* i) ty)
                 (= (aref *mx-dx12-comp-prog-tz* i) tz))
        (return-from mx-dx12-comp-find-prog i)))))

(defun mx-dx12-comp-make-prog (p code cbytes tx ty tz)
  (declare (type present:present p) (type (unsigned-byte 64) code)
           (type (unsigned-byte 32) cbytes tx ty tz))
  (let ((n *mx-dx12-comp-prog-n*)
        (x *mx-dx12-xl*))
    (declare (type (unsigned-byte 32) n) (type isel::mxdxil-xl x))
    (when (or (>= n +mx-dx12-comp-progs+) (= code 0) (= cbytes 0) (/= (logand cbytes 15) 0)
              (> (ash cbytes -4) 16384) (= tx 0) (= ty 0) (= tz 0))
      (return-from mx-dx12-comp-make-prog (progn (mx-dx12-comp-refuse 3) +mx-dx12-comp-progs+)))
    (let* ((count (ash cbytes -4))
           (codearr (isel::mxdxil-code x)))
      (declare (type (unsigned-byte 32) count)
               (type (simple-array (unsigned-byte 128) (16384)) codearr))
      (dotimes (i count)
        (let ((addr (wrap 64 (+ code (the (unsigned-byte 64) (* i 16)))))
              (v 0))
          (declare (type (unsigned-byte 64) addr) (type (unsigned-byte 128) v))
          (dotimes (k 4)
            (setq v (logior v (ash (mxgfx-read32 (wrap 64 (+ addr (* k 4)))) (* k 32)))))
          (setf (aref codearr i) v)))
      (setf (isel::mxdxil-stage x) (gfx-code shade-stage compute)
            (isel::mxdxil-parts x) 1
            (isel::mxdxil-unit-base x) 0
            (isel::mxdxil-unit-count x) 20
            (isel::mxdxil-tex-types x) 0
            (isel::mxdxil-comp-tx x) tx
            (isel::mxdxil-comp-ty x) ty
            (isel::mxdxil-comp-tz x) tz)
      (setf (aref (isel::mxdxil-part-entry x) 0) 0
            (aref (isel::mxdxil-part-end x) 0) count)
      (let ((len (progn
                   (isa.dxil:dxil-set-wave-size
                    (isel::mxdxil-m x)
                    (if (>= (isa.dx12:host-dx12-device-wave-lane-max (present:pr-device p)) 32)
                        32 0))
                   (isel::mxdxil-translate-parts x 0))))
        (declare (type (unsigned-byte 32) len))
        (when (= len 0)
          (return-from mx-dx12-comp-make-prog (progn (mx-dx12-comp-refuse 4) +mx-dx12-comp-progs+)))
        (let ((h (present:host-dx12p-shader-make (isel::mxdxil-words x) len)))
          (declare (type (unsigned-byte 64) h))
          (when (= h 0) (return-from mx-dx12-comp-make-prog (progn (mx-dx12-comp-refuse 5) +mx-dx12-comp-progs+)))
          (let* ((ar (present:pr-arena p))
                 (desc 0))
            (declare (type (unsigned-byte 64) desc))
            (isa.dx12:dx12a-reset ar)
            (setq desc (isa.dx12:dx12-alloc ar "Dx12ComputePipelineDesc"))
            (isa.dx12:dx12-set ar "Dx12ComputePipelineDesc" desc
                               :root-signature *mx-dx12-comp-rs* :cs-bytecode h :cs-size len)
            (let ((pso (isa.dx12:host-dx12-create-compute-pipeline-state (present:pr-device p) desc)))
              (declare (type (unsigned-byte 64) pso))
              (isa.dx12:dx12a-reset ar)
              (when (= pso 0)
                (present:host-dx12p-shader-free h)
                (return-from mx-dx12-comp-make-prog (progn (mx-dx12-comp-refuse 6) +mx-dx12-comp-progs+)))
              (setf (aref *mx-dx12-comp-prog-code* n) code
                    (aref *mx-dx12-comp-prog-bytes* n) cbytes
                    (aref *mx-dx12-comp-prog-tx* n) tx
                    (aref *mx-dx12-comp-prog-ty* n) ty
                    (aref *mx-dx12-comp-prog-tz* n) tz
                    (aref *mx-dx12-comp-prog-shader* n) h
                    (aref *mx-dx12-comp-prog-pso* n) pso
                    (aref *mx-dx12-comp-prog-len* n) len
                    (aref *mx-dx12-comp-prog-tex-used* n) (isel::mxdxil-tex-used x)
                    (aref *mx-dx12-comp-prog-img-tw* n) (isel::mxdxil-comp-img-handle x))
              (let ((base (* n 20)))
                (declare (type (unsigned-byte 32) base))
                (dotimes (k 20)
                  (let ((pos (+ base k)))
                    (declare (type (unsigned-byte 32) pos))
                    (setf (aref *mx-dx12-comp-prog-tex-word* pos) (aref (isel::mxdxil-tex-word x) k)
                          (aref *mx-dx12-comp-prog-tex-dim* pos) (aref (isel::mxdxil-tex-dim x) k)
                          (aref *mx-dx12-comp-prog-tex-flags* pos) (aref (isel::mxdxil-tex-flags x) k)
                          (aref *mx-dx12-comp-prog-tex-need-smp* pos) (aref (isel::mxdxil-tex-need-smp x) k)
                          (aref *mx-dx12-comp-prog-tex-need-cmp* pos) (aref (isel::mxdxil-tex-need-cmp x) k)))))
              (setq *mx-dx12-comp-prog-n* (+ n 1))
              n)))))))

(defun mx-dx12-comp-get-prog (p code cbytes tx ty tz)
  (declare (type present:present p) (type (unsigned-byte 64) code)
           (type (unsigned-byte 32) cbytes tx ty tz))
  (let ((i (mx-dx12-comp-find-prog code cbytes tx ty tz)))
    (declare (type (unsigned-byte 32) i))
    (if (< i +mx-dx12-comp-progs+) i (mx-dx12-comp-make-prog p code cbytes tx ty tz))))

(defun mx-dx12-comp-image-decode (img-tw c0addr tex-pool tex-max)
  "decode the image handle word index IMG-TW of c0 -> (values ok gva size w h flags wb code)"
  (declare (type (unsigned-byte 32) img-tw) (type (unsigned-byte 64) c0addr tex-pool)
           (type (unsigned-byte 32) tex-max))
  (if (= img-tw #xFFFFFFFF)
      (values 1 0 0 0 0 0 0 0)
      (let* ((handle (mxgfx-read32 (wrap 64 (+ c0addr (* img-tw 4)))))
             (tic (logand handle #xFFFFF)))
        (declare (type (unsigned-byte 32) handle tic))
        (when (or (= tex-pool 0) (> tic tex-max) (> tic #x7FFFFFFF))
          (return-from mx-dx12-comp-image-decode
            (values 0 0 0 0 0 0 0 0)))
        (mx-pool-read *mx-tic* tex-pool tic)
        (let ((gfx *mx-dx12-comp-gfx*))
          (declare (type gfx gfx))
          (when (= (mx-tic-texture gfx 0 *mx-tic*) 0)
            (return-from mx-dx12-comp-image-decode
              (values 0 0 0 0 0 0 0 0)))
          (let* ((gva (gs texture 0 address))
                 (w (gs texture 0 width))
                 (h (gs texture 0 height))
                 (d (gs texture 0 depth))
                 (levels (gs texture 0 levels))
                 (code (gs texture 0 format))
                 (comps (mxgfx-tex-comps code))
                 (bl (= (gs texture 0 layout) (gfx-code texture-layout block-linear)))
                 (tile (gs texture 0 tile-mode))
                 (bh (logand tile 15))
                 (bd (ash tile -4))
                 (pitch (gs texture 0 pitch))
                 (wb (if bl pitch (if (= pitch 0) (* w 4) pitch))))
            (declare (type (unsigned-byte 64) gva)
                     (type (unsigned-byte 32) w h d levels code comps tile bh bd pitch wb))
            (when (or (/= (mxgfx-valid-va-p gva) 1) (= w 0) (= h 0) (/= d 1))
              (return-from mx-dx12-comp-image-decode
                (values 0 0 0 0 0 0 0 0)))
            (let ((size (mxgfx-tex-layer-bytes comps w h 1 levels bl wb bh bd)))
              (declare (type (unsigned-byte 64) size))
              (when (or (= size 0) (> size (- +mxgfx-va-limit+ gva)))
                (return-from mx-dx12-comp-image-decode
                  (values 0 0 0 0 0 0 0 0)))
              (let ((flags (logior (if bl 0 1) (ash (logand bh 15) 1) (ash (logand bd 15) 5))))
                (declare (type (unsigned-byte 32) flags))
                (values 1 gva size w h flags wb code))))))))

(defun mx-dx12-comp-resolve-textures (p entry c0addr c0size)
  (declare (type present:present p) (type (unsigned-byte 32) entry)
           (type (unsigned-byte 64) c0addr) (type (unsigned-byte 32) c0size))
  (let ((gfx *mx-gfx*)
        (used (aref *mx-dx12-comp-prog-tex-used* entry))
        (base (* entry 20))
        (mask 0))
    (declare (type gfx gfx) (type (unsigned-byte 32) used base mask))
    (dotimes (k 20)
      (setf (aref *mx-dx12-comp-srvs* k) 0
            (aref *mx-dx12-comp-smps* k) 0))
    (dotimes (k 20)
      (when (logbitp k used)
        (let ((pos (+ base k)))
          (declare (type (unsigned-byte 32) pos))
          (let* ((tw (aref *mx-dx12-comp-prog-tex-word* pos))
                 (dim (aref *mx-dx12-comp-prog-tex-dim* pos))
                 (tflags (aref *mx-dx12-comp-prog-tex-flags* pos))
                 (tex-pool *mx-launch-tex-pool*)
                 (smp-pool *mx-launch-smp-pool*)
                 (tex-max *mx-launch-tex-max*)
                 (smp-max *mx-launch-smp-max*))
            (declare (type (unsigned-byte 32) tw dim)
                     (type (unsigned-byte 8) tflags)
                     (type (unsigned-byte 64) tex-pool smp-pool)
                     (type (unsigned-byte 32) tex-max smp-max))
            (when (or (= tw #xFFFFFFFF) (> (* tw 4) (- c0size 4))
                      (= tex-pool 0) (= smp-pool 0))
              (return-from mx-dx12-comp-resolve-textures (mx-dx12-comp-refuse 10)))
            (let* ((handle (mxgfx-read32 (wrap 64 (+ c0addr (* tw 4)))))
                   (tic (logand handle #xFFFFF))
                   (tsc (logand (ash handle -20) #xFFF)))
              (declare (type (unsigned-byte 32) handle tic tsc))
              (when (or (> tic tex-max) (> tsc smp-max) (> tic #x7FFFFFFF) (> tsc #x7FFFFFFF))
                (return-from mx-dx12-comp-resolve-textures (mx-dx12-comp-refuse 11)))
              (mx-pool-read *mx-tic* tex-pool tic)
              (when (= (mx-tic-texture gfx k *mx-tic*) 0)
                (return-from mx-dx12-comp-resolve-textures (mx-dx12-comp-refuse 12)))
              (mx-pool-read *mx-tsc* smp-pool tsc)
              (mx-tsc-sampler gfx k *mx-tsc*)
              (let ((image (mx-dx12-texture-fetch p k)))
                (declare (type (unsigned-byte 32) image))
                (when (= image 0)
                  (return-from mx-dx12-comp-resolve-textures (mx-dx12-comp-refuse 13)))
                (multiple-value-bind (d3 is-cube) (mxgfx-tex-shape (gs texture k kind))
                  (let* ((code (gs texture k format))
                         (comps (mxgfx-tex-comps code))
                         (shadow (logtest tflags +shade-sample-shadow+))
                         (is-array (logtest tflags +shade-sample-array+))
                         (host-dxf (if (= image *mx-dx12-dummy*)
                                       (isa.dx12:dx12-value "DXGI_FORMAT_R8G8B8A8_UNORM")
                                       (mx-dx12-tex-dxf code comps (if (/= (gs texture k srgb) 0) 1 0))))
                         (tdxf (present:rtcache-host-fmt image))
                         (base-dxf (if (and (/= tdxf 0) (isa.dx12:dx12-depth-format-p tdxf)) tdxf host-dxf))
                         (depth (isa.dx12:dx12-depth-format-p base-dxf))
                         (st-dxf (present:present-stencil-srv-format base-dxf))
                         (reads-st (and depth (/= st-dxf 0) (mxgfx-reads-stencil-p gfx k comps)))
                         (int-p (if (or reads-st (/= (mxgfx-texfmt-num-kind code) 0)) 1 0))
                         (mapping (if depth
                                      (mxgfx-map-swizzle gfx k s isa.dx12:dx12-shader-component-mapping
                                        (mxgfx-depth-swizzle-component s (mxgfx-stencil-component comps) reads-st))
                                      (present:present-dx12-tex-swizzle code gfx k)))
                         (levels (gpu-tex-levels (gs texture k width) (gs texture k height)
                                                 (gs texture k depth) is-cube (gs texture k levels))))
                    (declare (type (unsigned-byte 32) code comps host-dxf tdxf base-dxf st-dxf mapping levels)
                             (type (unsigned-byte 8) int-p))
                    (when (or (and shadow (or (not depth) (/= int-p 0)))
                              (not (mxgfx-unit-dim-ok-p d3 is-cube is-array dim)))
                      (return-from mx-dx12-comp-resolve-textures (mx-dx12-comp-refuse 14)))
                    (let* ((fc (if shadow 1 0))
                           (srv (present:present-srv image (if reads-st st-dxf base-dxf)
                                                     (mxgfx-tex-view-type d3 is-cube is-array) mapping levels))
                           (smp (mxgfx-with-clamped-sampler gfx k fc int-p
                                  (present:present-sampler p gfx k (if (/= int-p 0) 0 fc)
                                                           (mxgfx-tsc-sampler-key fc int-p *mx-tsc*)))))
                      (declare (type (unsigned-byte 8) fc) (type (unsigned-byte 32) srv smp))
                      (when (or (= srv 0) (= smp 0))
                        (return-from mx-dx12-comp-resolve-textures (mx-dx12-comp-refuse 15)))
                      (setf (aref *mx-dx12-comp-srvs* k) srv
                            (aref *mx-dx12-comp-smps* k) smp
                            mask (logior mask (ash 1 k))))))))))))
    (setq *mx-dx12-comp-tex-mask* mask)
    1))

(defun mx-dx12-comp-parse-regions (c0addr sb-at ssbos img-tw tex-pool tex-max)
  (declare (type (unsigned-byte 64) c0addr tex-pool)
           (type (unsigned-byte 32) sb-at ssbos img-tw tex-max))
  (dotimes (i 16)
    (setf (aref *mx-dx12-comp-ssbo-on* i) 0
          (aref *mx-dx12-comp-ssbo-gva* i) 0
          (aref *mx-dx12-comp-ssbo-total* i) 0
          (aref *mx-dx12-comp-ssbo-win* i) 0
          (aref *mx-dx12-comp-ssbo-copy* i) 0
          (aref *mx-dx12-comp-ssbo-up* i) 0))
  (setq *mx-dx12-comp-img-on* 0 *mx-dx12-comp-img-gva* 0 *mx-dx12-comp-img-size* 0
        *mx-dx12-comp-img-win* 0 *mx-dx12-comp-img-copy* 0 *mx-dx12-comp-img-up* 0
        *mx-dx12-comp-img-w* 0 *mx-dx12-comp-img-h* 0 *mx-dx12-comp-img-flags* 0
        *mx-dx12-comp-img-wb* 0 *mx-dx12-comp-img-code* 0)
  (let ((win 256))
    (declare (type (unsigned-byte 32) win))
    (dotimes (i ssbos)
      (let* ((ent (+ sb-at (* i 16)))
             (alo (mxgfx-read32 (wrap 64 (+ c0addr ent))))
             (ahi (mxgfx-read32 (wrap 64 (+ c0addr (+ ent 4)))))
             (slo (mxgfx-read32 (wrap 64 (+ c0addr (+ ent 8)))))
             (addr (logior (wrap 64 alo) (ash (wrap 64 ahi) 32))))
        (declare (type (unsigned-byte 32) ent alo ahi slo) (type (unsigned-byte 64) addr))
        (when (and (/= addr 0) (/= slo 0) (= (mxgfx-valid-va-p addr) 1))
          (let ((avail (- +mx-dx12-comp-u0-bytes+ win 512)))
            (declare (type (unsigned-byte 32) avail))
            (when (> (wrap 64 slo) (wrap 64 avail))
              (return-from mx-dx12-comp-parse-regions (mx-dx12-comp-refuse 22)))
            (let* ((sz (wrap 64 slo))
                   (cbytes (logand (+ (the (unsigned-byte 32) sz) 3) (lognot 3))))
              (declare (type (unsigned-byte 32) cbytes) (type (unsigned-byte 64) sz))
              (when (> cbytes 0)
                (setf (aref *mx-dx12-comp-ssbo-on* i) 1
                      (aref *mx-dx12-comp-ssbo-gva* i) addr
                      (aref *mx-dx12-comp-ssbo-total* i) (wrap 64 slo)
                      (aref *mx-dx12-comp-ssbo-win* i) win
                      (aref *mx-dx12-comp-ssbo-copy* i) cbytes)
                (setq win (+ win (logand (+ cbytes 255) (lognot 255))))))))))
    (multiple-value-bind (iok igva isize iw ih iflags iwb icode)
        (mx-dx12-comp-image-decode img-tw c0addr tex-pool tex-max)
      (declare (type (unsigned-byte 32) iok iw ih iflags iwb icode)
               (type (unsigned-byte 64) igva isize))
      (when (= iok 0)
        (return-from mx-dx12-comp-parse-regions (mx-dx12-comp-refuse 20)))
      (when (and (/= igva 0) (/= isize 0))
        (let ((avail (- +mx-dx12-comp-u0-bytes+ win 512)))
          (declare (type (unsigned-byte 32) avail))
          (when (> isize (wrap 64 avail))
            (return-from mx-dx12-comp-parse-regions (mx-dx12-comp-refuse 22)))
          (let* ((sz isize)
                 (cbytes (logand (+ (the (unsigned-byte 32) sz) 3) (lognot 3))))
            (declare (type (unsigned-byte 32) cbytes) (type (unsigned-byte 64) sz))
            (when (> cbytes 0)
              (setq *mx-dx12-comp-img-on* 1
                    *mx-dx12-comp-img-gva* igva
                    *mx-dx12-comp-img-size* isize
                    *mx-dx12-comp-img-win* win
                    *mx-dx12-comp-img-copy* cbytes
                    *mx-dx12-comp-img-w* iw
                    *mx-dx12-comp-img-h* ih
                    *mx-dx12-comp-img-flags* iflags
                    *mx-dx12-comp-img-wb* iwb
                    *mx-dx12-comp-img-code* icode)
              (setq win (+ win (logand (+ cbytes 255) (lognot 255)))))))))
    (when (> (+ win 256) +mx-dx12-comp-u0-bytes+)
      (return-from mx-dx12-comp-parse-regions (mx-dx12-comp-refuse 21)))
    (setq *mx-dx12-comp-scratch-word* (ash win -2)))
  1)

(defun mx-dx12-comp-reserve-stage (p)
  (declare (type present:present p))
  (let ((ok 1))
    (declare (type (unsigned-byte 32) ok))
    (let ((off (present:present-reserve-upload p +mx-dx12-comp-cbuf-size+ 256 0)))
      (declare (type (unsigned-byte 32) off))
      (if (= off #xFFFFFFFF) (setq ok 0) (setq *mx-dx12-comp-c0-up* off)))
    (when (= ok 1)
      (let ((off (present:present-reserve-upload p 256 256 0)))
        (declare (type (unsigned-byte 32) off))
        (if (= off #xFFFFFFFF) (setq ok 0) (setq *mx-dx12-comp-b1-up* off))))
    (when (= ok 1)
      (dotimes (i 16)
        (when (and (= ok 1) (/= (aref *mx-dx12-comp-ssbo-on* i) 0))
          (let* ((cbytes (aref *mx-dx12-comp-ssbo-copy* i))
                 (reserve (logand (+ cbytes 255) (lognot 255))))
            (declare (type (unsigned-byte 32) cbytes reserve))
            (let ((off (present:present-reserve-upload p reserve 256 0)))
              (declare (type (unsigned-byte 32) off))
              (if (= off #xFFFFFFFF)
                  (setq ok 0)
                  (setf (aref *mx-dx12-comp-ssbo-up* i) off)))))))
    (when (and (= ok 1) (/= *mx-dx12-comp-img-on* 0))
      (let* ((cbytes *mx-dx12-comp-img-copy*)
             (reserve (logand (+ cbytes 255) (lognot 255))))
        (declare (type (unsigned-byte 32) cbytes reserve))
        (let ((off (present:present-reserve-upload p reserve 256 0)))
          (declare (type (unsigned-byte 32) off))
          (if (= off #xFFFFFFFF)
              (setq ok 0)
              (setq *mx-dx12-comp-img-up* off)))))
    ok))

(defun mx-dx12-comp-copy-out (ptr offset gva bytes)
  "copy BYTES from mapped readback PTR+OFFSET to guest GPU address GVA"
  (declare (type (unsigned-byte 64) ptr gva) (type (unsigned-byte 32) offset bytes))
  (let ((buf *mx-dx12-comp-copy-buf*) (done 0))
    (declare (type (simple-array (unsigned-byte 8) (65536)) buf) (type (unsigned-byte 32) done))
    (loop while (< done bytes)
          do (let* ((n (min 65536 (- bytes done)))
                    (k 0))
               (declare (type (unsigned-byte 32) n k))
               (present:host-dx12p-mem-copy buf (wrap 64 (+ ptr offset done)) n)
               (loop while (<= (+ k 4) n)
                     do (let ((w (logior (aref buf k)
                                         (ash (aref buf (+ k 1)) 8)
                                         (ash (aref buf (+ k 2)) 16)
                                         (ash (aref buf (+ k 3)) 24))))
                          (declare (type (unsigned-byte 32) w))
                          (mxgfx-write32 (wrap 64 (+ gva done k)) w)
                          (setq k (+ k 4))))
               (loop while (< k n)
                     do (mxgfx-write8 (wrap 64 (+ gva done k)) (aref buf k))
                        (setq k (+ k 1)))
               (setq done (+ done n)))))
  nil)

(defun mx-dx12-comp-invalidate (gva bytes)
  (declare (type (unsigned-byte 64) gva bytes))
  (present:texcache-wrote gva bytes)
  (present:present-invalidate-targets gva bytes)
  nil)

(defun mx-dx12-compute-launch (p)
  "execute the NVN2 compute launch recorded in the nvgpu launch globals on presenter P"
  (declare (type present:present p))
  (when (or (/= (present:pr-open p) 1) (= (logand *mx-launch-cb-on* 1) 0))
    (return-from mx-dx12-compute-launch nil))
  (let ((c0addr (aref *mx-launch-cb-addr* 0))
        (c0size (aref *mx-launch-cb-size* 0))
        (code *mx-launch-code*)
        (gx (aref *mx-launch-grid* 0))
        (gy (aref *mx-launch-grid* 1))
        (gz (aref *mx-launch-grid* 2))
        (tx (aref *mx-launch-block* 0))
        (ty (aref *mx-launch-block* 1))
        (tz (aref *mx-launch-block* 2))
        (shared *mx-launch-shared*))
    (declare (type (unsigned-byte 64) c0addr code)
             (type (unsigned-byte 32) c0size gx gy gz tx ty tz shared))
    (when (or (= c0addr 0) (< c0size 16) (= code 0) (= gx 0) (= gy 0) (= gz 0)
              (= tx 0) (= ty 0) (= tz 0))
      (return-from mx-dx12-compute-launch (mx-dx12-comp-refuse 30)))
    (let ((h0 (mxgfx-read32 c0addr))
          (h1 (mxgfx-read32 (wrap 64 (+ c0addr 4))))
          (h2 (mxgfx-read32 (wrap 64 (+ c0addr 8))))
          (h3 (mxgfx-read32 (wrap 64 (+ c0addr 12)))))
      (declare (type (unsigned-byte 32) h0 h1 h2 h3))
      (when (/= h3 +mx-dx12-comp-c0-magic+)
        (return-from mx-dx12-compute-launch (mx-dx12-comp-refuse 31)))
      (let* ((push (logand h0 #xFF))
             (ubos (logand (ash h0 -8) #xFF))
             (ssbos (logand (ash h0 -16) #xFF))
             (tex (ash h0 -24))
             (img (logand h1 #xFF))
             (cbytes h2)
             (ub-at (logand (+ #x10 (* push 4) 15) (lognot 15)))
             (sb-at (+ ub-at (* ubos 16)))
             (tx-at (+ sb-at (* ssbos 16)))
             (im-at (+ tx-at (* tex 8)))
             (total (+ im-at (* img 8))))
        (declare (type (unsigned-byte 32) push ubos ssbos tex img cbytes
                       ub-at sb-at tx-at im-at total))
        (when (or (/= ubos 0) (> ssbos 16) (> img 32) (> push 64) (> tex 128)
                  (> total c0size) (> c0size +mx-dx12-comp-cbuf-size+)
                  (= cbytes 0) (/= (logand cbytes 15) 0))
          (return-from mx-dx12-compute-launch (mx-dx12-comp-refuse 32)))
        (unless (= (mx-dx12-comp-ensure-resources p) 1)
          (return-from mx-dx12-compute-launch nil))
        (let ((entry (mx-dx12-comp-get-prog p code cbytes tx ty tz)))
          (declare (type (unsigned-byte 32) entry))
          (when (>= entry +mx-dx12-comp-progs+)
            (return-from mx-dx12-compute-launch nil))
          (let ((u1need (wrap 64 (* (the (unsigned-byte 64) gx) (the (unsigned-byte 64) gy)
                                    (the (unsigned-byte 64) gz) (the (unsigned-byte 64) shared)))))
            (declare (type (unsigned-byte 64) u1need))
            (when (> u1need +mx-dx12-comp-u1-bytes+)
              (return-from mx-dx12-compute-launch (mx-dx12-comp-refuse 33))))
          (unless (= (mx-dx12-comp-parse-regions c0addr sb-at ssbos
                                                 (aref *mx-dx12-comp-prog-img-tw* entry)
                                                 *mx-launch-tex-pool* *mx-launch-tex-max*) 1)
            (return-from mx-dx12-compute-launch nil))
          ;; flush dirty render targets before reading guest SSBO/image data
          (dotimes (i 16)
            (when (/= (aref *mx-dx12-comp-ssbo-on* i) 0)
              (mx-dx12-sync-targets p (aref *mx-dx12-comp-ssbo-gva* i)
                                    (aref *mx-dx12-comp-ssbo-total* i))))
          (when (/= *mx-dx12-comp-img-on* 0)
            (mx-dx12-sync-targets p *mx-dx12-comp-img-gva* *mx-dx12-comp-img-size*))
          ;; resolve textures / upload graphics images on an open command list
          (present:present-frame p)
          (setq *mx-dx12-sync-gen* (+ *mx-dx12-sync-gen* 1))
          (unless (= (mx-dx12-comp-resolve-textures p entry c0addr c0size) 1)
            (return-from mx-dx12-compute-launch nil))
          ;; stage all upload ring data; retry once in a fresh command list if the slice is full
          (let ((placed 0) (tries 0))
            (declare (type (unsigned-byte 32) placed tries))
            (loop while (and (= placed 0) (< tries 2))
                  do (let ((cmd (present:present-frame p)))
                       (declare (type (unsigned-byte 64) cmd))
                       (if (= cmd 0)
                           (setq tries 2)
                           (if (= (mx-dx12-comp-reserve-stage p) 1)
                               (setq placed 1)
                               (progn (present:present-flush p) (present:present-wait)
                                      (setq tries (+ tries 1)))))))
            (unless (= placed 1)
              (return-from mx-dx12-compute-launch (mx-dx12-comp-refuse 34))))
          ;; fill the upload slices
          (let ((c0up *mx-dx12-comp-c0-up*))
            (declare (type (unsigned-byte 32) c0up))
            (loop for k from 0 below +mx-dx12-comp-cbuf-size+ by 4
                  do (present:present-put32 (wrap 32 (+ c0up k)) 0))
            (present::present-guest-put c0up c0addr c0size)
            (dotimes (i ssbos)
              (let ((ent (+ sb-at (* i 16))))
                (declare (type (unsigned-byte 32) ent))
                (let ((w (if (= (aref *mx-dx12-comp-ssbo-on* i) 0) 0
                             (aref *mx-dx12-comp-ssbo-win* i))))
                  (present:present-put32 (wrap 32 (+ c0up ent)) w)
                  (present:present-put32 (wrap 32 (+ c0up (+ ent 4))) 0)
                  (when (= (aref *mx-dx12-comp-ssbo-on* i) 0)
                    (present:present-put32 (wrap 32 (+ c0up (+ ent 8))) 0)
                    (present:present-put32 (wrap 32 (+ c0up (+ ent 12))) 0))))))
          (let ((b1up *mx-dx12-comp-b1-up*))
            (declare (type (unsigned-byte 32) b1up))
            (dotimes (k 64) (present:present-put32 (wrap 32 (+ b1up (* k 4))) 0))
            (present:present-put32 b1up shared)
            (present:present-put32 (wrap 32 (+ b1up 4)) gx)
            (present:present-put32 (wrap 32 (+ b1up 8)) gy)
            (present:present-put32 (wrap 32 (+ b1up 12)) gz)
            (present:present-put32 (wrap 32 (+ b1up 16))
                                   (if (= *mx-dx12-comp-img-on* 1) *mx-dx12-comp-img-win* 0))
            (present:present-put32 (wrap 32 (+ b1up 20)) *mx-dx12-comp-img-w*)
            (present:present-put32 (wrap 32 (+ b1up 24)) *mx-dx12-comp-img-h*)
            (present:present-put32 (wrap 32 (+ b1up 28)) *mx-dx12-comp-img-flags*)
            (present:present-put32 (wrap 32 (+ b1up 32)) *mx-dx12-comp-img-wb*)
            (present:present-put32 (wrap 32 (+ b1up 36)) *mx-dx12-comp-scratch-word*)
            (present:present-put32 (wrap 32 (+ b1up 40)) 4)
            (present:present-put32 (wrap 32 (+ b1up 44)) *mx-dx12-comp-img-code*))
          (dotimes (i 16)
            (when (/= (aref *mx-dx12-comp-ssbo-on* i) 0)
              (let* ((up (aref *mx-dx12-comp-ssbo-up* i))
                     (gva (aref *mx-dx12-comp-ssbo-gva* i))
                     (cbytes (aref *mx-dx12-comp-ssbo-copy* i))
                     (total (aref *mx-dx12-comp-ssbo-total* i))
                     (actual (if (> total (wrap 64 cbytes)) cbytes (the (unsigned-byte 32) total))))
                (declare (type (unsigned-byte 32) up cbytes actual)
                         (type (unsigned-byte 64) gva total))
                (if (and (> actual 0) (= (present::present-guest-put up gva actual) 1))
                    (loop for k from actual below cbytes
                          do (present:present-put8 (wrap 32 (+ up k)) 0))
                    (loop for k from 0 below cbytes
                          do (present:present-put8 (wrap 32 (+ up k)) 0))))))
          (when (= *mx-dx12-comp-img-on* 1)
            (let* ((up *mx-dx12-comp-img-up*)
                   (gva *mx-dx12-comp-img-gva*)
                   (cbytes *mx-dx12-comp-img-copy*)
                   (total *mx-dx12-comp-img-size*)
                   (actual (if (> total (wrap 64 cbytes)) cbytes (the (unsigned-byte 32) total))))
              (declare (type (unsigned-byte 32) up cbytes actual)
                       (type (unsigned-byte 64) gva total))
              (if (and (> actual 0) (= (present::present-guest-put up gva actual) 1))
                  (loop for k from actual below cbytes
                        do (present:present-put8 (wrap 32 (+ up k)) 0))
                  (loop for k from 0 below cbytes
                        do (present:present-put8 (wrap 32 (+ up k)) 0)))))
          ;; record copies, dispatch, and readback copies on the current command list
          (let ((cmd (present:pr-cmd p)))
            (declare (type (unsigned-byte 64) cmd))
            (when (= cmd 0)
              (return-from mx-dx12-compute-launch (mx-dx12-comp-refuse 35)))
            (let ((u0 *mx-dx12-comp-u0*)
                  (u1 *mx-dx12-comp-u1*)
                  (copy-dest (isa.dx12:dx12-value "D3D12_RESOURCE_STATE_COPY_DEST"))
                  (copy-src (isa.dx12:dx12-value "D3D12_RESOURCE_STATE_COPY_SOURCE"))
                  (uav (isa.dx12:dx12-value "D3D12_RESOURCE_STATE_UNORDERED_ACCESS"))
                  (upbuf (present:host-dx12p-upload-buffer 0)))
              (declare (type (unsigned-byte 64) u0 u1 upbuf)
                       (type (unsigned-byte 32) copy-dest copy-src uav))
              (when (/= *mx-dx12-comp-u0-state* copy-dest)
                (isa.dx12:host-dx12-cmd-resource-barrier-transition
                 cmd u0 *mx-dx12-comp-u0-state* copy-dest #xFFFFFFFF)
                (setq *mx-dx12-comp-u0-state* copy-dest))
              (dotimes (i 16)
                (when (/= (aref *mx-dx12-comp-ssbo-on* i) 0)
                  (isa.dx12:host-dx12-cmd-copy-buffer-region
                   cmd u0 (wrap 64 (aref *mx-dx12-comp-ssbo-win* i))
                   upbuf (wrap 64 (aref *mx-dx12-comp-ssbo-up* i))
                   (wrap 64 (aref *mx-dx12-comp-ssbo-copy* i)))))
              (when (= *mx-dx12-comp-img-on* 1)
                (isa.dx12:host-dx12-cmd-copy-buffer-region
                 cmd u0 (wrap 64 *mx-dx12-comp-img-win*)
                 upbuf (wrap 64 *mx-dx12-comp-img-up*)
                 (wrap 64 *mx-dx12-comp-img-copy*)))
              (when (/= *mx-dx12-comp-u0-state* uav)
                (isa.dx12:host-dx12-cmd-resource-barrier-transition
                 cmd u0 *mx-dx12-comp-u0-state* uav #xFFFFFFFF)
                (setq *mx-dx12-comp-u0-state* uav))
              (when (/= *mx-dx12-comp-u1-state* uav)
                (isa.dx12:host-dx12-cmd-resource-barrier-transition
                 cmd u1 *mx-dx12-comp-u1-state* uav #xFFFFFFFF)
                (setq *mx-dx12-comp-u1-state* uav))
              (isa.dx12:host-dx12-cmd-set-compute-root-signature cmd *mx-dx12-comp-rs*)
              (isa.dx12:host-dx12-cmd-set-pipeline-state cmd (aref *mx-dx12-comp-prog-pso* entry))
              (isa.dx12:host-dx12-cmd-set-compute-root-constant-buffer-view
               cmd 0 (present:present-upload-gpu-va *mx-dx12-comp-c0-up*))
              (isa.dx12:host-dx12-cmd-set-compute-root-constant-buffer-view
               cmd 1 (present:present-upload-gpu-va *mx-dx12-comp-b1-up*))
              (isa.dx12:host-dx12-cmd-set-compute-root-unordered-access-view
               cmd 2 *mx-dx12-comp-u0-va*)
              (isa.dx12:host-dx12-cmd-set-compute-root-unordered-access-view
               cmd 3 *mx-dx12-comp-u1-va*)
              (present:host-dx12p-compute-bind-textures
               *mx-dx12-comp-tex-mask* *mx-dx12-comp-srvs* *mx-dx12-comp-smps*)
              (isa.dx12:host-dx12-cmd-dispatch cmd gx gy gz)
              (when (/= *mx-dx12-comp-u0-state* copy-src)
                (isa.dx12:host-dx12-cmd-resource-barrier-transition
                 cmd u0 *mx-dx12-comp-u0-state* copy-src #xFFFFFFFF)
                (setq *mx-dx12-comp-u0-state* copy-src))
              (let ((rb *mx-dx12-comp-rb*))
                (declare (type (unsigned-byte 64) rb))
                (dotimes (i 16)
                  (when (/= (aref *mx-dx12-comp-ssbo-on* i) 0)
                    (isa.dx12:host-dx12-cmd-copy-buffer-region
                     cmd rb (wrap 64 (aref *mx-dx12-comp-ssbo-win* i))
                     u0 (wrap 64 (aref *mx-dx12-comp-ssbo-win* i))
                     (wrap 64 (aref *mx-dx12-comp-ssbo-copy* i)))))
                (when (= *mx-dx12-comp-img-on* 1)
                  (isa.dx12:host-dx12-cmd-copy-buffer-region
                   cmd rb (wrap 64 *mx-dx12-comp-img-win*)
                   u0 (wrap 64 *mx-dx12-comp-img-win*)
                   (wrap 64 *mx-dx12-comp-img-copy*))))
              (when (/= *mx-dx12-comp-u0-state* copy-dest)
                (isa.dx12:host-dx12-cmd-resource-barrier-transition
                 cmd u0 *mx-dx12-comp-u0-state* copy-dest #xFFFFFFFF)
                (setq *mx-dx12-comp-u0-state* copy-dest))))
          (present:present-flush p)
          (present:present-wait)
          (let ((ptr (isa.dx12:host-dx12-resource-map *mx-dx12-comp-rb* 0)))
            (declare (type (unsigned-byte 64) ptr))
            (when (/= ptr 0)
              (dotimes (i 16)
                (when (/= (aref *mx-dx12-comp-ssbo-on* i) 0)
                  (let* ((win (aref *mx-dx12-comp-ssbo-win* i))
                         (gva (aref *mx-dx12-comp-ssbo-gva* i))
                         (cbytes (aref *mx-dx12-comp-ssbo-copy* i))
                         (total (aref *mx-dx12-comp-ssbo-total* i))
                         (actual (if (> total (wrap 64 cbytes)) cbytes (the (unsigned-byte 32) total))))
                    (declare (type (unsigned-byte 32) win cbytes actual)
                             (type (unsigned-byte 64) gva total))
                    (when (> actual 0)
                      (mx-dx12-comp-copy-out ptr win gva actual)
                      (mx-dx12-comp-invalidate gva (wrap 64 actual))))))
              (when (= *mx-dx12-comp-img-on* 1)
                (let* ((win *mx-dx12-comp-img-win*)
                       (gva *mx-dx12-comp-img-gva*)
                       (cbytes *mx-dx12-comp-img-copy*)
                       (total *mx-dx12-comp-img-size*)
                       (actual (if (> total (wrap 64 cbytes)) cbytes (the (unsigned-byte 32) total))))
                  (declare (type (unsigned-byte 32) win cbytes actual)
                           (type (unsigned-byte 64) gva total))
                  (when (> actual 0)
                    (mx-dx12-comp-copy-out ptr win gva actual)
                    (mx-dx12-comp-invalidate gva (wrap 64 actual)))))
              (isa.dx12:host-dx12-resource-unmap *mx-dx12-comp-rb* 0)))))))
  nil)
