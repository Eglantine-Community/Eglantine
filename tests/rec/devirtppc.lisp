;; the devirtualisation strategy (src/rec/devirt.lisp) on PowerPC code as the PS3's PPU programs have it: the fold
;; made from the PPU description (no PowerPC case in it), the RTTI reader (src/core/rtti.lisp) of the ppc64-elf object
;; model (4-byte pointers, a slot the address of an 8-byte OPD {entry, TOC}, big-endian) over the image of
;; tests/rec/devirtimg.lisp. A virtual call loads the vptr, the slot (an OPD's address), the OPD's entry and TOC, and
;; calls through CTR (mtctr, bctrl): the decision is at the bctrl, through the CTR the fold follows as a cell. The
;; words are llvm-mc 23.1.6's (-triple=powerpc64-unknown-linux-gnu -show-encoding) for the listed instructions. Each
;; indirect branch through a slot: its decision (direct, guarded on the vptr, guarded on the slot, none), target and
;; TOC, or the fold's refusal by name with the value given and the one it should have been

(in-package :core)

(define-rtti dvp :abi ppc64-elf :read img-read :classes 64 :vtables 64 :bases 64 :sites 16)

;; the OPDs at #x103000, 8 bytes apart: the function's entry, then a TOC of #x1F0000 + its number; MIX-EXTRA's entry
;; 2 bytes past its code, a word no branch through CTR reaches (bcctr clears the target's low two bits)
(img-clear 1)
(defparameter *m* (itanium-image 4 (lambda (f)
                                     (let ((d (+ #x103000 (* 8 (position f *fns*)))))
                                       (img-put 4 d (+ (fn-addr f) (if (eq f :mix-extra) 2 0)))
                                       (img-put 4 (+ d 4) (+ #x1F0000 (position f *fns*)))
                                       d))))
;; an object at #x103800 in writable data (past the read-only range), its vptr Leaf's
(img-put 4 #x103800 (nth 2 (getf *m* :aps)))
(dvp-reset)
(dvp-ranges #x100000 #x104000 #x101000 #x102F00 #x100000 #x101000)
(dvp-learn) (dvp-scan) (dvp-finish)
(format t "vtables: ~{#x~X~^ ~}~%" (loop for v below dvp-nvt collect (aref dvp-vt-ap v)))

(in-package :rec)
(define-rec-devirt dvq :isa isa.ppc::ppu :decode isa.ppc:ppu-decode :rtti core::dvp :abi ppc64-elf)

(defparameter *code*
  '((:begin "a constructor's store, a copy of the object's register, then the call through CTR: proven")
    (#x3d200010 "lis r9, 16 (addis r9, 0, 16: RA 0 reads 0)") (#x61291220 "ori r9, r9, 0x1220 (Derived's vtable)")
    (#x91230000 "stw r9, 0(r3)") (#x7c7f1b78 "mr r31, r3 (or r31, r3, r3)") (#x813f0000 "lwz r9, 0(r31)")
    (#x81290004 "lwz r9, 4(r9) (slot 1: an OPD's address)") (#x80090000 "lwz r0, 0(r9) (the OPD's entry)")
    (#xf8410028 "std r2, 40(r1)") (#x80490004 "lwz r2, 4(r9) (the OPD's TOC)") (#x7c0903a6 "mtctr r0")
    (#x4e800421 "bctrl") (#xe8410028 "ld r2, 40(r1)")
    (:note "a slot of a vtable whose address is a constant, called where CR0's EQ bit is clear")
    (#x3d400010 "lis r10, 16") (#x614a1220 "ori r10, r10, 0x1220") (#x816a0008 "lwz r11, 8(r10)")
    (#x818b0000 "lwz r12, 0(r11)") (#x7d8903a6 "mtctr r12") (#x4c820421 "bnectrl")
    (:note "an object at a known address: its vptr seen now (Leaf's), the call guarded")
    (#x3c800010 "lis r4, 16") (#x60843800 "ori r4, r4, 0x3800") (#x80a40000 "lwz r5, 0(r4)")
    (#x80a50008 "lwz r5, 8(r5)") (#x80050000 "lwz r0, 0(r5)") (#x7c0903a6 "mtctr r0") (#x4e800421 "bctrl")
    (:note "the slot's word itself in CTR: an OPD's address, no code")
    (#x7ca903a6 "mtctr r5") (#x4e800420 "bctr")
    (:begin "an object not known: slot 3, which one vtable has, its OPD's entry not word-aligned")
    (#x81230000 "lwz r9, 0(r3)") (#x8129000c "lwz r9, 12(r9)") (#x80090000 "lwz r0, 0(r9)") (#x7c0903a6 "mtctr r0")
    (#x4e800421 "bctrl")
    (:begin "an object not known: slot 1, the same function in every vtable that has it, called through LR")
    (#x81230000 "lwz r9, 0(r3)") (#x81290004 "lwz r9, 4(r9)") (#x80090000 "lwz r0, 0(r9)") (#x7c0803a6 "mtlr r0")
    (#x4e800021 "blrl")
    (:note "LR written by the call: its slot gone")
    (#x7c0802a6 "mflr r0") (#x7c0903a6 "mtctr r0") (#x4e800420 "bctr")
    (:begin "the (RA|0) form as an address: lwz r9, 8(0) reads address 8, no vptr")
    (#x81200008 "lwz r9, 8(0)") (#x80090000 "lwz r0, 0(r9)") (#x7c0903a6 "mtctr r0") (#x4e800420 "bctr")))

(let ((pc #x100000))
  (dolist (x *code*)
    (cond ((eq (first x) :begin) (dvq-begin) (format t "-- ~A~%" (second x)))
          ((eq (first x) :note) (format t "-- ~A~%" (second x)))
          (t (let ((k (dvq-step (first x) pc)))
               (format t "  ~A~A~%" (second x)
                       (cond ((> dvq-refused 0)
                              (format nil ": refused (~A), given #x~X, active #x~X"
                                      (nth dvq-refused *dv-refusals*) dvq-given dvq-active))
                             ((= k 0) "")
                             ((= k 2) (format nil ": guarded on the vptr #x~X, target ~A, TOC #x~X, why ~D"
                                              core::dvp-guard (core::fn-name core::dvp-target) core::dvp-toc core::dvp-why))
                             (t (format nil ": ~A, target ~A, TOC #x~X, why ~D" (if (= k 1) "direct" "guarded on the slot")
                                        (core::fn-name core::dvp-target) core::dvp-toc core::dvp-why)))))))
    (setq pc (+ pc 4))))
(format t "branches through a slot ~D: none ~D (of them refused ~D), direct ~D, guarded on the vptr ~D, guarded on ~
           the slot ~D~%"
        (aref dvq-counts 0) (aref dvq-counts 1) (aref dvq-counts 5) (aref dvq-counts 2) (aref dvq-counts 3)
        (aref dvq-counts 4))
