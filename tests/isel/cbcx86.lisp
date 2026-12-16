;; The C bitcode on x86-64 (src/isel/cbcx86.lisp, the auto pair): its coverage, each instruction without a
;; plan with its reason; then every plan run against the bitcode's own semantics on random samples (hcall's
;; samples print the resolute's answer, -ENOSYS, once for the interpreter and once for the plan's call), then
;; proved by SAT
(in-package :isel)

(print-auto-pair "cbc -> x86-64" 'isa.cbc::cbc (cbcx86-plans) (cbcx86-refusals))
(print-cbc-x86 64)
(print-cbc-x86-proofs)
