;; A host form whose immediate picks its function, the immediate solved as a hole (src/isel/port.lisp,
;; PORT-IMM-IMPROVE; Liz's choice on #485): VPTERNLOGD on the SPU's bitwise instructions, the build CPU
;; with every feature (hostall). For each plan the form wins, its immediate against the SDM's table read
;; off the SPU interpreter: entry k (k = dest << 2 | src1 << 1 | src2) is bit 0 of rt with each operand's
;; register all ones where k's bit for it is set, all zeros where it is clear; an entry whose operands are
;; one register with two different bits is not determined. Then an offer dearer than the plan in hand:
;; not kept.
(in-package :isel)
(setq *print-pretty* nil)

(defun plan-root-imm (plan)
  "-> (form operand-registers imm) of a plan whose root is a form with a fixed immediate, or nil"
  (when (and (consp plan) (eq (car plan) :op))
    (let ((args (cddddr plan)) (kinds (fourth plan)))
      (when (find-if (lambda (k) (and (consp k) (eq (car k) :imm))) kinds)
        (list (second plan)
              (loop for a in args for k in kinds when (eq k :v128) collect (second (second a)))
              (second (nth (position-if (lambda (k) (and (consp k) (eq (car k) :imm))) kinds) args)))))))

(defun reg-number (r) (cdr (assoc r '((isa.spu::ra . 1) (isa.spu::rb . 2) (isa.spu::rc . 4)))))

(defun sdm-table (asm regs)
  "-> (imm . determined) of the function of ASM (an assembler list, rt 3) over the registers REGS (dest src1
   src2), read off the interpreter"
  (let ((imm 0) (det 0))
    (dotimes (k 8)
      (let ((vals nil) (ok t))
        (loop for r in regs for b in '(2 1 0)
              do (let* ((v (if (logbitp b k) (1- (ash 1 128)) 0)) (have (assoc r vals)))
                   (cond ((null have) (push (cons r v) vals))
                         ((/= (cdr have) v) (setq ok nil)))))
        (when ok
          (setq det (logior det (ash 1 k)))
          (when (logbitp 0 (spu-run-insn asm
                                         (mapcar (lambda (c) (cons (reg-number (car c)) (cdr c))) vals)))
            (setq imm (logior imm (ash 1 k)))))))
    (cons imm det)))

;; 1. the SPU's bitwise instructions: the plan each gets, and where VPTERNLOGD wins, its immediate
(dolist (x (auto-pair-tilings-of 'isa.spu::spu :x86 '(isa.spu::selb isa.spu::nor isa.spu::eqv isa.spu::nand isa.spu::orc
                                                  isa.spu::andc isa.spu::xor)))
  (let* ((v (second x)) (plan (cdr (first (third v)))) (root (plan-root-imm plan)))
    (if root
        (let ((want (sdm-table (if (eq (car x) 'isa.spu::selb) '(isa.spu::selb 3 1 2 4) (list (car x) 3 1 2))
                               (second root))))
          (format t "~(~A~) [~D]: ~(~A~) of~{ ~(~A~)~} imm ~2,'0X; the SDM's table from the interpreter: ~2,'0X on the ~D entries determined: ~A~%"
                  (car x) (first v) (first root) (second root) (third root) (car want) (logcount (cdr want))
                  (if (= (logand (third root) (cdr want)) (logand (car want) (cdr want))) "the same" "DIFFERENT")))
        (format t "~(~A~) [~D]: ~(~A~), no immediate solved~%" (car x) (first v)
                (if (and (consp plan) (eq (car plan) :op)) (second plan) plan)))))

;; 2. an offer dearer than the plan in hand (cost 1): not kept, the refusal counted
(let* ((isa 'isa.spu::spu) (host (isel-host :x86)) (sl (guest-slots isa)) (fl (guest-files isa)))
  (with-isel-host (host)
    (let* ((*static-p* #'static-p)
           (*uwidth-leaf* (guest-uwidth-leaf-for isa :slots sl))
           (*pure-fns* (guest-readers isa))
           (*prove-isa* isa)
           (tiles (guest-tiles isa *tile-source* :slots sl :files fl))
           (*tile-source* (lambda () tiles))
           (before (or (getf (port-stats) :cost-rejected) 0)))
      (multiple-value-bind (c p)
          (port-imm-improve '(wrap 128 (logior (:reg isa.spu::ra) (wrap 128 (lognot (:reg isa.spu::rb))))) :v128 128
                            1 '(:leaf held) :slots sl :isa isa)
        (format t "an offer dearer than the plan in hand: kept ~D ~S, refusals counted ~D~%"
                c p (- (or (getf (port-stats) :cost-rejected) 0) before))))))
