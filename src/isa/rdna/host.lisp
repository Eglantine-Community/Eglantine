;;;; host.lisp - the platform: an AMD GPU through ROCm's HSA runtime, where the ROCm host's kernels run (resolute hsa).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A kit with the ROCm host (XSPE_GPU=vk-rocm or rocm) translates a guest's
;;;; shader to RDNA dwords (src/isel/rdnaxl.lisp), writes them as a code object
;;;; (elf.lisp, RDNA-CO-WRITE) and runs it through these. A resolute gives
;;;; them, no more (tools/ctil/resolute/hsa: ROCr opened with dlopen):
;;;;
;;;;   (host-hsa-open)                     ; 0 a GPU agent and its queue are up, -1 none (said)
;;;;   (host-hsa-gfx)                      ; its processor, the name's digits in hex: gfx1031 #x1031
;;;;   (host-hsa-load bytes n)             ; a code object's first N bytes -> its kernel xspe_main, 0 refused
;;;;   (host-hsa-unload kernel)
;;;;   (host-hsa-alloc bytes place)        ; PLACE 0 system memory, 1 the GPU's own -> a buffer, 0 none
;;;;   (host-hsa-free buffer)
;;;;   (host-hsa-read32 buffer i) (host-hsa-write32 buffer i v)   ; word I of a system-memory buffer
;;;;   (host-hsa-copy dst src bytes)       ; -> 0 copied, -1 refused
;;;;   (host-hsa-dispatch kernel invocations workgroup b0 b1 b2)  ; its arguments the buffers' addresses -> 0
;;;;                                       ; ran to its end, -1 not (said), waited for
;;;;   (host-hsa-dispatch-ns)              ; the last dispatch's time on the GPU, ns
;;;;   (host-hsa-close)
;;;;
;;;; A handle is a number from 1; 0 is none. Evaluated there is no GPU: every
;;;; call answers "none". tests/isel/sm53rxkit.lisp (rdna_kit_gpu) lowers
;;;; the SM53 translator, the code object writer and the interpreter with
;;;; these and runs SM53 programs on the device against the interpreter.

(in-package :isa.rdna)

(defhost host-hsa-open () (signed-byte 32) -1)
(defhost host-hsa-gfx () (unsigned-byte 32) 0)
(defhost host-hsa-load ((bytes (simple-array (unsigned-byte 8) (73728))) (n (unsigned-byte 32))) (unsigned-byte 32) 0)
(defhost host-hsa-unload ((kernel (unsigned-byte 32))) nil nil)
(defhost host-hsa-alloc ((bytes (unsigned-byte 32)) (place (unsigned-byte 32))) (unsigned-byte 32) 0)
(defhost host-hsa-free ((buffer (unsigned-byte 32))) nil nil)
(defhost host-hsa-read32 ((buffer (unsigned-byte 32)) (index (unsigned-byte 32))) (unsigned-byte 32) 0)
(defhost host-hsa-write32 ((buffer (unsigned-byte 32)) (index (unsigned-byte 32)) (v (unsigned-byte 32))) nil nil)
(defhost host-hsa-copy ((dst (unsigned-byte 32)) (src (unsigned-byte 32)) (bytes (unsigned-byte 32))) (signed-byte 32) -1)
(defhost host-hsa-dispatch ((kernel (unsigned-byte 32)) (invocations (unsigned-byte 32)) (workgroup (unsigned-byte 32))
                            (b0 (unsigned-byte 32)) (b1 (unsigned-byte 32)) (b2 (unsigned-byte 32)))
  (signed-byte 32) -1)
(defhost host-hsa-dispatch-ns () (unsigned-byte 64) 0)
(defhost host-hsa-close () nil nil)

(define-host-setting "HSA_RUNTIME" "FILE"
  "ROCm's HSA runtime library (default: libhsa-runtime64.so.1)"
  :when :gpu-rocm)
