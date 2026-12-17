;;;; package.lisp - the package of xcc in Lisp
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; xcc (tools/xcc/README.md) in the static subset (docs/lisp.md), part by part beside the C xcc, which it
;;;; replaces when it gives the same bytes for every test (the maintainer's choice of 2026-12-17). ctil
;;;; lowers it to C, and btil lowers it for XSPE_TOOLS_CC=xcc. Its parts so far: the stores of bytes, names
;;;; and tokens (text.lisp), the targets (target.lisp), the preprocessor and lexer (pp.lisp, with the
;;;; built-in headers of ppdata.lisp), the C types, trees and symbols (ctype.lisp, ast.lisp), the parser and its
;;;; warnings (parse.lisp, pdecl.lisp, pwarn.lisp), the lowering to bitcode (lower.lisp, lobj.lisp, lreg.lisp,
;;;; lexpr.lisp, linl.lisp, lstmt.lisp, lout.lisp) and the command line (main.lisp).

(defpackage :xcc
  (:use :cl :core :ebnf))
