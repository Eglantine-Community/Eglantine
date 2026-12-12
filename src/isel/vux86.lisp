;;;; vux86.lisp - the PS2 vector units' upper (FMAC) instructions -> x86-64, a client of the generic front (front.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; VF and ACC are 128-bit registers (src/isa/vu/state.lisp), an FMAC operation a map of their lanes
;;;; (src/isa/vu/micro.lisp's VU-FMAC), its arithmetic the EE's (src/isa/mips/eefloat.lisp's macros):
;;;; the front reads it as the SPU's (spux86.lisp), and the cover takes it to x86-64's vector forms.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(vu-x86-search vu-x86-tilings vu-x86-tilings-of verify-vu-x86 prove-vu-variant print-vu-x86
            print-vu-x86-proofs dump-vu-x86-tilings))

  (defvar *vu-x86-tilings* nil
    "the plans VU1's blocks take (VU-X86-TILINGS), kept by recplans.lisp; the kit's plans files
     (<build>/gen/vux86pl<k>.lisp, DUMP-VU-X86-TILINGS) add theirs to it")

  (defparameter *vu-x86-rec-groups*
    (list (list 'isa.vu::mul 'isa.vu::mulq 'isa.vu::muli 'isa.vu::mula))
    "the uppers whose plans VU1's blocks take (src/rec/ps2x86.lisp), those isel_vux86 checks and proves, in
     the groups searched together: each group a search of its own, a part of the kit's plans
     (DUMP-VU-X86-TILINGS) and a key of its own in the search cache. A sum's or MADD's search alone takes
     minutes and much of ctil's cons container: such a group is a part of its own")

  (defparameter *vu-x86-rec-names* (reduce #'append *vu-x86-rec-groups*)
    "the uppers of *VU-X86-REC-GROUPS*")

  (defun vu-x86-search (&optional names (strategy :cover))
    "VU-UPPER -> x86-64 variants via the generic DEFINSN front (GUEST-SEARCH)"
    (guest-search 'isa.vu::vu-upper (isel-host :x86) :names names :strategy strategy))

  (defun vu-x86-tilings-of (names)
    "the plans of NAMES, through the build's search cache (PAIR-SEARCH): a test that runs again on the
     same inputs reads them back instead of searching again"
    (pair-search (format nil "VU-UPPER -> x86-64:~{ ~(~A~)~}" names) (lambda () (vu-x86-search names))))

  (defun vu-x86-tilings ()
    "the plans of *VU-X86-REC-GROUPS*, each group through the build's search cache (PAIR-SEARCH)"
    (or *vu-x86-tilings* (loop for names in *vu-x86-rec-groups* append (vu-x86-tilings-of names))))

  (defun dump-vu-x86-tilings (&optional (part 0) (parts 1))
    "print the plans of group PART of *VU-X86-REC-GROUPS* (one part each, PARTS of them) as a file that adds
     them to *vu-x86-tilings*: each group's search is a ctil of its own, its own cons container, and the
     parts run at once (cmake/pairplans.cmake)"
    (unless (= parts (length *vu-x86-rec-groups*))
      (error "vux86: ~D parts for ~D groups" parts (length *vu-x86-rec-groups*)))
    (let ((ts (vu-x86-tilings-of (nth part *vu-x86-rec-groups*))) (*print-pretty* nil))
      (format t ";;;; vux86pl~D.lisp - the VU-UPPER -> x86-64 plans of this build, part ~D of ~D (cmake/isplans.cmake). GENERATED.~%"
              part (1+ part) parts)
      (format t "(in-package :isel)~%")
      (let ((*package* (find-package :keyword)))
        (format t "(setq isel::*vu-x86-tilings* (append isel::*vu-x86-tilings* '")
        ;; a plan's lists held more than once labelled (a sum's plans share much: unlabelled, MADD's
        ;; are hundreds of megabytes)
        (let ((*print-circle* t)) (prin1 ts))
        (format t "))~%(setq isel::*x86-plan-tiles* (append isel::*x86-plan-tiles* '")
        (prin1 (x86-plan-tiles (loop for x in ts append (loop for v in (cdr x) append (mapcar #'cdr (third v))))))
        (format t "))~%"))))

  (defun verify-vu-x86 (name variant samples)
    (verify-guest-variant 'isa.vu::vu-upper (isel-host :x86) name variant samples))

  (defun prove-vu-variant (name variant)
    (prove-guest-variant 'isa.vu::vu-upper (isel-host :x86) name variant))

  (defun print-vu-x86 (names &optional (samples 0))
    (print-guest-tilings 'isa.vu::vu-upper (isel-host :x86) (vu-x86-tilings-of names) :samples samples))

  (defun print-vu-x86-proofs (names)
    (print-guest-proofs "vu-upper -> x86-64" 'isa.vu::vu-upper (isel-host :x86) (vu-x86-tilings-of names))))

;; the kit makes these ahead, one part per group of *VU-X86-REC-GROUPS* (pair.lisp, cmake/kit.cmake)
(define-pair-plans "vux86" dump-vu-x86-tilings :parts 1)
