;;;; hostisa.lisp - host APIs as command ISAs: their calls as priced commands, a frame's program, the build-time solver.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hostisa.md. A back end (a window host, a GPU's present, an audio host) declares its API as the
;;;; instructions of a "CPU": DEFHOSTISA (its host row, resources, event sources), DEFHOSTCMD (a call: its
;;;; kind, what it reads and writes, the event it gives or takes, its costs in ns, its finer parts). The
;;;; tables are src/hostisa/<option>/<host>.lisp, one a back end, loaded in the builds of that back end.
;;;;
;;;; A frame's program (DEFHOSTFRAME) is the kit's work and the commands of the build's back ends. The
;;;; solver (HOSTISA-SOLVE) enumerates every choice:
;;;;   - the anchor: where a frame starts. :vblank (its lead before the vblank it aims at), :completion
;;;;     (when the last frame's completion comes: a FIFO's blocking way), :pace (a clock of its own: run-loop's
;;;;     pace-wait today);
;;;;   - the movable work (a mixer's period): in the frame, before the present's issue, or after it, in the
;;;;     slack;
;;;;   - each wait's way: :block, :helper (a thread), :fiber, :poll (between the steps), :mux (the event's fd
;;;;     in the one deadline wait a frame already has);
;;;; prices each by a timeline of the steady frame, and keeps the least by (vblanks that repeat a frame,
;;;; latency, wasted wait, CPU, code size), in that order. The enumeration is whole: the choice is the best
;;;; of the model's, not a sample's. HOSTISA-EMIT-C writes the winner as the run time's table.
;;;;
;;;; Fibers: HOSTISA-SWITCH-PRICE prices a switch between two fibers from their footprints (what of a
;;;; thread's context each touches) on a host CPU (DEFHOSTCPU: its callee-saved registers and its
;;;; multi-register save forms), the stores and loads at the build's cost model's prices; HOSTISA-PADS
;;;; chooses among a pad a footprint pair, one shared pad, and the switch inlined at each site.
;;;;
;;;; Times are integer nanoseconds; CPU prices from the cost model are its units (1000 a cycle,
;;;; src/core/cost.lisp's COST-UNITS) turned into ns at the host's clock.

(in-package :isel)

;;; ---- the declarations

(defvar *hostisas* nil "((name . plist) ...)")
(defvar *hostcpus* nil "((name . plist) ...)")
(defvar *hostframes* nil "((name . plist) ...)")

(defmacro defhostisa (name &rest props)
  "a back end's command ISA: :row (VAR HOST), :resources, :sources ((name :kind ... :latch ns ...) ...)"
  `(progn (setq *hostisas* (cons (cons ',name ',props) (remove ',name *hostisas* :key #'car))) ',name))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun hostcmd-kind-name (isa name)
    "the grv node kind of command NAME of ISA: \"isa.name\", in the kind set :ISA"
    (concatenate 'string (string-downcase (symbol-name isa)) "." (string-downcase (symbol-name name)))))

(defmacro defhostcmd (isa name &rest props)
  "a call of host-only API ISA (one with no src/isa/<api>: XCB, kevent, ALSA ...), its fields core's shared
   vocabulary (DEFAPICALL, src/core/cost.lisp): the waits' fields of the call \"name\" of API :ISA. The call is
   also a grv node kind (grv.lisp's DEFGRV-KIND) of the kind set :ISA: an effectful node, its operands the
   :operands' names, its result the state it gives, never folded nor found made again; its times are the
   shared table beside the kinds, keyed by the kind's name"
  (let ((kind (hostcmd-kind-name isa name)))
    `(progn
       (defgrv-kind ,kind ,(mapcar #'car (getf props :operands)) :state
         :effect t :fold nil :cse nil :set ,(intern (symbol-name isa) :keyword) 0)
       (register-api-call (hostisa-api ',isa) ,(string-downcase (symbol-name name)) ',props)
       ',name)))

(defun hostisa-set-kinds (isa)
  "the grv kinds of ISA's set, in declaration order: (name number)"
  (let ((set (intern (symbol-name isa) :keyword)) (out nil))
    (dolist (k (grv-kind-list) (reverse out))
      (when (eq (getf (cdr k) :set) set)
        (push (list (first k) (grv-kind-number (first k))) out)))))

(defmacro defhostcpu (name &rest props)
  "a host CPU for fiber switches: :model (a cost model), :mhz, :gpr (callee-saved), :vec (callee-saved vector
   registers), :save-regs (registers a save instruction takes), :insn-bytes, :call-bytes"
  `(progn (setq *hostcpus* (cons (cons ',name ',props) (remove ',name *hostcpus* :key #'car))) ',name))

(defmacro defhostframe (name &rest props)
  "a frame's program: :isa, :steps ((name :work NS :jitter NS :movable t ...) (name :cmd (isa cmd) :counts ...)),
   :refresh NS (the display's nominal period, until the run's measures), :threads (isa of the thread model);
   the step that shows the frame says :scanout t"
  `(progn (setq *hostframes* (cons (cons ',name ',props) (remove ',name *hostframes* :key #'car))) ',name))

;; An ISA that names :extends PARENT has PARENT's props where it gives none, but its own :row and :choices: the
;; parent's choices stay the parent's (their C names are its), and the kit writes both (cmake/hostisa-kit.lisp)
(defun hostisa-prop (isa key)
  (let* ((props (cdr (assoc isa *hostisas*)))
         (tail (loop for tl on props by #'cddr when (eq (car tl) key) return tl))
         (parent (getf props :extends)))
    (cond (tail (second tail))
          ((and parent (not (member key '(:row :choices :extends)))) (hostisa-prop parent key))
          (t nil))))

;; An ISA's calls are core's API calls (DEFAPICALL): a host-only ISA's under its own name (DEFHOSTCMD), one of an
;; API that src/isa describes under that API (:api :vk: the registry's command names, \"vkQueuePresentKHR\",
;; annotated in src/isa/vk/wait.lisp). A call is named by a symbol (a host-only ISA's) or a string (the API's).
;; An ISA that extends another has its parent's calls (it declares no DEFHOSTCMD of its own).
(defun hostisa-api (isa)
  (cond ((hostisa-prop isa :api))
        ((hostisa-prop isa :extends) (hostisa-api (hostisa-prop isa :extends)))
        (t (intern (symbol-name isa) :keyword))))
(defun hostcmd-string (name) (if (stringp name) name (string-downcase (symbol-name name))))
(defun hostcmd-props (isa name)
  (or (api-call-props (hostisa-api isa) (hostcmd-string name))
      (error "no host command ~A of ~A (defhostcmd, or DEFAPICALL in its src/isa)" name isa)))
(defun hostcmd-prop (isa name key) (getf (hostcmd-props isa name) key))
(defun hostisa-calls (isa)
  "the calls of ISA's API: ((command-string . props) ...)"
  (let ((api (hostisa-api isa)) (out nil))
    (dolist (c *api-calls* out)
      (when (eq (caar c) api) (push (cons (cdar c) (cdr c)) out)))))
(defun hostsource-prop (isa source key) (getf (cdr (assoc source (hostisa-prop isa :sources))) key))

;; A present path's scanout: :scanout (:source S :complete WAIT :poll POLL) names its vblank's source and the
;; commands that wait for and poll the completion. A path with no vblank to aim at (a picture copied at once:
;; SDL's texture, GDI's StretchBlt, offscreen) has no :source, and only the :pace anchor.
;; A frame may give its own :scanout (one that shows by another command than its ISA's).
(defun hostisa-scanout (isa key &optional frame)
  (getf (or (and frame (getf frame :scanout)) (hostisa-prop isa :scanout)
            '(:source vblank :complete wait-complete :poll poll-events))
        key))

(defun hostisa-latch (isa crtc &optional frame)
  "the latch of ISA's vblank: CRTC :fake (a server's timer: Xvfb's Present) its :latch, :real a display's
   :latch-real (where the table has none, :latch: a path that is only ever real, DRM's)"
  (let ((src (hostisa-scanout isa :source frame)))
    (or (and (eq crtc :real) (hostsource-prop isa src :latch-real)) (hostsource-prop isa src :latch) 0)))

(defun hostcmd-cpu (isa name &optional counts (which :cpu))
  "the CPU ns of command NAME of ISA with COUNTS (a plist): its :cost's WHICH (:cpu or :p99) plus each :per term;
   a call priced by a cost model's fit (:price (MODEL GROUP), DEFVKCOST) that fit's CPU, its :p99 the call's; a
   coarse call with no price of its own the sum of its :splits' parts"
  (let* ((props (hostcmd-props isa name)) (cost (getf props :cost)) (price (getf props :price)))
    (cond (cost
           (let ((ns (or (getf cost which) (getf cost :cpu) 0)))
             (dolist (term (getf cost :per) ns)
               (setq ns (+ ns (floor (* (second term) (or (getf counts (first term)) 0)) 1000))))))
          (price
           (let ((med (floor (or (cost-command-price (first price) (hostcmd-string name) :group (second price)
                                                     :counts counts :metric :cpu)
                                 0))))
             (if (eq which :p99) (or (getf props :p99) med) med)))
          ((getf props :splits)
           (let ((ns 0))
             (dolist (part (getf props :splits) ns)
               (let ((pp (api-call-props (hostisa-api isa) (hostcmd-string (first part)))))
                 (when (and pp (not (eq (getf pp :kind) :wait)))
                   (setq ns (+ ns (hostcmd-cpu isa (first part) counts which))))))))
          (t 0))))

;;; ---- the solver: a frame's timeline under each choice

(defstruct (hsched (:conc-name hs-))
  anchor mix way          ; the choice
  repeats latency waste cpu size lead crit)

(defun hostisa-frame (name) (or (cdr (assoc name *hostframes*)) (error "no host frame ~A" name)))

;; A step's command is (ISA CALL), or (ISA CALL :group G :p99 NS): the call priced by its cost model's group G instead
;; of its own (a present path's own measure of the call: src/hostisa/gpu/vk.lisp's :paths), its 99th percentile NS
(defun hostisa-cmd-ns (cmd counts which)
  "the CPU of step command CMD, (ISA CALL [:group G :p99 NS]), at COUNTS: WHICH :cpu or :p99"
  (let* ((isa (first cmd)) (call (second cmd)) (group (getf (cddr cmd) :group)))
    (if (null group)
        (hostcmd-cpu isa call counts which)
        (let* ((price (or (hostcmd-prop isa call :price)
                          (error "host command ~A of ~A has no cost model (:price) for the group ~S" call isa group)))
               (ns (or (cost-command-price (first price) (hostcmd-string call) :group group :counts counts :metric :cpu)
                       (error "cost model ~A has no price of ~A in the group ~S (its groups are its DEFVKCOST rows)"
                              (first price) call group))))
          (if (eq which :p99) (or (getf (cddr cmd) :p99) (floor ns)) (floor ns))))))

(defun hostisa-step-ns (isa step &optional (which :cpu))
  "the time of STEP on its thread: a work's ns, or a command's CPU"
  (let ((props (cdr step)))
    (cond ((getf props :work) (getf props :work))
          ((getf props :cmd) (hostisa-cmd-ns (getf props :cmd) (getf props :counts) which))
          (t (error "host frame step ~A: neither :work nor :cmd (~A)" (car step) isa)))))

(defun hostisa-price (frame anchor mix way &optional (crtc :fake))
  "the steady frame of FRAME under one choice, its vblank's latch CRTC's (:fake or :real) -> an HSCHED"
  (let* ((isa (getf frame :isa)) (thr (getf frame :threads)) (steps (getf frame :steps))
         (refresh (getf frame :refresh))
         (latch (hostisa-latch isa crtc frame))
         (complete (hostisa-scanout isa :complete frame)) (pollcmd (hostisa-scanout isa :poll frame))
         (after (if complete (or (hostcmd-prop isa complete :after) 0) 0))
         (after99 (if complete (or (hostcmd-prop isa complete :p99) after) 0))
         (wt (or (getf frame :wait) thr))            ; the wait host's table (src/hostisa/wait), else the platform's
         (late (hostcmd-prop wt 'mux-wait :late)) (late99 (hostcmd-prop wt 'mux-wait :p99))
         (poll (if pollcmd (hostcmd-cpu isa pollcmd) 0))
         (handoff (+ (hostcmd-cpu thr 'helper-handoff) (hostcmd-cpu thr 'kernel-wait)))
         (fiber (hostisa-frame-fiber-ns frame))
         (movable 0) (fixed 0) (jitter 0) (var 0) (nsteps (length steps)))
    ;; the critical path: every step but the movable work when it is after the issue; its variance the
    ;; work's jitter and the commands' p99 beyond their median
    (dolist (s steps)
      (let ((ns (hostisa-step-ns isa s)))
        (if (getf (cdr s) :movable) (setq movable (+ movable ns)) (setq fixed (+ fixed ns)))
        (setq jitter (+ jitter (or (getf (cdr s) :jitter) 0)))
        (when (getf (cdr s) :cmd) (setq var (+ var (- (hostisa-step-ns isa s :p99) ns))))))
    (let* ((crit (+ fixed (if (eq mix :in-frame) movable 0)))
           (margin (+ jitter var late99))
           (busy (+ fixed movable))
           (cpu (case way (:block (+ poll (hostcmd-cpu thr 'kernel-wait))) (:helper (* 2 handoff)) (:fiber (+ (* 2 fiber) poll))
                  (:poll (* nsteps poll)) (:mux poll)))
           (repeats 0) (latency 0) (waste 0) (lead 0))
      (ecase anchor
        (:vblank
         ;; the frame starts LEAD before the vblank it aims at: its issue reaches the server by the latch
         (setq lead (+ crit latch margin) latency lead)
         (when (> (+ busy cpu) refresh) (setq repeats 1))
         ;; a blocked wait for the completion runs past the next frame's start when the event comes after it
         (when (eq way :block)
           (let ((next-start (- refresh lead)) (mix-after (if (eq mix :after-present) movable 0)))
             (setq waste (max 0 (- after99 (max mix-after next-start))))
             (when (< next-start 0) (setq waste (+ waste after))))))
        (:completion
         ;; the frame starts when the last one's completion wakes the thread: a FIFO's way
         (let* ((start (+ after (if (eq way :helper) handoff 0)))
                (k (ceiling (+ start crit latch) refresh)))
           (setq lead (+ crit latch) repeats (- k 1) latency (- (* k refresh) start)
                 waste (max 0 (- (* k refresh) (+ crit (if (eq mix :after-present) movable 0)) start)))))
        (:pace
         ;; a clock of its own: the vblank's phase is uniform, half a period on average; a path with no
         ;; vblank (the picture copied at once) shows the frame at its issue
         (setq lead (+ crit latch) latency (+ crit latch (if (hostisa-scanout isa :source frame) (floor refresh 2) 0))
               repeats 0 waste 0)
         (when (eq way :block) (setq waste (max 0 (- (+ after (floor refresh 2)) (if (eq mix :after-present) movable 0)))))))
      (make-hsched :anchor anchor :mix mix :way way :repeats repeats :latency latency :waste waste
                   :cpu cpu :size 0 :lead lead :crit crit))))

(defun hostisa-better-p (a b)
  "A before B: fewer repeated vblanks, then lower latency, wasted wait, CPU, code size"
  (loop for f in (list #'hs-repeats #'hs-latency #'hs-waste #'hs-cpu #'hs-size)
        do (let ((x (funcall f a)) (y (funcall f b)))
             (cond ((< x y) (return t)) ((> x y) (return nil))))
        finally (return nil)))

(defun hostisa-solve (name &optional (crtc :fake))
  "every choice of host frame NAME, priced with CRTC's latch (:fake or :real), the best first. A path with no
   vblank source has the :pace anchor alone; one with no completion event, no :completion anchor"
  (let* ((frame (hostisa-frame name)) (isa (getf frame :isa)) (out nil)
         (anchors (append (when (hostisa-scanout isa :source frame) '(:vblank))
                          (when (hostisa-scanout isa :complete frame) '(:completion))
                          '(:pace))))
    (dolist (anchor anchors)
      (dolist (mix (if (some (lambda (s) (getf (cdr s) :movable)) (getf frame :steps)) '(:in-frame :after-present) '(:in-frame)))
        (dolist (way '(:block :helper :fiber :poll :mux))
          (push (hostisa-price frame anchor mix way crtc) out))))
    (sort out #'hostisa-better-p)))

(defun hostisa-us (ns)
  "NS as microseconds, one decimal"
  (format nil "~D.~D" (floor ns 1000) (floor (mod ns 1000) 100)))

(defun hostisa-print (choices &optional (n 1000))
  (loop for c in choices for i from 0 below n
        do (host-write-string
            (format nil "~A ~A ~A: repeats ~D, latency ~A us, waste ~A us, cpu ~A us, lead ~A us"
                    (string-downcase (symbol-name (hs-anchor c))) (string-downcase (symbol-name (hs-mix c)))
                    (string-downcase (symbol-name (hs-way c))) (hs-repeats c) (hostisa-us (hs-latency c))
                    (hostisa-us (hs-waste c)) (hostisa-us (hs-cpu c)) (hostisa-us (hs-lead c))))
           (host-newline)))

(defun hostisa-emit-c (name c)
  "the run time's table of host frame NAME under choice C, as C"
  (let* ((frame (hostisa-frame name)) (isa (getf frame :isa)) (steps (getf frame :steps))
         (order nil))
    ;; the steps in order: the start, the fixed steps as declared (the movable work where the choice put
    ;; it), the completion's wait last
    (dolist (s steps)
      (unless (and (getf (cdr s) :movable) (eq (hs-mix c) :after-present))
        (push (or (getf (cdr s) :op) (car s)) order))
      (when (and (getf (cdr s) :scanout) (eq (hs-mix c) :after-present))
        (dolist (m steps) (when (getf (cdr m) :movable) (push (or (getf (cdr m) :op) (car m)) order)))))
    (setq order (append '(start) (reverse order) '(wait)))
    (flet ((line (s) (host-write-string s) (host-newline)))
      (line (format nil "/* hostisa: frame ~A on ~A, made by src/isel/hostisa.lisp: do not edit */"
                    (string-downcase (symbol-name name)) (string-downcase (symbol-name isa))))
      (line "enum { HS_START, HS_GUEST, HS_MIX, HS_RASTER, HS_PRESENT, HS_WAIT };")
      (line "enum { HW_BLOCK, HW_HELPER, HW_FIBER, HW_POLL, HW_MUX };")
      (line "struct hostisa_step { unsigned char op, way; };")
      (line (format nil "#define HOSTISA_ANCHORED ~D" (if (eq (hs-anchor c) :vblank) 1 0)))
      (line (format nil "#define HOSTISA_LEAD_NS ~Dull" (hs-lead c)))
      (line (format nil "#define HOSTISA_LATCH_NS ~Dull" (hostisa-latch isa :fake)))
      (line (format nil "#define HOSTISA_MARGIN_NS ~Dull" (- (hs-lead c) (hs-crit c) (hostisa-latch isa :fake))))
      (line (format nil "#define HOSTISA_NSTEPS ~D" (length order)))
      (line "static const struct hostisa_step hostisa_frame[] = {")
      (dolist (o order)
        (line (format nil "	{ HS_~A, HW_~A }," (string-upcase (symbol-name o)) (string-upcase (symbol-name (hs-way c))))))
      (line "};"))))

(defun hostisa-kit-row (frame c crtc)
  "one row of the kit's table: FRAME's best choice C under CRTC"
  (let* ((isa (getf frame :isa)) (latch (hostisa-latch isa crtc frame))
         (guest (or (getf (cdr (assoc 'guest (getf frame :steps))) :work) 0)))
    (format nil "	{ HA_~A, HW_~A, ~D, ~Dull, ~Dull, ~Dull, ~Dull }, /* ~A: latency ~A us, waste ~A us, cpu ~A us */"
            (string-upcase (symbol-name (hs-anchor c))) (string-upcase (symbol-name (hs-way c)))
            (if (eq (hs-mix c) :after-present) 1 0)
            guest (- (hs-lead c) guest) latch (- (hs-lead c) (hs-crit c) latch)
            (string-downcase (symbol-name crtc)) (hostisa-us (hs-latency c)) (hostisa-us (hs-waste c)) (hostisa-us (hs-cpu c)))))

(defun hostisa-emit-kit (name)
  "the kit's table of host frame NAME (cmake/hostisa.cmake): its best choice with a fake CRTC's latch (row 0)
   and with a real one's (row 1), which the run time picks between by the display it finds (docs/hostisa.md,
   \"What stays at run time\"). A row: the anchor, each wait's way, whether the movable work follows the present,
   the build's estimate of the guest's frame (the run time's fed-back measure replaces it), the rest of the lead
   (the lead less the guest's frame), the latch, the margin"
  (let* ((frame (hostisa-frame name)) (isa (getf frame :isa))
         (src (hostisa-scanout isa :source frame))
         (fake (first (hostisa-solve name :fake))) (real (first (hostisa-solve name :real))))
    (flet ((line (s) (host-write-string s) (host-newline)))
      (line (format nil "/* hostisa: the kit's frame on ~A, made by src/isel/hostisa.lisp (cmake/hostisa.cmake): do not edit */"
                    (string-downcase (symbol-name isa))))
      (line "#define HOSTISA_KIT 1")
      (line (format nil "#define HOSTISA_PRESENT \"~A\"" (string-downcase (symbol-name isa))))
      (line (format nil "#define HOSTISA_VBLANK ~D" (if src 1 0)))
      (line (format nil "#define HOSTISA_REFRESH_NS ~Dull" (getf frame :refresh)))
      ;; the real CRTC's latch: measured, or a declared default the run has not checked (:latch-real-verified)
      (line (format nil "#define HOSTISA_REAL_LATCH_VERIFIED ~D"
                    (if (and src (hostsource-prop isa src :latch-real-verified)) 1 0)))
      (line "enum { HA_VBLANK, HA_COMPLETION, HA_PACE };")
      (line "enum { HW_BLOCK, HW_HELPER, HW_FIBER, HW_POLL, HW_MUX };")
      (line "struct hostisa_row { unsigned char anchor, way, mix_after; unsigned long long guest_ns, rest_ns, latch_ns, margin_ns; };")
      (line "static const struct hostisa_row hostisa_rows[2] = {")
      (line (hostisa-kit-row frame fake :fake))
      (line (hostisa-kit-row frame real :real))
      (line "};"))))

;;; ---- fibers: a switch priced from the two sides' footprints

;; A footprint: (:gpr N :vec N :mxcsr t :x87cw t :errno t :tls-own (var ...) :sigmask t :canary t :thread K).
;; :gpr the callee-saved registers live at the switch point, :vec the callee-saved vector registers live
;; there, :tls-own the TLS variables whose value is the fiber's own (a fiber pinned to its thread shares the
;; rest with the thread, and never switches the TLS pointer).

(defun hostisa-union (a b)
  "the footprint a switch between A and B keeps"
  (list :gpr (max (or (getf a :gpr) 0) (or (getf b :gpr) 0))
        :vec (max (or (getf a :vec) 0) (or (getf b :vec) 0))
        :mxcsr (or (getf a :mxcsr) (getf b :mxcsr)) :x87cw (or (getf a :x87cw) (getf b :x87cw))
        :errno (or (getf a :errno) (getf b :errno))
        :tls-own (remove-duplicates (append (getf a :tls-own) (getf b :tls-own)))
        :sigmask (or (getf a :sigmask) (getf b :sigmask)) :canary (or (getf a :canary) (getf b :canary))))

(defun hostisa-cpu-prop (cpu key) (getf (cdr (or (assoc cpu *hostcpus*) (error "no host cpu ~A" cpu))) key))

(defun hostisa-units (cpu class)
  "the cost model's units (1000 a cycle) of CLASS on CPU's model"
  (cost-units (cost-class-entry (hostisa-cpu-prop cpu :model) class)))

(defun hostisa-switch (cpu fp)
  "a switch keeping footprint FP on CPU -> (units bytes): the saves and the loads, in the CPU's save forms"
  (let* ((regs (+ (min (getf fp :gpr) (hostisa-cpu-prop cpu :gpr)) 1))   ; the stack pointer with them
         (per (hostisa-cpu-prop cpu :save-regs)) (ib (hostisa-cpu-prop cpu :insn-bytes))
         (vec (min (getf fp :vec) (hostisa-cpu-prop cpu :vec))) (vper (or (hostisa-cpu-prop cpu :vsave-regs) 1))
         (insns (* 2 (+ (ceiling regs per) (ceiling vec vper))))
         (st (hostisa-units cpu :store)) (ld (hostisa-units cpu :load))
         ;; the stores and loads are throughput-bound whatever their form; a form's instructions cost
         ;; their decode (a quarter cycle each) and their bytes
         (units (+ (* (+ regs vec) (+ st ld)) (* insns 250)))
         ;; a register the ABI has the caller save is not the switch's (a switch is a call): only the
         ;; callee-saved ones of the CPU count
         (bytes (* insns ib)))
    (dolist (k '(:mxcsr :x87cw :errno :canary))
      (when (getf fp k) (setq units (+ units st ld) bytes (+ bytes (* 2 ib)))))
    (dolist (v (getf fp :tls-own))
      (declare (ignore v))
      (setq units (+ units (* 2 (+ st ld))) bytes (+ bytes (* 4 ib))))
    (when (getf fp :sigmask)                          ; sigprocmask: a syscall each way
      (setq units (+ units (* 2 (hostisa-cpu-prop cpu :syscall-units))) bytes (+ bytes (* 4 ib))))
    (list units bytes)))

(defun hostisa-pads (cpu fibers switches)
  "the switch code's form for SWITCHES ((from to count-a-frame) ...) between FIBERS ((name . footprint) ...)
   on CPU -> ((form units-a-frame bytes) ...), the best first: :pads (one a footprint pair), :shared (one pad
   of every fiber's union), :inline (at each site). The code runs a few times a frame, so it is cold: each
   64-byte line of it costs a miss a frame"
  (let* ((call (+ (* 2 (hostisa-units cpu :branch)) (hostisa-units cpu :store) (hostisa-units cpu :load)))
         (cb (hostisa-cpu-prop cpu :call-bytes)) (miss (* 1000 (hostisa-cpu-prop cpu :line-miss)))
         (all (reduce #'hostisa-union (mapcar #'cdr fibers)))
         (pairs nil) (out nil))
    (flet ((fp (n) (cdr (assoc n fibers)))
           (cold (bytes) (* miss (ceiling bytes 64))))
      ;; a pad a footprint pair (a pair and its reverse share a pad: the footprint is their union)
      (let ((units 0) (bytes 0))
        (dolist (s switches)
          (let* ((u (hostisa-union (fp (first s)) (fp (second s)))) (p (hostisa-switch cpu u)))
            (setq units (+ units (* (third s) (+ call (first p)))) bytes (+ bytes cb))
            (unless (member u pairs :test #'equal)
              (push u pairs)
              (setq bytes (+ bytes (second p) (hostisa-cpu-prop cpu :insn-bytes))))))
        (push (list :pads (+ units (cold bytes)) bytes) out))
      ;; one shared pad
      (let* ((p (hostisa-switch cpu all)) (units 0) (bytes (+ (second p) (hostisa-cpu-prop cpu :insn-bytes))))
        (dolist (s switches)
          (setq units (+ units (* (third s) (+ call (first p)))) bytes (+ bytes cb)))
        (push (list :shared (+ units (cold bytes)) bytes) out))
      ;; inlined at each site
      (let ((units 0) (bytes 0))
        (dolist (s switches)
          (let ((p (hostisa-switch cpu (hostisa-union (fp (first s)) (fp (second s))))))
            (setq units (+ units (* (third s) (first p))) bytes (+ bytes (second p)))))
        (push (list :inline (+ units (cold bytes)) bytes) out)))
    (sort out (lambda (a b) (or (< (second a) (second b)) (and (= (second a) (second b)) (< (third a) (third b))))))))

(defun hostisa-switch-ns (cpu units)
  "UNITS of CPU's model as ns at its clock"
  (floor units (hostisa-cpu-prop cpu :mhz)))

(defun hostisa-frame-fiber-ns (frame)
  "a switch between FRAME's machine fiber and its wait's fiber (:fibers, the first two) on its :cpu, ns"
  (let* ((cpu (getf frame :cpu)) (fibers (getf frame :fibers)))
    (hostisa-switch-ns cpu (first (hostisa-switch cpu (hostisa-union (cdr (first fibers)) (cdr (second fibers))))))))

;;; Input back ends' sample points (docs/hostisa.md, "Input back ends"). An input host's table names its pump
;;; (:pump, a :poll command), a call that blocks until input comes where there is one (:blocking-read: evdev's
;;; read), what it delivers (:delivers, hidsolve's rows), and :thread (:forced WAY) where the platform runs it
;;; (rawinput's pump thread, the DOS keyboard IRQ, SDL's event thread). The solver places the sample in the frame
;;; (right after the deadline wait, before it, or at the guest's own poll) and the way it runs (inline, a fiber,
;;; a helper thread applying events as they come, polls interleaved with the guest), priced by an event's mean
;;; delay until the guest reads it, then the CPU a frame. The guest reads once a frame (POLL-AT ns into its
;;; frame): an event waits on average half a period for that read, plus the read's distance from the newest
;;; sample (K samples, polls interleaved with the guest, only help a guest that reads K times: K is the guest's
;;; polls, 1 until a machine says, so :poll is not offered yet).
;;; Static: nothing measured says a run-time choice would help.

(defstruct (hinput (:conc-name hi-))
  (place :after-wait) (k 1) (way :inline) (age 0) (cpu 0))

(defun hostisa-input-price (isa thr place way guest rest refresh poll-at fiber-ns)
  "the input host ISA's sample under one choice, PLACE and WAY; the guest GUEST ns long reads its input POLL-AT
   ns into its frame; REST the frame's rest to the vblank, REFRESH the period -> an HINPUT"
  (let* ((pump (or (hostisa-prop isa :pump) 'hidb-pump))
         (one (hostcmd-cpu isa pump)) (events (or (hostisa-prop isa :events) 2))
         (handoff (+ (hostcmd-cpu thr 'helper-handoff) (hostcmd-cpu thr 'kernel-wait)))
         (wait (max 0 (- refresh guest rest)))
         (stale (ecase way
                  (:helper handoff)                 ; the state is current at the read, but for the handoff
                  ((:inline :fiber :poll)
                   (ecase place (:after-wait poll-at) (:before-wait (+ poll-at wait)) (:guest-poll one)))))
         (cpu (ecase way
                (:helper (* events (+ handoff one)))
                (:inline one)
                (:fiber (+ one (* 2 fiber-ns)))
                (:poll one))))
    ;; no device, no input to age: only the CPU tells the choices apart
    (make-hinput :place place :k 1 :way way :age (if (= events 0) 0 (+ (floor refresh 2) stale)) :cpu cpu)))

(defun hostisa-input-solve (isa thr guest rest refresh poll-at fiber-ns)
  "every choice of input host ISA's sample, the best (youngest input, then least CPU) first; a forced way
   (:thread (:forced WAY)) the only way"
  (let ((forced (getf (hostisa-prop isa :thread) :forced)) (out nil))
    ;; a helper thread needs a call that blocks until input comes (:blocking-read), unless forced
    (dolist (way (cond (forced (list forced))
                       ((hostisa-prop isa :blocking-read) '(:inline :fiber :helper))
                       (t '(:inline :fiber))))
      (dolist (place (if (eq way :helper) '(:after-wait) '(:guest-poll :after-wait :before-wait)))
        (push (hostisa-input-price isa thr place way guest rest refresh poll-at fiber-ns) out)))
    (sort out (lambda (a b) (or (< (hi-age a) (hi-age b))
                                (and (= (hi-age a) (hi-age b)) (< (hi-cpu a) (hi-cpu b))))))))

;;; ---- what the build's facts let a scanout aim at, and a present's paths

;; A vblank source may need facts of the host (:needs (FACT ...) in its :sources entry: Vulkan's present_wait stamps
;; need the device's VK_KHR_present_id and VK_KHR_present_wait). Where the build's facts lack one, the scanout has no
;; source and no completion: no :vblank or :completion anchor, the frame paces (HOSTISA-SOLVE), and the kit's header
;; names what was lacking. FACTS :dynamic: the run's device decides (a device without them gives no stamps, and the
;; run paces with no grid), so the source is kept.
(defun hostisa-scanout-lacks (isa scanout facts)
  "the facts FACTS lack that ISA's SCANOUT's vblank source needs (its :needs), nil when it has them all or FACTS
   is :dynamic"
  (let* ((src (getf scanout :source)) (needs (and src (hostsource-prop isa src :needs))))
    (if (eq facts :dynamic) nil (remove-if (lambda (n) (member n facts :test #'equal)) needs))))

(defun hostisa-scanout-held (isa scanout facts)
  "ISA's SCANOUT as FACTS let it be: its :source, :complete and :poll gone when the source needs a fact FACTS lack"
  (if (null (hostisa-scanout-lacks isa scanout facts))
      scanout
      (loop for tl on scanout by #'cddr
            unless (member (car tl) '(:source :complete :poll)) append (list (car tl) (cadr tl)))))

;; A present ISA that has more than one way to the display declares them (:paths in DEFHOSTISA):
;;   :paths ((PATH :issue (CALL ...) :copies N :degrades D) ...)
;; each a scanout's calls in order (a call may be (CALL :group G :p99 NS), HOSTISA-CMD-NS), the pictures it copies a
;; frame, and :degrades 1 when it may give less than was asked (a frame not shown). The caller makes a frame of each
;; path (the kit's, with the path's calls: cmake/hostisa-kit.lisp); HOSTISA-PATH-CHOOSE orders the paths by their
;; frames' best choices, by the frame's objective (repeats, latency, waste, CPU: HOSTISA-BETTER-P), then by the
;; choice vocabulary's (copies, degrades), then the declaration's order: the measures price the paths first.
(defun hostisa-path-choose (isa frames &optional (crtc :fake))
  "ISA's paths, FRAMES ((PATH . FRAME-NAME) ...) a frame of each, ordered best first -> ((PATH HSCHED) ...)"
  (let ((out (loop for p in (hostisa-prop isa :paths) for k from 0
                   collect (list (first p)
                                 (first (hostisa-solve (cdr (or (assoc (first p) frames)
                                                                (error "hostisa ~A: no frame of the path ~A" isa (first p))))
                                                       crtc))
                                 (getf (cdr p) :copies 0) (getf (cdr p) :degrades 0) k))))
    (mapcar (lambda (e) (list (first e) (second e)))
            (sort out (lambda (a b)
                        (cond ((hostisa-better-p (second a) (second b)) t)
                              ((hostisa-better-p (second b) (second a)) nil)
                              (t (hostisa-price-less (cddr a) (cddr b)))))))))

;; The paths' prices are a device's own: the cost model of each call of the paths (:price) says the device it was
;; measured on (:vk-device (VENDOR DEVICE) in its DEFCOSTMODEL :props). The paths are chosen only for a build of that
;; device; for any other, or with no device known at build time, the run keeps the path it takes without a choice,
;; and says that the paths are unpriced for its device.
(defun hostisa-path-models (isa)
  "the cost models that price the calls of ISA's paths"
  (let ((out nil))
    (dolist (p (hostisa-prop isa :paths) (reverse out))
      (dolist (c (getf (cdr p) :issue))
        (let ((price (hostcmd-prop isa (if (listp c) (first c) c) :price)))
          (when (and price (not (member (first price) out)))
            (push (first price) out)))))))

(defun hostisa-paths-unpriced (isa device)
  "the models of ISA's paths not measured on DEVICE, (VENDOR DEVICE) or nil for none known: nil when every one was"
  (remove-if (lambda (m) (and device (equal (getf (costm-props (find-cost-model m)) :vk-device) device)))
             (hostisa-path-models isa)))

(defun hostisa-emit-paths (isa ordered &optional unpriced-for)
  "ISA's paths, ORDERED best first (HOSTISA-PATH-CHOOSE), as C: HC_<ISA>_PATH_<PATH> a path's number (its
   declaration's, from 1), HOSTISA_<ISA>_PATH the best. UNPRICED-FOR, a device's name: no path chosen,
   HOSTISA_<ISA>_PATH 0 and HOSTISA_<ISA>_PATH_UNPRICED the name, which the run says"
  (flet ((line (s) (host-write-string s) (host-newline)))
    (when unpriced-for
      (line (format nil "/* hostisa paths of ~A: unpriced for ~A (its models~{ ~(~A~)~} were measured on another device): the run keeps its own path */"
                    (string-downcase (symbol-name isa)) unpriced-for (hostisa-path-models isa)))
      (loop for p in (hostisa-prop isa :paths) for k from 1
            do (line (format nil "#define HC_~A ~D" (hostisa-c-name isa 'path (first p)) k)))
      (line (format nil "#define HOSTISA_~A 0" (hostisa-c-name isa 'path)))
      (line (format nil "#define HOSTISA_~A_UNPRICED \"~A\"" (hostisa-c-name isa 'path)
                    (remove-if (lambda (ch) (find ch "\"\\")) unpriced-for)))
      (return-from hostisa-emit-paths nil))
    (dolist (e ordered)
      (let ((c (second e)))
        (line (format nil "/* hostisa path ~A of ~A: ~A ~A ~A, repeats ~D, latency ~A us, waste ~A us, cpu ~A us */"
                      (string-downcase (symbol-name (first e))) (string-downcase (symbol-name isa))
                      (string-downcase (symbol-name (hs-anchor c))) (string-downcase (symbol-name (hs-mix c)))
                      (string-downcase (symbol-name (hs-way c))) (hs-repeats c) (hostisa-us (hs-latency c))
                      (hostisa-us (hs-waste c)) (hostisa-us (hs-cpu c))))))
    (loop for p in (hostisa-prop isa :paths) for k from 1
          do (line (format nil "#define HC_~A ~D" (hostisa-c-name isa 'path (first p)) k)))
    (line (format nil "#define HOSTISA_~A HC_~A" (hostisa-c-name isa 'path) (hostisa-c-name isa 'path (first (first ordered)))))))

;;; ---- a back end's choices

;;; A back end that can do one thing in more than one way declares the ways as a choice (:choices in DEFHOSTISA):
;;;   :choices ((CHOICE (ALT :needs (FACT ...) :copies N :degrades D :refuses R) ...) ...)
;;; FACT is a keyword of the build's facts of the host, a probe's (tools/wlprobe for a Wayland compositor and the
;;; kernel's dma-buf devices). :copies is the frame's pictures copied a frame on that way (an upload, a blit), :degrades
;;; 1 when it gives less than was asked (a present mode not honoured), :refuses 1 when it refuses the operation, said,
;;; :polls 1 when the run learns of an event only by asking again (a syscall a check, and no wake of the frame loop's
;;; wait). Each choice has a floor: an alternative that needs no fact. The solver takes, at build time, the cheapest
;;; alternative whose needs the facts hold, by (refuses, copies, degrades, polls, the declaration's order); with the facts
;;; :dynamic (the family's build model dynamic) it keeps every alternative, cheapest first, and the run takes the
;;; first whose needs it finds. HOSTISA-EMIT-CHOICES writes the result as C constants.

(defun hostisa-alt-price (alt index)
  "the price of alternative ALT, the INDEXth declared: (refuses copies degrades polls index)"
  (list (getf (cdr alt) :refuses 0) (getf (cdr alt) :copies 0) (getf (cdr alt) :degrades 0) (getf (cdr alt) :polls 0)
        index))

(defun hostisa-price-less (a b)
  "lexicographic order of two prices"
  (loop for x in a for y in b
        do (cond ((< x y) (return t)) ((> x y) (return nil)))
        finally (return nil)))

(defun hostisa-choose (isa facts)
  "each choice of ISA's table: (CHOICE ALT-NAME ...). FACTS a list of keywords: the one alternative, the cheapest
   whose :needs FACTS holds. FACTS :dynamic: every alternative, cheapest first"
  (loop for (choice . alts) in (hostisa-prop isa :choices)
        collect (let* ((priced (sort (loop for a in alts for k from 0 collect (cons (hostisa-alt-price a k) a))
                                     #'hostisa-price-less :key #'car))
                       (held (if (eq facts :dynamic)
                                 priced
                                 (remove-if-not (lambda (p) (subsetp (getf (cddr p) :needs) facts)) priced))))
                  (unless (find-if (lambda (a) (null (getf (cdr a) :needs))) alts)
                    (error "hostisa ~A: the choice ~A has no floor (an alternative that needs no fact)" isa choice))
                  (cons choice (mapcar #'cadr (if (eq facts :dynamic) held (list (first held))))))))

(defun hostisa-c-name (&rest parts)
  "PARTS (symbols) as one C name: upper case, - as _, joined by _"
  (format nil "~{~A~^_~}" (mapcar (lambda (p) (substitute #\_ #\- (string-upcase (symbol-name p)))) parts)))

(defun hostisa-emit-choices (isa facts)
  "ISA's choices for FACTS as C: HC_<ISA>_<CHOICE>_<ALT> an alternative's number (its declaration's, from 1);
   HOSTISA_<ISA>_<CHOICE> the one chosen, or 0 when the run chooses (FACTS :dynamic); then
   HOSTISA_<ISA>_<CHOICE>_ORDER the alternatives the run tries, cheapest first"
  (let ((chosen (hostisa-choose isa facts)))
    (flet ((line (s) (host-write-string s) (host-newline)))
      (line (format nil "/* hostisa choices of ~A, the facts ~(~S~) */" (string-downcase (symbol-name isa)) facts))
      (loop for (choice . alts) in (hostisa-prop isa :choices)
            for got = (cdr (assoc choice chosen))
            do (loop for a in alts for k from 1
                     do (line (format nil "#define HC_~A ~D" (hostisa-c-name isa choice (car a)) k)))
               (line (format nil "#define HOSTISA_~A ~A" (hostisa-c-name isa choice)
                             (if (eq facts :dynamic) "0" (format nil "HC_~A" (hostisa-c-name isa choice (first got))))))
               (line (format nil "#define HOSTISA_~A_ORDER ~{HC_~A~^, ~}" (hostisa-c-name isa choice)
                             (mapcar (lambda (g) (hostisa-c-name isa choice g)) got)))))
    chosen))
