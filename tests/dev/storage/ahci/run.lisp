;;;; run.lisp - the entry of ahci.lisp under ctil --eval: the reference images, then MAIN (the lowered program
;;;; calls MAIN itself; ECL runs the file's own #-ctil forms).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.storage.ahci)
#+ctil (progn (ref-setup) (main))
