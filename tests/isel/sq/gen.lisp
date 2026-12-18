;; the image xcc made of a program (its entry run, +cc-run+) lowered to SUBLEQ by
;; src/isel/aot.lisp + src/isel/sq.lisp: its cells, a number a line ([SQRUN]'s form), for the subleq machine
;; (tests/sys/subleq/tests.cmake). *SQ-ARG*, run's argument, comes from the file before this.
(in-package :isel)
(dolist (c (cbc-sq-program isa.cbc::*cc-image* isa.cbc::+cc-base+ isa.cbc::+cc-run+ :arg *sq-arg*))
  (host-write-dec c)
  (host-newline))
