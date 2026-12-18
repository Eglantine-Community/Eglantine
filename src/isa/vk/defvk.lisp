;;;; defvk.lisp - Vulkan as an ISA: DEFVK, the reference model, canonical enumerations.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A Vulkan command is an instruction; its operands are its parameters and
;;;; the structs they point to. DEFVK gives a command's semantics as effects
;;;; on the abstract graphics state (src/core/gfx.lisp):
;;;;
;;;;   (defvk vkCmdSetViewport (first count viewports)
;;;;     (dotimes (i count)
;;;;       (let ((v (+ first i)))
;;;;         (setf (gs viewport v x) (vk-in viewports i :x)
;;;;               ...))))
;;;;
;;;; * The parameters name the command's parameters in order, without the
;;;;   VkCommandBuffer of a vkCmd* (the state GFX stands for it). DEFVK checks
;;;;   the count against the registry.
;;;; * A scalar parameter is its value: uint32_t, VkBool32, enums and 32-bit
;;;;   flags u32; int32_t s32; VkDeviceSize, 64-bit flags and handles u64;
;;;;   float single-float. A pointer (or C array) parameter is a host
;;;;   address (arena.lisp).
;;;; * (vk-in p i :path) reads member PATH of element I of what pointer
;;;;   parameter P points to, with P's registry type; (vk-in p :path) is
;;;;   element 0; (vk-in p i) an element of a scalar array. (vk-out p i v)
;;;;   writes an element (an output handle).
;;;; * (vk->gfx kind x) turns a Vulkan enumerant into the canonical code;
;;;;   (vk-bool x) a VkBool32 into a u1.
;;;; * Options before the body: a docstring, (:cost class) (cost.lisp),
;;;;   (:inputs "vkCommand" ...): the commands that make the objects its
;;;;   parameters name, which a plan that takes it makes first (cost.lisp:
;;;;   vkCmdBindDescriptorSets binds a set that vkAllocateDescriptorSets
;;;;   and vkUpdateDescriptorSets made).
;;;;
;;;; The body is static Lisp. DEFVK records it unexpanded (VK-SEM-BODY) for
;;;; the matcher, and the fields it assigns (VK-WRITES); and it defines
;;;; (VK/NAME vk args...), which applies the command to the reference model
;;;; VK: the state GFX of the command buffer being recorded, the arena the
;;;; pointers point into, and the pipelines created so far.

(in-package :isa.vk)

(defmacro vk-pipeline-capacity () 16)

(defstruct (vk-model (:conc-name vkm-))
  (gfx (make-gfx) :type gfx)
  (arena (make-vk-arena) :type vk-arena)
  ;; pipeline handle h (1-based) is element h-1: its baked state and the
  ;; dynamic states it leaves to commands (bits, see VK-DYNAMIC-BIT)
  (pipes (let ((v (make-array (vk-pipeline-capacity))))
           (dotimes (i (vk-pipeline-capacity) v) (setf (aref v i) (make-gfx))))
   :type (simple-array gfx (16)))
  (pipe-dynamic (make-array (vk-pipeline-capacity) :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (16)))
  (pipe-count 0 :type (unsigned-byte 8))
  ;; descriptor set s (handle (VK-SET-HANDLE s)) holds, for binding b at element s * 21 + b, what
  ;; vkUpdateDescriptorSets wrote there: the descriptor's type + 1 (0: nothing), view, sampler, layout
  (set-type (make-array (* 16 21) :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (336)))
  (set-view (make-array (* 16 21) :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (336)))
  (set-sampler (make-array (* 16 21) :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (336)))
  (set-layout (make-array (* 16 21) :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (336)))
  (set-count 0 :type (unsigned-byte 8))
  ;; monotonic handle counter and live object count for general lifecycle tracking
  (next-handle 1 :type (unsigned-byte 32))
  (live-count 0 :type (unsigned-byte 32))
  ;; compute pipelines (16 slots, tagged #xC900000000)
  (compute-pipe-module (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (16)))
  (compute-pipe-count 0 :type (unsigned-byte 8))
  (cmd-compute-pipeline 0 :type (unsigned-byte 64))
  ;; buffers (32 slots, tagged #xB000000000)
  (buf-size (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (buf-usage (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (32)))
  (buf-mem (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (buf-mem-off (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (buf-bda (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (buf-alive 0 :type (unsigned-byte 32))
  (buf-count 0 :type (unsigned-byte 8))
  ;; images (32 slots, tagged #x1A00000000)
  (img-format (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (32)))
  (img-width (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (32)))
  (img-height (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (32)))
  (img-depth (make-array 32 :element-type '(unsigned-byte 32) :initial-element 1)
   :type (simple-array (unsigned-byte 32) (32)))
  (img-mips (make-array 32 :element-type '(unsigned-byte 32) :initial-element 1)
   :type (simple-array (unsigned-byte 32) (32)))
  (img-layers (make-array 32 :element-type '(unsigned-byte 32) :initial-element 1)
   :type (simple-array (unsigned-byte 32) (32)))
  (img-tiling (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (32)))
  (img-usage (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (32)))
  (img-layout (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (32)))
  (img-mem (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (img-mem-off (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (img-alive 0 :type (unsigned-byte 32))
  (img-count 0 :type (unsigned-byte 8))
  ;; device memory (32 slots, tagged #xAE00000000)
  (mem-size (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (mem-type (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (32)))
  (mem-mapped (make-array 32 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (32)))
  (mem-map-ptr (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (mem-map-off (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (mem-map-size (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (mem-alive 0 :type (unsigned-byte 32))
  (mem-count 0 :type (unsigned-byte 8))
  (mem-flush-count 0 :type (unsigned-byte 32))
  (mem-inval-count 0 :type (unsigned-byte 32))
  ;; command buffer recording & extended state
  (cmd-recording 0 :type (unsigned-byte 8))
  (cmd-begin-flags 0 :type (unsigned-byte 32))
  (cmd-device-mask 1 :type (unsigned-byte 32))
  (cmd-exec-count 0 :type (unsigned-byte 32))
  (cmd-subpass 0 :type (unsigned-byte 32))
  (cmd-renderpass 0 :type (unsigned-byte 64))
  (cmd-framebuffer 0 :type (unsigned-byte 64))
  (cmd-line-raster-mode 0 :type (unsigned-byte 32))
  (cmd-tess-origin 0 :type (unsigned-byte 32))
  ;; push constants (256 bytes)
  (push-constants (make-array 256 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (256)))
  (push-stages 0 :type (unsigned-byte 32))
  ;; descriptor buffers (8 slots) and layouts (16 slots)
  (desc-buf-addr (make-array 8 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (8)))
  (desc-buf-usage (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (8)))
  (desc-buf-count 0 :type (unsigned-byte 8))
  (desc-set-buf-idx (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (8)))
  (desc-set-buf-off (make-array 8 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (8)))
  (desc-embedded-mask 0 :type (unsigned-byte 32))
  (dsl-binding-count (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (16)))
  (dsl-size (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (16)))
  (dsl-count 0 :type (unsigned-byte 8))
  ;; descriptor update templates (16 templates x 8 entries = 128)
  (dut-entry-count (make-array 16 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (16)))
  (dut-dst-binding (make-array 128 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (128)))
  (dut-desc-count (make-array 128 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (128)))
  (dut-desc-type (make-array 128 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (128)))
  (dut-offset (make-array 128 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (128)))
  (dut-stride (make-array 128 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (128)))
  (dut-count 0 :type (unsigned-byte 8))
  ;; synchronisation: fences, events, semaphores (32 slots each) and barriers
  (fence-signaled 0 :type (unsigned-byte 32))
  (fence-alive 0 :type (unsigned-byte 32))
  (fence-count 0 :type (unsigned-byte 8))
  (event-signaled 0 :type (unsigned-byte 32))
  (event-alive 0 :type (unsigned-byte 32))
  (event-count 0 :type (unsigned-byte 8))
  (sem-value (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (sem-timeline 0 :type (unsigned-byte 32))
  (sem-alive 0 :type (unsigned-byte 32))
  (sem-count 0 :type (unsigned-byte 8))
  (barrier-count 0 :type (unsigned-byte 32))
  (last-src-stage 0 :type (unsigned-byte 64))
  (last-dst-stage 0 :type (unsigned-byte 64))
  ;; query pools (16 pools x 32 queries = 512)
  (qp-type (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (16)))
  (qp-qcount (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (16)))
  (qp-values (make-array 512 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (512)))
  (qp-avail (make-array 512 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (512)))
  (qp-count 0 :type (unsigned-byte 8))
  (qp-active-pool 0 :type (unsigned-byte 64))
  (qp-active-idx 0 :type (unsigned-byte 32))
  (qp-timestamp 0 :type (unsigned-byte 64))
  ;; compute dispatches, indirect-count draws, transfers, off-pass clears, queue ops
  (dispatch-serial 0 :type (unsigned-byte 32))
  (dispatch-x 0 :type (unsigned-byte 32))
  (dispatch-y 0 :type (unsigned-byte 32))
  (dispatch-z 0 :type (unsigned-byte 32))
  (dispatch-base-x 0 :type (unsigned-byte 32))
  (dispatch-base-y 0 :type (unsigned-byte 32))
  (dispatch-base-z 0 :type (unsigned-byte 32))
  (dispatch-indirect-buf 0 :type (unsigned-byte 64))
  (dispatch-indirect-off 0 :type (unsigned-byte 64))
  (draw-count-buf 0 :type (unsigned-byte 64))
  (draw-count-off 0 :type (unsigned-byte 64))
  (transfer-serial 0 :type (unsigned-byte 32))
  (last-src-obj 0 :type (unsigned-byte 64))
  (last-dst-obj 0 :type (unsigned-byte 64))
  (last-transfer-size 0 :type (unsigned-byte 64))
  (last-fill-data 0 :type (unsigned-byte 32))
  (image-clear-serial 0 :type (unsigned-byte 32))
  (last-clear-image 0 :type (unsigned-byte 64))
  (submit-count 0 :type (unsigned-byte 32))
  (present-count 0 :type (unsigned-byte 32))
  (sparse-bind-count 0 :type (unsigned-byte 32))
  ;; swapchains (8 slots)
  (sc-image-count (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (8)))
  (sc-next-image (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (8)))
  (sc-width (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (8)))
  (sc-height (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (8)))
  (sc-format (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (8)))
  (sc-present-id (make-array 8 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (8)))
  (sc-alive 0 :type (unsigned-byte 8))
  (sc-count 0 :type (unsigned-byte 8))
  ;; render passes, framebuffers, pipeline caches (16 slots each)
  (rp-att-count (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (16)))
  (rp-subpass-count (make-array 16 :element-type '(unsigned-byte 32) :initial-element 1)
   :type (simple-array (unsigned-byte 32) (16)))
  (rp-count 0 :type (unsigned-byte 8))
  (fb-width (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (16)))
  (fb-height (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (16)))
  (fb-layers (make-array 16 :element-type '(unsigned-byte 32) :initial-element 1)
   :type (simple-array (unsigned-byte 32) (16)))
  (fb-att-count (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (16)))
  (fb-count 0 :type (unsigned-byte 8))
  (pc-size (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (16)))
  (pc-count 0 :type (unsigned-byte 8))
  ;; private data (32 entries: slot, object, value)
  (pd-slot (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (pd-obj (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (pd-val (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (32)))
  (pd-count 0 :type (unsigned-byte 8))
  ;; debug utils tracking
  (debug-label-depth 0 :type (unsigned-byte 32))
  (queue-label-depth 0 :type (unsigned-byte 32))
  (debug-msg-count 0 :type (unsigned-byte 32))
  (debug-name-count 0 :type (unsigned-byte 32))
  (debug-tag-count 0 :type (unsigned-byte 32)))

(defun vk-model-reset (vk)
  "Reset guest vk-model arena, pipeline/set counters, and core:gfx clear/draw serials."
  (declare (type vk-model vk))
  (vka-reset (vkm-arena vk))
  (setf (vkm-pipe-count vk) 0 (vkm-set-count vk) 0
        (core:gfx-clear-serial (vkm-gfx vk)) 0 (core:gfx-draw-serial (vkm-gfx vk)) 0)
  0)

(defmacro vk-set-capacity () 16)
(defmacro vk-set-handle (s) `(logior #x5E7000000000 ,s))
(defmacro vk-set-index (handle) `(logand ,handle #xFF))
(defmacro vk-tag-handle (tag idx) `(logior (ash ,tag 32) ,idx))
(defmacro vk-handle-index (handle) `(logand ,handle #xFFFFFFFF))

(defun vk-alloc-handle (vk tag)
  "allocate a fresh tagged handle and count it as live"
  (declare (type vk-model vk) (type (unsigned-byte 32) tag))
  (let ((id (vkm-next-handle vk)))
    (setf (vkm-next-handle vk) (+ id 1)
          (vkm-live-count vk) (+ (vkm-live-count vk) 1))
    (vk-tag-handle tag id)))

(defun vk-release-handle (vk handle)
  "release a non-null handle, decrementing the live object counter"
  (declare (type vk-model vk) (type (unsigned-byte 64) handle))
  (when (and (/= handle 0) (> (vkm-live-count vk) 0))
    (setf (vkm-live-count vk) (- (vkm-live-count vk) 1)))
  nil)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defun vk-lisp-name (name)
    "vkCmdSetViewportWithCount -> \"CMD-SET-VIEWPORT-WITH-COUNT\""
    (let ((s (if (and (> (length name) 2) (string= (subseq name 0 2) "vk")) (subseq name 2) name))
          (out nil))
      (dotimes (i (length s))
        (let ((c (char s i)))
          (when (and (> i 0) (upper-case-p c)
                     (or (lower-case-p (char s (1- i))) (digit-char-p (char s (1- i)))))
            (push #\- out))
          (push (char-upcase c) out)))
      (coerce (nreverse out) 'string)))

  (defun vk-sem-fn-name (name)
    (intern (concatenate 'string "VK/" (vk-lisp-name name)) :isa.vk))

  (defun vk-param-type (m)
    "the Lisp type of a command parameter's value"
    (if (or (> (vkm-ptr m) 0) (vkm-array m))
        '(unsigned-byte 64)
        (let ((c (vk-scalar-class (vkm-type m) 0)))
          (cond ((eq c :float) 'single-float)
                ((eq c :struct) (error "~A is passed by value" (vkm-name m)))
                ((eq c :ptr) '(unsigned-byte 64))
                ((third c) `(signed-byte ,(* 8 (second c))))
                (t `(unsigned-byte ,(* 8 (second c))))))))

  (defun vk-semantic-params (cmd)
    "the parameters DEFVK names: a vkCmd*'s without its command buffer"
    (let ((ps (vkc-params cmd)))
      (if (and ps (string= (vkm-type (car ps)) "VkCommandBuffer")) (cdr ps) ps)))

  (defun vk-rewrite (body params)
    "BODY with (vk-in p ...) and (vk-out p ...) given P's registry type"
    (cond ((atom body) body)
          ((and (member (car body) '(vk-in vk-out)) (assoc (second body) params))
           (let* ((m (cdr (assoc (second body) params)))
                  (args (cddr body)))
             (if (eq (car body) 'vk-out)
                 `(vk-set vk-mem ,(vkm-type m) (vk-elt ,(vkm-type m) ,(second body) ,(first args))
                          ,(vk-rewrite (second args) params))
                 (let ((i (if (or (null args) (keywordp (first args))) 0 (first args)))
                       (path (find-if #'keywordp args)))
                   `(vk-read vk-mem ,(vkm-type m) (vk-elt ,(vkm-type m) ,(second body) ,(vk-rewrite i params))
                             ,@(and path (list path)))))))
          (t (mapcar (lambda (x) (vk-rewrite x params)) body)))))

(defmacro defvk (name params &body body)
  (let* ((cmd (vk-find-command name))
         (regs (vk-semantic-params cmd))
         (doc (and (stringp (car body)) (cdr body) (pop body)))
         (options (loop while (and (consp (car body)) (member (caar body) '(:cost :inputs))) collect (pop body)))
         (cost (second (assoc :cost options)))
         (inputs (cdr (assoc :inputs options)))
         (fn (vk-sem-fn-name (vkc-name cmd))))
    (unless (= (length params) (length regs))
      (error "~A takes ~D parameters (~{~A~^ ~}), not ~D" (vkc-name cmd) (length regs)
             (mapcar #'vkm-name regs) (length params)))
    (let ((pairs (mapcar #'cons params regs)))
      `(progn
         (eval-when (:compile-toplevel :load-toplevel :execute)
           (setf (vkc-sem (vk-find-command ',name))
                 (list :params ',params :body ',body :cost ',cost :inputs ',inputs :fn ',fn :doc ,doc
                       :writes (gfx-collect-writes ',body))))
         (defun ,fn (vk ,@params)
           (declare (type vk-model vk)
                    ,@(mapcar (lambda (p) `(type ,(vk-param-type (cdr p)) ,(car p))) pairs)
                    (ignorable ,@params))
           (let ((vk-mem (vkm-arena vk)) (gfx (vkm-gfx vk)))
             (declare (ignorable vk-mem gfx))
             ,@(vk-rewrite body pairs)))
         ',fn))))

(defun vk-sem-body (name)
  "the semantics of command NAME as DEFVK recorded it: (params . body)"
  (let ((s (vkc-sem (vk-find-command name))))
    (cons (getf s :params) (getf s :body))))

(defun vk-writes (name)
  "the (group field) pairs of the graphics state that command NAME assigns"
  (getf (vkc-sem (vk-find-command name)) :writes))

;;; ---- canonical enumerations <-> Vulkan values ------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *vk-enum-maps* nil "((kind . ((vulkan-value . code) ...)) ...)")

  (defun vk-enum-map (kind)
    (or (cdr (assoc kind *vk-enum-maps*)) (error "no Vulkan map for ~S" kind))))

;; (define-vk-enum kind "VK_PREFIX_"): code c of KIND is the Vulkan value
;; named prefix + the name of c (upper case, _ for -), with _BIT, _EXT or
;; _KHR appended if that is the registry's name. Names Vulkan lacks stay
;; unmapped.
(defmacro define-vk-enum (kind prefix)
  (let ((pairs nil) (code 0))
    (dolist (n (gfx-enum-names kind))
      (let ((base (concatenate 'string prefix (substitute #\_ #\- (symbol-name n)))))
        (dolist (suffix '("" "_BIT" "_EXT" "_KHR"))
          (let ((v (vk-find-value (concatenate 'string base suffix) nil)))
            (when v (push (cons v code) pairs) (return)))))
      (incf code))
    `(eval-when (:compile-toplevel :load-toplevel :execute)
       (setq *vk-enum-maps* (cons '(,kind ,@(nreverse pairs)) (remove ',kind *vk-enum-maps* :key #'car)))
       ',kind)))

(defmacro vk->gfx (kind x)
  "the canonical code of the Vulkan value X of enumeration KIND"
  (let ((m (vk-enum-map kind)))
    (if (every (lambda (p) (= (car p) (cdr p))) m)
        x
        `(case ,x ,@(mapcar (lambda (p) `(,(car p) ,(cdr p))) m) (otherwise 0)))))

(defmacro gfx->vk (kind x)
  "the Vulkan value of the canonical code X of enumeration KIND (0 if Vulkan lacks it)"
  (let ((m (vk-enum-map kind)))
    (if (every (lambda (p) (= (car p) (cdr p))) m)
        x
        `(case ,x ,@(mapcar (lambda (p) `(,(cdr p) ,(car p))) m) (otherwise 0)))))

(defmacro vk-bool (x) `(b2i (/= ,x 0)))

(define-vk-enum topology "VK_PRIMITIVE_TOPOLOGY_")
(define-vk-enum cull-mode "VK_CULL_MODE_")
(define-vk-enum front-face "VK_FRONT_FACE_")
(define-vk-enum polygon-mode "VK_POLYGON_MODE_")
(define-vk-enum provoking-vertex "VK_PROVOKING_VERTEX_MODE_")
(define-vk-enum compare-op "VK_COMPARE_OP_")
(define-vk-enum stencil-op "VK_STENCIL_OP_")
(define-vk-enum blend-factor "VK_BLEND_FACTOR_")
(define-vk-enum blend-op "VK_BLEND_OP_")
(define-vk-enum logic-op "VK_LOGIC_OP_")
(define-vk-enum index-type "VK_INDEX_TYPE_")
(define-vk-enum input-rate "VK_VERTEX_INPUT_RATE_")
(define-vk-enum descriptor-type "VK_DESCRIPTOR_TYPE_")

;;; ---- dynamic states as bits ------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *vk-dynamic-list* nil
    "(states . list): VK-DYNAMIC-LIST's list and the *VK-DYNAMIC-STATES* it was made from")

  (defun vk-dynamic-list ()
    "((VK_DYNAMIC_STATE_ name . command) ...) in registry order: bit i is element i. Made again only when
     *VK-DYNAMIC-STATES* is another list (VK-DYNAMIC-STATE makes a new one): the pipeline macros ask for it
     once per field"
    (unless (eq (car *vk-dynamic-list*) *vk-dynamic-states*)
      (let ((out nil))
        (dolist (d *vk-dynamic-states*)
          (dolist (c (getf (cdr d) :commands))
            (when (second c) (pushnew (cons (second c) (first c)) out :key #'car :test #'string=))))
        (setq *vk-dynamic-list* (cons *vk-dynamic-states* (nreverse out)))))
    (cdr *vk-dynamic-list*))

  (defun vk-dynamic-bit (state)
    (or (position (string state) (vk-dynamic-list) :key #'car :test #'string-equal)
        (error "~A is not a dynamic state of the selection" state))))

(defmacro vk-dynamic-bit-of (state)
  "the bit number of the VkDynamicState named STATE"
  (vk-dynamic-bit state))

(defmacro vk-dynamic-mask (value)
  "the bit (as a mask) of the VkDynamicState VALUE, 0 for one outside the model"
  `(case ,value
     ,@(let ((i -1))
         (mapcar (lambda (d) (incf i) `(,(vk-find-value (car d)) ,(ash 1 i)))
                 (vk-dynamic-list)))
     (otherwise 0)))
