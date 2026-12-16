;;;; matchnative.lisp - the cover's match batch (src/isel/matchcore.lisp) against UNIFY, as ctil runs it and as Lisp.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patterns of the shapes the tiles and rewrites have (forms, widths, a repeated variable, a bare
;;;; variable, a form UNIFY reads through, forms A64's unify hook reads through) against nodes made
;;;; from them: their variables given random parts, then a part changed (an integer, a head, a form cut
;;;; short). For each pair the batch's answer (BATCH-MATCH, tile.lisp) must be UNIFY's: MATCH with its
;;;; bindings, FAIL where UNIFY fails; ASK leaves it to UNIFY. The counts of each, then the same with
;;;; the engine as Lisp (%NATIVES off), compared. Last, the cover's Lisp path (a model with no entry in *MATCH-COSTS*): a
;;;; candidate left out by its shape must fail UNIFY.

(in-package :isel)
(setq *print-pretty* nil)
#-ctil (defun %natives (on) (declare (ignore on)) t)

(defvar *mb-seed* 11)
(defun mb-rnd (n) (setq *mb-seed* (mod (+ (* *mb-seed* 1103515245) 12345) 2147483648)) (mod (ash *mb-seed* -8) n))

(defvar *mb-patterns*
  '(((a b) (wrap 32 (+ a b)))
    ((w x) (wrap w (- x 1)))
    ((a b) (logand a (lognot b)))
    ((a b c) (if (= (b2i c) 1) a b))
    ((a) (sext 32 a))
    ((k) (- (wrap 5 k)))
    ((a) (+ a a))
    ((a k) (wrap 64 (ash a (- (wrap 6 k)))))
    ((a b) (b2i (< a b)))
    ((x) x)
    ((a) (bit-at a 3))
    ((a b) (logior (ash a 8) b))
    ((a b) (wrap 32 (+ (wrap 32 a) (wrap 32 b))))))

(defvar *mb-parts* '((:reg 1) (:reg 2) 0 1 5 31 32 (wrap 32 (:reg 1)) (+ (:reg 1) 7) (- 3)))

(defun mb-instance (vars pattern)
  "PATTERN with each of VARS a random part"
  (sublis (mapcar (lambda (v) (cons v (nth (mb-rnd (length *mb-parts*)) *mb-parts*))) vars) pattern))

(defun mb-mutate (x)
  "X with one part changed at random"
  (cond ((integerp x) (+ x 1 (mb-rnd 3)))
        ((atom x) (nth (mb-rnd (length *mb-parts*)) *mb-parts*))
        ((= (mb-rnd 4) 0) (cons (nth (mb-rnd 4) '(+ - logand wrap)) (cdr x)))
        ((and (> (length x) 2) (= (mb-rnd 5) 0)) (butlast x))
        (t (let ((i (mb-rnd (length x))))
             (loop for y in x for j from 0 collect (if (= i j) (mb-mutate y) y))))))

(defun mb-subjects ()
  (setq *mb-seed* 11)
  (loop repeat 300
        collect (let* ((p (nth (mb-rnd (length *mb-patterns*)) *mb-patterns*))
                       (x (mb-instance (first p) (second p))))
                  (if (= (mb-rnd 2) 0) (mb-mutate x) x))))

(defun mb-same-bindings (a b)
  (and (= (length a) (length b))
       (every (lambda (x) (equal (cdr (assoc (car x) b)) (cdr x))) a)))

(defun mb-run (batch)
  "-> (match fail ask wrong): the batch's answers for every pattern against every node, checked; on the
   engine when BATCH, else in Lisp (the shapes alone)"
  (let* ((*unify-hook* #'dshift-unify-hook)
         ;; the engine's prices: free on its path, else none (the Lisp path)
         (*cost-cpu* :mb) (*match-costs* (and batch '(("MB" :lisp-item 1 :batch-start 0 :batch-item 0))))
         (opens (unify-hook-opens))
         (entries (loop for (vars pattern) in *mb-patterns* for i from 0
                        collect (match-entry i pattern vars opens)))
         (bucket entries)
         (match 0) (fail 0) (ask 0) (wrong nil))
    (match-reset)
    (dolist (x (mb-subjects))
      (let ((hits (batch-match (list bucket) x)))
        (dolist (e entries)
          (let ((hit (assoc e hits :test #'eq))
                (u (unify (second e) x (third e) nil)))
            (cond ((null hit) (incf fail) (unless (eq u :fail) (push (list :fail (second e) x) wrong)))
                  ((eq (cdr hit) :ask) (incf ask))
                  (t (incf match)
                     (unless (and (not (eq u :fail)) (mb-same-bindings (cdr hit) u))
                       (push (list :match (second e) x (cdr hit) u) wrong))))))))
    (list match fail ask (reverse wrong))))

(let* ((c (progn (%natives t) (mb-run t)))
       (l (progn (%natives nil) (prog1 (mb-run t) (%natives t))))
       (s (mb-run nil)))
  (format t "the batch against UNIFY: ~D match, ~D fail, ~D ask, ~D wrong~%"
          (first c) (second c) (third c) (length (fourth c)))
  (dolist (w (fourth c)) (format t "  wrong: ~S~%" w))
  (format t "the C and the Lisp of matchcore: ~:[differ~;the same~]~%" (equal c l))
  (format t "the shapes alone against UNIFY: ~D fail, ~D ask, ~D wrong~%"
          (second s) (third s) (length (fourth s)))
  (dolist (w (fourth s)) (format t "  wrong: ~S~%" w)))
