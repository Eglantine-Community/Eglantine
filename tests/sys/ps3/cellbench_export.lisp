;;;; cellbench_export.lisp - Host verification test for tests/sys/ps3/cellbench/export_payloads.lisp.
;;;; Ensures declarative Cell PPU/SPU hardware-benchmark payload lowering, Local Store code-slot
;;;; bounds, and SPU ilhu $3 EA relocation sites stay green without requiring ps3dev.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ps3.cellplan)

(export-cellbench-payloads :h-path nil :s-path nil)
(format t "ps3_cellbench_export: ok~%")
