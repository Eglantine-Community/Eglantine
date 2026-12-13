;;;; u1219.lisp - the UNIVAC 1219: 8 I/O channels, the teletype on channel 0.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [PX3943] section 1.2 (the repertoire, Tables 1.2-2 to 1.2-15). The
;;;; museum's machine of [U1219-SE] has 40K words.

(in-package :isa.u1219)

(defu1219 u1219 :doc "UNIVAC 1219 ([PX3943])" :words 40960)
