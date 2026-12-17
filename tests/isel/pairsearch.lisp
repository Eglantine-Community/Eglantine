;; A pair's plan search that runs past its limit stops, the pair and the
;; limit said (src/isel/front.lisp, pair-search): the kit's lowering waits on
;; the PPU's search, and one that ran on for an hour would look like a hang.
;; With a limit of 0 s the SPU's whole search (AUTO-PAIR-SEARCH) stops after
;; its first instruction.
(in-package :isel)

(setq *pair-search-limit* 0)
(pair-search "SPU -> x86-64" (lambda () (auto-pair-search 'isa.spu::spu :x86)))
(format t "not reached~%")
