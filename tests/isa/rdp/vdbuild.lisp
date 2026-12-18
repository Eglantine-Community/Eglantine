;;;; vdbuild.lisp - a build model with :hle and :voodoo, loaded before src/isa/rdp for vd_rdp.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; What cmake/switch.cmake writes for an N64 hle build with the voodoo switch: the RDP's
;;;; drawing may go to the Voodoo2 presenter (src/present/vdgfx.lisp, src/sys/n64/rdppair.lisp).

(in-package :core)

(defmodel build :family build :role :build :mode :hle :features (:hle :voodoo))
