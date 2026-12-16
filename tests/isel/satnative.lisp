;; The prover's graph and solver as ctil runs them, the C it lowered from src/isel/satcore.lisp
;; (docs/ctil.md, "Engines"), against the same engine evaluated as Lisp (%NATIVES off): the same random
;; graphs and questions both ways, and every answer compared: each literal made, each node's operands, each
;; answer, the counts of the graph and the solver, the value of each literal in each model, and the hash and
;; size of each question's cone (prove.lisp's memo).
(in-package :isel)
#-ctil (defun %natives (on) (declare (ignore on)) t)

(defvar *sn-seed* 1)
(defun sn-rnd (n) (setq *sn-seed* (mod (+ (* *sn-seed* 1103515245) 12345) 2147483648)) (mod (ash *sn-seed* -8) n))

(defun sn-random (seed)
  "a random graph of inputs and gates, and questions on it -> all that the engine answered"
  (setq *sn-seed* seed)
  (aig-reset)
  (let ((lits (list 0 1)) (out nil))
    (dotimes (i (+ 4 (sn-rnd 12))) (push (aig-input) lits))
    (dotimes (i (+ 20 (sn-rnd 400)))
      (let* ((v (coerce lits 'vector))
             (a (logxor (svref v (sn-rnd (length v))) (sn-rnd 2)))
             (b (logxor (svref v (sn-rnd (length v))) (sn-rnd 2)))
             (c (logxor (svref v (sn-rnd (length v))) (sn-rnd 2)))
             (l (case (sn-rnd 4) (0 (aig-and a b)) (1 (aig-or a b)) (2 (aig-xor a b)) (t (aig-mux a b c)))))
        (push l lits)
        (push l out)))
    ;; the operands of each node as the graph keeps them (AIG-FANINS), in one string
    (push (format nil "~{~D~^ ~}" (mapcar #'aig-fanins lits)) out)
    (dotimes (q 6)
      (let* ((g (nth (sn-rnd (length lits)) lits))
             (r (aig-sat g (nth (sn-rnd 3) '(0 3 200)))))
        (push (list g r (aig-stats) (and (eq r :sat) (mapcar #'aig-value lits)) (aig-cone-hash g) (aig-cone-size)) out)))
    (nreverse out)))

(defun sn-add (a b)
  "the sum of literal vectors A and B (least significant first), as wide as A"
  (let ((c 0) (s (make-array (length a))))
    (dotimes (i (length a) s)
      (let ((x (svref a i)) (y (svref b i)))
        (setf (svref s i) (aig-xor (aig-xor x y) c)
              c (aig-or (aig-and x y) (aig-and c (aig-xor x y))))))))

(defun sn-mul (a b)
  "the product of literal vectors A and B, as wide as A, by shifts and sums"
  (let* ((w (length a)) (p (make-array w :initial-element 0)))
    (dotimes (i w p)
      (let ((row (make-array w :initial-element 0)))
        (loop for j from i below w do (setf (svref row j) (aig-and (svref a (- j i)) (svref b i))))
        (setq p (sn-add p row))))))

(defun sn-miter-goal (w)
  "the literal: A * B differs from B * A, at W bits"
  (aig-reset)
  (let* ((a (make-array w)) (b (make-array w)))
    (dotimes (i w) (setf (svref a i) (aig-input) (svref b i) (aig-input)))
    (let ((x (sn-mul a b)) (y (sn-mul b a)) (d 0))
      (dotimes (i w) (setq d (aig-or d (aig-xor (svref x i) (svref y i)))))
      d)))

(defun sn-miter (w budget)
  "can A * B differ from B * A, at W bits? -> the answer and the counts"
  (list (aig-sat (sn-miter-goal w) budget) (aig-stats)))

(defun sn-all ()
  (list (loop for seed from 1 to 40 collect (sn-random seed))
        (sn-miter 5 0) (sn-miter 6 0) (sn-miter 8 50)))

(let* ((c (progn (%natives t) (sn-all)))
       (l (progn (%natives nil) (prog1 (sn-all) (%natives t))))
       (qs (loop for g in (first c) append (remove-if-not #'consp g))))
  (format t "satnative: 40 random graphs, ~D questions (~D sat, ~D unsat, ~D unknown); the C and the Lisp ~
             ~:[differ~;agree~]~%"
          (length qs) (count :sat qs :key #'second) (count :unsat qs :key #'second) (count :unknown qs :key #'second)
          (equal (first c) (first l)))
  (loop for m in (rest c) for n in (rest l) for w in '(5 6 8)
        do (format t "a*b = b*a at ~D bits: ~(~S~), (nodes conflicts decisions) ~S; the C and the Lisp ~
                      ~:[differ~;agree~]~%"
                   w (first m) (second m) (equal m n))))

;; The reduction of the learnt clauses (satcore.lisp's SATK-REDUCE): each question again with room for a
;; few learnt clauses only (AIG-LIMIT), so that the solver deletes learnt clauses many times; its answer
;; must be the one without a limit, and the C's the Lisp's. The questions: the miter above, and factoring
;; (SAT for a product of two primes, UNSAT for a prime).
(defun sn-limited (build clauses)
  "BUILD makes a graph and gives the literal to ask: -> (answer without a limit, answer with room for
   CLAUSES learnt clauses, reductions with it)"
  (aig-limit 0 0)
  (let* ((g (funcall build)) (free (aig-sat g 0)))
    (aig-limit clauses (* 200 clauses))
    (let* ((g (funcall build)) (small (aig-sat g 0)) (red (aig-reductions)))
      (aig-limit 0 0)
      (list free small red))))

(defun sn-factor (w n)
  "can N be A * B, A and B of W bits and greater than 1?"
  (aig-reset)
  (let ((a (make-array (* 2 w) :initial-element 0)) (b (make-array (* 2 w) :initial-element 0)) (g 1))
    (dotimes (i w) (setf (svref a i) (aig-input) (svref b i) (aig-input)))
    (let ((p (sn-mul a b)) (a1 0) (b1 0))
      (dotimes (i (* 2 w)) (setq g (aig-and g (logxor (svref p i) (if (logbitp i n) 0 1)))))
      (loop for i from 1 below w do (setq a1 (aig-or a1 (svref a i)) b1 (aig-or b1 (svref b i))))
      (aig-and g (aig-and a1 b1)))))

(let* ((c (progn (%natives t) (sn-limited (lambda () (sn-miter-goal 6)) 100)))
       (l (progn (%natives nil) (prog1 (sn-limited (lambda () (sn-miter-goal 6)) 100) (%natives t)))))
  (format t "a*b = b*a at 6 bits, small capacities: ~(~S~), ~(~S~) without them, ~:[no~;some~] reductions; ~
             the C and the Lisp ~:[differ~;agree~]~%"
          (second c) (first c) (> (third c) 0) (equal c l)))
(dolist (n '(60491 65011 1040399 1046527))
  (let* ((w (if (> n 65536) 10 8))
         (r (sn-limited (lambda () (sn-factor w n)) 8))
         (l (progn (%natives nil) (prog1 (sn-limited (lambda () (sn-factor w n)) 8) (%natives t)))))
    (format t "~D as a product of two ~D-bit factors, small capacities: ~(~S~), ~(~S~) without them, ~
               ~:[no~;some~] reductions; the C and the Lisp ~:[differ~;agree~]~%"
            n w (second r) (first r) (> (third r) 0) (equal r l))))

;; The capacities (satcore.lisp's +SAT-NODES+ and +SAT-CLAUSES+): a conjunction of 400000 inputs is 800001
;; nodes and its cone 1200001 clauses, past the 262144 nodes and the 1048576 clauses of the stores before
;; the SPU's FA proofs needed more; the C alone (the Lisp is slow at this size)
(let ((l 1))
  (aig-reset)
  (dotimes (i 400000) (setq l (aig-and l (aig-input))))
  (let ((r (aig-sat l 0)))
    (format t "a conjunction of 400000 inputs: ~(~A~), ~D nodes, failed ~D~%" r (first (aig-stats)) (aig-failed))))
