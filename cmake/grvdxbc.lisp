;;;; grvdxbc.lisp - print grv's plans on DXBC's forms (src/isel/grvrules.lisp; cmake/isplans.cmake runs it).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
(in-package :isel)
(grv-dump-host-plans :dxbc (isel-host :dxbc-grv) 'define-grvdxbc-plans)
