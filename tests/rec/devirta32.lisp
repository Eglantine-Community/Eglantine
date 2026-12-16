;; the devirtualisation strategy (src/rec/devirt.lisp) on A32 code: the fold made from the A32 description (no A32
;; case in it), the RTTI reader (src/core/rtti.lisp) of the aapcs32 object model (4-byte pointers, little-endian, a
;; function pointer's bit 0 selecting T32: :mode-bit 0) over the image of tests/rec/devirtimg.lisp, some of its
;; functions T32 (BASE-FOO, LEAF-BAR, MIX-EXTRA: their pointers odd). Each instruction's condition is its own field:
;; AL writes, another condition may (a load then unknown, a call decided for where it is taken). A call through BX or
;; BLX (or a write of the pc that interworks) gives the target's instruction set from the slot's bit 0, PREFIX-MODE.
;; The words are llvm-mc 23.1.6's (-triple=armv7a-none-eabi -show-encoding) for the listed instructions. Each
;; indirect branch through a slot: its decision (direct, guarded on the vptr, guarded on the slot, none), target and
;; instruction set, or the fold's refusal by name with the value given and the one it should have been

(in-package :core)

(define-rtti dva :abi aapcs32 :read img-read :classes 64 :vtables 64 :bases 64 :sites 16)

(defparameter *thumb* '(:base-foo :leaf-bar :mix-extra))
(img-clear 0)
(defparameter *m* (itanium-image 4 (lambda (f) (logior (fn-addr f) (if (member f *thumb*) 1 0)))))
;; the vtable of a class built with no RTTI gives BASE-FOO's A32 word in slot 1, where every other vtable gives its
;; T32 one: one function, two instruction sets
(img-put 4 (+ (nth 6 (getf *m* :aps)) 4) (fn-addr :base-foo))
;; an object at #x103800 in writable data (past the read-only range), its vptr Leaf's
(img-put 4 #x103800 (nth 2 (getf *m* :aps)))
(dva-reset)
(dva-ranges #x100000 #x104000 #x101000 #x103000 #x100000 #x101000)
(dva-learn) (dva-scan) (dva-finish)
(format t "vtables: ~{#x~X~^ ~}~%" (loop for v below dva-nvt collect (aref dva-vt-ap v)))

(in-package :rec)
(define-rec-devirt dvb :isa isa.a32::a32 :decode isa.a32::a32-decode :rtti core::dva :abi aapcs32)

(defparameter *code*
  '((:begin "a constructor's store, a copy of the object's register, then the call: proven, a T32 target")
    (#xe3012220 "movw r2, #0x1220 (Derived's vtable)") (#xe3402010 "movt r2, #16") (#xe5802000 "str r2, [r0]")
    (#xe1a04000 "mov r4, r0") (#xe5943000 "ldr r3, [r4]") (#xe5933004 "ldr r3, [r3, #4] (slot 1)")
    (#xe12fff33 "blx r3")
    (:note "a slot of a vtable whose address is a constant, called where Z is clear: an A32 target")
    (#xe3015220 "movw r5, #0x1220") (#xe3405010 "movt r5, #16") (#xe5956008 "ldr r6, [r5, #8]")
    (#x112fff36 "blxne r6")
    (:note "an object at a known address: its vptr seen now (Leaf's), the call guarded")
    (#xe3031800 "movw r1, #0x3800") (#xe3401010 "movt r1, #16") (#xe5912000 "ldr r2, [r1]")
    (#xe5923008 "ldr r3, [r2, #8]") (#xe12fff33 "blx r3")
    (:note "a load under a condition: the register unknown")
    (#x15923004 "ldrne r3, [r2, #4]") (#xe12fff33 "blx r3")
    (:begin "an object not known: slot 3, which one vtable has; a tail call through BX")
    (#xe5903000 "ldr r3, [r0]") (#xe593300c "ldr r3, [r3, #12]") (#xe12fff13 "bx r3")
    (:note "the same through a write of the pc (mov pc, r3: ALUWritePC interworks on v7)")
    (#xe5903000 "ldr r3, [r0]") (#xe593300c "ldr r3, [r3, #12]") (#xe1a0f003 "mov pc, r3")
    (:begin "an object not known: slot 1, one function in every vtable that has it, in two instruction sets")
    (#xe5903000 "ldr r3, [r0]") (#xe5933004 "ldr r3, [r3, #4]") (#xe1a0c003 "mov r12, r3") (#xe12fff3c "blx r12")
    (:begin "a load straight into the pc: no cell, nothing decided")
    (#xe5903000 "ldr r3, [r0]") (#xe593f00c "ldr pc, [r3, #12]")))

(let ((pc #x100000))
  (dolist (x *code*)
    (cond ((eq (first x) :begin) (dvb-begin) (format t "-- ~A~%" (second x)))
          ((eq (first x) :note) (format t "-- ~A~%" (second x)))
          (t (let ((k (dvb-step (first x) pc)))
               (format t "  ~A~A~%" (second x)
                       (cond ((> dvb-refused 0)
                              (format nil ": refused (~A), given #x~X, active #x~X"
                                      (nth dvb-refused *dv-refusals*) dvb-given dvb-active))
                             ((= k 0) "")
                             ((= k 2) (format nil ": guarded on the vptr #x~X, target ~A, ~A, why ~D"
                                              core::dva-guard (core::fn-name core::dva-target)
                                              (if (= dvb-mode 1) "T32" "A32") core::dva-why))
                             (t (format nil ": ~A, target ~A, ~A, why ~D" (if (= k 1) "direct" "guarded on the slot")
                                        (core::fn-name core::dva-target) (if (= dvb-mode 1) "T32" "A32")
                                        core::dva-why)))))))
    (setq pc (+ pc 4))))
(format t "branches through a slot ~D: none ~D (of them refused ~D), direct ~D, guarded on the vptr ~D, guarded on ~
           the slot ~D~%"
        (aref dvb-counts 0) (aref dvb-counts 1) (aref dvb-counts 5) (aref dvb-counts 2) (aref dvb-counts 3)
        (aref dvb-counts 4))
