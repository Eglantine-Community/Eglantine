;; The prover's solvers as instances (satcore.lisp, "the instances"): one graph, and questions on it
;; asked of instance 0 one after the other (AIG-SAT, as prove.lisp asks them), then again K at a time
;; on K instances whose solves interleave (each instance's model read after the others have solved).
;; Each question must get the same answer, counts and (when SAT) model both ways, in the C and in
;; the Lisp (%NATIVES off). Then the carve's limits: a lane past the carve, a graph grown since the
;; carve, and a graph too big for any lane fail the lane's solve alone (+SAT-NO-LANE+).
(in-package :isel)
#-ctil (defun %natives (on) (declare (ignore on)) t)

(defvar *si-seed* 7)
(defun si-rnd (n) (setq *si-seed* (mod (+ (* *si-seed* 1103515245) 12345) 2147483648)) (mod (ash *si-seed* -8) n))

(defun si-add (a b)
  (let ((c 0) (s (make-array (length a))))
    (dotimes (i (length a) s)
      (let ((x (svref a i)) (y (svref b i)))
        (setf (svref s i) (aig-xor (aig-xor x y) c)
              c (aig-or (aig-and x y) (aig-and c (aig-xor x y))))))))

(defun si-mul (a b)
  (let* ((w (length a)) (p (make-array w :initial-element 0)))
    (dotimes (i w p)
      (let ((row (make-array w :initial-element 0)))
        (loop for j from i below w do (setf (svref row j) (aig-and (svref a (- j i)) (svref b i))))
        (setq p (si-add p row))))))

(defun si-graph ()
  "one graph: random gates on 12 inputs and the miters of A * B = B * A at 5 and 6 bits -> (literals
   questions), a question (goal budget)"
  (setq *si-seed* 7)
  (aig-reset)
  (let ((lits (list 0 1)) (qs nil))
    (dotimes (i 12) (push (aig-input) lits))
    (dotimes (i 300)
      (let* ((v (coerce lits 'vector))
             (a (logxor (svref v (si-rnd (length v))) (si-rnd 2)))
             (b (logxor (svref v (si-rnd (length v))) (si-rnd 2)))
             (c (logxor (svref v (si-rnd (length v))) (si-rnd 2))))
        (push (case (si-rnd 4) (0 (aig-and a b)) (1 (aig-or a b)) (2 (aig-xor a b)) (t (aig-mux a b c))) lits)))
    (dotimes (q 20)
      (push (list (nth (si-rnd (length lits)) lits) (nth (si-rnd 3) '(0 3 200))) qs))
    (dolist (w '(5 6))
      (let ((a (make-array w)) (b (make-array w)) (d 0))
        (dotimes (i w) (setf (svref a i) (aig-input) (svref b i) (aig-input)))
        (let ((x (si-mul a b)) (y (si-mul b a)))
          (dotimes (i w) (setq d (aig-or d (aig-xor (svref x i) (svref y i))))))
        (push d lits)
        (push (list d 0) qs)
        (push (list (logxor d 1) 30) qs)))
    (list (reverse lits) (reverse qs))))

(defun si-record (inst goal lits)
  "what instance INST holds of its last solve of GOAL: its counts and its model over LITS"
  (list goal (aig-conflicts-on inst) (aig-decisions-on inst) (aig-reductions-on inst) (aig-failed-on inst)
        (mapcar (lambda (l) (aig-value-on inst l)) lits)))

(defun si-only-sat (r)
  "R with its model only when SAT: after another answer, instance 0 keeps the model before (AIG-VALUE)"
  (if (eq (first r) :sat) r (butlast r)))

(defun si-sequential ()
  "each question on instance 0 through AIG-SAT, one after the other"
  (destructuring-bind (lits qs) (si-graph)
    (mapcar (lambda (q)
              (let ((r (aig-sat (first q) (second q))))
                (si-only-sat (list* r (rest (si-record 0 (first q) lits))))))
            qs)))

(defun si-interleaved (insts)
  "the questions K at a time, question J of a round on instance J of INSTS: the round's solves first,
   then each instance's model and counts"
  (destructuring-bind (lits qs) (si-graph)
    (aig-lanes-carve (reduce #'max insts))
    (let ((out nil) (k (length insts)))
      (loop while qs
            do (let ((round (loop repeat k while qs collect (pop qs))))
                 (let ((answers (loop for q in round for inst in insts
                                      collect (aig-solve-on inst (first q) (second q)))))
                   (loop for q in round for inst in insts for a in answers
                         do (push (si-only-sat (list* (case a (0 :unsat) (1 :sat) (2 :unknown) (t :failed))
                                                      (rest (si-record inst (first q) lits))))
                                  out)))))
      (nreverse out))))

(defparameter *si-insts* (list 3 1 32 0 7 2 5)
  "the instances of a round: lanes in no order, the last lane, and instance 0 among them")

(let* ((seq (progn (%natives t) (si-sequential)))
       (int (si-interleaved *si-insts*))
       (lanes (aig-lanes))
       (int-lisp (progn (%natives nil) (prog1 (si-interleaved *si-insts*) (%natives t)))))
  (format t "satinst: ~D lanes carved; ~D questions on one graph (~D sat, ~D unsat, ~D unknown), ~D at a time on ~
             instances ~{~D~^ ~}: ~:[differ from~;the same answers, counts and models as~] one after the other ~
             on instance 0; the C and the Lisp ~:[differ~;agree~]; ~D reductions~%"
          lanes (length seq) (count :sat seq :key #'first) (count :unsat seq :key #'first)
          (count :unknown seq :key #'first) (length *si-insts*) *si-insts*
          (equal seq int) (equal int int-lisp) (reduce #'+ (mapcar #'fourth int))))

;; the reductions of the learnt clauses (AIG-LIMIT): a lane reduces where instance 0 does, so the
;; miter at 6 bits with room for 100 learnt clauses gets the same counts on lane 2
(progn
  (destructuring-bind (lits qs) (si-graph)
    (declare (ignore lits))
    (let ((d (first (nth 22 qs))))
      (aig-lanes-carve 2)
      (aig-limit 100 20000)
      (let* ((zero (list (aig-solve-on 0 d 0) (aig-conflicts-on 0) (aig-decisions-on 0) (aig-reductions-on 0)))
             (lane (list (aig-solve-on 2 d 0) (aig-conflicts-on 2) (aig-decisions-on 2) (aig-reductions-on 2))))
        (aig-limit 0 0)
        (format t "a*b = b*a at 6 bits, room for 100 learnt clauses: instance 0 ~S, lane 2 ~S (answer conflicts ~
                   decisions reductions)~%" zero lane)))))

;; the carve's limits: a lane past it; the graph grown since it; a graph of 800001 nodes, which
;; leaves no room for a lane past instance 0's model (the C alone: the Lisp is slow at this size)
(progn
  (si-graph)
  (format t "carve 2 lanes: ~D; lane 3 answers ~D (failed ~D)~%"
          (aig-lanes-carve 2) (aig-solve-on 3 (aig-input) 0) (aig-failed-on 3))
  (format t "a node after the carve: lane 1 answers ~D (failed ~D)~%"
          (aig-solve-on 1 (aig-input) 0) (aig-failed-on 1)))
(let ((l 1))
  (aig-reset)
  (dotimes (i 400000) (setq l (aig-and l (aig-input))))
  (let ((k (aig-lanes-carve 4)))
    (format t "a conjunction of 400000 inputs: ~D lanes carved, lane 1 answers ~D (failed ~D), the graph failed ~D, ~
               instance 0 ~(~A~)~%"
            k (aig-solve-on 1 l 0) (aig-failed-on 1) (aig-failed) (aig-sat l 0))))
