;;;; dx12rdnadev.lisp - Direct3D 12 -> RDNA 2 on the device (not a ctest): a clear and a DXIL dispatch, read back from guest memory.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The target dx12rdna_dev (tests/isel/tests.cmake) on a machine with an AMD GPU and amdgpu: an 8 x 4 target of
;;;; R8G8B8A8_UNORM cleared on the 6 x 3 rectangle at 1 1 to (0.25 0.5 0.75 1.0), a draw (refused), and the
;;;; kernel of (a + b) xor 1000 run on 5 and 7. What is expected comes from the description, at build time:
;;;; the kernel's result from the DXIL operations' semantics (ISA.DXIL:DXIL-SEM-LAMBDA, evaluated), the
;;;; pixel from DX12RDNA-PACK-CLEAR. Each pixel of the target is read back: in the rectangle the pixel,
;;;; outside it what was there (0). It prints "ok" or "FAIL" a line.

(in-package :dx12rdna)

(defmacro dev-dxil-expect (ops &rest inputs)
  "the result of the integer DXIL operations OPS (GRV-OPS's form) on INPUTS, by their semantics"
  (let ((env nil) (next inputs) (last 0))
    (dolist (o ops last)
      (destructuring-bind (dst op rkind okinds args) o
        (let* ((lam (isa.dxil:dxil-sem-lambda op (isel::dxil-lane-type rkind 1)
                                              :ops (mapcar (lambda (k) (isel::dxil-lane-type k 1)) okinds)))
               (vals (mapcar (lambda (a)
                               (cond ((integerp a) a)
                                     ((assoc a env) (cdr (assoc a env)))
                                     (t (let ((v (pop next))) (push (cons a v) env) v))))
                             args)))
          (setq last (apply (eval lam) vals))
          (push (cons dst last) env))))))

(dx12rdna-define-compute-kernel *dev-k* +dev-k-n+ +dev-k-vgprs+ +dev-k-in+
  ((t0 "add" :u32 (:u32 :u32) (a b)) (t1 "xor" :u32 (:u32 :u32) (t0 1000))))
(defconstant +dev-expect+ (dev-dxil-expect ((t0 "add" :u32 (:u32 :u32) (a b)) (t1 "xor" :u32 (:u32 :u32) (t0 1000)))
                                           5 7))
(defconstant +dev-fmt+ (isa.dx12::dx12-find-value "DXGI_FORMAT_R8G8B8A8_UNORM"))

(defun present::present-pair-summary () 0)

(defun dev-say (what ok)
  (declare (type u32 ok))
  (host-write-string (if (= ok 1) "ok   " "FAIL "))
  (host-write-string what)
  (host-newline)
  ok)

(define-entry main "main" ()
  (when (= (dx12rdna-open 64 64 2) 0)
    (if (= (present:present-am-gpu) 0)
        (host-write-string "no amdgpu device: nothing run")
        (let ((px (dx12rdna-pack-clear +dev-fmt+ 0.25 0.5 0.75 1.0)) (bad 0))
          (declare (type u32 px bad))
          (dotimes (i 32) (mem-write 32 (+ #x4000 (* 4 i)) 0 :le))
          (mem-write 32 #x6000 #xFFFFFFFF :le)
          (dx12rdna-set-target 0 #x4000 32 8 4 +dev-fmt+)
          (dx12rdna-clear-rtv 0 0.25 0.5 0.75 1.0 1 1 6 3)
          (dx12rdna-draw-instanced 3 1 0 0)
          (dx12rdna-dispatch-compute *dev-k* +dev-k-n+ +dev-k-vgprs+ +dev-k-in+ 5 7 #x6000)
          (dx12rdna-end-frame)
          (dotimes (y 4)
            (dotimes (x 8)
              (let ((in (if (and (>= x 1) (< x 7) (>= y 1)) 1 0)))
                (declare (type u32 in))
                (unless (= (mem-read 32 (+ #x4000 (* y 32) (* x 4)) :le) (if (= in 1) px 0))
                  (setq bad (+ bad 1))))))
          (dev-say "the clear: each pixel of the target as it should be" (if (= bad 0) 1 0))
          (host-write-string "     the pixel ") (host-write-hex px 8) (host-write-string ", wrong ")
          (host-write-udec bad) (host-newline)
          (dev-say "the kernel's result: the DXIL semantics'" (if (= (mem-read 32 #x6000 :le) +dev-expect+) 1 0))
          (host-write-string "     got ") (host-write-udec (mem-read 32 #x6000 :le)) (host-write-string ", the semantics' ")
          (host-write-udec +dev-expect+) (host-newline)
          (dev-say "the draw refused, counted" (if (= (dx12rdna-draws-refused) 1) 1 0))))
    (host-newline)
    (dx12rdna-close))
  0)
