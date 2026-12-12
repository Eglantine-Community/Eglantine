;;;; bfi93.lisp - the brainfuck model bfi93: Urban Müller's interpreter of 1993 (bfi.c), 101 usable cells of 8 bits.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [BF2] bfi.c, the interpreter of the original distribution ("For
;;;; debugging, there's also an interpreter", README), read for facts only:
;;;;
;;;;   - "char a[5000]": 5000 cells of a C char. "if( p<0 || p>100)
;;;;     puts("RANGE ERROR"), exit(0);" after each byte: the pointer may be
;;;;     0 to 100, so 101 cells can be used. [ESO-BF] "Memory and wrapping"
;;;;     says "only allowed 100 (of 5000) to be used"; the source allows
;;;;     cell 100 too, and this model follows the source. A move past them
;;;;     is +exc-address+ here (bfi.c writes RANGE ERROR and exits).
;;;;   - the cells are signed 8-bit chars ([ESO-BF]: "The interpreter uses
;;;;     signed 8bit characters (-128 to 127 range)"). With "a[p]++" and
;;;;     "a[p]--" they wrap modulo 2^8, so :cell 8: the sign cannot be seen.
;;;;   - "a[p]=getchar()": at the end of the input getchar gives EOF, which
;;;;     the char holds as -1 ([ESO-BF] "EOF": "the interpreter used the EOF
;;;;     from C which ... usually is -1"; EOF = -1 is the usual C library's
;;;;     value *(unverified for the Amiga's SAS/C library)*): :eof :minus-one.
;;;;   - "while( (b=getc(z))>0 ) *s++=b;" with "char b": the program ends at
;;;;     the first byte 0, or (the char being signed) the first byte of 128
;;;;     and up, or the end of the file: :load-end :nul-or-high.
;;;;
;;;; Not described: bfi.c's "#", which prints the first ten cells only when
;;;; the interpreter gets a second argument (a debug aid: here a comment, as
;;;; without that argument), and its run-time "UNBALANCED BRACKETS", which
;;;; it writes only when the bracket is reached: the loader here refuses an
;;;; unbalanced program before the run, on every model (exec.lisp).

(in-package :isa.bf)

(define-bf-model bfi93 :cell 8 :cells 101 :eof :minus-one :load-end :nul-or-high
  :doc "Müller's interpreter bfi.c: 101 usable cells of 8 bits, -1 at the end of the input")
