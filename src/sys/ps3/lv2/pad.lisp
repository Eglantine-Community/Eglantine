;;;; pad.lisp - cellPad (exported by the sys_io library).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Pads come from the abstract HID state (src/lib/hid.lisp): HOST-HID-SAMPLE
;;;; samples a slot at the guest's poll and PS3-PAD's solved transform gives
;;;; the digital buttons and sticks. The pressure of a pressed
;;;; button is full (255) in press mode; the motion sensors are at rest. A pad
;;;; is a standard one as RPCS3's handlers make it: press and sensor modes, the
;;;; high-precision sticks and the actuators (RPCS3's Input/*_handler.cpp and
;;;; Modules/cellPad.cpp [RPCS3], facts only).

(in-package :sys.ps3.lv2)

(defconstant cell_pad_error_fatal #x80121101)
(defconstant cell_pad_error_invalid_parameter #x80121102)
(defconstant cell_pad_error_already_initialized #x80121103)
(defconstant cell_pad_error_uninitialized #x80121104)
(defconstant cell_pad_error_resource_allocation_failed #x80121105)
(defconstant cell_pad_error_data_read_failed #x80121106)
(defconstant cell_pad_error_no_device #x80121107)
(defconstant cell_pad_error_unsupported_gamepad #x80121108)
(defconstant cell_pad_error_too_many_devices #x80121109)
(defconstant cell_pad_error_ebusy #x8012110A)

(defconstant cell_max_pads 127)
(defconstant cell_pad_max_port_num 7)
(defconstant cell_pad_max_codes 64)
(defconstant cell_pad_status_connected 1)
(defconstant cell_pad_capability_ps3_conformity 1)
(defconstant cell_pad_capability_press_mode 2)
(defconstant cell_pad_capability_sensor_mode 4)
(defconstant cell_pad_capability_hp_analog_stick 8)
(defconstant cell_pad_capability_actuator 16)
(defconstant pad-capability #x1F)          ; all five: a standard pad
(defconstant cell_pad_dev_type_standard 0)

(define-guest-struct cell-pad-data
  (len s32) (button u16 64))

(define-guest-struct cell-pad-info2
  (max-connect u32) (now-connect u32) (system-info u32)
  (port-status u32 7) (port-setting u32 7) (device-capability u32 7) (device-type u32 7))

(defconstant cell_pad_setting_press_on 2)
(defconstant cell_pad_setting_sensor_on 4)

(declaim (type (unsigned-byte 32) *pad-max-connect*)
         (type (simple-array (unsigned-byte 32) (7)) *pad-setting*)
         (type (simple-array (unsigned-byte 64) (7)) *pad-report* *pad-time*))
(defparameter *pad-max-connect* 0)   ; 0 = not initialised
(defparameter *pad-setting* (make-array 7 :element-type '(unsigned-byte 32) :initial-element 0))

;; A zero report means that the next read must deliver a sample. A valid
;; report has a nonzero length above the four axes and two digital bytes.
(defparameter *pad-report* (make-array 7 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *pad-time* (make-array 7 :element-type '(unsigned-byte 64) :initial-element 0))

;; the pressure entries of CellPadData (from button[8]) and the digital bit
;; each follows: (index digital-byte mask)
(defmacro pad-put-pressure (data d1 d2)
  `(progn
     ,@(mapcar (lambda (e)
                 (destructuring-bind (i byte mask) e
                   `(guest-set cell-pad-data button ,data ,i
                               (if (logtest ,(if (= byte 1) d1 d2) ,mask) 255 0))))
               '((8 1 #x20) (9 1 #x80) (10 1 #x10) (11 1 #x40)        ; right left up down
                 (12 2 #x10) (13 2 #x20) (14 2 #x40) (15 2 #x80)      ; triangle circle cross square
                 (16 2 #x04) (17 2 #x08) (18 2 #x01) (19 2 #x02)))))  ; L1 R1 L2 R2

;; the DualShock 3's controls (CellPadData digital1/digital2 bits 0-15; sticks 00h left/up, 80h centred)
(defhid-pad ps3-pad
  (select   :button :place (-10 -5)  :bit 0 :role :select)
  (l3       :button :place (-15 20)  :bit 1 :role :press)
  (r3       :button :place (15 20)   :bit 2 :role :press)
  (start    :button :place (10 -5)   :bit 3 :role :start)
  (up       :button :place (-30 -10) :bit 4)
  (right    :button :place (-20 0)   :bit 5)
  (down     :button :place (-30 10)  :bit 6)
  (left     :button :place (-40 0)   :bit 7)
  (l2       :button :place (-30 -40) :bit 8)
  (r2       :button :place (30 -40)  :bit 9)
  (l1       :button :place (-30 -30) :bit 10)
  (r1       :button :place (30 -30)  :bit 11)
  (triangle :button :place (30 -10)  :bit 12)
  (circle   :button :place (40 0)    :bit 13)
  (cross    :button :place (30 10)   :bit 14)
  (square   :button :place (20 0)    :bit 15)
  (rx       :axis   :axis :x :place (15 20)  :form :u8)
  (ry       :axis   :axis :y :place (15 20)  :form :u8)
  (lx       :axis   :axis :x :place (-15 20) :form :u8)
  (ly       :axis   :axis :y :place (-15 20) :form :u8))

(defun pad-connected (port)
  (declare (type (unsigned-byte 32) port))
  (logtest (host-hid-sample port) (ash 1 32)))

(defhle "sys_io" "cellPadInit" ((max-connect u32))
  (cond ((/= *pad-max-connect* 0) cell_pad_error_already_initialized)
        ((or (= max-connect 0) (> max-connect cell_max_pads)) cell_pad_error_invalid_parameter)
        (t (setq *pad-max-connect* (min max-connect cell_pad_max_port_num))
           (dotimes (i cell_pad_max_port_num)
             (setf (aref *pad-setting* i) 0 (aref *pad-report* i) 0 (aref *pad-time* i) 0))
           cell_ok)))

(defhle "sys_io" "cellPadEnd" ()
  (if (= *pad-max-connect* 0)
      cell_pad_error_uninitialized
      (progn (setq *pad-max-connect* 0) cell_ok)))

(defhle "sys_io" "cellPadClearBuf" ((port-no u32))
  (cond ((= *pad-max-connect* 0) cell_pad_error_uninitialized)
        ((>= port-no cell_max_pads) cell_pad_error_invalid_parameter)
        ((or (>= port-no *pad-max-connect*) (not (pad-connected port-no))) cell_pad_error_no_device)
        (t (setf (aref *pad-report* port-no) 0) cell_ok)))

;; [RPCS3] cellPad.cpp, cellPad.h: only a change or a clear makes a
;; report due, except that sensors also report every 10 ms.
(defun pad-read (port data s)
  (declare (type (unsigned-byte 32) port data) (type (unsigned-byte 64) s))
  (let* ((mode (aref *pad-setting* port))
         (press (logtest mode cell_pad_setting_press_on))
         (sensor (logtest mode cell_pad_setting_sensor_on))
         (len (cond (sensor 24) (press 20) (t 8)))
         (b (hid-pad-buttons ps3-pad s port))
         (rx (hid-pad-axis ps3-pad rx port s)) (ry (hid-pad-axis ps3-pad ry port s))
         (lx (hid-pad-axis ps3-pad lx port s)) (ly (hid-pad-axis ps3-pad ly port s))
         (report (logior b (ash rx 16) (ash ry 24) (ash lx 32) (ash ly 40)
                         (ash len 48) (if press (ash 1 56) 0)))
         (now (if sensor (clock-now) 0)))
    (declare (type (unsigned-byte 32) mode b rx ry lx ly len) (type (unsigned-byte 64) report now))
    (if (and (= report (aref *pad-report* port))
             (or (not sensor) (< now (+ (aref *pad-time* port) 10000))))
        (guest-set cell-pad-data len data 0)
        (progn
          (setf (aref *pad-report* port) report (aref *pad-time* port) now)
          (guest-set cell-pad-data len data len)
          (guest-set cell-pad-data button data 0 0)
          (guest-set cell-pad-data button data 1 (+ #x70 (ash len -1)))
          (guest-set cell-pad-data button data 2 (ldb (byte 8 0) b))
          (guest-set cell-pad-data button data 3 (ldb (byte 8 8) b))
          (guest-set cell-pad-data button data 4 rx)
          (guest-set cell-pad-data button data 5 ry)
          (guest-set cell-pad-data button data 6 lx)
          (guest-set cell-pad-data button data 7 ly)
          (if press
              (pad-put-pressure data (ldb (byte 8 0) b) (ldb (byte 8 8) b))
              (guest-fill (+ data 20) 24 0))
          (when sensor
            ;; The host has no motion sample yet.
            (dotimes (i 3) (guest-set cell-pad-data button data (+ 20 i) 512))
            (guest-set cell-pad-data button data 23 399))))
    cell_ok))

(defhle "sys_io" "cellPadGetData" ((port-no u32) (data u32))
  (cond ((= *pad-max-connect* 0) cell_pad_error_uninitialized)
        ((or (>= port-no cell_max_pads) (= data 0)) cell_pad_error_invalid_parameter)
        ((>= port-no *pad-max-connect*) cell_pad_error_no_device)
        (t (let ((s (host-hid-sample port-no)))
             (declare (type (unsigned-byte 64) s))
             (if (logbitp 32 s)
                 (pad-read port-no data s)
                 (progn (setf (aref *pad-report* port-no) 0) cell_pad_error_no_device))))))

(defhle "sys_io" "cellPadGetInfo2" ((info u32))
  (cond ((= *pad-max-connect* 0) cell_pad_error_uninitialized)
        ((= info 0) cell_pad_error_invalid_parameter)
        (t
         (let ((now 0))
           (declare (type (unsigned-byte 32) now))
           (guest-fill info (guest-sizeof cell-pad-info2) 0)
           (guest-set cell-pad-info2 max-connect info *pad-max-connect*)
           (dotimes (p cell_pad_max_port_num)
             (when (and (< p *pad-max-connect*) (pad-connected p))
               (setq now (+ now 1))
               (guest-set cell-pad-info2 port-status info p cell_pad_status_connected)
               (guest-set cell-pad-info2 device-capability info p pad-capability)
               (guest-set cell-pad-info2 device-type info p cell_pad_dev_type_standard))
             (when (< p *pad-max-connect*)
               (guest-set cell-pad-info2 port-setting info p (aref *pad-setting* p))))
           (guest-set cell-pad-info2 now-connect info now)
           cell_ok))))

(defhle "sys_io" "cellPadSetPortSetting" ((port-no u32) (setting u32))
  (cond ((= *pad-max-connect* 0) cell_pad_error_uninitialized)
        ((>= port-no cell_pad_max_port_num) cell_pad_error_invalid_parameter)
        (t (setf (aref *pad-setting* port-no) setting) cell_ok)))

;; the actuators (rumble): accepted, not passed on to the host
(defhle "sys_io" "cellPadSetActDirect" ((port-no u32) (param u32))
  (cond ((= *pad-max-connect* 0) cell_pad_error_uninitialized)
        ((or (>= port-no cell_max_pads) (= param 0)) cell_pad_error_invalid_parameter)
        ((or (>= port-no *pad-max-connect*) (not (pad-connected port-no))) cell_pad_error_no_device)
        (t cell_ok)))

;; Press and sensor modes: a port past the 7 is CELL_OK and changes nothing; a mode other than 0 or 1
;; is refused. The Info calls answer whether a connected pad has the mode (1 or 0), CELL_PAD_ERROR_NO_DEVICE
;; for a port past the max connect or with no pad.
(defmacro pad-set-mode (port-no mode bit)
  `(cond ((= *pad-max-connect* 0) cell_pad_error_uninitialized)
         ((or (>= ,port-no cell_max_pads) (> ,mode 1)) cell_pad_error_invalid_parameter)
         ((>= ,port-no cell_pad_max_port_num) cell_ok)
         (t (setf (aref *pad-setting* ,port-no)
                  (if (= ,mode 1) (logior (aref *pad-setting* ,port-no) ,bit)
                      (logand (aref *pad-setting* ,port-no) (lognot ,bit))))
            cell_ok)))

(defmacro pad-info-mode (port-no capability)
  `(cond ((= *pad-max-connect* 0) cell_pad_error_uninitialized)
         ((>= ,port-no cell_max_pads) cell_pad_error_invalid_parameter)
         ((or (>= ,port-no *pad-max-connect*) (not (pad-connected ,port-no))) cell_pad_error_no_device)
         (t (if (logtest pad-capability ,capability) 1 0))))

(defhle "sys_io" "cellPadSetPressMode" ((port-no u32) (mode u32))
  (pad-set-mode port-no mode cell_pad_setting_press_on))

(defhle "sys_io" "cellPadSetSensorMode" ((port-no u32) (mode u32))
  (pad-set-mode port-no mode cell_pad_setting_sensor_on))

(defhle "sys_io" "cellPadInfoPressMode" ((port-no u32))
  (pad-info-mode port-no cell_pad_capability_press_mode))

(defhle "sys_io" "cellPadInfoSensorMode" ((port-no u32))
  (pad-info-mode port-no cell_pad_capability_sensor_mode))

(defhle-todo "sys_io"
  "cellPadGetInfo" "cellPadGetCapabilityInfo" "cellPadGetDataExtra" "cellPadGetRawData")
