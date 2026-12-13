;;;; run.lisp - the entry of ata.lisp under ctil --eval: the reference images, then MAIN (the lowered program
;;;; calls MAIN itself; ECL runs the file's own #-ctil forms).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.storage.ata)
#+ctil (progn (ref-setup) (main))
