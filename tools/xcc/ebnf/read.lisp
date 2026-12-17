;;;; read.lisp - the EBNF text of a grammar into rules, at macroexpansion time
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The syntax is ISO/IEC 14977's [ISO14977] (rule = alternatives ; with [ ], { }, ( ) and (* comments *)),
;;;; with these additions, which README.md describes:
;;;;
;;;;   NAME          a token class of the lexer (every letter upper case): IDENT, NUMBER, EOF
;;;;   "x" 'x'       a literal token of the lexer: "(", 'sizeof'
;;;;   a / b         an ordered choice: try a, and b if a fails (| is a choice that LL(k) decides)
;;;;   [ x ]!  { x }!  greedy: on a conflict with what follows, take x (the dangling else)
;;;;   ? name ?      a semantic predicate: the call (name) must give 1. At the front of an alternative it
;;;;                 is part of the decision.
;;;;   < name >      an action: the call (name), which consumes nothing
;;;;   rule @memo =  the rule keeps its result for each place (only under an ordered choice)
;;;;
;;;; The commas of ISO's concatenation may be left out. The reader gives a list of rules, each
;;;; (name attributes node), the nodes as compile-time lists:
;;;;
;;;;   (:t "x")  (:t NAME)        a token: literal text, or class name (a string of capitals)
;;;;   (:n "rule")                a rule
;;;;   (:seq node...)             a sequence (no items: the empty sequence)
;;;;   (:alt :det|:try node...)   alternatives: decided by LL(k), or tried in order
;;;;   (:opt node greedy)         [ ]
;;;;   (:rep node greedy)         { }
;;;;   (:pred "name") (:act "name")

(in-package :ebnf)

(defun ebnf-error (fmt &rest args)
  (error "ebnf: ~?" fmt args))

;;; ---- tokens of the EBNF text ------------------------------------------------------------------

(defun name-char-p (c)
  (or (alphanumericp c) (char= c #\-) (char= c #\_)))

(defun class-name-p (s)
  "is S a token class: no lower-case letter, and a letter first"
  (and (alpha-char-p (char s 0)) (every (lambda (c) (not (lower-case-p c))) s)))

(defun ebnf-tokens (text)
  "the tokens of TEXT: (kind value line), kind :name :string :punct :pred :act"
  (let ((i 0) (n (length text)) (line 1) (out nil))
    (labels ((peekc (&optional (d 0)) (if (< (+ i d) n) (char text (+ i d)) nil))
             (skip-ws ()
               (loop
                 (let ((c (peekc)))
                   (cond ((null c) (return))
                         ((char= c #\Newline) (incf line) (incf i))
                         ((member c '(#\Space #\Tab #\Return #\Page)) (incf i))
                         ((and (char= c #\() (eql (peekc 1) #\*))
                          (let ((start line))
                            (incf i 2)
                            (loop
                              (cond ((>= i n) (ebnf-error "line ~D: a comment (* has no *)" start))
                                    ((and (char= (char text i) #\*) (eql (peekc 1) #\))) (incf i 2) (return))
                                    (t (when (char= (char text i) #\Newline) (incf line)) (incf i))))))
                         (t (return))))))
             (word ()
               (let ((s i))
                 (loop while (and (peekc) (name-char-p (peekc))) do (incf i))
                 (subseq text s i)))
             (enclosed (close what)
               ;; a name between ? ?, or < >, spaces around it allowed
               (skip-ws)
               (unless (and (peekc) (alpha-char-p (peekc)))
                 (ebnf-error "line ~D: ~A wants a name" line what))
               (let ((w (word)))
                 (skip-ws)
                 (unless (eql (peekc) close)
                   (ebnf-error "line ~D: ~A ~A has no closing ~A" line what w close))
                 (incf i)
                 w)))
      (loop
        (skip-ws)
        (let ((c (peekc)))
          (when (null c) (return))
          (cond ((alpha-char-p c) (push (list :name (word) line) out))
                ((or (char= c #\") (char= c #\'))
                 (let ((s (1+ i)) (l line))
                   (incf i)
                   (loop
                     (cond ((>= i n) (ebnf-error "line ~D: a literal ~A has no closing ~A" l c c))
                           ((char= (char text i) #\Newline) (ebnf-error "line ~D: a literal goes past its line" l))
                           ((char= (char text i) c) (return))
                           (t (incf i))))
                   (when (= s i) (ebnf-error "line ~D: an empty literal" l))
                   (push (list :string (subseq text s i) l) out)
                   (incf i)))
                ((char= c #\?) (incf i) (push (list :pred (enclosed #\? "the predicate ?") line) out))
                ((char= c #\<) (incf i) (push (list :act (enclosed #\> "the action <") line) out))
                ((find c "=;|/[]{}(),!@")
                 (incf i)
                 (push (list :punct c line) out))
                (t (ebnf-error "line ~D: the character ~S is not EBNF" line c)))))
      (nreverse out))))

;;; ---- the rules ----------------------------------------------------------------------------------

(defun read-ebnf (text)
  "the rules of the EBNF TEXT: a list of (name attributes node line), in the order of the text"
  (let ((toks (ebnf-tokens text)) (rules nil))
    (labels ((peek () (car toks))
             (punctp (c) (let ((tk (peek))) (and tk (eq (first tk) :punct) (char= (second tk) c))))
             (line () (if toks (third (peek)) "end"))
             (expect (c what)
               (unless (punctp c)
                 (ebnf-error "line ~A: ~A wants ~A~@[, not ~S~]" (line) what c (second (peek))))
               (pop toks))
             (alts (closer)
               ;; seq { (| or /) seq }: one kind of bar at one level
               (let ((seqs (list (seq))) (kind nil))
                 (loop while (or (punctp #\|) (punctp #\/))
                       do (let ((k (if (punctp #\|) :det :try)))
                            (when (and kind (not (eq kind k)))
                              (ebnf-error "line ~A: | and / at the same level: put one of them in ( )" (line)))
                            (setq kind k)
                            (pop toks)
                            (push (seq) seqs)))
                 (unless (or (null toks) (punctp closer))
                   (ebnf-error "line ~A: ~S where ~A or an item could be" (line) (second (peek)) closer))
                 (if (cdr seqs) (list* :alt kind (nreverse seqs)) (car seqs))))
             (seq ()
               (let ((items nil))
                 (loop
                   (let ((it (item)))
                     (unless it (return))
                     (push it items)
                     (when (punctp #\,) (pop toks))))
                 (if (and items (null (cdr items))) (car items) (cons :seq (nreverse items)))))
             (bang ()
               (when (punctp #\!) (pop toks) t))
             (item ()
               (let ((tk (peek)))
                 (cond ((null tk) nil)
                       ((eq (first tk) :name)
                        (pop toks)
                        (if (class-name-p (second tk)) (list :t (second tk)) (list :n (second tk))))
                       ((eq (first tk) :string) (pop toks) (list :t (second tk)))
                       ((eq (first tk) :pred) (pop toks) (list :pred (second tk)))
                       ((eq (first tk) :act) (pop toks) (list :act (second tk)))
                       ((punctp #\[) (pop toks)
                        (let ((x (alts #\]))) (expect #\] "[ ... ]") (list :opt x (bang))))
                       ((punctp #\{) (pop toks)
                        (let ((x (alts #\}))) (expect #\} "{ ... }") (list :rep x (bang))))
                       ((punctp #\() (pop toks)
                        (let ((x (alts #\)))) (expect #\) "( ... )") x))
                       ((punctp #\!) (ebnf-error "line ~A: ! follows only ] or }" (line)))
                       (t nil)))))
      (loop while toks
            do (let ((tk (pop toks)) (attrs nil))
                 (unless (eq (first tk) :name)
                   (ebnf-error "line ~A: a rule starts with its name, not ~S" (third tk) (second tk)))
                 (when (class-name-p (second tk))
                   (ebnf-error "line ~A: ~A is a token class (all capitals), not a rule name" (third tk) (second tk)))
                 (loop while (punctp #\@)
                       do (pop toks)
                          (let ((a (pop toks)))
                            (unless (and a (eq (first a) :name) (string= (second a) "memo"))
                              (ebnf-error "line ~A: the rule ~A: the attribute is @memo" (third tk) (second tk)))
                            (pushnew :memo attrs)))
                 (expect #\= (format nil "the rule ~A" (second tk)))
                 (let ((body (alts #\;)))
                   (expect #\; (format nil "the rule ~A" (second tk)))
                   (when (find (second tk) rules :key #'first :test #'string=)
                     (ebnf-error "line ~A: the rule ~A is defined twice" (third tk) (second tk)))
                   (push (list (second tk) attrs body (third tk)) rules)))))
    (nreverse rules)))
