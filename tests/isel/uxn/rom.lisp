;;;; rom.lisp - a Uxntal text of src/isel/aot.lisp + src/isel/uxn.lisp assembled to a Varvara ROM, its stack's room checked.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; ctil --set tal=FILE --set rom=FILE.
(in-package :isel)
(let ((rom (cbc-uxn-rom (isa.uxn::uxn-file-text (%setting "tal")))))
  (isa.uxn:uxn-write-rom (%setting "rom") rom)
  (format t "~A: ~D bytes, to #~(~4,'0X~)~%" (%setting "rom") (length rom) (+ #x100 (length rom))))
