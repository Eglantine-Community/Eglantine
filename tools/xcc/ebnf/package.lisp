;;;; package.lisp - the package of the EBNF parser generator
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; One parser generator for every front end of xcc (C now, Rust and C++ later): DEFGRAMMAR reads a
;;;; grammar in EBNF at macroexpansion time, checks that it is LL(k) (k from 1 up to the grammar's :k),
;;;; and expands to recursive-descent functions in the static subset (docs/lisp.md), which ctil lowers to
;;;; C as it lowers the rest of xcc. A conflict that LL(k) cannot decide is refused, unless the grammar
;;;; resolves it there, by name: a semantic predicate (? name ?) at the front of an alternative, a greedy
;;;; option or repetition (]! or }!), or an ordered choice (/) that tries each alternative in turn, with a
;;;; memo for the rules marked @memo. tools/xcc/ebnf/README.md gives the syntax.

(defpackage :ebnf
  (:use :cl)
  (:export #:defgrammar #:grammar-problems #:grammar-report #:read-ebnf))
