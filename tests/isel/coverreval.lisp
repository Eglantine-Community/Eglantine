;;;; coverreval.lisp - a cover with its own memo table, made while a failure is covered again, gives its plan alone.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A failure kept in *COVER-SCRATCH* is covered again once a cover under
;;;; way that it met has found a plan (tile.lisp, COVER-1), and the covers
;;;; under it read what is kept (*COVER-REVALIDATE* nil). A cover with a
;;;; memo table of its own (a lane's body) is a cover from the top of its
;;;; own: made under such a failure covered again, it must cover its own
;;;; failures again too, or the cover that asked for it keeps a dearer plan
;;;; in its memo table, and a later cover there reads it.
;;;;
;;;; The lane's body: (pk2 (p) (k)), (p) spelled (k) or the leaf (l), (k)
;;;; spelled (p). Under (p), (k) meets (p) under way and has no cover; (p)
;;;; then has (l), and (k), covered again, has (p)'s.
;;;;
;;;; Around it: (pk2 (q) kx), kx = (pk2 (q) (logand (a) (b))), (q) spelled kx
;;;; or (l). Under (q), kx meets (q) under way and has no cover before
;;;; (logand (a) (b)) is tried; kx is covered again once (q) has (l), and
;;;; only then is (logand (a) (b)) covered, its lane cover the body above.
;;;; Each plan is the same alone and after the other in the same memo table.

(in-package :isel)

(defparameter *kx* '(pk2 (q) (logand (a) (b))))
(defparameter *lane* '(logand (a) (b)))

(defun spellings (expr kind)
  (declare (ignore kind))
  (cond ((equal expr '(p)) (list '(k) '(l)))
        ((equal expr '(k)) (list '(p)))
        ((equal expr '(q)) (list *kx* '(l)))))

(defun show (what cost)
  (format t "~A: ~:[no cover~;~:*cost ~D~]~%" what cost))

(let ((*alternatives* 'spellings)
      (*leaf-p* (lambda (expr kind leaves) (declare (ignore kind leaves)) (equal expr '(l))))
      (*rewrites* nil)
      ;; one host operation of two operands
      (*tile-source* (let ((tiles (list (list :op 'pk2 :rkind :u32 :params '(x y) :okinds '(:u32 :u32)
                                              :body '(pk2 x y)))))
                       (lambda () tiles)))
      ;; the lane's body, with a memo table of its own
      (*lane-cover* (lambda (expr kind leaves memo)
                      (declare (ignore expr kind leaves memo))
                      (cover '(pk2 (p) (k)) :u32 nil (make-hash-table :test 'equal)))))
  (show "the lane's body alone" (cover '(pk2 (p) (k)) :u32 nil (make-hash-table :test 'equal)))
  (show "the lane alone" (cover *lane* :u32 nil (make-hash-table :test 'equal)))
  (let ((memo (make-hash-table :test 'equal)))
    (show "the whole first" (cover `(pk2 (q) ,*kx*) :u32 nil memo))
    (show "the lane after it, the same memo table" (cover *lane* :u32 nil memo)))
  (let ((memo (make-hash-table :test 'equal)))
    (show "the lane first" (cover *lane* :u32 nil memo))
    (show "the whole after it, the same memo table" (cover `(pk2 (q) ,*kx*) :u32 nil memo))))
