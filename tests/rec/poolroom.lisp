;; A block's room for its constant pool's reads (src/rec/guest.lisp, rec-room-p):
;; the reads' own bound ends the block, not the bound of the values it reads.
;; Without the reads' bound, 513 reads past the values' 512 would leave no room.
(in-package :rec)

(setq *rec-pos* 0 *rec-npool* 0 *rec-nfix* 513)
(format t "at 513 reads, past the values' bound: room ~:[no~;yes~]~%" (rec-room-p))
(setq *rec-nfix* (+ (- +rec-pool-loads+ +rec-pool-insn-loads+) 1))
(format t "at ~D reads, past the reads' bound: room ~:[no~;yes~]~%"
        *rec-nfix* (rec-room-p))
