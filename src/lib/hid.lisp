;;;; hid.lisp - the abstract HID state: player slots, their controls by place and usage, and the guest pads solved onto them.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The input of every machine, as the audio state is its output (docs/hid.md). The host's back end
;;;; (XSPE_INPUT_HOST, one a build: sdl3, none, dos) writes the abstract state in place; a machine reads it
;;;; at its own sample point and makes its device's report from it with a transform that the build solved.
;;;;
;;;; The state (the hid resolute's, tools/ctil/resolute/hid/hid.h; structure of arrays):
;;;;
;;;;   * HID-SLOTS player slots. Each has its buttons (a u32, the bits below), its axes (s16, HID-AXES of
;;;;     them: the sticks -32768..32767 with x right and y down positive, as [HID-UT] Generic Desktop X Y
;;;;     Rx Ry; the triggers 0..32767, Z and Rz), a connected flag, and two stamps: the host's newest event
;;;;     for the slot and the guest's last sample, in nanoseconds of the host's monotonic clock.
;;;;   * The keyboard: a key's state by its usage ([HID-UT] page 07h), 1 while it is down: on the sdl3
;;;;     back end SDL's own array (SDL_GetKeyboardState), read in place; the ordered events stay
;;;;     HOST-KEY-EVENT's ring (hosts.lisp), which a guest keyboard's FIFO needs.
;;;;   * The mouse and the touch panels: HOST-POINTER's (hosts.lisp) for now.
;;;;
;;;; A guest reads a slot with HOST-HID-SAMPLE at its own sample point (the PS1 pad's transfer, the
;;;; GameCube's SI poll, the Switch's hid sample): it pumps the host's input there, as late as the guest
;;;; allows, merges the pad script's layer and stamps the read. HOST-HID-AXIS and HOST-HID-KEY are loads
;;;; from the arrays (inline in the resolute's header): no call.
;;;;
;;;; The buttons' bits 0..15 are the order HOST-PAD-STATE always gave (the DualShock's, CellPadData's
;;;; digital1 then digital2 [PSXSPX]), so the PS1's, PS2's and PS3's reports are the identity; the
;;;; vocabulary is by place, as SDL 3's gamepad and the W3C's standard gamepad name them [SDL3PAD]
;;;; [W3CPAD]: south, east, west, north for the face buttons.
;;;;
;;;; A guest pad (DEFHID-PAD) declares its controls by place, kind and role, and where each lands in its
;;;; report. At build time HID-SOLVE assigns the abstract controls to them (an exact minimum-cost
;;;; assignment [KUHN55] [MUNKRES57]) from the costs of HID-COST, and HID-PAD-BUTTONS / HID-PAD-AXIS
;;;; expand to the transform: the button permutation as one mask and shift for each distance a bit
;;;; moves (the identity is one AND), the axes in their declared forms. tests/lib/hid.lisp proves each
;;;; pad's transform equal to its per-control rule (src/isel/prove.lisp) and pins the solver's choices.

(in-package :lib)

(defconstant hid-slots 8)
(defconstant hid-axes 8)

;; the axes of a slot
(defconstant hid-lx 0)
(defconstant hid-ly 1)
(defconstant hid-rx 2)
(defconstant hid-ry 3)
(defconstant hid-lt 4)
(defconstant hid-rt 5)

;;; ---- the reference state ---------------------------------------------------------------------------

(defvar *ref-hid-buttons* (make-array 8 :initial-element 0) "Reference only: each slot's buttons")
(defvar *ref-hid-connected* (make-array 8 :initial-element 0) "Reference only: 1 for a connected slot")
(defvar *ref-hid-axis* (make-array 64 :initial-element 0) "Reference only: slot x 8 + axis -> s16")
(defvar *ref-hid-keys* (make-array 512 :initial-element 0) "Reference only: 1 for a key down, by usage")
(defvar *ref-hid-samples* 0 "Reference only: the samples taken")
(setf (aref *ref-hid-connected* 0) 1)

(defun ref-hid-reset ()
  "Reference only (tests): slot 0 connected, nothing pressed, every axis at rest, no key down"
  (dotimes (i 8) (setf (aref *ref-hid-buttons* i) 0 (aref *ref-hid-connected* i) (if (= i 0) 1 0)))
  (dotimes (i 64) (setf (aref *ref-hid-axis* i) 0))
  (dotimes (i 512) (setf (aref *ref-hid-keys* i) 0))
  nil)

(defun ref-hid-set (slot buttons &rest axes)
  "Reference only (tests): SLOT connected with BUTTONS, and its axes from the first (lx ly rx ry lt rt)"
  (setf (aref *ref-hid-buttons* slot) buttons (aref *ref-hid-connected* slot) 1)
  (loop for v in axes for i from 0 do (setf (aref *ref-hid-axis* (+ (* slot 8) i)) v))
  nil)

;;; ---- the host interface ----------------------------------------------------------------------------

;; sample SLOT now: the host's input pumped and read into the slot, the script's layer merged, the read
;; stamped -> bits 0..31 the slot's buttons, bit 32 set when it is connected. A guest calls it once at its
;; sample point; the other reads of the slot are HOST-HID-AXIS's
(defhost host-hid-sample ((slot u32)) u64
  (setq *ref-hid-samples* (+ *ref-hid-samples* 1))
  (if (< slot 8)
      (logior (aref *ref-hid-buttons* slot) (ash (aref *ref-hid-connected* slot) 32))
      0))

;; SLOT's AXIS as its last sample left it: -32768..32767 (a stick, y down positive), 0..32767 (a trigger)
(defhost host-hid-axis ((slot u32) (axis u32)) s32
  (if (and (< slot 8) (< axis 8)) (aref *ref-hid-axis* (+ (* slot 8) axis)) 0))

;; 1 while the key of USAGE ([HID-UT] page 07h, 0..511) is down
(defhost host-hid-key ((usage u32)) u8
  (if (< usage 512) (aref *ref-hid-keys* usage) 0))

;; the host's monotonic time of SLOT's newest input event, nanoseconds (0: none yet)
(defhost host-hid-stamp ((slot u32)) u64
  0)
(storeless-hosts host-hid-axis host-hid-key host-hid-stamp)

;;; ---- the abstract controls -------------------------------------------------------------------------
;;;
;;; Each control: its name, its kind (:button; :trigger, a button whose axis is its pressure; :axis, a
;;; stick's x or y; :dir, a stick's direction read as a button past a threshold), what it reads (the bit;
;;; the axis; for :dir the axis and its sign), its usage (page . id) [HID-UT], its place on a pad in tenths
;;; of a centimetre (x right, y down, the pad's centre 0 0; the layout of [W3CPAD]'s figure, *unverified*
;;; in its distances), and its role (:start :select :home :misc: a button named for what it does; :press a
;;; stick's press).

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *hid-controls*
    ;; name     kind      reads       usage         place      role
    '((select   :button   0           (9 . 9)       (-10 -5)   :select)
      (l3       :button   1           (9 . 11)      (-15 20)   :press)
      (r3       :button   2           (9 . 12)      (15 20)    :press)
      (start    :button   3           (9 . 10)      (10 -5)    :start)
      (up       :button   4           (1 . #x90)    (-30 -10))
      (right    :button   5           (1 . #x92)    (-20 0))
      (down     :button   6           (1 . #x91)    (-30 10))
      (left     :button   7           (1 . #x93)    (-40 0))
      (l2       :trigger  (8 . 4)     (1 . #x32)    (-30 -40))
      (r2       :trigger  (9 . 5)     (1 . #x35)    (30 -40))
      (l1       :button   10          (9 . 5)       (-30 -30))
      (r1       :button   11          (9 . 6)       (30 -30))
      (north    :button   12          (9 . 4)       (30 -10))
      (east     :button   13          (9 . 2)       (40 0))
      (south    :button   14          (9 . 1)       (30 10))
      (west     :button   15          (9 . 3)       (20 0))
      (home     :button   16          (9 . 17)      (0 5)      :home)
      (misc1    :button   17          (9 . 18)      (0 -15)    :misc)
      (lx       :axis     (0 . :x)    (1 . #x30)    (-15 20))
      (ly       :axis     (1 . :y)    (1 . #x31)    (-15 20))
      (rx       :axis     (2 . :x)    (1 . #x33)    (15 20))
      (ry       :axis     (3 . :y)    (1 . #x34)    (15 20))
      (lx-      :dir      (0 . -1)    (1 . #x30)    (-25 20))
      (lx+      :dir      (0 . 1)     (1 . #x30)    (-5 20))
      (ly-      :dir      (1 . -1)    (1 . #x31)    (-15 10))
      (ly+      :dir      (1 . 1)     (1 . #x31)    (-15 30))
      (rx-      :dir      (2 . -1)    (1 . #x33)    (5 20))
      (rx+      :dir      (2 . 1)     (1 . #x33)    (25 20))
      (ry-      :dir      (3 . -1)    (1 . #x34)    (15 10))
      (ry+      :dir      (3 . 1)     (1 . #x34)    (15 30))))

  (defun hid-control (name)
    (or (assoc (string name) *hid-controls* :key #'string :test #'string=)
        (error "hid: ~S is no abstract control" name)))

  ;; the threshold past which a stick's direction is pressed (half its travel)
  (defparameter *hid-dir-threshold* 16384)

  ;;; ---- the costs -----------------------------------------------------------------------------------
  ;;;
  ;;; HID-COST of the abstract control A for the guest control G (a plist: :kind :place :role :axis), an
  ;;; integer, NIL when A cannot serve G: the squared distance of their places (tenths of a centimetre:
  ;;; 1 cm apart costs 100), plus the kind's (a button served by a trigger past its threshold 50, by a
  ;;; stick's direction 600; a trigger served by a button, all or nothing, 300), plus 400 when both have
  ;;; roles that differ, or when one has a role and the other none. A stick axis serves only an axis of
  ;;; its own direction.

  (defparameter *hid-kind-cost*
    '((:button :button . 0) (:button :trigger . 50) (:button :dir . 150)
      (:trigger :trigger . 0) (:trigger :button . 300)
      (:axis :axis . 0)))

  (defun hid-cost (g a)
    (let ((k (find-if (lambda (x) (and (eq (car x) (getf g :kind)) (eq (cadr x) (second a)))) *hid-kind-cost*)))
      (when (and k (or (not (eq (getf g :kind) :axis)) (eq (getf g :axis) (cdr (third a)))))
        (let* ((p (getf g :place)) (q (fifth a))
               (dx (- (first p) (first q))) (dy (- (second p) (second q)))
               (rg (getf g :role)) (ra (sixth a)))
          (+ (* dx dx) (* dy dy) (cddr k) (if (eq rg ra) 0 400))))))

  ;;; ---- the solver: a minimum-cost assignment ----------------------------------------------------------
  ;;;
  ;;; The guest's controls (rows) onto distinct abstract controls (columns), the sum of the costs least:
  ;;; the Hungarian method with potentials, O(n^2 m) [KUHN55] [MUNKRES57]. A pair that cannot be has a
  ;;; cost past every real sum; a row left so, or one whose cost passes *HID-UNMAPPED*, is unmapped (the
  ;;; guest's control stays released or at rest). Ties go to the abstract control first in
  ;;; *HID-CONTROLS*: the answer is a function of the descriptions alone.

  (defparameter *hid-unmapped* 2000)
  (defconstant +hid-never+ 100000000)

  (defun hid-assign (cost n m)
    "COST: an N x M matrix of integers (N <= M), row-major in a vector, -> a vector of N columns, the least sum"
    (let ((u (make-array (+ n 1) :initial-element 0)) (v (make-array (+ m 1) :initial-element 0))
          (p (make-array (+ m 1) :initial-element 0)) (way (make-array (+ m 1) :initial-element 0)))
      (loop for i from 1 to n do
        (setf (aref p 0) i)
        (let ((j0 0) (minv (make-array (+ m 1) :initial-element (* 4 +hid-never+)))
              (used (make-array (+ m 1) :initial-element nil)))
          (loop
            (setf (aref used j0) t)
            (let ((i0 (aref p j0)) (delta (* 8 +hid-never+)) (j1 0))
              (loop for j from 1 to m do
                (unless (aref used j)
                  (let ((cur (- (aref cost (+ (* (- i0 1) m) (- j 1))) (aref u i0) (aref v j))))
                    (when (< cur (aref minv j)) (setf (aref minv j) cur (aref way j) j0))
                    (when (< (aref minv j) delta) (setq delta (aref minv j) j1 j)))))
              (loop for j from 0 to m do
                (if (aref used j)
                    (progn (incf (aref u (aref p j)) delta) (decf (aref v j) delta))
                    (decf (aref minv j) delta)))
              (setq j0 j1)
              (when (= (aref p j0) 0) (return))))
          (loop
            (let ((j1 (aref way j0)))
              (setf (aref p j0) (aref p j1))
              (setq j0 j1)
              (when (= j0 0) (return))))))
      (let ((r (make-array n :initial-element nil)))
        (loop for j from 1 to m do (when (> (aref p j) 0) (setf (aref r (- (aref p j) 1)) (- j 1))))
        r)))

  (defun hid-solve (controls)
    "CONTROLS: the guest's, (name . plist) each -> ((name . abstract-control-or-nil) ...), in their order"
    (let* ((n (length controls)) (m (length *hid-controls*))
           (cost (make-array (* n m))))
      (when (> n m) (error "hid-solve: ~D guest controls, more than the ~D abstract ones" n m))
      (loop for g in controls for i from 0 do
        (loop for a in *hid-controls* for j from 0 do
          ;; the column's index breaks ties: a cost is scaled so that it never outweighs a real difference
          (setf (aref cost (+ (* i m) j)) (let ((c (hid-cost (cdr g) a))) (if c (+ (* c 64) j) +hid-never+)))))
      (let ((cols (hid-assign cost n m)))
        (loop for g in controls for i from 0
              collect (let ((j (aref cols i)))
                        (cons (car g)
                              (and j (< (aref cost (+ (* i m) j)) +hid-never+)
                                   (<= (floor (aref cost (+ (* i m) j)) 64) *hid-unmapped*)
                                   (nth j *hid-controls*)))))))))

;;; ---- a guest pad -----------------------------------------------------------------------------------
;;;
;;; (defhid-pad NAME (CONTROL KIND &key place role bit low axis form) ...): the guest's controls.
;;;   KIND   :button, :trigger (an analog button) or :axis (a stick's, with :axis :x or :y)
;;;   PLACE  (x y) on the pad, in the frame of *HID-CONTROLS* (tenths of a centimetre, y down)
;;;   ROLE   :start :select :home :misc :press
;;;   BIT    a button's bit in the guest's button word; LOW t when the guest's wire is active low
;;;   FORM   an axis's or a trigger's value: :u8 (a byte, centred at 80h for a stick: the high byte of
;;;          the s16 plus 80h), :u8-up (the same with y up: 256 - the byte, at most 255), :s16 (as the
;;;          state holds it)
;;; The solve happens when the pad is declared; (hid-pad-map NAME) gives it.

(defmacro defhid-pad (name &rest controls)
  (let* ((cs (mapcar (lambda (c) (list* (first c) :kind (second c) (cddr c))) controls))
         (map (hid-solve cs)))
    `(eval-when (:compile-toplevel :load-toplevel :execute)
       (setf (get ',name :hid-pad) ',cs (get ',name :hid-map) ',map)
       ',name)))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun hid-pad-map (name)
    "the solved map of the pad NAME: ((guest-control . abstract-control-or-nil) ...)"
    (or (get name :hid-map) (error "hid: ~S is no pad of DEFHID-PAD" name)))

  (defun hid-pad-control (name control)
    (or (assoc control (get name :hid-pad) :test #'string= :key #'string)
        (error "hid: ~S has no control ~S" name control)))

  (defun hid-pad-buttons-spec (name b)
    "the per-bit rule of NAME's button word: each guest bit from its abstract control, then the
     active-low bits inverted"
    (let ((terms nil) (low 0))
      (dolist (gm (hid-pad-map name))
        (let* ((g (cdr (hid-pad-control name (car gm)))) (a (cdr gm)) (bit (getf g :bit)))
          (when bit
            (when (getf g :low) (setq low (logior low (ash 1 bit))))
            (when a
              (push (case (second a)
                      (:button `(ash (logand (ash ,b ,(- (third a))) 1) ,bit))
                      (:trigger `(ash (logand (ash ,b ,(- (car (third a)))) 1) ,bit))
                      (t nil))
                    terms)))))
      `(logxor (logior 0 ,@(remove nil terms)) ,low)))

  (defun hid-pad-buttons-expr (name b slot)
    "NAME's button word from B (HOST-HID-SAMPLE's value) and SLOT: the bits moved in groups, one mask
     and shift for each distance, the directions of a stick compared with the threshold, the active-low
     bits inverted"
    (let ((groups nil) (dirs nil) (low 0))
      (dolist (gm (hid-pad-map name))
        (let* ((g (cdr (hid-pad-control name (car gm)))) (a (cdr gm)) (bit (getf g :bit)))
          (when bit
            (when (getf g :low) (setq low (logior low (ash 1 bit))))
            (when a
              (case (second a)
                ((:button :trigger)
                 (let* ((from (if (eq (second a) :button) (third a) (car (third a))))
                        (d (- bit from)) (e (assoc d groups)))
                   (if e (setf (cdr e) (logior (cdr e) (ash 1 from))) (push (cons d (ash 1 from)) groups))))
                (:dir
                 (push `(if (,(if (> (cdr (third a)) 0) '> '<) (host-hid-axis ,slot ,(car (third a)))
                             ,(* (cdr (third a)) *hid-dir-threshold*))
                            ,(ash 1 bit) 0)
                       dirs)))))))
      (let* ((moved (mapcar (lambda (e) (if (= (car e) 0) `(logand ,b ,(cdr e)) `(ash (logand ,b ,(cdr e)) ,(car e))))
                            (sort groups #'< :key #'car)))
             (all (append moved (reverse dirs)))
             (word (if (and all (null (cdr all))) (car all) `(logior ,@all))))
        (if (= low 0) word `(logxor ,word ,low))))))

;; (hid-pad-buttons NAME B SLOT): the guest pad NAME's button word from B, HOST-HID-SAMPLE's value for
;; SLOT, by the build's solve
(defmacro hid-pad-buttons (name b slot)
  (let ((bv (gensym "B")) (sv (gensym "SLOT")))
    `(let ((,bv ,b) (,sv ,slot))
       (declare (type u64 ,bv) (type u32 ,sv) (ignorable ,sv))
       ,(hid-pad-buttons-expr name bv sv))))

;; (hid-pad-axis NAME CONTROL SLOT B): the guest's axis or trigger CONTROL of pad NAME in its form, from
;; the abstract axis the solve gave it (its rest value when it has none; a button's all or nothing, from B,
;; HOST-HID-SAMPLE's value)
(defmacro hid-pad-axis (name control slot b)
  (let* ((g (cdr (hid-pad-control name control)))
         (a (cdr (assoc control (hid-pad-map name) :test #'string= :key #'string)))
         (form (getf g :form :s16))
         (v (gensym "V")))
    (flet ((shape (expr stick)
             `(let ((,v ,expr))
                (declare (type s32 ,v))
                ,(ecase form
                   (:s16 v)
                   (:u8 (if stick `(ash (+ ,v 32768) -8) `(ash ,v -7)))
                   (:u8-up (if stick `(min 255 (- 256 (ash (+ ,v 32768) -8))) `(ash ,v -7)))))))
      (cond ((null a) (shape 0 (eq (getf g :kind) :axis)))
            ((eq (second a) :axis) (shape `(host-hid-axis ,slot ,(car (third a))) t))
            ((eq (second a) :trigger) (shape `(host-hid-axis ,slot ,(cdr (third a))) nil))
            ;; a trigger served by a button: all or nothing
            (t (shape `(if (logbitp ,(third a) ,b) 32767 0) nil))))))

;;; ---- a PC gameport's axis -------------------------------------------------------------------------
;;; A gameport axis is a one-shot's time (docs/hid.md, "The dos back end"): a pot of 0 to 100 kΩ charges a
;;; capacitor until the 558's threshold, 24.2 us + 0.011 us per ohm [IBMGCA]. RAW, LO, MID and HI are times in
;;; the same unit: the axis now, at its two ends and at its centre (the centre measured when the back end
;;; starts, the ends widened by what it sees). -> the abstract axis, -32768 at LO, 0 at MID, 32767 at HI,
;;; each half linear. The dos back end's C (tools/ctil/resolute/hid/hid.c hid_gameport_axis) is this
;;; function; tests/lib/hidgame.lisp and hidgame.c print the same cases from each.
(defun hid-gameport-axis (raw lo mid hi)
  (declare (type u64 raw lo mid hi))
  (cond ((or (= raw 0) (>= lo mid) (<= hi mid)) 0)
        ((< raw mid) (- (min 32768 (floor (* (- mid (max raw lo)) 32768) (- mid lo)))))
        (t (min 32767 (floor (* (- (min raw hi) mid) 32767) (- hi mid))))))

;;; the ends a back end starts with from the centre alone: the pot's model above, its ends 24.2 us and
;;; 24.2 + 1100 us about a centre of 24.2 + 550 us: LO = MID * 242 / 5742, HI = MID * 11242 / 5742
(defun hid-gameport-lo (mid) (declare (type u64 mid)) (floor (* mid 242) 5742))
(defun hid-gameport-hi (mid) (declare (type u64 mid)) (floor (* mid 11242) 5742))

;;; ---- host settings of the input back ends ----------------------------------------------------------

(define-host-setting "PAD_LIVE" "FILE"
  "a pad script read as live input, merged over a scripted run's script as the keyboard and the gamepad are (the tests' hand; default: none)"
  :when (:not (:os :dos)))
(define-host-setting "INPUT_DEV" "PATHS"
  "evdev input device paths, comma separated (default: every /dev/input/event0 to event31 that opens)"
  :when :input-evdev)
(define-host-setting "INPUT_GRAB" "1"
  "take each evdev device exclusively with EVIOCGRAB (default 0: shared)"
  :when :input-evdev)
(define-host-setting "JOY" "MODE"
  "MS-DOS gameport form: 2x2, 4axis or none (default 2x2)"
  :when :input-dos)
(define-host-setting "JOY_MS" "MS"
  "MS-DOS gameport axis poll interval in milliseconds (default 8)"
  :when :input-dos)
(define-host-setting "JOY_CAL" "CAL"
  "MS-DOS gameport axis calibration lo:mid:hi per axis, comma separated (default: measured at start)"
  :when :input-dos)
