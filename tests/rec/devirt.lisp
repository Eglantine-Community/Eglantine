;; the devirtualisation strategy (src/rec/devirt.lisp) on A64 code: the fold made from the A64 description (no
;; A64 case in it), the RTTI reader (src/core/rtti.lisp) of the aapcs64 object model over the image of
;; tests/rec/devirtimg.lisp (the classes of tests/core/rtti.lisp: Base; Derived : Base; Leaf : Derived; Other; Mix :
;; Base, Other).
;; The words are llvm-mc 19.1.7's (-triple=aarch64 -show-encoding) for the listed instructions. Each indirect
;; branch through a slot: its decision (direct, guarded on the vptr, guarded on the slot, none) and target

(in-package :core)

(define-rtti dvr :abi aapcs64 :read img-read :classes 64 :vtables 64 :bases 64 :sites 16)

(img-clear 0)
(defparameter *m* (itanium-image 8 #'fn-addr))
;; an object at #x103800 in writable data (past the read-only range), its vptr Leaf's
(img-put 8 #x103800 (nth 2 (getf *m* :aps)))
(dvr-reset)
(dvr-ranges #x100000 #x104000 #x101000 #x103000 #x100000 #x101000)
(dvr-learn) (dvr-scan) (dvr-finish)
(format t "vtables: ~{#x~X~^ ~}~%" (loop for v below dvr-nvt collect (aref dvr-vt-ap v)))

(in-package :rec)
(define-rec-devirt dv :isa isa.a64::a64 :decode isa.a64:a64-decode :rtti core::dvr :abi aapcs64)

(defparameter *code*
  '((:begin "a constructor's store, then the call: proven")
    (#xd2824808 "mov x8, #0x1240 (Derived's vtable)") (#xf2a00208 "movk x8, #16, lsl #16")
    (#xf9000008 "str x8, [x0]") (#xf9400009 "ldr x9, [x0]") (#xf940052a "ldr x10, [x9, #8]")
    (#xd63f0140 "blr x10")
    (:note "the object's register written: its vptr not known")
    (#x91002000 "add x0, x0, #8") (#xf9400009 "ldr x9, [x0]") (#xf940092a "ldr x10, [x9, #16]")
    (#xd63f0140 "blr x10")
    (:note "a slot of a vtable whose address is a constant")
    (#xf940050b "ldr x11, [x8, #8]") (#xd63f0160 "blr x11")
    (:note "an object at a known address: its vptr seen now (Leaf's), the call guarded")
    (#xd2870001 "mov x1, #0x3800") (#xf2a00201 "movk x1, #16, lsl #16") (#xf9400022 "ldr x2, [x1]")
    (#xf9400843 "ldr x3, [x2, #16]") (#xd63f0060 "blr x3")
    (:begin "an object not known: slot 3, which one vtable has")
    (#xf9400004 "ldr x4, [x0]") (#xf9400c85 "ldr x5, [x4, #24]") (#xd63f00a0 "blr x5")
    (:note "slot 0, which every vtable has, all different")
    (#xf9400085 "ldr x5, [x4]") (#xd63f00a0 "blr x5")
    (:note "a tail call through a constant vtable's slot")
    (#xd2824806 "mov x6, #0x1240") (#xf2a00206 "movk x6, #16, lsl #16") (#xf94008c7 "ldr x7, [x6, #16]")
    (#xd61f00e0 "br x7")
    (:begin "the zero register as an address register: nothing known")
    (#xd29fffe8 "mov x8, #0xffff") (#xaa1f03e8 "mov x8, xzr (orr x8, xzr, xzr)") (#xf940050b "ldr x11, [x8, #8]")
    (#xd63f0160 "blr x11")))

(let ((pc #x100000))
  (dolist (x *code*)
    (cond ((eq (first x) :begin) (dv-begin) (format t "-- ~A~%" (second x)))
          ((eq (first x) :note) (format t "-- ~A~%" (second x)))
          (t (let ((k (dv-step (first x) pc)))
               (format t "  ~A~A~%" (second x)
                       (cond ((= k 0) "")
                             ((= k 2) (format nil ": guarded on the vptr #x~X, target ~A, why ~D"
                                              core::dvr-guard (core::fn-name core::dvr-target) core::dvr-why))
                             (t (format nil ": ~A, target ~A, why ~D" (if (= k 1) "direct" "guarded on the slot")
                                        (core::fn-name core::dvr-target) core::dvr-why)))))))
    (setq pc (+ pc 4))))
(format t "branches through a slot ~D: none ~D, direct ~D, guarded on the vptr ~D, guarded on the slot ~D~%"
        (aref dv-counts 0) (aref dv-counts 1) (aref dv-counts 2) (aref dv-counts 3) (aref dv-counts 4))
