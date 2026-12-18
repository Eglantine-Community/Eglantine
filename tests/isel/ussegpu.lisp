;;;; ussegpu.lisp - differential GPU tests: USSE programs through the interpreter and through SPIR-V (isel_ussespv_gpu).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Prints, for tests/isel/rsxgpu.cmake to write (fileout.lisp; its runner, shared with
;;;; the RSX) programs of our own, each translated in the harness mode (a
;;;; compute shader on a storage buffer: src/isel/ussegrv.lisp -> grvspv.lisp), with 64
;;;; invocations' inputs (PA words 0-63 in slots 0-15, SA words 0-63 in
;;;; 16-31) and what the interpreter (USSE-RUN) leaves in O 0-31, the
;;;; temporaries 0-63, the internal registers and P0-P3 (slots 32-60), or a
;;;; kill (slot 63). gpurun.c runs the modules on the device and compares,
;;;; within a tolerance for the transcendental functions.

(in-package :isel)

;; *SEED* is tile.lisp's (isel, loaded first: a DEFVAR here never set it), so these samples continue its sequence
;; RND is tile.lisp's
(defun rfloat (lo hi) (+ lo (/ (float (mod (rnd 16) (round (* 64 (- hi lo))))) 64.0)))

(defconstant +n+ 64)
(defmacro ug-default-nan-preserve ()
  (if (isa.vk:vk-limit isa.vk::shader-signed-zero-inf-nan-preserve-float32) 1 0))
(defvar *cpu* (isa.usse:make-usse))
(defvar *cases* nil)

(defun write-words (name ext words)
  (file-out-words (format nil "~A.~A" name ext) words))

(defun asm (name &rest fields) (apply #'isa.usse:usse-assemble (intern (symbol-name name) :isa.usse) fields))
(defun nmad (name &rest fields)
  (apply #'asm name (append fields '(:mask 15 :src1-bank 2 :src1-n 0 :src2-bank 2 :src2-n 2 :src2-swiz 4)
                    (isa.usse::nmad-swizzle (or (getf fields :swz) "xyzw")))))

(defun run-case (name words fragment inputs)
  "translate WORDS in the harness, run them on the interpreter for each of INPUTS (64 lists of 128 words: PA
   then SA), write the case"
  (loop for w in words for i from 0 do (mem-write 64 (+ #x10000 (* 8 i)) w :le))
  (when (= (ussegrv-code-graph *gs-iface* #x10000 (length words) fragment) 0)
    (error "~A: not lifted: why ~D at ~D (op ~D)" name *ug-why* *ug-fail-pc* *ug-fail-op*))
  (setq *gs-use-iface* 1 *gs-harness* 1 *gs-sb-set* 2 *gs-sb-base* 0 *gs-sb-readonly* 0
        *gs-nan-preserve* (ug-default-nan-preserve) *gs-denorm-preserve* 0)
  (let ((n (grvspv-compile-stage (if (= fragment 1) (gfx-code shade-stage fragment) (gfx-code shade-stage vertex)))))
    (when (= n 0) (error "~A: not lowered: grvspv why ~D kind ~D" name *grvspv-why* *grvspv-why-kind*))
    (write-words name "spv" (loop for i below n collect (aref *gs-words* i))))
  (write-words name "u0" (make-list 64 :initial-element 0))
  (write-words name "u1" (make-list 64 :initial-element 0))
  (let ((in nil) (want nil))
    (dolist (inv inputs)
      (isa.usse:usse-reset *cpu* fragment)
      (dotimes (i 64) (setf (aref (isa.usse:usse-pa *cpu*) i) (nth i inv) (aref (isa.usse:usse-sa *cpu*) i) (nth (+ 64 i) inv)))
      (isa.usse:usse-run *cpu* #x10000 (length words) 10000)
      (unless (= (isa.usse:usse-exc *cpu*) 0) (error "~A: the interpreter raised ~D" name (isa.usse:usse-exc *cpu*)))
      (let* ((killed (= (isa.usse:usse-killed *cpu*) 1))
             (outs (append (loop for i below 32 collect (aref (isa.usse:usse-out *cpu*) i))
                           (loop for i below 64 collect (aref (isa.usse:usse-temp *cpu*) i))
                           (loop for i below 16 collect (aref (isa.usse:usse-fpi *cpu*) i))
                           (loop for p below 4 collect (if (logbitp p (isa.usse:usse-pred *cpu*)) (f32-bits 1.0) 0))))
             (outs (if killed (make-list (length outs) :initial-element 0) outs))
             ;; slots 32-60 the state, 61 and 62 nothing, 63 the kill
             (tail (append outs (make-list 8 :initial-element 0) (make-list 4 :initial-element (if killed (f32-bits 1.0) 0)))))
        (setq in (append in inv (make-list 128 :initial-element 0))
              want (append want inv tail))))
    (write-words name "in" in)
    (write-words name "want" want)
    (push (format nil "~A ~D ~8,'0X 1e-4 2e-3" name +n+ #xBFFFFFFF) *cases*)))

(defun float-inputs ()
  (loop repeat +n+ collect (append (loop for i below 64 collect (f32-bits (rfloat -4.0 4.0)))
                                   (loop for i below 64 collect (f32-bits (rfloat -4.0 4.0))))))

;;; the float operations: each into its own temporaries (the numbers doubled), and O
(run-case "float"
          (list (nmad 'v32nmad-add :dest-n 2)
                (nmad 'v32nmad-mul :dest-n 4 :src1-mod 1 :swz "wzyx")
                (nmad 'v32nmad-frc :dest-n 6)
                (nmad 'v32nmad-min :dest-n 8)
                (nmad 'v32nmad-max :dest-n 10)
                (nmad 'v32nmad-dot :dest-n 12)
                (nmad 'v32nmad-add :dest-n 0 :dest-bank 1)
                (asm 'vmad2 :mask 15 :dest-n 14 :src0-bank 1 :src0-n 0 :src0-swiz2 1 :src1-bank 2 :src1-n 2 :src1-swiz2 1
                     :src2-bank 2 :src2-n 4 :src2-swiz 4)
                (asm 'vcomp-rcp :mask 15 :dest-n 16 :src1-bank 2 :src-comp 1)
                (asm 'vcomp-rsq :mask 3 :dest-n 18 :src1-bank 2 :src1-n 2 :src1-mod 2 :src-comp 0)
                (asm 'vcomp-log :mask 3 :dest-n 20 :src1-bank 2 :src1-n 2 :src1-mod 2 :src-comp 1)
                (asm 'vcomp-exp :mask 15 :dest-n 22 :src1-bank 2 :src-comp 2)
                (asm 'vmov :data-type 5 :dest-n 24 :src1-bank 2 :src1-n 6 :src0-swiz 4 :mask 15)
                (asm 'vmovc :data-type 5 :move-type 1 :test2 1 :comp-sel 1 :src0-bank 1 :src0-n 0 :dest-n 25 :src1-bank 2
                     :src1-n 2 :src0-swiz 4 :src2-bank 2 :src2-n 4 :mask 15)
                ;; the internal registers 0 and 1 from pa0-3 and pa8-11, then VDP and VMAD on them
                (asm 'vmov :data-type 5 :dest-n 60 :src1-bank 2 :src1-n 0 :src0-swiz 4 :mask 15)
                (asm 'vmov :data-type 5 :dest-n 61 :src1-bank 2 :src1-n 4 :src0-swiz 4 :mask 15)
                (asm 'vdp :mask 1 :dest-n 26 :src1-bank 2 :src1-n 4 :src1-swiz-x 0 :src1-swiz-y 1 :src1-swiz-z 2
                     :src1-swiz-w 3 :gpi0-swiz 4 :opcode2 1)
                (asm 'vmad :opcode2 1 :mask 15 :dest-n 28 :src1-bank 2 :src1-n 6 :src1-swiz 4 :gpi0-n 0 :gpi0-swiz 4
                     :gpi1-n 1 :gpi1-swiz 4)
                ;; packs: F32 -> U8 scaled into t62, and back into O4-7
                (asm 'vpck :src-fmt 6 :dest-fmt 0 :scale 1 :mask 15 :src1-bank 2 :src1-n 2 :src2-bank 2 :src2-n 2 :sel1 1
                     :sel2 2 :sel3 3 :dest-n 62)
                (asm 'vpck :src-fmt 0 :dest-fmt 6 :scale 1 :mask 15 :src1-bank 0 :src1-n 31 :sel0-bit1 1 :sel1 1 :sel2 2
                     :sel3 3 :dest-bank 1 :dest-n 4))
          0 (float-inputs))

;;; integers on float bits (their results normal floats), a loop of tests and a branch, predicates
(run-case "int"
          (list (asm 'vbw-xor :src1-bank 2 :src1-n 0 :src2-ext 1 :src2-bank 2 :src2-n 0 :rot 31 :invert 0 :exth 2
                     :dest-n 0)                                   ; sign flipped: #x80000000 = 2 << 30... rol 31
                (asm 'vbw-and :src1-bank 2 :src1-n 1 :src2-ext 1 :src2-bank 2 :src2-sel 127 :src2-n 127 :exth 3
                     :invert 1 :dest-n 1)                         ; ~#xFFFF: the high half
                (asm 'vbw-or :src1-bank 2 :src1-n 2 :src2-bank 2 :src2-n 3 :dest-n 2)
                (asm 'vbw-shl :src1-bank 2 :src1-n 4 :src2-ext 1 :src2-bank 2 :src2-n 33 :dest-n 3)
                (asm 'vbw-shr :src1-bank 2 :src1-n 5 :src2-ext 1 :src2-bank 2 :src2-n 1 :dest-n 4)
                (asm 'vbw-asr :src1-bank 2 :src1-n 6 :src2-ext 1 :src2-bank 2 :src2-n 2 :dest-n 5)
                (asm 'vbw-rol :src1-bank 2 :src1-n 7 :src2-ext 1 :src2-bank 2 :src2-n 8 :dest-n 6)
                ;; t10 = 3, t11 = 0; do { t11 += 10; t10 -= 1 } while (t10 > 0); t12 = t11 as a float
                (apply #'asm 'limm :dest-n 10 (isa.usse::limm-fields 3))
                (apply #'asm 'limm :dest-n 11 (isa.usse::limm-fields 0))
                (asm 'i32mad2 :is-signed 1 :src0-n 11 :src1-ext 1 :src1-bank 2 :src1-n 1 :src2-ext 1 :src2-bank 2 :src2-n 10
                     :dest-n 11)
                (asm 'i32mad2 :is-signed 1 :neg2 1 :src0-n 10 :src1-ext 1 :src1-bank 2 :src1-n 1 :src2-ext 1 :src2-bank 2
                     :src2-n 1 :dest-n 10)
                (asm 'vtst :alu-sel 1 :alu-op 12 :src1-n 10 :src2-ext 1 :src2-bank 2 :src2-n 0 :sign-test 2 :pdst-n 0)
                (asm 'br :pred 1 :br-type 1 :offset (ldb (byte 20 0) -3))
                (asm 'vpck :src-fmt 4 :dest-fmt 6 :mask 1 :src1-bank 0 :src1-n 5 :sel0-bit1 1 :dest-n 12)
                ;; P1 = pa8 < pa9 (a float compare), then a masked compare of four, and a guarded move
                (asm 'vtst :alu-sel 0 :alu-op 14 :prec 1 :src1-bank 2 :src1-n 4 :src2-bank 2 :src2-n 4 :chan 1
                     :sign-test 1 :pdst-n 1 :vscomp 0)
                (asm 'vtstmsk :alu-sel 0 :alu-op 14 :prec 1 :mask-type 2 :sign-test 1 :wben 1 :src1-bank 2 :src1-n 6
                     :src2-bank 2 :src2-n 8 :dest-n 8)
                (nmad 'v32nmad-add :dest-n 10 :pred 2))           ; P1
          0 (float-inputs))

;;; VDUAL (an add into the unified store, an RCP into an internal register; a MAD into the internal register, a
;;; reciprocal into the unified store) and SOP2 on colour bytes
(run-case "dual"
          (list (asm 'vmov :data-type 5 :dest-n 60 :src1-bank 2 :src1-n 0 :src0-swiz 4 :mask 15)
                (asm 'vmov :data-type 5 :dest-n 61 :src1-bank 2 :src1-n 4 :src0-swiz 4 :mask 15)
                (asm 'vdual :comp-count-type 1 :op1 4 :op1-ext 1 :op2 7 :prim-ustore 1 :src-config 2 :gpi0-slot-num 0
                     :gpi0-swiz 4 :gpi1-slot-num 1 :gpi1-swiz 4 :unified-store-slot-bank 2 :unified-store-swiz 4
                     :prim-dest-num-gpi 2 :write-mask-non-gpi 7 :prim-dest-num 2)
                (asm 'vdual :comp-count-type 1 :op1 0 :op2 7 :prim-ustore 0 :src-config 0 :gpi1-slot-num 1 :gpi1-swiz 4
                     :gpi2-slot-num-bit-1 1 :unified-store-slot-bank 2 :unified-store-slot-num 8 :unified-store-swiz 4
                     :prim-dest-num-gpi 3 :write-mask-non-gpi 7 :prim-dest-num 4)
                (asm 'sop2 :src1-bank 2 :src1-n 16 :src2-bank 2 :src2-n 17 :dest-n 20 :cmod1 1 :csel1 0 :csel2 2 :amod1 1
                     :asel1 0 :asel2 2 :cop 0 :aop 3)
                (asm 'sop2 :src1-bank 2 :src1-n 18 :src2-bank 2 :src2-n 19 :dest-n 21 :csel1 3 :csel2 4 :cop 1 :aop 2
                     :mod1 1 :amod2 1))
          0 (mapcar (lambda (inv) (append (subseq inv 0 16) (loop for i below 4 collect (logior #x3F000000 (rnd 23)))
                                          (subseq inv 20)))
                    (float-inputs)))

;;; a fragment program: P0 = pa0 < 0, a kill under it, then a sum
(run-case "kill"
          (list (asm 'vtst :alu-sel 0 :alu-op 14 :prec 1 :src1-bank 2 :src1-n 0 :src2-ext 1 :src2-bank 1 :src2-n 0
                     :chan 0 :sign-test 1 :pdst-n 0)
                (asm 'kill :pred 3)
                (nmad 'v32nmad-add :dest-n 2))
          1 (float-inputs))

;;; VPCK's split F32 layout (src1's x y, then src2's: pa2 pa3 pa6 pa7 into t40-43), and a repeat whose source
;;; increment is negative (SMLSI src1 -2: the second VMOV reads two registers below the first, pa8 then pa4)
(run-case "repeat"
          (list (asm 'vpck :src-fmt 6 :dest-fmt 6 :mask 15 :src1-bank 2 :src1-n 1 :src2-bank 2 :src2-n 3 :sel1 1 :sel2 2
                     :sel3 3 :dest-n 40)
                (asm 'smlsi :dest-inc 1 :src0-inc 1 :src1-inc #xFE :src2-inc 1)
                (asm 'vmov :data-type 5 :repeat-count 1 :dest-n 22 :src1-bank 2 :src1-n 4 :src0-swiz 4 :mask 3))
          0 (float-inputs))

(file-out-text "cases" (with-output-to-string (f) (dolist (c (reverse *cases*)) (format f "~A~%" c))))
(format t "~D cases written~%" (length *cases*))
