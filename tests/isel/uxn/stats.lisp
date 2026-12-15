;;;; stats.lisp - the lowering of tests/isel/sq/hello.c to Uxntal, counted.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; For each bitcode instruction: its words and the lines of their code; the words refused (the
;;;; data words: no float, atomic or hcall); the ROM's size.
(in-package :isel)
(let* ((text (cbc-uxn-tal isa.cbc::*cc-image* isa.cbc::+cc-base+ isa.cbc::+cc-run+ :arg 10 :name "hello.c"
                          :code-words isa.cbc::+cc-code-words+ :bss isa.cbc::+cc-bss+))
       (rom (cbc-uxn-rom text)))
  (format t "~D words, ~D of them code, ~D zeroed bytes; the ROM ~D bytes, to #~(~4,'0X~)~%"
          (length isa.cbc::*cc-image*) isa.cbc::+cc-code-words+ isa.cbc::+cc-bss+ (length rom) (+ #x100 (length rom))))
(dolist (r (reverse *cu-refused*)) (format t "refused at ~X: ~A~%" (first r) (second r)))
(dolist (s (sort (copy-list *cu-stats*) #'string< :key (lambda (e) (string (first e)))))
  (format t "~(~8A~) ~4D words ~6D lines, ~3D a word~%" (first s) (second s) (third s) (round (third s) (second s))))
