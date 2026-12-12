;;;; sem.lisp - the Propeller 1 instructions: the semantics of each row of the Master Table.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The rows are generated (gen/enc.lisp from the Master Table, [P1MAN]
;;;; pp.254, 255); what each one does is written here, from its page in
;;;; [P1MAN] chapter 3 and the Master Table's Z and C columns. Each entry of
;;;; *PROP1-SEM* is a form that gives (values RESULT Z C), with DV (the D
;;;; register's long), SV (the S value), ZF and CF (the flags), D (the field)
;;;; and CPU in scope. DEFPROP1-OP (ops.lisp) writes Z and C when WZ and WC
;;;; are set, and RESULT into D when R is set. A row without an entry stops
;;;; the build.

(in-package :isa.prop1)

(defmacro zero-p (x) `(if (= ,x 0) 1 0))
(defmacro sgn (x) `(bit-at ,x 31))
(defmacro add-ovf (a b r) "the signed overflow of A + B = R"
  `(if (and (= (sgn ,a) (sgn ,b)) (/= (sgn ,r) (sgn ,a))) 1 0))
(defmacro sub-ovf (a b r) "the signed overflow of A - B = R"
  `(if (and (/= (sgn ,a) (sgn ,b)) (/= (sgn ,r) (sgn ,a))) 1 0))
(defmacro neg32 (x) `(wrap 32 (- 0 ,x)))
(defmacro abs32 (x) `(if (= (sgn ,x) 1) (neg32 ,x) ,x))
(defmacro signed (x) `(sext 32 ,x))

(defun parity32 (x)
  "1 when the long X has an odd number of 1 bits"
  (declare (type (unsigned-byte 32) x))
  (let ((v x))
    (declare (type (unsigned-byte 32) v))
    (setq v (logxor v (ash v -16)))
    (setq v (logxor v (ash v -8)))
    (setq v (logxor v (ash v -4)))
    (setq v (logxor v (ash v -2)))
    (setq v (logxor v (ash v -1)))
    (the (unsigned-byte 8) (logand v 1))))

(defun rev32 (x)
  "the 32 bits of X in the reverse order"
  (declare (type (unsigned-byte 32) x))
  (let ((r 0) (i 0))
    (declare (type (unsigned-byte 32) r) (type (unsigned-byte 8) i))
    (loop (when (= i 32) (return))
          (setq r (logior r (ash (logand (ash x (- i)) 1) (- 31 i))))
          (setq i (+ i 1)))
    r))

(defmacro shl32 (x n) "X shifted left by N (0..31), in 32 bits" `(ash (logand ,x (ash #xFFFFFFFF (- ,n))) ,n))
(defmacro jump-to (target)
  `(progn (branch-to (logand ,target #x1FF)) (setf (prop1-taken cpu) 1)))

;;; the hub ([P1MAN] p.24 to p.30, the HUBOP pages)
(defmacro hub-mem () `(prop1-hub-mem (prop1-hub cpu)))
(defmacro hub-rd (bytes a)
  "the BYTES-byte value at the hub address A (little-endian), zero-extended"
  (let ((g (gensym "A")))
    `(let ((,g ,a))
       ,(if (= bytes 1)
            `(aref (hub-mem) ,g)
            `(logior ,@(loop for k below bytes
                             collect `(ash (aref (hub-mem) (logand (+ ,g ,k) #xFFFF)) ,(* 8 k))))))))
(defmacro hub-wr (bytes a v)
  "the low BYTES bytes of V at A; the ROM ($8000-$FFFF) is not written"
  (let ((g (gensym "A")) (x (gensym "V")))
    `(let ((,g ,a) (,x ,v))
       (when (< ,g #x8000)
         ,@(loop for k below bytes collect `(setf (aref (hub-mem) (+ ,g ,k)) (ldb (byte 8 ,(* 8 k)) ,x)))))))

(defmacro first-free (mask)
  "the lowest bit of the 8-bit MASK that is 0, or 8"
  `(let ((m ,mask) (k 0))
     (loop (when (or (= k 8) (= (logand (ash m (- k)) 1) 0)) (return)) (setq k (+ k 1)))
     k))

;; the hub operations ([P1MAN] COGID, COGINIT, COGSTOP, LOCKNEW, LOCKRET,
;; LOCKSET, LOCKCLR, CLKSET pages; the Master Table's columns), OP the
;; operation number (S[2:0]): (values RESULT Z C)
(defmacro hubop-form (op)
  (ecase op
    ;; CLKSET: the clock mode; the PLL and the oscillator are a part of a machine
    (0 `(progn (setf (prop1-hub-clkmode (prop1-hub cpu)) (logand dv #xFF)) (values dv (zero-p dv) cf)))
    ;; COGID: "ID = 0", C = 0
    (1 `(values (prop1-cogid cpu) (zero-p (prop1-cogid cpu)) 0))
    ;; COGINIT: D[31:18] PAR, D[17:4] the code's long address, D[3] a new cog, D[2:0] the cog
    (2 `(let* ((hub (prop1-hub cpu))
               (id (if (logbitp 3 dv) (first-free (prop1-hub-running hub)) (logand dv 7))))
          (if (= id 8)
              (values 7 0 1)                ; no cog free: *our choice* of 7 (unverified)
              (progn
                (setf (prop1-hub-running hub) (logior (prop1-hub-running hub) (ash 1 id))
                      (aref (prop1-hub-boot-par hub) id) (ash (ldb (byte 14 18) dv) 2)
                      (aref (prop1-hub-boot-code hub) id) (ash (ldb (byte 14 4) dv) 2))
                (values id (zero-p id) 0)))))
    ;; COGSTOP: "Stopped ID = 0", C = no cog free (all eight run after it)
    (3 `(let* ((hub (prop1-hub cpu)) (id (logand dv 7)))
          (setf (prop1-hub-running hub) (logand (prop1-hub-running hub) (lognot (ash 1 id))))
          (when (= id (prop1-cogid cpu)) (raise :stopped))
          (values id (zero-p id) (if (= (prop1-hub-running hub) #xFF) 1 0))))
    ;; LOCKNEW: the lowest free lock, C = no lock free
    (4 `(let* ((hub (prop1-hub cpu)) (id (first-free (prop1-hub-lockused hub))))
          (if (= id 8)
              (values 7 0 1)                ; *our choice* of 7 (unverified)
              (progn (setf (prop1-hub-lockused hub) (logior (prop1-hub-lockused hub) (ash 1 id)))
                     (values id (zero-p id) 0)))))
    ;; LOCKRET: the lock D[2:0] free again
    (5 `(let* ((hub (prop1-hub cpu)) (id (logand dv 7)))
          (setf (prop1-hub-lockused hub) (logand (prop1-hub-lockused hub) (lognot (ash 1 id))))
          (values id (zero-p id) (if (= (prop1-hub-lockused hub) #xFF) 1 0))))
    ;; LOCKSET and LOCKCLR: C = the prior state of the lock
    ((6 7) `(let* ((hub (prop1-hub cpu)) (id (logand dv 7)) (prior (logand (ash (prop1-hub-locks hub) (- id)) 1)))
              (setf (prop1-hub-locks hub)
                    ,(if (= op 6)
                         `(logior (prop1-hub-locks hub) (ash 1 id))
                         `(logand (prop1-hub-locks hub) (lognot (ash 1 id)))))
              (values id (zero-p id) prior)))))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *prop1-sem*
    '((abs . (let ((r (abs32 sv))) (values r (zero-p r) (sgn sv))))
      (absneg . (let ((r (neg32 (abs32 sv)))) (values r (zero-p r) (sgn sv))))
      (add . (let* ((w (+ dv sv)) (r (wrap 32 w))) (values r (zero-p r) (bit-at w 32))))
      ;; note 3: "If S is negative, C = the inverse of unsigned borrow (for D-S)"
      (addabs . (let ((r (wrap 32 (+ dv (abs32 sv)))))
                  (values r (zero-p r) (if (= (sgn sv) 1) (if (< dv sv) 0 1) (bit-at (+ dv sv) 32)))))
      (adds . (let ((r (wrap 32 (+ dv sv)))) (values r (zero-p r) (add-ovf dv sv r))))
      (addsx . (let ((r (wrap 32 (+ dv sv cf))))
                 (values r (logand zf (zero-p r)) (if (and (= (sgn dv) (sgn sv)) (/= (sgn r) (sgn dv))) 1 0))))
      (addx . (let* ((w (+ dv sv cf)) (r (wrap 32 w))) (values r (logand zf (zero-p r)) (bit-at w 32))))
      (and . (let ((r (logand dv sv))) (values r (zero-p r) (parity32 r))))
      (andn . (let ((r (logand dv (wrap 32 (lognot sv))))) (values r (zero-p r) (parity32 r))))
      (clkset . (hubop-form 0))
      (cmps . (values (wrap 32 (- dv sv)) (if (= dv sv) 1 0) (if (< (signed dv) (signed sv)) 1 0)))
      (cmpsub . (if (>= dv sv) (values (wrap 32 (- dv sv)) (if (= dv sv) 1 0) 1) (values dv 0 0)))
      (cmpsx . (values (wrap 32 (- dv sv cf)) (logand zf (if (= dv (+ sv cf)) 1 0))
                       (if (< (signed dv) (+ (signed sv) cf)) 1 0)))
      (cogid . (hubop-form 1))
      (coginit . (hubop-form 2))
      (cogstop . (hubop-form 3))
      ;; DJNZ: D - 1, a jump to S when it is not 0
      (djnz . (let ((r (wrap 32 (- dv 1)))) (when (/= r 0) (jump-to sv)) (values r (zero-p r) (if (= dv 0) 1 0))))
      (hubop . (let ((op (logand sv 7)))
                 (cond ((= op 0) (hubop-form 0)) ((= op 1) (hubop-form 1)) ((= op 2) (hubop-form 2))
                       ((= op 3) (hubop-form 3)) ((= op 4) (hubop-form 4)) ((= op 5) (hubop-form 5))
                       ((= op 6) (hubop-form 6)) (t (hubop-form 7)))))
      ;; JMPRET: D[8:0] <- PC+1, a jump to S. Z: Result = 0 (the Master Table); C: set unless PC+1
      ;; is 0 (the JMPRET page, p.299: the Master Table gives "---")
      (jmpret . (let* ((ret (logand (+ (prop1-pc cpu) 1) #x1FF)) (r (logior (logand dv #xFFFFFE00) ret)))
                  (jump-to sv)
                  (values r (zero-p r) (if (= ret 0) 0 1))))
      (lockclr . (hubop-form 7))
      (locknew . (hubop-form 4))
      (lockret . (hubop-form 5))
      (lockset . (hubop-form 6))
      ;; MAX limits D to at most S, MIN to at least S; C = (D < S); Z = (S = 0)
      (max . (values (if (< dv sv) dv sv) (zero-p sv) (if (< dv sv) 1 0)))
      (maxs . (values (if (< (signed dv) (signed sv)) dv sv) (zero-p sv) (if (< (signed dv) (signed sv)) 1 0)))
      (min . (values (if (< dv sv) sv dv) (zero-p sv) (if (< dv sv) 1 0)))
      (mins . (values (if (< (signed dv) (signed sv)) sv dv) (zero-p sv) (if (< (signed dv) (signed sv)) 1 0)))
      (mov . (values sv (zero-p sv) (sgn sv)))
      (movd . (let ((r (logior (logand dv #xFFFC01FF) (ash (logand sv #x1FF) 9)))) (values r (zero-p r) cf)))
      (movi . (let ((r (logior (logand dv #x007FFFFF) (ash (logand sv #x1FF) 23)))) (values r (zero-p r) cf)))
      (movs . (let ((r (logior (logand dv #xFFFFFE00) (logand sv #x1FF)))) (values r (zero-p r) cf)))
      (muxc . (let ((r (logior (logand dv (wrap 32 (lognot sv))) (if (= cf 1) sv 0)))) (values r (zero-p r) (parity32 r))))
      (muxnc . (let ((r (logior (logand dv (wrap 32 (lognot sv))) (if (= cf 0) sv 0)))) (values r (zero-p r) (parity32 r))))
      (muxnz . (let ((r (logior (logand dv (wrap 32 (lognot sv))) (if (= zf 0) sv 0)))) (values r (zero-p r) (parity32 r))))
      (muxz . (let ((r (logior (logand dv (wrap 32 (lognot sv))) (if (= zf 1) sv 0)))) (values r (zero-p r) (parity32 r))))
      (neg . (let ((r (neg32 sv))) (values r (zero-p r) (sgn sv))))
      (negc . (let ((r (if (= cf 1) (neg32 sv) sv))) (values r (zero-p r) (sgn sv))))
      (negnc . (let ((r (if (= cf 1) sv (neg32 sv)))) (values r (zero-p r) (sgn sv))))
      (negnz . (let ((r (if (= zf 1) sv (neg32 sv)))) (values r (zero-p r) (sgn sv))))
      (negz . (let ((r (if (= zf 1) (neg32 sv) sv))) (values r (zero-p r) (sgn sv))))
      (nop . (values dv zf cf))
      (or . (let ((r (logior dv sv))) (values r (zero-p r) (parity32 r))))
      ;; the rotates and shifts by S[4:0]; RCL and RCR fill with C
      (rcl . (let* ((n (logand sv 31))
                    (r (logior (shl32 dv n) (if (= cf 1) (- (ash 1 n) 1) 0))))
               (values r (zero-p r) (sgn dv))))
      (rcr . (let* ((n (logand sv 31))
                    (r (logior (ash dv (- n)) (if (= cf 1) (logand #xFFFFFFFF (ash #xFFFFFFFF (- 32 n))) 0))))
               (values r (zero-p r) (logand dv 1))))
      (rdbyte . (let ((r (hub-rd 1 (logand sv #xFFFF)))) (values r (zero-p r) cf)))
      (rdlong . (let ((r (hub-rd 4 (logand sv #xFFFC)))) (values r (zero-p r) cf)))
      (rdword . (let ((r (hub-rd 2 (logand sv #xFFFE)))) (values r (zero-p r) cf)))
      ;; REV: "Reverse 32-S[4..0] bottom bits in D and 0-extend" ([P1DS] 6.4)
      (rev . (let ((r (ash (rev32 dv) (- (logand sv 31))))) (values r (zero-p r) (logand dv 1))))
      (rol . (let* ((n (logand sv 31)) (r (logior (shl32 dv n) (ash dv (- n 32))))) (values r (zero-p r) (sgn dv))))
      (ror . (let* ((n (logand sv 31)) (r (logior (ash dv (- n)) (shl32 dv (logand (- 32 n) 31)))))
               (values (if (= n 0) dv r) (zero-p (if (= n 0) dv r)) (logand dv 1))))
      (sar . (let* ((n (logand sv 31)) (r (wrap 32 (ash (signed dv) (- n))))) (values r (zero-p r) (logand dv 1))))
      (shl . (let ((r (shl32 dv (logand sv 31)))) (values r (zero-p r) (sgn dv))))
      (shr . (let ((r (ash dv (- (logand sv 31))))) (values r (zero-p r) (logand dv 1))))
      (sub . (let ((r (wrap 32 (- dv sv)))) (values r (zero-p r) (if (< dv sv) 1 0))))
      ;; note 4: "If S is negative, C = the inverse of unsigned carry (for D+S)"
      (subabs . (let ((r (wrap 32 (- dv (abs32 sv)))))
                  (values r (zero-p r) (if (= (sgn sv) 1) (- 1 (bit-at (+ dv sv) 32)) (if (< dv sv) 1 0)))))
      (subs . (let ((r (wrap 32 (- dv sv)))) (values r (zero-p r) (sub-ovf dv sv r))))
      (subsx . (let ((r (wrap 32 (- dv sv cf))))
                 (values r (logand zf (zero-p r)) (if (and (/= (sgn dv) (sgn sv)) (/= (sgn r) (sgn dv))) 1 0))))
      (subx . (let ((r (wrap 32 (- dv sv cf)))) (values r (logand zf (zero-p r)) (if (< dv (+ sv cf)) 1 0))))
      ;; SUMC, SUMNC, SUMZ, SUMNZ: D + S or D - S by the flag
      (sumc . (let ((r (wrap 32 (if (= cf 1) (- dv sv) (+ dv sv)))))
                (values r (zero-p r) (if (= cf 1) (sub-ovf dv sv r) (add-ovf dv sv r)))))
      (sumnc . (let ((r (wrap 32 (if (= cf 1) (+ dv sv) (- dv sv)))))
                 (values r (zero-p r) (if (= cf 1) (add-ovf dv sv r) (sub-ovf dv sv r)))))
      (sumnz . (let ((r (wrap 32 (if (= zf 1) (+ dv sv) (- dv sv)))))
                 (values r (zero-p r) (if (= zf 1) (add-ovf dv sv r) (sub-ovf dv sv r)))))
      (sumz . (let ((r (wrap 32 (if (= zf 1) (- dv sv) (+ dv sv)))))
                (values r (zero-p r) (if (= zf 1) (sub-ovf dv sv r) (add-ovf dv sv r)))))
      (tjnz . (progn (when (/= dv 0) (jump-to sv)) (values dv (zero-p dv) 0)))
      (tjz . (progn (when (= dv 0) (jump-to sv)) (values dv (zero-p dv) 0)))
      ;; WAITCNT: wait until CNT = D (the step adds the clocks), then D + S
      (waitcnt . (let* ((w (+ dv sv)) (r (wrap 32 w))) (values r (zero-p r) (bit-at w 32))))
      ;; WAITPEQ, WAITPNE: (INA & S) = D or /= D; else the cog waits (the step does not end)
      (waitpeq . (progn (unless (= (logand (prop1-ina cpu) sv) dv) (raise :wait)) (values dv zf cf)))
      (waitpne . (progn (when (= (logand (prop1-ina cpu) sv) dv) (raise :wait)) (values dv zf cf)))
      ;; WAITVID: the colours (D) and pixels (S) to the video generator, a part of a machine.
      ;; Z: Result = 0 (the Master Table); the WAITVID page says Z is set when they are equal
      (waitvid . (progn (setf (prop1-vcolors cpu) dv (prop1-vpixels cpu) sv) (values dv (zero-p dv) cf)))
      (wrbyte . (progn (hub-wr 1 (logand sv #xFFFF) dv) (values dv zf cf)))
      (wrlong . (progn (hub-wr 4 (logand sv #xFFFC) dv) (values dv zf cf)))
      (wrword . (progn (hub-wr 2 (logand sv #xFFFE) dv) (values dv zf cf)))
      (xor . (let ((r (logxor dv sv))) (values r (zero-p r) (parity32 r)))))))
