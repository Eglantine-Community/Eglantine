;;;; matchcore.lisp - the cover's match of one node against its candidate patterns, in the static subset: an engine.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The cover (tile.lisp's COVER-1) unifies each node with the tiles of its kind and shape and with the
;;;; rewrites of its head (TILES-FOR, REWRITES-OF). Here those matches are one batch over flat arrays:
;;;; one kernel item for each candidate, that reads the candidate's pattern and the node and writes
;;;; only its own answer. Each answer is UNIFY's by construction (match.lisp's UNIFY-SHAPE):
;;;;
;;;;  - FAIL: a part of the pattern that UNIFY and the pair's unify hook read only as written (a rigid
;;;;    form or atom, its ancestors all rigid) is not the node's, or a variable's two rigid places hold
;;;;    two values that are not EQUAL. UNIFY fails there.
;;;;  - MATCH: the whole pattern is rigid or variables, and fits: the bindings are the node's parts that
;;;;    the variables' places hold, as UNIFY binds them.
;;;;  - ASK: the rigid parts fit, and the pattern has a form that UNIFY or the hook may read through
;;;;    (OPEN): UNIFY decides, in Lisp.
;;;;
;;;; The pool. Each pattern is its nodes in prefix order: P-TAG (+MTC-VAR+, +MTC-ATOM+, +MTC-FORM+,
;;;; +MTC-OPEN+), P-VAL (a variable's slot, an atom's id, a form's length) and P-NEXT (the node after
;;;; its subtree). A form's elements follow it, its head first. An atom's id is the same for EQUAL atoms
;;;; (tile.lisp interns them); 0 is an atom of no pattern. A candidate is a row: C-ROOT and C-NVARS.
;;;;
;;;; The nodes. A batch holds one node or more, each its parts in prefix order as the pool's, after
;;;; the last node's: S-TAG (+MTC-ATOM+ or +MTC-FORM+), S-VAL, S-NEXT, and S-ID: two parts of the batch
;;;; are EQUAL if and only if their ids are equal (tile.lisp numbers them). A node is its first part.
;;;;
;;;; The items. Item I matches candidate I-ROW against the node at part I-NODE. Its answers: R-CODE,
;;;; and slots I * +MTC-MAXV+ .. of R-BIND (+MTC-UNSET+: none). One dispatch carries many nodes.
;;;;
;;;; This file is an engine (docs/ctil.md, "Engines"). ctil lowers the entries (MTCG-...) to C and runs
;;;; that C in their place; ECL runs this Lisp. The batch loop (MTCG-RUN) is independent: ctil runs its
;;;; items on its pool of threads, and a kernel dispatch may run them on a GPU (MTCK-ITEM). The layout is
;;;; the one gidoneon's SPIR-V kernel reads (issue #2381).

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(+mtc-pool+ +mtc-rows+ +mtc-subj+ +mtc-items+ +mtc-maxv+
            +mtc-var+ +mtc-atom+ +mtc-form+ +mtc-open+
            +mtc-fail+ +mtc-match+ +mtc-ask+ +mtc-unset+
            +mtc-full-pool+ +mtc-full-rows+ +mtc-full-subj+ +mtc-full-items+
            mtcs *mtcs* mtck-item
            mtcg-reset mtcg-failed mtcg-pool-count mtcg-row-count
            mtcg-subj-count mtcg-item-count
            mtcg-node mtcg-skip mtcg-row mtcg-batch mtcg-part mtcg-part-skip
            mtcg-item mtcg-run mtcg-hit mtcg-code mtcg-bind)))

;;; ---- capacities ---------------------------------------------------------------------------

;; Measured: x86-64's tiles (3108 on x86v4) with the rewrites are about 60000 nodes and 3200 rows; a
;; node of the A64 and VU searches has at most a few thousand parts. A set past a capacity is not
;; loaded (MTCG-FAILED), and tile.lisp matches its candidates in Lisp, with the same answers.
(defconstant +mtc-pool+ 1048576 "the nodes of the patterns loaded, over every set")
(defconstant +mtc-rows+ 65536 "the candidates loaded, over every set")
(defconstant +mtc-subj+ 65536 "the parts of the nodes of one batch")
(defconstant +mtc-items+ 65536 "the items of one batch")
(defconstant +mtc-maxv+ 16 "the most variables of a pattern in the batch (16 x +MTC-ITEMS+ = +MTC-POOL+)")

(defconstant +mtc-var+ 0 "a variable: P-VAL its slot")
(defconstant +mtc-atom+ 1 "an atom: P-VAL its id")
(defconstant +mtc-form+ 2 "a rigid form: P-VAL its length, its elements after it")
(defconstant +mtc-open+ 3 "a form UNIFY or the hook may read through")

(defconstant +mtc-fail+ 0)
(defconstant +mtc-match+ 1)
(defconstant +mtc-ask+ 2)

(defconstant +mtc-unset+ #xFFFFFFFF "a variable no rigid place has bound")

(defconstant +mtc-full-pool+ 1 "more pattern nodes than +MTC-POOL+")
(defconstant +mtc-full-rows+ 2 "more candidates than +MTC-ROWS+")
(defconstant +mtc-full-subj+ 3 "a batch of more parts than +MTC-SUBJ+")
(defconstant +mtc-full-items+ 4 "a batch of more items than +MTC-ITEMS+, or of more bindings than +MTC-POOL+")

;;; ---- the store ----------------------------------------------------------------------------

(defstore mtcs *mtcs*
  (failed) (npool) (nrows) (nsubj) (nitems)
  (p-tag +mtc-pool+ (unsigned-byte 8)) (p-val +mtc-pool+) (p-next +mtc-pool+)
  (c-root +mtc-rows+) (c-nvars +mtc-rows+)
  (s-tag +mtc-subj+ (unsigned-byte 8)) (s-val +mtc-subj+) (s-next +mtc-subj+) (s-id +mtc-subj+)
  (i-row +mtc-items+) (i-node +mtc-items+)
  (r-code +mtc-items+ (unsigned-byte 8)) (r-bind +mtc-pool+))

(defmacro mtcs (slot &optional (index nil index-p))
  "the store's counter SLOT, or element INDEX of its array SLOT"
  (let ((reader (intern (format nil "MTCS-~A" slot) :core)))
    (if index-p `(aref (,reader *mtcs*) ,index) `(,reader *mtcs*))))

;;; ---- one candidate: the kernel ------------------------------------------------------------

;; kernel: one item per I
(defun mtck-item (item)
  "ITEM's candidate against its node: its answer into R-CODE, its bindings into its slots of R-BIND. It
   reads the pool, the rows and the nodes, and writes only ITEM's slots"
  (declare (type u32 item))
  (let* ((row (mtcs i-row item)) (p (mtcs c-root row)) (end (mtcs p-next p)) (b0 (* item +mtc-maxv+))
         (s (mtcs i-node item)) (code +mtc-match+) (open 0))
    (declare (type u32 row p end b0 s code open))
    (dotimes (v (min (mtcs c-nvars row) +mtc-maxv+))
      (setf (mtcs r-bind (+ b0 v)) +mtc-unset+))
    (loop while (and (< p end) (/= code +mtc-fail+))
          do (let ((tag (mtcs p-tag p)) (val (mtcs p-val p)))
               (declare (type u32 tag val))
               (cond ((= tag +mtc-var+)
                      (if (< val +mtc-maxv+)
                          (let ((cur (mtcs r-bind (+ b0 val))))
                            (declare (type u32 cur))
                            (cond ((= cur +mtc-unset+) (setf (mtcs r-bind (+ b0 val)) s))
                                  ((/= (mtcs s-id cur) (mtcs s-id s)) (setq code +mtc-fail+))))
                          (setq code +mtc-fail+))
                      (setq s (mtcs s-next s) p (+ p 1)))
                     ((= tag +mtc-open+)
                      ;; UNIFY decides this part: the rest may still fail
                      (setq open 1 s (mtcs s-next s) p (mtcs p-next p)))
                     ((and (= (mtcs s-tag s) tag) (= (mtcs s-val s) val))
                      (setq s (+ s 1) p (+ p 1)))
                     (t (setq code +mtc-fail+)))))
    (when (and (= code +mtc-match+) (= open 1)) (setq code +mtc-ask+))
    (setf (mtcs r-code item) code)
    0))

;;; ---- the entries: what tile.lisp calls ----------------------------------------------------

(defmacro mtc-entry (name c-name lambda-list &body body)
  "an entry of the store, for tile.lisp: ctil lowers it into itself, as mtcc_C-NAME (core's
   DEFINE-ENGINE-ENTRY), and runs that C in its place"
  `(define-engine-entry matchcore ,name ,c-name ,lambda-list ,@body))

(mtc-entry mtcg-reset "reset" ()
  "no pattern, no candidate and no batch loaded"
  (setf (mtcs npool) 0 (mtcs nrows) 0 (mtcs nsubj) 0 (mtcs nitems) 0 (mtcs failed) 0)
  0)

(mtc-entry mtcg-failed "failed" ()
  "0, or why the last load did not fit (+MTC-FULL-...+)"
  (mtcs failed))

(mtc-entry mtcg-pool-count "pool_count" ()
  "the pattern nodes loaded"
  (mtcs npool))

(mtc-entry mtcg-row-count "row_count" ()
  "the candidates loaded"
  (mtcs nrows))

(mtc-entry mtcg-subj-count "subj_count" ()
  "the subject parts loaded in the current multi-subject batch"
  (mtcs nsubj))

(mtc-entry mtcg-item-count "item_count" ()
  "the items loaded in the current multi-subject batch"
  (mtcs nitems))

(mtc-entry mtcg-node "node" (tag val)
  "a pattern node of TAG and VAL after the last -> its index, its P-NEXT the node after it (MTCG-SKIP
   sets a form's); +MTC-UNSET+ when the pool is full (MTCG-FAILED)"
  (declare (type u32 tag val))
  (let ((i (mtcs npool)))
    (declare (type u32 i))
    (if (>= i +mtc-pool+)
        (progn (setf (mtcs failed) +mtc-full-pool+) +mtc-unset+)
        (progn (setf (mtcs p-tag i) tag (mtcs p-val i) val (mtcs p-next i) (+ i 1) (mtcs npool) (+ i 1))
               i))))

(mtc-entry mtcg-skip "skip" (i next)
  "the node after pattern node I's subtree is NEXT"
  (declare (type u32 i next))
  (when (< i +mtc-pool+) (setf (mtcs p-next i) next))
  0)

(mtc-entry mtcg-row "row" (root nvars)
  "a candidate whose pattern starts at node ROOT, with NVARS variables -> its row; +MTC-UNSET+ when the
   rows are full (MTCG-FAILED)"
  (declare (type u32 root nvars))
  (let ((r (mtcs nrows)))
    (declare (type u32 r))
    (if (or (>= r +mtc-rows+) (> nvars +mtc-maxv+))
        (progn (setf (mtcs failed) +mtc-full-rows+) +mtc-unset+)
        (progn (setf (mtcs c-root r) root (mtcs c-nvars r) nvars (mtcs nrows) (+ r 1))
               r))))

(mtc-entry mtcg-batch "batch" ()
  "a new batch, of no node and no item yet (a batch that did not fit is forgotten: MTCG-FAILED is 0)"
  (setf (mtcs nsubj) 0 (mtcs nitems) 0 (mtcs failed) 0)
  0)

(mtc-entry mtcg-part "part" (tag val id)
  "a part of TAG, VAL and ID after the batch's last -> its index (a node's first part is the node);
   +MTC-UNSET+ when the batch is full (MTCG-FAILED)"
  (declare (type u32 tag val id))
  (let ((i (mtcs nsubj)))
    (declare (type u32 i))
    (if (>= i +mtc-subj+)
        (progn (setf (mtcs failed) +mtc-full-subj+) +mtc-unset+)
        (progn (setf (mtcs s-tag i) tag (mtcs s-val i) val (mtcs s-id i) id (mtcs s-next i) (+ i 1)
                     (mtcs nsubj) (+ i 1))
               i))))

(mtc-entry mtcg-part-skip "part_skip" (i next)
  "the part after part I's subtree is NEXT"
  (declare (type u32 i next))
  (when (< i +mtc-subj+) (setf (mtcs s-next i) next))
  0)

(mtc-entry mtcg-item "item" (row node)
  "an item of the batch: candidate ROW against the node at part NODE -> its index; +MTC-UNSET+ when the
   batch is full (MTCG-FAILED)"
  (declare (type u32 row node))
  (let ((i (mtcs nitems)))
    (declare (type u32 i))
    (if (>= i +mtc-items+)
        (progn (setf (mtcs failed) +mtc-full-items+) +mtc-unset+)
        (progn (setf (mtcs i-row i) row (mtcs i-node i) node (mtcs nitems) (+ i 1))
               i))))

(mtc-entry mtcg-run "run" ()
  "every item of the batch, one item each, in any order -> how many do not fail"
  (let ((n (mtcs nitems)) (hits 0))
    (declare (type u32 n hits))
    (dotimes (i n)
      (mtck-item i))
    (dotimes (i n)
      (when (/= (mtcs r-code i) +mtc-fail+) (setq hits (+ hits 1))))
    hits))

(mtc-entry mtcg-hit "hit" (item)
  "the first item from ITEM on that did not fail, or the batch's item count"
  (declare (type u32 item))
  (let ((i item) (n (mtcs nitems)))
    (declare (type u32 i n))
    (loop while (and (< i n) (= (mtcs r-code i) +mtc-fail+)) do (setq i (+ i 1)))
    i))

(mtc-entry mtcg-code "code" (item)
  "ITEM's answer: +MTC-FAIL+, +MTC-MATCH+ or +MTC-ASK+"
  (declare (type u32 item))
  (mtcs r-code item))

(mtc-entry mtcg-bind "bind" (item v)
  "the part that variable V of ITEM's candidate binds, or +MTC-UNSET+"
  (declare (type u32 item v))
  (mtcs r-bind (+ (* item +mtc-maxv+) v)))

;; the evaluator runs ctil's C of the entries above from here on, when ctil was built from this file
#+ctil (%engine 'matchcore)
