;;;; hci.lisp - a Bluetooth controller on the HCI UART transport (H4): commands in, events out, no radio.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The controller side of the Host Controller Interface over a UART, as
;;;; the Bluetooth Core Specification gives it ([BTCORE54], version 5.4):
;;;;
;;;;   * the transport (Vol 4 Part A 2): each packet is a packet indicator
;;;;     byte (01h command, 02h ACL data, 03h synchronous data, 04h event,
;;;;     05h ISO data) and the packet; its length field says where it ends;
;;;;   * the packets (Vol 4 Part E 5.4): a command is its opcode (16 bits,
;;;;     little-endian: OCF 9:0, OGF 15:10), a parameter length byte and the
;;;;     parameters; an ACL packet a 16-bit handle and a 16-bit length; a
;;;;     synchronous packet a 16-bit handle and an 8-bit length; an ISO
;;;;     packet a 16-bit handle and a 14-bit length; an event its event
;;;;     code, a parameter length byte and the parameters;
;;;;   * the answer to each command (Vol 4 Part E 4.4, 4.5, 7.7.14, 7.7.15):
;;;;     an HCI_Command_Complete event (0Eh: Num_HCI_Command_Packets, the
;;;;     opcode, the return parameters, the first the Status) or an
;;;;     HCI_Command_Status event (0Fh: Status, Num_HCI_Command_Packets, the
;;;;     opcode) for a command that goes on after it. A command the
;;;;     controller does not support is answered with the error Unknown HCI
;;;;     Command (01h), "in the Status parameter of either an
;;;;     HCI_Command_Complete event or an HCI_Command_Status event; which
;;;;     event is used is vendor-specific": this model uses Command Complete.
;;;;     The controller takes one command at a time
;;;;     (Num_HCI_Command_Packets 1) and answers it at once;
;;;;   * the loss of synchronisation (Vol 4 Part A 4): a packet indicator
;;;;     that is not one of the five, or a length out of range, is answered
;;;;     with an HCI_Hardware_Error event (10h) and the controller then reads
;;;;     the byte stream until an HCI_Reset command (01 03 0C 00) to be in
;;;;     step again. The model's Hardware_Code is 0 *(the code is the
;;;;     manufacturer's: unverified)*.
;;;;
;;;; The commands answered, each with the bit [BTCORE54] Vol 4 Part E 6.27
;;;; gives it in the Supported_Commands of HCI_Read_Local_Supported_Commands
;;;; (the table below, DEFINE-HCI-COMMANDS, makes both), the opcodes as
;;;; [LINUXHCIH] names them: the controller's setup (Reset, the event
;;;; masks, the event filter, the local name, the class of device, the
;;;; scan enables and their timing, the timeouts, the voice setting, the
;;;; inquiry and page scan types, the inquiry mode, the EIR, simple pairing,
;;;; the LE and Secure Connections host support, the default link policy,
;;;; the erroneous data reporting, the IACs, the host's buffers and flow
;;;; control), the informational commands (the version, the commands, the
;;;; features and their pages, the buffer sizes, BD_ADDR), and the LE
;;;; controller's setup (its event mask, buffers, features, states, random
;;;; address, advertising and scanning, the filter accept list, LE_Rand).
;;;; A parameter written is kept and read back; a parameter not yet written
;;;; reads its default from [BTCORE54] Vol 4 Part E 6 (the page timeout
;;;; 2000h, the connection accept timeout 1F40h, the page scan interval
;;;; 0800h and window 0012h, the inquiry scan interval 1000h and window
;;;; 0012h, the event mask 0000_1FFF_FFFF_FFFFh of 7.3.1, the GIAC
;;;; 9E8B33h of Vol 3 Part B) or 0.
;;;;
;;;; There is no radio: an HCI_Inquiry (Command Status 0) finds no device
;;;; and ends with an HCI_Inquiry_Complete event (01h, Status 0) after its
;;;; Inquiry_Length times 1.28 s (7.1.1), which HCI_Inquiry_Cancel stops; an
;;;; LE scan reports nothing; advertising sends nothing. ACL, synchronous
;;;; and ISO data from the host are taken and dropped (no connection exists
;;;; for them), counted.
;;;;
;;;; The chip: a kind of this controller (BT-KIND) gives its identity (the
;;;; version, the features, the buffer sizes) and its vendor commands (the
;;;; OGF 3Fh), bcm.lisp. A generic controller (+BT-GENERIC+) has the
;;;; values of BT-RESET-IDENTITY and no vendor command.
;;;;
;;;; The reset line (BT-HOLD): while the board holds the chip in reset it
;;;; takes no byte (those sent are dropped), sends none, and drops its RTS
;;;; (the host's CTS) *(unverified: what a held chip drives on RTS is the
;;;; chip's)*; when released it starts as at power on, its identity and
;;;; parameters at their defaults, no patch loaded, and it sends nothing
;;;; before the host's first command.
;;;;
;;;; With --log 2 each command is said (its opcode and parameter length);
;;;; an unknown command is said each time at --log 1.

(in-package :dev.net.bt)

(defconstant +bt-generic+ 0)             ; the values of BT-RESET-IDENTITY, no vendor command
(defconstant +bcm4356a3+ 1)              ; Broadcom (Cypress) BCM4356A3, the Switch's (bcm.lisp)

(defconstant +bt-buf+ 260)               ; a command packet: its header (3) and 255 bytes of parameters

(defstruct (bt-hci (:conc-name bt-))
  (kind 0 :type (unsigned-byte 8))
  (held 1 :type (unsigned-byte 8))       ; 1 while the board holds the chip in reset
  ;; the receiver: 0 a packet indicator next, 1 the packet's header, 2 its body, 3 lost (looking for a Reset)
  (state 0 :type (unsigned-byte 8))
  (ind 0 :type (unsigned-byte 8))        ; the packet's indicator
  (need 0 :type (unsigned-byte 32))      ; the bytes the stage still wants
  (n 0 :type (unsigned-byte 32))         ; the bytes of the command in BUF
  (buf (make-array +bt-buf+ :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (260)))
  (window 0 :type (unsigned-byte 32))    ; lost: the last four bytes, the last in bits 31:24
  ;; the event being built: its code and parameters
  (evcode 0 :type (unsigned-byte 8))
  (evn 0 :type (unsigned-byte 32))
  (ev (make-array 256 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (256)))
  ;; the identity (its kind's)
  (hci-ver 0 :type (unsigned-byte 8))
  (hci-rev 0 :type (unsigned-byte 16))
  (lmp-ver 0 :type (unsigned-byte 8))
  (company 0 :type (unsigned-byte 16))
  (lmp-subver 0 :type (unsigned-byte 16))
  (features (make-array 3 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (3)))          ; LMP feature pages 0-2
  (max-page 0 :type (unsigned-byte 8))
  (acl-len 0 :type (unsigned-byte 16))
  (sco-len 0 :type (unsigned-byte 8))
  (acl-num 0 :type (unsigned-byte 16))
  (sco-num 0 :type (unsigned-byte 16))
  (le-features 0 :type (unsigned-byte 64))
  (le-acl-len 0 :type (unsigned-byte 16))
  (le-acl-num 0 :type (unsigned-byte 8))
  (accept-size 0 :type (unsigned-byte 8))
  (le-states 0 :type (unsigned-byte 64))
  (default-bdaddr 0 :type (unsigned-byte 64))
  (cmds (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (64)))          ; Supported_Commands
  ;; the parameters
  (bdaddr 0 :type (unsigned-byte 64))
  (event-mask 0 :type (unsigned-byte 64))
  (event-mask2 0 :type (unsigned-byte 64))
  (le-mask 0 :type (unsigned-byte 64))
  (scan 0 :type (unsigned-byte 8))
  (page-timeout 0 :type (unsigned-byte 16))
  (ca-timeout 0 :type (unsigned-byte 16))
  (ps-interval 0 :type (unsigned-byte 16))
  (ps-window 0 :type (unsigned-byte 16))
  (is-interval 0 :type (unsigned-byte 16))
  (is-window 0 :type (unsigned-byte 16))
  (voice 0 :type (unsigned-byte 16))
  (auth 0 :type (unsigned-byte 8))
  (cod 0 :type (unsigned-byte 32))
  (inquiry-mode 0 :type (unsigned-byte 8))
  (ps-type 0 :type (unsigned-byte 8))
  (is-type 0 :type (unsigned-byte 8))
  (ssp 0 :type (unsigned-byte 8))
  (le-host 0 :type (unsigned-byte 8))
  (le-simul 0 :type (unsigned-byte 8))
  (sc-host 0 :type (unsigned-byte 8))
  (link-policy 0 :type (unsigned-byte 16))
  (err-report 0 :type (unsigned-byte 8))
  (iac-lap 0 :type (unsigned-byte 32))
  (inq-tx-power 0 :type (unsigned-byte 8))
  (name (make-array 248 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (248)))
  (eir (make-array 241 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (241)))         ; FEC_Required and the 240 bytes
  (inq-left 0 :type (unsigned-byte 64))  ; µs until the inquiry ends (0: none)
  (rand #x2545F4914F6CDD1D :type (unsigned-byte 64))     ; LE_Rand's generator
  ;; the vendor's state (bcm.lisp)
  (baud 0 :type (unsigned-byte 32))
  (patch-bytes 0 :type (unsigned-byte 32))
  (patched 0 :type (unsigned-byte 8))
  (sleep-mode 0 :type (unsigned-byte 8))
  (pcm 0 :type (unsigned-byte 64))       ; the PCM interface's 5 parameter bytes
  ;; counts
  (commands 0 :type (unsigned-byte 32))
  (unknown 0 :type (unsigned-byte 32))
  (data-dropped 0 :type (unsigned-byte 32)))

;;; ---- parameters and events --------------------------------------------------------------------

(defmacro bt-p8 (bt i) `(aref (bt-buf ,bt) (+ 3 ,i)))

(defun bt-p16 (bt i)
  (declare (type bt-hci bt) (type u32 i))
  (logior (bt-p8 bt i) (ash (bt-p8 bt (+ i 1)) 8)))

(defun bt-p32 (bt i)
  (declare (type bt-hci bt) (type u32 i))
  (logior (bt-p16 bt i) (ash (bt-p16 bt (+ i 2)) 16)))

(defun bt-plen (bt)
  (declare (type bt-hci bt))
  (aref (bt-buf bt) 2))

(defun bt-ev-begin (bt code)
  (declare (type bt-hci bt) (type u32 code))
  (setf (bt-evcode bt) code (bt-evn bt) 0)
  nil)

(defun bt-r8 (bt v)
  "a byte appended to the event's parameters"
  (declare (type bt-hci bt) (type u64 v))
  (when (< (bt-evn bt) 255)
    (setf (aref (bt-ev bt) (bt-evn bt)) (logand v #xFF) (bt-evn bt) (+ (bt-evn bt) 1)))
  nil)

(defun bt-rn (bt v n)
  "N bytes of V appended, little-endian"
  (declare (type bt-hci bt) (type u64 v) (type u32 n))
  (dotimes (k n) (bt-r8 bt (ldb (byte 8 (* 8 k)) v)))
  nil)

(defun bt-ev-send (bt l)
  "the event built queued for the host: 04h, its code, its length, its parameters"
  (declare (type bt-hci bt) (type serial-link l))
  ;; --log 2: the event's code, its parameter length and its first 8 parameter bytes (for a Command Complete:
  ;; Num_HCI_Command_Packets, the opcode, the Status, the first return parameters)
  (say 2 "bt: event " (hex (bt-evcode bt) 2) "h, " (udec (bt-evn bt)) " bytes: "
       (hex (logior (aref (bt-ev bt) 0) (ash (aref (bt-ev bt) 1) 8) (ash (aref (bt-ev bt) 2) 16) (ash (aref (bt-ev bt) 3) 24)) 8) " "
       (hex (logior (aref (bt-ev bt) 4) (ash (aref (bt-ev bt) 5) 8) (ash (aref (bt-ev bt) 6) 16) (ash (aref (bt-ev bt) 7) 24)) 8)
       " (little-endian words)")
  (serial-dev-put l 4)
  (serial-dev-put l (bt-evcode bt))
  (serial-dev-put l (bt-evn bt))
  (dotimes (k (bt-evn bt)) (serial-dev-put l (aref (bt-ev bt) k)))
  nil)

(defun bt-cc (bt op status)
  "an HCI_Command_Complete event begun for OP: one command packet allowed, the opcode, STATUS"
  (declare (type bt-hci bt) (type u32 op status))
  (bt-ev-begin bt #x0E)
  (bt-r8 bt 1)
  (bt-rn bt op 2)
  (bt-r8 bt status)
  nil)

(defun bt-ok (bt l op)
  "OP done: HCI_Command_Complete, Status 0, no other return parameter"
  (declare (type bt-hci bt) (type serial-link l) (type u32 op))
  (bt-cc bt op 0)
  (bt-ev-send bt l))

(defun bt-cs (bt l op status)
  "an HCI_Command_Status event for OP"
  (declare (type bt-hci bt) (type serial-link l) (type u32 op status))
  (bt-ev-begin bt #x0F)
  (bt-r8 bt status)
  (bt-r8 bt 1)
  (bt-rn bt op 2)
  (bt-ev-send bt l))

(defun bt-event-on (bt bit)
  "1 when the event mask lets the event of BIT through"
  (declare (type bt-hci bt) (type u32 bit))
  (if (logbitp bit (bt-event-mask bt)) 1 0))

(defun bt-unknown-command (bt l op)
  "OP not supported: HCI_Command_Complete with Unknown HCI Command (01h)"
  (declare (type bt-hci bt) (type serial-link l) (type u32 op))
  (setf (bt-unknown bt) (+ (bt-unknown bt) 1))
  (say 1 "bt: command " (hex op 4) "h (" (udec (bt-plen bt)) " bytes) is not described: Unknown HCI Command")
  (bt-cc bt op 1)
  (bt-ev-send bt l))

(defmacro bt-copy-param (bt dst i n)
  "N parameter bytes from I into the byte array DST (a slot of BT: the static subset's arrays have a fixed size),
   zeros past the parameters"
  `(dotimes (k ,n) (setf (aref ,dst k) (if (< (+ ,i k) (bt-plen ,bt)) (bt-p8 ,bt (+ ,i k)) 0))))

(defun bt-next-rand (bt)
  "LE_Rand's next 64 bits: a xorshift64* generator, the same sequence on every run"
  (declare (type bt-hci bt))
  (let ((x (bt-rand bt)))
    (setq x (logxor x (ash x -12)))
    (setq x (logxor x (wrap 64 (ash x 25))))
    (setq x (logxor x (ash x -27)))
    (setf (bt-rand bt) x)
    (wrap 64 (* x #x2545F4914F6CDD1D))))

;;; ---- the commands ------------------------------------------------------------------------------

(defmacro define-hci-commands (&rest entries)
  "ENTRIES: (OPCODE OCTET BIT . BODY), OCTET and BIT the command's place in Supported_Commands (NIL: none).
   BODY answers the command, with BT, L (the serial link) and OP bound. Makes BT-SUPPORTED, which sets
   Supported_Commands, and BT-STANDARD, which answers a command (-> 1, 0 when it is not one of them)"
  `(progn
     (defun bt-supported (bt)
       (declare (type bt-hci bt))
       (dotimes (k 64) (setf (aref (bt-cmds bt) k) 0))
       ,@(mapcar (lambda (e)
                   `(setf (aref (bt-cmds bt) ,(cadr e)) (logior (aref (bt-cmds bt) ,(cadr e)) ,(ash 1 (caddr e)))))
                 (remove-if (lambda (e) (null (cadr e))) entries))
       nil)
     (defun bt-standard (bt l op)
       (declare (type bt-hci bt) (type serial-link l) (type u32 op))
       (cond ,@(mapcar (lambda (e) `((= op ,(car e)) ,@(cdddr e) 1)) entries)
             (t 0)))))

(define-hci-commands
  ;; Link Control (OGF 1)
  (#x0401 0 0                             ; HCI_Inquiry: LAP (3), Inquiry_Length (1), Num_Responses (1)
   (bt-cs bt l op 0)
   (setf (bt-inq-left bt) (max 1 (* (bt-p8 bt 3) 1280000))))
  (#x0402 0 1                             ; HCI_Inquiry_Cancel
   (setf (bt-inq-left bt) 0)
   (bt-ok bt l op))
  ;; Link Policy (OGF 2)
  (#x080E 5 3 (bt-cc bt op 0) (bt-rn bt (bt-link-policy bt) 2) (bt-ev-send bt l))
  (#x080F 5 4 (setf (bt-link-policy bt) (bt-p16 bt 0)) (bt-ok bt l op))
  ;; Controller and Baseband (OGF 3)
  (#x0C01 5 6
   (setf (bt-event-mask bt) (logior (bt-p32 bt 0) (ash (bt-p32 bt 4) 32)))
   (bt-ok bt l op))
  (#x0C03 5 7 (bt-reset-state bt) (bt-ok bt l op))
  (#x0C05 6 0 (bt-ok bt l op))            ; HCI_Set_Event_Filter: no device is ever found to filter
  (#x0C13 7 0 (bt-copy-param bt (bt-name bt) 0 248) (bt-ok bt l op))
  (#x0C14 7 1
   (bt-cc bt op 0)
   (dotimes (k 248) (bt-r8 bt (aref (bt-name bt) k)))
   (bt-ev-send bt l))
  (#x0C15 7 2 (bt-cc bt op 0) (bt-rn bt (bt-ca-timeout bt) 2) (bt-ev-send bt l))
  (#x0C16 7 3 (setf (bt-ca-timeout bt) (bt-p16 bt 0)) (bt-ok bt l op))
  (#x0C17 7 4 (bt-cc bt op 0) (bt-rn bt (bt-page-timeout bt) 2) (bt-ev-send bt l))
  (#x0C18 7 5 (setf (bt-page-timeout bt) (bt-p16 bt 0)) (bt-ok bt l op))
  (#x0C19 7 6 (bt-cc bt op 0) (bt-r8 bt (bt-scan bt)) (bt-ev-send bt l))
  (#x0C1A 7 7 (setf (bt-scan bt) (bt-p8 bt 0)) (bt-ok bt l op))
  (#x0C1B 8 0 (bt-cc bt op 0) (bt-rn bt (bt-ps-interval bt) 2) (bt-rn bt (bt-ps-window bt) 2) (bt-ev-send bt l))
  (#x0C1C 8 1 (setf (bt-ps-interval bt) (bt-p16 bt 0) (bt-ps-window bt) (bt-p16 bt 2)) (bt-ok bt l op))
  (#x0C1D 8 2 (bt-cc bt op 0) (bt-rn bt (bt-is-interval bt) 2) (bt-rn bt (bt-is-window bt) 2) (bt-ev-send bt l))
  (#x0C1E 8 3 (setf (bt-is-interval bt) (bt-p16 bt 0) (bt-is-window bt) (bt-p16 bt 2)) (bt-ok bt l op))
  (#x0C1F 8 4 (bt-cc bt op 0) (bt-r8 bt (bt-auth bt)) (bt-ev-send bt l))
  (#x0C20 8 5 (setf (bt-auth bt) (bt-p8 bt 0)) (bt-ok bt l op))
  (#x0C23 9 0 (bt-cc bt op 0) (bt-rn bt (bt-cod bt) 3) (bt-ev-send bt l))
  (#x0C24 9 1 (setf (bt-cod bt) (logior (bt-p16 bt 0) (ash (bt-p8 bt 2) 16))) (bt-ok bt l op))
  (#x0C25 9 2 (bt-cc bt op 0) (bt-rn bt (bt-voice bt) 2) (bt-ev-send bt l))
  (#x0C26 9 3 (setf (bt-voice bt) (bt-p16 bt 0)) (bt-ok bt l op))
  (#x0C31 10 5 (bt-ok bt l op))           ; HCI_Set_Controller_To_Host_Flow_Control
  (#x0C33 10 6 (bt-ok bt l op))           ; HCI_Host_Buffer_Size
  ;; HCI_Host_Number_Of_Completed_Packets: "normally" no event answers it (7.3.40); with no connection
  ;; there is nothing to complete
  (#x0C35 10 7 nil)
  (#x0C38 11 2 (bt-cc bt op 0) (bt-r8 bt 1) (bt-ev-send bt l))
  (#x0C39 11 3 (bt-cc bt op 0) (bt-r8 bt 1) (bt-rn bt (bt-iac-lap bt) 3) (bt-ev-send bt l))
  (#x0C3A 11 4
   (when (>= (bt-p8 bt 0) 1) (setf (bt-iac-lap bt) (logior (bt-p16 bt 1) (ash (bt-p8 bt 3) 16))))
   (bt-ok bt l op))
  (#x0C42 12 4 (bt-cc bt op 0) (bt-r8 bt (bt-is-type bt)) (bt-ev-send bt l))
  (#x0C43 12 5 (setf (bt-is-type bt) (bt-p8 bt 0)) (bt-ok bt l op))
  (#x0C44 12 6 (bt-cc bt op 0) (bt-r8 bt (bt-inquiry-mode bt)) (bt-ev-send bt l))
  (#x0C45 12 7 (setf (bt-inquiry-mode bt) (bt-p8 bt 0)) (bt-ok bt l op))
  (#x0C46 13 0 (bt-cc bt op 0) (bt-r8 bt (bt-ps-type bt)) (bt-ev-send bt l))
  (#x0C47 13 1 (setf (bt-ps-type bt) (bt-p8 bt 0)) (bt-ok bt l op))
  (#x0C51 17 0
   (bt-cc bt op 0)
   (dotimes (k 241) (bt-r8 bt (aref (bt-eir bt) k)))
   (bt-ev-send bt l))
  (#x0C52 17 1 (bt-copy-param bt (bt-eir bt) 0 241) (bt-ok bt l op))
  (#x0C55 17 5 (bt-cc bt op 0) (bt-r8 bt (bt-ssp bt)) (bt-ev-send bt l))
  (#x0C56 17 6 (setf (bt-ssp bt) (bt-p8 bt 0)) (bt-ok bt l op))
  (#x0C58 18 0 (bt-cc bt op 0) (bt-r8 bt (bt-inq-tx-power bt)) (bt-ev-send bt l))
  (#x0C59 18 1 (setf (bt-inq-tx-power bt) (bt-p8 bt 0)) (bt-ok bt l op))
  (#x0C5A 18 2 (bt-cc bt op 0) (bt-r8 bt (bt-err-report bt)) (bt-ev-send bt l))
  (#x0C5B 18 3 (setf (bt-err-report bt) (bt-p8 bt 0)) (bt-ok bt l op))
  (#x0C63 22 2
   (setf (bt-event-mask2 bt) (logior (bt-p32 bt 0) (ash (bt-p32 bt 4) 32)))
   (bt-ok bt l op))
  (#x0C6C 24 5 (bt-cc bt op 0) (bt-r8 bt (bt-le-host bt)) (bt-r8 bt (bt-le-simul bt)) (bt-ev-send bt l))
  (#x0C6D 24 6 (setf (bt-le-host bt) (bt-p8 bt 0) (bt-le-simul bt) (bt-p8 bt 1)) (bt-ok bt l op))
  (#x0C79 32 2 (bt-cc bt op 0) (bt-r8 bt (bt-sc-host bt)) (bt-ev-send bt l))
  (#x0C7A 32 3 (setf (bt-sc-host bt) (bt-p8 bt 0)) (bt-ok bt l op))
  ;; Informational (OGF 4)
  (#x1001 14 3
   (bt-cc bt op 0)
   (bt-r8 bt (bt-hci-ver bt)) (bt-rn bt (bt-hci-rev bt) 2) (bt-r8 bt (bt-lmp-ver bt))
   (bt-rn bt (bt-company bt) 2) (bt-rn bt (bt-lmp-subver bt) 2)
   (bt-ev-send bt l))
  (#x1002 nil nil
   (bt-cc bt op 0)
   (dotimes (k 64) (bt-r8 bt (aref (bt-cmds bt) k)))
   (bt-ev-send bt l))
  (#x1003 14 5 (bt-cc bt op 0) (bt-rn bt (aref (bt-features bt) 0) 8) (bt-ev-send bt l))
  ;; Page_Number -> Page_Number, Max_Page_Number, the page; page 1 is the host's features (Vol 2 Part C
  ;; 3.3): Secure Simple Pairing (0), LE (1), simultaneous LE and BR/EDR (2), Secure Connections (3), as the
  ;; host wrote them
  (#x1004 14 6
   (let ((p (bt-p8 bt 0)))
     (bt-cc bt op (if (> p (bt-max-page bt)) #x12 0))
     (bt-r8 bt p) (bt-r8 bt (bt-max-page bt))
     (bt-rn bt (cond ((> p (min 2 (bt-max-page bt))) 0)
                     ((= p 1) (logior (logand (bt-ssp bt) 1) (ash (logand (bt-le-host bt) 1) 1)
                                      (ash (logand (bt-le-simul bt) 1) 2) (ash (logand (bt-sc-host bt) 1) 3)))
                     (t (aref (bt-features bt) p)))
            8)
     (bt-ev-send bt l)))
  (#x1005 14 7
   (bt-cc bt op 0)
   (bt-rn bt (bt-acl-len bt) 2) (bt-r8 bt (bt-sco-len bt)) (bt-rn bt (bt-acl-num bt) 2) (bt-rn bt (bt-sco-num bt) 2)
   (bt-ev-send bt l))
  (#x1009 15 1 (bt-cc bt op 0) (bt-rn bt (bt-bdaddr bt) 6) (bt-ev-send bt l))
  ;; Testing (OGF 6): HCI_Write_Simple_Pairing_Debug_Mode (7.6.4), Status its only return parameter; the
  ;; debug keys are never used (no pairing happens) *(its Supported_Commands bit not set: unverified)*
  (#x1804 nil nil (bt-ok bt l op))
  ;; LE Controller (OGF 8)
  (#x2001 25 0 (setf (bt-le-mask bt) (logior (bt-p32 bt 0) (ash (bt-p32 bt 4) 32))) (bt-ok bt l op))
  (#x2002 25 1 (bt-cc bt op 0) (bt-rn bt (bt-le-acl-len bt) 2) (bt-r8 bt (bt-le-acl-num bt)) (bt-ev-send bt l))
  (#x2003 25 2 (bt-cc bt op 0) (bt-rn bt (bt-le-features bt) 8) (bt-ev-send bt l))
  (#x2005 25 4 (bt-ok bt l op))           ; HCI_LE_Set_Random_Address
  (#x2006 25 5 (bt-ok bt l op))           ; HCI_LE_Set_Advertising_Parameters
  (#x2007 25 6 (bt-cc bt op 0) (bt-r8 bt 0) (bt-ev-send bt l))
  (#x2008 25 7 (bt-ok bt l op))           ; HCI_LE_Set_Advertising_Data
  (#x2009 26 0 (bt-ok bt l op))           ; HCI_LE_Set_Scan_Response_Data
  (#x200A 26 1 (bt-ok bt l op))           ; HCI_LE_Set_Advertising_Enable: nothing is sent
  (#x200B 26 2 (bt-ok bt l op))           ; HCI_LE_Set_Scan_Parameters
  (#x200C 26 3 (bt-ok bt l op))           ; HCI_LE_Set_Scan_Enable: no advertiser is ever heard
  (#x200F 26 6 (bt-cc bt op 0) (bt-r8 bt (bt-accept-size bt)) (bt-ev-send bt l))
  (#x2010 26 7 (bt-ok bt l op))
  (#x2011 27 0 (bt-ok bt l op))
  (#x2012 27 1 (bt-ok bt l op))
  (#x2018 27 7 (bt-cc bt op 0) (bt-rn bt (bt-next-rand bt) 8) (bt-ev-send bt l))
  (#x201C 28 3 (bt-cc bt op 0) (bt-rn bt (bt-le-states bt) 8) (bt-ev-send bt l)))

;;; ---- the controller ----------------------------------------------------------------------------

(defun bt-reset-identity (bt)
  "a generic controller's identity: version 5.4 (HCI and LMP 0Dh), company FFFFh (the value for tests,
   [BTASSIGNED]), no LMP feature, 27-byte ACL packets, 4 of them *(the model's values)*"
  (declare (type bt-hci bt))
  (setf (bt-hci-ver bt) #x0D (bt-hci-rev bt) 0 (bt-lmp-ver bt) #x0D (bt-company bt) #xFFFF (bt-lmp-subver bt) 0
        (bt-max-page bt) 0 (bt-acl-len bt) 27 (bt-sco-len bt) 0 (bt-acl-num bt) 4 (bt-sco-num bt) 0
        (bt-le-features bt) 0 (bt-le-acl-len bt) 0 (bt-le-acl-num bt) 0 (bt-accept-size bt) 8 (bt-le-states bt) 0
        (bt-default-bdaddr bt) 0)
  (dotimes (k 3) (setf (aref (bt-features bt) k) 0))
  nil)

(defun bt-reset-state (bt)
  "HCI_Reset: the parameters at their defaults, no inquiry ([BTCORE54] Vol 4 Part E 7.3.2); BD_ADDR and a patch
   stay (the chip's own memory, not the HCI's parameters)"
  (declare (type bt-hci bt))
  (setf (bt-event-mask bt) #x00001FFFFFFFFFFF (bt-event-mask2 bt) 0 (bt-le-mask bt) #x1F
        (bt-scan bt) 0 (bt-page-timeout bt) #x2000 (bt-ca-timeout bt) #x1F40
        (bt-ps-interval bt) #x0800 (bt-ps-window bt) #x0012 (bt-is-interval bt) #x1000 (bt-is-window bt) #x0012
        (bt-voice bt) 0 (bt-auth bt) 0 (bt-cod bt) 0 (bt-inquiry-mode bt) 0 (bt-ps-type bt) 0 (bt-is-type bt) 0
        (bt-ssp bt) 0 (bt-le-host bt) 0 (bt-le-simul bt) 0 (bt-sc-host bt) 0 (bt-link-policy bt) 0 (bt-err-report bt) 0
        (bt-iac-lap bt) #x9E8B33 (bt-inq-tx-power bt) 0 (bt-inq-left bt) 0)
  (dotimes (k 248) (setf (aref (bt-name bt) k) 0))
  (dotimes (k 241) (setf (aref (bt-eir bt) k) 0))
  nil)

(defun bt-power-on (bt)
  "the chip as it starts: its kind's identity, every parameter at its default, no patch"
  (declare (type bt-hci bt))
  (setf (bt-baud bt) 0 (bt-patch-bytes bt) 0 (bt-patched bt) 0 (bt-sleep-mode bt) 0 (bt-pcm bt) 0
        (bt-state bt) 0 (bt-n bt) 0 (bt-need bt) 0)
  (bt-reset-identity bt)
  (when (= (bt-kind bt) +bcm4356a3+) (bcm4356a3-identity bt))
  (bt-supported bt)
  (bt-reset-state bt)
  (setf (bt-bdaddr bt) (bt-default-bdaddr bt))
  nil)

(defun bt-attach (bt kind)
  "a controller of KIND, held in reset until the board lets it go (BT-HOLD)"
  (declare (type bt-hci bt) (type u32 kind))
  (setf (bt-kind bt) kind (bt-held bt) 1 (bt-commands bt) 0 (bt-unknown bt) 0 (bt-data-dropped bt) 0)
  (bt-power-on bt)
  nil)

(defun bt-hold (bt l level)
  "the reset line: LEVEL 1 holds the chip in reset, 0 lets it start; its RTS (the host's CTS) follows"
  (declare (type bt-hci bt) (type serial-link l) (type u32 level))
  (cond ((and (= level 1) (= (bt-held bt) 0))
         (setf (bt-held bt) 1)
         (serial-dev-flush l))
        ((and (= level 0) (= (bt-held bt) 1))
         (setf (bt-held bt) 0)
         (bt-power-on bt)
         (say 2 "bt: out of reset")))
  (setf (sl-cts l) (if (= (bt-held bt) 1) 0 1))
  nil)

(defun bt-command (bt l)
  "the command in BUF answered"
  (declare (type bt-hci bt) (type serial-link l))
  (let ((op (logior (aref (bt-buf bt) 0) (ash (aref (bt-buf bt) 1) 8))))
    (setf (bt-commands bt) (+ (bt-commands bt) 1))
    (say 2 "bt: command " (hex op 4) "h, " (udec (bt-plen bt)) " bytes: " (hex (bt-p32 bt 0) 8) " " (hex (bt-p32 bt 4) 8)
         " " (hex (bt-p32 bt 8) 8) " (little-endian words)")
    (when (= (bt-standard bt l op) 0)
      (when (or (/= (ldb (byte 6 10) op) #x3F) (= (bt-kind bt) +bt-generic+) (= (bcm-vendor bt l op) 0))
        (bt-unknown-command bt l op))))
  nil)

(defun bt-lose-sync (bt l)
  "a packet indicator or a length out of range: HCI_Hardware_Error, then the stream read for an HCI_Reset"
  (declare (type bt-hci bt) (type serial-link l))
  (say 1 "bt: the H4 stream lost its step (indicator " (hex (bt-ind bt) 2) "h): Hardware_Error, waiting for HCI_Reset")
  (when (= (bt-event-on bt 15) 1)
    (bt-ev-begin bt #x10)
    (bt-r8 bt 0)
    (bt-ev-send bt l))
  (setf (bt-state bt) 3 (bt-window bt) 0)
  nil)

(defun bt-byte (bt l b)
  "byte B from the host"
  (declare (type bt-hci bt) (type serial-link l) (type u32 b))
  (let ((s (bt-state bt)))
    (cond
      ((= s 0)
       (setf (bt-ind bt) b (bt-n bt) 0)
       (cond ((= b 1) (setf (bt-state bt) 1 (bt-need bt) 3))
             ((or (= b 2) (= b 5)) (setf (bt-state bt) 1 (bt-need bt) 4))
             ((= b 3) (setf (bt-state bt) 1 (bt-need bt) 3))
             (t (bt-lose-sync bt l))))
      ((= s 1)
       (setf (aref (bt-buf bt) (bt-n bt)) b (bt-n bt) (+ (bt-n bt) 1) (bt-need bt) (- (bt-need bt) 1))
       (when (= (bt-need bt) 0)
         (let* ((i (bt-ind bt)) (bf (bt-buf bt))
                (len (cond ((= i 1) (aref bf 2))
                           ((= i 2) (logior (aref bf 2) (ash (aref bf 3) 8)))
                           ((= i 3) (aref bf 2))
                           (t (logand (logior (aref bf 2) (ash (aref bf 3) 8)) #x3FFF)))))
           (setf (bt-need bt) len (bt-state bt) 2)
           (when (= len 0) (bt-packet-end bt l)))))
      ((= s 2)
       (when (and (= (bt-ind bt) 1) (< (bt-n bt) +bt-buf+))
         (setf (aref (bt-buf bt) (bt-n bt)) b (bt-n bt) (+ (bt-n bt) 1)))
       (setf (bt-need bt) (- (bt-need bt) 1))
       (when (= (bt-need bt) 0) (bt-packet-end bt l)))
      (t
       ;; lost: an HCI_Reset command (01 03 0C 00) in the stream puts it back in step
       (setf (bt-window bt) (logior (ash (bt-window bt) -8) (ash (logand b #xFF) 24)))
       (when (= (bt-window bt) #x000C0301)
         (setf (aref (bt-buf bt) 0) 3 (aref (bt-buf bt) 1) #x0C (aref (bt-buf bt) 2) 0 (bt-state bt) 0)
         (bt-command bt l)))))
  nil)

(defun bt-packet-end (bt l)
  (declare (type bt-hci bt) (type serial-link l))
  (setf (bt-state bt) 0)
  (if (= (bt-ind bt) 1)
      (bt-command bt l)
      (progn
        (setf (bt-data-dropped bt) (+ (bt-data-dropped bt) 1))
        (say 2 "bt: a data packet (indicator " (hex (bt-ind bt) 2) "h) dropped: no connection")))
  nil)

(defun bt-service (bt l)
  "the bytes the host sent taken and answered"
  (declare (type bt-hci bt) (type serial-link l))
  (loop while (> (serial-dev-n l) 0) do
    (let ((b (serial-dev-take l)))
      (when (= (bt-held bt) 0) (bt-byte bt l b))))
  nil)

(defun bt-tick (bt l us)
  "US microseconds pass: an inquiry that ends in them says so"
  (declare (type bt-hci bt) (type serial-link l) (type u64 us))
  (when (and (= (bt-held bt) 0) (> (bt-inq-left bt) 0))
    (if (> (bt-inq-left bt) us)
        (setf (bt-inq-left bt) (- (bt-inq-left bt) us))
        (progn
          (setf (bt-inq-left bt) 0)
          (when (= (bt-event-on bt 0) 1)
            (bt-ev-begin bt #x01)
            (bt-r8 bt 0)
            (bt-ev-send bt l)))))
  nil)
