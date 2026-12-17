;;;; xginput.lisp - GameInput.dll offline: one virtual gamepad, keyboard and mouse, the HID report decoders and the keyboard + mouse map.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (gameinput_shim.cpp, gameinput_hid.cpp, include/blackwall/input/gameinput_abi.h at commit
;;;; 04b83c3): the flat exports of the shim. The structs follow the public GameInput.h layouts (LP64, little-endian).
;;;; - Devices: 1 the gamepad (vendor 045Eh, product 0B12h, kinds gamepad | controller button | controller axis = 40006h,
;;;;   the four rumble motors 0Fh), 2 the keyboard (product 0001h, kind 10h), 3 the mouse (product 0002h, kind 20h).
;;;; - Readings: a history of at most 256 readings, handles counted from 1 for each instance. Create seeds three neutral
;;;;   readings (pad, keyboard, mouse; handles 1, 2, 3). GetCurrentReading takes the newest reading of the kind and device
;;;;   (kind 0 and device 0 match any), GetNextReading the oldest above the reference, GetPreviousReading the newest below
;;;;   it. A reading of the wrong kind is GAMEINPUT_E_READING_NOT_FOUND (838A0002h). Inject pushes a reading (device 0 is
;;;;   the kind's default device); the gamepad inject clamps the sticks to [-1, 1] and the triggers to [0, 1]; the mouse
;;;;   inject keeps the seven button bits 7Fh; the keyboard inject copies the key states.
;;;; - Rumble: a state per device of four floats, each clamped to [0, 1]; a missing device reads zero. SetRumbleState
;;;;   stores it and answers S_OK. SetHidRumble answers S_FALSE: no HID pad is attached offline.
;;;; - HID: the vendor 054Ch with product 05C4h or 09CCh is a DualShock 4 (type 1), 0CE6h a DualSense (type 2), anything
;;;;   else type 0. DecodeHidReport: DualShock 4 reports 01h (USB) and 11h (Bluetooth, two header bytes); DualSense 01h
;;;;   and 31h (Bluetooth, one header byte); a report of another id or a short one is S_FALSE (1). The axes are
;;;;   (byte - 127.5) / 127.5 clamped (the Y axes negated); a trigger is byte / 255; the face byte bits 0..3 are square,
;;;;   cross, circle, triangle, 4 L1, 5 R1, 6 L2 (1.0), 7 R2 (1.0); the extra byte bits 0 view, 1 menu, 2 and 3 the
;;;;   thumbsticks, 4 the PS button (menu); the hat's low nibble is a compass position from up (0 up .. 7 up-left), 8 and
;;;;   above is at rest. The analogue trigger byte wins when it is above zero.
;;;; - Haptics: a DualShock 4 takes the two main motors, a DualSense all four. Each motor byte is the clamped value times
;;;;   255 plus 0.5, truncated. The output report: DualShock 4 USB 05h (32 bytes; flags FFh at [1]; high at [3], low at [4]),
;;;;   Bluetooth 11h (78 bytes; flags C0h); DualSense USB 02h (48 bytes; flags 03h; high [3], low [4], right trigger [5],
;;;;   left trigger [6]), Bluetooth 31h (78 bytes; tag 10h at [1], flags 03h at [2], the motors at [4] to [7]). A report
;;;;   that does not fit the capacity is 0 bytes (S_FALSE).
;;;; - Keyboard + mouse map: the default enables the map with 14 key bindings (arrows D-pad, Enter and Space A, Escape and
;;;;   Backspace B, X, Y, Q and E shoulders, Tab view, P menu), the left stick on WASD, the right stick on IJKL, the
;;;;   triggers on 1 and 3, the middle mouse button on the right thumbstick, sensitivity 0.02, dead zone 0.15, the right
;;;;   button as the left trigger. Translate: a disabled map answers an all-zero state; a key or mouse button adds its
;;;;   binding; the mouse delta moves the right stick (scaled, dead zone, Y upward, the invert flag); a delta of zero
;;;;   leaves the key value of the stick. SetKeyboardMouseConfig with more than 256 bindings is E_INVALIDARG and changes
;;;;   nothing; a null or empty binding list keeps the default bindings.
;;;;
;;;; Ours:
;;;; - The timestamp is a logical clock: Create sets it to 0 and each stamp (a new reading or a timestamp query) adds
;;;;   1000 microseconds. The shim reads the host clock, which does not travel to other hosts.
;;;; - One instance at a time: a second GameInputCreate while one is live is E_FAIL. A new instance starts with empty
;;;;   history and rumble state; the keyboard + mouse map is the process's, as in the shim.
;;;; - A keyboard reading carries 32 keys at most (an inject of more is E_INVALIDARG); the rumble state keeps 16 devices
;;;;   (a seventeenth is E_OUTOFMEMORY).
;;;; - Offline there is no host keyboard, mouse, XInput pad or HID pad: GetKeyState and GetMouseState with reading 0 answer
;;;;   an empty state, and the rumble state is not sent to a pad.
;;;; - The COM interface (vtable of the instance, the device and the reading objects) is not part of the 26 exports and
;;;;   is not described here; the injected pad state that the COM readings read is not kept.

(in-package :os.xbox)

;;; ---- constants ------------------------------------------------------------------------------------

(defconstant +gi-handle+ (+ +hobj-base+ #xA000))   ; the instance handle (one at a time)
(defconstant +gi-hist+ 256)                        ; readings in the history (a ring)
(defconstant +gi-keys+ 32)                         ; key states per keyboard reading
(defconstant +gi-kbm+ 256)                         ; bindings of the keyboard + mouse map
(defconstant +gi-rumble+ 16)                       ; devices in the rumble state
(defconstant +gi-e-handle+ #x80070006)
(defconstant +gi-e-fail+ #x80004005)
(defconstant +gi-e-oom+ #x8007000E)
(defconstant +gi-e-notfound+ #x838A0002)           ; GAMEINPUT_E_READING_NOT_FOUND

(defconstant +gi-menu+ #x1)
(defconstant +gi-view+ #x2)
(defconstant +gi-a+ #x4)
(defconstant +gi-b+ #x8)
(defconstant +gi-x+ #x10)
(defconstant +gi-y+ #x20)
(defconstant +gi-dup+ #x40)
(defconstant +gi-ddown+ #x80)
(defconstant +gi-dleft+ #x100)
(defconstant +gi-dright+ #x200)
(defconstant +gi-lsh+ #x400)
(defconstant +gi-rsh+ #x800)
(defconstant +gi-lthumb+ #x1000)
(defconstant +gi-rthumb+ #x2000)

;;; ---- state ------------------------------------------------------------------------------------------

(declaim (type u8 *gi-live* *gi-kb-on* *gi-kb-inv* *gi-kb-rbt*)
         (type u64 *gi-clock* *gi-next*)
         (type u32 *gi-hn* *gi-hs* *gi-rb-n* *gi-kb-n*)
         (type (simple-array u64 (256)) *gi-h-handle* *gi-h-dev* *gi-h-ts*)
         (type (simple-array u32 (256)) *gi-h-kind* *gi-h-keyn* *gi-kb-vk* *gi-kb-btn*)
         (type (simple-array u8 (7168)) *gi-h-pad*)
         (type (simple-array u8 (10240)) *gi-h-mouse*)
         (type (simple-array u8 (98304)) *gi-h-keys*)
         (type (simple-array u64 (16)) *gi-rb-dev*)
         (type (simple-array u32 (64)) *gi-rb-p*)
         (type (simple-array u32 (10)) *gi-kb-axis*)
         (type (simple-array u32 (5)) *gi-kb-mouse*)
         (type (simple-array u8 (257)) *gi-snap*)
         (type single-float *gi-kb-sens* *gi-kb-dead*))

(defparameter *gi-live* 0)
(defparameter *gi-clock* 0)
(defparameter *gi-next* 1)
(defparameter *gi-hn* 0)
(defparameter *gi-hs* 0)
(defparameter *gi-h-handle* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *gi-h-dev* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *gi-h-ts* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *gi-h-kind* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *gi-h-keyn* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *gi-h-pad* (make-array 7168 :element-type 'u8 :initial-element 0))
(defparameter *gi-h-mouse* (make-array 10240 :element-type 'u8 :initial-element 0))
(defparameter *gi-h-keys* (make-array 98304 :element-type 'u8 :initial-element 0))
(defparameter *gi-rb-n* 0)
(defparameter *gi-rb-dev* (make-array 16 :element-type 'u64 :initial-element 0))
(defparameter *gi-rb-p* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *gi-kb-on* 1)
(defparameter *gi-kb-n* 14)
(defparameter *gi-kb-vk* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *gi-kb-btn* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *gi-kb-axis* (make-array 10 :element-type 'u32 :initial-element 0))
(defparameter *gi-kb-mouse* (make-array 5 :element-type 'u32 :initial-element 0))
(defparameter *gi-kb-sens* 0.02f0)
(defparameter *gi-kb-dead* 0.15f0)
(defparameter *gi-kb-inv* 0)
(defparameter *gi-kb-rbt* 1)
(defparameter *gi-snap* (make-array 257 :element-type 'u8 :initial-element 0))

(defun gi-instance-reset ()
  "the state of a new instance: the clock, the history and the rumble state (the map is not part of it)"
  (setq *gi-clock* 0 *gi-next* 1 *gi-hn* 0 *gi-hs* 0 *gi-rb-n* 0)
  nil)

(defun gi-kbm-default ()
  "the built-in keyboard + mouse map"
  (setq *gi-kb-on* 1 *gi-kb-n* 14 *gi-kb-inv* 0 *gi-kb-rbt* 1 *gi-kb-sens* 0.02f0 *gi-kb-dead* 0.15f0)
  (setf (aref *gi-kb-vk* 0) #x26 (aref *gi-kb-btn* 0) +gi-dup+
        (aref *gi-kb-vk* 1) #x28 (aref *gi-kb-btn* 1) +gi-ddown+
        (aref *gi-kb-vk* 2) #x25 (aref *gi-kb-btn* 2) +gi-dleft+
        (aref *gi-kb-vk* 3) #x27 (aref *gi-kb-btn* 3) +gi-dright+
        (aref *gi-kb-vk* 4) #x0D (aref *gi-kb-btn* 4) +gi-a+
        (aref *gi-kb-vk* 5) #x20 (aref *gi-kb-btn* 5) +gi-a+
        (aref *gi-kb-vk* 6) #x1B (aref *gi-kb-btn* 6) +gi-b+
        (aref *gi-kb-vk* 7) #x08 (aref *gi-kb-btn* 7) +gi-b+
        (aref *gi-kb-vk* 8) #x58 (aref *gi-kb-btn* 8) +gi-x+
        (aref *gi-kb-vk* 9) #x59 (aref *gi-kb-btn* 9) +gi-y+
        (aref *gi-kb-vk* 10) #x51 (aref *gi-kb-btn* 10) +gi-lsh+
        (aref *gi-kb-vk* 11) #x45 (aref *gi-kb-btn* 11) +gi-rsh+
        (aref *gi-kb-vk* 12) #x09 (aref *gi-kb-btn* 12) +gi-view+
        (aref *gi-kb-vk* 13) #x50 (aref *gi-kb-btn* 13) +gi-menu+)
  ;; left W S A D, right I K J L, left trigger 1, right trigger 3
  (setf (aref *gi-kb-axis* 0) #x57 (aref *gi-kb-axis* 1) #x53
        (aref *gi-kb-axis* 2) #x41 (aref *gi-kb-axis* 3) #x44
        (aref *gi-kb-axis* 4) #x49 (aref *gi-kb-axis* 5) #x4B
        (aref *gi-kb-axis* 6) #x4A (aref *gi-kb-axis* 7) #x4C
        (aref *gi-kb-axis* 8) #x31 (aref *gi-kb-axis* 9) #x33)
  (setf (aref *gi-kb-mouse* 0) 0 (aref *gi-kb-mouse* 1) 0
        (aref *gi-kb-mouse* 2) +gi-rthumb+ (aref *gi-kb-mouse* 3) 0 (aref *gi-kb-mouse* 4) 0)
  nil)

(defun xginput-reset ()
  "the initial state: no instance, the built-in map"
  (setq *gi-live* 0)
  (gi-instance-reset)
  (gi-kbm-default)
  nil)

;;; ---- helpers ----------------------------------------------------------------------------------------

(defun gi-stamp ()
  "the logical clock: each stamp adds 1000 microseconds"
  (setq *gi-clock* (+ *gi-clock* 1000)))

(defun gi-live-p (h)
  (declare (type u64 h))
  (and (= *gi-live* 1) (= h +gi-handle+)))

(defun gi-slot (i)
  "the ring slot of the I-th reading, oldest first"
  (declare (type u32 i))
  (logand (+ *gi-hs* i) 255))

(defun gi-put32 (arr base v)
  "the 32-bit value V, little-endian, into the byte array ARR at BASE"
  (setf (aref arr base) (ldb (byte 8 0) v)
        (aref arr (+ base 1)) (ldb (byte 8 8) v)
        (aref arr (+ base 2)) (ldb (byte 8 16) v)
        (aref arr (+ base 3)) (ldb (byte 8 24) v))
  nil)

(defun gi-push (dev kind)
  "a new reading of DEV and KIND: its handle, its stamp and an empty payload -> its slot"
  (declare (type u64 dev) (type u32 kind))
  (let ((slot 0))
    (declare (type u32 slot))
    (if (< *gi-hn* +gi-hist+)
        (progn (setq slot (gi-slot *gi-hn*))
               (setq *gi-hn* (+ *gi-hn* 1)))
        (progn (setq slot *gi-hs*)
               (setq *gi-hs* (logand (+ *gi-hs* 1) 255))))
    (setf (aref *gi-h-handle* slot) *gi-next*
          (aref *gi-h-dev* slot) dev
          (aref *gi-h-kind* slot) kind
          (aref *gi-h-ts* slot) (gi-stamp)
          (aref *gi-h-keyn* slot) 0)
    (setq *gi-next* (+ *gi-next* 1))
    (dotimes (i 28) (setf (aref *gi-h-pad* (+ (* slot 28) i)) 0))
    (dotimes (i 40) (setf (aref *gi-h-mouse* (+ (* slot 40) i)) 0))
    slot))

(defun gi-match (slot kind dev)
  "1 when the reading of SLOT is of KIND (0: any) and DEV (0: any)"
  (and (or (= kind 0) (/= 0 (logand (aref *gi-h-kind* slot) kind)))
       (or (= dev 0) (= (aref *gi-h-dev* slot) dev))))

(defun gi-scan (newest mode ref kind dev)
  "the slot of the first reading that matches KIND and DEV, walking the history newest first when NEWEST; MODE 1 takes
   handles above REF, 2 handles below REF, 0 any -> the slot, or -1"
  (declare (type u64 ref))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (k *gi-hn*)
      (let* ((slot (gi-slot (if newest (- *gi-hn* 1 k) k)))
             (h (aref *gi-h-handle* slot)))
        (when (and (< r 0)
                   (or (= mode 0) (and (= mode 1) (> h ref)) (and (= mode 2) (< h ref)))
                   (gi-match slot kind dev))
          (setq r slot))))
    r))

(defun gi-find (reading kind)
  "the slot of READING (of KIND exactly when KIND is not 0) -> the slot, or -1"
  (declare (type u64 reading) (type u32 kind))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (k *gi-hn*)
      (let ((slot (gi-slot k)))
        (when (and (< r 0)
                   (= (aref *gi-h-handle* slot) reading)
                   (or (= kind 0) (= (aref *gi-h-kind* slot) kind)))
          (setq r slot))))
    r))

(defun gi-dev-index (id)
  "the device index of ID (1 gamepad, 2 keyboard, 3 mouse) -> 0, 1, 2, or -1"
  (cond ((= id 1) 0) ((= id 2) 1) ((= id 3) 2) (t -1)))

(defun gi-dev-kind (i)
  (cond ((= i 0) #x40006) ((= i 1) #x10) (t #x20)))

(defun gi-dev-product (i)
  (cond ((= i 0) #x0B12) ((= i 1) #x0001) (t #x0002)))

(defun gi-dev-motors (i)
  (if (= i 0) #x0F 0))

(defun gi-write-info (out i)
  "GAMEINPUT_DEVICE_INFO (88 bytes) of device index I at OUT"
  (declare (type u64 out))
  (mem-write 64 out (+ i 1) :le)
  (mem-write 16 (+ out 8) #x045E :le)
  (mem-write 16 (+ out 10) (gi-dev-product i) :le)
  (mem-write 32 (+ out 12) (gi-dev-kind i) :le)
  (mem-write 32 (+ out 16) (gi-dev-motors i) :le)
  (guest-zero (+ out 20) 64)
  (cond ((= i 0) (put-literal (+ out 20) "Blackwall Virtual Xbox Series Controller"))
        ((= i 1) (put-literal (+ out 20) "Blackwall Virtual Keyboard"))
        (t (put-literal (+ out 20) "Blackwall Virtual Mouse")))
  (mem-write 32 (+ out 84) 0 :le)
  nil)

(defun gi-cl (x lo hi)
  "std::clamp: LO below, HI above, else X"
  (declare (type single-float x lo hi))
  (cond ((< x lo) lo)
        ((< hi x) hi)
        (t x)))

(defun gi-clampf (u lo hi)
  "the float of the bits U clamped to [LO, HI] -> its bits"
  (f32-bits (gi-cl (bits-f32 u) lo hi)))

(defun gi-param (params k)
  "rumble motor K (0 low, 1 high, 2 left trigger, 3 right trigger) of the GAMEINPUT_RUMBLE_PARAMS at PARAMS, clamped
   to [0, 1], as bits; zero for a null pointer"
  (if (= params 0)
      0
      (gi-clampf (mem-read 32 (+ params (* 4 k)) :le) 0f0 1f0)))

(defun gi-write-state (out bt lt rt lx ly rx ry)
  "GAMEINPUT_GAMEPAD_STATE (28 bytes) at OUT"
  (declare (type single-float lt rt lx ly rx ry) (type u32 bt))
  (mem-write 32 out bt :le)
  (mem-write 32 (+ out 4) (f32-bits lt) :le)
  (mem-write 32 (+ out 8) (f32-bits rt) :le)
  (mem-write 32 (+ out 12) (f32-bits lx) :le)
  (mem-write 32 (+ out 16) (f32-bits ly) :le)
  (mem-write 32 (+ out 20) (f32-bits rx) :le)
  (mem-write 32 (+ out 24) (f32-bits ry) :le)
  nil)

;;; ---- rumble state ----------------------------------------------------------------------------------

(defun gi-rb-find (dev)
  "the index of DEV in the rumble state, or -1"
  (let ((r -1))
    (dotimes (i *gi-rb-n*)
      (when (and (< r 0) (= (aref *gi-rb-dev* i) dev))
        (setq r i)))
    r))

(defun gi-rb-store (dev params)
  "the rumble state of DEV := PARAMS (clamped) -> its index, or -1 when the table is full"
  (let ((s (gi-rb-find dev)))
    (if (and (< s 0) (>= *gi-rb-n* +gi-rumble+))
        -1
        (progn
          (when (< s 0)
            (setq s *gi-rb-n*)
            (setq *gi-rb-n* (+ *gi-rb-n* 1))
            (setf (aref *gi-rb-dev* s) dev))
          (dotimes (k 4)
            (setf (aref *gi-rb-p* (+ (* s 4) k)) (gi-param params k)))
          s))))

;;; ---- HID reports -----------------------------------------------------------------------------------

(defun gi-classify (vid pid)
  "the pad type of a HID (vendor, product): 1 DualShock 4, 2 DualSense, 0 none"
  (cond ((/= vid #x054C) 0)
        ((or (= pid #x05C4) (= pid #x09CC)) 1)
        ((= pid #x0CE6) 2)
        (t 0)))

(defun gi-byte (base i)
  (mem-read 8 (+ base i)))

(defun gi-axis (v)
  "a stick byte (128 at rest) as [-1, 1]"
  (declare (type u8 v))
  (gi-cl (/ (- (float v 1f0) 127.5f0) 127.5f0) -1f0 1f0))

(defun gi-trig (v)
  "a trigger byte as [0, 1]"
  (declare (type u8 v))
  (gi-cl (/ (float v 1f0) 255f0) 0f0 1f0))

(defun gi-hat (h)
  "the d-pad of a hat nibble (0 up, clockwise to 7 up-left; 8 and above at rest)"
  (let ((n (logand h 15)))
    (cond ((= n 0) +gi-dup+)
          ((= n 1) (logior +gi-dup+ +gi-dright+))
          ((= n 2) +gi-dright+)
          ((= n 3) (logior +gi-ddown+ +gi-dright+))
          ((= n 4) +gi-ddown+)
          ((= n 5) (logior +gi-ddown+ +gi-dleft+))
          ((= n 6) +gi-dleft+)
          ((= n 7) (logior +gi-dup+ +gi-dleft+))
          (t 0))))

(defun gi-face (face extra)
  "the face, shoulder and switch buttons of the face byte and the extra byte (the triggers' switches are not here)"
  (declare (type u8 face extra))
  (let ((b 0))
    (declare (type u32 b))
    (when (/= 0 (logand face #x01)) (setq b (logior b +gi-x+)))
    (when (/= 0 (logand face #x02)) (setq b (logior b +gi-a+)))
    (when (/= 0 (logand face #x04)) (setq b (logior b +gi-b+)))
    (when (/= 0 (logand face #x08)) (setq b (logior b +gi-y+)))
    (when (/= 0 (logand face #x10)) (setq b (logior b +gi-lsh+)))
    (when (/= 0 (logand face #x20)) (setq b (logior b +gi-rsh+)))
    (when (/= 0 (logand extra #x01)) (setq b (logior b +gi-view+)))
    (when (/= 0 (logand extra #x02)) (setq b (logior b +gi-menu+)))
    (when (/= 0 (logand extra #x04)) (setq b (logior b +gi-lthumb+)))
    (when (/= 0 (logand extra #x08)) (setq b (logior b +gi-rthumb+)))
    (when (/= 0 (logand extra #x10)) (setq b (logior b +gi-menu+)))
    b))

(defun gi-decode-ds4 (base data out)
  "a DualShock 4 payload at DATA + BASE (sticks at 0..3, buttons 4, extra 5, hat 6, L2 7, R2 8) -> the state at OUT"
  (let* ((lx (gi-axis (gi-byte data base)))
         (ly (- (gi-axis (gi-byte data (+ base 1)))))
         (rx (gi-axis (gi-byte data (+ base 2))))
         (ry (- (gi-axis (gi-byte data (+ base 3)))))
         (fa (gi-byte data (+ base 4)))
         (ex (gi-byte data (+ base 5)))
         (l2 (gi-byte data (+ base 7)))
         (r2 (gi-byte data (+ base 8)))
         (lt (if (/= 0 (logand fa #x40)) 1f0 0f0))
         (rt (if (/= 0 (logand fa #x80)) 1f0 0f0)))
    (when (> l2 0) (setq lt (gi-trig l2)))
    (when (> r2 0) (setq rt (gi-trig r2)))
    (gi-write-state out (logior (gi-face fa ex) (gi-hat (gi-byte data (+ base 6)))) lt rt lx ly rx ry)
    t))

(defun gi-decode-ds (base data out)
  "a DualSense payload at DATA + BASE (sticks 0..3, L2 4, R2 5, sequence 6, buttons 7, extra 8, hat 9) -> the state"
  (let* ((lx (gi-axis (gi-byte data base)))
         (ly (- (gi-axis (gi-byte data (+ base 1)))))
         (rx (gi-axis (gi-byte data (+ base 2))))
         (ry (- (gi-axis (gi-byte data (+ base 3)))))
         (lt (gi-trig (gi-byte data (+ base 4))))
         (rt (gi-trig (gi-byte data (+ base 5))))
         (fa (gi-byte data (+ base 7)))
         (ex (gi-byte data (+ base 8))))
    (when (/= 0 (logand fa #x40)) (setq lt 1f0))
    (when (/= 0 (logand fa #x80)) (setq rt 1f0))
    (gi-write-state out (logior (gi-face fa ex) (gi-hat (gi-byte data (+ base 9)))) lt rt lx ly rx ry)
    t))

(defun gi-decode (ty rid data len out)
  "one input report of a pad of type TY, id RID, payload at DATA of LEN bytes -> the state at OUT; NIL when the report is
   not the pad's or is short (the state is then untouched)"
  (declare (type u32 rid len) (type u64 data out))
  (cond ((= data 0) nil)
        ((= ty 1)
         (let ((base (cond ((= rid #x01) 0) ((= rid #x11) 2) (t -1))))
           (if (or (< base 0) (< len (+ base 9)))
               nil
               (gi-decode-ds4 base data out))))
        ((= ty 2)
         (let ((base (cond ((= rid #x01) 0) ((= rid #x31) 1) (t -1))))
           (if (or (< base 0) (< len (+ base 10)))
               nil
               (gi-decode-ds base data out))))
        (t nil)))

(defun gi-haptics (ty)
  "the motor mask of a pad type: a DualShock 4 the two main motors (3), a DualSense all four (Fh)"
  (cond ((= ty 1) 3)
        ((= ty 2) #xF)
        (t 0)))

(defun gi-motor (u)
  "a motor value (bits of a float) as its report byte: clamped, times 255, plus 0.5, truncated"
  (truncate (+ (* (gi-cl (bits-f32 u) 0f0 1f0) 255f0) 0.5f0)))

(defun gi-encode (ty bt hi lo lt rt out cap)
  "the output report of a pad of type TY (BT: Bluetooth) carrying the motor values (bits) into OUT, CAP bytes -> its size
   (0 when it does not fit or the pad has no haptics)"
  (let ((hib (gi-motor hi))
        (lob (gi-motor lo))
        (ltb (if (= ty 2) (gi-motor lt) 0))
        (rtb (if (= ty 2) (gi-motor rt) 0)))
    (cond ((= ty 1)
           (if bt
               (if (< cap 78) 0
                   (progn (guest-zero out 78)
                          (mem-write 8 out #x11)
                          (mem-write 8 (+ out 1) #xC0)
                          (mem-write 8 (+ out 3) hib)
                          (mem-write 8 (+ out 4) lob)
                          78))
               (if (< cap 32) 0
                   (progn (guest-zero out 32)
                          (mem-write 8 out 5)
                          (mem-write 8 (+ out 1) #xFF)
                          (mem-write 8 (+ out 3) hib)
                          (mem-write 8 (+ out 4) lob)
                          32))))
          ((= ty 2)
           (if bt
               (if (< cap 78) 0
                   (progn (guest-zero out 78)
                          (mem-write 8 out #x31)
                          (mem-write 8 (+ out 1) #x10)
                          (mem-write 8 (+ out 2) 3)
                          (mem-write 8 (+ out 4) hib)
                          (mem-write 8 (+ out 5) lob)
                          (mem-write 8 (+ out 6) rtb)
                          (mem-write 8 (+ out 7) ltb)
                          78))
               (if (< cap 48) 0
                   (progn (guest-zero out 48)
                          (mem-write 8 out 2)
                          (mem-write 8 (+ out 1) 3)
                          (mem-write 8 (+ out 3) hib)
                          (mem-write 8 (+ out 4) lob)
                          (mem-write 8 (+ out 5) rtb)
                          (mem-write 8 (+ out 6) ltb)
                          48))))
          (t 0))))

;;; ---- keyboard + mouse map --------------------------------------------------------------------------

(defun gi-kbm-install (config)
  "the map of the GAMEINPUT_KBM_CONFIG at CONFIG (checked by the caller); a null or empty binding list keeps the defaults"
  (declare (type u64 config))
  (gi-kbm-default)
  (setq *gi-kb-on* (if (/= 0 (mem-read 32 config :le)) 1 0))
  (let ((bp (mem-read 64 (+ config 8) :le))
        (bc (mem-read 32 (+ config 4) :le)))
    (when (and (/= bp 0) (> bc 0))
      (setq *gi-kb-n* bc)
      (dotimes (i bc)
        (setf (aref *gi-kb-vk* i) (mem-read 32 (+ bp (* 8 i)) :le)
              (aref *gi-kb-btn* i) (mem-read 32 (+ bp (* 8 i) 4) :le)))))
  (dotimes (k 10)
    (setf (aref *gi-kb-axis* k) (mem-read 32 (+ config (+ 16 (* 4 k))) :le)))
  (dotimes (k 5)
    (setf (aref *gi-kb-mouse* k) (mem-read 32 (+ config (+ 56 (* 4 k))) :le)))
  (let ((s (bits-f32 (mem-read 32 (+ config 76) :le)))
        (d (bits-f32 (mem-read 32 (+ config 80) :le))))
    (setq *gi-kb-sens* (if (> s 0f0) s 0f0))
    (setq *gi-kb-dead* (if (< 0f0 d) d 0f0)))
  (setq *gi-kb-inv* (if (/= 0 (mem-read 32 (+ config 84) :le)) 1 0))
  (setq *gi-kb-rbt* (if (/= 0 (mem-read 32 (+ config 88) :le)) 1 0))
  nil)

(defun gi-snapshot (input)
  "the key snapshot of the GAMEINPUT_KEYBOARD_MOUSE_STATE at INPUT into *GI-SNAP* (index 256 for every key above 255)"
  (declare (type u64 input))
  (dotimes (i 257) (setf (aref *gi-snap* i) 0))
  (let ((pk (mem-read 64 input :le))
        (n (mem-read 32 (+ input 8) :le)))
    (when (/= pk 0)
      (dotimes (i n)
        (let ((vk (mem-read 32 (+ pk (* 4 i)) :le)))
          (setf (aref *gi-snap* (if (< vk 256) vk 256)) 1)))))
  nil)

(defun gi-in (vk)
  "1 when the key VK (0 is none) is down in the snapshot"
  (and (/= vk 0) (= 1 (aref *gi-snap* (if (< vk 256) vk 256)))))

(defun gi-pair (neg pos)
  (- (if (gi-in pos) 1f0 0f0) (if (gi-in neg) 1f0 0f0)))

(defun gi-translate (dx dy mb out)
  "the map over the snapshot and the mouse (delta DX, DY, buttons MB: bit 0 left, 1 right, 2 middle, 3 back, 4 forward)
   -> the gamepad state at OUT"
  (declare (type single-float dx dy) (type u32 mb))
  (if (= *gi-kb-on* 0)
      (gi-write-state out 0 0f0 0f0 0f0 0f0 0f0 0f0)
      (let ((bt 0) (lt 0f0) (rt 0f0) (rx 0f0) (ry 0f0))
        (declare (type u32 bt) (type single-float lt rt rx ry))
        (dotimes (i *gi-kb-n*)
          (when (gi-in (aref *gi-kb-vk* i))
            (setq bt (logior bt (aref *gi-kb-btn* i)))))
        (let ((lx (gi-pair (aref *gi-kb-axis* 2) (aref *gi-kb-axis* 3)))
              (ly (gi-pair (aref *gi-kb-axis* 1) (aref *gi-kb-axis* 0))))
          (setq rx (gi-pair (aref *gi-kb-axis* 6) (aref *gi-kb-axis* 7)))
          (setq ry (gi-pair (aref *gi-kb-axis* 5) (aref *gi-kb-axis* 4)))
          (when (gi-in (aref *gi-kb-axis* 8)) (setq lt 1f0))
          (when (gi-in (aref *gi-kb-axis* 9)) (setq rt 1f0))
          (dotimes (i 5)
            (when (and (/= 0 (logand mb (ash 1 i))) (/= 0 (aref *gi-kb-mouse* i)))
              (setq bt (logior bt (aref *gi-kb-mouse* i)))))
          (when (/= 0 (logand mb 1)) (setq rt 1f0))
          (when (/= 0 (logand mb 2))
            (if (/= *gi-kb-rbt* 0)
                (setq lt 1f0)
                (setq bt (logior bt +gi-b+))))
          ;; the mouse moves the right stick: scaled, dead zone, Y upward
          (let ((look-x (* dx *gi-kb-sens*))
                (look-y (* dy *gi-kb-sens*)))
            (declare (type single-float look-x look-y))
            (when (/= *gi-kb-inv* 0) (setq look-y (- look-y)))
            (setq look-y (- look-y))
            (when (< (abs look-x) *gi-kb-dead*) (setq look-x 0f0))
            (when (< (abs look-y) *gi-kb-dead*) (setq look-y 0f0))
            (when (/= look-x 0f0) (setq rx (gi-cl look-x -1f0 1f0)))
            (when (/= look-y 0f0) (setq ry (gi-cl look-y -1f0 1f0))))
          (gi-write-state out bt lt rt lx ly rx ry)))))

;;; ---- the exports: the instance and its devices -----------------------------------------------------

(defxhle "GameInput.dll" "GameInputCreate"
  (cond ((= out-game-input 0) +e-invalidarg+)
        ((= *gi-live* 1) +gi-e-fail+)
        (t (gi-instance-reset)
           (setq *gi-live* 1)
           (mem-write 64 out-game-input +gi-handle+ :le)
           (gi-push 1 #x40000)
           (gi-push 2 #x10)
           (gi-push 3 #x20)
           0)))

(defxhle "GameInput.dll" "GameInputDestroy"
  (if (gi-live-p game-input)
      (progn (setq *gi-live* 0) 0)
      +gi-e-handle+))

(defxhle "GameInput.dll" "GameInputGetCurrentTimestamp"
  (if (gi-live-p game-input) (gi-stamp) 0))

(defxhle "GameInput.dll" "GameInputEnumerateDevices"
  (cond ((= out-count 0) +e-invalidarg+)
        ((not (gi-live-p game-input)) +gi-e-handle+)
        (t (let ((count 0))
             (declare (type u32 count))
             (dotimes (i 3)
               (when (or (= input-kind 0) (/= 0 (logand (gi-dev-kind i) input-kind)))
                 (when (and (/= out-device-ids 0) (< count capacity))
                   (mem-write 64 (+ out-device-ids (* 8 count)) (+ i 1) :le))
                 (setq count (+ count 1))))
             (mem-write 32 out-count count :le)
             0))))

(defxhle "GameInput.dll" "GameInputGetDeviceInfo"
  (cond ((= out-info 0) +e-invalidarg+)
        ((not (gi-live-p game-input)) +gi-e-handle+)
        (t (let ((i (gi-dev-index device-id)))
             (if (< i 0)
                 +e-invalidarg+
                 (progn (gi-write-info out-info i) 0))))))

(defxhle "GameInput.dll" "GameInputGetHidDeviceType"
  (gi-classify vendor-id product-id))

(defxhle "GameInput.dll" "GameInputGetHidHaptics"
  (cond ((= out-motor-mask 0) +e-invalidarg+)
        (t (mem-write 32 out-motor-mask 0 :le)
           (let ((ty (gi-classify vendor-id product-id)))
             (if (= ty 0)
                 1
                 (progn (mem-write 32 out-motor-mask (gi-haptics ty) :le) 0))))))

(defxhle "GameInput.dll" "GameInputEncodeHidRumble"
  (cond ((= out-bytes 0) +e-invalidarg+)
        (t (mem-write 32 out-bytes 0 :le)
           (let ((ty (gi-classify vendor-id product-id)))
             (if (= ty 0)
                 1
                 (let ((n (if (= out-report 0)
                              0
                              (gi-encode ty (= transport 1)
                                         (gi-param params 1) (gi-param params 0)
                                         (gi-param params 2) (gi-param params 3)
                                         out-report capacity))))
                   (mem-write 32 out-bytes n :le)
                   (if (/= n 0) 0 1)))))))

(defxhle "GameInput.dll" "GameInputDecodeHidReport"
  (cond ((or (= report 0) (= out-state 0)) +e-invalidarg+)
        (t (let ((ty (gi-classify (mem-read 16 report :le) (mem-read 16 (+ report 2) :le))))
             (if (= ty 0)
                 1
                 (if (gi-decode ty
                                (mem-read 8 (+ report 4))
                                (mem-read 64 (+ report 8) :le)
                                (mem-read 32 (+ report 16) :le)
                                out-state)
                     0
                     1))))))

(defxhle "GameInput.dll" "GameInputGetCurrentReading"
  (cond ((= out-reading 0) +e-invalidarg+)
        ((not (gi-live-p game-input)) +gi-e-handle+)
        (t (let ((s (gi-scan t 0 0 input-kind device-id)))
             (if (< s 0)
                 +gi-e-notfound+
                 (progn (mem-write 64 out-reading (aref *gi-h-handle* s) :le) 0))))))

(defxhle "GameInput.dll" "GameInputGetNextReading"
  (cond ((= out-reading 0) +e-invalidarg+)
        ((not (gi-live-p game-input)) +gi-e-handle+)
        (t (let ((s (gi-scan nil 1 reference-reading input-kind device-id)))
             (if (< s 0)
                 +gi-e-notfound+
                 (progn (mem-write 64 out-reading (aref *gi-h-handle* s) :le) 0))))))

(defxhle "GameInput.dll" "GameInputGetPreviousReading"
  (cond ((= out-reading 0) +e-invalidarg+)
        ((not (gi-live-p game-input)) +gi-e-handle+)
        (t (let ((s (gi-scan t 2 reference-reading input-kind device-id)))
             (if (< s 0)
                 +gi-e-notfound+
                 (progn (mem-write 64 out-reading (aref *gi-h-handle* s) :le) 0))))))

(defxhle "GameInput.dll" "GameInputGetReadingTimestamp"
  (if (not (gi-live-p game-input))
      0
      (let ((s (gi-find reading 0)))
        (if (< s 0) 0 (aref *gi-h-ts* s)))))

(defxhle "GameInput.dll" "GameInputGetGamepadState"
  (cond ((= out-state 0) +e-invalidarg+)
        ((not (gi-live-p game-input)) +gi-e-handle+)
        (t (let ((s (gi-find reading #x40000)))
             (if (< s 0)
                 +gi-e-notfound+
                 (progn (dotimes (i 28)
                          (mem-write 8 (+ out-state i) (aref *gi-h-pad* (+ (* s 28) i))))
                        0))))))

(defxhle "GameInput.dll" "GameInputGetKeyState"
  (cond ((not (gi-live-p game-input)) 0)
        ((= reading 0) 0)
        (t (let ((s (gi-find reading #x10)))
             (if (< s 0)
                 0
                 (let ((n (if (< max-keys (aref *gi-h-keyn* s)) max-keys (aref *gi-h-keyn* s))))
                   (when (and (/= out-keys 0) (> n 0))
                     (dotimes (i (* 12 n))
                       (mem-write 8 (+ out-keys i) (aref *gi-h-keys* (+ (* s 384) i)))))
                   n))))))

(defxhle "GameInput.dll" "GameInputGetMouseState"
  (cond ((= out-state 0) +e-invalidarg+)
        ((not (gi-live-p game-input)) +gi-e-handle+)
        ((= reading 0) (guest-zero out-state 40) 0)
        (t (let ((s (gi-find reading #x20)))
             (if (< s 0)
                 +gi-e-notfound+
                 (progn (dotimes (i 40)
                          (mem-write 8 (+ out-state i) (aref *gi-h-mouse* (+ (* s 40) i))))
                        0))))))

(defxhle "GameInput.dll" "GameInputGetRumbleState"
  (cond ((= out-params 0) +e-invalidarg+)
        ((not (gi-live-p game-input)) +gi-e-handle+)
        (t (let ((s (gi-rb-find device-id)))
             (dotimes (k 4)
               (mem-write 32 (+ out-params (* 4 k))
                          (if (< s 0) 0 (aref *gi-rb-p* (+ (* s 4) k)))
                          :le))
             0))))

(defxhle "GameInput.dll" "GameInputSetRumbleState"
  (if (not (gi-live-p game-input))
      +gi-e-handle+
      (if (< (gi-rb-store device-id params) 0)
          +gi-e-oom+
          0)))

(defxhle "GameInput.dll" "GameInputSetHidRumble"
  1)

(defxhle "GameInput.dll" "GameInputInjectGamepadState"
  (cond ((= state 0) +e-invalidarg+)
        ((not (gi-live-p game-input)) +gi-e-handle+)
        (t (let ((s (gi-push (if (= device-id 0) 1 device-id) #x40000)))
             (gi-put32 *gi-h-pad* (* s 28) (mem-read 32 state :le))
             (gi-put32 *gi-h-pad* (+ (* s 28) 4) (gi-clampf (mem-read 32 (+ state 4) :le) 0f0 1f0))
             (gi-put32 *gi-h-pad* (+ (* s 28) 8) (gi-clampf (mem-read 32 (+ state 8) :le) 0f0 1f0))
             (gi-put32 *gi-h-pad* (+ (* s 28) 12) (gi-clampf (mem-read 32 (+ state 12) :le) -1f0 1f0))
             (gi-put32 *gi-h-pad* (+ (* s 28) 16) (gi-clampf (mem-read 32 (+ state 16) :le) -1f0 1f0))
             (gi-put32 *gi-h-pad* (+ (* s 28) 20) (gi-clampf (mem-read 32 (+ state 20) :le) -1f0 1f0))
             (gi-put32 *gi-h-pad* (+ (* s 28) 24) (gi-clampf (mem-read 32 (+ state 24) :le) -1f0 1f0))
             0))))

(defxhle "GameInput.dll" "GameInputInjectKeyState"
  (cond ((not (gi-live-p game-input)) +gi-e-handle+)
        ((and (/= keys 0) (> key-count +gi-keys+)) +e-invalidarg+)
        (t (let* ((s (gi-push (if (= device-id 0) 2 device-id) #x10))
                  (n (if (= keys 0) 0 key-count)))
             (setf (aref *gi-h-keyn* s) n)
             (dotimes (i (* 12 n))
               (setf (aref *gi-h-keys* (+ (* s 384) i)) (mem-read 8 (+ keys i))))
             0))))

(defxhle "GameInput.dll" "GameInputInjectMouseState"
  (cond ((= state 0) +e-invalidarg+)
        ((not (gi-live-p game-input)) +gi-e-handle+)
        (t (let ((s (gi-push (if (= device-id 0) 3 device-id) #x20)))
             (dotimes (i 40)
               (setf (aref *gi-h-mouse* (+ (* s 40) i)) (mem-read 8 (+ state i))))
             (gi-put32 *gi-h-mouse* (* s 40) (logand (mem-read 32 state :le) #x7F))
             0))))

;;; ---- the exports: raw HID and the keyboard + mouse map --------------------------------------------

(defxhle "GameInput.dll" "GameInputSetKeyboardMouseConfig"
  (cond ((= config 0) +e-invalidarg+)
        ((and (/= (mem-read 64 (+ config 8) :le) 0) (> (mem-read 32 (+ config 4) :le) +gi-kbm+))
         +e-invalidarg+)
        (t (gi-kbm-install config)
           0)))

(defxhle "GameInput.dll" "GameInputResetKeyboardMouseConfig"
  (progn (gi-kbm-default) 0))

(defxhle "GameInput.dll" "GameInputSetKeyboardMouseEnabled"
  (progn (setq *gi-kb-on* (if (/= enabled 0) 1 0)) 0))

(defxhle "GameInput.dll" "GameInputTranslateKeyboardMouse"
  (if (or (= input 0) (= out-state 0))
      +e-invalidarg+
      (progn
        (gi-snapshot input)
        (gi-translate (bits-f32 (mem-read 32 (+ input 12) :le))
                      (bits-f32 (mem-read 32 (+ input 16) :le))
                      (mem-read 32 (+ input 20) :le)
                      out-state)
        0)))
