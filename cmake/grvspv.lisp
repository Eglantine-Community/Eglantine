;;;; grvspv.lisp - print grv's plans and fusions on SPIR-V's forms (src/isel/grvrules.lisp; cmake/isplans.cmake runs it).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
(in-package :isel)
(grv-dump-host-plans :spv (isel-host :spv-grv) 'define-grvspv-plans)
