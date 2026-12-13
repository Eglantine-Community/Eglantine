;;;; main.lisp - the options of a machine of the GUI's tests (tools/gui/tests/xmb.sh)
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(define-machine-options "IMAGE: a disc's image"
  (:path "--bios" *opt-bios* "FILE" "the BIOS's ROM image" :needs (:mle :lle))
  (:flag "--fast-boot" *opt-fast* "start the game with no logo")
  (:flag "--trace" *opt-trace* "a log of each call"))
