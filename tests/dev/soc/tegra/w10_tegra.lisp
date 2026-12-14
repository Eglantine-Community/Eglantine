;;;; w10_tegra.lisp - Wave 10 Tegra LLE register sequence tests (XUSB mailbox, DSI DCS state, DC NC_DISPLAY, GM20B INTR_EN/PTIMER).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.soc.tegra)

(defparameter *w10-tegra-fails* 0)

(defun w10-check (label got want)
  (let ((ok (equal got want)))
    (format t "~:[FAIL~;ok~] ~A~:[ (got ~S, want ~S)~;~2*~]~%" ok label ok got want)
    (unless ok (incf *w10-tegra-fails*))))

(defconstant +all+ #xFFFFFFFF)

;;; ---- 1. XUSB: ARU Falcon mailbox HLE ----
(let ((x (make-tegra-xusb)))
  (txusb-reset x)
  ;; Start XUSB Falcon firmware first
  (txusb-write x 2 #x41C (ash #x100 -9) +all+)
  (txusb-write x 2 (+ #x800 (logand #x100 #x1FF)) 2 +all+)
  ;; Send CMD_MSG_ENABLED (1) with payload 0x123456
  (txusb-write x 2 #xF0 2 +all+)
  (txusb-write x 2 #xE8 #x01123456 +all+)
  (txusb-write x 2 #xE4 #xC0000000 +all+)
  (w10-check "xusb mailbox CMD_MSG_ENABLED ACK + payload + DEST_SMI + OWNER_FW"
             (list (txusb-read x 2 #xEC) (logand (txusb-read x 2 #xE4) #x60000000) (txusb-read x 2 #xF0))
             '(#x80123456 #x20000000 1))
  ;; Host clears DEST_SMI
  (txusb-write x 2 #xE4 #x20000000 +all+)
  (w10-check "xusb mailbox DEST_SMI cleared" (logand (txusb-read x 2 #xE4) #x20000000) 0)
  ;; Unknown command -> CMD_NACK (0x81)
  (txusb-write x 2 #xE8 #x55000001 +all+)
  (txusb-write x 2 #xE4 #xC0000000 +all+)
  (w10-check "xusb mailbox unknown cmd returns CMD_NACK" (txusb-read x 2 #xEC) #x81000000))

;;; ---- 2. DSI: MIPI DCS panel state tracking ----
(defun w10-dsi-read-dcs (s cmd)
  (tdsi-write s (* 4 #x0A) (logior #x37 (ash 1 8)) +all+)
  (tdsi-write s (* 4 #x0A) (logior #x06 (ash cmd 8)) +all+)
  (tdsi-write s (* 4 #x13) 2 +all+)
  (tdsi-write s (* 4 #x0F) 8 +all+)
  (tdsi-read s (* 4 #x09)) ; ack
  (tdsi-read s (* 4 #x09)) ; long read hdr
  (logand (tdsi-read s (* 4 #x09)) #xFF))

(let ((s (make-tegra-dsi)))
  (tdsi-reset s)
  (w10-check "dsi initial power mode (sleep on, disp off)" (w10-dsi-read-dcs s #x0A) #x80)
  (w10-check "dsi initial pixel format 0x77" (w10-dsi-read-dcs s #x0C) #x77)
  ;; EXIT_SLEEP_MODE (11h), SET_DISPLAY_ON (29h), SET_TEAR_ON (35h), SET_PIXEL_FORMAT (3Ah, 0x55)
  (tdsi-write s (* 4 #x0A) (logior #x05 (ash #x11 8)) +all+)
  (tdsi-write s (* 4 #x0A) (logior #x05 (ash #x29 8)) +all+)
  (tdsi-write s (* 4 #x0A) (logior #x15 (ash #x35 8) (ash 0 16)) +all+)
  (tdsi-write s (* 4 #x0A) (logior #x15 (ash #x3A 8) (ash #x55 16)) +all+)
  (tdsi-write s (* 4 #x13) 2 +all+)
  (w10-check "dsi DCS state after wake + on + tear + pixfmt"
             (list (w10-dsi-read-dcs s #x0A) (w10-dsi-read-dcs s #x0C) (w10-dsi-read-dcs s #x0D))
             '(#x9C #x55 1))
  ;; ENTER_SLEEP_MODE (10h) + SET_DISPLAY_OFF (28h)
  (tdsi-write s (* 4 #x0A) (logior #x05 (ash #x28 8)) +all+)
  (tdsi-write s (* 4 #x0A) (logior #x05 (ash #x10 8)) +all+)
  (tdsi-write s (* 4 #x13) 2 +all+)
  (w10-check "dsi DCS power mode after sleep + off" (w10-dsi-read-dcs s #x0A) #x80))

;;; ---- 3. DC: NC_DISPLAY one-shot frame + reset ----
(let ((d (make-tegra-dc)))
  (tdc-reset d)
  (tdc-write d (* 4 #x42) #x10 +all+)           ; Window A
  (tdc-write d (* 4 #x700) (ash 1 30) +all+)     ; WIN_ENABLE
  (tdc-write d (* 4 #x703) #x0C +all+)           ; B8G8R8A8
  (tdc-write d (* 4 #x705) (logior (ash 720 16) 1280) +all+)
  (tdc-write d (* 4 #x70A) (* 1280 4) +all+)
  (tdc-write d (* 4 #x41) 2 +all+)               ; WIN_A_ACT_REQ
  (tdc-write d (* 4 #x32) (ash 2 5) +all+)       ; NC_DISPLAY (2)
  (w10-check "dc NC_DISPLAY enables scanout before frame"
             (list (fb-enabled d) (ldb (byte 2 5) (tdc-read d (* 4 #x32))))
             '(1 2))
  (tdc-frame d)
  (w10-check "dc NC_DISPLAY stops after one frame"
             (list (fb-frames d) (fb-enabled d) (ldb (byte 2 5) (tdc-read d (* 4 #x32)))
                   (logand (tdc-read d (* 4 #x37)) 6))
             '(1 0 0 6))
  (tdc-reset d)
  (w10-check "dc reset clears frames and INT_STATUS"
             (list (fb-frames d) (tdc-read d (* 4 #x37)))
             '(0 0)))

;;; ---- 4. GM20B: NV_PMC_INTR_EN_SET/CLEAR_0 & NV_PTIMER ----
(tgm20b-write #x148 #xFFFFFFFF +all+)
(tgm20b-write #x144 #x00001001 +all+)
(w10-check "gm20b INTR_EN_SET_0 sets bits in INTR_EN_0" (tgm20b-read #x140) #x00001001)
(tgm20b-write #x148 #x00000001 +all+)
(w10-check "gm20b INTR_EN_CLEAR_0 clears bit 0 only" (tgm20b-read #x144) #x00001000)
(let ((t0 (tgm20b-read #x9400))
      (t1 (tgm20b-read #x9400)))
  (w10-check "gm20b PTIMER TIME_0 advances monotonically" (< t0 t1) t))

(when (/= *w10-tegra-fails* 0)
  (error "w10_tegra failed: ~D checks failed" *w10-tegra-fails*))
