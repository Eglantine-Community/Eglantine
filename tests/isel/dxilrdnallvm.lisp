;;;; dxilrdnallvm.lisp - DXIL -> grv -> RDNA 2 kernels (grvop.lisp, grvrdna.lisp) as bytes, for llvm-mc's disassembler (dxilrdnallvm.cmake).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; One line a kernel: its title, a tab, its little-endian bytes in llvm-mc's form (0x.. 0x..).

(in-package :isel)

(defmacro say-bytes (title ops)
  `(progn
     (grv-reset)
     (let ((*grv-group-log2* 0))
       (grv-ops ,ops dxil-op-lambda)
       (let ((n (grvrdna-compile)))
         (when (= n 0)
           (error "dxilrdnallvm: ~A refused (why ~D, kind ~D)" ,title *grvrdna-why* *grvrdna-why-kind*))
         (format t "~A~C~{0x~2,'0x~^ ~}~%" ,title #\Tab
                 (loop for i below n append (loop for k below 4 collect (ldb (byte 8 (* 8 k)) (aref *rd-code* i)))))))))

(say-bytes "add-xor" ((t0 "add" :u32 (:u32 :u32) (a b)) (t1 "xor" :u32 (:u32 :u32) (t0 1000))))
(say-bytes "fmad" ((t0 "fmad" :f32 (:f32 :f32 :f32) (a b c))))
(say-bytes "icmp-ult" ((t0 "icmp.ult" :bool (:u32 :u32) (a b))))
(say-bytes "fmul-2" ((t0 "fmul" :f32 (:f32 :f32) (a #x40000000))))
(say-bytes "select-bool" ((t0 "select" :u32 (:bool :u32 :u32) (p a 7))))
