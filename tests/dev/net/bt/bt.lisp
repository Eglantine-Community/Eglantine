;;;; bt.lisp - tests of the H4 Bluetooth controller (src/dev/net/bt) behind Tegra's UART (src/dev/soc/tegra/uart.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; No CPU: the UART programmed as Horizon's Bus sysmodule programs UART-D
;;;; (8N1, RTS/CTS flow control, the FIFOs on, RX trigger 4), the BCM4356A3
;;;; on its line. A command is written to THR as H4 bytes; the answer read
;;;; from RBR while LSR says data, the controller and the line moved between
;;;; the reads as the board moves them. Expected bytes worked out by hand from
;;;; the documents: the packet indicators of [BTCORE54] Vol 4 Part A 2, the
;;;; Command Complete (0Eh) and Command Status (0Fh) events of Vol 4 Part E
;;;; 7.7.14 and 7.7.15, each command's return parameters of 7.3 and 7.4, the
;;;; Supported_Commands bits of 6.27; the chip's values from [SWITCHBREW]
;;;; (LMP 8, company 15, subversion 2409h, the features page 0).

(in-package :dev.soc.tegra)

(defun check (label got want)
  (if (equal got want)
      (format t "ok ~A~%" label)
      (error "FAIL ~A: got ~S, want ~S" label got want)))

(defparameter *u* nil)
(defparameter *bt* nil)

(defun uw (off v) (tuart-write *u* off v #xFFFFFFFF))
(defun ur (off) (tuart-read *u* off))

(defun move ()
  (dev.net.bt:bt-service *bt* (tuart-link *u*))
  (tuart-pump *u*))

(defun setup ()
  (setq *u* (make-tegra-uart) *bt* (dev.net.bt:make-bt-hci))
  (tuart-reset *u*)
  (dev.net.bt:bt-attach *bt* dev.net.bt:+bcm4356a3+)
  (dev.net.bt:bt-hold *bt* (tuart-link *u*) 0)
  (uw #x0C #x80) (uw #x00 1) (uw #x04 0) (uw #x0C 3) (uw #x10 #x60) (uw #x08 #x4F) (uw #x04 #x31)
  (move))

(defun hci (&rest bytes)
  "BYTES sent through THR -> the bytes that come back, read from RBR while LSR's RDR says data"
  (dolist (b bytes) (uw 0 b))
  (move)
  (let ((r '()))
    (loop while (logbitp 0 (ur #x14)) do
      (push (ur 0) r)
      (move))
    (nreverse r)))

(defun test-init ()
  (setup)
  (check "HCI_Reset: Command Complete, 1 packet, 0C03h, Status 0" (hci 1 3 #x0C 0) '(4 #x0E 4 1 3 #x0C 0))
  (check "Read_Local_Version_Information: HCI 8, revision 0 (no patch), LMP 8, company 15, subversion 2409h"
         (hci 1 1 #x10 0) '(4 #x0E #x0C 1 1 #x10 0 8 0 0 8 #x0F 0 9 #x24))
  (check "Read_BD_ADDR: 98:B6:E9:00:00:01, the least significant byte first"
         (hci 1 9 #x10 0) '(4 #x0E #x0A 1 9 #x10 0 1 0 0 #xE9 #xB6 #x98))
  (check "Write BD_ADDR (FC01h)" (hci 1 1 #xFC 6 #x66 #x55 #x44 #x33 #x22 #x11) '(4 #x0E 4 1 1 #xFC 0))
  (check "Read_BD_ADDR: the address written" (hci 1 9 #x10 0) '(4 #x0E #x0A 1 9 #x10 0 #x66 #x55 #x44 #x33 #x22 #x11))
  (check "Read_Buffer_Size: ACL 1021 (3FDh), SCO 64, 8 ACL, 1 SCO"
         (hci 1 5 #x10 0) '(4 #x0E #x0B 1 5 #x10 0 #xFD 3 #x40 8 0 1 0))
  (check "Read_Local_Supported_Features: page 0 of the Switch's"
         (hci 1 3 #x10 0) '(4 #x0E #x0C 1 3 #x10 0 #xBF #xFE #xCF #xFE #xDB #xFF #x7B #x87))
  (check "Write_Simple_Pairing_Mode 1, Write_LE_Host_Support 1 0"
         (list (hci 1 #x56 #x0C 1 1) (hci 1 #x6D #x0C 2 1 0)) '((4 #x0E 4 1 #x56 #x0C 0) (4 #x0E 4 1 #x6D #x0C 0)))
  (check "Read_Local_Extended_Features page 1: the host's features as written (SSP, LE)"
         (hci 1 4 #x10 1 1) '(4 #x0E #x0E 1 4 #x10 0 1 2 3 0 0 0 0 0 0 0))
  (check "page 3, beyond Max_Page_Number 2: Invalid HCI Command Parameters (12h)"
         (subseq (hci 1 4 #x10 1 3) 6 9) '(#x12 3 2))
  (let ((r (hci 1 2 #x10 0)))
    (check "Read_Local_Supported_Commands: 64 octets after the status" (list (length r) (subseq r 0 7))
           '(71 (4 #x0E #x44 1 2 #x10 0)))
    ;; octet 0: Inquiry (0), Inquiry_Cancel (1); octet 5: the default link policy (3, 4), Set_Event_Mask (6),
    ;; Reset (7); octet 14: the version (3), the features (5), the extended features (6), the buffer size (7);
    ;; octet 15: Read_BD_ADDR (1)
    (check "Supported_Commands: octets 0, 5, 14, 15" (mapcar (lambda (o) (nth (+ 7 o) r)) '(0 5 14 15))
           '(#x03 #xD8 #xE8 #x02)))
  (check "Set_Event_Mask: Command Complete" (hci 1 1 #x0C 8 #xFF #xFF #xFB #xFF #x07 #xF8 #xBF #x3D)
         '(4 #x0E 4 1 1 #x0C 0))
  (check "Write_Scan_Enable 3, Read_Scan_Enable" (list (hci 1 #x1A #x0C 1 3) (hci 1 #x19 #x0C 0))
         '((4 #x0E 4 1 #x1A #x0C 0) (4 #x0E 5 1 #x19 #x0C 0 3)))
  (check "Read_Page_Timeout: the default 2000h" (hci 1 #x17 #x0C 0) '(4 #x0E 6 1 #x17 #x0C 0 0 #x20)))

(defun test-name ()
  (setup)
  (check "Write_Local_Name \"NX\", padded with zeros to 248 bytes"
         (apply #'hci 1 #x13 #x0C 248 #x4E #x58 (make-list 246 :initial-element 0)) '(4 #x0E 4 1 #x13 #x0C 0))
  (let ((r (hci 1 #x14 #x0C 0)))
    (check "Read_Local_Name: 252 bytes of parameters (more than the FIFO: RTS paces them)"
           (list (length r) (subseq r 0 10) (car (last r))) '(255 (4 #x0E #xFC 1 #x14 #x0C 0 #x4E #x58 0) 0))))

(defun test-patch-and-vendor ()
  (setup)
  (check "Download Minidriver (FC2Eh)" (hci 1 #x2E #xFC 0) '(4 #x0E 4 1 #x2E #xFC 0))
  (check "Write RAM (FC4Ch): an address and 8 bytes" (hci 1 #x4C #xFC 12 0 0 #x21 0 1 2 3 4 5 6 7 8)
         '(4 #x0E 4 1 #x4C #xFC 0))
  (check "Launch RAM (FC4Eh)" (hci 1 #x4E #xFC 4 #xFF #xFF #xFF #xFF) '(4 #x0E 4 1 #x4E #xFC 0))
  (check "the patch's 8 bytes counted, launched" (list (dev.net.bt:bt-patch-bytes *bt*) (dev.net.bt:bt-patched *bt*)) '(8 1))
  (check "Read_Local_Version_Information: the patch's build, 92 (005Ch)" (subseq (hci 1 1 #x10 0) 8 10) '(#x5C 0))
  (check "Update UART Baud Rate (FC18h) to 3 000 000" (list (hci 1 #x18 #xFC 6 0 0 #xC0 #xC6 #x2D 0) (dev.net.bt:bt-baud *bt*))
         '((4 #x0E 4 1 #x18 #xFC 0) 3000000))
  (check "FD98h as Horizon 23.0.0's bt sends it: Command Complete, Status 0" (hci 1 #x98 #xFD 7 1 #xFD #xFF 0 0 0 2)
         '(4 #x0E 4 1 #x98 #xFD 0))
  (check "Write_Simple_Pairing_Debug_Mode 0 (1804h): Status 0" (hci 1 4 #x18 1 0) '(4 #x0E 4 1 4 #x18 0))
  (check "an undescribed vendor command (FCC2h): Unknown HCI Command (01h)" (hci 1 #xC2 #xFC 0) '(4 #x0E 4 1 #xC2 #xFC 1))
  (check "an undescribed command (Create_Connection, 0405h): Unknown HCI Command"
         (hci 1 5 4 13 1 2 3 4 5 6 #x18 #xCC 1 0 0 0 1) '(4 #x0E 4 1 5 4 1)))

(defun test-inquiry ()
  (setup)
  (check "HCI_Inquiry (GIAC, 1.28 s, no limit): Command Status 0" (hci 1 1 4 5 #x33 #x8B #x9E 1 0)
         '(4 #x0F 4 0 1 1 4))
  (dev.net.bt:bt-tick *bt* (tuart-link *u*) 1279999)
  (check "before 1.28 s: nothing" (hci) '())
  (dev.net.bt:bt-tick *bt* (tuart-link *u*) 1)
  (check "at 1.28 s: Inquiry_Complete, Status 0, no device found" (hci) '(4 1 1 0))
  (hci 1 1 4 5 #x33 #x8B #x9E 1 0)
  (check "Inquiry_Cancel ends it: Command Complete, then no Inquiry_Complete"
         (progn (prog1 (hci 1 2 4 0) (dev.net.bt:bt-tick *bt* (tuart-link *u*) 2000000))) '(4 #x0E 4 1 2 4 0))
  (check "nothing after" (hci) '()))

(defun test-sync-and-reset-line ()
  (setup)
  (check "a packet indicator of 09h: Hardware_Error (10h), code 0" (hci 9) '(4 #x10 1 0))
  (check "the stream ignored until an HCI_Reset" (hci 1 1 #x10 0) '())
  (check "HCI_Reset puts it in step" (hci 1 3 #x0C 0) '(4 #x0E 4 1 3 #x0C 0))
  (check "ACL data dropped (no connection), nothing answered" (hci 2 1 0 2 0 #xAA #xBB) '())
  (dev.net.bt:bt-hold *bt* (tuart-link *u*) 1)
  (move)
  (check "held in reset: its RTS down, MSR CTS 0; the bytes wait in the UART" (progn (uw 0 1) (list (ur #x18) (ldb (byte 6 24) (ur #x2C))))
         '(#xA1 1))
  (dev.net.bt:bt-hold *bt* (tuart-link *u*) 0)
  (move)
  (check "released: CTS up, the waiting byte (an indicator) starts a packet; a Reset answers"
         (hci 3 #x0C 0) '(4 #x0E 4 1 3 #x0C 0)))

(defun bt-main ()
  (test-init) (test-name) (test-patch-and-vendor) (test-inquiry) (test-sync-and-reset-line)
  nil)

(bt-main)
