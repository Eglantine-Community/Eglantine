;;;; lreg.lisp - xcc's lowering: the objects in registers (lower.c)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; lower.c's "objects in registers". A scalar parameter or local object whose address is not taken can live
;;;; in a register for as long as it is live. Each node of a function gets a position in the order of the
;;;; text. An object is live from its declaration to its last use; a use inside a loop that the declaration is
;;;; outside of keeps it live to the end of that loop. The positions follow the order in which gen works an
;;;; expression out, so that a read after a call in the code is after it here too. A use counts 8 times more
;;;; for each loop around it. A call inside the live range costs a store and a load, with the same weight,
;;;; since the callee has the same registers and the caller keeps what is live. The objects with the largest
;;;; gain get registers first; two objects share a register when their live ranges do not meet. An object
;;;; with no gain, or with no register left, stays in the frame.
;;;;
;;;; Each register's live ranges are a segment of one pool (RI), moved to the pool's end when it grows, as
;;;; lower.c's realloc; the candidates are ranked by a heap sort (lower.c's qsort: the order is total, so any
;;;; sort gives it).

(in-package :xcc)

(defconstant +pre-cap+ (+ +calls-cap+ 1))

(defstore an *an*
  ;; lower.c's AN: the candidates of the function, each call's position and weight, the labels seen so far
  (n) (sym +syms-cap+) (ncall) (cpos +calls-cap+) (cw +calls-cap+ (unsigned-byte 64)) (counter)
  (nlab) (lname +gotos-cap+) (lpos +gotos-cap+)
  ;; the calls' costs, summed up to each; the candidates' ranks
  (pre +pre-cap+ (unsigned-byte 64)) (rgain +syms-cap+ (unsigned-byte 64)) (rat +syms-cap+)
  ;; RI: each object register's live ranges, disjoint, in the order of their starts
  (ritop) (ri-start +nobj+) (ri-n +nobj+) (ri-cap +nobj+)
  (ri-lo +ri-cap+) (ri-hi +ri-cap+) (ri-k +ri-cap+)
  ;; keep's live objects, in the order of regsym
  (klive +nobj+))
(defaccess an *an*)

(defun candidate (s)
  (declare (type (unsigned-byte 32) s))
  (let* ((t1 (ct-unqual (sy ty s))) (k (ct kind t1)))
    (declare (type (unsigned-byte 32) t1 k))
    (and (or (= (sy kind s) +cs-local+) (= (sy kind s) +cs-param+)) (= (sy addr-taken s) 0)
         (/= k +ct-array+) (/= k +ct-func+) (>= (tw t1) 0)
         (= (logand (ct qual (sy ty s)) +cq-volatile+) 0))))

(defun an-add (s pos)
  (declare (type (unsigned-byte 32) s pos))
  (if (>= (an n) +syms-cap+)
      (lw-full)
      (setf (an sym (an n)) s (an n) (+ (an n) 1)
            (lw sdecl s) pos (lw shi s) pos (lw sweight s) 0
            (lw symreg s) 1)))           ; a candidate, until the choice

(defun weight (depth)
  (declare (type (unsigned-byte 32) depth))
  (ash 1 (* 3 (min depth 6))))

(defun an-walk (n depth)
  (declare (type (unsigned-byte 32) n depth))
  (when (= n 0) (return-from an-walk 0))
  (let ((pos (+ (an counter) 1)) (k (ca kind n)))
    (declare (type (unsigned-byte 32) pos k))
    (setf (an counter) pos (lw npos n) pos)
    (cond
      ((or (= k +ca-num+) (= k +ca-fnum+) (= k +ca-charlit+) (= k +ca-str+) (= k +ca-sizeof-t+)
           (= k +ca-break+) (= k +ca-continue+) (= k +ca-empty+) (= k +ca-typedef+))
       0)
      ((= k +ca-label+)
       (if (>= (an nlab) +gotos-cap+)
           (lw-full)
           (setf (an lname (an nlab)) (ca iv n) (an lpos (an nlab)) pos (an nlab) (+ (an nlab) 1)))
       (an-walk (ca a n) depth))
      ((= k +ca-goto+)
       ;; a goto back to a label is a loop: what is used after the label and declared before it is live to
       ;; the goto
       (dotimes (i (an nlab))
         (when (= (an lname i) (ca iv n))
           (dotimes (st (an n))
             (let ((s (an sym st)))
               (declare (type (unsigned-byte 32) s))
               (when (and (>= (lw shi s) (an lpos i)) (< (lw sdecl s) (an lpos i)))
                 (setf (lw shi s) pos)))))))
      ((= k +ca-id+)
       (let ((s (ca iv n)))
         (declare (type (unsigned-byte 32) s))
         (when (/= (lw symreg s) 0)
           (setf (lw shi s) pos (lw sweight s) (+ (lw sweight s) (weight depth))))))
      ((or (= k +ca-decl+) (= k +ca-gdecl+))
       (let ((s (ca iv n)) (a (ca a n)))
         (declare (type (unsigned-byte 32) s a))
         (when (and (candidate s) (not (and (/= a 0) (or (= (ca kind a) +ca-init+) (= (ca kind a) +ca-str+)))))
           (an-add s pos))
         (an-walk a depth)
         (when (and (/= (lw symreg s) 0) (/= a 0))
           (setf (lw sweight s) (+ (lw sweight s) (weight depth))))))
      ((or (= k +ca-block+) (= k +ca-init+))
       (dotimes (i (ca b n)) (an-walk (ca lst (+ (ca a n) i)) depth)))
      ((= k +ca-call+)
       ;; in the order call works them out: the arguments, then the callee
       (dotimes (i (ca c n)) (an-walk (ca lst (+ (ca b n) i)) depth))
       (an-walk (ca a n) depth)
       ;; the call itself comes after its arguments
       (setf (an counter) (+ (an counter) 1) (lw npos n) (an counter))
       (if (>= (an ncall) +calls-cap+)
           (lw-full)
           (setf (an cpos (an ncall)) (lw npos n) (an cw (an ncall)) (weight depth) (an ncall) (+ (an ncall) 1))))
      ((or (= k +ca-while+) (= k +ca-do+) (= k +ca-for+))
       (let ((st 0))
         (declare (type (unsigned-byte 32) st))
         (if (= k +ca-for+)
             (progn (an-walk (ca a n) depth)
                    (setf (an counter) (+ (an counter) 1))
                    (setq st (an counter))
                    (an-walk (ca b n) (+ depth 1))
                    (an-walk (ca c n) (+ depth 1))
                    (an-walk (ca d n) (+ depth 1)))
             (progn (setq st pos)
                    (an-walk (ca a n) (+ depth 1))
                    (an-walk (ca b n) (+ depth 1))))
         ;; what is used in the loop and declared before it is live to the loop's end: the next turn reads it
         (dotimes (i (an n))
           (let ((s (an sym i)))
             (declare (type (unsigned-byte 32) s))
             (when (and (>= (lw shi s) st) (< (lw sdecl s) st))
               (setf (lw shi s) (an counter)))))))
      ((or (= k +ca-cond+) (= k +ca-if+))
       (an-walk (ca a n) depth) (an-walk (ca b n) depth) (an-walk (ca c n) depth))
      ((= k +ca-index+)
       ;; as addr does: the pointer first, also in i[p]
       (if (not (isptr (ca ty (ca a n))))
           (progn (an-walk (ca b n) depth) (an-walk (ca a n) depth))
           (progn (an-walk (ca a n) depth) (an-walk (ca b n) depth))))
      ((or (= k +ca-bin+) (= k +ca-land+) (= k +ca-lor+) (= k +ca-assign+) (= k +ca-comma+) (= k +ca-switch+))
       (an-walk (ca a n) depth) (an-walk (ca b n) depth))
      (t (an-walk (ca a n) depth))))
  0)

(defun above-calls (x)
  "the first of the calls' positions that is above X"
  (declare (type (unsigned-byte 32) x))
  (let ((lo 0) (hi (an ncall)))
    (declare (type (unsigned-byte 32) lo hi))
    (loop while (< lo hi)
          do (let ((mid (+ lo (floor (- hi lo) 2))))
               (declare (type (unsigned-byte 32) mid))
               (if (<= (an cpos mid) x) (setq lo (+ mid 1)) (setq hi mid))))
    lo))

(defun above-ri (r x)
  "the first of register R's ranges whose start is above X"
  (declare (type (unsigned-byte 32) r x))
  (let ((lo 0) (hi (an ri-n r)) (b (an ri-start r)))
    (declare (type (unsigned-byte 32) lo hi b))
    (loop while (< lo hi)
          do (let ((mid (+ lo (floor (- hi lo) 2))))
               (declare (type (unsigned-byte 32) mid))
               (if (<= (an ri-lo (+ b mid)) x) (setq lo (+ mid 1)) (setq hi mid))))
    lo))

(defun rank-after (i j)
  "is rank I after rank J: the largest gain first, equal gains in the order of declaration"
  (declare (type (unsigned-byte 32) i j))
  (or (< (an rgain i) (an rgain j)) (and (= (an rgain i) (an rgain j)) (> (an rat i) (an rat j)))))

(defun rank-swap (i j)
  (declare (type (unsigned-byte 32) i j))
  (rotatef (an rgain i) (an rgain j))
  (rotatef (an rat i) (an rat j)))

(defun rank-sift (root n)
  (declare (type (unsigned-byte 32) root n))
  (loop
    (let ((child (+ (* 2 root) 1)))
      (declare (type (unsigned-byte 32) child))
      (when (>= child n) (return))
      (when (and (< (+ child 1) n) (rank-after (+ child 1) child)) (setq child (+ child 1)))
      (unless (rank-after child root) (return))
      (rank-swap root child)
      (setq root child)))
  0)

(defun rank-sort (n)
  (declare (type (unsigned-byte 32) n))
  (when (> n 1)
    (loop for start from (- (floor n 2) 1) downto 0 do (rank-sift start n))
    (loop for end from (- n 1) downto 1 do (rank-swap 0 end) (rank-sift 0 end)))
  0)

(defun ri-insert (r k lo hi e)
  "the range LO..HI of regsym's entry E into register R's ranges, at K"
  (declare (type (unsigned-byte 32) r k lo hi e))
  (let ((n (an ri-n r)))
    (declare (type (unsigned-byte 32) n))
    (when (= n (an ri-cap r))
      (let ((cap (max 4 (* 2 n))) (at (an ritop)) (old (an ri-start r)))
        (declare (type (unsigned-byte 32) cap at old))
        (when (> (+ at cap) +ri-cap+) (lw-full) (return-from ri-insert 0))
        (dotimes (i n)
          (setf (an ri-lo (+ at i)) (an ri-lo (+ old i)) (an ri-hi (+ at i)) (an ri-hi (+ old i))
                (an ri-k (+ at i)) (an ri-k (+ old i))))
        (setf (an ri-start r) at (an ri-cap r) cap (an ritop) (+ at cap))))
    (let ((b (an ri-start r)))
      (declare (type (unsigned-byte 32) b))
      (loop for i from n above k
            do (setf (an ri-lo (+ b i)) (an ri-lo (+ b i -1)) (an ri-hi (+ b i)) (an ri-hi (+ b i -1))
                     (an ri-k (+ b i)) (an ri-k (+ b i -1))))
      (setf (an ri-lo (+ b k)) lo (an ri-hi (+ b k)) hi (an ri-k (+ b k)) e (an ri-n r) (+ n 1))))
  0)

(defun analyse (fn)
  "the registers of the function FN's objects"
  (declare (type (unsigned-byte 32) fn))
  (setf (an n) 0 (an ncall) 0 (an counter) 0 (an nlab) 0)
  (dotimes (i (ca d fn))
    (let ((ps (ca lst (+ (ca c fn) i))))
      (declare (type (unsigned-byte 32) ps))
      (when (candidate ps) (an-add ps 0))))
  (an-walk (ca a fn) 0)
  (when (>= (+ (lw fi) 2) (+ +funcs-cap+ 2)) (lw-full) (return-from analyse 0))
  (setf (lw fregs (lw fi)) (lw nregsym))
  ;; the gain: the uses, less a store and a load at each call it is live at; the calls' positions rise, so
  ;; the ones in a range are a difference of sums
  (setf (an pre 0) 0)
  (dotimes (j (an ncall)) (setf (an pre (+ j 1)) (+ (an pre j) (* 2 (an cw j)))))
  (dotimes (i (an n))
    (let* ((s (an sym i))
           (cost (- (an pre (above-calls (lw shi s))) (an pre (above-calls (lw sdecl s))))))
      (declare (type (unsigned-byte 32) s) (type (unsigned-byte 64) cost))
      (setf (lw symreg s) 0
            (lw sweight s) (if (> (lw sweight s) cost) (- (lw sweight s) cost) 0)
            (an rgain i) (lw sweight s) (an rat i) i)))
  (rank-sort (an n))
  (setf (an ritop) 0)
  (dotimes (r +nobj+) (setf (an ri-n r) 0 (an ri-cap r) 0 (an ri-start r) 0))
  ;; each in turn the lowest register none of whose ranges meets its own
  (dotimes (i (an n))
    (let ((s (an sym (an rat i))) (k 0) (r 0) (found 0))
      (declare (type (unsigned-byte 32) s k r found))
      (when (/= (lw sweight s) 0)
        (loop while (and (= found 0) (< r +nobj+))
              do (setq k (above-ri r (lw shi s)))
                 (if (or (= k 0) (< (an ri-hi (+ (an ri-start r) k -1)) (lw sdecl s)))
                     (setq found 1)
                     (setq r (+ r 1))))
        (when (= found 1)
          (when (>= (lw nregsym) +syms-cap+) (lw-full) (return-from analyse 0))
          (ri-insert r k (lw sdecl s) (lw shi s) (lw nregsym))
          (setf (lw symreg s) (+ r +r-obj+)
                (lw regsym (lw nregsym)) s (lw nregsym) (+ (lw nregsym) 1))))))
  ;; the entries by register, for keep
  (let ((kb (* (lw fi) (+ +nobj+ 1))))
    (declare (type (unsigned-byte 32) kb))
    (dotimes (r (+ +nobj+ 1))
      (setf (lw kfirst (+ kb r)) (lw nkept))
      (when (< r +nobj+)
        (when (> (+ (lw nkept) (an ri-n r)) +syms-cap+) (lw-full) (return-from analyse 0))
        (dotimes (i (an ri-n r))
          (setf (lw kept (+ (lw nkept) i)) (an ri-k (+ (an ri-start r) i))))
        (setf (lw nkept) (+ (lw nkept) (an ri-n r))))))
  (setf (lw fi) (+ (lw fi) 1) (lw fregs (lw fi)) (lw nregsym))
  0)

(defun keep-one (s op)
  "the function's object S, in its register, to its frame slot (op st) or back (ld): its own, where a body of
   the function in place has bound S again (inl-own)"
  (declare (type (unsigned-byte 32) s op))
  (inl-own s)
  (let ((now (lw symoff s)) (at 0))
    (declare (type (unsigned-byte 32) now) (type (signed-byte 64) at))
    (setf (lw symoff s) *own-off*)
    (setq at (local-off s))
    (setf (lw symoff s) now)
    (lmem op (tw (sy ty s)) *own-reg* +r-sp+ at)))

(defun keep (n op)
  "the objects in registers that are live at the call N: kept in their frame slots while the callee runs"
  (declare (type (unsigned-byte 32) n op))
  ;; a call in a body in place is where the caller's call is
  (let ((p (if (> (lw ninl) 0) (lw inl-pos 0) (lw npos n))) (fi (lw fi)) (nlive 0))
    (declare (type (unsigned-byte 32) p fi nlive))
    (when (<= (- (lw fregs (+ fi 1)) (lw fregs fi)) +nobj+)
      (loop for k from (lw fregs fi) below (lw fregs (+ fi 1))
            do (let ((s (lw regsym k)))
                 (declare (type (unsigned-byte 32) s))
                 (when (and (< (lw sdecl s) p) (<= p (lw shi s)))
                   (keep-one s op))))
      (return-from keep 0))
    ;; more objects than registers: in each register's ranges, the last that starts before p is the one that
    ;; can hold it (they are disjoint); then in the order of regsym, as above
    (let ((kb (* fi (+ +nobj+ 1))))
      (declare (type (unsigned-byte 32) kb))
      (dotimes (r +nobj+)
        (let ((lo (lw kfirst (+ kb r))) (hi (lw kfirst (+ kb r 1))) (first (lw kfirst (+ kb r))))
          (declare (type (unsigned-byte 32) lo hi first))
          (loop while (< lo hi)
                do (let ((mid (+ lo (floor (- hi lo) 2))))
                     (declare (type (unsigned-byte 32) mid))
                     (if (< (lw sdecl (lw regsym (lw kept mid))) p) (setq lo (+ mid 1)) (setq hi mid))))
          (when (and (> lo first) (<= p (lw shi (lw regsym (lw kept (- lo 1))))))
            (let ((v (lw kept (- lo 1))) (i nlive))
              (declare (type (unsigned-byte 32) v i))
              (loop while (and (> i 0) (> (an klive (- i 1)) v))
                    do (setf (an klive i) (an klive (- i 1))) (setq i (- i 1)))
              (setf (an klive i) v)
              (setq nlive (+ nlive 1)))))))
    (dotimes (i nlive) (keep-one (lw regsym (an klive i)) op)))
  0)
