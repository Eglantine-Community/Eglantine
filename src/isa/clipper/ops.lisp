;;;; ops.lisp - the CLIPPER table: DEFCLIP (one row), DEFCLIP-MEM (a row for each address mode), the lengths.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The rows of sem.lisp are typed from [DS100] pp.28 to 31 table 5 and
;;;; [IS85] appendix B (B-1 to B-7). No source gives them as data: the two
;;;; manuals are scans, and MAME's disassembler is a switch statement
;;;; (README). Each row:
;;;;
;;;;   (defclip NAME ENCODING (:asm ...) (:doc ...) BODY)
;;;;
;;;; ENCODING is the instruction, MSB first, parcel after parcel: the first
;;;; parcel (opcode, R1, R2) and the parcels after it. DEFCLIP fills it to
;;;; 64 bits with "-", and the row's length in bytes is its written width.
;;;; A 32-bit immediate or displacement is two fields, LO (the first parcel
;;;; after it, the low half: [DS100] p.8 rule 3) and HI.
;;;;
;;;; DEFCLIP-MEM makes the nine rows of an instruction with a memory operand
;;;; from [DS100] p.21 to 26 table 2: relative (the opcode's bit 0 = 0) and
;;;; the eight modes of the AM field (bit 0 = 1). Its body sees EA, the
;;;; address, and R2, the register of the data (or of the condition, or the
;;;; stack pointer).

(in-package :isa.clipper)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defstruct (clipper-op (:conc-name clipper-op-)) name encoding bytes asm)
  (defvar *clipper-ops* nil "every row, the last defined first")
  (defun clipper-ops () "every row, in table order" (reverse *clipper-ops*))

  (defun clipper-enc-width (enc)
    "the bits that ENC writes: a field NAME:W is W bits, a literal one bit for each character"
    (let ((n 0) (start 0))
      (loop for i from 0 to (length enc)
            do (when (or (= i (length enc)) (char= (char enc i) #\Space))
                 (let* ((tok (subseq enc start i)) (colon (position #\: tok)))
                   (incf n (if colon (parse-integer tok :start (1+ colon)) (length tok))))
                 (setq start (1+ i))))
      n))

  (defun clipper-enc-fill (enc)
    (let ((w (clipper-enc-width enc)))
      (unless (and (<= w 64) (= (mod w 16) 0)) (error "CLIPPER: ~S is ~D bits" enc w))
      (if (= w 64) enc (concatenate 'string enc " " (make-string (- 64 w) :initial-element #\-)))))

  (defun clipper-bin8 (x) (format nil "~8,'0B" x))

  ;; the address modes: (suffix, the encoding after the opcode, EA, the :asm operands)
  (defparameter *clipper-modes*
    '(("" "r1:4 r2:4" (reg r r1) (r1 r2))
      ("-PC32" "0001 r2:4 lo:16 hi:16" (wrap 32 (+ (clipper-pc cpu) (logior (ash hi 16) lo))) (lo hi r2))
      ("-ABS32" "0011 r2:4 lo:16 hi:16" (logior (ash hi 16) lo) (lo hi r2))
      ("-R32" "0110 r1:4 000000000000 r2:4 lo:16 hi:16" (wrap 32 (+ (reg r r1) (logior (ash hi 16) lo)))
       (lo hi r1 r2))
      ("-PC16" "1001 r2:4 d:16" (wrap 32 (+ (clipper-pc cpu) (sext 16 d))) (d r2))
      ("-R12" "1010 r1:4 d:12 r2:4" (wrap 32 (+ (reg r r1) (sext 12 d))) (d r1 r2))
      ("-ABS16" "1011 r2:4 d:16" (wrap 32 (sext 16 d)) (d r2))
      ("-PCX" "1101 0000 00000000 rx:4 r2:4" (wrap 32 (+ (clipper-pc cpu) (reg r rx))) (rx r2))
      ("-RX" "1110 r1:4 00000000 rx:4 r2:4" (wrap 32 (+ (reg r r1) (reg r rx))) (rx r1 r2)))))

(defmacro defclip (name encoding &rest options-and-body)
  (let* ((enc (clipper-enc-fill encoding))
         (bytes (/ (clipper-enc-width encoding) 8))
         (asm (cdr (assoc :asm (remove-if-not #'consp options-and-body)))))
    `(progn
       (eval-when (:compile-toplevel :load-toplevel :execute)
         (setq *clipper-ops* (cons (make-clipper-op :name ',name :encoding ,enc :bytes ,bytes :asm ',asm)
                                   (remove ',name *clipper-ops* :key #'clipper-op-name))))
       (definsn clipper ,name ,enc ,@options-and-body)
       ',name)))

(defmacro defclip-mem (name opcode mnemonic doc &body body)
  "the nine rows of NAME, the opcode OPCODE (even) in relative mode and OPCODE+1 with an AM field"
  `(progn
     ,@(loop for (suffix enc ea ops) in *clipper-modes*
             for rel = (string= suffix "")
             collect `(defclip ,(intern (concatenate 'string (symbol-name name) suffix) :isa.clipper)
                        ,(concatenate 'string (clipper-bin8 (if rel opcode (1+ opcode))) " " enc)
                        (:asm ,mnemonic ,@ops)
                        (:doc ,doc)
                        (let ((ea ,ea)) (declare (type (unsigned-byte 32) ea)) ,@body)))))

;; the length in bytes of an instruction, by the first 12 bits of its first
;; parcel (the opcode and the R1 field, which holds AM or the immediate's
;; form): made from the rows. A word that no row has takes 2 bytes.
(defmacro define-clipper-lengths ()
  (let ((table (make-array 4096 :initial-element 0)))
    (dolist (op (clipper-ops))
      (let ((pattern nil))
        ;; the first 12 bits: fields become "-"
        (let ((i 0))
          (loop for tok in (let ((out nil) (s 0) (e (clipper-op-encoding op)))
                             (loop for j from 0 to (length e)
                                   do (when (or (= j (length e)) (char= (char e j) #\Space))
                                        (push (subseq e s j) out) (setq s (1+ j))))
                             (nreverse out))
                while (< i 12)
                do (let ((colon (position #\: tok)))
                     (if colon
                         (let ((w (parse-integer tok :start (1+ colon))))
                           (dotimes (k w) (push #\- pattern)) (incf i w))
                         (progn (loop for ch across tok do (push ch pattern)) (incf i (length tok)))))))
        (setq pattern (subseq (coerce (nreverse pattern) 'string) 0 12))
        (dotimes (v 4096)
          (when (loop for k from 0 below 12
                      for ch = (char pattern k)
                      always (or (char= ch #\-) (char= ch (if (logbitp (- 11 k) v) #\1 #\0))))
            (let ((old (aref table v)))
              (when (and (/= old 0) (/= old (clipper-op-bytes op)))
                (error "CLIPPER: the rows give two lengths for the first parcel ~3,'0X" v))
              (setf (aref table v) (clipper-op-bytes op)))))))
    `(progn
       (defparameter *clipper-lengths*
         (make-array 4096 :element-type '(unsigned-byte 8)
                          :initial-contents ',(map 'list (lambda (x) (if (= x 0) 2 x)) table)))
       (declaim (type (simple-array (unsigned-byte 8) (4096)) *clipper-lengths*)))))
