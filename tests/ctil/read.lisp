;;;; read.lisp - ctil's reader in Lisp (tools/ctil/src) against btil's reader
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each case is a text: the reader reads it into its form store, and this file prints the forms as btil's
;;;; prin1 prints what btil's reader reads (ctil --read), except where the two Lisps print differently: a
;;;; float as its IEEE bits, a character as its code. Symbols print as written (the reader does not intern
;;;; them), and #. as #.x (it is evaluated later). A failure prints btil's message.

(in-package :ctil)

(defun rdt-name (at len)
  (let ((s (make-string len)))
    (dotimes (i len s) (setf (char s i) (code-char (rd-pool-byte (+ at i)))))))

(defun rdt-plain-p (name)
  "NAME prints with no bars: btil's sym_needs_bars (tools/btil/src/print.c)"
  (let* ((start (if (and (> (length name) 0) (char= (char name 0) #\:)) 1 0))
         (body (subseq name start))
         (sign (if (and (> (length name) 0) (find (char name 0) "+-")) 1 0))
         (num (subseq name sign)))
    (not (or (= (length name) 0)
             (some (lambda (c) (or (lower-case-p c) (<= (char-code c) 32) (find c "()'\"`,;|\\#"))) body)
             (and (some #'digit-char-p num) (every (lambda (c) (or (digit-char-p c) (char= c #\.))) num))
             (string= name ".")))))

(defun rdt-sym-name (name)
  (if (rdt-plain-p name)
      name
      (with-output-to-string (s)
        (write-char #\| s)
        (loop for c across name do (when (or (char= c #\|) (char= c #\\)) (write-char #\\ s)) (write-char c s))
        (write-char #\| s))))

(defun rdt-big (o)
  "the integer of +f-big+ object O"
  (let ((v 0) (at (rd-a o)) (n (rd-b o)))
    (dotimes (i n) (setq v (+ v (ash (rd-limb (+ at i)) (* 32 i)))))
    (if (logbitp (- (* 32 n) 1) v) (- v (ash 1 (* 32 n))) v)))

(defun rdt-quote-prefix (o)
  "the prefix that prints (QUOTE x), (FUNCTION x), ... of the reader, NIL for other lists"
  (let ((op (rd-a o)) (rest (rd-b o)))
    (when (and (= (rd-kind op) +f-sym+) (= (rd-mark op) +m-cl+)
               (= (rd-kind rest) +f-cons+) (= (rd-kind (rd-b rest)) +f-nil+))
      (let ((name (rdt-name (rd-a op) (rd-b op))))
        (cond ((string= name "QUOTE") "'") ((string= name "FUNCTION") "#'")
              ((string= name "QUASIQUOTE") "`") ((string= name "UNQUOTE") ",")
              ((string= name "UNQUOTE-SPLICING") ",@"))))))

(defun rdt-print (o s)
  "object O on stream S, as prin1"
  (let ((k (rd-kind o)))
    (cond
      ((= k +f-nil+) (write-string "NIL" s))
      ((= k +f-int+) (format s "~D" (rd-iv o)))
      ((= k +f-big+) (format s "~D" (rdt-big o)))
      ((= k +f-float+)
       ;; the bits, which both Lisps print the same (their float printers differ)
       (format s "~A:~16,'0X" (if (= (rd-mark o) 1) "F64" "F32") (logand (rd-iv o) #xFFFFFFFFFFFFFFFF)))
      ((= k +f-char+) (format s "#\\U+~4,'0X" (rd-iv o)))
      ((= k +f-str+)
       (write-char #\" s)
       (dotimes (i (rd-b o))
         (let ((c (code-char (rd-pool-byte (+ (rd-a o) i)))))
           (when (or (char= c #\") (char= c #\\)) (write-char #\\ s))
           (write-char c s)))
       (write-char #\" s))
      ((= k +f-sym+)
       (let ((m (rd-mark o)) (name (rdt-sym-name (rdt-name (rd-a o) (rd-b o)))))
         (cond ((= m +m-keyword+) (write-char #\: s))
               ((= m +m-uninterned+) (write-string "#:" s))
               ((or (= m +m-external+) (= m +m-internal+))
                (write-string (rdt-sym-name (rdt-name (rd-pkp o) (rd-pkl o))) s)
                (write-string (if (= m +m-external+) ":" "::") s)))
         (write-string name s)))
      ((= k +f-vec+) (write-char #\# s) (rdt-print-list (rd-a o) s))
      ((= k +f-readeval+) (write-string "#." s) (rdt-print (rd-a o) s))
      ((= k +f-cons+)
       (let ((q (rdt-quote-prefix o)))
         (cond (q (write-string q s) (rdt-print (rd-a (rd-b o)) s))
               (t (rdt-print-list o s))))))))

(defun rdt-print-list (o s)
  (write-char #\( s)
  (loop with first = t
        while (= (rd-kind o) +f-cons+)
        do (unless first (write-char #\Space s))
           (rdt-print (rd-a o) s)
           (setq first nil o (rd-b o)))
  (unless (= (rd-kind o) +f-nil+)
    (write-string " . " s)
    (rdt-print o s))
  (write-char #\) s))

(defun rdt-read (text)
  "TEXT read: its forms printed, one a line, each with its line; or the failure"
  (rd-reset)
  (loop for c across text do (rd-text-byte (char-code c)))
  (rd-read-all)
  (dotimes (i (rd-ntop))
    (format t "~D: " (rd-line (rd-top i)))
    (rdt-print (rd-top i) *standard-output*)
    (terpri))
  (unless (= (rd-failed) 0)
    (format t "~D: read error: ~A~%" (rd-fail-line) (rdt-message (rd-failed) (rd-fail-arg)))))

(defun rdt-message (code arg)
  "btil's message of failure CODE (tools/btil/src/reader.c)"
  (if (= code +rd-err-missing+)
      (nth (- arg 1) '("missing object after dot" "missing object after #'" "missing object after '"
                       "missing object after `" "missing object after ,@" "missing object after ,"
                       "missing feature expression" "missing object after feature expression"
                       "missing object after #n=" "missing object after #."))
      (nth (- code 1)
           '("unterminated #| comment" "unterminated |symbol|" "\\ at end of input"
             "integer literal exceeds 511 bits" "dot context error" "ratios are not supported"
             "bad feature expression" "unterminated list" "dot at start of list" "more than one object after dot"
             "#\\ at end of input" "unknown character name" "bad radix" "bad digits for radix"
             "#= with no label number" "a #n= label defined twice" "## with no label number" "#n# with no #n= before it"
             "#n# inside its own #n= object: ctil reads no circular object" "unknown # dispatch" "unexpected )"
             "unterminated string" "missing object" "a capacity of the form store is full"))))

;; the features: btil's (tools/btil/src/main.c), CTIL only
(loop for c across "CTIL" do (rd-feature (char-code c)))
(rd-feature 0)

(defparameter *rdt-cases*
  '("(a b . c) #x1F #b-101 #o17 #36rZz \"s\\\"t\" #\\Space #\\a #\\( #\\NEWLINE :k #:g"
    "1.5d0 1.5 1e10 -0.0 1.0e-45 1.4e-45 3.4028235e38 0.1d0 2.5f0 1.0s0 1.0l0 1.e5 .5 -.5e-3"
    "4.9d-324 2.2250738585072014d-308 1.7976931348623157d308 1d400 1e39 0.0d0 123456789.123456789d0"
    "16777217.0 16777219.0 16777217.000001 1.00000005960464477539062500000000001 1.000000059604644775390625
9007199254740993d0 9007199254740995d0 9007199254740993.0000000001d0 -1.5e-46 7.0e-46 1e-400 1d-400 -1d999
1000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000.0d-50"
    "1. -7 +8 123456789012345678901234567890 -9223372036854775808 9223372036854775808 #xFFFFFFFFFFFFFFFF"
    "-123456789012345678901234567890 a.b 1+ +a - ... |aB| a\\b |a\\|b| foo\\:bar"
    "`(a ,b ,@c ,.d) #'f 'x '(1 . 2) (quote) (function f g)"
    "#+ctil 1 #-ctil 2 #+(or a ctil) 3 #+(and ctil (not ctil)) 4 #+(not x) 5 (a #+x b c) #-ctil (1 2)"
    "(#1=(x) #1#) #(1 (2) \"a\") #() ()"
    "; a comment
(a ; b
 c) #| x #| y |# z |# d
(e
 f)"
    "(f #.(+ 1 2) #+x #.y)"
    "pkg:name pkg::name |p q|:|r s| :|a b|"
    "(a" ")" "#|" "\"abc" "(a . b c)" "(. a)" "1/2" "#\\Bogus" "#z" "'" "(#1# a)" "#1=(a #1#)"
    "#1=a #1=b" "#36r!" "#99r1" "#'" "|ab" "\\"
    "1.1111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111"
    "11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111"))

(defun rdt-run ()
  (loop for c in *rdt-cases* for i from 0
        do (format t "case ~D~%" i)
           (rdt-read c)))

(rdt-run)
