;;;; run.lisp - the entry of nvme.lisp under ctil --eval: the reference image, then MAIN (the lowered program calls
;;;; MAIN itself; ECL runs the file's own #-ctil forms).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.storage.nvme)
#+ctil (progn (ref-setup) (main))
