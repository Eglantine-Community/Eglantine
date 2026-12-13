;;;; slotmodel.lisp - a host's vector slots as regclass.lisp's file model: where a value may live, and its prices.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The placement of a block's vector values (guest registers and plan temporaries) is regclass.lisp's
;;;; problem (SOLVE-REGISTER-PLACEMENT): values with weighted uses and live ranges, homes in files of a
;;;; capacity, prices for a use in each file and for a move between files, and :spill (memory). This file
;;;; makes that model from the host's description, with nothing written by hand:
;;;;
;;;;   :vec   the units of the vector file every encoding names (src/core/regs.lisp, REGS-REACHED :every),
;;;;          less those of which the ABI keeps a bit across a call (ABI-CALLEE-SAVED-SLOTS): any form's
;;;;          operand there costs nothing more
;;;;   :wide  the units only the widest encoding names (x86-64's xmm16-xmm31 with AVX-512VL): an operand of
;;;;          a form of that encoding costs nothing more; any other form's moves it to :vec and back (the
;;;;          old bounce of a non-EVEX form, now a reach price)
;;;;   :park  with PARK, the upper lanes of the next wider view (x86-64's ymmh units: REGS-SLOTS of ymm n),
;;;;          where a value waits while it is not read: a use moves it to :vec by the lane's get and back by
;;;;          its put (lanes.lisp, LANE-PRICE, proved and priced by the build's cost model); a lane no form
;;;;          reaches is no home
;;;;
;;;; A value's uses are the roles :vec (any form's operand) and :vec-evex (an operand of a form of the
;;;; widest encoding only). The prices are the cost model's: MOVE, a vector register move, and SPILL, a
;;;; store and a load of the state, are the caller's (the recompiler's emitter knows which forms it writes).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defun slot-names (file numbers)
    "the homes of FILE's registers NUMBERS as regclass names them: keywords, FILE and the number (:XMM5)"
    (mapcar (lambda (n) (intern (format nil "~A~D" (symbol-name file) n) :keyword)) numbers))

  (defun slot-file-model (state file &key (model nil model-p) abi park-view host (move 1) (spill 10) (name :slots))
    "-> regclass's model (MAKE-HOST-FILE-MODEL) of STATE's vector FILE for the host MODEL (a model's name, as
     REGS-REACHED takes it) and ABI (its :callee-saved-bits), the files :vec, :wide and, with PARK-VIEW (a
     view whose low part is FILE, as x86-64's ymm), :park of its upper lanes, priced on HOST (an isel host
     table, LANE-PRICE); MOVE a register move's price, SPILL a store and a load's. MODEL given as nil: a
     model with no feature, so no encoding that needs one"
    (let* ((mk (if model-p (list :model model) nil))
           (kept (and abi (mapcar #'first (abi-callee-saved-slots abi state))))
           (free (lambda (ns) (remove-if (lambda (n) (member (regs-unit state file n) kept)) ns)))
           (all (funcall free (apply #'regs-reached state file mk)))
           (every (funcall free (apply #'regs-reached state file :every t mk)))
           (wide (remove-if (lambda (n) (member n every)) all))
           (w (rf-unit-bits state (regs-file state file)))
           (files (list (make-regfile-spec :name :vec :width w :regs (slot-names file every)
                                           :roles '((:vec . 0) (:vec-evex . 0)))))
           (moves nil))
      (when wide
        (setq files (append files (list (make-regfile-spec :name :wide :width w :regs (slot-names file wide)
                                                           :roles '((:vec-evex . 0))))))
        (setq moves (append moves (list (list :wide :vec move) (list :vec :wide move)))))
      (when park-view
        (let* ((view (regs-file state park-view))
               (vw (static-value (rf-width view) nil))
               ;; the lanes above the view's low register (its slots after the first, each at the sum of the
               ;; widths before it): (register unit-file lsb)
               (lanes (loop for n in every
                            for slots = (regs-slots state park-view n)
                            append (let ((at (third (first slots))))
                                     (loop for (u nil sw) in (rest slots)
                                           collect (prog1 (list n (getf (aref (regs-units state) u) :file) at)
                                                     (incf at sw))))))
               (priced (remove-if-not (lambda (l)
                                        (multiple-value-bind (get put) (lane-price host vw w (third l) (first l))
                                          (and get put)))
                                      lanes)))
          (when priced
            (multiple-value-bind (get put) (lane-price host vw w (third (first priced)) (first (first priced)))
              (setq files (append files (list (make-regfile-spec :name :park :width w
                                                                 :regs (mapcar (lambda (l) (first (slot-names (second l) (list (first l))))) priced)
                                                                 :roles nil))))
              (setq moves (append moves (list (list :park :vec (first get)) (list :vec :park (first put)))))))))
      (make-host-file-model :name name :files files :moves moves :spill-cost spill))))
