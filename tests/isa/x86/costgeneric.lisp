;;;; costgeneric.lisp - x86-64 forms under core's generic CPU model (XSPE_COST_CPU=generic).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.x86)

(format t "generic-cpu against x86v4 (units):~%")
(dolist (name '(add.r/m64.r64 lea.r64.m shl.r/m64.cl imul.r64.r/m64 mul.r/m64 div.r/m32 div.r/m64
                popcnt.r64.r/m64 cmovne.r64.r/m64 sete.r/m8 adc.r/m64.r64 pdep.r64a.r64b.r/m64
                movbe.m64.r64 crc32.r32.r/m8 cvtsi2sd.xmm.r/m64 movd.r/m32.xmm
                vpaddd.xmm.xmm.xmm/m128 vpaddd.ymm.ymm.ymm/m256 vpcmpgtq.xmm.xmm.xmm/m128
                vpsllw.xmm.xmm.imm8 vpshufb.ymm.ymm.ymm/m256 vpermd.ymm.ymm.ymm/m256
                vpmulld.ymm.ymm.ymm/m256 vfmadd231ps.xmm.xmm.xmm/m128 vdivpd.ymm.ymm.ymm/m256
                vsqrtss.xmm.xmm.xmm/m32 roundps.xmm.xmm/m128.imm8 cvtdq2ps.xmm.xmm/m128
                vpmaskmovd.m128.xmm.xmm aesenc.xmm.xmm/m128 gf2p8mulb.xmm.xmm/m128 cpuid))
  (multiple-value-bind (e class width) (x86-form-cost name 'generic-cpu)
    (format t "~(~a~) ~(~a~) ~(~a~) -> ~(~a~): ~a, x86v4 ~a~%" name (or class "unpriced") width
            (x86-class-kind (or class *x86-unpriced-class*) 'generic-cpu)
            (or (cost-units e) "-") (or (x86-form-cost-units name 'x86v4) "-"))))

;; every class an x86 form has is a kind of the generic model
(let ((none nil))
  (dolist (f (x86-form-list))
    (let ((class (x86-form-class f)))
      (when (and class (not (x86-class-kind class 'generic-cpu)))
        (pushnew class none))))
  (format t "classes of forms with no generic kind:~{ ~(~a~)~}~%" none))
(multiple-value-bind (priced total sem-priced sem lacking) (x86-cost-coverage 'generic-cpu)
  (format t "coverage under generic-cpu: ~d of ~d forms priced, ~d of ~d with semantics; ~d priced but lacking~%"
          priced total sem-priced sem lacking))
