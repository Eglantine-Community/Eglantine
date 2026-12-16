;;;; mfx.lisp - the i915 media back end's command table (src/hostisa/media/i915.lisp) read back: a picture's
;;;; decode priced from its splits, the CPU's part apart from the engine's, as a solver would overlap them.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defun mfx-size-cost (cmd size which)
  (getf (cdr (assoc size (hostcmd-prop 'mfx-i915 cmd :cost-by-size))) which))

;; a size, a packet's bytes and a picture's NV12 bytes: tests/media/data/mfx's streams
(dolist (c '((qvga 1100 115200) (hd720 13000 1382400)))
  (destructuring-bind (size bytes nv12) c
    (let* ((stage (hostcmd-cpu 'mfx-i915 'stage (list 'bytes bytes)))
           (build (mfx-size-cost 'build size :cpu))
           (submit (mfx-size-cost 'submit size :cpu))
           (engine (mfx-size-cost 'engine size :gpu))
           (detile (hostcmd-cpu 'mfx-i915 'detile (list 'bytes nv12)))
           (cpu (+ stage build submit detile)))
      (format t "~(~a~): CPU stage ~d + build ~d + submit ~d + detile ~d = ~d ns; engine ~d ns; blocked ~d ns~%"
              size stage build submit detile cpu engine (max 0 (- engine (- cpu detile)))))))
(format t "submit ~(~a~) gives ~(~a~); wait ~(~a~) takes ~(~a~)~%"
        (hostcmd-prop 'mfx-i915 'submit :kind) (hostcmd-prop 'mfx-i915 'submit :gives)
        (hostcmd-prop 'mfx-i915 'wait :kind) (hostcmd-prop 'mfx-i915 'wait :takes))
(format t "decode splits: ~(~a~)~%" (mapcar #'car (hostcmd-prop 'mfx-i915 'decode :splits)))
(format t "flush splits: ~(~a~), ~d ns a 720p picture's CPU~%" (mapcar #'car (hostcmd-prop 'mfx-i915 'flush :splits))
        (hostcmd-cpu 'mfx-i915 'flush (list 'bytes 1382400)))
