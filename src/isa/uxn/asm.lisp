;;;; asm.lisp - Uxntal: the assembler of its text, the ROM writer and the disassembler.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; At transpile time (tests and tools, ctil --eval), never in a run.
;;;;
;;;; (uxn-assemble text &key path) -> the ROM, a vector of bytes: memory from
;;;; #x0100 to the last non-zero byte written ([UXNASM]'s build), and a
;;;; second value, the labels as (name . address), in definition order.
;;;; (uxn-assemble-file path) reads the file first. An error is UXN-ASM-ERROR
;;;; with the token, its scope and its line; (uxn-try-assemble text) gives
;;;; nil and the message instead.
;;;;
;;;; The syntax is [UXNASM]'s, the assembler [UXN11]'s tests are written for:
;;;;
;;;;   ( ... )      a comment, nested; "(" and ")" are words of their own
;;;;   %name { }    a macro: its words, in place of its name
;;;;   |addr $len   the address of the next byte, absolute or relative (hex,
;;;;                or a label's address)
;;;;   @name &name  a label; @name sets the scope (name up to its first "/"),
;;;;                &name is scope/name
;;;;   #xx #xxxx    LIT and LIT2 of a hex byte or short
;;;;   xx xxxx      a raw hex byte or short
;;;;   .l ,l ;l     LIT of l's zero-page address, LIT of its distance as a
;;;;                signed byte (from the address after the LIT's 2 bytes),
;;;;                LIT2 of its address
;;;;   -l _l =l     the same bytes without LIT (:l is =l, deprecated)
;;;;   ?l !l l      JCI, JMI, JSI to l (a short distance from the address
;;;;                after the instruction); a word that is neither an
;;;;                opcode, hex, nor a macro is a JSI
;;;;   { ?{ !{ }    a lambda: the jump's label is the "}" that closes it
;;;;   "text        its bytes
;;;;   ~path        the words of another file
;;;;   [ ]          nothing
;;;;   OPC2kr       an opcode with its modes; BRK is #x00, LIT is #x80
;;;;
;;;; A reference to &x or /x is scope/x. A byte written below #x0100, over a
;;;; byte already written, or past #xffff is an error, as is a relative
;;;; distance that does not fit a signed byte.
;;;;
;;;; (uxn-disassemble rom &key (origin #x100) labels) -> lines "aaaa  op  NAME"
;;;; (uxn-op-name op) the Uxntal name of opcode OP, (uxn-opcode name) the
;;;; reverse, or nil. (uxn-write-rom path rom) writes the bytes to PATH.

(in-package :isa.uxn)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defparameter *uxn-base-names*
    #("LIT" "INC" "POP" "NIP" "SWP" "ROT" "DUP" "OVR" "EQU" "NEQ" "GTH" "LTH" "JMP" "JCN" "JSR" "STH"
      "LDZ" "STZ" "LDR" "STR" "LDA" "STA" "DEI" "DEO" "ADD" "SUB" "MUL" "DIV" "AND" "ORA" "EOR" "SFT"))

  (defvar *uxn-asm-catch* nil "under UXN-TRY-ASSEMBLE: an error is thrown back as its message")

  (defun uxn-asm-error (fmt &rest args)
    (let ((msg (apply #'format nil fmt args)))
      (if *uxn-asm-catch*
          (throw 'uxn-asm-error msg)
          (error "uxn-assemble: ~A" msg))))

  (defun uxn-op-name (op)
    "the Uxntal name of opcode OP"
    (let ((base (logand op #x1f)) (short (logbitp 5 op)) (ret (logbitp 6 op)) (keep (logbitp 7 op)))
      (if (= base 0)
          (case op (#x00 "BRK") (#x20 "JCI") (#x40 "JMI") (#x60 "JSI")
                (#x80 "LIT") (#xa0 "LIT2") (#xc0 "LITr") (#xe0 "LIT2r"))
          (uxn-mode-name (aref *uxn-base-names* base) short ret keep))))

  (defun uxn-opcode (w)
    "the opcode of the word W (\"ADD2k\", \"BRK\"), or nil ([UXNASM] findopcode)"
    (cond ((string= w "BRK") 0)
          ((< (length w) 3) nil)
          (t (let ((base (position (subseq w 0 3) *uxn-base-names* :test #'string=)))
               (when base
                 (let ((op (if (= base 0) #x80 base)))
                   (loop for i from 3 below (length w)
                         do (case (char w i)
                              (#\2 (setq op (logior op #x20)))
                              (#\r (setq op (logior op #x40)))
                              (#\k (setq op (logior op #x80)))
                              (t (return-from uxn-opcode nil))))
                   op))))))

  (defun uxn-hex-p (w)
    (and (plusp (length w)) (every (lambda (c) (find c "0123456789abcdef")) w)))

  (defun uxn-hex (w) (parse-integer w :radix 16))

  (defun uxn-words (text)
    "TEXT's words with their lines: ((word . line) ...)"
    (let ((out nil) (line 1) (start nil))
      (dotimes (i (length text))
        (let ((c (char text i)))
          (if (<= (char-code c) 32)
              (progn (when start (push (cons (subseq text start i) line) out) (setq start nil))
                     (when (char= c #\Newline) (incf line)))
              (unless start (setq start i)))))
      (when start (push (cons (subseq text start) line) out))
      (nreverse out)))

  (defun uxn-file-text (path)
    (with-open-file (f path :element-type '(unsigned-byte 8))
      (let ((s (make-string (file-length f))))
        (dotimes (i (length s) s) (setf (char s i) (code-char (read-byte f)))))))

  (defun uxn-dir-of (path)
    (let ((k (position #\/ path :from-end t))) (if k (subseq path 0 (1+ k)) "")))

  (defun uxn-assemble (text &key (path "<text>"))
    (let ((data (make-array #x10000 :element-type '(unsigned-byte 8) :initial-element 0))
          (ptr #x100) (len 0) (scope "on-reset")
          (labels (make-hash-table :test #'equal)) (order nil)
          (macros (make-hash-table :test #'equal))
          (refs nil) (lambdas nil) (lambda-n 0)
          (token "") (line 0) (file path))
      (labels ((err (msg) (uxn-asm-error "~A: ~A in @~A, ~A:~D" msg token scope file line))
               (byte! (b)
                 (cond ((< ptr #x100) (err "Writing zero-page"))
                       ((>= ptr #x10000) (err "Writing outside memory"))
                       ((< ptr len) (err "Writing rewind")))
                 (setf (aref data ptr) (logand b #xff))
                 (incf ptr)
                 (unless (= (logand b #xff) 0) (setq len ptr)))
               (short! (v) (byte! (ash v -8)) (byte! v))
               (scoped (name) (if (and (plusp (length name)) (find (char name 0) "&/"))
                                  (format nil "~A/~A" scope (subseq name 1))
                                  name))
               (lambda-name (n) (format nil "{lambda-~D}" n))
               (label! (name setscope)
                 (when (or (gethash name labels) (gethash name macros)) (err "Label duplicate"))
                 (setf (gethash name labels) ptr)
                 (push name order)
                 (when setscope (setq scope (subseq name 0 (or (position #\/ name) (length name))))))
               (ref! (name rune at)
                 (let ((n (cond ((string= name "{")
                                 (push lambda-n lambdas)
                                 (prog1 (lambda-name lambda-n) (incf lambda-n)))
                                (t (scoped name)))))
                   (push (list n rune at line file token) refs)))
               (pad (w)
                 (let* ((rel (if (char= (char w 0) #\$) ptr 0)) (x (subseq w 1)))
                   (setq ptr (+ rel (cond ((uxn-hex-p x) (uxn-hex x))
                                          ((gethash (scoped x) labels))
                                          (t (err "Padding invalid")))))))
               (hex (w)
                 (case (length w)
                   (2 (byte! (uxn-hex w)))
                   (4 (short! (uxn-hex w)))
                   (t (err "Hexadecimal invalid"))))
               (walk (words)
                 (loop
                   (when (null words) (return))
                   (let* ((c (pop words)) (w (car c)))
                     (setq token w line (cdr c))
                     (cond
                       ((string= w "(")
                        (let ((depth 1))
                          (loop
                            (when (null words) (err "Comment incomplete"))
                            (let ((c (car (pop words))))
                              (cond ((string= c "(") (incf depth))
                                    ((string= c ")") (when (= (decf depth) 0) (return))))))))
                       ((char= (char w 0) #\() (err "Invalid word"))
                       ((char= (char w 0) #\%)
                        (let ((name (subseq w 1)) (body nil) (depth 0))
                          (when (or (gethash name macros) (gethash name labels)) (err "Macro duplicate"))
                          (loop (when (null words) (err "Macro incomplete"))
                                (when (string= (car (car words)) "{") (pop words) (return))
                                (pop words))
                          (loop
                            (when (null words) (err "Macro incomplete"))
                            (let ((c (pop words)))
                              (cond ((and (string= (car c) "}") (= depth 0)) (return))
                                    ((string= (car c) "}") (decf depth))
                                    ((find #\{ (car c)) (incf depth)))
                              (push c body)))
                          (setf (gethash name macros) (nreverse body))))
                       ((char= (char w 0) #\@) (label! (subseq w 1) t))
                       ((char= (char w 0) #\&) (label! (scoped w) nil))
                       ((string= w "}")
                        (unless lambdas (err "Lambda unbalanced"))
                        (label! (lambda-name (pop lambdas)) nil))
                       ((char= (char w 0) #\#)
                        (let ((x (subseq w 1)))
                          (unless (and (uxn-hex-p x) (member (length x) '(2 4))) (err "Hexadecimal invalid"))
                          (byte! (if (= (length x) 4) #xa0 #x80))
                          (hex x)))
                       ((find (char w 0) "_-")
                        (ref! (subseq w 1) (char w 0) ptr) (byte! #xff))
                       ((find (char w 0) ",.")
                        (ref! (subseq w 1) (char w 0) (1+ ptr)) (byte! #x80) (byte! #xff))
                       ((find (char w 0) "=:")
                        (ref! (subseq w 1) #\= ptr) (short! #xffff))
                       ((char= (char w 0) #\;)
                        (ref! (subseq w 1) #\; (1+ ptr)) (byte! #xa0) (short! #xffff))
                       ((char= (char w 0) #\?)
                        (ref! (subseq w 1) #\? (1+ ptr)) (byte! #x20) (short! #xffff))
                       ((char= (char w 0) #\!)
                        (ref! (subseq w 1) #\! (1+ ptr)) (byte! #x40) (short! #xffff))
                       ((char= (char w 0) #\")
                        (loop for c across (subseq w 1) do (byte! (char-code c))))
                       ((char= (char w 0) #\~)
                        (let* ((inc (subseq w 1))
                               (p (if (and (plusp (length inc)) (char= (char inc 0) #\/)) inc
                                      (concatenate 'string (uxn-dir-of file) inc)))
                               (old-file file) (old-line line))
                          (setq file p)
                          (walk (uxn-words (uxn-file-text p)))
                          (setq file old-file line old-line)))
                       ((find (char w 0) "$|") (pad w))
                       ((or (string= w "[") (string= w "]")))
                       ((uxn-hex-p w) (hex w))
                       ((uxn-opcode w) (byte! (uxn-opcode w)))
                       ((gethash w macros) (walk (gethash w macros)))
                       (t (ref! w #\Space (1+ ptr)) (byte! #x60) (short! #xffff)))))))
        (walk (uxn-words text))
        (when (= len 0) (uxn-asm-error "Output empty: ~A" path))
        (dolist (r refs)
          (destructuring-bind (name rune at rline rfile rtoken) r
            (let ((a (gethash name labels)))
              (unless a (uxn-asm-error "Label unknown: ~A (~A), ~A:~D" name rtoken rfile rline))
              (case rune
                ((#\_ #\,)
                 (let ((rel (- a at 2)))
                   (unless (<= -128 rel 127)
                     (uxn-asm-error "Reference too far: ~A (~A), ~A:~D" name rtoken rfile rline))
                   (setf (aref data at) (logand rel #xff))))
                ((#\- #\.) (setf (aref data at) (logand a #xff)))
                ((#\= #\;) (setf (aref data at) (ldb (byte 8 8) a) (aref data (1+ at)) (logand a #xff)))
                (t (let ((rel (logand (- a at 2) #xffff)))
                     (setf (aref data at) (ash rel -8) (aref data (1+ at)) (logand rel #xff))))))))
        (values (subseq data #x100 (max len #x100))
                (mapcar (lambda (n) (cons n (gethash n labels))) (reverse order))))))

  (defun uxn-try-assemble (text)
    "(uxn-assemble TEXT), or nil and the error's message"
    (let* ((rom nil)
           (msg (let ((*uxn-asm-catch* t))
                  (catch 'uxn-asm-error (setq rom (uxn-assemble text)) nil))))
      (values rom msg)))

  (defun uxn-assemble-file (path)
    (uxn-assemble (uxn-file-text path) :path path))

  (defun uxn-write-rom (path rom)
    (with-open-file (f path :direction :output :element-type '(unsigned-byte 8) :if-exists :supersede)
      (loop for b across rom do (write-byte b f)))
    path)

  (defun uxn-disassemble (rom &key (origin #x100) labels)
    "the lines of ROM (bytes from ORIGIN): each instruction with its immediate bytes, LABELS' names
     ((name . address) ...) on lines of their own"
    (let ((out nil) (i 0) (n (length rom)))
      (loop
        (when (>= i n) (return))
        (let* ((a (+ origin i)) (op (aref rom i)) (k (uxn-length op))
               (imm (loop for j from 1 below k collect (if (< (+ i j) n) (aref rom (+ i j)) 0))))
          (dolist (l labels) (when (= (cdr l) a) (push (format nil "@~A" (car l)) out)))
          (push (format nil "~4,'0x  ~10A~A~{ ~2,'0x~}" a (format nil "~{~2,'0x~^ ~}" (cons op imm)) (uxn-op-name op) imm)
                out)
          (incf i k)))
      (nreverse out))))
