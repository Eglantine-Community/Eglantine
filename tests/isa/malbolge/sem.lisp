;; Malbolge (src/isa/malbolge) on both models: the tables, the ternary operations, the loader, the
;; steps and some programs, against values from the sources. Where a value comes from:
;;
;;   [ESO-MB]   the codes 4 5 23 39 40 62 68 81 of its table; "! becomes 5, \" becomes z"; the
;;              characters allowed at address 0 and 1; the normalized cat and its source; 59048 out
;;              is the byte 168; "assigning 100 enciphers address 100 and ... the next fetch
;;              occur at 101"
;;   [MBSPEC]   the di-trit table of the crazy op (81 values); the rotation; 59048 at the end of
;;              the input
;;   [ESO-MU]   op(...01, ...01) = ...10; ...1102 mod 94 = 6; the fill repeats every 6 cells; ...22
;;              and ...21
;;   oracle     the other values (fills, step results, the outputs of the programs) were computed
;;              by two small interpreters written apart from this description for this test, one
;;              from the text of [MBSPEC] and [MBREF], one after [UNSHK] (trit lists, not
;;              words); they are not committed. Each value is written here as a number.
;;
;; The programs: [ESO-HW]'s Malbolge "Hello, world." and [ESO-MB]'s cat (esolangs.org, CC0), and
;; ours: "jpp<v" (normalized), which writes 'M'.
(in-package :isa.malbolge)

(defvar *fails* 0)
(defvar *out* nil "the codes written, last first; -1 for the end of the output")
(defvar *in* nil "the codes to read")

(defun malbolge-output (cpu code) (declare (ignore cpu)) (push code *out*) nil)
(defun malbolge-output-end (cpu) (declare (ignore cpu)) (push -1 *out*) nil)
(defun malbolge-input (cpu) (declare (ignore cpu)) (if *in* (pop *in*) -1))

(defun want (what got expected)
  (let ((*print-pretty* nil))
    (format t "~50A ~A~:[  WRONG, want ~A~;~]~%" what got (equal got expected) expected))
  (unless (equal got expected) (incf *fails*)))

(defconstant +p40+ (expt 3 40))
(defconstant +ones40+ (floor (- +p40+ 1) 2))    ; ...111

(defun fresh () (clrhash core::*guest-wide-memory*) (setq *out* nil *in* nil) (make-malbolge))

(defun load-src (m cpu src)
  "SRC (a string) into CPU on model M -> the loader's result"
  (ecase m
    (:classic (classic-load-begin cpu)
     (loop for ch across src for r = (classic-load-char cpu (char-code ch))
           unless (= r +load-ok+) do (return-from load-src r))
     (classic-load-end cpu))
    (:unshack (unshack-load-begin cpu)
     (loop for ch across src for r = (unshack-load-char cpu (char-code ch))
           unless (= r +load-ok+) do (return-from load-src r))
     (unshack-load-end cpu))))

(defun run1 (m cpu max) (ecase m (:classic (classic-run cpu max)) (:unshack (unshack-run cpu max))))
(defun step1 (m cpu) (ecase m (:classic (classic-step cpu)) (:unshack (unshack-step cpu))) cpu)
(defun get1 (m cpu a)
  (ecase m (:classic (with-malbolge-model (:classic) (cell a))) (:unshack (with-malbolge-model (:unshack) (cell a)))))
(defun put1 (m cpu a v)
  (declare (ignorable cpu))
  (ecase m (:classic (with-malbolge-model (:classic) (set-cell a v)))
    (:unshack (with-malbolge-model (:unshack) (set-cell a v)))))

;;; ---- the tables -------------------------------------------------------------------------

(want "codes of j i * p < / v o"
      (mapcar #'malbolge-op-code (malbolge-op-letters)) '(40 4 39 62 5 23 81 68))
(want "encryption of ! and \"" (list (code-char (aref *malbolge-encrypt* 0)) (code-char (aref *malbolge-encrypt* 1)))
      '(#\5 #\z))
(want "encryption is a permutation of 33 .. 126"
      (equal (sort (map 'list #'identity *malbolge-encrypt*) #'<) (loop for i from 33 to 126 collect i)) t)
(flet ((allowed (pos) (coerce (loop for x from 33 to 126
                                    when (member (mod (+ x pos) 94) (mapcar #'malbolge-op-code (malbolge-op-letters)))
                                      collect (code-char x))
                              'string)))
  (want "graphic characters allowed at address 0" (allowed 0) "'(>DQbcu")
  (want "graphic characters allowed at address 1" (allowed 1) "&'=CPabt"))
(want "normalized cat to its source"
      (malbolge-assemble "jpoo*pjoooop*ojoopoo*ojoooooppjoivvv o/i <iviv i<vvvvvvvvvvvvv oji")
      "(=BA#9\"=<;:3y7x54-21q/p-,+*)\"!h%B0/.~P<<:(8&66#\"!~}|{zyxwvugJ%")

;;; ---- the ternary operations ------------------------------------------------------------------

;; [MBSPEC] "Di-trits": a row for [D]'s two low trits, a column for A's; the low two trits of op
(let ((tab '((4 3 3 1 0 0 1 0 0) (4 3 5 1 0 2 1 0 2) (5 5 4 2 2 1 2 2 1) (4 3 3 1 0 0 7 6 6) (4 3 5 1 0 2 7 6 8)
             (5 5 4 2 2 1 8 8 7) (7 6 6 7 6 6 4 3 3) (7 6 8 7 6 8 4 3 5) (8 8 7 8 8 7 5 5 4)))
      (bad 0))
  (loop for row in tab for y from 0
        do (loop for v in row for x from 0
                 unless (and (= (mod (mb-crazy 10 x y) 9) v) (= (mod (mb-crazy 40 x y) 9) v)) do (incf bad)))
  (want "crazy op: the 81 di-trits of [MBSPEC], wrong" bad 0))
(want "crazy 10 trits: high trits op(0,0) = 1" (mb-crazy 10 0 0) 29524)
(want "unshack op(...01, ...01) = ...10" (mb-crazy 40 1 1) (- +ones40+ 1))
(want "rotate 1 (classic)" (mb-rotate 10 10 1) 19683)
(want "rotate 3, 38, 59048 (classic)" (list (mb-rotate 10 10 3) (mb-rotate 10 10 38) (mb-rotate 10 10 59048))
      '(1 39378 59048))
(want "rotate 1 in width 12 (unshack)" (mb-rotate 40 12 1) (expt 3 11))
(want "rotate of ...111 in width 10 (unshack)" (mb-rotate 40 10 +ones40+) +ones40+)
(want "class ...1102 mod 94" (mod (mb-class 40 (- +ones40+ 2)) 94) 6)
(want "class ...111, ...222, 100" (list (mb-class 40 +ones40+) (mb-class 40 (- +p40+ 1)) (mb-class 40 100))
      (list (mod 29524 282) (mod 59048 282) 100))
(want "widths 0 1 5 ...111 ...110 ...2221"
      (mapcar (lambda (v) (mb-width 40 v)) (list 0 1 5 +ones40+ (- +ones40+ 1) (- +p40+ 2))) '(0 1 2 0 1 1))
(want "succ 59048 (classic)" (mb-succ 10 59048) 0)
(want "succ ...222 is 0, exact" (list (mb-succ 40 (- +p40+ 1)) (mb-succ-ok 40 (- +p40+ 1))) '(0 t))
(want "succ 0222..2 (39 trits) needs a 41st trit" (mb-succ-ok 40 (- (expt 3 39) 1)) nil)
(want "succ ...111 is ...112" (list (mb-succ 40 +ones40+) (mb-succ-ok 40 +ones40+)) (list (+ +ones40+ 1) t))

;;; ---- the loader -------------------------------------------------------------------------

(want "load: 'a' at address 0 refused" (load-src :classic (fresh) "a") +load-invalid+)
(want "load: one character is too short" (load-src :classic (fresh) " ( ") +load-short+)
(want "load: unshack too short" (load-src :unshack (fresh) "(") +load-short+)
(let ((cpu (fresh)))
  (want "load classic (=<`M with whitespace" (load-src :classic cpu " (=< `M ") +load-ok+)
  (want "classic fill 5 .. 12" (loop for a from 5 to 12 collect (get1 :classic cpu a))
        '(29508 71 29505 80 29499 77 29508 71))
  (want "classic fill 59048" (get1 :classic cpu 59048) 80)
  (want "classic fill repeats every 6 ([ESO-MU])"
        (loop for a from 11 to 59048 always (= (get1 :classic cpu a) (get1 :classic cpu (- a 6)))) t))
(let ((cpu (fresh)))
  (want "load unshack (=<`M" (load-src :unshack cpu "(=<`M") +load-ok+)
  (want "unshack cells 5, 6, 11, ...222, ...111, ...2221"
        (mapcar (lambda (a) (get1 :unshack cpu a)) (list 5 6 11 (- +p40+ 1) +ones40+ (- +p40+ 2)))
        '(6078832729528464384 71 6078832729528464384 80 77 6078832729528464381)))

;;; ---- steps ------------------------------------------------------------------------------

(dolist (m '(:classic :unshack))
  (format t "~(~A~)~%" m)
  ;; i at address 0 ('b', code 4), D = 50, [50] = 100, [100] = '!': C = 100, enciphered, then 101
  (let ((cpu (fresh)))
    (load-src m cpu "bb")
    (put1 m cpu 0 98) (put1 m cpu 50 100) (put1 m cpu 100 33) (setf (malbolge-d cpu) 50)
    (step1 m cpu)
    (want " i: C, D" (list (malbolge-c cpu) (malbolge-d cpu)) '(101 51))
    (want " i: [100] enciphered, [0] kept" (list (get1 m cpu 100) (get1 m cpu 0)) '(53 98)))
  ;; j at address 0 ('('), D = 50, [50] = 7: D = 8, C = 1, [0] = 'y'
  (let ((cpu (fresh)))
    (load-src m cpu "(=")
    (put1 m cpu 50 7) (setf (malbolge-d cpu) 50)
    (step1 m cpu)
    (want " j: C, D, [0]" (list (malbolge-c cpu) (malbolge-d cpu) (get1 m cpu 0)) '(1 8 121)))
  ;; i to a cell of 0: nothing to encipher
  (let ((cpu (fresh)))
    (load-src m cpu "bb")
    (put1 m cpu 0 98) (put1 m cpu 50 60) (put1 m cpu 60 0) (setf (malbolge-d cpu) 50)
    (step1 m cpu)
    (want " i to a cell of 0: +exc-crypt+ at 60" (list (malbolge-exc cpu) (malbolge-bad cpu)) (list +exc-crypt+ 60)))
  ;; a value at C that is not graphic
  (let ((cpu (fresh)))
    (load-src m cpu "bb")
    (put1 m cpu 0 200)
    (step1 m cpu)
    (want " C at 200: halt (classic), illegal (unshack)" (malbolge-exc cpu)
          (if (eq m :classic) +exc-halt+ +exc-illegal+)))
  ;; / then <: the end of the input
  (let ((cpu (fresh)))
    (load-src m cpu (malbolge-assemble "/<v"))
    (run1 m cpu 10)
    (want " /< at the end of the input: A" (malbolge-a cpu) (if (eq m :classic) 59048 (- +p40+ 1)))
    (want " /< at the end of the input: out" *out* (if (eq m :classic) '(168) '(-1)))
    (want " /< then v: halted" (malbolge-halted-p cpu) t))
  (let ((cpu (fresh)))
    (load-src m cpu (malbolge-assemble "/</<v"))
    (setq *in* (list 10 65))
    (run1 m cpu 10)
    (want " /</< of a newline and A: out" (reverse *out*) '(10 65))))

;; unshack only
(let ((cpu (fresh)))
  (load-src :unshack cpu (malbolge-assemble "/</<v"))
  (setq *in* nil)
  (unshack-run cpu 10)
  (want "unshack: the end twice: two ends, no exception" (list (reverse *out*) (malbolge-exc cpu))
        (list '(-1 -1) +exc-halt+)))
(let ((cpu (fresh)))
  (load-src :unshack cpu (malbolge-assemble "/</<v"))
  (setq *in* nil)
  (unshack-step cpu) (unshack-step cpu)          ; the end
  (setq *in* (list 65))
  (unshack-step cpu) (unshack-step cpu)          ; 'A' after the end
  (want "unshack: a character after the end: +exc-io+" (malbolge-exc cpu) +exc-io+))
(let ((cpu (fresh)))
  (load-src :unshack cpu (malbolge-assemble "<v"))
  (setf (malbolge-a cpu) (- +ones40+ 2))         ; ...1102: reserved
  (unshack-step cpu)
  (want "unshack: out of ...1102: +exc-io+" (list (malbolge-exc cpu) *out*) (list +exc-io+ nil)))
(let ((cpu (fresh)))
  ;; j to a value of width 6 (3^5 = 243): the rotation width becomes 12
  (load-src :unshack cpu "(=")
  (put1 :unshack cpu 50 243) (setf (malbolge-d cpu) 50)
  (unshack-step cpu)
  (want "unshack: j to a width of 6: rotation width" (malbolge-rot cpu) 12)
  ;; j to a value of width 20 (3^19): 40 > 39 trits
  (load-src :unshack cpu "(=")
  (put1 :unshack cpu 50 (expt 3 19)) (setf (malbolge-d cpu) 50)
  (unshack-step cpu)
  (want "unshack: j to a width of 20: +exc-limit+" (list (malbolge-exc cpu) (malbolge-rot cpu)) (list +exc-limit+ 10)))
(let ((cpu (fresh)))
  ;; o with D at 0222..2: D + 1 needs a 41st trit
  (load-src :unshack cpu (malbolge-assemble "ov"))
  (setf (malbolge-d cpu) (- (expt 3 39) 1))
  (unshack-step cpu)
  (want "unshack: D + 1 past 40 trits: +exc-limit+ at D" (list (malbolge-exc cpu) (malbolge-bad cpu))
        (list +exc-limit+ (- (expt 3 39) 1)))
  ;; C past the cells
  (load-src :unshack cpu (malbolge-assemble "ov"))
  (setf (malbolge-c cpu) (expt 3 30))
  (unshack-step cpu)
  (want "unshack: C past the cells: +exc-limit+" (malbolge-exc cpu) +exc-limit+))

;;; ---- programs -----------------------------------------------------------------------------

(defparameter *hello* "(=<`#9]~6ZY32Vw/.R,+Op(L,+k#Gh&}Cdz@aw=;zyKw%ut4Uqp0/mlejihtfrHcbaC2^W\\>Z,XW)UTSL53\\HGFjW")
(defparameter *cat* "(=BA#9\"=<;:3y7x54-21q/p-,+*)\"!h%B0/.
~P<
<:(8&
66#\"!~}|{zyxwvu
gJ%
")

(let ((cpu (fresh)))
  (load-src :classic cpu *hello*)
  (want "classic hello: operations" (classic-run cpu 100000) 44)
  (want "classic hello: output" (coerce (mapcar #'code-char (reverse *out*)) 'string) "Hello, world.")
  (want "classic hello: halted" (malbolge-halted-p cpu) t))
(let ((cpu (fresh)))
  (load-src :unshack cpu *hello*)
  (want "unshack hello: operations" (unshack-run cpu 100000) 6)
  (want "unshack hello: 'H', then a reserved value out" (list (reverse *out*) (malbolge-exc cpu)) (list '(72) +exc-io+)))
(dolist (m '(:classic :unshack))
  (let ((cpu (fresh)))
    (want "ours: jpp<v assembled" (malbolge-assemble "jpp<v") "(=<`M")
    (load-src m cpu (malbolge-assemble "jpp<v"))
    (want (format nil "~(~A~) ours: operations" m) (run1 m cpu 100) 4)
    (want (format nil "~(~A~) ours: 'M'" m) *out* '(77))))
(let ((cpu (fresh)))
  (load-src :classic cpu *cat*)
  (setq *in* (map 'list #'char-code "xspe"))
  (classic-run cpu 400)
  (want "classic cat of xspe, 400 operations" (reverse *out*) '(120 115 112 101 168 168 168 168)))
(let ((cpu (fresh)))
  (load-src :unshack cpu *cat*)
  (setq *in* (list 120 115 10 112 101))
  (unshack-run cpu 400)
  (want "unshack cat of xs\\npe, 400 operations" (reverse *out*) '(120 115 10 112 101 -1 -1 -1)))

(format t "~D wrong~%" *fails*)
