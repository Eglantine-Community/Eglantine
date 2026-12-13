;; INSN-UNIFY-HOOK returns a closure used across DEFINSN hosts: recursing on (- pat)
;; (for example (- (wrap 5 shamt)) against a negative constant shift) must not rely on
;; an escaping LABELS binding.
(in-package :isel)

(let ((*print-pretty* nil)
      (h (insn-unify-hook 64)))
  (format t "neg-var: ~S~%" (funcall h '(- imm) -12 '(imm) nil))
  (format t "neg-wrap: ~S~%" (funcall h '(- (wrap 5 shamt)) -3 '(shamt) nil))
  (format t "neg-mask: ~S~%" (funcall h '(- (logand shamt 31)) -7 '(shamt) nil))
  (format t "neg-wrap-oob: ~S~%" (funcall h '(- (wrap 5 shamt)) -32 '(shamt) nil))
  (format t "neg-conflict: ~S~%" (funcall h '(- (wrap 5 shamt)) -3 '(shamt) '((shamt . 4))))
  (format t "neg-agree: ~S~%" (funcall h '(- (wrap 5 shamt)) -3 '(shamt) '((shamt . 3))))
  (format t "sext-neg: ~S~%" (funcall h '(sext 16 imm) -1 '(imm) nil))
  (format t "wrap-sext: ~S~%" (funcall h '(wrap 32 (sext 16 imm)) #xffffffff '(imm) nil)))
