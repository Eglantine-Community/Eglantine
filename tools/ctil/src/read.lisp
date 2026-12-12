;;;; read.lisp - the reader of ctil in Lisp: Common Lisp's standard syntax into the form store
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; btil's reader (tools/btil/src/reader.c), step for step, into the arrays of form.lisp: the same
;;;; syntax, the same errors, the same lines. What it cannot do before evaluation it keeps for a later
;;;; stage: a symbol as written (no package is looked up), and #. as a +f-readeval+ object. Every
;;;; function here is in the static subset. Bytes are ASCII codes: 10 newline, 40 (, 41 ), 59 ;, ...

(in-package :ctil)

;;; ---- characters -----------------------------------------------------------------------------

(defun rd-peek ()
  "the next byte, -1 at the end"
  (if (< (rds pos) (rds ntext)) (rds text (rds pos)) -1))

(defun rd-getc ()
  "the next byte, taken; -1 at the end"
  (let ((c (rd-peek)))
    (declare (type s32 c))
    (when (>= c 0)
      (setf (rds pos) (+ (rds pos) 1))
      (when (= c 10) (setf (rds line) (+ (rds line) 1))))
    c))

(defun rd-peek2 ()
  "the byte after the next, -1 at the end"
  (if (< (+ (rds pos) 1) (rds ntext)) (rds text (+ (rds pos) 1)) -1))

(defun rd-space-p (c)
  "C's isspace: space, tab, newline, vertical tab, form feed, return"
  (declare (type s32 c))
  (or (= c 32) (and (>= c 9) (<= c 13))))

(defun rd-term-p (c)
  "C ends a token"
  (declare (type s32 c))
  (or (= c -1) (rd-space-p c) (= c 40) (= c 41) (= c 39) (= c 34) (= c 59) (= c 96) (= c 44)))

(defun rd-upper (c)
  (declare (type s32 c))
  (if (and (>= c 97) (<= c 122)) (- c 32) c))

(defun rd-skip-ws ()
  "past spaces, ; comments and #| |# comments, which nest"
  (let ((more 1))
    (declare (type u32 more))
    (loop while (and (= more 1) (= (rds failed) 0))
          do (let ((c (rd-peek)))
               (declare (type s32 c))
               (cond ((rd-space-p c) (rd-getc))
                     ((= c 59) (let ((d (rd-getc)))
                                 (declare (type s32 d))
                                 (loop while (and (/= d -1) (/= d 10)) do (setq d (rd-getc)))))
                     ((and (= c 35) (= (rd-peek2) 124))
                      (rd-getc) (rd-getc)
                      (let ((depth 1))
                        (declare (type u32 depth))
                        (loop while (and (> depth 0) (= (rds failed) 0))
                              do (let ((d (rd-getc)))
                                   (declare (type s32 d))
                                   (cond ((= d -1) (rd-fail +rd-err-comment+ 0))
                                         ((and (= d 124) (= (rd-peek) 35)) (rd-getc) (setq depth (- depth 1)))
                                         ((and (= d 35) (= (rd-peek) 124)) (rd-getc) (setq depth (+ depth 1))))))))
                     (t (setq more 0)))))
    0))

;;; ---- tokens ---------------------------------------------------------------------------------

(defun rd-read-token ()
  "a token's bytes at the end of the pool (TOK-START to TOK-END): upper case but where | or \\ escape
   them; TOK-ESC 1 when one did"
  (setf (rds tok-start) (rds npool) (rds tok-esc) 0)
  (let ((more 1))
    (declare (type u32 more))
    (loop while (and (= more 1) (= (rds failed) 0))
          do (let ((c (rd-peek)))
               (declare (type s32 c))
               (cond ((= c 124)
                      (rd-getc)
                      (setf (rds tok-esc) 1)
                      (let ((in 1))
                        (declare (type u32 in))
                        (loop while (and (= in 1) (= (rds failed) 0))
                              do (let ((d (rd-getc)))
                                   (declare (type s32 d))
                                   (cond ((= d -1) (rd-fail +rd-err-bar+ 0))
                                         ((= d 124) (setq in 0))
                                         (t (when (= d 92) (setq d (rd-getc)))
                                            (rd-pool-add d)))))))
                     ((= c 92)
                      (rd-getc)
                      (setf (rds tok-esc) 1)
                      (let ((d (rd-getc)))
                        (declare (type s32 d))
                        (if (= d -1) (rd-fail +rd-err-escape+ 0) (rd-pool-add d))))
                     ((rd-term-p c) (setq more 0))
                     (t (rd-getc) (rd-pool-add (rd-upper c)))))))
  (setf (rds tok-end) (rds npool))
  0)

(defun rd-token-has (byte)
  "the place of BYTE's first copy in the token, -1 when it has none"
  (declare (type u32 byte))
  (let ((i (rds tok-start)) (r -1))
    (declare (type u32 i) (type s32 r))
    (loop while (and (< i (rds tok-end)) (< r 0))
          do (when (= (rds pool i) byte) (setq r i))
             (setq i (+ i 1)))
    r))

(defun rd-symbol (pkp pkl at len mark line)
  "a symbol: its package as written (PKP, PKL), its name (AT, LEN), its MARK"
  (declare (type u32 pkp pkl at len mark line))
  (let ((o (rd-new +f-sym+ at len line)))
    (declare (type u32 o))
    (setf (rds mark o) mark (rds pkp o) pkp (rds pkl o) pkl)
    o))

(defun rd-token-object (line)
  "the object of the token just read (btil's token_to_obj): a number, or a symbol as written"
  (declare (type u32 line))
  (let ((start (rds tok-start)) (end (rds tok-end)) (r 0) (done 0))
    (declare (type u32 start end r done))
    (cond
      ((= (rds suppress) 1) (setf (rds npool) start) (setq done 1)) ; a skipped form's tokens: NIL
      ((= (rds tok-esc) 0)
       (let ((k (rd-parse-int start end 10 line)))
         (declare (type s32 k))
         (cond ((>= k 0) (setf (rds npool) start) (setq r k done 1))
               ((= k -2) (rd-fail +rd-err-bits+ 0) (setq done 1))
               (t (let ((f (rd-parse-float start end line)))
                    (declare (type s32 f))
                    (cond ((>= f 0) (setf (rds npool) start) (setq r f done 1))
                          ((and (= (- end start) 1) (= (rds pool start) 46))
                           (rd-fail +rd-err-dot+ 0) (setq done 1))
                          ((and (>= (rd-token-has 47) 0) (> end start)
                                (>= (rds pool start) 48) (<= (rds pool start) 57))
                           (rd-fail +rd-err-ratio+ 0) (setq done 1)))))))))
    (when (= done 0)
      (let ((colon (if (= (rds tok-esc) 1) -1 (rd-token-has 58))))
        (declare (type s32 colon))
        (cond ((> colon (the s32 start))
               ;; PKG:NAME, PKG::NAME
               (let* ((dbl (if (and (< (+ colon 1) end) (= (rds pool (+ colon 1)) 58)) 1 0))
                      (rest (+ colon 1 dbl)))
                 (declare (type u32 dbl rest))
                 (setq r (rd-symbol start (- colon start) rest (- end rest)
                                    (if (= dbl 1) +m-internal+ +m-external+) line))))
              ((and (> end start) (= (rds pool start) 58))
               (setq r (rd-symbol 0 0 (+ start 1) (- end start 1) +m-keyword+ line)))
              (t (setq r (rd-symbol 0 0 start (- end start) +m-here+ line))))))
    r))

;;; ---- features -------------------------------------------------------------------------------

(defun rd-name-is-feature (at len)
  "the name AT, LEN is one of the features"
  (declare (type u32 at len))
  (let ((r 0))
    (declare (type u32 r))
    (dotimes (f (rds nfeat))
      (when (and (= r 0) (= (rds feat-len f) len))
        (let ((same 1))
          (declare (type u32 same))
          (dotimes (i len)
            (unless (= (rds fpool (+ (rds feat-pos f) i)) (rds pool (+ at i))) (setq same 0)))
          (setq r same))))
    r))

(defmacro rd-name-is (at len name)
  "the bytes AT, LEN of the pool are NAME, a string at build time"
  (let ((a (gensym)) (n (gensym)))
    `(let ((,a ,at) (,n ,len))
       (declare (type u32 ,a ,n))
       (and (= ,n ,(length name))
            ,@(loop for c across name for i from 0 collect `(= (rds pool (+ ,a ,i)) ,(char-code c)))))))

(defun rd-feature-true (e)
  "the feature expression E holds: a symbol in the features, or (NOT x), (AND x...), (OR x...)"
  (declare (type u32 e))
  (let ((k (rds kind e)) (r 0))
    (declare (type u32 k r))
    (cond ((= k +f-nil+) (setq r 0))
          ((= k +f-sym+) (setq r (rd-name-is-feature (rds a e) (rds b e))))
          ((and (= k +f-cons+) (= (rds kind (rds a e)) +f-sym+))
           (let ((op (rds a e)) (args (rds b e)))
             (declare (type u32 op args))
             (cond ((rd-name-is (rds a op) (rds b op) "NOT")
                    (setq r (if (= (rd-feature-true (if (= (rds kind args) +f-cons+) (rds a args) 0)) 1) 0 1)))
                   ((rd-name-is (rds a op) (rds b op) "AND")
                    (setq r 1)
                    (loop while (and (= (rds kind args) +f-cons+) (= r 1))
                          do (setq r (rd-feature-true (rds a args)) args (rds b args))))
                   ((rd-name-is (rds a op) (rds b op) "OR")
                    (loop while (and (= (rds kind args) +f-cons+) (= r 0))
                          do (setq r (rd-feature-true (rds a args)) args (rds b args))))
                   (t (rd-fail +rd-err-feature+ 0)))))
          (t (rd-fail +rd-err-feature+ 0)))
    r))

;;; ---- lists and objects ----------------------------------------------------------------------

(defun rd-req (after)
  "the next object, required: #+ and #- that skip theirs are passed over"
  (declare (type u32 after))
  (let ((k (read1)) (r 0))
    (declare (type u32 k r))
    (loop while (and (= k 2) (= (rds failed) 0))
          do (rd-skip-ws)
             (if (= (rd-peek) 41)
                 (rd-fail +rd-err-missing+ after)
                 (setq k (read1))))
    (cond ((/= (rds failed) 0))
          ((= k 0) (rd-fail +rd-err-missing+ after))
          (t (setq r (rds out))))
    r))

(defun rd-list2 (sym x line)
  "(SYM X), its first cons on LINE"
  (declare (type u32 sym x line))
  (rd-cons sym (rd-cons x 0 0) line))

(defun rd-read-list (close)
  "the rest of a list up to the byte CLOSE: its first cons, or 0"
  (declare (type u32 close))
  (let ((head 0) (tail 0) (more 1))
    (declare (type u32 head tail more))
    (loop while (and (= more 1) (= (rds failed) 0))
          do (rd-skip-ws)
             (let ((c (rd-peek)))
               (declare (type s32 c))
               (cond ((= (rds failed) 0)
                      (cond ((= c -1) (rd-fail +rd-err-list+ 0))
                            ((= c close) (rd-getc) (setq more 0))
                            ((and (= c 46) (< (+ (rds pos) 1) (rds ntext)) (rd-term-p (rd-peek2)))
                             (rd-getc)
                             (cond ((= tail 0) (rd-fail +rd-err-dot-start+ 0))
                                   (t (let ((x (rd-req +rd-after-dot+)))
                                        (declare (type u32 x))
                                        (setf (rds b tail) x))
                                      (rd-skip-ws)
                                      (unless (= (rd-getc) (the s32 close)) (rd-fail +rd-err-dot-more+ 0))
                                      (setq more 0))))
                            ((= (read1) 1)
                             (let ((cell (rd-cons (rds out) 0 (rds line))))
                               (declare (type u32 cell))
                               (if (= tail 0) (setq head cell) (setf (rds b tail) cell))
                               (setq tail cell))))))))
    head))

(defun rd-located (x line)
  "X, its first cons on LINE when it is a cons"
  (declare (type u32 x line))
  (when (= (rds kind x) +f-cons+) (setf (rds oline x) line))
  x)

(defun rd-label-find (n)
  "the place of label N in the labels of this form, -1 when it has none"
  (declare (type u32 n))
  (let ((r -1))
    (declare (type s32 r))
    (dotimes (i (rds nlabel))
      (when (= (rds label-n i) n) (setq r i)))
    r))

(defun rd-char-name (at len)
  "the code of the character name AT, LEN (upper case), -1 for none"
  (declare (type u32 at len))
  (cond ((rd-name-is at len "SPACE") 32) ((rd-name-is at len "NEWLINE") 10) ((rd-name-is at len "TAB") 9)
        ((rd-name-is at len "RETURN") 13) ((rd-name-is at len "LINEFEED") 10) ((rd-name-is at len "PAGE") 12)
        ((rd-name-is at len "BACKSPACE") 8) ((rd-name-is at len "RUBOUT") 127) ((rd-name-is at len "NUL") 0)
        ((rd-name-is at len "NULL") 0) ((rd-name-is at len "ESCAPE") 27) ((rd-name-is at len "BELL") 7)
        (t -1)))

(defun rd-dispatch (line)
  "the object after #: 1 with it in OUT, 0 when #+ or #- skipped it (btil's read_dispatch)"
  (declare (type u32 line))
  (let ((c (rd-getc)) (arg -1) (r 1))
    (declare (type s32 c arg) (type u32 r))
    (loop while (and (>= c 48) (<= c 57))
          do (setq arg (+ (if (< arg 0) 0 (* arg 10)) (- c 48)) c (rd-getc)))
    (let ((u (rd-upper c)))
      (declare (type s32 u))
      (cond
        ((= u 39)                                               ; #'
         (setf (rds out) (rd-located (rd-list2 +o-function+ (rd-req +rd-after-function+) line) line)))
        ((= u 92)                                               ; #\
         (let ((first (rd-getc)) (at (rds npool)))
           (declare (type s32 first) (type u32 at))
           (cond ((= first -1) (rd-fail +rd-err-char-end+ 0))
                 ((rd-term-p (rd-peek)) (setf (rds out) (rd-new +f-char+ 0 0 line) (rds iv (rds out)) first))
                 (t (rd-pool-add (rd-upper first))
                    (loop while (and (not (rd-term-p (rd-peek))) (< (- (rds npool) at) 63))
                          do (rd-pool-add (rd-upper (rd-getc))))
                    (let ((code (rd-char-name at (- (rds npool) at))))
                      (declare (type s32 code))
                      (setf (rds npool) at)
                      (if (< code 0)
                          (rd-fail +rd-err-char-name+ 0)
                          (setf (rds out) (rd-new +f-char+ 0 0 line) (rds iv (rds out)) code)))))))
        ((or (= u 88) (= u 66) (= u 79) (= u 82))               ; #x #b #o #nR
         (let ((radix (cond ((= u 88) 16) ((= u 66) 2) ((= u 79) 8) (t arg))))
           (declare (type s32 radix))
           (cond ((or (< radix 2) (> radix 36)) (rd-fail +rd-err-radix+ 0))
                 (t (rd-read-token)
                    (let ((k (rd-parse-int (rds tok-start) (rds tok-end) radix line)))
                      (declare (type s32 k))
                      (setf (rds npool) (rds tok-start))
                      (cond ((= k -2) (rd-fail +rd-err-bits+ 0))
                            ((or (< k 0) (= (rds tok-esc) 1)) (rd-fail +rd-err-digits+ 0))
                            (t (setf (rds out) k))))))))
        ((= u 40)                                               ; #(
         (let ((l (rd-read-list 41)))
           (declare (type u32 l))
           (setf (rds out) (rd-new +f-vec+ l 0 line))))
        ((= u 58)                                               ; #:
         (rd-read-token)
         (setf (rds out) (rd-symbol 0 0 (rds tok-start) (- (rds tok-end) (rds tok-start)) +m-uninterned+ line)))
        ((or (= u 43) (= u 45))                                 ; #+ #-
         (let* ((want (if (= u 43) 1 0)) (save (rds suppress))
                (fe (rd-req +rd-after-feature-expr+))
                (take (if (= (rds suppress) 1) 0 (if (= (rd-feature-true fe) want) 1 0))))
           (declare (type u32 want save fe take))
           (when (= take 0) (setf (rds suppress) 1))
           (let ((x (rd-req +rd-after-feature+)))
             (declare (type u32 x))
             (setf (rds suppress) save)
             (if (= take 1) (setf (rds out) x) (setq r 0)))))
        ((= u 61)                                               ; #n=
         (cond ((< arg 0) (rd-fail +rd-err-label-none+ 0))
               ((= (rds suppress) 1) (setf (rds out) (rd-req +rd-after-label+)))
               ((>= (rd-label-find arg) 0) (rd-fail +rd-err-label-twice+ 0))
               ((>= (rds nlabel) +rd-labels+) (rd-fail +rd-full+ +rd-cap-labels+))
               (t (let ((i (rds nlabel)))
                    (declare (type u32 i))
                    (setf (rds label-n i) arg (rds label-obj i) -1 (rds nlabel) (+ i 1))
                    (let ((x (rd-req +rd-after-label+)))
                      (declare (type u32 x))
                      (setf (rds label-obj i) x (rds out) x))))))
        ((= u 35)                                               ; #n#
         (cond ((< arg 0) (rd-fail +rd-err-ref-none+ 0))
               ((= (rds suppress) 1) (setf (rds out) 0))
               (t (let ((i (rd-label-find arg)))
                    (declare (type s32 i))
                    (cond ((< i 0) (rd-fail +rd-err-ref-unknown+ 0))
                          ((< (rds label-obj i) 0) (rd-fail +rd-err-ref-circular+ 0))
                          (t (setf (rds out) (rds label-obj i))))))))
        ((= u 46)                                               ; #.
         (let ((x (rd-req +rd-after-eval+)))
           (declare (type u32 x))
           (setf (rds out) (if (= (rds suppress) 1) 0 (rd-new +f-readeval+ x 0 line)))))
        (t (rd-fail +rd-err-dispatch+ 0))))
    r))

(defun rd-string (line)
  "the rest of a string after its \": its bytes in the pool, \\ escaping the next"
  (declare (type u32 line))
  (let ((at (rds npool)) (more 1))
    (declare (type u32 at more))
    (loop while (and (= more 1) (= (rds failed) 0))
          do (let ((c (rd-getc)))
               (declare (type s32 c))
               (cond ((= c -1) (rd-fail +rd-err-string+ 0))
                     ((= c 34) (setq more 0))
                     (t (when (= c 92) (setq c (rd-getc)))
                        (rd-pool-add c)))))
    (rd-new +f-str+ at (- (rds npool) at) line)))

(defun read1 ()
  "the next object, in OUT: 0 at the end of the text, 1 when read, 2 when #+ or #- skipped it"
  (rd-skip-ws)
  (let ((c (rd-peek)) (line (rds line)) (r 1))
    (declare (type s32 c) (type u32 line r))
    (cond ((/= (rds failed) 0) (setq r 0))
          ((= c -1) (setq r 0))
          ((= c 40) (rd-getc) (setf (rds out) (rd-located (rd-read-list 41) line)))
          ((= c 41) (rd-getc) (rd-fail +rd-err-close+ 0) (setq r 0))
          ((= c 39) (rd-getc)
           (setf (rds out) (rd-located (rd-list2 +o-quote+ (rd-req +rd-after-quote+) line) line)))
          ((= c 96) (rd-getc)
           (setf (rds out) (rd-located (rd-list2 +o-quasi+ (rd-req +rd-after-quasi+) line) line)))
          ((= c 44) (rd-getc)
           (if (or (= (rd-peek) 64) (= (rd-peek) 46))
               (progn (rd-getc)
                      (setf (rds out) (rd-located (rd-list2 +o-splice+ (rd-req +rd-after-splice+) line) line)))
               (setf (rds out) (rd-located (rd-list2 +o-unquote+ (rd-req +rd-after-unquote+) line) line))))
          ((= c 34) (rd-getc) (setf (rds out) (rd-string line)))
          ((= c 35) (rd-getc) (setq r (if (= (rd-dispatch line) 1) 1 2)))
          (t (rd-read-token) (setf (rds out) (rd-token-object line))))
    (if (/= (rds failed) 0) 0 r)))

;;; ---- the entry ------------------------------------------------------------------------------

(rd-entry rd-read-all "read_all" ()
  "every top-level form of the text, from its start (btil's read_file): their count, and RD-FAILED
   tells if the read stopped"
  (setf (rds pos) 0 (rds line) 1 (rds ntop) 0)
  (let ((more 1))
    (declare (type u32 more))
    (loop while (= more 1)
          do (rd-skip-ws)
             (setf (rds nlabel) 0)                    ; a label's scope: one form read from the top
             (cond ((or (/= (rds failed) 0) (>= (rds pos) (rds ntext))) (setq more 0))
                   (t (let ((k (read1)))
                        (declare (type u32 k))
                        (cond ((= k 1)
                               (cond ((>= (rds ntop) +rd-tops+) (rd-fail +rd-full+ +rd-cap-tops+) (setq more 0))
                                     (t (setf (rds top (rds ntop)) (rds out) (rds top-end (rds ntop)) (rds pos)
                                              (rds ntop) (+ (rds ntop) 1)))))
                              ((= k 0) (setq more 0))))))))
  (rds ntop))


;; the evaluator runs ctil's C of the entries of form.lisp and of this file from here on, when ctil was
;; built from these files
#+ctil (%engine 'ctilread)
