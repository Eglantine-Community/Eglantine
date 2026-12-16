;;;; provesums.lisp - sums the prover flattens through byte shifts and deposits (prove.lisp, *PROVE-BV-SLICES*).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The prover keeps where sums sit in each vector it blasts (its slices) and flattens a sum of such slices
;;;; into one sum of their summands, so that two spellings of one sum, in any order, blast to one circuit.
;;;; A slice now moves with its register through a shift by a constant (x86's PSRLDQ and PALIGNR shift by
;;;; the tile's immediate times 8, a count bound by a LET), a deposit (PALIGNR's DPB of the shifted pair)
;;;; and a read of fewer bits than it has. The x86-64 plan of a tree of lane adds over a register and
;;;; itself shifted down (PADDB ... PADDQ beside byte shifts) is then proved against the chain of the
;;;; lanes' sum at once, where SAT alone gave no answer within its budget (8 bytes: unknown after 225 s).
;;;; With a budget of 20000 conflicts, for each lane count and width:
;;;;  1. the tree of lane adds wrapped to the lanes' width (A64's ADDV), its plan's forms counted;
;;;;  2. the sum of 2w bits (SADDLV, UADDLV): each lane pair extended and added in a lane of 2w bits, then
;;;;     those lanes added as in 1;
;;;;  3. a plan that adds one lane twice is refuted, not proved.

(in-package :isel)

(defun ps-chain (w n &key signed (ww w) lanes (r '(:reg 1)))
  "the sum of lanes LANES (nil: 0 .. N-1) of R, W bits each, from the first up, wrapped to WW bits"
  (let* ((lanes (or lanes (loop for k below n collect k)))
         (leaf (lambda (k) (let ((l `(lane-le ,w ,r ,k))) (if signed `(sext ,w ,l) l))))
         (x (funcall leaf (first lanes))))
    (dolist (k (rest lanes)) (setq x `(+ ,x ,(funcall leaf k))))
    `(wrap ,ww ,x)))

(defun ps-tree (w n x)
  "the N lanes of W bits of X added as a tree: the lanes and those N/2 up, then N/4 up ..., lane 0"
  (loop for half = (floor n 2) then (floor half 2)
        while (>= half 1)
        do (setq x `(vmap ,w (lambda (a b) (wrap ,w (+ a b))) ,x (ash ,x ,(- (* w half))))))
  `(wrap ,w ,x))

(defun ps-long-tree (w n signed &optional (r '(:reg 1)))
  "the sum of N lanes of W bits of R at 2W bits: each lane pair extended and added, then those lanes"
  (let ((w2 (* 2 w)))
    (ps-tree w2 (floor n 2)
             `(vmap ,w2 (lambda (a) (wrap ,w2 ,(if signed
                                                     `(+ (sext ,w a) (sext ,w (ash a ,(- w))))
                                                     `(+ (wrap ,w a) (ash a ,(- w))))))
                    ,r))))

(defun ps-prove (name chain tree)
  "TREE covered on x86-64, its plan proved against CHAIN"
  (with-isel-host ((isel-host :x86))
    (let ((*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) 128)))
          (*prove-budget* 20000) (*print-pretty* nil))
      (multiple-value-bind (c p) (cover (simp tree) :v128 '((:reg 1)) (make-hash-table :test 'equal))
        (if (null c)
            (format t "~A: no cover~%" name)
            (let ((ssa (first (writes-ssa (list (cons '(:v128) p)) (lambda (x) (declare (ignore x)) :v128)))))
              (format t "~A: ~D forms, ~(~A~)~%" name (length ssa)
                      (car (prove-same chain (host-plan-expr p (isel-host :x86)) :reg-width 128)))))
        (finish-output)))))

;; 1. the sums at the lanes' width
(dolist (c '((8 8) (8 16) (16 4) (16 8) (32 4)))
  (destructuring-bind (w n) c
    (ps-prove (format nil "~D lanes of ~D bits at ~D bits" n w w) (ps-chain w n) (ps-tree w n '(:reg 1)))))

;; 2. the sums at twice the lanes' width
(dolist (c '((8 8 nil) (8 16 nil) (16 8 nil) (8 16 t) (16 8 t) (32 4 t)))
  (destructuring-bind (w n signed) c
    (ps-prove (format nil "~D ~:[unsigned~;signed~] lanes of ~D bits at ~D bits" n signed w (* 2 w))
              (ps-chain w n :signed signed :ww (* 2 w)) (ps-long-tree w n signed))))

;; 3. a sum that reads lane 1 twice and lane 7 never is no tree of the 8 lanes
(ps-prove "8 lanes of 8 bits against a sum with lane 1 twice"
          (ps-chain 8 8 :lanes '(0 1 2 3 4 5 6 1)) (ps-tree 8 8 '(:reg 1)))
