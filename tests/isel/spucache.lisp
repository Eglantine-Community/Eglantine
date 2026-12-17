;;;; spucache.lisp - an SPU instruction list's plans through the build's search cache (tests/isel/spucache.cmake
;;;; runs it twice): AUTO-PAIR-TILINGS-OF asked twice searches twice in the first evaluation (what the first
;;;; search read, the cache's folder among it, is an input of the second's digest: two entries), the same
;;;; plans; the next evaluation, on the same inputs, reads both back and searches none.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
(in-package :isel)
(defvar *spu-searched* 0)
(let ((orig (fdefinition 'auto-pair-search)))
  (setf (fdefinition 'auto-pair-search) (lambda (&rest args) (incf *spu-searched*) (apply orig args))))
(let* ((names (list 'isa.spu::a 'isa.spu::selb))
       (first (auto-pair-tilings-of 'isa.spu::spu :x86 names))
       (again (auto-pair-tilings-of 'isa.spu::spu :x86 names)))
  (format t "spu: searched ~D for ~D instructions asked twice; the plans read back ~:[differ~;the same~]~%"
          *spu-searched* (length first) (same-plans-p first again)))
