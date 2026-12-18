;; m68000 -> x86-64: the zero-file auto pair (XSPE_AUTO_PAIR_m68kx86, autopair.lisp), every instruction searched,
;; its variants sampled and proved; then the single-unit register/state-only plans the Mega Drive's recompiler
;; takes (src/rec/guest.lisp's rec-filter-one-unit-plans), verified on 50 random inputs and proved by SAT.
(in-package :isel)

(defun m68k-test-one-unit-p (insn)
  (let* ((info (find-isa (insn-isa insn)))
         (bits (core::isa-word-bits info))
         (ctrl (core::find-control (insn-isa insn)))
         (unit (* 8 (or (getf ctrl :insn-align)
                        (let ((b (getf ctrl :insn-bytes))) (and (integerp b) b))
                        (ceiling bits 8))))
         (low (max 0 (- bits unit))))
    (and (zerop (ldb (byte low 0) (insn-mask insn)))
         (every (lambda (f) (>= (second f) low)) (insn-fields insn)))))

(defun m68k-test-reads-memory-p (plan)
  (and (consp plan)
       (or (eq (car plan) :mem)
           (loop for y on plan thereis (m68k-test-reads-memory-p (car y))))))

(defun m68k-test-block-tilings ()
  (loop for (name . variants) in (m68kx86-plans)
        for kept = (and (m68k-test-one-unit-p (find-insn 'isa.m68k::m68000 name))
                        (remove-if-not (lambda (v)
                                         (every (lambda (w)
                                                  (and (member (caar w) '(:gpr :gpr-then :rf :slot :field))
                                                       (not (m68k-test-reads-memory-p (cdr w)))))
                                                (third v)))
                                       variants))
        when kept collect (cons name kept)))

(print-auto-pair "m68000 -> x86-64" 'isa.m68k::m68000 (m68kx86-plans) (m68kx86-refusals))
(let ((tilings (m68k-test-block-tilings)))
  (print-guest-tilings 'isa.m68k::m68000 (isel-host :x86) tilings :samples 50)
  (print-guest-proofs "m68000 -> x86-64" 'isa.m68k::m68000 (isel-host :x86) tilings))
