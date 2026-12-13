;;;; cell_dispatch.lisp - Native C99-lowered zero-allocation Cell (:ppu/:spu/:rsx) runtime
;;;; heterogeneous DAG dispatcher test (lower_cell_dispatch).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ps3.cellplan)

(defvar *cell-tbl* (make-pp-rt-table))
(defvar *cell-dag* (make-pp-rt-dag))
(declaim (type pp-rt-table *cell-tbl*)
         (type pp-rt-dag *cell-dag*))

(defun show-u32 (label v)
  (declare (type string label) (type u32 v))
  (host-write-string label)
  (host-write-udec v)
  (host-newline))

(define-entry main "main" ()
  (cell-init-rt-table *cell-tbl*)

  ;; 1. Single-op dynamic placement queries over baked :cell table (0=:ppu, 1=:spu, 2=:rsx)
  (show-u32 "tiny-scalar-dom: "
            (cell-rt-pick-domain *cell-tbl* +cell-op-scalar+ 32 128 +cell-mem-xdr+ +cell-mem-xdr+))
  (show-u32 "tiny-dispatch-dom: "
            (cell-rt-pick-domain *cell-tbl* +cell-op-dispatch+ 16 256 +cell-mem-xdr+ +cell-mem-xdr+))
  (show-u32 "simd-64k-dom: "
            (cell-rt-pick-domain *cell-tbl* +cell-op-dispatch+ 4096 65536 +cell-mem-xdr+ +cell-mem-xdr+))
  (show-u32 "simd-512k-untiled-dom: "
            (cell-rt-pick-domain *cell-tbl* +cell-op-dispatch+ 32768 524288 +cell-mem-xdr+ +cell-mem-xdr+))
  (show-u32 "rsx-draw-dom: "
            (cell-rt-pick-domain *cell-tbl* +cell-op-draw+ 65536 65536 +cell-mem-xdr+ +cell-mem-gddr3+))
  (show-u32 "rsx-gddr3-copy-dom: "
            (cell-rt-pick-domain *cell-tbl* +cell-op-copy+ 16384 65536 +cell-mem-gddr3+ +cell-mem-gddr3+))

  ;; 2. Local Store tiling & 16 KiB MFC DMA chunking helpers
  (show-u32 "tiles-64k: " (cell-rt-tile-count 65536 1))
  (show-u32 "chunks-64k: " (cell-rt-mfc-chunks 65536))
  (show-u32 "tiles-2m-dbl: " (cell-rt-tile-count 2097152 1))
  (show-u32 "chunks-2m: " (cell-rt-mfc-chunks 2097152))

  ;; 3. Full mixed-domain Cell frame DAG in C99: DCE + min-cut across :ppu/:spu/:rsx + xfer flags
  (pp-rt-dag-reset *cell-dag*)
  ;; op 0: dead clear on RT 10 (overwritten by op 1)
  (pp-rt-dag-add-op *cell-dag* +cell-op-clear+ 65536 262144 0 10 #xFFFFFFFF +cell-mem-gddr3+ 1 0)
  ;; op 1: live clear on RT 10 -> :rsx (2)
  (pp-rt-dag-add-op *cell-dag* +cell-op-clear+ 65536 262144 0 10 #xFFFFFFFF +cell-mem-gddr3+ 1 0)
  ;; op 2: tiny scalar control in XDR (res 1) -> :ppu (0)
  (pp-rt-dag-add-op *cell-dag* +cell-op-scalar+ 16 64 0 1 +cell-mem-xdr+ +cell-mem-xdr+ 1 0)
  ;; op 3: 64 KiB SIMD vertex transform (res 2) -> :spu (1)
  (pp-rt-dag-add-op *cell-dag* +cell-op-dispatch+ 4096 65536 0 2 +cell-mem-xdr+ #xFFFFFFFF 1 0)
  ;; op 4: RSX draw consuming res 2, writing RT 10 -> :rsx (2) with xfer-in=1
  (pp-rt-dag-add-op *cell-dag* +cell-op-draw+ 65536 65536 2 10 #xFFFFFFFF +cell-mem-gddr3+ 0 0)
  ;; op 5: GDDR3 copy consuming RT 10 -> :rsx (2) (avoids ~8 MB/s PPU GDDR3 readback!)
  (pp-rt-dag-add-op *cell-dag* +cell-op-copy+ 16384 65536 10 11 #xFFFFFFFF +cell-mem-gddr3+ 1 0)
  (let ((cost (cell-rt-solve-dag *cell-dag* *cell-tbl*)))
    (declare (type u64 cost))
    (show-u32 "dag-cost-nonzero: " (if (> cost 0) 1 0))
    (show-u32 "dag-op0-dead: " (aref (ppd-op-dead *cell-dag*) 0))
    (show-u32 "dag-op1-dom: "  (aref (ppd-op-domain *cell-dag*) 1))
    (show-u32 "dag-op2-dom: "  (aref (ppd-op-domain *cell-dag*) 2))
    (show-u32 "dag-op3-dom: "  (aref (ppd-op-domain *cell-dag*) 3))
    (show-u32 "dag-op4-dom: "  (aref (ppd-op-domain *cell-dag*) 4))
    (show-u32 "dag-op4-xfer: " (aref (ppd-op-xfer-in *cell-dag*) 4))
    (show-u32 "dag-op5-dom: "  (aref (ppd-op-domain *cell-dag*) 5)))

  ;; 4. Runtime SPU availability toggle -> seamless PPU fallback
  (pp-rt-set-domain-avail *cell-tbl* +cell-dom-spu+ 0)
  (show-u32 "simd-64k-no-spu-dom: "
            (cell-rt-pick-domain *cell-tbl* +cell-op-dispatch+ 4096 65536 +cell-mem-xdr+ +cell-mem-xdr+)))
