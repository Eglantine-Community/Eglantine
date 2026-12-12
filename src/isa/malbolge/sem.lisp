;;;; sem.lisp - Malbolge's eight operations, for each model: j, i, *, p, <, /, v and o.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The word of the decoder is the code (value at C + class of C) mod 94
;;;; (exec.lisp fetches it; [MBSPEC] "Commands", [ESO-MB], [UNSHK]
;;;; instruction). The codes come from the decode table (table.lisp): j 40,
;;;; i 4, * 39, p 62, < 5, / 23, v 81, o 68. Every other code is a
;;;; no-operation: the executor's :illegal (exec.lisp) runs o.
;;;;
;;;; The operations, as [MBREF] does them (its exec):
;;;;
;;;;   j    D = [D]
;;;;   i    C = [D]
;;;;   *    A = [D] = rotate_right([D])
;;;;   p    A = [D] = crazy(A, [D])
;;;;   <    out A                   (the code 5: [MBREF]'s and [UNSHK]'s
;;;;   /    A = in                   direction; [MBSPEC]'s prose has the two
;;;;                                 reversed, [ESO-MB] says so)
;;;;   v    stop
;;;;   o    nothing
;;;;
;;;; then, for every operation but v ([MBREF]: "mem[c] = xlat2[mem[c] -
;;;; 33]; c++; d++"): the value at C (C as the operation left it: after i,
;;;; the new C, [ESO-MB] "assigning 100 enciphers address 100 and makes the
;;;; next fetch occur at 101") becomes the encryption table's entry for it,
;;;; and C and D each go up by 1, modulo 3^10 on classic. A value at C that
;;;; is not 33 .. 126 has no entry: [MBREF] reads outside its table
;;;; (undefined in C) and [UNSHK] crashes; xspe raises +exc-crypt+ with C
;;;; (*our choice*).
;;;;
;;;; I/O. classic ([MBREF]): out writes A mod 256 ("putc(a)"); in gives the
;;;; byte, or 59048 at the end of the input ([MBSPEC] "2222222222t (59048
;;;; dec.) is EOF"). unshack ([ESO-MU] "I/O", [UNSHK]): a value whose first
;;;; trit is 0 is a Unicode character; ...22 is the end of the file, ...21 the
;;;; end of a line. out of ...22 ends the output, of ...21 writes a newline
;;;; (10); out of any other value whose first trit is 1 or 2, or of a number
;;;; above #x10FFFF, is +exc-io+ ([UNSHK]: "Unimplemented output
;;;; character"). A character after the end of the output is +exc-io+ too
;;;; ([UNSHK] writes to a closed handle, an error), and a second end does
;;;; nothing (GHC's hClose of a closed handle *(unverified)*). in gives
;;;; ...22 at the end of the input, ...21 for a newline, else the code.
;;;;
;;;; unshack. j makes the rotation width grow ([ESO-MU], "Rotation width"):
;;;; when the width of the new D is above half the rotation width, the width
;;;; becomes twice D's width. That is the least growth that the rules allow,
;;;; *our choice*: [UNSHK] chooses a random policy. Only j changes it, as in
;;;; [UNSHK] ("It is unspecified whether the auto-increment of the D register
;;;; can register a width change"). A width past 39 trits, an increment past
;;;; 40 trits, or an address past the cells (state.lisp) is +exc-limit+.
;;;;
;;;; Precise state: every body computes what it writes, checks, and then
;;;; writes (docs/norm.md, topic 3).

(in-package :isa.malbolge)

;; the end of every operation but v: checks, then EFFECTS, the encryption of the value at CN, D = DN + 1
;; and C = CN + 1. WROTE (addr value): the operation writes VALUE at ADDR first, which the encryption then
;; reads if ADDR is CN ([MBREF] reads mem[c] after the write). CHECKS: ((test kind addr) ...) before ours
(defmacro post (cn dn &key wrote checks effects)
  (let ((c (gensym "CN")) (d (gensym "DN")) (x (gensym "X")) (nc (gensym "NC")) (nd (gensym "ND")))
    `(let* ((,c ,cn) (,d ,dn)
            (,x ,(if wrote
                     `(if (= ,c ,(first wrote)) ,(second wrote) (cell ,c))
                     `(cell ,c)))
            (,nc (mb-succ (model-value :trits) ,c))
            (,nd (mb-succ (model-value :trits) ,d)))
       (declare (type (unsigned-byte 64) ,c ,d ,x ,nc ,nd))
       (cond
         ,@(mapcar (lambda (k) `(,(first k) (raise ,(second k) :address ,(third k)))) checks)
         ((not (index-ok ,c)) (raise :limit :address ,c))
         ((not (and (>= ,x 33) (<= ,x 126))) (raise :crypt :address ,c))
         ((not (model-case (:classic t) (:unshack (mb-succ-ok (model-value :trits) ,c))))
          (raise :limit :address ,c))
         ((not (model-case (:classic t) (:unshack (mb-succ-ok (model-value :trits) ,d))))
          (raise :limit :address ,d))
         (t ,@effects
            (set-cell ,c (aref *malbolge-encrypt* (- ,x 33)))
            (set-reg d ,nd)
            (branch-to ,nc))))))

;; the rotation width of the model in scope
(defmacro rot-width ()
  `(model-case (:classic (model-value :trits)) (:unshack (malbolge-rot cpu))))

;; the word of N trits all 2 (...222, the end of the file) and that less 1 (...2221, the end of a line)
(defmacro all-twos () `(- (mb-pow3 (model-value :trits)) 1))

(defmacro mb-op (op)
  (ecase op
    (:j `(let* ((dv (reg d)) (nd (cell dv)) (w (mb-width (model-value :trits) nd)) (r (malbolge-rot cpu))
                (nr (if (> (* 2 w) r) (* 2 w) r)))
           (declare (type (unsigned-byte 64) dv nd) (type (unsigned-byte 16) nr) (ignorable w r nr))
           (post (insn-pc) nd
                 :checks (((not (index-ok dv)) :limit dv)
                          ((model-case (:classic nil) (:unshack (> nr (- (model-value :trits) 1)))) :limit nd))
                 :effects ((model-case (:unshack (setf (malbolge-rot cpu) nr)))))))
    (:i `(let* ((dv (reg d)) (nc (cell dv)))
           (declare (type (unsigned-byte 64) dv nc))
           (post nc dv :checks (((not (index-ok dv)) :limit dv)))))
    ((:rot :crz)
     `(let* ((dv (reg d))
             (v ,(if (eq op :rot)
                     `(mb-rotate (model-value :trits) (rot-width) (cell dv))
                     `(mb-crazy (model-value :trits) (reg a) (cell dv)))))
        (declare (type (unsigned-byte 64) dv v))
        (post (insn-pc) dv :wrote (dv v)
              :checks (((not (index-ok dv)) :limit dv))
              :effects ((set-cell dv v) (set-reg a v)))))
    (:out `(model-case
             (:classic (post (insn-pc) (reg d) :effects ((malbolge-out cpu (ldb (byte 8 0) (reg a))))))
             (:unshack
              (let* ((av (reg a)) (end (= av (all-twos))) (nl (= av (- (all-twos) 1)))
                     (ch (and (= (mb-top (model-value :trits) av) 0) (<= av #x10FFFF))))
                (post (insn-pc) (reg d)
                      :checks (((not (or end nl ch)) :io av)
                               ((and (not end) (= (malbolge-closed cpu) 1)) :io av))
                      :effects ((cond (end (setf (malbolge-closed cpu) 1) (malbolge-end cpu))
                                      (nl (malbolge-out cpu 10))
                                      (t (malbolge-out cpu (ldb (byte 21 0) av))))))))))
    (:in `(post (insn-pc) (reg d)
                :effects ((let ((x (malbolge-in cpu)))
                            (declare (type (signed-byte 32) x))
                            (set-reg a (model-case
                                         (:classic (if (< x 0) (all-twos) (ldb (byte 8 0) x)))
                                         (:unshack (cond ((< x 0) (all-twos))
                                                         ((= x 10) (- (all-twos) 1))
                                                         (t (ldb (byte 21 0) x))))))))))
    (:halt `(raise :halt :address (insn-pc)))
    (:nop `(post (insn-pc) (reg d)))))

;; the eight operations, once for each model of the build
(defmacro defmalbolge ()
  `(progn
     ,@(loop for m in (malbolge-models)
             append (loop for (letter . op) in *malbolge-ops*
                          collect `(definsn ,(malbolge-model-isa m) ,(intern (format nil "OP-~A" op))
                                     ,(format nil "~8,'0B" (malbolge-op-code op))
                                     (:asm ,(string letter))
                                     (:doc ,(format nil "Malbolge ~A (~(~A~))" letter op))
                                     (mb-op ,op))))))

(defmalbolge)
