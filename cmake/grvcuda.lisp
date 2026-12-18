;;;; grvcuda.lisp - print grv's plans on CUDA/PTX's forms (src/isel/grvrules.lisp; cmake/isplans.cmake runs it).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
(in-package :isel)
(grv-dump-host-plans :cuda (isel-host :cuda-grv) 'define-grvcuda-plans)
