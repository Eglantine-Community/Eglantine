;;;; package.lisp - the DEV.AUDIO.SPU package: the voices of the PlayStation sound chips (the PS1's SPU, the PS2's SPU2).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.spu
  (:use :cl :core)
  (:export
    #:spu-voices #:make-spu-voices #:spuv-addr #:spuv-repeat #:spuv-env #:spuv-out #:spuv-phase #:spuv-buf
    #:spuv-block #:spuv-endx #:spuv-noise #:spuv-counter
    #:spuv-reset #:spuv-key-on #:spuv-key-off #:spuv-decode #:spuv-next-address #:spuv-envelope
    #:spuv-step #:spuv-sample #:spuv-advance #:spuv-noise-step
    #:spu-volume-level #:clamp16 #:spu-reverb-net
    ;; the reverb's registers, by [PSXSPX]'s names (SPU-REVERB-NET's PARAM)
    #:vlin #:vrin #:viir #:vwall #:vcomb1 #:vcomb2 #:vcomb3 #:vcomb4 #:vapf1 #:vapf2 #:vlout #:vrout
    #:mlsame #:mrsame #:dlsame #:drsame #:mldiff #:mrdiff #:dldiff #:drdiff #:mlcomb1 #:mlcomb2 #:mlcomb3 #:mlcomb4
    #:mrcomb1 #:mrcomb2 #:mrcomb3 #:mrcomb4 #:mlapf1 #:mlapf2 #:mrapf1 #:mrapf2 #:dapf1 #:dapf2))
