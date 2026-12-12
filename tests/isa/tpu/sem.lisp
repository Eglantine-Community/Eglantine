;; TPU v1 (src/isa/tpu): the five key instructions of [TPU-V1] section 2, and the choices of sem.lisp, run by
;; the interpreter. [TPU-V1] has no worked example: each value is from the rule written in sem.lisp.
(in-package :isa.tpu)

(defvar *fails* 0)

(defun want (what got expected)
  (let ((*print-pretty* nil)) (format t "~44A ~S~:[  WRONG, want ~S~;~]~%" what got (equal got expected) expected))
  (unless (equal got expected) (incf *fails*)))

(defun host-put (a bytes) (loop for b in bytes for i from 0 do (tpu-set-byte (+ +host-base+ a i) b)))
(defun host-get (a n) (loop for i below n collect (tpu-byte (+ +host-base+ a i))))
(defun weight (tile i j v) (tpu-set-byte (+ +wm-base+ (* tile 65536) (* i 256) j) v))
(defun clear-tile (tile) (dotimes (k 65536) (tpu-set-byte (+ +wm-base+ (* tile 65536) k) 0)))
(defun ub-row (r) (dotimes (k 256) (tpu-set-byte (+ +ub-base+ (* r 256) k) 0)))

;; tile 0: the identity, and weight 3 from input 0 to output 1
(clear-tile 0)
(dotimes (i 256) (weight 0 i i 1))
(weight 0 0 1 3)
;; tile 1: 2 on the diagonal
(clear-tile 1)
(dotimes (i 256) (weight 1 i i 2))

;; 1. Read_Host_Memory, MatrixMultiply, unsigned
(let ((cpu (make-tpu)))
  (ub-row 0)
  (host-put 0 '(1 2 0 7))
  (tpu-read-host-memory cpu 0 0 4)
  (tpu-read-weights cpu 0 1)
  (want "Read_Weights: tiles in the FIFO" (tpu-fifo-count cpu) 1)
  (tpu-matrix-multiply cpu 0 0 1 0)
  (want "MatrixMultiply: acc 0, elements 0 to 3" (loop for j below 4 collect (tpu-acc 0 j)) '(1 5 0 7))
  (want "the FIFO after: empty" (list (tpu-fifo-count cpu) (tpu-exc cpu)) '(0 0))
  ;; again with the add flag, on tile 1
  (tpu-read-weights cpu 65536 1)
  (tpu-matrix-multiply cpu 0 0 1 1)
  (want "MatrixMultiply, add: acc 0" (loop for j below 4 collect (tpu-acc 0 j)) '(3 9 0 21)))

;; 2. signed inputs and weights: the input byte FF is -1
(let ((cpu (make-tpu)))
  (ub-row 1)
  (tpu-set-byte (+ +ub-base+ 256) #xFF)
  (tpu-read-weights cpu 65536 1)
  (tpu-matrix-multiply cpu 256 5 1 #b010)
  (want "signed input -1 times 2" (tpu-acc 5 0) #xFFFFFFFE)
  (clear-tile 2) (weight 2 0 0 #xFF)
  (tpu-read-weights cpu (* 2 65536) 1)
  (tpu-matrix-multiply cpu 256 5 1 #b110)
  (want "signed -1 times signed -1" (tpu-acc 5 0) 1)
  (tpu-read-weights cpu (* 2 65536) 1)
  (tpu-matrix-multiply cpu 256 5 1 #b000)
  (want "unsigned 255 times 255" (tpu-acc 5 0) 65025))

;; 3. Activate: the function, the shift, the saturation
(flet ((act (v fn shift flags)
         (let ((cpu (make-tpu)))
           (tpu-set-acc 7 0 v)
           (tpu-activate cpu 7 512 1 fn shift flags)
           (tpu-byte (+ +ub-base+ 512)))))
  (want "identity, signed: -2" (act #xFFFFFFFE 0 0 1) #xFE)
  (want "ReLU: -2 -> 0" (act #xFFFFFFFE 1 0 1) 0)
  (want "ReLU: 5" (act 5 1 0 1) 5)
  (want "ReLU, shift 1: 5 -> 2" (act 5 1 1 1) 2)
  (want "saturation, signed: 1000 -> 127" (act 1000 0 0 1) 127)
  (want "saturation, unsigned: 1000 -> 255" (act 1000 0 0 0) 255)
  (want "saturation, signed: -1000 -> -128" (act (ldb (byte 32 0) -1000) 0 0 1) #x80)
  (want "unsigned: -2 -> 0" (act #xFFFFFFFE 0 0 0) 0))

;; 4. Write_Host_Memory
(let ((cpu (make-tpu)))
  (dotimes (k 3) (tpu-set-byte (+ +ub-base+ 1024 k) (+ 10 k)))
  (tpu-write-host-memory cpu 1024 100 3)
  (want "Write_Host_Memory" (host-get 100 3) '(10 11 12)))

;; 5. the faults and what is refused
(let ((cpu (make-tpu)))
  (tpu-read-weights cpu 0 5)
  (want "Read_Weights of 5 tiles: FIFO full at the 5th" (list (tpu-exc cpu) (tpu-fifo-count cpu) (tpu-fault cpu))
        (list +exc-fifo-full+ 4 (* 4 65536))))
(let ((cpu (make-tpu)))
  (tpu-matrix-multiply cpu 0 0 1 0)
  (want "MatrixMultiply with no tile" (tpu-exc cpu) +exc-no-weights+))
(let ((cpu (make-tpu)))
  (tpu-read-host-memory cpu 0 (- 25165824 2) 4)
  (want "past the 24 MiB UB" (tpu-exc cpu) +exc-ub-range+))
(let ((cpu (make-tpu)))
  (tpu-read-weights cpu 0 1)
  (tpu-matrix-multiply cpu 0 4095 2 0)
  (want "past the 4096 Accumulators, the tile kept" (list (tpu-exc cpu) (tpu-fifo-count cpu)) (list +exc-acc-range+ 1)))
(let ((cpu (make-tpu)))
  (tpu-read-weights cpu (- 8589934592 65536) 2)
  (want "past the 8 GiB Weight Memory" (tpu-exc cpu) +exc-wm-range+))
(let ((cpu (make-tpu)))
  (tpu-convolve cpu)
  (want "Convolve: refused" (list (tpu-exc cpu) (tpu-fault cpu)) (list +exc-refused+ +why-convolve+)))
(let ((cpu (make-tpu)))
  (tpu-activate cpu 0 0 1 2 0 0)
  (want "Activate Sigmoid: refused" (list (tpu-exc cpu) (tpu-fault cpu)) (list +exc-refused+ +why-nonlinear+)))
(let ((cpu (make-tpu)))
  (tpu-halt cpu)
  (want "halt" (tpu-halted cpu) 1))

(format t "~D wrong~%" *fails*)
