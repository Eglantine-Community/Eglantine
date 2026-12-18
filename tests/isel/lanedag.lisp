;; SPDX-License-Identifier: GPL-3.0-or-later
;; a lane body is read as a DAG (match.lisp's DAG-SUBST, DAG-REWRITE): a LET's value put in at each of its
;; variable's reads is one form there, not a copy each time. The EE's float arithmetic (eefloat.lisp) nests
;; LETs whose variables are read several times: CL's SUBST, which copies, made a VU upper's 556-cons lane body
;; 280 thousand conses, and its search filled the cons container. Here 40 LETs, each variable read twice:
;; 2^40 conses as a tree
(in-package :isel)
(defun dag-conses (x)
  "the conses of X, each counted once"
  (let ((seen (make-hash-table :test 'eq)))
    (labels ((walk (y) (when (and (consp y) (not (gethash y seen)))
                         (setf (gethash y seen) t) (walk (car y)) (walk (cdr y)))))
      (walk x))
    (hash-table-count seen)))
(defun nested-lets (n)
  "N LETs, the body of each reading its variable twice"
  (let ((body 'v0))
    (loop for i from n downto 1
          do (setq body `(let ((,(intern (format nil "V~D" (1- i)) :isel)
                                (add ,(intern (format nil "V~D" i) :isel) ,(intern (format nil "V~D" i) :isel))))
                           ,body)))
    `(let ((,(intern (format nil "V~D" n) :isel) (lane-le 32 x 0))) ,body)))
(let* ((body (nested-lets 40))
       (normal (lane-normal body)))
  (format t "let-free ~S, conses ~D (the body ~D)~%" (not (mentions-p normal '(let let*))) (dag-conses normal)
          (dag-conses body))
  ;; the walks of the lane cover read it once each
  (format t "mentions x ~S, free symbols ~S~%" (and (mentions-p normal '(x)) t) (free-symbols-p normal))
  (format t "subst shares: ~S~%" (let ((s (dag-subst 'y 'x normal))) (list (mentions-p s '(x)) (dag-conses s)))))
;; a part with nothing to change is the form's own
(let ((x '(a (b c) (d e))))
  (format t "kept ~S, changed ~S~%" (eq (dag-subst 'z 'q x) x)
          (let ((y (dag-subst 'z 'd x))) (list y (eq (second y) (second x))))))
;; the search's memos keep *MEMO-LIMIT* answers at most: the cover makes forms of its own all the time
(let ((*simp-memo* (list nil)) (*memo-limit* 8))
  (dotimes (i 100) (simp (list 'add (list 'lane-le 32 'x i) 0)))
  (format t "simp memo ~D answers (at most 8), the same answer ~S~%"
          (hash-table-count (cdr (first (car *simp-memo*))))
          (equal (simp '(add (lane-le 32 x 3) 0)) (let ((*simp-memo* nil)) (simp '(add (lane-le 32 x 3) 0))))))
;; across many contexts, *SIMP-MEMO* bounds total entries globally (LRU eviction) rather than per context
(let ((*simp-memo* (list nil)) (*memo-limit* 16) (peak 0))
  (dotimes (c 16)
    (let ((*field-widths* (list (cons 'x (+ 8 c)))))
      (dotimes (i 12)
        (simp (list 'add (list 'lane-le 32 'x (mod i 4)) c))
        (setq peak (max peak (loop for e in (car *simp-memo*) sum (hash-table-count (cdr e))))))))
  (format t "simp memo multi-ctx peak <= 16: ~S (peak ~D), ctxs <= 16: ~S~%"
          (<= peak 16) peak (<= (length (car *simp-memo*)) 16)))
