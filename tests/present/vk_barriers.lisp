;;;; vk_barriers.lisp - GPU-free test (present_vk_barriers): PR 10 Vulkan hazard-driven pipeline
;;;; barriers (:vk-pages bufplan-barrier, sx.lisp write tracking, vkr-emit-pre-barrier elision vs
;;;; execution-only :wait vs full memory :visible barriers).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :present)

(defparameter *vkb-fail* 0)
(defparameter *vkb-log* nil)

(defun vkb-check (label got want)
  (if (equal got want)
      (format t "ok ~A (~S)~%" label got)
      (progn
        (incf *vkb-fail*)
        (format t "FAIL ~A got=~S want=~S~%" label got want))))

;; Intercept host-vkp-raster-barrier so we can verify exact (kind src-stage dst-stage) triples GPU-free
(setf (symbol-function 'host-vkp-raster-barrier)
      (lambda (kind src dst)
        (push (list kind src dst) *vkb-log*)
        nil))

(defun vkb-main ()
  ;; 1. Verify declarative :vk-pages bufplan-barrier edges
  (vkb-check "vk barrier rect-copy->draws is :visible" (bufplan-barrier (:vk-pages rect-copy draws)) :visible)
  (vkb-check "vk barrier draws->draws is :visible" (bufplan-barrier (:vk-pages draws draws)) :visible)
  (vkb-check "vk barrier draws->picture is :visible" (bufplan-barrier (:vk-pages draws picture)) :visible)
  (vkb-check "vk barrier picture->pull is :none" (bufplan-barrier (:vk-pages picture pull)) :none)
  (vkb-check "vk barrier picture->draws is :wait" (bufplan-barrier (:vk-pages picture draws)) :wait)
  (vkb-check "vk barrier draws->pull is :visible" (bufplan-barrier (:vk-pages draws pull)) :visible)
  (vkb-check "vk barrier pull->draws is :wait" (bufplan-barrier (:vk-pages pull draws)) :wait)
  (vkb-check "vk barrier picture->hash is :none (hash reads wb, not show)" (bufplan-barrier (:vk-pages picture hash)) :none)
  (vkb-check "vk barrier pull->hash is :host" (bufplan-barrier (:vk-pages pull hash)) :host)

  ;; 2. Verify sx.lisp pass-classification write flags (*sx-wrote-mem* / *sx-wrote-out*)
  (setq *sx-mem-w* 64 *sx-mem-h* 64 *sx-mem-bits* 32)
  (sx-begin)
  (sx-mem-write (sx-gid 0) (sx-gid 1) (sx 1))
  (sx-end)
  (vkb-check "sx draws shader sets wrote-mem==1" *sx-wrote-mem* 1)
  (vkb-check "sx draws shader leaves wrote-out==0" *sx-wrote-out* 0)

  (sx-begin)
  (sx-out-write (sx-gid 0) (sx-gid 1) (sx 2) (sx 3) (sx 4))
  (sx-end)
  (vkb-check "sx picture shader leaves wrote-mem==0" *sx-wrote-mem* 0)
  (vkb-check "sx picture shader sets wrote-out==1" *sx-wrote-out* 1)

  ;; 3. Verify vkr-emit-pre-barrier exact sequence across a realistic frame:
  ;;    rect-copy(1) -> draws(2) -> draws(2) -> picture(3) -> pull(4) -> pull(4) -> draws(2) -> picture(3) -> draws(2)
  ;;    stage bitmask: 1 = COMPUTE_SHADER_BIT, 2 = TRANSFER_BIT, 3 = COMPUTE | TRANSFER
  ;;    Expected host-vkp-raster-barrier calls:
  ;;      - before rect-copy(1) (prev=0): NONE
  ;;      - rect-copy(1) -> draws(2):     (2 2 1) [:visible, TRANSFER -> COMPUTE]
  ;;      - draws(2)     -> draws(2):     (2 1 1) [:visible, COMPUTE  -> COMPUTE]
  ;;      - draws(2)     -> picture(3):   (2 1 1) [:visible, COMPUTE  -> COMPUTE]
  ;;      - picture(3)   -> pull(4):      (2 3 2) [:visible, COMPUTE|TRANSFER -> TRANSFER (transitive write visibility!)]
  ;;      - pull(4)      -> pull(4):      NONE    [:none, ELIDED (already visible to TRANSFER!)]
  ;;      - pull(4)      -> draws(2):     (1 3 1) [:wait, COMPUTE|TRANSFER -> COMPUTE, 0 memory barriers!]
  ;;      - draws(2)     -> picture(3):   (2 1 1) [:visible, COMPUTE  -> COMPUTE]
  ;;      - picture(3)   -> draws(2):     (1 1 1) [:wait, COMPUTE  -> COMPUTE, 0 memory barriers!]
  (setq *vkr-last-pass* 0
        *vkr-dirty-compute* 0
        *vkr-dirty-transfer* 0
        *vkr-readers* 0
        *vkr-barriers-visible* 0
        *vkr-barriers-wait* 0
        *vkr-barriers-elided* 0
        *vkb-log* nil)
  (dolist (p '(1 2 2 3 4 4 2 3 2))
    (vkr-emit-pre-barrier p))
  (let ((calls (nreverse *vkb-log*)))
    (vkb-check "vk emitted barrier triples"
               calls
               '((2 2 1) (2 1 1) (2 1 1) (2 3 2) (1 3 1) (2 1 1) (1 1 1)))
    (vkb-check "vk visible count==5" *vkr-barriers-visible* 5)
    (vkb-check "vk wait (exec-only) count==2" *vkr-barriers-wait* 2)
    (vkb-check "vk elided count==1 (pull->pull)" *vkr-barriers-elided* 1))

  (vkb-check "total failures" *vkb-fail* 0)
  (when (/= *vkb-fail* 0)
    (error "present_vk_barriers: ~D checks failed" *vkb-fail*))
  nil)

(vkb-main)
