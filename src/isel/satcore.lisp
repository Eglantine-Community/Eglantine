;;;; satcore.lisp - the prover's and-inverter graph and CDCL solver, in the static subset.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; prove.lisp bit-blasts expressions into one and-inverter graph (AIG): two-input AND gates with
;;;; edges that can be negated, structurally hashed, constants folded. Then it asks whether a
;;;; literal can be true. The answer comes from CDCL on the Tseitin clauses of the literal's cone
;;;; [TSEITIN70]: first-UIP clause learning [GRASP99], two watched literals and VSIDS [CHAFF01] on a
;;;; binary heap [MINISAT03], phase saving [PIPATSRISAWAT07] and Luby restarts [LUBY93], under a
;;;; budget of conflicts. The steps are those of ucas 7677671a src/sat.c [UCAS], without its
;;;; certificates, in the same order, so that one question gets the same model each time.
;;;;
;;;; A literal is 2 * node + negated. Node 0 is the constant false: literal 0 is false and literal 1
;;;; is true. There is one graph. AIG-RESET starts the next one.
;;;;
;;;; This file is an engine (docs/ctil.md, "Engines"). ctil lowers the entries (AIG-...) to C and
;;;; runs that C in their place; ECL runs this Lisp. Entries take and give integers only, so
;;;; prove.lisp gives AIG-SAT's keywords and AIG-STATS's list.
;;;;
;;;; A watch list is a list of cells with a last cell, in place of ucas's array: a cell that moves
;;;; goes to the end of its new list, and the cells that stay keep their order, as the array does.
;;;;
;;;; When the learnt clauses come near the capacities of clauses or of literals, SATK-REDUCE deletes
;;;; about half of those that can go, the clauses of highest LBD [GLUCOSE09] first, and compacts the
;;;; arena (the reduction of the clause database [MINISAT03]). The clauses of the cone, the binary
;;;; ones, those of LBD 2 or less and the reasons of the trail stay; the binary ones and those of LBD
;;;; 2 or less can go only when they alone fill half of the room. A learnt clause follows from the
;;;; others, so a deletion never changes an answer; a question that never comes near the capacities
;;;; never reduces, and gets the same model as before. AIG-LIMIT makes the capacities of the learnt
;;;; clauses smaller, so that a test can make the solver reduce on a small question.
;;;;
;;;; When the graph cannot go on, AIG-FAILED gives the cause and AIG-SOLVE answers +SAT-FAILED+.
;;;; The causes are a literal of no node of the graph (+SAT-BAD-LITERAL+) and a capacity that is
;;;; full (+SAT-FULL-...+). A full capacity never gives :UNSAT. AIG-RESET clears the cause.

(in-package :isel)

;;; ---- capacities ---------------------------------------------------------------------------

;; Measured on the PPU plans' proofs (prove-ppu-x86, 478 questions): at most 77147 nodes, 352407
;; clauses and 14973921 literals of clauses (the learnt clauses of one question at the budget of
;; 200000 conflicts, which keeps them all). The SPU's single-precision FA, FS, FMA, FMS and FNMS
;; (isel_spux86, isel_spux86f: the TwoSum and exact-product cases on 4 lanes, the FPSCR's flags) need
;; more than 262144 nodes and more than 1048576 clauses, and fit 1048576 and 4194304. A full
;; capacity makes the question :UNKNOWN, and prove.lisp says so on stderr.
(defconstant +sat-nodes+ 1048576 "nodes of the graph, node 0 included: the solver's variables")
(defconstant +sat-vars1+ (+ +sat-nodes+ 1) "a learnt clause, and the levels")
(defconstant +sat-lits+ (* 2 +sat-nodes+) "literals: the heads of the watch lists")
(defconstant +sat-table+ (* 2 +sat-nodes+) "slots of the node table at most: a power of two")
(defconstant +sat-clauses+ 4194304 "the clauses of one AIG-SOLVE: the cone's and the learnt")
(defconstant +sat-arena+ 33554432 "the literals of those clauses")
(defconstant +sat-cells+ (+ (* 2 +sat-clauses+) 1) "watch cells: two for each clause; cell 0 ends a list")
(defconstant +sat-lbds+ 64 "the LBD classes of SATK-REDUCE: an LBD of 63 or more is in class 63")

;;; ---- codes ----------------------------------------------------------------------------------

;; what AIG-SOLVE answers
(defconstant +sat-unsat+ 0)
(defconstant +sat-sat+ 1 "the model is kept for AIG-VALUE")
(defconstant +sat-unknown+ 2 "the budget of conflicts is spent")
(defconstant +sat-failed+ 3 "AIG-FAILED gives the cause")

;; why the graph cannot go on (AIG-FAILED)
(defconstant +sat-bad-literal+ 1 "a literal of no node of the graph")
(defconstant +sat-full-nodes+ 2 "+SAT-NODES+")
(defconstant +sat-full-clauses+ 3 "+SAT-CLAUSES+")
(defconstant +sat-full-arena+ 4 "+SAT-ARENA+")
(defconstant +sat-bad-model+ 5 "the model does not make the goal true: an error of this file")

(defconstant +sat-free+ 2 "the value of a variable that has none")

;;; ---- the store ----------------------------------------------------------------------------

(defstore satg *satg*
  (failed) (started)                    ; STARTED: 1 after the first AIG-RESET
  ;; the graph
  (n) (hcap) (hstamp)
  (f0 +sat-nodes+) (f1 +sat-nodes+)     ; a node's operands; an input's are 0 and 0
  (table +sat-table+) (table-at +sat-table+)      ; node + 1, when TABLE-AT is HSTAMP
  ;; the last model: a value per node, for the first NVAL nodes
  (model) (nval) (val +sat-nodes+ (unsigned-byte 8))
  (conflicts nil (unsigned-byte 64)) (decisions nil (unsigned-byte 64))
  ;; the solver of one AIG-SOLVE, for its NV variables
  (nv) (unsat)
  (as +sat-nodes+ (unsigned-byte 8))    ; 0, 1 or +SAT-FREE+
  (lev +sat-nodes+) (rsn +sat-nodes+)   ; level; reason clause + 1, or 0
  (phase +sat-nodes+ (unsigned-byte 8))
  (act +sat-nodes+ double-float) (inc nil double-float)
  (heap +sat-nodes+) (hpos +sat-nodes+) (nheap)   ; HPOS: place in HEAP + 1, or 0
  (trail +sat-nodes+) (ntrail) (qhead)
  (tlim +sat-vars1+) (nlev)
  (seen +sat-nodes+ (unsigned-byte 8)) (in +sat-nodes+ (unsigned-byte 8)) (stack +sat-nodes+)
  (learnt +sat-vars1+) (bt)             ; a clause to add; the level ANALYZE goes back to
  ;; clauses: their literals in AR from CST, CLEN of them
  (ncl) (nar)
  (cst +sat-clauses+) (clen +sat-clauses+) (ar +sat-arena+)
  ;; the clause database's reduction: the cone's clauses (NORIG) and literals (NORAR), the learnt
  ;; after them; the capacities of this solve (CAP-CL, CAP-AR) and the use that starts a reduction
  ;; (RED-CL, RED-AR); a learnt clause's LBD; a clause's place after a reduction + 1, or a mark
  (norig) (norar) (cap-cl) (cap-ar) (red-cl) (red-ar) (reductions)
  (lim-cl) (lim-ar)                     ; AIG-LIMIT's room for learnt clauses; 0: the store's
  (lbd +sat-clauses+) (cmap +sat-clauses+) (lbdn +sat-lbds+)
  (lstamp +sat-vars1+) (lmark)          ; a level is in the clause when LSTAMP is LMARK
  ;; the watch lists: per literal, the clauses that watch its negation
  (whead +sat-lits+) (wtail +sat-lits+) (wnext)
  (wclause +sat-cells+) (wlink +sat-cells+)
  ;; AIG-CONE-HASH's walk (prove.lisp's memo): a node's number in it, 0 when not met; the nodes in the
  ;; walk's order, from 1; how many
  (kid +sat-nodes+) (kord +sat-nodes+) (ksize))

(defmacro satg (slot &optional (index nil index-p))
  "the store's counter SLOT, or element INDEX of its array SLOT"
  (let ((reader (intern (format nil "SATG-~A" slot) :isel)))
    (if index-p `(aref (,reader *satg*) ,index) `(,reader *satg*))))

(defun satk-fail (why)
  "the graph cannot go on, because of WHY; the first cause is kept"
  (declare (type u32 why))
  (when (= (satg failed) 0) (setf (satg failed) why))
  0)

(defun satk-lit-ok (l)
  "1 when L is a literal of a node of the graph, else 0 (the graph then fails)"
  (declare (type u32 l))
  (if (and (= (satg started) 1) (< (ash l -1) (satg n)))
      1
      (satk-fail +sat-bad-literal+)))

;;; ---- the graph ----------------------------------------------------------------------------

(defun satk-new-stamp ()
  "a stamp no slot of the node table has: every slot is then empty"
  (when (= (satg hstamp) #xFFFFFFFF)
    (dotimes (i +sat-table+) (setf (satg table-at i) 0))
    (setf (satg hstamp) 0))
  (setf (satg hstamp) (+ (satg hstamp) 1))
  0)

(defun satk-reset ()
  (setf (satg started) 1 (satg failed) 0 (satg n) 1 (satg hcap) 4096 (satg model) 0 (satg nval) 0
        (satg f0 0) 0 (satg f1 0) 0)
  (satk-new-stamp))

(defun satk-node-new (a b)
  "the node of operands A and B, a new one; 0 when the graph is full"
  (declare (type u32 a b))
  (let ((n (satg n)))
    (declare (type u32 n))
    (if (>= n +sat-nodes+)
        (satk-fail +sat-full-nodes+)
        (progn
          (setf (satg f0 n) a (satg f1 n) b (satg n) (+ n 1))
          n))))

(defun satk-slot (a b)
  (declare (type u32 a b))
  (logand (+ (logand (* a #x9e3779b1) #xFFFFFFFF) (logand (* b #x85ebca6b) #xFFFFFFFF)) (- (satg hcap) 1)))

(defun satk-put (nd)
  "node ND into the first empty slot from its own"
  (declare (type u32 nd))
  (let ((k (satk-slot (satg f0 nd) (satg f1 nd))))
    (declare (type u32 k))
    (loop while (= (satg table-at k) (satg hstamp)) do (setq k (logand (+ k 1) (- (satg hcap) 1))))
    (setf (satg table k) (+ nd 1) (satg table-at k) (satg hstamp))
    k))

(defun satk-rehash ()
  "the node table at twice its slots"
  (setf (satg hcap) (* 2 (satg hcap)))
  (satk-new-stamp)
  (loop for i from 1 below (satg n)
        do (when (or (/= (satg f0 i) 0) (/= (satg f1 i) 0)) (satk-put i)))
  0)

(defun satk-and (a b)
  (declare (type u32 a b))
  (block gate
    (when (> a b) (let ((x a)) (declare (type u32 x)) (setq a b b x)))
    (when (or (= a 0) (= a (logxor b 1))) (return-from gate 0))
    (when (or (= a 1) (= a b)) (return-from gate b))
    (when (and (>= (* 2 (satg n)) (satg hcap)) (< (satg hcap) +sat-table+)) (satk-rehash))
    (let ((k (satk-slot a b)))
      (declare (type u32 k))
      (loop while (= (satg table-at k) (satg hstamp))
            do (let ((nd (- (satg table k) 1)))
                 (declare (type u32 nd))
                 (when (and (= (satg f0 nd) a) (= (satg f1 nd) b)) (return-from gate (* 2 nd)))
                 (setq k (logand (+ k 1) (- (satg hcap) 1)))))
      (let ((nd (satk-node-new a b)))
        (declare (type u32 nd))
        (when (/= nd 0)
          (setf (satg table k) (+ nd 1) (satg table-at k) (satg hstamp)))
        (* 2 nd)))))

(defun satk-or (a b)
  (declare (type u32 a b))
  (logxor 1 (satk-and (logxor a 1) (logxor b 1))))

(defun satk-xor (a b)
  (declare (type u32 a b))
  (cond ((= a 0) b)
        ((= b 0) a)
        ((= a 1) (logxor b 1))
        ((= b 1) (logxor a 1))
        ((= a b) 0)
        ((= a (logxor b 1)) 1)
        (t (let ((x (satk-and a (logxor b 1))))
             (declare (type u32 x))
             (satk-or x (satk-and (logxor a 1) b))))))

(defun satk-mux (s x y)
  (declare (type u32 s x y))
  (cond ((or (= s 1) (= x y)) x)
        ((= s 0) y)
        (t (let ((p (satk-and s x)))
             (declare (type u32 p))
             (satk-or p (satk-and (logxor s 1) y))))))

(defun satk-eval (l)
  "L's value in the model"
  (declare (type u32 l))
  (logxor (satg val (ash l -1)) (logand l 1)))

(defun satk-model-to (end)
  "the model over nodes NVAL to END - 1: an input's value from the solver (0 past it), a gate's
   from its operands (a node's operands come before it)"
  (declare (type u32 end))
  (loop for i from (satg nval) below end
        do (setf (satg val i)
                 (cond ((= i 0) 0)
                       ((and (= (satg f0 i) 0) (= (satg f1 i) 0))
                        (if (and (< i (satg nv)) (= (satg as i) 1)) 1 0))
                       (t (logand (satk-eval (satg f0 i)) (satk-eval (satg f1 i)))))))
  (setf (satg nval) end)
  0)

;;; ---- the solver ---------------------------------------------------------------------------

(defun satk-lval (l)
  "0 or 1, L's value; +SAT-FREE+ when its variable has none"
  (declare (type u32 l))
  (let ((a (satg as (ash l -1))))
    (declare (type u32 a))
    (if (= a +sat-free+) a (logxor a (logand l 1)))))

(defun satk-append (l cell)
  "CELL at the end of literal L's watch list"
  (declare (type u32 l cell))
  (setf (satg wlink cell) 0)
  (if (= (satg wtail l) 0)
      (setf (satg whead l) cell)
      (setf (satg wlink (satg wtail l)) cell))
  (setf (satg wtail l) cell)
  0)

(defun satk-watch (l c)
  "clause C on literal L's watch list"
  (declare (type u32 l c))
  (let ((cell (satg wnext)))
    (declare (type u32 cell))
    (setf (satg wnext) (+ cell 1) (satg wclause cell) c)
    (satk-append l cell)))

(defun satk-act-less (u v)
  "T when variable U has less activity than V"
  (declare (type u32 u v))
  (< (satg act u) (satg act v)))

(defun satk-hup (i)
  (declare (type u32 i))
  (let ((v (satg heap i)))
    (declare (type u32 v))
    (loop while (and (> i 0) (satk-act-less (satg heap (ash (- i 1) -1)) v))
          do (let ((up (ash (- i 1) -1)))
               (declare (type u32 up))
               (setf (satg heap i) (satg heap up) (satg hpos (satg heap i)) (+ i 1))
               (setq i up)))
    (setf (satg heap i) v (satg hpos v) (+ i 1))
    0))

(defun satk-hdown (i)
  (declare (type u32 i))
  (let ((v (satg heap i)) (more t))
    (declare (type u32 v))
    (loop while more
          do (let ((c (+ (* 2 i) 1)))
               (declare (type u32 c))
               (if (>= c (satg nheap))
                   (setq more nil)
                   (progn
                     (when (and (< (+ c 1) (satg nheap))
                                (satk-act-less (satg heap c) (satg heap (+ c 1))))
                       (setq c (+ c 1)))
                     (if (not (satk-act-less v (satg heap c)))
                         (setq more nil)
                         (progn
                           (setf (satg heap i) (satg heap c) (satg hpos (satg heap i)) (+ i 1))
                           (setq i c)))))))
    (setf (satg heap i) v (satg hpos v) (+ i 1))
    0))

(defun satk-hpush (v)
  (declare (type u32 v))
  (when (= (satg hpos v) 0)
    (setf (satg heap (satg nheap)) v (satg nheap) (+ (satg nheap) 1) (satg hpos v) (satg nheap))
    (satk-hup (- (satg nheap) 1)))
  0)

(defun satk-hpop ()
  (let ((v (satg heap 0)))
    (declare (type u32 v))
    (setf (satg hpos v) 0 (satg nheap) (- (satg nheap) 1))
    (when (> (satg nheap) 0)
      (setf (satg heap 0) (satg heap (satg nheap)) (satg hpos (satg heap 0)) 1)
      (satk-hdown 0))
    v))

(defun satk-bump (v)
  (declare (type u32 v))
  (setf (satg act v) (+ (satg act v) (satg inc)))
  (when (> (satg act v) 1d100)
    (dotimes (i (satg nv)) (setf (satg act i) (* (satg act i) 1d-100)))
    (setf (satg inc) (* (satg inc) 1d-100)))
  (when (/= (satg hpos v) 0) (satk-hup (- (satg hpos v) 1)))
  0)

(defun satk-assign (l reason)
  "literal L true at the level of now, because of clause REASON - 1 (0: a decision or a unit)"
  (declare (type u32 l reason))
  (let ((v (ash l -1)))
    (declare (type u32 v))
    (setf (satg as v) (logxor 1 (logand l 1)) (satg lev v) (satg nlev) (satg rsn v) reason
          (satg trail (satg ntrail)) l (satg ntrail) (+ (satg ntrail) 1))
    0))

(defun satk-clause (n)
  "the clause of the first N literals of LEARNT; one of one literal is assigned, not kept"
  (declare (type u32 n))
  (when (= (satg unsat) 0)
    (if (= n 1)
        (let ((x (satk-lval (satg learnt 0))))
          (declare (type u32 x))
          (cond ((= x 0) (setf (satg unsat) 1))
                ((= x +sat-free+) (satk-assign (satg learnt 0) 0))))
        (cond ((>= (satg ncl) (satg cap-cl)) (satk-fail +sat-full-clauses+))
              ((> (+ (satg nar) n) (satg cap-ar)) (satk-fail +sat-full-arena+))
              (t (let ((c (satg ncl)) (at (satg nar)))
                   (declare (type u32 c at))
                   (setf (satg cst c) at (satg clen c) n)
                   (dotimes (k n) (setf (satg ar (+ at k)) (satg learnt k)))
                   (setf (satg nar) (+ at n) (satg ncl) (+ c 1))
                   (satk-watch (logxor (satg learnt 0) 1) c)
                   (satk-watch (logxor (satg learnt 1) 1) c))))))
  0)

(defun satk-clause-of (a b c n)
  "the clause of literals A, B and C, the first N of them"
  (declare (type u32 a b c n))
  (setf (satg learnt 0) a (satg learnt 1) b (satg learnt 2) c)
  (satk-clause n))

(defun satk-propagate ()
  "the literals the clauses imply, from QHEAD on: -> a clause they make false + 1, or 0"
  (block propagate
    (loop while (< (satg qhead) (satg ntrail))
          do (let* ((p (satg trail (satg qhead))) (fl (logxor p 1)) (prev 0) (cell (satg whead p)))
               (declare (type u32 p fl prev cell))
               (setf (satg qhead) (+ (satg qhead) 1))
               (loop while (/= cell 0)
                     do (let* ((next (satg wlink cell)) (c (satg wclause cell))
                               (at (satg cst c)) (len (satg clen c)) (moved nil))
                          (declare (type u32 next c at len))
                          (when (= (satg ar at) fl)
                            (setf (satg ar at) (satg ar (+ at 1)) (satg ar (+ at 1)) fl))
                          (if (= (satk-lval (satg ar at)) 1)
                              (setq prev cell)
                              (let ((k 2))
                                (declare (type u32 k))
                                (loop while (and (< k len) (not moved))
                                      do (if (/= (satk-lval (satg ar (+ at k))) 0)
                                             (progn
                                               ;; the clause watches literal K now: the cell leaves P's
                                               ;; list for the end of that literal's
                                               (setf (satg ar (+ at 1)) (satg ar (+ at k)) (satg ar (+ at k)) fl)
                                               (if (= prev 0)
                                                   (setf (satg whead p) next)
                                                   (setf (satg wlink prev) next))
                                               (when (= (satg wtail p) cell) (setf (satg wtail p) prev))
                                               (satk-append (logxor (satg ar (+ at 1)) 1) cell)
                                               (setq moved t))
                                             (setq k (+ k 1))))
                                (unless moved
                                  (setq prev cell)
                                  (if (= (satk-lval (satg ar at)) 0)
                                      (return-from propagate (+ c 1))
                                      (satk-assign (satg ar at) (+ c 1))))))
                          (setq cell next)))))
    0))

(defun satk-backtrack (lev)
  "undo the levels above LEV"
  (declare (type u32 lev))
  (when (> (satg nlev) lev)
    (loop while (> (satg ntrail) (satg tlim lev))
          do (let* ((l (satg trail (- (satg ntrail) 1))) (v (ash l -1)))
               (declare (type u32 l v))
               (setf (satg ntrail) (- (satg ntrail) 1)
                     (satg phase v) (satg as v) (satg as v) +sat-free+)
               (satk-hpush v)))
    (setf (satg qhead) (satg ntrail) (satg nlev) lev))
  0)

(defun satk-analyze (confl)
  "first-UIP learning from clause CONFL: the learnt clause in LEARNT, its asserting literal first
   and a literal of the level to go back to (BT) second -> its length"
  (declare (type u32 confl))
  (let ((path 0) (n 1) (idx (- (satg ntrail) 1)) (p 0) (first t) (c confl) (more t))
    (declare (type u32 path n p c) (type (signed-byte 64) idx))
    (loop while more
          do (let ((at (satg cst c)) (len (satg clen c)))
               (declare (type u32 at len))
               (loop for k from (if first 0 1) below len
                     do (let* ((l (satg ar (+ at k))) (v (ash l -1)))
                          (declare (type u32 l v))
                          (unless (or (= (satg seen v) 1) (= (satg lev v) 0))
                            (setf (satg seen v) 1)
                            (satk-bump v)
                            (if (>= (satg lev v) (satg nlev))
                                (setq path (+ path 1))
                                (setf (satg learnt n) l n (+ n 1))))))
               (loop while (= (satg seen (ash (satg trail idx) -1)) 0) do (setq idx (- idx 1)))
               (setq p (satg trail idx) idx (- idx 1) first nil path (- path 1))
               (let ((r (satg rsn (ash p -1))))
                 (declare (type u32 r))
                 (setf (satg seen (ash p -1)) 0)
                 (if (= path 0)
                     (setq more nil)
                     (when (/= r 0)
                       ;; P first in its reason, which the next turn reads from its second literal on
                       (setq c (- r 1))
                       (let ((rat (satg cst c)))
                         (declare (type u32 rat))
                         (when (/= (satg ar rat) p)
                           (block find
                             (loop for k from 1 below (satg clen c)
                                   do (when (= (satg ar (+ rat k)) p)
                                        (setf (satg ar (+ rat k)) (satg ar rat) (satg ar rat) p)
                                        (return-from find 0)))))))))))
    (setf (satg learnt 0) (logxor p 1) (satg bt) 0)
    (loop for k from 1 below n
          do (let ((v (ash (satg learnt k) -1)))
               (declare (type u32 v))
               (setf (satg seen v) 0)
               (when (> (satg lev v) (satg bt))
                 (let ((x (satg learnt 1)))
                   (declare (type u32 x))
                   (setf (satg bt) (satg lev v) (satg learnt 1) (satg learnt k) (satg learnt k) x)))))
    n))

(defun satk-lbd (n)
  "the LBD of the first N literals of LEARNT: the number of their levels [GLUCOSE09]"
  (declare (type u32 n))
  (when (= (satg lmark) #xFFFFFFFF)
    (dotimes (i +sat-vars1+) (setf (satg lstamp i) 0))
    (setf (satg lmark) 0))
  (setf (satg lmark) (+ (satg lmark) 1))
  (let ((g 0))
    (declare (type u32 g))
    (dotimes (k n)
      (let ((lv (satg lev (ash (satg learnt k) -1))))
        (declare (type u32 lv))
        (when (/= (satg lstamp lv) (satg lmark))
          (setf (satg lstamp lv) (satg lmark) g (+ g 1)))))
    g))

(defun satk-red-limits ()
  "the use of clauses and literals that starts the next reduction: 15/16 of the room the cone leaves
   for learnt clauses, or half way from the use of now to the capacity when that is less"
  (let ((cl (- (satg cap-cl) (ash (- (satg cap-cl) (satg norig)) -4)))
        (ar (- (satg cap-ar) (ash (- (satg cap-ar) (satg norar)) -4))))
    (declare (type u32 cl ar))
    (setf (satg red-cl) (min cl (+ (satg ncl) (ash (- (satg cap-cl) (satg ncl)) -1)))
          (satg red-ar) (min ar (+ (satg nar) (ash (- (satg cap-ar) (satg nar)) -1))))
    0))

(defun satk-reduce ()
  "delete about half of the learnt clauses that can go (not the reasons of the trail; not the
   binary ones and those of LBD 2 or less, unless they fill half of the room), the highest LBDs
   first and, in the class of the cut, the oldest first; then compact the arena, move the reasons
   of the trail to the clauses' new places and make the watch lists again"
  (let ((lo (satg norig)) (hi (satg ncl)) (cand 0) (left 0) (b 0) (w 0) (wat (satg norar))
        (kcl 0) (kar 0) (keep 1))
    (declare (type u32 lo hi cand left w wat kcl kar keep) (type (signed-byte 64) b))
    ;; the binary clauses and those of LBD 2 or less stay, unless they alone fill half of the room
    (loop for c from lo below hi
          do (when (or (<= (satg clen c) 2) (<= (satg lbd c) 2))
               (setq kcl (+ kcl 1) kar (+ kar (satg clen c)))))
    (when (or (> kcl (ash (- (satg cap-cl) lo) -1)) (> kar (ash (- (satg cap-ar) wat) -1)))
      (setq keep 0))
    ;; CMAP: 0 a clause that can go, 1 one that stays, 2 one that goes
    (loop for c from lo below hi
          do (setf (satg cmap c) (if (and (= keep 1) (or (<= (satg clen c) 2) (<= (satg lbd c) 2))) 1 0)))
    (dotimes (i (satg ntrail))
      (let ((r (satg rsn (ash (satg trail i) -1))))
        (declare (type u32 r))
        (when (> r lo) (setf (satg cmap (- r 1)) 1))))
    (dotimes (i +sat-lbds+) (setf (satg lbdn i) 0))
    (loop for c from lo below hi
          do (when (= (satg cmap c) 0)
               (let ((g (min (satg lbd c) (- +sat-lbds+ 1))))
                 (declare (type u32 g))
                 (setf (satg lbdn g) (+ (satg lbdn g) 1)))
               (setq cand (+ cand 1))))
    ;; the cut: the classes above B go; LEFT clauses of class B go too
    (setq left (ash cand -1) b (- +sat-lbds+ 1))
    (loop while (and (> left 0) (>= b 0) (<= (satg lbdn b) left))
          do (setq left (- left (satg lbdn b)) b (- b 1)))
    (loop for c from lo below hi
          do (when (= (satg cmap c) 0)
               (let ((g (min (satg lbd c) (- +sat-lbds+ 1))))
                 (declare (type u32 g))
                 (cond ((> g b) (setf (satg cmap c) 2))
                       ((and (= g b) (> left 0)) (setf (satg cmap c) 2) (setq left (- left 1)))))))
    ;; the clauses that stay, in their order, to the front: a clause never moves up
    (setq w lo)
    (loop for c from lo below hi
          do (when (/= (satg cmap c) 2)
               (let ((at (satg cst c)) (len (satg clen c)))
                 (declare (type u32 at len))
                 (dotimes (k len) (setf (satg ar (+ wat k)) (satg ar (+ at k))))
                 (setf (satg cst w) wat (satg clen w) len (satg lbd w) (satg lbd c) (satg cmap c) (+ w 1))
                 (setq wat (+ wat len) w (+ w 1)))))
    (setf (satg ncl) w (satg nar) wat (satg reductions) (+ (satg reductions) 1))
    (dotimes (i (satg ntrail))
      (let* ((v (ash (satg trail i) -1)) (r (satg rsn v)))
        (declare (type u32 v r))
        (when (> r lo) (setf (satg rsn v) (satg cmap (- r 1))))))
    ;; the watch lists again: each clause watches its first two literals, as before
    (dotimes (l (* 2 (satg nv))) (setf (satg whead l) 0 (satg wtail l) 0))
    (setf (satg wnext) 1)
    (dotimes (c w)
      (let ((at (satg cst c)))
        (declare (type u32 at))
        (satk-watch (logxor (satg ar at) 1) c)
        (satk-watch (logxor (satg ar (+ at 1)) 1) c)))
    (satk-red-limits)))

(defun satk-luby (x)
  "term X of the Luby sequence 1 1 2 1 1 2 4 ..., at most 2^20"
  (declare (type u32 x))
  (let ((size 1) (seq 0))
    (declare (type u32 size seq))
    (loop while (< size (+ x 1)) do (setq seq (+ seq 1) size (+ (* 2 size) 1)))
    (loop while (/= (- size 1) x)
          do (setq size (ash (- size 1) -1) seq (- seq 1) x (mod x size)))
    (ash 1 (min seq 20))))

(defun satk-solve (budget)
  "CDCL on the clauses -> +SAT-SAT+, +SAT-UNSAT+, +SAT-UNKNOWN+ (BUDGET conflicts, 0: no limit)
   or +SAT-FAILED+"
  (declare (type u64 budget))
  (let ((confl 0) (dec 0) (restarts 0) (limit (* 100 (satk-luby 0))) (since 0) (r +sat-unknown+) (more t))
    (declare (type u64 confl dec) (type u32 restarts limit since r))
    (when (= (satg unsat) 1) (setq r +sat-unsat+ more nil))
    (loop while more
          do (let ((c (satk-propagate)))
               (declare (type u32 c))
               (cond ((/= c 0)
                      (setq confl (+ confl 1) since (+ since 1))
                      (if (= (satg nlev) 0)
                          (setq r +sat-unsat+ more nil)
                          (let ((n (satk-analyze (- c 1))))
                            (declare (type u32 n))
                            (satk-backtrack (satg bt))
                            (if (= n 1)
                                (satk-assign (satg learnt 0) 0)
                                (let ((g (satk-lbd n)))
                                  (declare (type u32 g))
                                  (when (or (> (+ (satg ncl) 1) (satg red-cl)) (> (+ (satg nar) n) (satg red-ar)))
                                    (satk-reduce))
                                  (satk-clause n)
                                  (when (= (satg failed) 0) (setf (satg lbd (- (satg ncl) 1)) g))
                                  (satk-assign (satg learnt 0) (satg ncl))))
                            (setf (satg inc) (* (satg inc) 1.05d0))
                            (cond ((/= (satg failed) 0) (setq r +sat-failed+ more nil))
                                  ((and (> budget 0) (>= confl budget)) (setq more nil))))))
                     ((>= since limit)
                      (setq since 0 restarts (+ restarts 1) limit (* 100 (satk-luby restarts)))
                      (satk-backtrack 0))
                     (t
                      (let ((v 0) (found nil))
                        (declare (type u32 v))
                        (loop while (and (not found) (> (satg nheap) 0))
                              do (setq v (satk-hpop))
                                 (when (= (satg as v) +sat-free+) (setq found t)))
                        (if (not found)
                            (setq r +sat-sat+ more nil)
                            (progn
                              (setq dec (+ dec 1))
                              (setf (satg tlim (satg nlev)) (satg ntrail) (satg nlev) (+ (satg nlev) 1))
                              (satk-assign (logior (* 2 v) (if (= (satg phase v) 1) 0 1)) 0))))))))
    (setf (satg conflicts) confl (satg decisions) dec)
    r))

(defun satk-cone (goal)
  "the Tseitin clauses of GOAL's cone, its variables on the heap, then GOAL as a unit clause"
  (declare (type u32 goal))
  (let ((top 0))
    (declare (type u32 top))
    (satk-clause-of 1 0 0 1)            ; variable 0 is false
    (setf (satg stack 0) (ash goal -1) (satg in (ash goal -1)) 1 top 1)
    (loop while (> top 0)
          do (setq top (- top 1))
             (let* ((v (satg stack top)) (a (satg f0 v)) (b (satg f1 v)))
               (declare (type u32 v a b))
               (when (/= v 0)
                 (satk-hpush v)
                 (unless (and (= a 0) (= b 0))
                   (let ((o (* 2 v)))
                     (declare (type u32 o))
                     (satk-clause-of (logxor o 1) a 0 2)
                     (satk-clause-of (logxor o 1) b 0 2)
                     (satk-clause-of o (logxor a 1) (logxor b 1) 3))
                   (when (= (satg in (ash a -1)) 0)
                     (setf (satg in (ash a -1)) 1 (satg stack top) (ash a -1) top (+ top 1)))
                   (when (= (satg in (ash b -1)) 0)
                     (setf (satg in (ash b -1)) 1 (satg stack top) (ash b -1) top (+ top 1)))))))
    (satk-clause-of goal 0 0 1)))

(defun satk-start (nv)
  "an empty solver for variables 0 to NV - 1"
  (declare (type u32 nv))
  (setf (satg nv) nv (satg unsat) 0 (satg inc) 1d0 (satg nheap) 0 (satg ntrail) 0 (satg qhead) 0
        (satg nlev) 0 (satg ncl) 0 (satg nar) 0 (satg wnext) 1 (satg reductions) 0
        (satg cap-cl) +sat-clauses+ (satg cap-ar) +sat-arena+)
  (dotimes (i nv)
    (setf (satg as i) +sat-free+ (satg lev i) 0 (satg rsn i) 0 (satg phase i) 0 (satg act i) 0d0
          (satg hpos i) 0 (satg seen i) 0 (satg in i) 0
          (satg whead (* 2 i)) 0 (satg wtail (* 2 i)) 0
          (satg whead (+ (* 2 i) 1)) 0 (satg wtail (+ (* 2 i) 1)) 0))
  0)

;;; ---- the entries: what prove.lisp calls ---------------------------------------------------

(defmacro sat-entry (name c-name lambda-list &body body)
  "an entry of the graph, for prove.lisp: ctil lowers it into itself, as satc_C-NAME (core's
   DEFINE-ENGINE-ENTRY), and runs that C in its place"
  `(define-engine-entry satcore ,name ,c-name ,lambda-list ,@body))

(sat-entry aig-reset "reset" ()
  "start an empty graph"
  (satk-reset)
  1)

(sat-entry aig-input "input" ()
  "-> the literal of a new input"
  (when (= (satg started) 0) (satk-reset))
  (* 2 (satk-node-new 0 0)))

(sat-entry aig-and "and" (a b)
  (declare (type u32 a b))
  (if (and (= (satk-lit-ok a) 1) (= (satk-lit-ok b) 1)) (satk-and a b) 0))

(sat-entry aig-or "or" (a b)
  (declare (type u32 a b))
  (if (and (= (satk-lit-ok a) 1) (= (satk-lit-ok b) 1)) (satk-or a b) 0))

(sat-entry aig-xor "xor" (a b)
  (declare (type u32 a b))
  (if (and (= (satk-lit-ok a) 1) (= (satk-lit-ok b) 1)) (satk-xor a b) 0))

(sat-entry aig-fanins "fanins" (l)
  "the operands of L's node as the graph keeps them, the first in the high 32 bits: (+ (* 2^32 a) b); 0 for
   an input or the constant. It reads the graph alone, no solver state (prove.lisp's SAT-CONE-KEY)"
  (declare (type u32 l))
  (if (= (satk-lit-ok l) 0)
      0
      (let ((v (ash l -1)))
        (declare (type u32 v))
        (logior (ash (satg f0 v) 32) (satg f1 v)))))

(defun satk-knum (lit)
  "LIT in AIG-CONE-HASH's numbers, + 2 (the constants 2 and 3); a node met for the first time is numbered"
  (declare (type u32 lit))
  (let ((v (ash lit -1)))
    (declare (type u32 v))
    (if (= v 0)
        (+ 2 (logand lit 1))
        (progn
          (when (= (satg kid v) 0)
            (setf (satg ksize) (+ (satg ksize) 1) (satg kid v) (satg ksize) (satg kord (satg ksize)) v))
          (+ 2 (* 2 (satg kid v)) (logand lit 1))))))

(defun satk-fnv (h w)
  "32-bit FNV-1a: hash H, then the number W"
  (declare (type u64 h) (type u32 w))
  (logand (* (logxor h w) 16777619) #xFFFFFFFF))

(sat-entry aig-cone-hash "conehash" (goal)
  "the 32-bit FNV-1a of GOAL's question with no node numbers (prove.lisp's SAT-CONE-KEY, the same walk and
   numbers); AIG-CONE-SIZE then gives its cone's nodes. 0 for a constant. It reads the graph alone"
  (declare (type u32 goal))
  (if (or (< goal 2) (= (satk-lit-ok goal) 0))
      0
      (let ((h 2166136261) (k 1))
        (declare (type u64 h) (type u32 k))
        (setf (satg ksize) 1 (satg kid (ash goal -1)) 1 (satg kord 1) (ash goal -1))
        (loop while (<= k (satg ksize))
              do (let* ((v (satg kord k)) (a (satg f0 v)) (b (satg f1 v)))
                   (declare (type u32 v a b))
                   (if (and (= a 0) (= b 0))
                       (setq h (satk-fnv (satk-fnv h 0) 0))
                       (let ((x (satk-knum a)))
                         (declare (type u32 x))
                         (setq h (satk-fnv (satk-fnv h x) (satk-knum b)))))
                   (setq k (+ k 1))))
        (setq h (satk-fnv h (logand goal 1)))
        ;; the numbers back to 0, for the next walk
        (dotimes (i (satg ksize)) (setf (satg kid (satg kord (+ i 1))) 0))
        h)))

(sat-entry aig-cone-size "conesize" () "the nodes of the cone of the last AIG-CONE-HASH" (satg ksize))

(sat-entry aig-mux "mux" (s a b)
  "-> A when S, else B"
  (declare (type u32 s a b))
  (if (and (= (satk-lit-ok s) 1) (= (satk-lit-ok a) 1) (= (satk-lit-ok b) 1)) (satk-mux s a b) 0))

(sat-entry aig-solve "solve" (goal budget)
  "can GOAL be true? -> +SAT-SAT+ (the model is kept), +SAT-UNSAT+, +SAT-UNKNOWN+ (BUDGET conflicts
   spent; 0: no limit) or +SAT-FAILED+"
  (declare (type u32 goal) (type u64 budget))
  (setf (satg conflicts) 0 (satg decisions) 0)
  (cond ((/= (satg failed) 0) +sat-failed+)
        ((= (satk-lit-ok goal) 0) +sat-failed+)
        ((= goal 0) +sat-unsat+)
        (t (satk-start (satg n))
           (satk-cone goal)
           ;; the capacities of the learnt clauses: the store's, or AIG-LIMIT's past the cone
           (setf (satg norig) (satg ncl) (satg norar) (satg nar))
           (when (/= (satg lim-cl) 0)
             (setf (satg cap-cl) (min +sat-clauses+ (+ (satg ncl) (satg lim-cl)))))
           (when (/= (satg lim-ar) 0)
             (setf (satg cap-ar) (min +sat-arena+ (+ (satg nar) (satg lim-ar)))))
           (satk-red-limits)
           (if (/= (satg failed) 0)
               +sat-failed+
               (let ((r (satk-solve budget)))
                 (declare (type u32 r))
                 (when (= r +sat-sat+)
                   ;; the inputs from the solver, the gates evaluated; then checked against the goal
                   (setf (satg nval) 0 (satg model) 1)
                   (satk-model-to (satg nv))
                   (when (/= (satk-eval goal) 1)
                     (satk-fail +sat-bad-model+)
                     (setq r +sat-failed+)))
                 r)))))

(sat-entry aig-value "value" (l)
  "-> 0 or 1: L in the last model (nodes made after it: their value from their operands, an input's 0)"
  (declare (type u32 l))
  (cond ((= (satk-lit-ok l) 0) 0)
        ((= (satg model) 0) 0)
        (t (when (>= (ash l -1) (satg nval))
             (setf (satg nv) 0)
             (satk-model-to (satg n)))
           (satk-eval l))))

(sat-entry aig-failed "failed" ()
  "0, or why the graph cannot go on until the next AIG-RESET (+SAT-BAD-LITERAL+, +SAT-FULL-...+)"
  (satg failed))

(sat-entry aig-limit "limit" (clauses literals)
  "the capacities of the learnt clauses and of their literals, past those of the cone, for the next
   AIG-SOLVEs; at most the store's, and 0: the store's. A test makes them small, so that the solver
   reduces its learnt clauses"
  (declare (type u32 clauses literals))
  (setf (satg lim-cl) clauses (satg lim-ar) literals)
  1)

(sat-entry aig-reductions "reductions" () "of the learnt clauses, in the last AIG-SOLVE" (satg reductions))
(sat-entry aig-nodes "nodes" () "the nodes of the graph, node 0 included" (satg n))
(sat-entry aig-conflicts "conflicts" () "of the last AIG-SOLVE" (satg conflicts))
(sat-entry aig-decisions "decisions" () "of the last AIG-SOLVE" (satg decisions))

;; the evaluator runs ctil's C of the entries above from here on, when ctil was built from this file
#+ctil (%engine 'satcore)
