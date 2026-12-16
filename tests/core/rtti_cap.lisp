;;;; rtti_cap.lisp - a reader table's capacity past its bound is refused, with the value and the bound.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
(in-package :core)
(define-rtti rcap :abi sysv-x86-64 :read rcap-read :vtables 2000000)
