;;;; state.lisp - the TPU v1's model and state: the sizes of [TPU-V1] as model properties, the memories, the Weight FIFO.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [TPU-V1] section 2: a Matrix Multiply Unit of 256x256 8-bit MACs; 4 MiB
;;;; of 32-bit Accumulators, 4096 of 256 elements; a 24 MiB Unified Buffer
;;;; (UB); a Weight FIFO four tiles deep, a tile 64 KiB (256 x 256 weights);
;;;; an off-chip Weight Memory of 8 GiB; host memory over PCIe. Each size is a
;;;; property of the model tpu-v1.
;;;;
;;;; The memories are regions of one sparse space of 2^36 bytes (core's wide
;;;; space): our layout, which [TPU-V1] does not give.
;;;;   +wm-base+    0          the Weight Memory, 8 GiB
;;;;   +ub-base+    2^33       the Unified Buffer, one byte for each 8-bit value
;;;;   +acc-base+   2^33+2^25  the Accumulators, 4 bytes (little-endian) for each
;;;;   +host-base+  2^34       a window of 2^34 bytes on host memory

(in-package :isa.tpu)

(define-model-family tpu)
(defmodel tpu-v1 :family tpu :doc "the TPU of [TPU-V1] (2015)"
  :n 256 :acc-rows 4096 :ub-bytes 25165824 :fifo 4 :wm-bytes 8589934592)

(defstruct (tpu (:conc-name tpu-))
  (fifo (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (4)))     ; the tiles' Weight Memory addresses, the head at fifo-head
  (fifo-head 0 :type (unsigned-byte 8))
  (fifo-count 0 :type (unsigned-byte 8))
  (halted 0 :type (unsigned-byte 8))
  (pc 0 :type (unsigned-byte 32))
  (npc 0 :type (unsigned-byte 32))
  (exc 0 :type (unsigned-byte 8))
  (fault 0 :type (unsigned-byte 64)))

(defconstant +exc-none+ 0)
(defconstant +exc-ub-range+ 1)      ; an access past the Unified Buffer
(defconstant +exc-acc-range+ 2)     ; past the Accumulators
(defconstant +exc-wm-range+ 3)      ; past the Weight Memory
(defconstant +exc-fifo-full+ 4)     ; Read_Weights with four tiles in the FIFO
(defconstant +exc-no-weights+ 5)    ; MatrixMultiply with no tile in the FIFO
(defconstant +exc-refused+ 6)       ; a part that is not described (README.md), the reason's number in fault

(defconstant +wm-base+ 0)
(defconstant +ub-base+ #x200000000)
(defconstant +acc-base+ #x202000000)
(defconstant +host-base+ #x400000000)

(defexceptions tpu :place (tpu-exc cpu)
  :record ((:address (tpu-fault cpu) 64))
  :kinds ((:ub-range +exc-ub-range+) (:acc-range +exc-acc-range+) (:wm-range +exc-wm-range+)
          (:fifo-full +exc-fifo-full+) (:no-weights +exc-no-weights+) (:refused +exc-refused+)))
(defregs tpu
  (fifo-count :width 8 :slot tpu-fifo-count :doc "the tiles in the Weight FIFO"))
(defcontrol tpu :pc (tpu-pc cpu) :npc (tpu-npc cpu) :addr-width 32 :insn-bytes 12 :rel-base :pc)
(defmem tpu :order :le :addr-width 64 :space 36)
(defisa tpu-v1 :width 96 :endian :little :state tpu
  :doc "Google's TPU v1: the semantics of its five key instructions; the encoding is refused")

(defmacro with-tpu (&body body) `(with-isa (tpu-v1) ,@body))

(defun tpu-byte (a)
  (declare (type (unsigned-byte 64) a))
  (with-tpu (the (unsigned-byte 8) (mem 8 a))))

(defun tpu-set-byte (a v)
  (declare (type (unsigned-byte 64) a) (type (unsigned-byte 8) v))
  (with-tpu (set-mem 8 a v))
  nil)

(defun tpu-acc (row col)
  "Accumulator ROW, element COL, as 32 bits"
  (declare (type (unsigned-byte 32) row col))
  (with-tpu (the (unsigned-byte 32) (mem 32 (+ +acc-base+ (* 4 (+ (* row (model-value :n)) col)))))))

(defun tpu-set-acc (row col v)
  (declare (type (unsigned-byte 32) row col) (type (unsigned-byte 64) v))
  (with-tpu (set-mem 32 (+ +acc-base+ (* 4 (+ (* row (model-value :n)) col))) (wrap 32 v)))
  nil)
