;; A64's atomics from four threads in the deterministic mode (lsekern.lisp):
;; 50 iterations a thread
(in-package :os.horizon.kernel)

(ref-host-file-slurp (lse-nro-path))
(lse-run 50)
