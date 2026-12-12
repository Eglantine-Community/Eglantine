;;;; saturn.lisp - HP's SASM manual's Saturn opcodes as src/isa/saturn/gen/opcodes.lisp
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Settings: doc (HP's "SASM.DOC", version 3.0.6, the Saturn assembler's manual of the HP Tools: facts only),
;;;; sha256 (its SHA-256), version (its version). It reads two parts of the manual, never its prose:
;;;;
;;;;   chapter 9, "Alphabetic Mnemonic List": one line for each mnemonic and modifier, its code (the
;;;;     nibbles in the order of their addresses) and "**" for an instruction "found in the HP 28 and
;;;;     HP 48 but not the HP 71";
;;;;   chapter 6, "Saturn Assembler Format and Mnemonics" (6.5 to 6.11): a mark "*" after a mnemonic
;;;;     is a "level 1" instruction (the 1LK7 and later), "**" a "level 2" one (the 1LR2).
;;;;
;;;; It writes one form for each code that the CPU decodes:
;;;;
;;;;   (defsatenc a=a+b/f "---- ---- ---- ---- ---- 0 fs:3 1010" :code "Aa0" :mnemonic "A=A+B" :mod "fs"
;;;;     :level 0 :nibbles 3 :aliases ("A=B+A fs"))
;;;;
;;;; The instruction word is the first 8 nibbles at the pc, the nibble at the pc in the low 4 bits; the string
;;;; is in definsn's notation, MSB first, the nibbles after the code not decoded (----). Each letter of a code
;;;; is a field: a (a field select 0-7, "0 fs:3"), b (8-F, "1 fs:3"), f (0-7 or F, "fs:4"), n and h (a value,
;;;; "n:4" for each nibble), m (a value less 1, "m:4"), y (a reference, "y:4" for each nibble). A run of one
;;;; letter is one field, its first nibble the least significant, as the Saturn reads a constant ("Loading
;;;; Data from Memory"). LC(m) and LA(m) are one form each, their length nibble a field c: "3c" and "8082c",
;;;; then c+1 nibbles of data, which :load names (the body reads them).
;;;;
;;;; A code that a more general code covers (RTNC 400 is GOC 4yy with yy = 00, CLRHST 82F is HS=0 82n) is an
;;;; alias of that code, listed in its :aliases with the code; so is a second mnemonic of the same code.
;;;; Pseudo-ops (a code that does not start with a fixed nibble: CON, REL, NIBHEX, GOYES ...) are not read,
;;;; and a line indented past the mnemonic's column continues a comment.
;;;; A line that this reader does not understand stops the run.

(in-package :isagen)

(defun sat-lines (doc)
  (mapcar (lambda (l) (string-right-trim '(#\Return #\Space #\Tab) l)) (file-lines doc)))

(defun sat-tokens (line)
  (split line (format nil " ~C" #\Tab)))

(defun sat-level1 (lines)
  "the mnemonics that chapter 6 marks \"*\" (level 1)"
  (let ((on nil) (out nil))
    (dolist (l lines (nreverse out))
      (let ((tl (trim l)))
        (cond ((prefixp "6.5  Jump Instructions" tl) (setq on t))
              ((prefixp "6.12  Pseudo-Op Instructions" tl) (setq on nil))
              (on (let ((tk (sat-tokens tl)))
                    (when (and (cdr tk) (or (string= (second tk) "*")
                                            (and (cddr tk) (string= (third tk) "*"))))
                      (push (first tk) out)))))))))

(defun sat-col (line from to)
  "the trimmed text of LINE from column FROM below TO"
  (if (<= (length line) from) "" (trim (subseq line from (min to (length line))))))

(defun sat-table (lines)
  "chapter 9's lines: (mnemonic modifier code star) for each, in order"
  (let ((state 0) (out nil))
    (dolist (l lines)
      (case state
        (0 (when (prefixp "9.  Alphabetic Mnemonic List" (trim l)) (setq state 1)))
        (1 (when (prefixp "Instruction     Code    Comments" (trim l)) (setq state 2)))
        (2 (cond ((prefixp "10.  Error Messages" (trim l)) (setq state 3))
                 ((zerop (length (trim l))))
                 ((prefixp "Page " (trim l)))
                 ((prefixp "        " l))          ; a comment's next line
                 ((not (and (> (length l) 23) (string= (subseq l 0 7) "       ")
                            (char/= (char l 7) #\Space)))
                  (die "chapter 9: a line that is not mnemonic, modifier and code: ~S" l))
                 (t (let* ((mn (sat-col l 7 15)) (md (sat-col l 15 23))
                           (rest (sat-tokens (subseq l 23)))
                           (code (or (first rest) "")))
                      (when (find #\Space mn) (die "chapter 9: a mnemonic past its column: ~S" l))
                      (push (list mn md code (and (cdr rest) (string= (second rest) "**"))) out)))))))
    (unless (= state 3) (die "~A: no chapter 9 with its table, or no chapter 10 after it" (need-setting "doc")))
    (nreverse out)))

(defun sat-hex-p (c) (and (digit-char-p c 16) (or (digit-char-p c) (upper-case-p c))))

(defun sat-nibbles (mn code)
  "CODE as a list of items, one for each nibble: 0-15 (fixed) or a field letter"
  (map 'list (lambda (c)
               (cond ((sat-hex-p c) (digit-char-p c 16))
                     ((find c "abfnmyhc") (if (char= c #\h) #\n c))
                     (t (die "~A: the code ~A has the letter ~C, no field of this reader" mn code c))))
       code))

(defun sat-range (x)
  "the nibble values that item X matches, as a list"
  (cond ((integerp x) (list x))
        ((char= x #\a) (loop for i below 8 collect i))
        ((char= x #\b) (loop for i from 8 below 16 collect i))
        ((char= x #\f) (append (loop for i below 8 collect i) (list 15)))
        (t (loop for i below 16 collect i))))

(defun sat-covers-p (q p)
  "does every word that code P (items) matches match code Q: Q no longer than P, each nibble of Q
   matching all that P's nibble can be"
  (and (<= (length q) (length p))
       (loop for x in q for y in p
             always (if (and (characterp x) (characterp y) (find x "nmyc") (find y "nmyc"))
                        t
                        (subsetp (sat-range y) (sat-range x))))))

(defun sat-load-code (mn code)
  "LC(k) and LA(k): their code with the length nibble c and no data"
  (let* ((lc (prefixp "LC(" mn))
         (pre (if lc "3" "8082"))
         (k (parse-integer mn :start 3 :end (position #\) mn))))
    (unless (and (prefixp pre code) (= (length code) (+ (length pre) 1 k))
                 (eql (digit-char-p (char code (length pre)) 16) (1- k))
                 (every (lambda (c) (char= c #\n)) (subseq code (1+ (length pre)))))
      (die "~A: the code ~A is not ~A, k-1, then k nibbles n" mn code pre))
    (concatenate 'string pre "c")))

(defun sat-encoding (mn items)
  "ITEMS (nibble 0 first) as definsn's string, MSB first, in an 8-nibble word"
  (when (> (length items) 8) (die "~A: ~D nibbles, more than the 8 of the word" mn (length items)))
  (let ((pieces nil) (i 0) (n (length items)) (seen nil))
    ;; runs from nibble 0 up; each run is one piece, pushed so that the last is first
    (loop while (< i n)
          do (let ((x (nth i items)))
               (if (integerp x)
                   (progn (push (format nil "~4,'0B" x) pieces) (incf i))
                   (let ((j i))
                     (loop while (and (< j n) (eql (nth j items) x)) do (incf j))
                     (when (member x seen) (die "~A: the letter ~C in two places of its code" mn x))
                     (push x seen)
                     (push (case x
                             (#\a "0 fs:3") (#\b "1 fs:3") (#\f "fs:4") (#\m "m:4") (#\c "c:4")
                             (#\n (format nil "n:~D" (* 4 (- j i))))
                             (#\y (format nil "y:~D" (* 4 (- j i)))))
                           pieces)
                     (when (and (find x "abfmc") (/= (- j i) 1))
                       (die "~A: ~D nibbles of the one-nibble field ~C" mn (- j i) x))
                     (setq i j)))))
    (format nil "~{~A~^ ~}" (append (loop repeat (- 8 n) collect "----") pieces))))

(defun sat-name (mn md)
  "the name of the form: the mnemonic, and the modifier's class"
  (let* ((suffix (cond ((string= md "A") "/A") ((string= md "B") "/B") ((string= md "W") "/W")
                       ((or (string= md "fs") (string= md "rfs,d")) "/F") ((string= md "d") "/N") (t "")))
         (name (string-upcase (concatenate 'string mn suffix))))
    (if (or (find #\( name) (find #\) name)) (concatenate 'string "|" name "|") name)))

(defun sat-string (s)
  (with-output-to-string (o)
    (write-char #\" o)
    (loop for c across s do (when (find c "\"\\") (write-char #\\ o)) (write-char c o))
    (write-char #\" o)))

(defun saturn ()
  (let* ((doc (need-setting "doc"))
         (sha (need-setting "sha256"))
         (version (need-setting "version"))
         (lines (sat-lines doc))
         (level1 (sat-level1 lines))
         (rows nil))
    (unless (and (member "PC=(A)" level1 :test #'string=) (member "RSI" level1 :test #'string=))
      (die "~A: chapter 6 marks no PC=(A) and RSI as level 1 (*): ~S" doc level1))
    ;; the rows that code an instruction: (mnemonic modifier code level items load)
    (let ((loads nil))
      (dolist (r (sat-table lines))
        (destructuring-bind (mn md code star) r
          (when (and (plusp (length code)) (sat-hex-p (char code 0)))
            (let* ((load (or (prefixp "LC(" mn) (prefixp "LA(" mn)))
                   (code (if load (sat-load-code mn code) code))
                   (mn (if load (subseq mn 0 2) mn))
                   (md (if load "" md))
                   (level (cond ((member mn level1 :test #'string=) 1) (star 2) (t 0))))
              (unless (and load (member mn loads :test #'string=))
                (when load (push mn loads))
                (push (list mn md code level (sat-nibbles mn code) load) rows)))))))
    (setq rows (nreverse rows))
    ;; each row covered by another (or the same code, earlier) is that one's alias
    (let* ((n (length rows))
           (v (make-array n :initial-contents rows))
           (root (make-array n :initial-element nil)))
      (dotimes (i n)
        (dotimes (j n)
          (when (and (/= i j) (null (aref root i)))
            (let ((p (fifth (aref v i))) (q (fifth (aref v j))))
              (when (and (sat-covers-p q p) (or (not (sat-covers-p p q)) (< j i)))
                (setf (aref root i) j))))))
      (dotimes (i n)
        (loop while (aref root i)
              do (let ((r (aref root i)))
                   (if (aref root r) (setf (aref root i) (aref root r)) (return)))))
      (emit-line ";;;; opcodes.lisp - the Saturn's encodings (generated, do not edit).")
      (emit-line ";;;; SPDX-License-Identifier: GPL-3.0-or-later")
      (emit-line ";;;;")
      (emit-line ";;;; GENERATED by tools/isagen (saturn.lisp) from HP's \"SASM.DOC\" [SASM], the Saturn assembler's")
      (emit ";;;; manual, version ~A, whose SHA-256 is~%;;;; ~A.~%" version sha)
      (emit-line ";;;; Facts only: chapter 9's codes and its \"**\" (HP 28 and HP 48), chapter 6's \"*\" (level 1).")
      (emit-line ";;;; The semantics are written by hand (src/isa/saturn/sem.lisp).")
      (emit-line ";;;; Do not edit: build with -DXSPE_REGEN=ON and run the target saturn-regen.")
      (emit-line)
      (emit-line "(in-package :isa.saturn)")
      (emit-line)
      (let ((names nil) (kept 0))
        (dotimes (i n)
          (unless (aref root i)
            (destructuring-bind (mn md code level items load) (aref v i)
              (let ((name (sat-name mn md))
                    (aliases (loop for k below n
                                   when (eql (aref root k) i)
                                     collect (destructuring-bind (amn amd acode &rest x) (aref v k)
                                               (declare (ignore x))
                                               (format nil "~A~:[ ~A~;~*~] ~A" amn (string= amd "") amd acode)))))
                (when (member name names :test #'string=) (die "two forms named ~A" name))
                (push name names)
                (incf kept)
                (emit "(defsatenc ~A ~A~%  :code ~A :mnemonic ~A :mod ~A :level ~D :nibbles ~D~:[~; :load t~]"
                      name (sat-string (sat-encoding mn items)) (sat-string code) (sat-string mn) (sat-string md)
                      level (length items) load)
                (when aliases
                  (emit "~%  :aliases (~{~A~^ ~})" (mapcar #'sat-string aliases)))
                (emit-line ")")))))
        (emit "~%;;; ~D codes, ~D rows of chapter 9 read~%" kept n)
        (when (< kept 200) (die "~A gives ~D codes: not HP's SASM.DOC" doc kept))))))

(saturn)
