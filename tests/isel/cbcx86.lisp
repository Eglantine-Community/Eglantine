;; The C bitcode on x86-64 (the auto pair, autopair.lisp): its coverage, each instruction without a
;; plan with its reason; then every plan run against the bitcode's own semantics on random samples (hcall's
;; samples print the resolute's answer, -ENOSYS, once for the interpreter and once for the plan's call), then
;; proved by SAT
(in-package :isel)

(print-auto-pair "cbc -> x86-64" 'isa.cbc::cbc (cbcx86-plans) (cbcx86-refusals))
(print-guest-tilings 'isa.cbc::cbc (isel-host :x86) (cbcx86-plans) :samples 64)
(print-guest-proofs "cbc -> x86-64" 'isa.cbc::cbc (isel-host :x86) (cbcx86-plans))
