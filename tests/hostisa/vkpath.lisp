;;;; vkpath.lisp - the Vulkan present's frame (src/hostisa/gpu/vk.lisp) as the kit makes it (cmake/hostisa-kit.lisp): its vblank source held to the device's facts, and its two paths priced.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The kit's frame: the guest's 4 ms, then the scanout's calls in order, priced by lavapipe's measures
;;;; (src/isa/spirv/cost/mesa/lavapipe.lisp). First the vblank source under four builds' facts: a device with
;;;; VK_KHR_present_id and VK_KHR_present_wait, lavapipe's (neither), a spec build's (no extension guaranteed) and a
;;;; dynamic build's (the run's device decides): the anchors the solver may take, its best, and the kit's header.
;;;; Then the paths for a MAILBOX run, each its own frame: copied (two copies, the show's fence) and direct (one copy,
;;;; its present lavapipe's own measure, a frame skipped with no free image): each one's best, the order, the C. The
;;;; paths are priced only for the device their cost model was measured on: lavapipe's build chooses, RADV's and a
;;;; spec build's (no device) keep the run's own path, the C saying for which device they are unpriced.

(in-package :isel)

(defun vkpath-frame (name scanout)
  (eval `(defhostframe ,name :isa vulkan :threads unix :cpu x86-64 :refresh 16666667 :scanout ,scanout
           :steps ((guest :work 4000000 :jitter 500000)
                   ,@(let ((calls (getf scanout :issue)))
                       (loop for c in calls for i from 1
                             collect (let ((cmd (if (listp c) (cons 'vulkan c) (list 'vulkan c))))
                                       (if (= i (length calls))
                                           `(present :cmd ,cmd :scanout t)
                                           `(,(intern (format nil "CALL~D" i) :isel) :cmd ,cmd))))))
           :fibers ((machine :gpr 6 :mxcsr t :errno t :canary t :thread 0)
                    (present-tail :gpr 2 :errno t :thread 0)))))

(dolist (b '(("present_wait" ("VK_KHR_swapchain" "VK_KHR_present_id" "VK_KHR_present_wait"))
             ("lavapipe" ("VK_KHR_swapchain"))
             ("spec" nil)
             ("dynamic" :dynamic)))
  (let* ((facts (second b)) (declared (hostisa-prop 'vulkan :scanout))
         (scanout (hostisa-scanout-held 'vulkan declared facts))
         (name (intern (format nil "VK-~A" (string-upcase (first b))) :isel)))
    (vkpath-frame name scanout)
    (let ((best (first (hostisa-solve name))))
      (host-write-string (format nil "== ~A: lacks~{ ~A~}; anchors~{ ~(~A~)~}; best ~(~A ~A~), latency ~A us"
                                 (first b) (or (hostisa-scanout-lacks 'vulkan declared facts) '("nothing"))
                                 (remove-duplicates (mapcar #'hs-anchor (hostisa-solve name)))
                                 (hs-anchor best) (hs-way best) (hostisa-us (hs-latency best))))
      (host-newline)
      (hostisa-emit-kit name))))

(host-write-string "== paths, a MAILBOX run on lavapipe's measures") (host-newline)
(let ((frames (loop for p in (hostisa-prop 'vulkan :paths)
                    collect (let ((name (intern (format nil "VK-PATH-~A" (symbol-name (first p))) :isel)))
                              (vkpath-frame name (list :issue (getf (cdr p) :issue)))
                              (cons (first p) name)))))
  (dolist (f frames)
    (host-write-string (format nil "~(~A~): the present ~D ns (p99 ~D)" (car f)
                               (hostisa-step-ns 'vulkan (assoc 'present (getf (hostisa-frame (cdr f)) :steps)))
                               (hostisa-step-ns 'vulkan (assoc 'present (getf (hostisa-frame (cdr f)) :steps)) :p99)))
    (host-newline))
  (dolist (d '(("llvmpipe (10005:0)" (#x10005 0)) ("AMD Radeon RX 6700 XT (RADV NAVI22) (1002:73df)" (#x1002 #x73df))
               ("no device of this build's (XSPE_VK_LIMITS spec)" nil)))
    (let ((unpriced (hostisa-paths-unpriced 'vulkan (second d))))
      (host-write-string (format nil "== the paths for ~A: models~{ ~(~A~)~}; unpriced by~{ ~(~A~)~}" (first d)
                                 (hostisa-path-models 'vulkan) (or unpriced '("none"))))
      (host-newline)
      (if unpriced
          (hostisa-emit-paths 'vulkan nil (first d))
          (hostisa-emit-paths 'vulkan (hostisa-path-choose 'vulkan frames))))))
