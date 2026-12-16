;;;; guest-cbc.lisp - the C bitcode as a guest of any host: what its plans search, prove and keep.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The bitcode tools/xcc lowers C to (src/isa/cbc) on a host's tiles, for each host alike: its
;;;; instructions are small, one operator of C each, so every one is searched (the generic front,
;;;; GUEST-SEARCH) but hcall, which has no plan (the JIT runs it in the interpreter, with no host function
;;;; there; an ahead-of-time object writes the host call itself; a search would sample the host's
;;;; answer); then only the variants the prover proves are kept (cbcx86.lisp's rule: the samples alone
;;;; once passed utof32 onto VCVTUSI2SS's 32-bit form). An instruction left with none runs in the
;;;; interpreter, called from its block. The recompiler finds a host's plans here when no pair file names
;;;; them (src/rec/guest.lisp, REC-HOST-TILINGS): cbcaot_a64's A64 (tools/xcc/README.md, "AArch64").

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(cbc-host-search cbc-host-tilings))

  ;; the bitcode's division by zero raises: its plans test it, and the block runs the instruction in the
  ;; interpreter there (front.lisp, *TRAP-GUESTS*)
  (pushnew 'isa.cbc::cbc *trap-guests*)

  (defvar *cbc-host-tilings* nil "((host . plans) ...): each host's plans, once known in this process")

  (defun cbc-host-search (host &optional names (strategy :cover))
    "cbc -> HOST (an ISEL-HOST key) variants via the generic DEFINSN front: every instruction but hcall, or
     NAMES"
    (if names
        (guest-search 'isa.cbc::cbc (isel-host host) :names names :strategy strategy)
        (append (guest-search 'isa.cbc::cbc (isel-host host)
                              :names (remove "HCALL" (mapcar #'insn-name (isa-insn-list 'isa.cbc::cbc))
                                             :key #'symbol-name :test #'string=)
                              :strategy strategy)
                (list (list 'isa.cbc::hcall)))))

  (defun cbc-host-tilings (host)
    "the recompiler's plans on HOST: CBC-HOST-SEARCH of every instruction, the proved variants only, from the
     build's search cache when it has them (PAIR-SEARCH)"
    (or (cdr (assoc host *cbc-host-tilings*))
        (let ((plans (pair-search (format nil "cbc -> ~A" (symbol-name host))
                                  (lambda ()
                                    (loop for (name . variants) in (cbc-host-search host)
                                          collect (cons name
                                                        (remove-if-not
                                                         (lambda (v)
                                                           (eq (car (prove-guest-variant 'isa.cbc::cbc (isel-host host)
                                                                                         name v))
                                                               :proved))
                                                         variants)))))))
          (push (cons host plans) *cbc-host-tilings*)
          plans))))
