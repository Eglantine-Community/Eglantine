;;;; host.lisp - Direct3D 8's calls made: the reference device (a build without the dx8 GPU host).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (d3d8-host-call (command arg...)): a planned call made. The resolute that makes the calls on a Windows
;;;; machine (the dx8 GPU host) is not yet described; until then a call runs its body on the reference device
;;;; *D8-REF*, whose state D3D8-DERIVE gives. A build constant.

(in-package :hostisa.d3d8)

(defvar *d8-ref* (make-d8) "the reference device's state: what the planned calls set")

(defmacro d3d8-host-call (call)
  (let ((cmd (find-call-cmd 'd3d8 (car call))))
    `(progn (,(callcmd-fn cmd) *d8-ref* ,@(cdr call)) nil)))
