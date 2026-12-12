;;;; prog.lisp - TPU v1: our program, two layers of a network on one input row, the five key instructions in order.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Weight Memory: tile 0 the identity; tile 1 2 on the diagonal, and 1
;;;; from input 0 to output 3. Host memory: the input 3, -2, 5, 1 (signed).
;;;;   Read_Host_Memory   host 0 -> UB 0, 256 bytes
;;;;   Read_Weights       tiles 0 and 1
;;;;   MatrixMultiply     UB 0 x tile 0 -> acc 0 (signed)
;;;;   Activate           acc 0 -> UB 256, ReLU, signed: 3 0 5 1
;;;;   MatrixMultiply     UB 256 x tile 1 -> acc 1 (signed)
;;;;   Activate           acc 1 -> UB 512, the identity: 6 0 10 5
;;;;   Write_Host_Memory  UB 512 -> host 1024, 4 bytes
;;;; The encoding is refused (README.md), so the program is a sequence of
;;;; calls, one for each instruction.

(in-package :isa.tpu)

(defvar *cpu* (make-tpu))
(declaim (type tpu *cpu*))

(define-entry main "main" ()
  ;; the memories are in core's wide space of 2^36 bytes (state.lisp): the lowered program reserves it
  (host-wmem-reserve 36)
  (let ((cpu *cpu*))
    (dotimes (k (* 2 65536)) (tpu-set-byte (+ +wm-base+ k) 0))
    (dotimes (i 256)
      (tpu-set-byte (+ +wm-base+ (* i 256) i) 1)
      (tpu-set-byte (+ +wm-base+ 65536 (* i 256) i) 2))
    (tpu-set-byte (+ +wm-base+ 65536 3) 1)
    (dotimes (k 256) (tpu-set-byte (+ +host-base+ k) 0))
    (tpu-set-byte (+ +host-base+ 0) 3) (tpu-set-byte (+ +host-base+ 1) #xFE)
    (tpu-set-byte (+ +host-base+ 2) 5) (tpu-set-byte (+ +host-base+ 3) 1)
    (tpu-read-host-memory cpu 0 0 256)
    (tpu-read-weights cpu 0 2)
    (tpu-matrix-multiply cpu 0 0 1 #b110)
    (tpu-activate cpu 0 256 1 1 0 1)
    (tpu-matrix-multiply cpu 256 1 1 #b110)
    (tpu-activate cpu 1 512 1 0 0 1)
    (tpu-write-host-memory cpu 512 1024 4)
    (tpu-halt cpu)
    (host-write-string "two layers: exc ")
    (host-write-dec (tpu-exc cpu))
    (host-write-string ", halted ")
    (host-write-dec (tpu-halted cpu))
    (host-write-string ", host 1024:")
    (dotimes (k 4) (host-write-string " ") (host-write-dec (tpu-byte (+ +host-base+ 1024 k))))
    (host-newline))
  0)
