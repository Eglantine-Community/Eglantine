;;;; deferclearfmt.lisp - minimal guest colour and depth formats for present_deferclear.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :core)

(deftexfmt test-surf-a8b8g8r8 (:code #x1F100 :usage (:color) :channels (r g b a))
  (32 (a 8 unorm) (b 8 unorm) (g 8 unorm) (r 8 unorm)))
(deftexfmt test-surf-z24s8 (:code #x1F101 :usage (:depth) :channels (d 0 0 1))
  (32 (d 24 unorm) (s 8 uint)))
