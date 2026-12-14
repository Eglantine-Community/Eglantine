;; The prover's graph and solver as ctil runs them, the C it lowered from src/isel/satcore.lisp
;; (docs/ctil.md, "Engines"), against the same engine evaluated as Lisp (%NATIVES off): the same random
;; graphs and questions both ways, and every answer compared: each literal made, each answer, the
;; counts of the graph and the solver, and the value of each literal in each model.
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
    (dotimes (q 6)
      (let* ((g (nth (sn-rnd (length lits)) lits))
             (r (aig-sat g (nth (sn-rnd 3) '(0 3 200)))))
        (push (list g r (aig-stats) (and (eq r :sat) (mapcar #'aig-value lits))) out)))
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

(defun sn-miter (w budget)
  "can A * B differ from B * A, at W bits? -> the answer and the counts"
  (aig-reset)
  (let* ((a (make-array w)) (b (make-array w)))
    (dotimes (i w) (setf (svref a i) (aig-input) (svref b i) (aig-input)))
    (let ((x (sn-mul a b)) (y (sn-mul b a)) (d 0))
      (dotimes (i w) (setq d (aig-or d (aig-xor (svref x i) (svref y i)))))
      (list (aig-sat d budget) (aig-stats)))))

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

;; The capacities (satcore.lisp's +SAT-NODES+ and +SAT-CLAUSES+): a conjunction of 400000 inputs is 800001
;; nodes and its cone 1200001 clauses, past the 262144 nodes and the 1048576 clauses of the stores before
;; the SPU's FA proofs needed more; the C alone (the Lisp is slow at this size)
(let ((l 1))
  (aig-reset)
  (dotimes (i 400000) (setq l (aig-and l (aig-input))))
  (let ((r (aig-sat l 0)))
    (format t "a conjunction of 400000 inputs: ~(~A~), ~D nodes, failed ~D~%" r (first (aig-stats)) (aig-failed))))
