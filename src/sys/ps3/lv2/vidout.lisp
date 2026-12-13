;;;; vidout.lisp - cellVideoOut (exported by the cellSysutil library).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; One primary output, an HDMI device, enabled; no secondary. The system's
;;;; setting (the binary's --video-out auto, or --video-resolution,
;;;; --video-scan, --video-aspect, --video-refresh): a television that takes
;;;; the system's resolution and every one under it, 1080 progressive 16:9 at
;;;; 59.94 Hz for auto. GetState says the system's mode (narrowed at boot to the
;;;; highest mode both the television and the game's PARAM.SFO RESOLUTION mask
;;;; allow) until the game configures one, then the game's; GetResolutionAvailability
;;;; says 1 for the system's resolution and those under it (the horizontal-scaled
;;;; 1080 modes count as 1080), in the system's aspect or AUTO, as a console
;;;; on such a television ([RPCS3] cellVideoOut.cpp keeps one resolution,
;;;; available alone). The mode's refresh rate (VIDEO-REFRESH-RATE) is the
;;;; one the vertical blank keeps (plat.lisp): 50 Hz at 576 and on a 50 Hz
;;;; system (but at 480), 59.94 Hz else.

(in-package :sys.ps3.lv2)

(defconstant cell_video_out_error_not_implemented #x8002B220)
(defconstant cell_video_out_error_illegal_configuration #x8002B221)
(defconstant cell_video_out_error_illegal_parameter #x8002B222)
(defconstant cell_video_out_error_parameter_out_of_range #x8002B223)
(defconstant cell_video_out_error_device_not_found #x8002B224)
(defconstant cell_video_out_error_unsupported_video_out #x8002B225)
(defconstant cell_video_out_error_unsupported_display_mode #x8002B226)

(defconstant cell_video_out_primary 0)
(defconstant cell_video_out_secondary 1)
(defconstant cell_video_out_resolution_1080 1)
(defconstant cell_video_out_resolution_720 2)
(defconstant cell_video_out_resolution_480 4)
(defconstant cell_video_out_resolution_576 5)
(defconstant cell_video_out_output_state_enabled 0)
(defconstant cell_video_out_output_state_disabled 1)
(defconstant cell_video_out_aspect_4_3 1)
(defconstant cell_video_out_aspect_16_9 2)
(defconstant cell_video_out_scan_mode_interlace 0)
(defconstant cell_video_out_scan_mode_progressive 1)
(defconstant cell_video_out_refresh_rate_59_94hz 1)
(defconstant cell_video_out_refresh_rate_50hz 2)   ; [RPCS3] Modules/cellVideoOut.h

(define-guest-struct cell-video-out-state
  (state u8) (color-space u8) (reserved u8 6)
  (resolution-id u8) (scan-mode u8) (conversion u8) (aspect u8) (reserved2 u8 2)
  (refresh-rates u16))

(define-guest-struct cell-video-out-resolution
  (width u16) (height u16))

(define-guest-struct cell-video-out-configuration
  (resolution-id u8) (format u8) (aspect u8) (reserved u8 9) (pitch u32))

(declaim (type (unsigned-byte 8) *video-resolution-id* *video-aspect* *video-system-id* *video-system-scan*
               *video-system-aspect* *video-system-refresh*)
         (type (unsigned-byte 32) *video-pitch*))
(defparameter *video-resolution-id* 1)  ; the output's resolution: the system's until the game configures one
(defparameter *video-aspect* 2)         ; 16:9
(defparameter *video-pitch* 0)          ; set by cellVideoOutConfigure
;; the system's setting (VIDEO-SYSTEM-SET): its resolution id, scan mode, aspect, refresh rate code
(defparameter *video-system-id* 1)
(defparameter *video-system-scan* 1)
(defparameter *video-system-aspect* 2)
(defparameter *video-system-refresh* 1)

(defun video-system-set (id scan aspect refresh)
  "the system's video setting: resolution ID, SCAN mode, ASPECT, REFRESH rate code; the output's mode at boot"
  (declare (type (unsigned-byte 8) id scan aspect refresh))
  (setq *video-system-id* id *video-system-scan* scan *video-system-aspect* aspect *video-system-refresh* refresh
        *video-resolution-id* id *video-aspect* aspect)
  nil)

(defun video-reset ()
  "reset the active output mode to the system's setting (before PARAM.SFO or cellVideoOutConfigure)"
  (setq *video-resolution-id* *video-system-id*
        *video-aspect* *video-system-aspect*
        *video-pitch* 0)
  nil)

(defun video-resolution-width (id)
  (declare (type (unsigned-byte 32) id))
  (case id (1 1920) (2 1280) (4 720) (5 720) (10 1600) (11 1440) (12 1280) (13 960) (t 0)))

(defun video-mode-refresh (id)
  "the refresh rate code of resolution ID on this system: 50 Hz for 576, 59.94 Hz for 480, else the system's"
  (declare (type (unsigned-byte 32) id))
  (cond ((= id cell_video_out_resolution_576) cell_video_out_refresh_rate_50hz)
        ((= id cell_video_out_resolution_480) cell_video_out_refresh_rate_59_94hz)
        (t *video-system-refresh*)))

(defun video-refresh-rate ()
  "the refresh rate of the primary output's mode, a CELL_VIDEO_OUT_REFRESH_RATE_ code, as the device's modes say
   (cellVideoOutGetDeviceInfo)"
  (video-mode-refresh *video-resolution-id*))

(defun video-resolution-height (id)
  (declare (type (unsigned-byte 32) id))
  (case id ((1 10 11 12 13) 1080) (2 720) (4 480) (5 576) (t 0)))

(defhle "cellSysutil" "cellVideoOutGetState" ((video-out u32) (device-index u32) (state u32))
  (cond ((= state 0) cell_video_out_error_illegal_parameter)
        ((> video-out 1) cell_video_out_error_unsupported_video_out)
        ((/= device-index 0) cell_video_out_error_device_not_found)
        ((= video-out cell_video_out_secondary)
         (guest-fill state (guest-sizeof cell-video-out-state) 0)
         (guest-set cell-video-out-state state state cell_video_out_output_state_disabled)
         cell_ok)
        (t
         (guest-fill state (guest-sizeof cell-video-out-state) 0)
         (guest-set cell-video-out-state state state cell_video_out_output_state_enabled)
         (guest-set cell-video-out-state resolution-id state *video-resolution-id*)
         ;; the system's scan, but 720's, which is progressive only
         (guest-set cell-video-out-state scan-mode state
                    (if (= *video-resolution-id* cell_video_out_resolution_720)
                        cell_video_out_scan_mode_progressive
                        *video-system-scan*))
         (guest-set cell-video-out-state aspect state *video-aspect*)
         (guest-set cell-video-out-state refresh-rates state (video-refresh-rate))
         cell_ok)))

(defhle "cellSysutil" "cellVideoOutGetResolution" ((resolution-id u32) (resolution u32))
  (cond ((= resolution 0) cell_video_out_error_illegal_parameter)
        ((= (video-resolution-width resolution-id) 0) cell_video_out_error_illegal_parameter)
        (t (guest-set cell-video-out-resolution width resolution (video-resolution-width resolution-id))
           (guest-set cell-video-out-resolution height resolution (video-resolution-height resolution-id))
           cell_ok)))

(defhle "cellSysutil" "cellVideoOutConfigure"
    ((video-out u32) (config u32) (option u32) (wait-for-event u32))
  (cond ((= config 0) cell_video_out_error_illegal_parameter)
        ((/= video-out cell_video_out_primary) cell_video_out_error_unsupported_video_out)
        (t
         ;; TODO: tell the presenter (RSX) about the new mode
         (let ((rate (video-refresh-rate)))
           (setq *video-resolution-id* (guest-ref cell-video-out-configuration resolution-id config))
           (unless (= rate (video-refresh-rate)) (plat-vblank-rate-change rate)))
         (unless (= (guest-ref cell-video-out-configuration aspect config) 0)
           (setq *video-aspect* (guest-ref cell-video-out-configuration aspect config)))
         (setq *video-pitch* (guest-ref cell-video-out-configuration pitch config))
         cell_ok)))

(defun video-available-p (id aspect)
  "is resolution ID in ASPECT (0 AUTO) a mode the system's television takes: its height at most the system's, its
   aspect the system's or AUTO (480 and 576 4:3 too, as the device's modes have them)"
  (declare (type (unsigned-byte 32) id aspect))
  (let ((h (video-resolution-height id)))
    (and (/= (video-resolution-width id) 0) (<= h (video-resolution-height *video-system-id*))
         (or (= aspect 0) (= aspect *video-system-aspect*)
             (and (= aspect cell_video_out_aspect_4_3) (<= h 576))))))

;; PARAM.SFO RESOLUTION bitmask (SYS_GAME_RESOLUTION_*)
(defconstant sfo-res-480 #x01)
(defconstant sfo-res-576 #x02)
(defconstant sfo-res-720 #x04)
(defconstant sfo-res-1080 #x08)
(defconstant sfo-res-480-wide #x10)
(defconstant sfo-res-576-wide #x20)

(defun video-sd-aspect (mask wide-bit std-bit)
  "the aspect of an SD mode in PARAM.SFO mask MASK (WIDE-BIT for 16:9, STD-BIT for 4:3), preferring the
   system's aspect -> aspect code, or 0 when MASK has neither"
  (declare (type (unsigned-byte 32) mask wide-bit std-bit))
  (let ((wide (/= (logand mask wide-bit) 0))
        (std (/= (logand mask std-bit) 0)))
    (cond ((and (= *video-system-aspect* cell_video_out_aspect_16_9) wide) cell_video_out_aspect_16_9)
          (std cell_video_out_aspect_4_3)
          (wide cell_video_out_aspect_16_9)
          (t 0))))

(defun video-set-initial-mode (id aspect)
  "set the active output mode to ID and ASPECT, updating the vertical blank rate when it changes"
  (declare (type (unsigned-byte 32) id aspect))
  (let ((rate (video-refresh-rate)))
    (setq *video-resolution-id* (wrap 8 id) *video-aspect* (wrap 8 aspect))
    (unless (= rate (video-refresh-rate)) (plat-vblank-rate-change rate)))
  nil)

(defun video-select-sfo-resolution (mask)
  "narrow the active output mode to the highest mode supported by both the system's television and the
   game's PARAM.SFO RESOLUTION bitmask MASK (as the console switches output before launching a title);
   leaves the mode unchanged when MASK has no standard resolution bit or none is available on the system"
  (declare (type (unsigned-byte 32) mask))
  (let ((m (logand mask #x3F)))
    (when (/= m 0)
      (let* ((a480 (video-sd-aspect m sfo-res-480-wide sfo-res-480))
             (a576 (video-sd-aspect m sfo-res-576-wide sfo-res-576))
             (ok1080 (and (/= (logand m sfo-res-1080) 0)
                          (video-available-p cell_video_out_resolution_1080 *video-system-aspect*)))
             (ok720 (and (/= (logand m sfo-res-720) 0)
                         (video-available-p cell_video_out_resolution_720 *video-system-aspect*)))
             (ok576 (and (/= a576 0) (video-available-p cell_video_out_resolution_576 a576)))
             (ok480 (and (/= a480 0) (video-available-p cell_video_out_resolution_480 a480)))
             (pal (= *video-system-refresh* cell_video_out_refresh_rate_50hz)))
        (cond (ok1080 (video-set-initial-mode cell_video_out_resolution_1080 *video-system-aspect*))
              (ok720 (video-set-initial-mode cell_video_out_resolution_720 *video-system-aspect*))
              ((and pal ok576) (video-set-initial-mode cell_video_out_resolution_576 a576))
              (ok480 (video-set-initial-mode cell_video_out_resolution_480 a480))
              (ok576 (video-set-initial-mode cell_video_out_resolution_576 a576))))))
  nil)

(defhle "cellSysutil" "cellVideoOutGetResolutionAvailability"
    ((video-out u32) (resolution-id u32) (aspect u32) (option u32))
  (if (and (= video-out cell_video_out_primary) (video-available-p resolution-id aspect)) 1 0))

(defhle "cellSysutil" "cellVideoOutGetConfiguration" ((video-out u32) (config u32) (option u32))
  (cond ((= config 0) cell_video_out_error_illegal_parameter)
        ((> video-out 1) cell_video_out_error_unsupported_video_out)
        (t
         (guest-fill config (guest-sizeof cell-video-out-configuration) 0)
         (when (= video-out cell_video_out_primary)
           ;; format 0: X8R8G8B8
           (guest-set cell-video-out-configuration resolution-id config *video-resolution-id*)
           (guest-set cell-video-out-configuration aspect config *video-aspect*)
           (guest-set cell-video-out-configuration pitch config
                      (if (= *video-pitch* 0) (* 4 (video-resolution-width *video-resolution-id*)) *video-pitch*)))
         cell_ok)))

(defhle "cellSysutil" "cellVideoOutGetNumberOfDevice" ((video-out u32))
  (case video-out
    (0 1)                                ; the primary output: one device
    (1 0)
    (t cell_video_out_error_unsupported_video_out)))

;;; the device: what the display (an HDMI television) reports
(defconstant cell_video_out_port_hdmi 1)
(defconstant cell_video_out_color_space_rgb 1)
(defconstant cell_video_out_device_state_available 1)
(defconstant cell_video_out_rgb_output_range_full 1)

(define-guest-struct cell-video-out-display-mode
  (resolution-id u8) (scan-mode u8) (conversion u8) (aspect u8) (reserved u8 2) (refresh-rates u16))

(define-guest-struct cell-video-out-device-info
  (port-type u8) (color-space-info u8) (latency u16) (available-mode-count u8) (state u8)
  (rgb-output-range u8) (reserved u8 5)
  ;; CellVideoOutColorInfo: the primaries and white point in 1/1024, gamma a float
  (red-x u16) (red-y u16) (green-x u16) (green-y u16) (blue-x u16) (blue-y u16)
  (white-x u16) (white-y u16) (gamma u32)
  (available-modes u8 256))              ; 32 CellVideoOutDisplayMode of 8 bytes

(defun video-put-mode (info k id aspect rates)
  "display mode K of the device info at INFO -> K + 1, or K when the system's television does not take it"
  (declare (type (unsigned-byte 32) info k id aspect rates))
  (unless (video-available-p id aspect)
    (return-from video-put-mode k))
  (let ((m (+ info (guest-offset cell-video-out-device-info available-modes) (* 8 k))))
    (guest-set cell-video-out-display-mode resolution-id m id)
    (guest-set cell-video-out-display-mode scan-mode m
               (if (= id cell_video_out_resolution_720) cell_video_out_scan_mode_progressive *video-system-scan*))
    (guest-set cell-video-out-display-mode aspect m aspect)
    (guest-set cell-video-out-display-mode refresh-rates m rates))
  (+ k 1))

(defhle "cellSysutil" "cellVideoOutGetDeviceInfo" ((video-out u32) (device-index u32) (info u32))
  (cond ((= info 0) cell_video_out_error_illegal_parameter)
        ((> video-out 1) cell_video_out_error_unsupported_video_out)
        ((or (/= video-out cell_video_out_primary) (/= device-index 0)) cell_video_out_error_device_not_found)
        (t
         (guest-fill info (guest-sizeof cell-video-out-device-info) 0)
         (guest-set cell-video-out-device-info port-type info cell_video_out_port_hdmi)
         (guest-set cell-video-out-device-info color-space-info info cell_video_out_color_space_rgb)
         (guest-set cell-video-out-device-info state info cell_video_out_device_state_available)
         (guest-set cell-video-out-device-info rgb-output-range info cell_video_out_rgb_output_range_full)
         ;; Rec. 709 primaries and D65, gamma 2.2
         (guest-set cell-video-out-device-info red-x info 655)
         (guest-set cell-video-out-device-info red-y info 338)
         (guest-set cell-video-out-device-info green-x info 307)
         (guest-set cell-video-out-device-info green-y info 614)
         (guest-set cell-video-out-device-info blue-x info 154)
         (guest-set cell-video-out-device-info blue-y info 61)
         (guest-set cell-video-out-device-info white-x info 320)
         (guest-set cell-video-out-device-info white-y info 337)
         (guest-set cell-video-out-device-info gamma info #x400CCCCD)     ; 2.2f
         (let ((k 0))
           (declare (type (unsigned-byte 32) k))
           (setq k (video-put-mode info k cell_video_out_resolution_1080 *video-system-aspect*
                                   (video-mode-refresh cell_video_out_resolution_1080)))
           (setq k (video-put-mode info k cell_video_out_resolution_720 *video-system-aspect*
                                   (video-mode-refresh cell_video_out_resolution_720)))
           (setq k (video-put-mode info k cell_video_out_resolution_480 cell_video_out_aspect_4_3
                                   cell_video_out_refresh_rate_59_94hz))
           (setq k (video-put-mode info k cell_video_out_resolution_576 cell_video_out_aspect_4_3
                                   cell_video_out_refresh_rate_50hz))
           (guest-set cell-video-out-device-info available-mode-count info k))
         cell_ok)))

(defhle-todo "cellSysutil" "cellVideoOutRegisterCallback" "cellVideoOutUnregisterCallback")
