;;;; lanefold.lisp - the lanes of a register folded by MAX or MIN, as a tree of lane maps (tile.lisp, LANE-FOLD-TREE).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A64's UMAXV, UMINV, SMAXV and SMINV fold the lanes of Vn from lane 0 up (src/isa/a64/vint.lisp,
;;;; REDUCE-LOOP: a chain once its loop is unrolled). LANE-FOLD-TREE spells it as lane maps of the register
;;;; and itself shifted down: a tree (8 lanes in 3 maps) for up to 4 lanes or 64 bits of them, else (8
;;;; halfwords, 16 bytes) a lane at a time, the chain's own order. For each lane count and width A64 has, unsigned and signed, by MAX and by MIN:
;;;;  1. the spelling, its maps and shifts counted, proved equal to the chain (PROVE-SAME);
;;;;  2. SIMP's spellings of the chain's lanes ((wrap w (ash r -kw)), the top lane's shift alone) are read
;;;;     as lanes too, a fold that misses a lane or reads two registers has none;
;;;;  3. the x86-64 cover of the tree of 16 bytes and of 8 halfwords: PMAXUB/PMINSW beside shifts down.

(in-package :isel)

(defun lf-chain (op w n signed &optional (r '(:reg 1)))
  "the fold of lanes 0 .. N-1 of R, W bits each, by OP from lane 0 up, as A64's REDUCE-LOOP unrolled"
  (let* ((leaf (lambda (k) (let ((l `(lane-le ,w ,r ,k))) (if signed `(sext ,w ,l) l))))
         (x (funcall leaf 0)))
    (loop for k from 1 below n do (setq x `(,op ,x ,(funcall leaf k))))
    `(wrap ,w ,x)))

(defun lf-count (x head)
  "the distinct forms of X whose operator is HEAD (a map read twice, as a level of the tree is, counted once)"
  (let ((seen nil))
    (labels ((walk (y)
               (when (and (consp y) (not (eq (car y) 'quote)))
                 (when (and (eq (car y) head) (not (member y seen :test #'equal))) (push y seen))
                 (mapc #'walk (cdr y)))))
      (walk x)
      (length seen))))

;; 1. each fold, its spelling and the proof
(let ((*print-pretty* nil))
  (dolist (c '((max 8 8 nil) (max 16 4 nil) (max 32 2 nil) (max 8 16 nil) (max 16 8 nil) (max 32 4 nil)
               (min 8 8 t) (min 16 8 t) (min 32 4 t) (min 8 16 t) (max 8 16 t) (min 16 8 nil)))
    (destructuring-bind (op w n signed) c
      (let* ((chain (lf-chain op w n signed)) (tree (lane-fold-tree chain)))
        (format t "~(~A~) of ~D ~:[unsigned~;signed~] lanes of ~D bits: ~D maps, ~D shifts; ~(~A~)~%" op n signed w
                (lf-count tree 'vmap) (lf-count tree 'ash)
                (car (prove-same chain tree :reg-width 128)))))))

;; 2. SIMP's spelling of the lanes, and what is no fold
(let ((*print-pretty* nil) (r '(:reg 1)) (*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) 128))))
  (let* ((simped (simp (lf-chain 'max 8 16 nil)))
         (f (if (eq (car simped) 'wrap) (third simped) simped)))
    (format t "the chain of 16 bytes as SIMP writes it: lane 0 ~S, lane 1 ~S, lane 15 ~S; a fold: ~:[no~;yes~]~%"
            (let ((l f)) (loop while (eq (car l) 'max) do (setq l (second l))) l)
            (let ((l f)) (loop while (eq (car (second l)) 'max) do (setq l (second l))) (third l))
            (third f) (lane-fold-tree simped)))
  (format t "a lane missing: ~S~%" (lane-fold-tree `(wrap 8 (max (max (lane-le 8 ,r 0) (lane-le 8 ,r 1)) (lane-le 8 ,r 3)))))
  (format t "two registers: ~S~%" (lane-fold-tree `(wrap 8 (max (lane-le 8 ,r 0) (lane-le 8 (:reg 2) 1)))))
  (format t "three lanes: ~S~%" (lane-fold-tree `(wrap 8 (max (max (lane-le 8 ,r 0) (lane-le 8 ,r 1)) (lane-le 8 ,r 2)))))
  (format t "signed lanes with no wrap: ~S~%"
          (lane-fold-tree `(max (sext 8 (lane-le 8 ,r 0)) (sext 8 (lane-le 8 ,r 1))))))

;; 3. the x86-64 cover of two of them
(defun lf-cover (name e)
  (with-isel-host ((isel-host :x86))
    (let ((*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) 128)))
          (*print-pretty* nil) (*print-right-margin* 200))
      (multiple-value-bind (c p) (cover (simp e) :v128 '((:reg 1)) (make-hash-table :test 'equal))
        (if (null c)
            (format t "~A: no cover~%" name)
            (let ((ssa (first (writes-ssa (list (cons '(:v128) p)) (lambda (x) (declare (ignore x)) :v128)))))
              (format t "~A: ~D forms~%" name (length ssa))
              (dolist (o ssa) (format t "  ~S~%" (subseq o 0 2)))))))))
(lf-cover "umaxv of 16 bytes" (lane-fold-tree (lf-chain 'max 8 16 nil)))
(lf-cover "sminv of 8 halfwords" (lane-fold-tree (lf-chain 'min 16 8 t)))
