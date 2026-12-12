;; runs prog.lisp's entry under ctil --eval (the lowered program calls it as main; ECL calls it in prog.lisp)
(in-package :isa.clipper)
#+ctil (main)
