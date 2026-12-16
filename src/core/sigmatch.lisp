;;;; sigmatch.lisp - signature matching: the code patterns of hooked functions, found by one built tree.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A hook installed :via :match (src/core/hook.lisp) has no symbol and no
;;;; import: its site is found by the function's code, a :pattern of
;;;; instructions (libultra's functions in an N64 game, linked statically
;;;; and stripped). The ISA writes a pattern in its own terms (src/isa/mips:
;;;; MIPS-SIGPAT, assembly text with `_` for any operand and `%name` for a
;;;; captured one); core takes what it gives, one element for each
;;;; instruction word of WORD-BYTES bytes:
;;;;
;;;;   (VALUE MASK)            the word's bits under MASK are VALUE's
;;;;   (VALUE MASK CAPS)       and CAPS ((NAME SHIFT WIDTH) ...): fields that
;;;;                           must be equal wherever a pattern names NAME
;;;;
;;;; a wildcard word being (0 0). Raw hex (SIGMATCH-HEX: "27BDFF??", a `?`
;;;; for a nibble of any value) is the form for an ISA with no assembler.
;;;;
;;;; SIGMATCH-INSNS writes a pattern in the terms of any ISA's description,
;;;; with no assembler of its own (DEFSIGMATCH-ISA makes a matcher of such
;;;; patterns). Each element is
;;;;
;;;;   (NAME FIELD VALUE ...)  an instruction: NAME the ISA's DEFINSN, each
;;;;                           FIELD a field of its encoding, VALUE the
;;;;                           field's bits (a negative one its two's
;;;;                           complement), `_` any value (as a field not
;;;;                           named) or `%name` a captured one
;;;;   *  (* N)  WORD          a word of any value, N of them, a raw word
;;;;
;;;; the word's mask the encoding's fixed bits and the fields given. One
;;;; element is one instruction word, so the ISA's encodings are one unit of
;;;; at most 32 bits (A64, PowerPC, MIPS, A32's ARM state, the SPU); an ISA
;;;; whose instructions are several units or a normalised word (an
;;;; :encoder: x86, Thumb) is refused. A word matches by those bits alone:
;;;; where the ISA decodes some of them as another instruction (a more
;;;; specific encoding), the pattern matches those too, as an assembler's
;;;; pattern does. DEFSIGMATCH-ISA's option :decoder D (the ISA's
;;;; DEFINE-DECODER, (D word) -> the index of the word's instruction) drops
;;;; them: a hit's words then decode as the instructions its elements name,
;;;; as the decoder reads them (A64's REV with its opc bit free also
;;;; matches REV32's words, a vector shift with immh free the modified
;;;; immediates'). The decoder runs last, on a candidate whose masked words
;;;; and captures all matched, once for each instruction element.
;;;;
;;;; At transpile time SIGMATCH-TREE builds one decision tree over all the
;;;; patterns of a set: each node tests the word at an offset from the
;;;; position under the mask every remaining pattern cares about there, and
;;;; branches on its value; the node's test is the one that splits the
;;;; remaining patterns into the most groups, a pattern that does not care
;;;; about those bits going down every branch (and the default). A leaf
;;;; holds the patterns left; each is then checked whole, its captures last.
;;;; The tree, the patterns' words and their captures become constant
;;;; arrays, walked by one small scanner (SIGMATCH-FORMS) at the aligned
;;;; positions of a code segment: the work at a position is the tree's depth
;;;; and the leaf's checks, whatever the number of patterns.
;;;;
;;;; The scanner then skips the positions where no pattern can start, by
;;;; the word the root read, as Horspool's shift does for one string
;;;; [HORSPOOL80]: once the word at the root's offset O has key K under the
;;;; root's mask M, a pattern can start T positions further (1 <= T <= O)
;;;; only if its word O - T has key K under M, or does not care about all
;;;; of M's bits, or does not exist (the pattern ends before it). At T = O + 1
;;;; the word lies before the pattern's start, so a pattern can always start
;;;; there. SIGMATCH-SHIFTS gives, for each key some pattern's word has,
;;;; the least such T, and the CAP for every other key: no position a shift
;;;; passes over can hold a hit. Aho-Corasick's failure links would read
;;;; each word once (a deterministic automaton over masked words, whose
;;;; states are sets of pattern prefixes), but the tree already reads about
;;;; one word a position (1.03 to 1.28 on 200000 words of A64 code with 16
;;;; and 64 patterns made from its function starts); the shift reads 0.54
;;;; and 0.39 there.
;;;;
;;;; (NAME-SCAN BASE BYTES MODE): MODE 0 is the tree with the shifts; 1
;;;; checks every pattern at every position and 2 walks the tree at every
;;;; position (the tests compare the three).

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun sigmatch-hex (text)
    "the (VALUE MASK) of the hex word TEXT, a ? for a nibble of any value"
    (let ((v 0) (m 0))
      (loop for c across text
            do (setq v (* v 16) m (* m 16))
               (unless (char= c #\?)
                 (setq v (+ v (digit-char-p c 16)) m (+ m 15))))
      (list v m)))

  (defun sigmatch-insn-word (isa info x)
    "the (VALUE MASK [CAPS]) of the instruction element X, (NAME FIELD VALUE ...), of ISA (INFO its description);
     second value the instruction"
    (let* ((name (car x)) (plist (cdr x))
           (insn (find (symbol-name name) (isa-insns info) :key (lambda (i) (symbol-name (insn-name i)))
                       :test #'string=)))
      (unless insn (error "sigmatch-insns: ~(~A~) has no instruction ~(~A~)" isa name))
      (unless (evenp (length plist))
        (error "sigmatch-insns: ~(~A~)'s fields ~S are not FIELD VALUE pairs" name plist))
      (let ((value (insn-match insn)) (mask (insn-mask insn)) (caps nil) (seen nil))
        (loop for (f v) on plist by #'cddr
              do (let ((fd (and (symbolp f)
                                (find (symbol-name f) (insn-fields insn) :key (lambda (d) (symbol-name (first d)))
                                      :test #'string=))))
                   (unless fd
                     (error "sigmatch-insns: ~(~A~) has no field ~(~A~); its fields: ~{~(~A~)~^ ~}"
                            name f (mapcar #'first (insn-fields insn))))
                   (when (member (first fd) seen)
                     (error "sigmatch-insns: ~(~A~)'s field ~(~A~) given twice in ~S" name f x))
                   (push (first fd) seen)
                   (let ((pos (second fd)) (width (third fd)))
                     (cond ((and (symbolp v) (string= (symbol-name v) "_")))
                           ((and (symbolp v) (> (length (symbol-name v)) 1) (char= (char (symbol-name v) 0) #\%))
                            (push (list (intern (subseq (symbol-name v) 1) :keyword) pos width) caps))
                           ((and (integerp v) (<= (- (ash 1 (1- width))) v (1- (ash 1 width))))
                            (setq value (dpb v (byte width pos) value)
                                  mask (logior mask (ash (1- (ash 1 width)) pos))))
                           (t (error "sigmatch-insns: ~(~A~)'s field ~(~A~) is ~D bits; ~S is no value of it ~
                                      (an integer from ~D to ~D, _ or %NAME)"
                                     name f width v (- (ash 1 (1- width))) (1- (ash 1 width))))))))
        (values (if caps (list value mask (reverse caps)) (list value mask)) insn))))

  (defun sigmatch-insns (isa pattern)
    "the words of PATTERN, a list of elements in the terms of ISA's description (the header's), for a matcher;
     second value, for each word, 1 + the index (DEFINE-DECODER's) of the instruction its element names, 0 for a
     word of any value or a raw word"
    (let* ((info (find-isa isa)) (bits (isa-word-bits info)) (ones (1- (ash 1 bits))) (words nil) (wants nil))
      (when (or (isa-encoder info) (/= bits (isa-width info)) (> bits 32) (/= (mod bits 8) 0))
        (error "sigmatch-insns: ~(~A~)'s encodings are ~D-bit words in ~D-bit units~:[~;, through an encoder~]; ~
                a pattern element is one unit of 8, 16, 24 or 32 bits"
               isa bits (isa-width info) (isa-encoder info)))
      (flet ((star-p (s) (and (symbolp s) (string= (symbol-name s) "*")))
             (put (w want) (push w words) (push want wants)))
        (dolist (x pattern)
          (cond ((star-p x) (put (list 0 0) 0))
                ((and (consp x) (star-p (car x)))
                 (unless (and (integerp (second x)) (> (second x) 0) (null (cddr x)))
                   (error "sigmatch-insns: ~S is no (* N), N words of any value" x))
                 (loop repeat (second x) do (put (list 0 0) 0)))
                ((integerp x)
                 (unless (<= 0 x ones)
                   (error "sigmatch-insns: the word ~S is not ~D bits (0 to ~D)" x bits ones))
                 (put (list x ones) 0))
                ((and (consp x) (symbolp (car x)))
                 (multiple-value-bind (w insn) (sigmatch-insn-word isa info x)
                   (put w (+ (insn-index insn) 1))))
                (t (error "sigmatch-insns: ~S is no element of a pattern of ~(~A~): (NAME FIELD VALUE ...), ~
                           *, (* N) or a word" x isa)))))
      (values (reverse words) (reverse wants))))

  (defun sigmatch-isa-options (args)
    "DEFSIGMATCH-ISA's options before its patterns in ARGS: (values decoder patterns), DECODER nil when none"
    (let ((decoder nil))
      (loop while (keywordp (car args))
            do (let ((k (pop args)))
                 (unless (string= (symbol-name k) "DECODER")
                   (error "defsigmatch-isa: no option ~(~S~); the options: :decoder" k))
                 (when decoder
                   (error "defsigmatch-isa: :decoder given twice (~(~S~), then ~(~S~))" decoder (car args)))
                 (unless (and (car args) (symbolp (car args)) (not (keywordp (car args))))
                   (error "defsigmatch-isa: :decoder ~S is no function name; give the ISA's DEFINE-DECODER, ~
                           (NAME insn) -> the index of its instruction" (car args)))
                 (setq decoder (pop args))))
      (values decoder args)))

  (defun sigmatch-word (pat k)
    "the (VALUE MASK) of word K of PAT, (0 0) past its end"
    (let ((w (nth k pat))) (if w (list (first w) (second w)) (list 0 0))))

  (defun sigmatch-split (cands pats off)
    "the test at word OFF for the candidate indices CANDS: (values mask groups shared), GROUPS
     ((key . indices) ...) of the candidates keyed by the bits all of them that care give, SHARED those
     that do not give them all (they go down every branch)"
    (let ((m nil))
      (dolist (c cands)
        (let ((mk (second (sigmatch-word (nth c pats) off))))
          (unless (= mk 0) (setq m (if m (logand m mk) mk)))))
      (if (or (null m) (= m 0))
          (values 0 nil cands)
          (let ((groups nil) (shared nil))
            (dolist (c cands)
              (let ((w (sigmatch-word (nth c pats) off)))
                (if (= (logand (second w) m) m)
                    (let* ((key (logand (first w) m)) (g (assoc key groups)))
                      (if g (push c (cdr g)) (push (list key c) groups)))
                    (push c shared))))
            (values m (mapcar (lambda (g) (cons (car g) (reverse (cdr g)))) groups) (reverse shared))))))

  (defun sigmatch-tree (pats cands used)
    "the tree for the candidate indices CANDS of PATS: (:leaf indices) or (:node off mask ((key . child) ...)
     default); USED the offsets tested on the way down"
    (let ((best nil) (best-score 0) (maxlen (reduce #'max (mapcar (lambda (c) (length (nth c pats))) cands)
                                                     :initial-value 0)))
      (when (> (length cands) 1)
        (dotimes (off maxlen)
          (unless (member off used)
            (multiple-value-bind (m groups shared) (sigmatch-split cands pats off)
              (let ((score (- (length groups) (* 2 (length shared)))))
                (when (and (/= m 0) (> (length groups) 1) (> score best-score))
                  (setq best (list off m groups shared) best-score score)))))))
      ;; one pattern: test its first cared-for word anyway, so a leaf is reached only by a near match
      (when (and (null best) (= (length cands) 1))
        (let ((p (nth (first cands) pats)))
          (dotimes (off (length p))
            (when (and (null best) (not (member off used)) (/= (second (nth off p)) 0))
              (setq best (list off (second (nth off p)) (list (cons (logand (first (nth off p)) (second (nth off p))) cands)) nil))))))
      (if (null best)
          (list :leaf cands)
          (destructuring-bind (off m groups shared) best
            (list :node off m
                  (mapcar (lambda (g) (cons (car g) (sigmatch-tree pats (append (cdr g) shared) (cons off used))))
                          (sort (copy-list groups) #'< :key #'car))
                  (if shared (sigmatch-tree pats shared (cons off used)) (list :leaf nil)))))))

  (defun sigmatch-flatten (tree)
    "the tree's arrays: (values nodes edges leaves), NODES (off mask first nedges default lfirst nleaf) by index"
    (let ((nodes nil) (edges nil) (leaves nil) (n 0))
      (labels ((walk (tr)
                 (let ((i n))
                   (incf n)
                   (push (list i) nodes)
                   (if (eq (first tr) :leaf)
                       (let ((lf (length leaves)))
                         (setq leaves (append leaves (second tr)))
                         (setf (cdr (assoc i nodes)) (list 0 0 0 0 0 lf (length (second tr)))))
                       (destructuring-bind (off m kids default) (rest tr)
                         (let ((ef (length edges)) (slots (mapcar (lambda (k) (list (car k) 0)) kids)))
                           (setq edges (append edges slots))
                           (loop for k in kids for s in slots do (setf (second s) (walk (cdr k))))
                           (let ((d (walk default)))
                             (setf (cdr (assoc i nodes)) (list off m ef (length kids) d 0 0))))))
                   i)))
        (walk tree))
      (values (mapcar #'cdr (sort nodes #'< :key #'car)) edges leaves)))

  (defun sigmatch-shifts (pats tree)
    "the shifts after the root of TREE read its word (the header): (values ((key . shift) ...) cap), the
     keys in order, each with the least shift at which a pattern of PATS can start, below CAP; CAP that of
     every other key; (values nil 1) when the root reads no word"
    (if (eq (first tree) :leaf)
        (values nil 1)
        (let* ((o (second tree)) (m (third tree)) (cap (+ o 1)) (table nil))
          (dolist (q pats)
            (loop for tt from 1 to o
                  do (let ((w (nth (- o tt) q)))
                       (if (or (null w) (/= (logand (second w) m) m))
                           (setq cap (min cap tt))
                           (let* ((k (logand (first w) m)) (e (assoc k table)))
                             (if e (setf (cdr e) (min (cdr e) tt)) (push (cons k tt) table)))))))
          (values (sort (remove-if (lambda (e) (>= (cdr e) cap)) table) #'< :key #'car) cap))))

  (defun sigmatch-forms (name read word-bytes pats max-hits &optional decoder wants)
    "the forms of the matcher NAME over PATS (each a list of words as above): its constant arrays, its
     results (*NAME-HITS*, *NAME-HIT-PAT*, *NAME-HIT-ADDR*, at most MAX-HITS) and (NAME-SCAN BASE BYTES MODE)
     -> the number of hits, (READ ADDR) reading the word at ADDR. With DECODER, (DECODER word) -> an
     instruction's index or -1, a hit's word K of pattern P also decodes as the instruction (nth K (nth P
     WANTS)) - 1 names, 0 there for any"
    (when (and decoder (not (and (= (length wants) (length pats))
                                 (every (lambda (w p) (= (length w) (length p))) wants pats))))
      (error "sigmatch-forms: ~(~A~)'s decoder ~(~A~) needs an instruction (or 0) for each word: ~D patterns of ~
              ~{~D~^, ~} words, wants for ~D of ~{~D~^, ~}"
             name decoder (length pats) (mapcar #'length pats) (length wants) (mapcar #'length wants)))
    (flet ((sym (fmt) (intern (format nil fmt (symbol-name name)))))
      (multiple-value-bind (nodes edges leaves shifts cap)
          (let ((tree (sigmatch-tree pats (loop for i below (length pats) collect i) nil)))
            (multiple-value-bind (nodes edges leaves) (sigmatch-flatten tree)
              (multiple-value-bind (shifts cap) (sigmatch-shifts pats tree)
                (values nodes edges leaves shifts cap))))
        (let* ((pfirst (let ((a 0)) (mapcar (lambda (p) (prog1 a (incf a (length p)))) pats)))
               (pwords (apply #'append pats))
               (caps (loop for p in pats for pix from 0
                           append (loop for w in p for k from 0
                                        append (mapcar (lambda (c) (list pix k (second c) (third c) (first c))) (third w)))))
               (groups (remove-duplicates (mapcar (lambda (c) (list (first c) (fifth c))) caps) :test #'equal))
               (u32s (lambda (l) `(make-array ,(max 1 (length l)) :element-type '(unsigned-byte 32)
                                              :initial-contents ',(or l '(0)))))
               (hits (sym "*~A-HITS*")) (hpat (sym "*~A-HIT-PAT*")) (haddr (sym "*~A-HIT-ADDR*"))
               (n-off (sym "+~A-NODE-OFF+")) (n-mask (sym "+~A-NODE-MASK+")) (n-ef (sym "+~A-NODE-EDGE+"))
               (n-ne (sym "+~A-NODE-NEDGE+")) (n-def (sym "+~A-NODE-DEFAULT+")) (n-lf (sym "+~A-NODE-LEAF+"))
               (n-nl (sym "+~A-NODE-NLEAF+")) (e-key (sym "+~A-EDGE-KEY+")) (e-to (sym "+~A-EDGE-TO+"))
               (l-pat (sym "+~A-LEAF-PAT+")) (p-first (sym "+~A-PAT-FIRST+")) (p-len (sym "+~A-PAT-LEN+"))
               (w-val (sym "+~A-WORD-VALUE+")) (w-mask (sym "+~A-WORD-MASK+")) (w-insn (sym "+~A-WORD-INSN+"))
               (s-key (sym "+~A-SHIFT-KEY+")) (s-by (sym "+~A-SHIFT-BY+"))
               (check (sym "~A-CHECK")) (scan (sym "~A-SCAN")))
          `(progn
             (declaim ,@(mapcar (lambda (v l) `(type (simple-array (unsigned-byte 32) (,(max 1 (length l)))) ,v))
                                (list n-off n-mask n-ef n-ne n-def n-lf n-nl e-key e-to l-pat p-first p-len w-val w-mask
                                      s-key s-by)
                                (list nodes nodes nodes nodes nodes nodes nodes edges edges leaves pats pats pwords pwords
                                      shifts shifts))
                      ,@(when decoder `((type (simple-array (unsigned-byte 32) (,(max 1 (length pwords)))) ,w-insn)))
                      (type (unsigned-byte 32) ,hits)
                      (type (simple-array (unsigned-byte 32) (,max-hits)) ,hpat)
                      (type (simple-array (unsigned-byte 64) (,max-hits)) ,haddr))
             (defparameter ,n-off ,(funcall u32s (mapcar #'first nodes)))
             (defparameter ,n-mask ,(funcall u32s (mapcar #'second nodes)))
             (defparameter ,n-ef ,(funcall u32s (mapcar #'third nodes)))
             (defparameter ,n-ne ,(funcall u32s (mapcar #'fourth nodes)))
             (defparameter ,n-def ,(funcall u32s (mapcar #'fifth nodes)))
             (defparameter ,n-lf ,(funcall u32s (mapcar #'sixth nodes)))
             (defparameter ,n-nl ,(funcall u32s (mapcar #'seventh nodes)))
             (defparameter ,e-key ,(funcall u32s (mapcar #'first edges)))
             (defparameter ,e-to ,(funcall u32s (mapcar #'second edges)))
             (defparameter ,l-pat ,(funcall u32s leaves))
             (defparameter ,p-first ,(funcall u32s pfirst))
             (defparameter ,p-len ,(funcall u32s (mapcar #'length pats)))
             (defparameter ,w-val ,(funcall u32s (mapcar #'first pwords)))
             (defparameter ,w-mask ,(funcall u32s (mapcar #'second pwords)))
             ,@(when decoder `((defparameter ,w-insn ,(funcall u32s (apply #'append wants)))))
             (defparameter ,s-key ,(funcall u32s (mapcar #'car shifts)))
             (defparameter ,s-by ,(funcall u32s (mapcar #'cdr shifts)))
             (defparameter ,hits 0)
             (defparameter ,hpat (make-array ,max-hits :element-type '(unsigned-byte 32) :initial-element 0))
             (defparameter ,haddr (make-array ,max-hits :element-type '(unsigned-byte 64) :initial-element 0))
             (defun ,check (p a end)
               ,(format nil "1 when pattern P is whole at A (its words below END), its captures equal")
               (declare (type (unsigned-byte 32) p) (type (unsigned-byte 64) a end))
               (let ((ok 1) (f (aref ,p-first p)) (n (aref ,p-len p)))
                 (declare (type (unsigned-byte 32) ok f n))
                 (if (> (+ a (* n ,word-bytes)) end)
                     (setq ok 0)
                     (dotimes (k n)
                       (when (= ok 1)
                         (unless (= (logand (,read (+ a (* k ,word-bytes))) (aref ,w-mask (+ f k))) (aref ,w-val (+ f k)))
                           (setq ok 0)))))
                 ;; the captures: each later field of a group equal to its first
                 ,@(loop for g in groups
                         for fields = (remove-if-not (lambda (c) (and (= (first c) (first g)) (equal (fifth c) (second g)))) caps)
                         when (cdr fields)
                           collect `(when (and (= ok 1) (= p ,(first g)))
                                      (let ((v0 (ldb (byte ,(fourth (first fields)) ,(third (first fields)))
                                                     (,read (+ a ,(* word-bytes (second (first fields))))))))
                                        ,@(mapcar (lambda (c)
                                                    `(unless (= v0 (ldb (byte ,(fourth c) ,(third c)) (,read (+ a ,(* word-bytes (second c))))))
                                                       (setq ok 0)))
                                                  (cdr fields)))))
                 ;; the decoder's reading: each word an instruction element gave decodes as that instruction
                 ,@(when decoder
                     `((when (= ok 1)
                         (dotimes (k n)
                           (when (and (= ok 1) (/= (aref ,w-insn (+ f k)) 0))
                             (unless (= (+ (,decoder (,read (+ a (* k ,word-bytes)))) 1) (aref ,w-insn (+ f k)))
                               (setq ok 0)))))))
                 ok))
             (defun ,scan (base bytes mode)
               ,(format nil "the hits of the patterns in the BYTES at BASE (MODE 0: the tree and its shifts, 1: every ~
                             pattern at every position, 2: the tree at every position)")
               (declare (type (unsigned-byte 64) base bytes) (type (unsigned-byte 32) mode))
               (setq ,hits 0)
               (let ((a base) (end (+ base bytes)) (adv 1))
                 (declare (type (unsigned-byte 64) a end) (type (unsigned-byte 32) adv))
                 (loop while (< a end)
                       do (setq adv 1)
                          (if (= mode 1)
                              (dotimes (p ,(length pats))
                                (when (and (= (,check p a end) 1) (< ,hits ,max-hits))
                                  (setf (aref ,hpat ,hits) p (aref ,haddr ,hits) a)
                                  (setq ,hits (+ ,hits 1))))
                              (let ((node 0) (go 1))
                                (declare (type (unsigned-byte 32) node go))
                                (loop while (= go 1)
                                      do (if (= (aref ,n-ne node) 0)
                                             (progn
                                               (dotimes (i (aref ,n-nl node))
                                                 (let ((p (aref ,l-pat (+ (aref ,n-lf node) i))))
                                                   (when (and (= (,check p a end) 1) (< ,hits ,max-hits))
                                                     (setf (aref ,hpat ,hits) p (aref ,haddr ,hits) a)
                                                     (setq ,hits (+ ,hits 1)))))
                                               (setq go 0))
                                             (let* ((wa (+ a (* (aref ,n-off node) ,word-bytes)))
                                                    (next (aref ,n-def node)))
                                               (declare (type (unsigned-byte 64) wa) (type (unsigned-byte 32) next))
                                               (when (<= (+ wa ,word-bytes) end)
                                                 (let ((key (logand (,read wa) (aref ,n-mask node)))
                                                       (lo (aref ,n-ef node)) (hi (+ (aref ,n-ef node) (aref ,n-ne node))))
                                                   (declare (type (unsigned-byte 32) key lo hi))
                                                   ;; the edges sorted by key: a binary search
                                                   (loop while (< lo hi)
                                                         do (let ((mid (floor (+ lo hi) 2)))
                                                              (cond ((= (aref ,e-key mid) key) (setq next (aref ,e-to mid) lo hi))
                                                                    ((< (aref ,e-key mid) key) (setq lo (+ mid 1)))
                                                                    (t (setq hi mid)))))
                                                   ;; the root's word: the shift by its key (SIGMATCH-SHIFTS), the
                                                   ;; keys sorted
                                                   ,@(when (> cap 1)
                                                       `((when (and (= node 0) (= mode 0))
                                                           (setq adv ,cap lo 0 hi ,(length shifts))
                                                           (loop while (< lo hi)
                                                                 do (let ((mid (floor (+ lo hi) 2)))
                                                                      (cond ((= (aref ,s-key mid) key) (setq adv (aref ,s-by mid) lo hi))
                                                                            ((< (aref ,s-key mid) key) (setq lo (+ mid 1)))
                                                                            (t (setq hi mid))))))))))
                                               (setq node next))))))
                          (setq a (+ a (* adv ,word-bytes)))))
               ,hits)))))))

(defmacro defsigmatch (name read word-bytes max-hits &rest pats)
  "the matcher NAME over the literal patterns PATS (lists of (VALUE MASK [CAPS]) words), (READ ADDR) the word
   at ADDR (SIGMATCH-FORMS)"
  (sigmatch-forms name read word-bytes pats max-hits))

(defmacro defsigmatch-isa (name read isa max-hits &rest options-and-patterns)
  "the matcher NAME (DEFSIGMATCH) over PATTERNS, each a list of elements in the terms of ISA's description
   (SIGMATCH-INSNS), one instruction word of ISA's width per element; before them the option :decoder D, ISA's
   DEFINE-DECODER, holds each hit's instruction words to D's reading (the header)"
  (multiple-value-bind (decoder patterns) (sigmatch-isa-options options-and-patterns)
    (let ((pats nil) (wants nil))
      (dolist (p patterns)
        (multiple-value-bind (w want) (sigmatch-insns isa p) (push w pats) (push want wants)))
      (sigmatch-forms name read (floor (isa-word-bits (find-isa isa)) 8) (reverse pats) max-hits
                      decoder (and decoder (reverse wants))))))
