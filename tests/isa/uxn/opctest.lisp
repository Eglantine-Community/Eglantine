;; [UXN11]'s opcode tester (etc/tests/opctest.tal, fetched by tests/isa/uxn/fetch.sh, not in git),
;; assembled by src/isa/uxn/asm.lisp and run by the interpreter. It checks every opcode's result
;; itself and the wrap of the stacks, the memory, the pc, the zero page, the device page and the
;; immediates, and writes each result to Console/write (#18): "pass" or "fail". *UXN-OPCTEST*, its
;; path, comes from the file before this one.
(in-package :isa.uxn)

(defun uxn-device-out (cpu port)
  (declare (type uxn cpu) (type (unsigned-byte 8) port) (ignore cpu))
  (case port
    (#x18 (host-write-char (uxn-dev8 #x18)))
    (#x0f (format t "System/state ~2,'0x~%" (uxn-dev8 #x0f))))
  nil)

(let ((rom (uxn-assemble-file *uxn-opctest*)) (cpu (make-uxn)))
  (format t "opctest.tal: ~D bytes~%" (length rom))
  (uxn-reset cpu)
  (dotimes (i (length rom)) (uxn-set-ram8 (+ #x100 i) (aref rom i)))
  (let ((n (uxn-eval cpu #x100 10000000)))
    (format t "~D instructions, the vector ~:[did not end~;ended at BRK~]~%" n (= (uxn-exc cpu) +exc-none+))))
