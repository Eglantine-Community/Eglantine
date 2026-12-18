;;;; sm89cuda.lisp - SM89 through grv onto CUDA/PTX: each SM89 scalar op's plan on grv's kinds proved by SAT (grvop.lisp), a sequence of them a PTX module (grvcuda.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(let* ((*rewrites* (append *rewrites* *sm89-grv-rewrites*))
       (tiles (sm89-scalar-tiles))
       (miss (remove-if (lambda (tl)
                          (grv-op-plan (sm89-op-lambda (getf tl :op) (getf tl :rkind) (getf tl :okinds))
                                       (getf tl :rkind) (getf tl :okinds)))
                        tiles)))
  (dolist (tl miss)
    (format t "FAIL sm89->grv: ~S -> ~S~%" (getf tl :op) (getf tl :body)))
  (when miss
    (error "isel_sm89cuda: only ~D/~D SM89 ops proved on grv by SAT"
           (- (length tiles) (length miss)) (length tiles)))
  (format t "sm89->grv int/pred: ~D/~D proved by SAT~%" (length tiles) (length tiles)))

(defmacro sm89-grv-ops (ops &key (binding 0))
  (let ((*rewrites* (append *rewrites* *sm89-grv-rewrites*)))
    (grv-ops-form ops #'sm89-op-lambda binding)))

;; End-to-end SM89 -> grv -> PTX translation check
(defun sm89cuda-graph ()
  (sm89-grv-ops ((t0 isa.nvsass::iadd3-rr :u32 (:u32 :u32 :u32) (a b c))
                 (t1 (isa.nvsass::sgxt-rr (:signed . 0)) :u32 (:u32 :u32) (t0 d))
                 (t2 (isa.nvsass::flo-rr (:sh . 1) (:signed . 0) (:inv . 0)) :u32 (:u32) (t1))
                 (p0 (isa.nvsass::isetp-rr (:cmp . 1) (:signed . 0)) :bool (:u32 :u32) (t2 e))
                 (res isa.nvsass::sel-rr :u32 (:u32 :u32 :bool) (t1 t0 p0)))))

(grv-reset)
(let* ((len (progn (sm89cuda-graph) (grvcuda-compile)))
       (ptx (and (> len 0) (isa.cuda::cuda-module-text *gc-m*))))
  (unless (and (> len 0)
               (search ".visible .entry grv_kernel" ptx)
               (search "add.u32" ptx)
               (search "clz.b32" ptx)
               (search "setp.lt.u32" ptx)
               (search "selp.b32" ptx))
    (error "isel_sm89cuda: missing expected PTX instructions (len=~D why=~D kind=~D):~%~A"
           len *grvcuda-why* *grvcuda-why-kind* ptx))
  (format t "sm89->grv->cuda translate: ok (~D bytes, ~D grv nodes live)~%" len
          (loop for x below *grv-n* count (grv-live-p x))))
