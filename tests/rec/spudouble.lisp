;; rec_spuvecd: isel's SPU tilings are the double-precision instructions
;; alone, in an hle build (no FPSCR flags; the rounding modes the pair's seed),
;; so that rec_spuvec's glue makes their emitters and no others. Their search
;; goes through PAIR-SEARCH, kept in the build's search cache, where the
;; fixture rec_spuvecd_search puts it.
(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *spu-glue-tilings* nil)
  (setq *spu-glue-tilings*
        (pair-search "SPU -> x86-64, the double-precision instructions"
                     (lambda ()
                       (auto-pair-search 'isa.spu::spu :x86
                                         :names (list 'isa.spu::dfa 'isa.spu::dfs 'isa.spu::dfm 'isa.spu::dfma 'isa.spu::dfms
                                                      'isa.spu::dfnms 'isa.spu::dfnma 'isa.spu::dfceq 'isa.spu::dfcgt
                                                      'isa.spu::dfcmeq 'isa.spu::dfcmgt 'isa.spu::dftsv 'isa.spu::fesd
                                                      'isa.spu::frds))))))
