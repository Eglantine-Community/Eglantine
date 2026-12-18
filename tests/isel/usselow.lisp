;;;; usselow.lisp - the USSE translator, evaluated (isel_ussespv) and lowered to C (lower_ussespv): the same modules.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Programs of our own: one in the test harness, and two GXP programs (a
;;;; vertex program with an attribute and a colour, a fragment program with
;;;; a texture coordinate) built in guest memory from src/isa/usse/gxp.lisp's
;;;; layout. Prints each module's word count, why it failed (0: it did not),
;;;; and an FNV-1a hash of its words. With USSELOW-DIR bound, writes the
;;;; modules there for spirv-val (tests/isel/usseval.cmake).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun low-asm (name &rest fields) (apply #'isa.usse:usse-assemble (intern (symbol-name name) :isa.usse) fields))
  (defun low-nmad (name &rest fields)
    (apply #'low-asm name (append fields '(:mask 15 :src1-bank 2 :src1-n 0 :src2-bank 2 :src2-n 2 :src2-swiz 4)
                          (isa.usse::nmad-swizzle "xyzw"))))
  (defun low-words64 (ws) (loop for w in ws append (list (ldb (byte 32 0) w) (ldb (byte 32 32) w))))
  (defun low-harness ()
    "a program of the operations the translator writes: matched, by hand, guarded, a loop"
    (low-words64
     (list (low-nmad 'v32nmad-add :dest-n 2) (low-nmad 'v16nmad-mul :dest-n 4) (low-nmad 'v32nmad-dot :dest-n 6)
           (low-asm 'vcomp-exp :mask 15 :dest-n 8 :src1-bank 2 :src-comp 2)
           (low-asm 'vmovc :data-type 5 :move-type 1 :test2 1 :comp-sel 1 :src0-bank 1 :src0-n 0 :dest-n 10 :src1-bank 2
                    :src1-n 2 :src0-swiz 4 :src2-bank 2 :src2-n 4 :mask 15)
           (low-asm 'vpck :src-fmt 6 :dest-fmt 0 :scale 1 :mask 15 :src1-bank 2 :src1-n 2 :src2-bank 2 :src2-n 2 :sel1 1 :sel2 2
                    :sel3 3 :dest-n 24)
           (apply #'low-asm 'limm :dest-n 30 (isa.usse::limm-fields 3))
           (low-asm 'i32mad2 :is-signed 1 :neg2 1 :src0-n 30 :src1-ext 1 :src1-bank 2 :src1-n 1 :src2-ext 1 :src2-bank 2
                    :src2-n 1 :dest-n 30)
           (low-asm 'vtst :alu-sel 1 :alu-op 12 :src1-n 30 :src2-ext 1 :src2-bank 2 :src2-n 0 :sign-test 2 :pdst-n 0)
           (low-asm 'br :pred 1 :br-type 1 :offset (ldb (byte 20 0) -2))
           (low-asm 'vbw-rol :src1-bank 2 :src1-n 4 :src2-ext 1 :src2-bank 2 :src2-n 8 :dest-n 31)
           ;; a repeat whose source increment is negative: its registers wrap below the first (pa8, then pa4)
           (low-asm 'smlsi :dest-inc 1 :src0-inc 1 :src1-inc #xFE :src2-inc 1)
           (low-asm 'vmov :data-type 5 :repeat-count 1 :dest-n 22 :src1-bank 2 :src1-n 4 :src0-swiz 4 :mask 3))))
  (defun low-gxp (fragment)
    "a GXP program's 32-bit words: header at 0, containers at #x100, a parameter at #x140, varyings at #x200,
     input descriptors at #x240, the primary program at #x300"
    (let ((w (make-list 224 :initial-element 0)))
      (flet ((put (off v) (setf (nth (floor off 4) w) (ldb (byte 32 0) v)))
             (field (off target) (setf (nth (floor off 4) w) (ldb (byte 32 0) (- target off)))))
        (put 0 #x00505847) (put 20 fragment)
        (put 36 (- 1 fragment)) (field 40 #x140) (field 44 #x200)
        (put 60 2) (field 64 #x300) (field 72 #x300) (field 76 #x300)
        (put 144 1) (field 148 #x100)
        (put #x100 (logior 14 (ash 0 16))) (put #x104 0)           ; container 14: SA0, no words
        (put #x140 0) (put #x144 (logior 0 (ash 4 8)))             ; an F32 attribute of 4 components
        (put #x148 1) (put #x14C 0)                                ; array size 1, resource PA0
        (if (= fragment 0)
            (put #x210 #x800)                                      ; vo1: colour 0
            (progn (put #x208 0)                                   ; out-reg 0, out-type F32
                   (put #x20C 1) (field #x210 #x240)               ; one input descriptor
                   (put #x240 #x00C0000F) (put #x244 0) (put #x248 #x30) (put #x24C 0))) ; TEXCOORD0, 4 registers
        (let ((code (low-words64
                     (if (= fragment 0)
                         (list (low-nmad 'v32nmad-add :dest-bank 1 :dest-n 0 :src2-ext 1 :src2-bank 2 :src2-n 1)
                               (low-nmad 'v32nmad-mul :dest-bank 1 :dest-n 2 :src2-n 0))
                         (list (low-nmad 'v32nmad-mul :dest-bank 2 :dest-n 0 :src2-ext 1 :src2-bank 2 :src2-n 2)
                               (low-nmad 'v32nmad-max :dest-bank 2 :dest-n 0 :src2-ext 1 :src2-bank 1 :src2-n 0))))))
          (loop for c in code for i from (floor #x300 4) do (setf (nth i w) c))))
      w)))

(defmacro low-array (form)
  (let ((w (eval form)))
    `(make-array ,(length w) :element-type '(unsigned-byte 32) :initial-contents ',w)))

(defparameter *low-harness* (low-array (low-harness)))
(defparameter *low-vgxp* (low-array (low-gxp 0)))
(defparameter *low-fgxp* (low-array (low-gxp 1)))
(declaim (type (simple-array (unsigned-byte 32) (26)) *low-harness*)
         (type (simple-array (unsigned-byte 32) (224)) *low-vgxp* *low-fgxp*))
(defmacro low-nan-preserve ()
  (if (isa.vk:vk-limit isa.vk::shader-signed-zero-inf-nan-preserve-float32) 1 0))

(defvar *low-key* (make-usse-shade-key))
(declaim (type usse-shade-key *low-key*))

(defun low-compile-code (addr count fragment)
  (declare (type u32 addr count fragment))
  (when (= (ussegrv-code-graph *gs-iface* addr count fragment) 0) (return-from low-compile-code 0))
  (setq *gs-use-iface* 1 *gs-harness* 1 *gs-sb-set* 2 *gs-sb-base* 0 *gs-sb-readonly* 0
        *gs-nan-preserve* (low-nan-preserve) *gs-denorm-preserve* 0)
  (grvspv-compile-stage (if (= fragment 1) (gfx-code shade-stage fragment) (gfx-code shade-stage vertex))))

(defun low-compile-gxp (addr stage key)
  (declare (type u32 addr stage) (type usse-shade-key key))
  (when (= (ussegrv-translate-graph *gs-iface* addr stage key) 0) (return-from low-compile-gxp 0))
  (setq *gs-use-iface* 1 *gs-harness* 0 *gs-sb-set* 1 *gs-sb-base* 0 *gs-sb-readonly* 1
        *gs-nan-preserve* (low-nan-preserve) *gs-denorm-preserve* 0)
  (grvspv-compile-stage stage))

(defun low-report (name n)
  (declare (type u32 n))
  (let ((h #xCBF29CE484222325))
    (declare (type (unsigned-byte 64) h))
    (dotimes (i n) (setq h (wrap 64 (* (logxor h (aref *gs-words* i)) #x100000001B3))))
    (host-write-string name)
    (host-write-string " words ")
    (host-write-dec n)
    (host-write-string " why ")
    (host-write-dec *ug-why*)
    (host-write-string " hash ")
    (host-write-hex h 16)
    (host-newline)
    (low-save name n)))

(declaim (notinline low-save))
(defun low-save (name n) (declare (ignore name n)) nil)

(define-entry main "main" ()
  (dotimes (i 26) (mem-write 32 (+ #x10000 (* 4 i)) (aref *low-harness* i) :le))
  (dotimes (i 224)
    (mem-write 32 (+ #x20000 (* 4 i)) (aref *low-vgxp* i) :le)
    (mem-write 32 (+ #x30000 (* 4 i)) (aref *low-fgxp* i) :le))
  (low-report "harness" (low-compile-code #x10000 13 0))
  (let* ((key *low-key*)
         (vn (low-compile-gxp #x20000 (gfx-code shade-stage vertex) key))
         (vin (sif-in-used *gs-iface*))
         (vout (sif-out-used *gs-iface*)))
    (declare (type u32 vn vin vout))
    (low-report "vertex" vn)
    (low-report "fragment" (low-compile-gxp #x30000 (gfx-code shade-stage fragment) key))
    (let ((cn (low-compile-gxp #x30000 (gfx-code shade-stage vertex) key)))
      (declare (type u32 cn))
      (host-write-string "stage-check: vertex words ")
      (host-write-dec vn)
      (host-write-string ", fragment as vertex words ")
      (host-write-dec cn)
      (host-write-string " why ")
      (host-write-dec *ug-why*)
      (host-write-string "; inputs ")
      (host-write-hex vin 8)
      (host-write-string " outputs ")
      (host-write-hex vout 8)
      (host-newline))))

#-ctil (main)
