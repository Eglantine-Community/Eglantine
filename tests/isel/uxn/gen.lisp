;;;; gen.lisp - the image xcc made of a program lowered to Uxntal by src/isel/aot.lisp + src/isel/uxn.lisp, on standard output.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; ctil --set arg=N --set name=NAME [--set trace=1]: run's argument, the program's name for its
;;;; header, and the trace of each word's address to Console/error.
(in-package :isel)
(write-string (cbc-uxn-tal isa.cbc::*cc-image* isa.cbc::+cc-base+ isa.cbc::+cc-run+
                           :arg (parse-integer (or (%setting "arg") "0"))
                           :name (or (%setting "name") "the program")
                           :trace (equal (%setting "trace") "1")
                           :code-words isa.cbc::+cc-code-words+ :bss isa.cbc::+cc-bss+))
