;; brainfuck (src/isa/bf) on every model: each command on sample states, the bracket table against
;; the definition of a match, the loader's refusals, and programs. Where a value comes from:
;;
;;   [BF2], [ESO-BF]  the meaning of each command, worked out here by hand: a cell wraps at its
;;                    width, the end of the input gives the model's value, [ jumps past its ],
;;                    ] back after its [
;;   [ESO-BF]         its programs (CC0) print what their text says: the Hello World prints "Hello
;;                    World!" and a newline, the cell size program "8 bit cells" or "32 bit cells",
;;                    each cat its input (each for the end of input that it names)
;;   ours             "+,." and ",." (the end of the input), "[x]" and the nested brackets, the
;;                    programs cut by a byte 0 or 200 (bfi93: [BF2]'s bfi.c reads the program
;;                    while the signed char is above 0)
(in-package :isa.bf)

(defvar *fails* 0)
(defvar *out* nil)
(defvar *in* nil)

(defun bf-output (cpu v) (declare (ignore cpu)) (push v *out*) nil)
(defun bf-input (cpu) (declare (ignore cpu)) (if *in* (pop *in*) -1))

(defun want (what got expected)
  (let ((*print-pretty* nil))
    (format t "~52A ~S~:[  WRONG, want ~S~;~]~%" what got (equal got expected) expected))
  (unless (equal got expected) (incf *fails*)))

(defun call (m suffix &rest args) (apply (bf-sym m suffix) args))

(defun load-prog (m cpu src &optional (in ""))
  "SRC into CPU on model M -> the loader's result; IN the input"
  (setq *out* nil *in* (map 'list #'char-code in))
  (call m 'load-begin cpu)
  (loop for ch across src for r = (call m 'load-byte cpu (char-code ch))
        unless (= r +load-ok+) do (return-from load-prog r))
  (call m 'load-end cpu))

(defun out-string () (coerce (mapcar #'code-char (reverse *out*)) 'string))

(defun cell-set (m n v)
  (ecase m
    (:mul93 (with-bf-model (:mul93) (set-cell-at n v)))
    (:bf8z (with-bf-model (:bf8z) (set-cell-at n v)))
    (:bf8m (with-bf-model (:bf8m) (set-cell-at n v)))
    (:bf32 (with-bf-model (:bf32) (set-cell-at n v)))
    (:bfi93 (with-bf-model (:bfi93) (set-cell-at n v)))))

;; the definition of a match, apart from the loader: from a [ forward, the ] at which the count of
;; [ less ] since it comes back to 0
(defun match-by-scan (src i)
  (if (char= (char src i) #\[)
      (let ((depth 0))
        (loop for j from i below (length src)
              do (case (char src j) (#\[ (incf depth)) (#\] (decf depth)))
                 (when (= depth 0) (return j))))
      (loop for j from i downto 0
            when (and (char= (char src j) #\[) (eql (match-by-scan src j) i)) return j)))

(defparameter *hello*
  "++++++++[>++++[>++>+++>+++>+<<<<-]>+>+>->>+[<]<-]>>.>---.+++++++..+++.>>.<-.<.+++.------.--------.>>+.>++.")
(defparameter *cellsize* " Calculate the value 256 and test if it's zero
 If the interpreter errors on overflow this is where it'll happen
 ++++++++[>++++++++<-]>[<++++>-]
 +<[>-<
     Not zero so multiply by 256 again to get 65536
     [>++++<-]>[<++++++++>-]<[>++++++++<-]
     +>[>
         # Print \"32\"
         ++++++++++[>+++++<-]>+.-.[-]<
     <[-]<->] <[>>
         # Print \"16\"
         +++++++[>+++++++<-]>.+++++.[-]<
 <<-]] >[>
     # Print \"8\"
     ++++++++[>+++++++<-]>.[-]<
 <-]<
 # Print \" bit cells\\n\"
 +++++++++++[>+++>+++++++++>+++++++++>+<<<<-]>-.>-.+++++++.+++++++++++.<.
 >>.++.+++++++..<-.>>-.
 Clean up used cells
 [[-]<]
")

(dolist (m (bf-models))
  (let* ((w (bf-model-value m :cell)) (top (- (ash 1 w) 1)) (eof (bf-model-value m :eof))
         (cells (bf-model-value m :cells)) (cpu (make-bf)))
    (format t "~(~A~): ~D-bit cells, ~D of them, end of input ~(~A~)~%" m w cells eof)
    ;; + and - wrap at the width
    (load-prog m cpu "+")
    (cell-set m 0 top) (call m 'step cpu)
    (want " + of the greatest cell wraps to 0" (call m 'cell cpu 0) 0)
    (load-prog m cpu "-")
    (call m 'step cpu)
    (want " - of 0 wraps to the greatest" (call m 'cell cpu 0) top)
    ;; the pointer off the tape
    (load-prog m cpu "<")
    (call m 'step cpu)
    (want " < at cell 0: address error, ptr kept" (list (bf-exc cpu) (bf-ptr cpu) (bf-pc cpu)) (list +exc-address+ 0 0))
    (load-prog m cpu ">")
    (setf (bf-ptr cpu) (- cells 1))
    (call m 'step cpu)
    (want " > at the last cell: address error" (list (bf-exc cpu) (bf-bad cpu)) (list +exc-address+ cells))
    ;; a comment, and the end
    (load-prog m cpu "x+")
    (want " x+: 2 steps, then the end" (list (call m 'run cpu 10) (bf-halted-p cpu) (call m 'cell cpu 0)) '(2 t 1))
    ;; [ with 0 jumps past its ]; ] with not 0 goes after its [
    (load-prog m cpu "[+]-")
    (want " [+]- from 0: the loop skipped" (list (call m 'run cpu 10) (call m 'cell cpu 0)) (list 2 top))
    (load-prog m cpu "++[>+<-]")
    (want " ++[>+<-]: cell 1" (list (call m 'run cpu 100) (call m 'cell cpu 1) (call m 'cell cpu 0)) '(13 2 0))
    ;; the end of the input
    (load-prog m cpu "+,.")
    (call m 'run cpu 10)
    (want " +,. at the end of the input" *out* (list (ecase eof (:keep 1) (:zero 0) (:minus-one 255))))
    (load-prog m cpu "," "A")
    (call m 'run cpu 10)
    (want " , of A" (call m 'cell cpu 0) 65)
    ;; the end of the program at a byte 0 or of 128 and up (the model's :load-end)
    (let ((stops (eq (bf-model-value m :load-end) :nul-or-high)))
      (load-prog m cpu (coerce (list #\+ #\. (code-char 0) #\+ #\.) 'string))
      (call m 'run cpu 10)
      (want " +. byte 0 +.: the output" (reverse *out*) (if stops '(1) '(1 2)))
      (load-prog m cpu (coerce (list #\+ (code-char 200) #\+ #\.) 'string))
      (call m 'run cpu 10)
      (want " + byte 200 +.: the output" (reverse *out*) (if stops nil '(2))))
    ;; programs
    (load-prog m cpu *hello*)
    (call m 'run cpu 100000)
    (want " [ESO-BF] Hello World" (list (out-string) (bf-halted-p cpu)) (list (format nil "Hello World!~%") t))
    (load-prog m cpu *cellsize*)
    (call m 'run cpu 10000000)
    (want " [ESO-BF] cell size" (out-string) (format nil "~D bit cells~%" w))
    (load-prog m cpu (ecase eof (:keep ",[.[-],]") (:zero ",[.,]") (:minus-one ",+[-.,+]")) "xspe")
    (call m 'run cpu 1000)
    (want " [ESO-BF] cat of xspe" (list (out-string) (bf-halted-p cpu)) '("xspe" t))))

;; the bracket table against the scan, on a program with nesting and comments
(let ((src "a[b[[]c]][[d]e[f]]+[-[+[-]]]") (cpu (make-bf)) (bad 0))
  (want "nested program loads" (load-prog :mul93 cpu src) +load-ok+)
  (loop for i from 0 below (length src)
        when (member (char src i) '(#\[ #\]))
          unless (eql (bf-match-of i) (match-by-scan src i)) do (incf bad))
  (want "bracket table against the scan, wrong" bad 0))
(dolist (src '("[" "]" "[]]" "][" "[[]"))
  (want (format nil "unbalanced ~S refused" src) (load-prog :mul93 (make-bf) src) +load-unbalanced+))

(format t "~D wrong~%" *fails*)
