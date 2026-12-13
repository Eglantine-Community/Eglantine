;;;; kbdbuild.lisp - a build model for the DOS keyboard path tests: the dos platform and input host.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; What cmake/switch.cmake writes as <build>/gen/build.lisp for an XSPE_PLATFORM=dos build, reduced to the keys the
;;;; input paths read (src/lib/hidpath.lisp): loaded after core, so that dev.input.ps2's KBC-HOST-KEYS solves for dos.

(in-package :core)

(defmodel build :family build :role :build :machine :test :mode :hle :platform :dos :input-host :dos :hid-paths ()
  :features ())
