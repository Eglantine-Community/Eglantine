;;;; permute.lisp - the byte gathers of src/isel/permute.lisp, read from the semantics of two hosts.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; For x86-64 and A64, from their tiles alone: the gather forms (no form is named), and each form's lane
;;;; tables checked against the old way, the control put in the whole body and the result byte read off it
;;;; (lanes 0, 7 and 15, every control byte). Then the control of two goals: a 128-bit byte swap, and a
;;;; quadword shifted down 3 bytes (its top bytes 0).

(in-package :isel)

(defun perm-test-fresh (body)
  "BODY with the parameters of its lane lambda renamed, so that a parameter of the tile that has the same
   name (A64's TBL reads S1 as its lane S1) is put in only where it is the tile's"
  (let ((p (vmap-parts body)))
    (if p
        (let ((new (loop for q in (second p) for i from 0 collect (intern (format nil "%LANE~D" i) :isel))))
          `(vmap ,(first p) (lambda ,new ,(sublis (mapcar #'cons (second p) new) (third p))) ,@(fourth p)))
        body)))

(defun perm-test-whole-code (gf k v)
  "the code of gather form GF's result byte K with control byte V in lane K, read off its whole body"
  (let* ((tl (first gf))
         (body (dag-subst (ash v (* 8 k)) (third gf) (perm-test-fresh (getf tl :body))))
         (b (catch 'not-lanes
              (let ((*lane-field-memo* (make-hash-table :test 'eq)))
                (simp (perm-body-byte body k (list (second gf))))))))
    (perm-data-code b (second gf))))

(defun perm-test-host (name tiles keep)
  "print the gather forms of TILES whose name has KEEP (the forms of a build CPU differ), their check and
   their controls"
  (let ((gfs (remove-if-not (lambda (g) (search keep (string (getf (first g) :op)) :test (function char-equal))) (perm-gather-forms tiles)))
        (swap (loop for k below 16 collect (- 15 k)))
        (shift (perm-goal '(ash (wrap 128 q) -24))))
    (format t "~A: gather forms~{ ~(~A~)~}~%" name (mapcar (lambda (g) (getf (first g) :op)) gfs))
    (dolist (gf gfs)
      (format t "  ~(~A~): data ~(~A~), control ~(~A~); lanes 0, 7, 15 against the whole body: ~D of 768 differ~%"
              (getf (first gf) :op) (second gf) (third gf)
              (loop for k in '(0 7 15)
                    sum (loop for v below 256
                              count (/= (perm-test-whole-code gf k v) (svref (fourth gf) (+ (* 256 k) v))))))
      (format t "    byte swap: #x~32,'0X~%    shifted down 3 bytes ~S: #x~32,'0X~%"
              (perm-control gf swap) shift (perm-control gf shift)))))

(perm-test-host "x86-64" (x86-tiles) "SHUFB")
(perm-test-host "A64" (a64-neon-tiles) "TBL")
