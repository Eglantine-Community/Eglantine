;;;; rom.lisp - a Uxntal file assembled to a ROM, for the varvara machine's tests.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; ctil --set tal=FILE --set rom=FILE: src/isa/uxn/asm.lisp's assembler, uxnasm's output.
(in-package :isa.uxn)
(let* ((tal (%setting "tal")) (out (%setting "rom")) (rom (uxn-assemble-file tal)))
  (uxn-write-rom out rom)
  (format t "~A: ~D bytes~%" out (length rom)))
