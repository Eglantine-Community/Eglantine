;; runs the entry of wmalias.lisp under ctil --eval (the lowered program calls it as main; ECL runs the file's own
;; #-ctil (main))
(in-package :os.horizon)
#+ctil (main)
