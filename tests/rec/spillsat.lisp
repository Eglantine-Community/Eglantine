;; The spill's choice (gen.lisp, SPILL-SELECT) and the exact 0-1 placement on satcore.lisp
;; (src/rec/spillsat.lisp, src/isel/placesat.lisp) with SPILL-SELECT's order as constraints: on every variant of
;; rec_spill's input and of the SPU's plans (rec_bytes_spu's), in each write and operand order, at the map's scratch
;; registers and at each count between all the keys kept in the spill area and none. The two must choose the same
;; keys, with the same needs, and fail to fit together.
(in-package :rec)
(format t "the map's scratch registers: ~D general, ~D XMM~%" +rec-nscratch+ +rec-nvscratch+)

;; rec_spill's variant (tests/rec/spill.lisp): 20 values, each read twice, past the 16 XMM
(let* ((s (loop for i below 20
                collect (op-node 'isa.x86::pand.xmm.xmm/m128
                                 (if (< i 10) '(:leaf (:reg isa.spu::ra)) '(:leaf (:reg isa.spu::rb)))
                                 (list :leaf (+ #x30000 (mod i 10))))))
       (chain (lambda (xs) (reduce (lambda (a b) (op-node 'isa.x86::por.xmm.xmm/m128 a b)) xs)))
       (r (op-node 'isa.x86::pxor.xmm.xmm/m128 (funcall chain s) (funcall chain (reverse s))))
       (v (list 0 nil (list (cons '(:gpr isa.spu::rt) r)) nil)))
  (spill-check-say "rec_spill" (spill-check-plans (list (list 'isa.spu::a v)))))
(spill-check-say "SPU" (spill-check-plans (isel:spu-x86-tilings)))
