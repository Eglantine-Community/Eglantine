;;;; sem.lisp - the TPU v1's instructions: Read_Host_Memory, Read_Weights, MatrixMultiply, Activate, Write_Host_Memory.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [TPU-V1] section 2 gives what each of the five key instructions does,
;;;; not its encoding: "The CISC MatrixMultiply instruction is 12 bytes, of
;;;; which 3 are Unified Buffer address; 2 are accumulator address; 4 are
;;;; length ...; and the rest are opcode and flags." The bit layout, the
;;;; opcodes and the flags are not published. So each instruction here is a
;;;; function of its operands, and no word is decoded: the encoding is
;;;; refused, :no-public-encoding (README.md).
;;;;
;;;; Our choices, each marked, where [TPU-V1] gives no rule:
;;;; - MatrixMultiply takes the tile at the head of the Weight FIFO and
;;;;   removes it. A weight tile is 256 rows of 256 bytes: row i the weights
;;;;   from input i, its byte j the weight to output j.
;;;; - An input row is 256 bytes of the UB; output row r goes to the
;;;;   Accumulators at acc + r. The flags: bit 0 adds to the Accumulators
;;;;   (else overwrites), bit 1 the inputs are signed, bit 2 the weights are
;;;;   signed. A sum wraps to 32 bits.
;;;; - Activate reads 32-bit Accumulators and writes 8-bit UB values: the
;;;;   function (0 the identity, 1 ReLU), then an arithmetic shift right by
;;;;   SHIFT, then saturation to 8 bits (flags bit 0: signed). [TPU-V1] says
;;;;   that the activations are quantized to 8 bits, but not how.
;;;; Refused: the 16-bit modes of the Matrix Unit (:sixteen-bit), Convolve
;;;; (:convolve: its shape is not given), Sigmoid and the other nonlinear
;;;; functions (:nonlinear), pooling (:pooling), and the other instructions
;;;; that [TPU-V1] only names (:unnamed-rules).

(in-package :isa.tpu)

(defconstant +why-sixteen-bit+ 1)
(defconstant +why-convolve+ 2)
(defconstant +why-nonlinear+ 3)
(defconstant +why-pooling+ 4)
(defconstant +why-unnamed-rules+ 5)

(defmacro check-range (start len limit kind)
  `(when (> (+ ,start ,len) ,limit) (raise ,kind :address ,start)))

(defun tpu-read-host-memory (cpu host ub len)
  "Read_Host_Memory: LEN bytes from host memory at HOST to the UB at UB"
  (declare (type tpu cpu) (type (unsigned-byte 64) host ub len) (ignorable cpu))
  (with-tpu
    (check-range ub len (model-value :ub-bytes) :ub-range)
    (when (= (tpu-exc cpu) 0)
      (dotimes (i len) (set-mem 8 (+ +ub-base+ ub i) (mem 8 (+ +host-base+ host i))))))
  nil)

(defun tpu-write-host-memory (cpu ub host len)
  "Write_Host_Memory: LEN bytes from the UB at UB to host memory at HOST"
  (declare (type tpu cpu) (type (unsigned-byte 64) host ub len) (ignorable cpu))
  (with-tpu
    (check-range ub len (model-value :ub-bytes) :ub-range)
    (when (= (tpu-exc cpu) 0)
      (dotimes (i len) (set-mem 8 (+ +host-base+ host i) (mem 8 (+ +ub-base+ ub i))))))
  nil)

(defun tpu-read-weights (cpu wm tiles)
  "Read_Weights: TILES tiles from Weight Memory at WM into the Weight FIFO"
  (declare (type tpu cpu) (type (unsigned-byte 64) wm tiles))
  (with-tpu
    (let ((tile (* (model-value :n) (model-value :n))))
      (check-range wm (* tiles tile) (model-value :wm-bytes) :wm-range)
      (dotimes (k tiles)
        (when (= (tpu-exc cpu) 0)
          (if (>= (tpu-fifo-count cpu) (model-value :fifo))
              (raise :fifo-full :address (+ wm (* k tile)))
              (progn
                (setf (aref (tpu-fifo cpu) (mod (+ (tpu-fifo-head cpu) (tpu-fifo-count cpu)) (model-value :fifo)))
                      (+ wm (* k tile)))
                (setf (tpu-fifo-count cpu) (+ (tpu-fifo-count cpu) 1))))))))
  nil)

(defun tpu-value8 (b signed)
  (declare (type (unsigned-byte 8) b signed))
  (the (signed-byte 16) (if (= signed 1) (sext 8 b) b)))

(defun tpu-matrix-multiply (cpu ub acc rows flags)
  "MatrixMultiply: ROWS input rows of the UB at UB times the FIFO's head tile, to the Accumulators at ACC"
  (declare (type tpu cpu) (type (unsigned-byte 64) ub acc rows flags))
  (with-tpu
    (let ((n (model-value :n)))
      (check-range ub (* rows n) (model-value :ub-bytes) :ub-range)
      (check-range acc rows (model-value :acc-rows) :acc-range)
      (when (and (= (tpu-exc cpu) 0) (= (tpu-fifo-count cpu) 0)) (raise :no-weights :address acc))
      (when (= (tpu-exc cpu) 0)
        (let ((w (aref (tpu-fifo cpu) (tpu-fifo-head cpu)))
              (xs (bit-at flags 1)) (ws (bit-at flags 2)) (add (bit-at flags 0)))
          (declare (type (unsigned-byte 64) w))
          (setf (tpu-fifo-head cpu) (mod (+ (tpu-fifo-head cpu) 1) (model-value :fifo))
                (tpu-fifo-count cpu) (- (tpu-fifo-count cpu) 1))
          (dotimes (r rows)
            (dotimes (j n)
              (let ((s 0))
                (declare (type (signed-byte 64) s))
                (dotimes (i n)
                  (setq s (+ s (* (tpu-value8 (mem 8 (+ +ub-base+ ub (* r n) i)) xs)
                                  (tpu-value8 (mem 8 (+ +wm-base+ w (* i n) j)) ws)))))
                (tpu-set-acc (+ acc r) j (+ (wrap 64 s) (if (= add 1) (tpu-acc (+ acc r) j) 0))))))))))
  nil)

(defun tpu-convolve (cpu)
  (declare (type tpu cpu) (ignorable cpu))
  (with-tpu (raise :refused :address +why-convolve+))
  nil)

(defun tpu-activate (cpu acc ub rows fn shift flags)
  "Activate: ROWS rows of the Accumulators at ACC through FN, to 8-bit values in the UB at UB"
  (declare (type tpu cpu) (type (unsigned-byte 64) acc ub rows fn shift flags))
  (with-tpu
    (let ((n (model-value :n)))
      (cond ((> fn 1) (raise :refused :address +why-nonlinear+))
            (t (check-range ub (* rows n) (model-value :ub-bytes) :ub-range)
               (check-range acc rows (model-value :acc-rows) :acc-range)))
      (when (= (tpu-exc cpu) 0)
        (dotimes (r rows)
          (dotimes (j n)
            (let* ((v (sext 32 (tpu-acc (+ acc r) j)))
                   (f (if (and (= fn 1) (< v 0)) 0 v))
                   (q (ash f (- (min shift 63))))
                   (lo (if (= (bit-at flags 0) 1) -128 0)) (hi (if (= (bit-at flags 0) 1) 127 255)))
              (declare (type (signed-byte 64) v f q))
              (set-mem 8 (+ +ub-base+ ub (* r n) j) (wrap 8 (max lo (min hi q))))))))))
  nil)

(defun tpu-sync (cpu)
  "the synchronizations: each instruction here ends before the next starts, so a sync has nothing to wait for"
  (declare (type tpu cpu) (ignore cpu))
  nil)

(defun tpu-nop (cpu) (declare (type tpu cpu) (ignore cpu)) nil)

(defun tpu-halt (cpu)
  (declare (type tpu cpu))
  (setf (tpu-halted cpu) 1)
  nil)

(defun tpu-refused-insn (cpu why)
  "set configuration, interrupt host, debug-tag, the alternate host reads and writes, the 16-bit modes,
   pooling: [TPU-V1] names them and gives no rule"
  (declare (type tpu cpu) (type (unsigned-byte 8) why) (ignorable cpu))
  (with-tpu (raise :refused :address why))
  nil)
