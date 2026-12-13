;;;; i386pkg.lisp - the ISA.I386 package alone, so that a test loads an i386 cost model (src/isa/i386/cost) without the ISA.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.i386 (:use :cl :core))
