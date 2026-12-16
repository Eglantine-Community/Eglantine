;;;; hostisa-kit.lisp - the kit's frame on this build's hosts, solved, its table written as C (cmake/hostisa.cmake).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hostisa.md. Loaded after src/isel/hostisa.lisp, the build's hosts' tables (src/hostisa/<option>/<host>.lisp)
;;;; and <gen>/hostisa_build.lisp (*KIT-HOST-ROWS*: the (VAR HOST) rows with a table, *KIT-HOST-CPU*, *KIT-GUEST-NS*).
;;;;
;;;; Who shows the frame: a GPU host whose table says :presents (Vulkan: its swapchain), else the window's
;;;; (:shows-picture: a picture in memory, the software rasterizer's, through the window back end), else the
;;;; platform's own display (DOS's VBE). The frame: the guest's (its host time the build's estimate, the run's
;;;; measure replacing it), the GPU host's :work commands (the software rasterizer's raster), the present's issue.
;;;;
;;;; The GPU host's facts (KIT-GPU-FACTS: a Vulkan build's device extensions) decide whether the scanout's vblank
;;;; source may be aimed at (HOSTISA-SCANOUT-HELD); a present ISA with :paths gets a frame of each, and the header
;;;; says the best (HOSTISA-PATH-CHOOSE). The kit's rows are the scanout's frame (Vulkan: the copied path, FIFO's).

(in-package :isel)

;; the header once in a unit: the platform resolute reads the window's choices (unix.c), and framewait.h the frame's
(host-write-string "#ifndef HOSTISA_KIT_H") (host-newline)
(host-write-string "#define HOSTISA_KIT_H 1") (host-newline)

(defun kit-isa (var)
  "the ISA of the build's host of option VAR (\"XSPE_GPU\" ...), or nil"
  (let ((row (find var *kit-host-rows* :key #'first :test #'string=)))
    (when row
      (car (find-if (lambda (i) (let ((r (getf (cdr i) :row))) (and r (string= (first r) var) (string= (second r) (second row)))))
                    *hostisas*)))))

;; The GPU host's facts for its sources' :needs: a Vulkan build's (gen/vklimits.lisp, src/isa/vk/limits.lisp), its
;; device's extensions where the build has a device's (XSPE_VK_LIMITS device or profile), none for spec (no extension
;; is guaranteed), :dynamic for dynamic (the run's device says); nil for any other GPU host
(defun kit-gpu-facts ()
  (let ((p (find-package :isa.vk)))
    (when p
      (let ((src (symbol-value (find-symbol "*VK-LIMITS-SOURCE*" p))))
        (cond ((eq src :device) (symbol-value (find-symbol "*VK-DEVICE-EXTENSIONS*" p)))
              ((eq src :dynamic) :dynamic)
              (t nil))))))

;; The build's device for the present's paths (HOSTISA-PATHS-UNPRICED): a Vulkan build's (VENDOR DEVICE) and its name
;; where the build has a device's facts; nil and what the build has in its place otherwise
(defun kit-gpu-device ()
  (let ((p (find-package :isa.vk)))
    (if (null p)
        (list nil "this build's GPU host")
        (let ((src (symbol-value (find-symbol "*VK-LIMITS-SOURCE*" p)))
              (info (symbol-value (find-symbol "*VK-LIMITS-INFO*" p))))
          (if (and (eq src :device) (getf info :vendor-id))
              (list (list (getf info :vendor-id) (getf info :device-id))
                    (format nil "~A (~(~x:~x~))" (getf info :name) (getf info :vendor-id) (getf info :device-id)))
              (list nil (format nil "no device of this build's (XSPE_VK_LIMITS ~(~A~))" src)))))))

(defun kit-frame (name present gpu threads wait scanout issue work)
  "the kit's frame NAME: the guest's, the GPU host's :work commands, the scanout's ISSUE calls in order"
  (eval `(defhostframe ,name :isa ,present :threads ,threads :wait ,wait :cpu ,*kit-host-cpu* :refresh 16666667
           :scanout ,scanout
           :steps ((guest :work ,*kit-guest-ns* :jitter 500000)
                   ,@(mapcar (lambda (c) `(,(intern (string-upcase (car c)) :isel) :cmd (,gpu ,(car c)) :counts (:pixels 307200))) work)
                   ;; the scanout's calls in order (a list: the API's, src/isa's; a call may carry its path's
                   ;; price group, (CALL :group G :p99 NS)), the last shows
                   ,@(let ((calls (if (listp issue) issue (list issue))))
                       (loop for c in calls for i from 1
                             collect (let ((cmd (if (listp c) (cons present c) (list present c))))
                                       (if (= i (length calls))
                                           `(present :cmd ,cmd :scanout t)
                                           `(,(intern (format nil "CALL~D" i) :isel) :cmd ,cmd))))))
           :fibers ((machine :gpr 6 :mxcsr t :errno t :canary t :thread 0)
                    (present-tail :gpr 2 :errno t :thread 0)))))

(let* ((gpu (kit-isa "XSPE_GPU")) (win (kit-isa "XSPE_WINDOW_HOST")) (plat (kit-isa "XSPE_PLATFORM"))
       (wait (kit-isa "XSPE_WAIT_HOST"))
       (present (cond ((and gpu (hostisa-prop gpu :presents)) gpu)
                      ((and win (hostisa-prop win :shows-picture)) win)
                      ((and plat (hostisa-prop plat :shows-picture)) plat)))
       (threads (or plat (error "hostisa-kit: no platform table (src/hostisa/platform/<XSPE_PLATFORM>.lisp)")))
       (facts (and present (eq present gpu) (kit-gpu-facts)))
       (declared (and present (hostisa-prop present :scanout)))
       (scanout (and declared (hostisa-scanout-held present declared facts)))
       (lacks (and declared (hostisa-scanout-lacks present declared facts)))
       (issue (and scanout (getf scanout :issue)))
       (work (and gpu (not (eq gpu present))
                  (remove-if-not (lambda (c) (eq (getf (cdr c) :kind) :work)) (hostisa-calls gpu)))))
  (if (not issue)
      ;; nothing shows a frame on a schedule (no table for this GPU host and window): the table says so, and the run
      ;; loop keeps pace-wait
      (progn (host-write-string "#ifndef HOSTISA_CONSTANTS_ONLY") (host-newline)
             (host-write-string "/* hostisa: no present path with a command table in this build: the run loop paces */")
             (host-newline)
             (host-write-string "#define HOSTISA_KIT 0") (host-newline)
             (host-write-string "#define HOSTISA_VBLANK 0") (host-newline)
             (host-write-string "#define HOSTISA_REFRESH_NS 16666667ull") (host-newline)
             (host-write-string "#define HOSTISA_REAL_LATCH_VERIFIED 0") (host-newline)
             (host-write-string "enum { HA_VBLANK, HA_COMPLETION, HA_PACE };") (host-newline)
             (host-write-string "enum { HW_BLOCK, HW_HELPER, HW_FIBER, HW_POLL, HW_MUX };") (host-newline)
             (host-write-string "struct hostisa_row { unsigned char anchor, way, mix_after; unsigned long long guest_ns, rest_ns, latch_ns, margin_ns; };") (host-newline)
             (host-write-string "static const struct hostisa_row hostisa_rows[2] = { { HA_PACE, HW_HELPER, 0, 0, 0, 0, 0 }, { HA_PACE, HW_HELPER, 0, 0, 0, 0, 0 } };") (host-newline)
             (host-write-string "#endif") (host-newline))
      (progn
        (kit-frame 'kit present gpu threads wait scanout issue work)
        ;; the rows are framewait.h's: a unit that reads only the table's constants (present.c, its path) leaves
        ;; them out, unused there
        (host-write-string "#ifndef HOSTISA_CONSTANTS_ONLY") (host-newline)
        (hostisa-emit-kit 'kit)
        (host-write-string "#endif") (host-newline)
        ;; the vblank source the build's facts lack: said, the frame paces (no :vblank or :completion row)
        (when lacks
          (host-write-string (format nil "/* hostisa: ~(~A~)'s vblank source ~(~A~) needs ~{~A~^, ~}, which this build's facts (~A) lack: no vblank anchor, the frame paces */"
                                     present (getf declared :source) lacks
                                     (if (find-package :isa.vk) "gen/vklimits.lisp" "the build's")))
          (host-newline))
        (when (eq facts :dynamic)
          (host-write-string (format nil "/* hostisa: ~(~A~)'s vblank source kept: a dynamic build's run device decides (without it no stamps, and the frame paces) */" present))
          (host-newline))
        ;; a present with more than one way to the display: a frame of each, the best said; where its prices are
        ;; not the build device's own, none chosen, and the run says so
        (when (and (hostisa-prop present :paths) (hostisa-paths-unpriced present (first (kit-gpu-device))))
          (hostisa-emit-paths present nil (second (kit-gpu-device))))
        (when (and (hostisa-prop present :paths) (null (hostisa-paths-unpriced present (first (kit-gpu-device)))))
          (hostisa-emit-paths present
                              (hostisa-path-choose present
                                                   (loop for p in (hostisa-prop present :paths)
                                                         collect (let ((name (intern (format nil "KIT-~A" (symbol-name (first p))) :isel)))
                                                                   (kit-frame name present gpu threads wait
                                                                              (append (list :issue (getf (cdr p) :issue))
                                                                                      (loop for tl on scanout by #'cddr
                                                                                            unless (eq (car tl) :issue)
                                                                                              append (list (car tl) (cadr tl))))
                                                                              (getf (cdr p) :issue) work)
                                                                   (cons (first p) name)))))))))

;; The input host's sample point (src/hostisa/input/<host>.lisp): the guest reads its input at its frame's end
;; (the NES; a machine that says otherwise a property of its own later), the platform's threads priced as above.
(let ((in (kit-isa "XSPE_INPUT_HOST")) (plat (kit-isa "XSPE_PLATFORM")))
  (when (and in plat)
    (let* ((fiber (if (assoc 'kit *hostframes*) (hostisa-frame-fiber-ns (hostisa-frame 'kit)) 200))
           (c (first (hostisa-input-solve in plat *kit-guest-ns* 0 16666667 *kit-guest-ns* fiber)))
           (nm (lambda (k) (case k (:after-wait "AFTER_WAIT") (:before-wait "BEFORE_WAIT") (:guest-poll "GUEST_POLL")
                                   (t (string-upcase (symbol-name k)))))))
      (host-write-string (format nil "/* input ~A: sample ~A x~D, ~A; input age ~A us, cpu ~A us a frame */"
                                 (string-downcase (symbol-name in)) (string-downcase (symbol-name (hi-place c))) (hi-k c)
                                 (string-downcase (symbol-name (hi-way c))) (hostisa-us (hi-age c)) (hostisa-us (hi-cpu c))))
      (host-newline)
      (host-write-string "enum { HI_AFTER_WAIT, HI_BEFORE_WAIT, HI_GUEST_POLL };") (host-newline)
      (host-write-string "enum { HIW_INLINE, HIW_FIBER, HIW_HELPER, HIW_POLL };") (host-newline)
      (host-write-string (format nil "#define HOSTISA_INPUT_PLACE HI_~A" (funcall nm (hi-place c)))) (host-newline)
      (host-write-string (format nil "#define HOSTISA_INPUT_K ~D" (hi-k c))) (host-newline)
      (host-write-string (format nil "#define HOSTISA_INPUT_WAY HIW_~A" (funcall nm (hi-way c)))) (host-newline))))

;; Each table's choices (src/isel/hostisa.lisp, HOSTISA-CHOOSE): the ways a back end has of one thing, chosen from
;; its family's facts (*KIT-FACTS*: (VAR . facts), the facts a list of keywords, a probe's, or :dynamic for the run to
;; choose; a family with no entry has the floor's facts, none). Each is also given by its family's name
;; (XSPE_WINDOW_HOST: HOSTISA_WINDOW_<CHOICE>, HC_WINDOW_<CHOICE>_<ALT>), for the code of another family that reads
;; it (the platform's: the window's `guest' choice decides whether display memory is shared) without naming the host
(dolist (row *kit-host-rows*)
  (dolist (isa (let ((isa (kit-isa (first row))))
                 ;; an ISA that extends another: the parent's choices (under the parent's names), then its own
                 (if (and isa (hostisa-prop isa :extends)) (list (hostisa-prop isa :extends) isa) (list isa))))
    (when (and isa (hostisa-prop isa :choices))
      (hostisa-emit-choices isa (cdr (assoc (first row) *kit-facts* :test #'string=)))
      (let* ((var (subseq (first row) 5))   ; XSPE_ gone
             (family (if (and (> (length var) 5) (string= "_HOST" (subseq var (- (length var) 5))))
                         (subseq var 0 (- (length var) 5))
                         var)))
        (loop for (choice . alts) in (hostisa-prop isa :choices)
              do (dolist (a alts)
                   (host-write-string (format nil "#define HC_~A_~A HC_~A" family (hostisa-c-name choice (car a))
                                              (hostisa-c-name isa choice (car a))))
                   (host-newline))
                 (host-write-string (format nil "#define HOSTISA_~A_~A HOSTISA_~A" family (hostisa-c-name choice)
                                            (hostisa-c-name isa choice)))
                 (host-newline))))))

(host-write-string "#endif") (host-newline)
