;; The prover's memo of SAT questions (src/isel/prove.lisp, AIG-SAT-MEMO): a question asked again in a graph
;; of its own, its nodes numbered otherwise, is answered from the memo with the solver's answer and counts;
;; a question of another shape or budget, and one with a model (SAT), goes to the solver. Then searches of
;; A64 instructions on x86-64 with the memo off, on, and on again (the memo full of the first run's
;; questions): the same plans and refusals each time.
(in-package :isel)

(defun sm-mul (a b)
  "the product of literal vectors A and B, as wide as A, by shifts and sums"
  (let* ((w (length a)) (p (make-array w :initial-element 0)))
    (dotimes (i w p)
      (let ((c 0) (s (make-array w)))
        (dotimes (j w)
          (let ((x (svref p j)) (y (if (>= j i) (aig-and (svref a (- j i)) (svref b i)) 0)))
            (setf (svref s j) (aig-xor (aig-xor x y) c)
                  c (aig-or (aig-and x y) (aig-and c (aig-xor x y))))))
        (setq p s)))))

(defun sm-miter (w pad)
  "a new graph with PAD inputs first (so that its nodes are numbered otherwise), then the literal: A * B
   differs from B * A at W bits (UNSAT)"
  (aig-reset)
  (dotimes (i pad) (aig-input))
  (let ((a (make-array w)) (b (make-array w)))
    (dotimes (i w) (setf (svref a i) (aig-input) (svref b i) (aig-input)))
    (let ((x (sm-mul a b)) (y (sm-mul b a)) (d 0))
      (dotimes (i w) (setq d (aig-or d (aig-xor (svref x i) (svref y i)))))
      d)))

(defun sm-sat-question (pad)
  "a new graph with PAD inputs first, then a literal that has a model: A * B = 35 at 6 bits, A, B > 1"
  (aig-reset)
  (dotimes (i pad) (aig-input))
  (let ((a (make-array 12 :initial-element 0)) (b (make-array 12 :initial-element 0)) (g 1))
    (dotimes (i 6) (setf (svref a i) (aig-input) (svref b i) (aig-input)))
    (let ((p (sm-mul a b)) (a1 0) (b1 0))
      (dotimes (i 12) (setq g (aig-and g (logxor (svref p i) (if (logbitp i 35) 0 1)))))
      (loop for i from 1 below 6 do (setq a1 (aig-or a1 (svref a i)) b1 (aig-or b1 (svref b i))))
      (aig-and g (aig-and a1 b1)))))

(defun sm-ask (build budget)
  "the answer and counts of BUILD's question with the memo, whether the memo gave them, and the solver's
   with the memo off on the same question"
  (let* ((g (funcall build))
         (r (aig-sat-memo g budget))
         (memo (and *sat-memo-last* t))
         (st (rest (aig-stats)))
         (g2 (funcall build))
         (off (let ((*prove-sat-memo* nil)) (list (aig-sat-memo g2 budget) (rest (aig-stats))))))
    (list r st memo off)))

(clrhash *sat-memo*)
(setq *sat-memo-order* nil *sat-memo-words* 0)
(let* ((first-ask (sm-ask (lambda () (sm-miter 7 0)) 0))
       (again (sm-ask (lambda () (sm-miter 7 5)) 0))
       (third (sm-ask (lambda () (sm-miter 7 8)) 0))
       (budget (sm-ask (lambda () (sm-miter 7 3)) 1000))
       (budget-again (sm-ask (lambda () (sm-miter 7 9)) 1000))
       (budget-third (sm-ask (lambda () (sm-miter 7 4)) 1000))
       (other (sm-ask (lambda () (sm-miter 6 2)) 0))
       (sat (sm-ask (lambda () (sm-sat-question 0)) 0))
       (sat-again (sm-ask (lambda () (sm-sat-question 4)) 0)))
  ;; a question is noted the first time, kept the second (its shape came back), answered from the memo the third
  (flet ((line (what x)
           (destructuring-bind (r st memo off) x
             (format t "~A: ~(~A~), ~:[the solver~;the memo~]; the solver without the memo ~(~A~), counts ~
                        ~:[differ~;the same~]~%"
                     what r memo (first off) (and (eq r (first off)) (equal st (second off)))))))
    (line "a*b = b*a at 7 bits" first-ask)
    (line "the same, its nodes numbered otherwise" again)
    (line "the same a third time, numbered otherwise again" third)
    (line "the same within 1000 conflicts" budget)
    (line "the same within 1000 conflicts, numbered otherwise" budget-again)
    (line "the same within 1000 conflicts a third time" budget-third)
    (line "a*b = b*a at 6 bits" other)
    (line "35 as a product of two 6-bit factors" sat)
    (line "the same, numbered otherwise" sat-again)))

;; the keys of one question in two graphs, its nodes numbered otherwise, and of another question
(defun sm-same-key (a b)
  (and (= (length a) (length b)) (dotimes (i (length a) t) (unless (= (aref a i) (aref b i)) (return nil)))))
(defun sm-key (g)
  "(key hash) of G by SAT-CONE-KEY, and whether satcore's AIG-CONE-HASH and AIG-CONE-SIZE agree with them"
  (multiple-value-bind (key hash) (sat-cone-key g)
    (list key (and (eql hash (aig-cone-hash g)) (= (length key) (+ (* 2 (aig-cone-size)) 1))))))
(let ((k1 (sm-key (sm-miter 5 0)))
      (k2 (sm-key (sm-miter 5 11)))
      (k3 (sm-key (sm-miter 4 0))))
  (format t "keys: a*b = b*a at 5 bits ~:[differ~;equal~] numbered otherwise, ~:[differ~;equal~] to it at 4 bits; ~
             satcore's hash and size ~:[differ~;agree~]~%"
          (sm-same-key (first k1) (first k2)) (sm-same-key (first k1) (first k3))
          (and (second k1) (second k2) (second k3))))

;; searches with the memo off, on, and on again
(defparameter *sm-names* '(isa.a64::sha1m-advsimd isa.a64::srhadd-advsimd isa.a64::fmov-float-imm
                           isa.a64::urshl-advsimd))
(defun sm-plans ()
  (multiple-value-list (guest-plans 'isa.a64::a64 (isel-host :x86) :names *sm-names*)))
(clrhash *sat-memo*)
(setq *sat-memo-order* nil *sat-memo-words* 0)
(let* ((off (let ((*prove-sat-memo* nil)) (sm-plans)))
       (h0 *sat-memo-hits*)
       (on (sm-plans))
       (h1 *sat-memo-hits*)
       (again (sm-plans)))
  (format t "A64 -> x86-64, ~D instructions: ~D with a plan, ~D refused; with the memo on (~D answers from it), ~
             the plans and refusals ~:[differ~;are the same~]; on again (~D answers from it), ~:[differ~;the same~]~%"
          (length *sm-names*) (length (first off)) (length (second off))
          (- h1 h0) (equal off on) (- *sat-memo-hits* h1) (equal off again)))
