;;;; frame.lisp - an x86-64 guest function's frame, from its CFI and its forms' semantics: leaf, private, cold.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The facts a recompiler of the x86-64 guest takes from a module ahead of time (docs/rec.md, "Frames from
;;;; .eh_frame"). Its input is one function as src/lib/cfi.lisp read it (CFI-FDE, CFI-ROWS: its range, the
;;;; CFA rule of each row, the registers it saves); its code is decoded with guest.lisp's X86-DECODE-AT. Its
;;;; output (X86-FRAME-SCAN) says:
;;;;
;;;;   leaf      no instruction transfers control out of the function but its returns: no call (a form that
;;;;             writes RIP and stores to memory), no jump outside its range, no indirect jump
;;;;   private   no address in the frame leaves the function: a stack or frame register (RSP; the CFA's
;;;;             register where it is another) is read as a value only by a form that writes nothing but
;;;;             those registers; every memory access through them has a known offset from the CFA
;;;;   slots     each access below the return address (CFA - 8) is to the frame (the rows' frame, or the
;;;;             SysV red zone [X86PSABI]); at or above the CFA, the caller's memory
;;;;
;;;; A function that is a private leaf has a frame no other code can see: on its return the frame is below
;;;; the stack pointer, which the ABI leaves dead to the caller, and inside it no address of it was given
;;;; away. Its frame's bytes are then values, not guest memory: a store into a slot and the loads back are
;;;; moves; a save of a register the CFI says it saved, restored from the same slot, has no net effect; the
;;;; stack pointer's arithmetic leaves only its final value, CFA (after RET). X86-FRAME-SCAN counts the
;;;; instructions whose effects are all of that kind (*FR-NIL*): it does not remove them, it states them as
;;;; facts for the solver of an AOT recompiler, which drops an effect nothing observes. Nothing here matches
;;;; an instruction by its shape: what a form does to RIP, RSP and memory is read from its declared semantics
;;;; at build time (DEFINE-X86-FRAME-TABLES), and where the frame is comes from the CFI the compiler wrote.
;;;;
;;;; Observation points: the function's return, and any fault or trap in it. Orbis delivers no signal to a
;;;; game (src/os/orbis/hle/services.lisp): a fault stops the run, so no guest code sees the frame at a
;;;; fault. A recompiler that delivers one later writes the frame's values back before the handler runs.
;;;;
;;;; Not a leaf: X86-FRAME-SCAN stops at the first call (+FR-WHY-CALL+) or jump out of the function (a tail
;;;; call: +FR-WHY-JUMP+). That is where a callee's own facts will come in: which argument registers and which
;;;; part of the caller's stack it reads (docs/todo.md, "Frames of non-leaf functions").
;;;;
;;;; Cold code (X86-FRAME-COLD): with an LSDA, the instructions reached from the landing pads of its
;;;; call sites and not from the function's entry. The unwinder alone enters them (a throw, through the
;;;; guest's own personality routine); an AOT recompiler leaves them to its run-time path.

(in-package :isa.x86)

;;; ---- what each form does to RIP, RSP and memory, from its body ------------------------------------

(defconstant +fr-branch+ 1 "writes RIP")
(defconstant +fr-direct+ 2 "every value of RIP is RIP plus a relative immediate")
(defconstant +fr-ret+ 4 "RIP from memory the form reads itself (not an operand)")
(defconstant +fr-cond+ 8 "a write of RIP is under a condition")
(defconstant +fr-store+ 16 "stores to memory itself (SET-MEM)")
(defconstant +fr-stack+ 32 "names RSP itself")
(defconstant +fr-unread+ 64 "no semantics: the interpreter stops there too")
(defconstant +fr-trap+ 128 "raises")
(defconstant +fr-stack-odd+ 256 "its RSP or its own accesses are not of the forms DEFINE-X86-FRAME-TABLES reads")
(defconstant +fr-addr+ 512 "its r/m operand's address is a value (LEA)")
(defconstant +fr-none+ 255 "no register")

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun fr-is (x name) (and (symbolp x) (string= (symbol-name x) name)))

  (defun fr-gpr-number (x)
    "the number of x86-64 register X (RAX ... R15), or NIL"
    (and (symbolp x) (position (symbol-name x) *x86-gpr-names* :key #'symbol-name :test #'string=)))

  (defun fr-leaves (x acc)
    "the symbols tree X reads, and :MEM where it reads memory itself"
    (cond ((symbolp x) (if (or (null x) (member x acc)) acc (cons x acc)))
          ((atom x) acc)
          ((fr-is (car x) "MEM") (dolist (y (cdr x) acc) (setq acc (fr-leaves y (adjoin :mem acc)))))
          (t (dolist (y (if (symbolp (car x)) (cdr x) x) acc) (setq acc (fr-leaves y acc))))))

  (defun fr-sets (x cnd acc)
    "the assignments of tree X, (target value conditional), last first"
    (cond ((atom x) acc)
          ((or (fr-is (car x) "SETQ") (fr-is (car x) "PSETQ"))
           (do ((tail (cdr x) (cddr tail))) ((null tail) acc)
             (setq acc (fr-sets (second tail) cnd acc))
             (push (list (first tail) (second tail) cnd) acc)))
          ((some (lambda (n) (fr-is (car x) n)) '("WHEN" "UNLESS" "IF" "COND" "CASE"))
           (dolist (y (cdr x) acc) (setq acc (fr-sets y t acc))))
          (t (dolist (y (if (symbolp (car x)) (cdr x) x) acc) (setq acc (fr-sets y cnd acc))))))

  (defun fr-has (x name)
    (cond ((atom x) nil) ((fr-is (car x) name) t) (t (some (lambda (y) (fr-has y name)) x))))

  (defun fr-deps (sym sets temps &optional seen)
    "what SYM's values read, through the temporaries TEMPS"
    (let ((out nil))
      (dolist (s sets out)
        (when (eq (first s) sym)
          (dolist (l (fr-leaves (second s) nil))
            (if (and (member l temps) (not (member l seen)))
                (dolist (m (fr-deps l sets temps (cons l seen))) (pushnew m out))
                (pushnew l out)))))))

  (defun fr-stack-walk (body)
    "RSP through BODY in order -> (base delta ok accesses): RSP at the end is BASE (:RSP, the entry's, or a
     register number) + DELTA; ACCESSES ((kind width base delta)...) the memory the form reads (1) or writes
     (2) itself at RSP; OK NIL when a write of RSP or an access is of another form"
    (let ((base :rsp) (delta 0) (ok t) (acc nil))
      (labels ((value (v)
                 (cond ((and (consp v) (fr-is (car v) "WRAP") (eql (second v) 64) (consp (third v))
                             (member (symbol-name (car (third v))) '("+" "-") :test #'string=)
                             (fr-is (second (third v)) "RSP") (integerp (third (third v))))
                        (incf delta (if (fr-is (car (third v)) "+") (third (third v)) (- (third (third v))))))
                       ((and (fr-gpr-number v) (not (fr-is v "RSP"))) (setq base (fr-gpr-number v) delta 0))
                       (t (setq ok nil))))
               (walk (x cnd)
                 (cond ((atom x) nil)
                       ((or (fr-is (car x) "MEM") (fr-is (car x) "SET-MEM"))
                        (dolist (y (cddr x)) (walk y cnd))
                        (cond ((fr-is (third x) "RSP")
                               (push (list (if (fr-is (car x) "MEM") 1 2) (second x) base delta) acc))
                              ((fr-has (third x) "RSP") (setq ok nil))
                              ((and (symbolp (third x)) (string= (symbol-name (third x)) "RSP")) (setq ok nil))))
                       ((or (fr-is (car x) "SETQ") (fr-is (car x) "PSETQ"))
                        (do ((tail (cdr x) (cddr tail))) ((null tail))
                          (walk (second tail) cnd)
                          (when (fr-is (first tail) "RSP")
                            (if cnd (setq ok nil) (value (second tail))))))
                       ((some (lambda (n) (fr-is (car x) n)) '("WHEN" "UNLESS" "IF" "COND" "CASE"))
                        (dolist (y (cdr x)) (walk y t)))
                       (t (dolist (y (if (symbolp (car x)) (cdr x) x)) (walk y cnd))))))
        (dolist (f body) (walk f nil))
        (list base delta ok (reverse acc)))))

  (defun fr-access (o)
    (case (fifth o) (:r 1) (:w 2) (:rw 3) (t 0)))

  (defun fr-form-row (f)
    "form F's row of the tables: (facts rsp-base rsp-delta acc-kind acc-width acc-base acc-delta reg-acc rm-acc
     rm-width op-acc vv-acc imp-read imp-write dest-kind)"
    (let* ((body (x86f-body f)) (ops (x86f-operands f)) (names (mapcar #'first ops))
           (sets (fr-sets body nil nil))
           (temps (remove-if (lambda (s) (or (fr-gpr-number s) (member s names) (fr-is s "RIP") (fr-is s "RSP")))
                             (mapcar #'first sets)))
           (rel (mapcar #'first (remove-if-not (lambda (o) (fr-is (third o) "REL")) ops)))
           (rip (find-if (lambda (s) (fr-is s "RIP")) (mapcar #'first sets)))
           (ripdeps (and rip (fr-deps rip sets temps)))
           (facts 0) (stack (fr-stack-walk body)) (reg 0) (rm 0) (rmw 0) (op 0) (vv 0) (impr 0) (impw 0) (dest 0))
      ;; no body: the form does nothing (NOP r/m); no semantics read: the interpreter stops there too
      (when (or (x86f-unread f) (x86f-absent f) (not (x86-guest-runnable-p f))) (setq facts (logior facts +fr-unread+)))
      (when rip
        (setq facts (logior facts +fr-branch+))
        (when (every (lambda (l) (or (fr-is l "RIP") (member l rel))) ripdeps) (setq facts (logior facts +fr-direct+)))
        (when (and (member :mem ripdeps) (notany (lambda (l) (member l names)) ripdeps))
          (setq facts (logior facts +fr-ret+)))
        (when (some (lambda (s) (and (fr-is (first s) "RIP") (third s))) sets) (setq facts (logior facts +fr-cond+))))
      (when (fr-has body "SET-MEM") (setq facts (logior facts +fr-store+)))
      (when (member "RSP" (fr-leaves body nil) :key (lambda (s) (if (symbolp s) (symbol-name s) "")) :test #'string=)
        (setq facts (logior facts +fr-stack+)))
      (when (fr-has body "RAISE") (setq facts (logior facts +fr-trap+)))
      (when (or (not (third stack)) (> (length (fourth stack)) 1)) (setq facts (logior facts +fr-stack-odd+)))
      ;; the explicit operands
      (dolist (o ops)
        (let ((gpr (fr-is (third o) "GPR")))
          (case (second o)
            (:reg (when gpr (setq reg (fr-access o))))
            (:rm (when (or gpr (fr-is (third o) "MEM"))
                   (setq rm (fr-access o) rmw (ceiling (or (getf (nthcdr 5 o) :mem) (fourth o)) 8))
                   (when (fr-has-sym body (concatenate 'string (symbol-name (first o)) "-EA"))
                     (setq facts (logior facts +fr-addr+)))))
            (:opreg (when gpr (setq op (fr-access o))))
            (:vvvv (when gpr (setq vv (fr-access o))))
            (:fixed (when (and gpr (integerp (getf (nthcdr 5 o) :fixed)))
                      (let ((n (getf (nthcdr 5 o) :fixed)))
                        (when (logtest (fr-access o) 1) (setq impr (logior impr (ash 1 n))))
                        (when (logtest (fr-access o) 2) (setq impw (logior impw (ash 1 n))))))))))
      ;; registers the body names itself (RSP aside: its own row)
      (dolist (l (fr-leaves body nil))
        (let ((n (fr-gpr-number l))) (when (and n (/= n 4)) (setq impr (logior impr (ash 1 n))))))
      (dolist (s sets)
        (let ((n (fr-gpr-number (first s)))) (when (and n (/= n 4)) (setq impw (logior impw (ash 1 n))))))
      ;; the first written GPR operand's value: plus or minus an immediate, or another GPR operand
      (let* ((d (find-if (lambda (o) (and (fr-is (third o) "GPR") (member (second o) '(:rm :reg :opreg))
                                          (logtest (fr-access o) 2)))
                         ops))
             (v (and d (second (find (first d) sets :key #'first :from-end t)))))
        (setq dest
              (cond ((null v) 0)
                    ((and (consp v) (fr-is (car v) "WRAP") (consp (third v)) (fr-is (second (third v)) (symbol-name (first d)))
                          (member (third (third v)) names)
                          (fr-is (third (find (third (third v)) ops :key #'first)) "IMM"))
                     (if (fr-is (car (third v)) "+") 1 (if (fr-is (car (third v)) "-") 2 0)))
                    ((and (symbolp v) (member v names) (fr-is (third (find v ops :key #'first)) "GPR")) 3)
                    (t 0))))
      (let ((a (first (fourth stack))))
        (list facts
              (if (eq (first stack) :rsp) +fr-none+ (first stack)) (if (third stack) (second stack) 0)
              (if a (first a) 0) (if a (ceiling (second a) 8) 0)
              (if (and a (not (eq (third a) :rsp))) (third a) +fr-none+) (if a (fourth a) 0)
              reg rm rmw op vv impr impw dest))))

  (defun fr-has-sym (x name)
    (cond ((symbolp x) (and x (string= (symbol-name x) name)))
          ((atom x) nil)
          (t (some (lambda (y) (fr-has-sym y name)) x)))))

(defmacro define-x86-frame-tables ()
  (let* ((rows (mapcar #'fr-form-row (x86-form-list))) (n (length rows)))
    (flet ((tab (name type i)
             `(defparameter ,name (make-array ,n :element-type ',type :initial-contents ',(mapcar (lambda (r) (nth i r)) rows)))))
      `(progn
         (declaim (type (simple-array u16 (,n)) *fr-facts* *fr-impr* *fr-impw*)
                  (type (simple-array u8 (,n)) *fr-rsp-base* *fr-acc* *fr-acc-w* *fr-acc-base* *fr-reg* *fr-rm* *fr-rm-w*
                        *fr-op* *fr-vv* *fr-dest*)
                  (type (simple-array (signed-byte 16) (,n)) *fr-rsp-delta* *fr-acc-delta*))
         ,(tab '*fr-facts* 'u16 0) ,(tab '*fr-rsp-base* 'u8 1) ,(tab '*fr-rsp-delta* '(signed-byte 16) 2)
         ,(tab '*fr-acc* 'u8 3) ,(tab '*fr-acc-w* 'u8 4) ,(tab '*fr-acc-base* 'u8 5) ,(tab '*fr-acc-delta* '(signed-byte 16) 6)
         ,(tab '*fr-reg* 'u8 7) ,(tab '*fr-rm* 'u8 8) ,(tab '*fr-rm-w* 'u8 9) ,(tab '*fr-op* 'u8 10) ,(tab '*fr-vv* 'u8 11)
         ,(tab '*fr-impr* 'u16 12) ,(tab '*fr-impw* 'u16 13) ,(tab '*fr-dest* 'u8 14)))))

(define-x86-frame-tables)

;;; ---- the scan of one function ------------------------------------------------------------------

(defconstant +fr-max+ 65536 "the bytes of the largest function scanned (a larger one is counted, not scanned)")

;; why a function is not a private leaf: the first reason found
(defconstant +fr-ok+ 0)
(defconstant +fr-why-call+ 1)       ; a call
(defconstant +fr-why-jump+ 2)       ; a jump out of the function, or an indirect one
(defconstant +fr-why-escape+ 3)     ; an address in the frame is a value outside the frame registers
(defconstant +fr-why-slot+ 4)       ; an access through a frame register at an offset not known
(defconstant +fr-why-ra+ 5)         ; an access to the return address's slot
(defconstant +fr-why-switch+ 6)     ; RSP written from something not of the frame
(defconstant +fr-why-undecoded+ 7)  ; bytes no form decodes, or a form with no semantics
(defconstant +fr-why-big+ 8)        ; past +FR-MAX+ bytes
(defconstant +fr-why-cfi+ 9)        ; a CFA rule this summary cannot hold (an expression)
(defconstant +fr-whys+ 10)

(declaim (type (simple-array u8 (#.+fr-max+)) *fr-map* *fr-hot*)
         (type u8 *fr-why*)
         (type u32 *fr-insns* *fr-bytes* *fr-nil* *fr-nil-bytes* *fr-moves* *fr-stores* *fr-loads* *fr-traps*
               *fr-cold-insns* *fr-cold-bytes* *fr-pads*))
(defparameter *fr-map* (make-array +fr-max+ :element-type 'u8 :initial-element 0)
  "a byte per byte of the function: bit 0 an instruction starts there, bit 1 a branch's target (X86-FRAME-COLD
   keeps its work list here)")
(defparameter *fr-hot* (make-array +fr-max+ :element-type 'u8 :initial-element 0)
  "X86-FRAME-COLD: bit 0 reached from the entry, bit 1 from a landing pad")
(defparameter *fr-why* 0)
(declaim (type u32 *fr-pc* *fr-why-pc*))
(defparameter *fr-pc* 0 "the instruction being read")
(defparameter *fr-why-pc* 0 "where *FR-WHY* was found")
(defparameter *fr-insns* 0)
(defparameter *fr-bytes* 0)
(defparameter *fr-nil* 0 "instructions whose every effect is on the private frame, RSP or the frame register")
(defparameter *fr-nil-bytes* 0)
(defparameter *fr-moves* 0 "loads from the private frame: moves from a value, once the frame is values")
(defparameter *fr-stores* 0 "stores into the private frame")
(defparameter *fr-loads* 0 "loads from the private frame")
(defparameter *fr-traps* 0 "forms that raise: exits where a frame of values is written back")
(declaim (type u32 *fr-mem* *fr-sp-acc* *fr-fp-acc*))
(defparameter *fr-mem* 0 "memory accesses: explicit operands (not LEA's) and the forms' own")
(defparameter *fr-sp-acc* 0 "of them, at a fixed offset from RSP: the direct stack's single host moves")
(defparameter *fr-fp-acc* 0 "of them, at a fixed offset from the CFA's register when it is not RSP (RBP)")
(defparameter *fr-cold-insns* 0)
(defparameter *fr-cold-bytes* 0)
(defparameter *fr-pads* 0)
(declaim (type (simple-array u32 (32)) *fr-slot-stores* *fr-pop-n* *fr-pop-bytes*))
(defparameter *fr-slot-stores* (make-array 32 :element-type 'u32 :initial-element 0)
  "by DWARF register: the stores into the slot the CFI saves it in")
(defparameter *fr-pop-n* (make-array 32 :element-type 'u32 :initial-element 0)
  "by DWARF register: the loads of it back from its slot")
(defparameter *fr-pop-bytes* (make-array 32 :element-type 'u32 :initial-element 0))

(defun fr-dwarf-gpr (r)
  "x86-64's DWARF register R ([X86PSABI]: 0 RAX, 1 RDX, 2 RCX, 3 RBX, 4 RSI, 5 RDI, 6 RBP, 7 RSP, 8-15 R8-R15)
   -> its x86 number, or +FR-NONE+"
  (declare (type u32 r))
  (case r (0 0) (1 2) (2 1) (3 3) (4 6) (5 7) (6 5) (7 4) (otherwise (if (< r 16) (wrap 8 r) +fr-none+))))

(defmacro fr-why (n)
  "the reason N, unless one is known already; a reason of control (call, jump, undecoded, too big) goes before one
   of the frame, so that the counts of the leaves' reasons are only of leaves"
  `(when (or (= *fr-why* 0)
             (and (fr-why-control-p ,n) (not (fr-why-control-p *fr-why*))))
     (setq *fr-why* ,n *fr-why-pc* *fr-pc*)))

(defun fr-why-control-p (n)
  (declare (type u8 n))
  (or (= n +fr-why-call+) (= n +fr-why-jump+) (= n +fr-why-undecoded+) (= n +fr-why-big+)))

(defun fr-targets (lo hi)
  "pass 1: mark each instruction's start and each direct branch's target inside LO..HI -> T when all decode"
  (declare (type u32 lo hi))
  (let ((pc lo) (ok t) (d *x86-dec*))
    (declare (type u32 pc))
    (dotimes (i (- hi lo)) (setf (aref *fr-map* i) 0))
    (loop while (and ok (< pc hi)) do
      (setq *fr-pc* pc)
      (let ((f (x86-decode-at pc d)))
        (if (< f 0)
            (setq ok nil)
            (let ((next (wrap 32 (+ pc (x86d-len d)))) (facts (aref *fr-facts* f)))
              (setf (aref *fr-map* (- pc lo)) (logior (aref *fr-map* (- pc lo)) 1))
              (when (and (logtest facts +fr-branch+) (logtest facts +fr-direct+))
                (let ((tg (wrap 32 (+ next (x86-rel-imm f d)))))
                  (when (and (>= tg lo) (< tg hi))
                    (setf (aref *fr-map* (- tg lo)) (logior (aref *fr-map* (- tg lo)) 2)))))
              (setq pc next)))))
    ok))

(defun x86-rel-imm (f d)
  "form F's relative immediate as decoded in D, sign extended"
  (declare (type (signed-byte 32) f) (type x86-dec d))
  (let ((n (x86e imm (aref *x86-enc* f))))
    (case n (1 (sext 8 (x86d-imm d))) (2 (sext 16 (x86d-imm d))) (otherwise (sext 32 (x86d-imm d))))))

(defun fr-slot (base disp rspo cfareg cfaoff)
  "the offset from the CFA of [BASE + DISP], BASE a frame register; RSPO RSP's own offset (1 when not known)
   -> the offset, or 1 when not known"
  (declare (type u8 base cfareg) (type (signed-byte 32) disp rspo cfaoff))
  (cond ((and (= base 4) (/= rspo 1)) (+ rspo disp))
        ((and (= base cfareg) (/= base 4)) (- disp cfaoff))
        (t 1)))

(defun x86-frame-scan ()
  "scan the function CFI-ROWS read (*CFI-LO* to *CFI-HI*) -> +FR-OK+ when it is a private leaf, or the
   reason it is not (also in *FR-WHY*); the counts *FR-INSNS* ... *FR-TRAPS* of this function"
  (let ((lo lib:*cfi-lo*) (hi lib:*cfi-hi*) (d *x86-dec*))
    (declare (type u32 lo hi))
    (setq *fr-mem* 0 *fr-sp-acc* 0 *fr-fp-acc* 0)
    (setq *fr-why* 0 *fr-pc* lo *fr-why-pc* 0 *fr-insns* 0 *fr-bytes* 0 *fr-nil* 0 *fr-nil-bytes* 0 *fr-moves* 0 *fr-stores* 0
          *fr-loads* 0 *fr-traps* 0)
    (cond
      ((> (- hi lo) +fr-max+) (fr-why +fr-why-big+))
      ((not (fr-targets lo hi)) (fr-why +fr-why-undecoded+))
      (t
       (let ((pc lo) (rspo 1) (flows 0) (fwok 16))
         (declare (type u32 pc fwok) (type (signed-byte 32) rspo) (type u8 flows))
         ;; the registers a frame register may be written into: RSP and each row's CFA register (MOV RBP, RSP
         ;; is a row before the row that names RBP)
         (dotimes (i lib:*cfi-nrows*)
           (let ((r (fr-dwarf-gpr (aref lib:*cfi-row-reg* i))))
             (when (/= r +fr-none+) (setq fwok (logior fwok (ash 1 r))))))
         (dotimes (i 32) (setf (aref *fr-slot-stores* i) 0 (aref *fr-pop-n* i) 0 (aref *fr-pop-bytes* i) 0))
         (loop while (< pc hi) do
           (setq *fr-pc* pc)
           (let* ((f (x86-decode-at pc d)) (len (x86d-len d)) (next (wrap 32 (+ pc len)))
                  (row (lib:cfi-row-at pc))
                  (cfareg (fr-dwarf-gpr (aref lib:*cfi-row-reg* row)))
                  (cfaoff (aref lib:*cfi-row-off* row))
                  (facts (aref *fr-facts* f))
                  (frame (logior 16 (if (= cfareg +fr-none+) 0 (ash 1 cfareg))))  ; bit 4: RSP
                  (reads 0) (writes 0) (memw 0) (nil-p t) (frame-only t) (pslot 1))
             (declare (type u8 cfareg) (type (signed-byte 32) cfaoff pslot) (type u16 facts) (type u32 frame reads writes)
                      (type u8 memw))
             (when (= (aref lib:*cfi-row-expr* row) 1) (fr-why +fr-why-cfi+))
             ;; RSP's offset from the CFA: the row's, where the CFA is RSP's; else what the instruction before
             ;; left it, unless a branch may come here
             (cond ((and (= cfareg 4) (= (aref lib:*cfi-row-expr* row) 0)) (setq rspo (- 0 cfaoff)))
                   ((or (= flows 0) (logtest (aref *fr-map* (- pc lo)) 2)) (setq rspo 1)))
             (setq *fr-insns* (+ *fr-insns* 1) *fr-bytes* (+ *fr-bytes* len))
             (when (logtest facts +fr-unread+) (fr-why +fr-why-undecoded+))
             (when (logtest facts +fr-trap+) (setq *fr-traps* (+ *fr-traps* 1)))
             ;; control
             (when (logtest facts +fr-branch+)
               (cond ((logtest facts +fr-ret+) nil)
                     ((logtest facts +fr-store+) (fr-why +fr-why-call+))
                     ((logtest facts +fr-direct+)
                      (let ((tg (wrap 32 (+ next (x86-rel-imm f d)))))
                        (when (or (< tg lo) (>= tg hi)) (fr-why +fr-why-jump+))))
                     (t (fr-why +fr-why-jump+))))
             ;; the registers it reads and writes, explicit and its own
             (macrolet ((acc (a reg) `(progn (when (logtest ,a 1) (setq reads (logior reads (ash 1 ,reg))))
                                             (when (logtest ,a 2) (setq writes (logior writes (ash 1 ,reg)))))))
               (acc (aref *fr-reg* f) (x86d-reg d))
               (acc (aref *fr-op* f) (x86d-rm d))
               (acc (aref *fr-vv* f) (x86d-vvvv d))
               (if (= (x86d-mem d) 0)
                   (acc (aref *fr-rm* f) (x86d-rm d))
                   (progn
                     (when (logtest (aref *fr-rm* f) 2) (setq memw 1))
                     (when (logtest facts +fr-addr+)   ; LEA: the address is the value
                       (when (< (x86d-base d) 16) (setq reads (logior reads (ash 1 (x86d-base d)))))
                       (when (< (x86d-index d) 16) (setq reads (logior reads (ash 1 (x86d-index d)))))))))
             (setq reads (logior reads (aref *fr-impr* f)) writes (logior writes (aref *fr-impw* f)))
             (when (and (logtest facts +fr-store+) (= (aref *fr-acc* f) 0)) (setq memw 1))
             ;; a frame register read as a value: only into frame registers
             (when (logtest reads frame)
               (when (or (/= memw 0) (logtest writes (logand #xFFFF (lognot fwok)))
                         (and (logtest facts +fr-store+) (/= (aref *fr-acc* f) 0)))
                 (fr-why +fr-why-escape+)))
             ;; RSP written from something not of the frame
             (when (and (logtest writes 16) (logtest reads (logand #xFFFF (lognot frame)))) (fr-why +fr-why-switch+))
             (when (logtest writes (logand #xFFFF (lognot fwok))) (setq frame-only nil))
             (when (and (/= memw 0) (= (x86d-mem d) 0)) (setq frame-only nil))
             ;; the stack accesses a direct stack makes single moves, whatever the function: no index, a frame register
             (when (and (= (x86d-mem d) 1) (not (logtest facts +fr-addr+)))
               (setq *fr-mem* (+ *fr-mem* 1))
               (when (and (= (x86d-index d) 16) (= (x86d-seg d) 0))
                 (cond ((= (x86d-base d) 4) (setq *fr-sp-acc* (+ *fr-sp-acc* 1)))
                       ((and (= (x86d-base d) cfareg) (/= cfareg 4)) (setq *fr-fp-acc* (+ *fr-fp-acc* 1))))))
             (when (and (/= (aref *fr-acc* f) 0) (not (logtest facts +fr-stack-odd+)))
               (setq *fr-mem* (+ *fr-mem* 1))
               (if (= (aref *fr-acc-base* f) +fr-none+)
                   (setq *fr-sp-acc* (+ *fr-sp-acc* 1))
                   (setq *fr-fp-acc* (+ *fr-fp-acc* 1))))
             ;; its memory operand
             (when (and (= (x86d-mem d) 1) (not (logtest facts +fr-addr+)))
               (let ((b (x86d-base d)) (x (x86d-index d)))
                 (declare (type u8 b x))
                 (cond ((and (< x 16) (logtest frame (ash 1 x))) (fr-why +fr-why-slot+) (setq frame-only nil))
                       ((and (< b 16) (logtest frame (ash 1 b)))
                        (let ((s (if (< x 16) 1 (fr-slot b (x86d-disp d) rspo cfareg cfaoff))))
                          (declare (type (signed-byte 32) s))
                          (cond ((= s 1) (fr-why +fr-why-slot+) (setq frame-only nil))
                                ((<= (+ s (aref *fr-rm-w* f)) -8)
                                 (when (logtest (aref *fr-rm* f) 2) (setq *fr-stores* (+ *fr-stores* 1)) (fr-slot-store s))
                                 (when (logtest (aref *fr-rm* f) 1)
                                   (setq *fr-loads* (+ *fr-loads* 1))
                                   (when (= (aref *fr-rm* f) 1) (setq *fr-moves* (+ *fr-moves* 1)))))
                                ((< s 0) (fr-why +fr-why-ra+) (setq frame-only nil))
                                (t (setq frame-only nil)))))
                       (t (setq frame-only nil)))))
             ;; its own access at RSP (push, pop, call, ret, leave)
             (when (/= (aref *fr-acc* f) 0)
               (let* ((ab (aref *fr-acc-base* f))
                      (s (cond ((logtest facts +fr-stack-odd+) 1)
                               ((= ab +fr-none+) (if (= rspo 1) 1 (+ rspo (aref *fr-acc-delta* f))))
                               (t (fr-slot ab (aref *fr-acc-delta* f) rspo cfareg cfaoff)))))
                 (declare (type u8 ab) (type (signed-byte 32) s))
                 (cond ((logtest facts +fr-ret+) (setq frame-only nil))
                       ((= s 1) (fr-why +fr-why-slot+) (setq frame-only nil))
                       ((<= (+ s (aref *fr-acc-w* f)) -8)
                        (if (= (aref *fr-acc* f) 2)
                            (progn (setq *fr-stores* (+ *fr-stores* 1)) (fr-slot-store s))
                            (setq *fr-loads* (+ *fr-loads* 1) pslot s)))
                       ((< s 0) (fr-why +fr-why-ra+) (setq frame-only nil))
                       (t (setq frame-only nil)))))
             (when (logtest facts +fr-stack-odd+) (when (logtest facts +fr-stack+) (setq rspo 1)))
             ;; RSP after it: its own delta, an explicit adjustment by an immediate, or not known
             (cond ((/= rspo 1)
                    (cond ((logtest facts +fr-stack+)
                           (setq rspo (cond ((logtest facts +fr-stack-odd+) 1)
                                            ((= (aref *fr-rsp-base* f) +fr-none+) (+ rspo (aref *fr-rsp-delta* f)))
                                            ((and (= (aref *fr-rsp-base* f) cfareg) (/= cfareg 4))
                                             (+ (- 0 cfaoff) (aref *fr-rsp-delta* f)))
                                            (t 1))))
                          ((logtest writes 16)
                           (setq rspo (fr-rsp-set f d rspo cfareg cfaoff)))))
                   ((logtest writes 16) (setq rspo (fr-rsp-set f d rspo cfareg cfaoff)))
                   ((and (logtest facts +fr-stack+) (= (aref *fr-rsp-base* f) cfareg) (/= cfareg 4) (/= cfareg +fr-none+)
                         (not (logtest facts +fr-stack-odd+)))
                    (setq rspo (+ (- 0 cfaoff) (aref *fr-rsp-delta* f)))))
             ;; an instruction whose effects are all on the frame: the private frame's slots, RSP, the frame
             ;; register; no flags it writes are read (not proved here: counted only where it writes no
             ;; register outside the frame, the flags of SUB/ADD RSP are dead in compiled code)
             (when (or (logtest facts +fr-branch+) (logtest facts +fr-trap+) (logtest facts +fr-unread+)) (setq nil-p nil))
             (unless frame-only (setq nil-p nil))
             (when (and nil-p (= writes 0) (= memw 0) (= (aref *fr-acc* f) 0)) (setq nil-p nil))   ; a load: a move
             (when (and nil-p (= (x86d-mem d) 1) (not (logtest facts +fr-addr+)) (= (aref *fr-rm* f) 1)) (setq nil-p nil))
             ;; a pop of a register from the slot the CFI saved it in: its entry value back, no net effect when
             ;; nothing else stores there (counted at the end)
             (when (and (= (aref *fr-acc* f) 1) (= (x86d-mem d) 0) (logtest writes (logand #xFFFF (lognot fwok)))
                        (not (logtest facts (logior +fr-branch+ +fr-trap+ +fr-unread+))))
               (setq nil-p nil)
               (let ((r (fr-gpr-dwarf (x86d-rm d))))
                 (when (and (/= pslot 1) (= writes (ash 1 (x86d-rm d))) (< r 32) (logbitp r lib:*cfi-saved*)
                            (= (aref lib:*cfi-save-off* r) pslot))
                   (setf (aref *fr-pop-n* r) (+ (aref *fr-pop-n* r) 1) (aref *fr-pop-bytes* r) (+ (aref *fr-pop-bytes* r) len)))))
             (when nil-p (setq *fr-nil* (+ *fr-nil* 1) *fr-nil-bytes* (+ *fr-nil-bytes* len)))
             (setq flows (if (and (logtest facts +fr-branch+) (not (logtest facts +fr-cond+))) 0 1))
             (setq pc next)))
         ;; the restores whose slot only their save wrote
         (dotimes (r 32)
           (when (and (logbitp r lib:*cfi-saved*) (= (aref *fr-slot-stores* r) 1))
             (setq *fr-nil* (+ *fr-nil* (aref *fr-pop-n* r)) *fr-nil-bytes* (+ *fr-nil-bytes* (aref *fr-pop-bytes* r))))))))
    (when (/= *fr-why* 0) (setq *fr-nil* 0 *fr-nil-bytes* 0 *fr-moves* 0))
    *fr-why*))

(defun fr-slot-store (s)
  "a store at CFA + S: counted for the saved register whose slot it is"
  (declare (type (signed-byte 32) s))
  (dotimes (r 32)
    (when (and (logbitp r lib:*cfi-saved*) (= (aref lib:*cfi-save-off* r) s))
      (setf (aref *fr-slot-stores* r) (+ (aref *fr-slot-stores* r) 1))))
  nil)

(defun fr-rsp-set (f d rspo cfareg cfaoff)
  "RSP's offset from the CFA after form F (decoded in D) wrote it explicitly: plus or minus its immediate, a
   copy of the CFA's register; 1 when not known"
  (declare (type (signed-byte 32) f rspo cfaoff) (type x86-dec d) (type u8 cfareg))
  (case (aref *fr-dest* f)
    (1 (if (= rspo 1) 1 (+ rspo (x86-dest-imm f d))))
    (2 (if (= rspo 1) 1 (- rspo (x86-dest-imm f d))))
    (3 (let ((src (if (logtest (aref *fr-reg* f) 2) (x86d-rm d) (x86d-reg d))))
         (if (and (= src cfareg) (/= cfareg 4)) (- 0 cfaoff) 1)))
    (otherwise 1)))

(defun fr-gpr-dwarf (n)
  "x86 register N's DWARF number ([X86PSABI])"
  (declare (type u8 n))
  (case n (0 0) (1 2) (2 1) (3 3) (4 7) (5 6) (6 4) (7 5) (otherwise n)))

(defun x86-dest-imm (f d)
  "form F's immediate as decoded in D, sign extended from its width"
  (declare (type (signed-byte 32) f) (type x86-dec d))
  (case (x86e imm (aref *x86-enc* f)) (1 (sext 8 (x86d-imm d))) (2 (sext 16 (x86d-imm d))) (otherwise (sext 32 (x86d-imm d)))))

;;; ---- cold code: reached only from landing pads ------------------------------------------------

(defun fr-reach (lo hi start bit)
  "mark with BIT in *FR-HOT* every instruction reached from START inside LO..HI: a fall through unless the
   form always branches, a direct target inside, the instruction after a call (it returns); a stop at an
   indirect jump -> T when an indirect jump was reached"
  (declare (type u32 lo hi start) (type u8 bit))
  (let ((d *x86-dec*) (indirect nil) (sp 0) (stack *fr-map*))
    (declare (type u32 sp))
    ;; *FR-MAP* holds the work list here: pairs of bytes of an offset (16 bits), +FR-MAX+ / 2 of them
    (macrolet ((push-pc (p) `(let ((o (- ,p lo)))
                               (when (and (>= ,p lo) (< ,p hi) (not (logtest (aref *fr-hot* o) bit)) (>= sp (- +fr-max+ 2)))
                                 (setq indirect t))           ; the work list is full: nothing is called cold
                               (when (and (>= ,p lo) (< ,p hi) (not (logtest (aref *fr-hot* o) bit)) (< sp (- +fr-max+ 2)))
                                 (setf (aref *fr-hot* o) (logior (aref *fr-hot* o) bit)
                                       (aref stack sp) (ldb (byte 8 0) o) (aref stack (+ sp 1)) (ldb (byte 8 8) o))
                                 (setq sp (+ sp 2))))))
      (push-pc start)
      (loop while (> sp 0) do
        (setq sp (- sp 2))
        (let* ((pc (wrap 32 (+ lo (aref stack sp) (ash (aref stack (+ sp 1)) 8))))
               (f (x86-decode-at pc d)))
          (declare (type u32 pc))
          (when (>= f 0)
            (let ((facts (aref *fr-facts* f)) (next (wrap 32 (+ pc (x86d-len d)))))
              (cond ((not (logtest facts +fr-branch+)) (unless (logtest facts +fr-trap+) (push-pc next)))
                    ((logtest facts +fr-ret+) nil)
                    ((logtest facts +fr-store+)                    ; a call: it returns here
                     (push-pc next))
                    ((logtest facts +fr-direct+)
                     (push-pc (wrap 32 (+ next (x86-rel-imm f d))))
                     (when (logtest facts +fr-cond+) (push-pc next)))
                    (t (setq indirect t))))))))
    indirect))

(defun x86-frame-cold ()
  "the cold code of the function CFI-FDE read, from its LSDA (*CFI-LSDA* not 0) -> T when it was found:
   *FR-PADS* its landing pads, *FR-COLD-INSNS* and *FR-COLD-BYTES* what they reach and its entry does not.
   NIL (nothing cold) when the function is past +FR-MAX+, its entry reaches an indirect jump (its targets are
   not known), or its call-site table does not read"
  (let ((lo lib:*cfi-lo*) (hi lib:*cfi-hi*) (d *x86-dec*) (ok t))
    (declare (type u32 lo hi))
    (setq *fr-pads* 0 *fr-cold-insns* 0 *fr-cold-bytes* 0)
    (cond
      ((or (= lib:*cfi-lsda* 0) (> (- hi lo) +fr-max+) (/= (lib:cfi-lsda-open lib:*cfi-lsda*) lib:fmt-ok)) nil)
      (t
       (dotimes (i (- hi lo)) (setf (aref *fr-hot* i) 0))
       (when (fr-reach lo hi lo 1) (setq ok nil))
       (let ((a lib:*lsda-cs*))
         (declare (type u32 a))
         (loop while (< a lib:*lsda-cs-end*) do
           (setq a (lib:cfi-call-site a))
           (when (/= lib:*lsda-pad* 0)
             (setq *fr-pads* (+ *fr-pads* 1))
             (fr-reach lo hi lib:*lsda-pad* 2))))
       (when ok
         (let ((pc lo))
           (declare (type u32 pc))
           (loop while (< pc hi) do
             (let ((f (x86-decode-at pc d)) (o (- pc lo)))
               (when (< f 0) (setq pc hi))
               (when (>= f 0)
                 (when (= (logand (aref *fr-hot* o) 3) 2)
                   (setq *fr-cold-insns* (+ *fr-cold-insns* 1) *fr-cold-bytes* (+ *fr-cold-bytes* (x86d-len d))))
                 (setq pc (wrap 32 (+ pc (x86d-len d)))))))))
       ok))))
