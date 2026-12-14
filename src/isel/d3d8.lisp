;;;; d3d8.lisp - a guest's combine equation matched onto Direct3D 8's blend: the configuration searched.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A guest that blends into a 5-bit memory states a channel's stored result as an expression of S8 (the
;;;; source channel, of which it keeps the top 5 bits), D5 (the stored field) and DM (the stored mask bit):
;;;; GFX-COMBINE-CHANNEL-FORM (src/core/gfx.lisp) for the declared equations. Direct3D 8's is the blend that
;;;; src/hostisa/d3d8/blend.lisp describes, as measured, on an A1R5G5B5 target: the operation, the two factors
;;;; (one pair for colour and alpha: D3D8 has no blend of alpha's own), and what the presenter gives as the
;;;; draw's 8-bit colour, one of *D3D8-BLEND-ENCODINGS* (the 5 bits the guest keeps, shifted down 0, 1 or 2,
;;;; widened by replication as the target reads a field) and its alpha (0 or 255). CONFIG-MATCH (prove.lisp)
;;;; finds the first configuration equal on every S8 D5 DM (2^14 points: the proof by exhaustion) whose
;;;; stored mask bit is FORCE on both stored bits. What has none the presenter refuses, by name.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(d3d8-blend-match d3d8-write-match *d3d8-blend-encodings*))

  (defparameter *d3d8-blend-encodings*
    (loop for k from 0 to 2
          collect (let ((v `(ash (ash s8 -3) ,(- k))))
                    `(logior (ash ,v 3) (ash ,v -2))))
    "the draw colour's 8-bit channel as an expression of S8: the guest's 5 bits shifted down 0, 1 or 2, then
     replicated to 8")

  (defun d3d8-blend-domain ()
    (let ((out nil))
      (dotimes (dm 2 (nreverse out))
        (dotimes (d5 32)
          (dotimes (s8 256)
            (push (list s8 d5 dm) out))))))

  (defun d3d8-encoding-form (e)
    "the draw colour of encoding E (an index, or a symbol: a CASE)"
    (if (symbolp e)
        `(case ,e ,@(loop for f in *d3d8-blend-encodings* for i from 0 collect `(,i ,f)) (otherwise 0))
        (nth e *d3d8-blend-encodings*)))

  (defun d3d8-blend-match (guest force)
    "the configuration whose stored channel is GUEST (an expression of S8 D5 DM) and whose stored mask bit is
     FORCE -> (:exact (:op o :sf f :df g :encoding e :alpha a) :tried n) or (:none :tried n)"
    (let* ((ops hostisa.d3d8::*d3d8-blend-ops*) (factors hostisa.d3d8::*d3d8-blend-factors*)
           (masks (remove-if-not
                   (lambda (c)
                     (let ((f (eval `(function (lambda (dm) ,(destructuring-bind (op sf df a) c
                                                                (hostisa.d3d8::d3d8-blend-channel-form
                                                                 op sf df 0 0 5 a 'dm 1 t)))))))
                       (and (= (funcall f 0) force) (= (funcall f 1) force))))
                   (loop for op in ops append
                     (loop for sf in factors append
                       (loop for df in factors append
                         (loop for a in '(0 255) collect (list op sf df a)))))))
           (r (and masks
                   (config-match
                    guest (lambda (op sf df e a)
                            (hostisa.d3d8::d3d8-blend-channel-form op sf df (d3d8-encoding-form e) 'd5 5 a 'dm 1))
                    '(op sf df e a)
                    (lambda (ok try)
                      (declare (ignore ok))
                      (dolist (m masks)
                        (destructuring-bind (op sf df a) m
                          (dotimes (e (length *d3d8-blend-encodings*))
                            (funcall try (list op sf df e a))))))
                    :fields '((s8 . 8) (d5 . 5) (dm . 1)) :domain (d3d8-blend-domain) :exhaustive t :prove nil))))
      (cond ((null r) (list :none :tried 0))
            ((eq (first r) :exact)
             (destructuring-bind (op sf df e a) (second r)
               (list :exact (list :op op :sf sf :df df :encoding e :alpha a) :tried (getf (cddr r) :tried))))
            (t r))))

  (defun d3d8-write-match (guest force)
    "the draw colour's encoding and alpha whose write, the blend off, stores GUEST (an expression of S8 D5 DM)
     and the mask bit FORCE -> (:exact (:encoding e :alpha a)) or (:none)"
    (let* ((alphas (remove-if-not (lambda (a) (= (eval (hostisa.d3d8::d3d8-write-channel-form a 1)) force))
                                  '(0 255)))
           (r (and alphas
                   (config-match
                    guest (lambda (e) (hostisa.d3d8::d3d8-write-channel-form (d3d8-encoding-form e) 5)) '(e)
                    (lambda (ok try)
                      (declare (ignore ok))
                      (dotimes (e (length *d3d8-blend-encodings*)) (funcall try (list e))))
                    :fields '((s8 . 8) (d5 . 5) (dm . 1)) :domain (d3d8-blend-domain) :exhaustive t :prove nil))))
      (if (and r (eq (first r) :exact))
          (list :exact (list :encoding (first (second r)) :alpha (first alphas)))
          (list :none)))))
