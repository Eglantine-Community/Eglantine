;;;; io.lisp - the UNIVAC 1219's I/O section: the channels' buffers, the requests of a device, the intercomputer link, the real-time clock, the teletype on channel 0.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; THE CHANNELS ([PX3943] 1.5e and 1.6; [PX5010] "Input/Output"). Each
;;;; channel k has an input, an output and an external function buffer. IN,
;;;; OUT and EXF put (P + 1), the terminal address control word (TAC), and
;;;; (P + 2), the current address word, in control memory: input at 060 + 2k,
;;;; output and external functions at 040 + 2k (0260 and 0240 + 2(k - 8) for
;;;; channels 8 to 15, Table 1.5-1), and set the buffer active. Output and
;;;; the external functions share their words: initiating one cancels the
;;;; other (1.5e.3). In the TAC bit 17 is the continuous data mode (CDM); in
;;;; the current word bit 17 makes the address go down, bit 16 asks for the
;;;; monitor interrupt; bits 15-0 are the address (Figure 1.5-3).
;;;;
;;;; A word moves when the device requests it (an input word, an output or
;;;; external function request: [PX5010] Table 1). The I/O sequence
;;;; (1.6e.2a): the current address is compared with the TAC; when equal, the
;;;; buffer is no longer active; the current address is modified and written
;;;; back; the word moves at the old current address. So the word at the
;;;; terminal address moves too. At the end, a monitor bit sets the channel's
;;;; monitor interrupt, and the CDM bit (1.6d.5) loads the channel's two CDM
;;;; words (020 + 2k, 0220 + 2(k - 8)) as the new control words and keeps the
;;;; buffer active. A word moves in no time here (as [U1219-SE]; on the
;;;; machine each robs a memory cycle).
;;;;
;;;; A channel with no device makes no request: its buffers stay active. The
;;;; dual channel, ESI and ESA modes are console switches that this model does
;;;; not have (README.md, "Not described").
;;;;
;;;; A DEVICE is host code that calls, between instructions:
;;;;
;;;;   (u1219-out-request cpu k)   an output request -> the word (bits 17-0,
;;;;                               bit 19 set for the buffer's last word), or
;;;;                               +io-none+
;;;;   (u1219-ef-request cpu k)    an external function request, the same
;;;;   (u1219-input cpu k w)       an input word -> 1 acknowledged, 0 not (no
;;;;                               input buffer active: the device holds it)
;;;;   (u1219-ext-interrupt cpu k code)  an external interrupt with its code
;;;;                               -> 1 acknowledged, 0 not (one waits)
;;;;   (u1219-sync cpu)            the synchronizing interrupt line
;;;;
;;;; and the computer calls the device's hooks (NOTINLINE: a machine or a
;;;; test defines them again):
;;;;
;;;;   (u1219-devices cpu)         after each step: each device's requests
;;;;   (u1219-dev-forced cpu k w)  OUTOV or EXFOV put W on channel k's lines
;;;;                               (bit 18 set for an external function)
;;;;
;;;; The hooks here give channel 0 the teletype and the other channels no
;;;; device.
;;;;
;;;; THE INTERCOMPUTER MODE (1.6d.6, Figure 1.6-4). A channel whose console
;;;; switch is on (icmask) sends its output and external function words to
;;;; another computer: the word is held in the output register until the
;;;; other computer acknowledges it. The channels of a group (the four
;;;; channels of one chassis: 0 2 4 6, 1 3 5 7, 8 10 12 14, 9 11 13 15) share
;;;; the output registers and the resume designator ([PX5010] 50 20: "channel
;;;; k group"): while a word waits for its acknowledge, the resume designator
;;;; is clear and no output or external function on the group moves. The
;;;; other computer's input acknowledge is the resume. The cable of Figure
;;;; 1.6-4: the sender's word (ready) is the receiver's input request, the
;;;; receiver's input acknowledge the sender's resume, the sender's external
;;;; function the receiver's external interrupt. U1219-IC-LINK moves one word
;;;; on such a cable.
;;;;
;;;; THE REAL-TIME CLOCK (1.6b.2a, Table 1.5-5): the word at 015 counts at
;;;; 1024 per second, by the binary add of 1 (all ones to all zeros is its
;;;; overflow), from the start of the state's time. After each count: the
;;;; overflow interrupt (unless RTC DISC); the monitor interrupt when RTC
;;;; (50:14) enabled it and (015) = (014), the monitor then disabled; and the
;;;; intercomputer time-out: each time the wired bit (icbit) of the count
;;;; goes from 0 to 1 while a word waits for its resume, the designator is
;;;; set, and if it was set already the time-out interrupt is requested.
;;;; With bit 10 (the default) that is after one to two seconds, the console's
;;;; RESUME FAULT (Table 1.3-4) *(model-choice: the wiring is an option)*.
;;;;
;;;; THE TELETYPE (channel 0, as [U1219-SE] io.rs describes it). The external
;;;; function words: 9 and 11 put it in output, 25 in keyboard input, 105 in
;;;; paper tape input; any other word is refused (+refused-function+). An
;;;; output word prints its low 7 bits: 10 and 13, 32 to 93 as they are, 94
;;;; and 95 (the up and left arrows) as the ASCII ^ and _, 96 to 123 less 32,
;;;; the rest nothing. The teletype takes every output word at once. A key
;;;; typed (u1219-tty-type) goes, upper case, to the input buffer in keyboard
;;;; input, one key after each instruction, and is printed back. In paper
;;;; tape input each frame (6 bits, u1219-tape-feed) is one input word, one
;;;; after each instruction ([U1219-SE] io.rs and tape.rs: a frame for each
;;;; word *(unverified on the machine)*).

(in-package :isa.u1219)

(defconstant +io-none+ #xFFFFFFFF)

(declaim (notinline u1219-tty-out u1219-devices u1219-dev-forced))

;;; ---- the addresses of a channel ------------------------------------------------------------

(defmacro u1219-chan-addr (k lo hi)
  `(if (< ,k 8) (+ ,lo (* 2 ,k)) (+ ,hi (* 2 (- ,k 8)))))

(defun u1219-bcw (k kind)
  "the buffer control words of channel K: KIND 2 input, else output and external functions"
  (declare (type (unsigned-byte 32) k) (type (unsigned-byte 8) kind))
  (the (unsigned-byte 32) (if (= kind 2) (u1219-chan-addr k #o60 #o260) (u1219-chan-addr k #o40 #o240))))

(defun u1219-cdm-addr (k)
  (declare (type (unsigned-byte 32) k))
  (the (unsigned-byte 32) (u1219-chan-addr k #o20 #o220)))

;; the interrupt entrance registers of channel K (Table 1.5-2; [PX5010] "add 200" for 8 to 15)
(defun u1219-ei-entry (k)
  (declare (type (unsigned-byte 32) k))
  (the (unsigned-byte 32) (u1219-chan-addr k #o100 #o300)))
(defun u1219-om-entry (k)
  (declare (type (unsigned-byte 32) k))
  (the (unsigned-byte 32) (u1219-chan-addr k #o140 #o340)))
(defun u1219-im-entry (k)
  (declare (type (unsigned-byte 32) k))
  (the (unsigned-byte 32) (u1219-chan-addr k #o160 #o360)))

;; the group of channel K: its chassis (1.6c, the note)
(defun u1219-group (k)
  (declare (type (unsigned-byte 32) k))
  (the (unsigned-byte 32) (logior (ash (logand k 8) -2) (logand k 1))))

(defun u1219-bit (k)
  (declare (type (unsigned-byte 32) k))
  (the (unsigned-byte 32) (ash 1 k)))

;; the active bits of KIND (0 output, 1 external function, 2 input)
(defmacro u1219-active (cpu kind)
  `(case ,kind (0 (u1219-outam ,cpu)) (1 (u1219-efam ,cpu)) (t (u1219-inam ,cpu))))

(defun u1219-set-active (cpu k kind on)
  "channel K's buffer of KIND active (ON 1) or not"
  (declare (type u1219 cpu) (type (unsigned-byte 32) k) (type (unsigned-byte 8) kind on))
  (let* ((b (u1219-bit k))
         (v (wrap 32 (if (= on 1) (logior (u1219-active cpu kind) b) (logand (u1219-active cpu kind) (lognot b))))))
    (declare (type (unsigned-byte 32) b v))
    (case kind
      (0 (setf (u1219-outam cpu) v))
      (1 (setf (u1219-efam cpu) v))
      (t (setf (u1219-inam cpu) v))))
  nil)

;;; ---- the I/O sequence --------------------------------------------------------------------

;; the current address after word A: A + 1, or A - 1 when bit 17 of the current word is set
(defun u1219-io-next (a cur)
  (declare (type (unsigned-byte 32) a cur))
  (the (unsigned-byte 32) (wrap 16 (if (= (bit-at cur 17) 1) (- (+ a #x10000) 1) (+ a 1)))))

(defun u1219-io-word (cpu k kind w)
  "one I/O sequence of channel K's buffer of KIND: an output or external function word out (-> the word, bit 19
   set when it was the last), or W in (-> 0, or bit 19). The caller checked that the buffer is active"
  (declare (type u1219 cpu) (type (unsigned-byte 32) k w) (type (unsigned-byte 8) kind))
  (let* ((cw (u1219-bcw k kind)) (tac (u1219-word cpu cw)) (cur (u1219-word cpu (+ cw 1)))
         (a (wrap 16 cur)) (last (= a (wrap 16 tac))) (r 0))
    (declare (type (unsigned-byte 32) cw tac cur a r))
    (u1219-set-word cpu (+ cw 1) (logior (logand cur #o600000) (u1219-io-next a cur)))
    (if (= kind 2)
        (u1219-set-word cpu a w)
        (setq r (u1219-word cpu a)))
    (when last
      (setq r (logior r #x80000))
      (u1219-set-active cpu k kind 0)
      (when (= (bit-at cur 16) 1)
        (if (= kind 2)
            (setf (u1219-imp cpu) (logior (u1219-imp cpu) (u1219-bit k)))
            (setf (u1219-omp cpu) (logior (u1219-omp cpu) (u1219-bit k)))))
      (when (= (bit-at tac 17) 1)
        (let ((c (u1219-cdm-addr k)))
          (declare (type (unsigned-byte 32) c))
          (u1219-set-word cpu cw (u1219-word cpu c))
          (u1219-set-word cpu (+ cw 1) (u1219-word cpu (+ c 1)))
          (u1219-set-active cpu k kind 1))))
    r))

(defun u1219-chan-ic (cpu k)
  (declare (type u1219 cpu) (type (unsigned-byte 32) k))
  (= (logand (u1219-icmask cpu) (u1219-bit k)) (u1219-bit k)))

(defun u1219-resume-p (cpu k)
  (declare (type u1219 cpu) (type (unsigned-byte 32) k))
  (= (bit-at (u1219-resume cpu) (u1219-group k)) 1))

;; an output or external function request of a device on a channel that is not intercomputer
(defun u1219-out-word (cpu k kind)
  (declare (type u1219 cpu) (type (unsigned-byte 32) k) (type (unsigned-byte 8) kind))
  (the (unsigned-byte 32)
       (if (and (< k 16) (not (u1219-chan-ic cpu k)) (u1219-resume-p cpu k)
                (/= (logand (u1219-active cpu kind) (u1219-bit k)) 0))
           (u1219-io-word cpu k kind 0)
           +io-none+)))

(defun u1219-out-request (cpu k)
  (declare (type u1219 cpu) (type (unsigned-byte 32) k))
  (u1219-out-word cpu k 0))

(defun u1219-ef-request (cpu k)
  (declare (type u1219 cpu) (type (unsigned-byte 32) k))
  (u1219-out-word cpu k 1))

(defun u1219-input (cpu k w)
  (declare (type u1219 cpu) (type (unsigned-byte 32) k w))
  (if (and (< k 16) (/= (logand (u1219-inam cpu) (u1219-bit k)) 0))
      (progn (u1219-io-word cpu k 2 (wrap 18 w)) (the (unsigned-byte 8) 1))
      (the (unsigned-byte 8) 0)))

;; [PX5010] "External Interrupt": the code to 101 + 2k, the channel's EI monitor set
(defun u1219-ext-interrupt (cpu k code)
  (declare (type u1219 cpu) (type (unsigned-byte 32) k code))
  (if (or (>= k 16) (/= (logand (u1219-eip cpu) (u1219-bit k)) 0))
      (the (unsigned-byte 8) 0)
      (progn
        (u1219-set-word cpu (+ (u1219-ei-entry k) 1) code)
        (setf (u1219-eip cpu) (logior (u1219-eip cpu) (u1219-bit k)))
        (the (unsigned-byte 8) 1))))

(defun u1219-sync (cpu)
  (declare (type u1219 cpu))
  (when (= (u1219-syncdisc cpu) 0)
    (setf (u1219-intp cpu) (logior (u1219-intp cpu) +int-sync+)))
  nil)

;;; ---- the intercomputer link ------------------------------------------------------------------

;; an intercomputer channel's output: a word to the output register when the group's resume is set
(defun u1219-ic-send (cpu k)
  (declare (type u1219 cpu) (type (unsigned-byte 32) k))
  (when (and (u1219-chan-ic cpu k) (u1219-resume-p cpu k) (= (logand (u1219-ofull cpu) (u1219-bit k)) 0))
    (let ((kind (cond ((/= (logand (u1219-outam cpu) (u1219-bit k)) 0) 0)
                      ((/= (logand (u1219-efam cpu) (u1219-bit k)) 0) 1)
                      (t 2))))
      (declare (type (unsigned-byte 8) kind))
      (unless (= kind 2)
        (u1219-ic-hold cpu k (logior (wrap 18 (u1219-io-word cpu k kind 0)) (if (= kind 1) #x40000 0))))))
  nil)

;; W (bit 18: an external function) held in channel K's output register, the group's resume cleared
(defun u1219-ic-hold (cpu k w)
  (declare (type u1219 cpu) (type (unsigned-byte 32) k w))
  (setf (aref (u1219-oreg cpu) k) (wrap 18 w)
        (u1219-ofull cpu) (logior (u1219-ofull cpu) (u1219-bit k))
        (u1219-oefm cpu) (if (= (bit-at w 18) 1)
                             (logior (u1219-oefm cpu) (u1219-bit k))
                             (logand (u1219-oefm cpu) (lognot (u1219-bit k))))
        (u1219-resume cpu) (logand (u1219-resume cpu) (lognot (ash 1 (u1219-group k)))))
  nil)

(defun u1219-ic-word (cpu k)
  "the word that channel K holds for the other computer (bit 18: an external function), or +io-none+"
  (declare (type u1219 cpu) (type (unsigned-byte 32) k))
  (the (unsigned-byte 32)
       (if (and (< k 16) (/= (logand (u1219-ofull cpu) (u1219-bit k)) 0))
           (logior (aref (u1219-oreg cpu) k) (if (/= (logand (u1219-oefm cpu) (u1219-bit k)) 0) #x40000 0))
           +io-none+)))

(defun u1219-ic-resume (cpu k)
  "the other computer acknowledged channel K's word: the group's resume set"
  (declare (type u1219 cpu) (type (unsigned-byte 32) k))
  (setf (u1219-ofull cpu) (logand (u1219-ofull cpu) (lognot (u1219-bit k)))
        (u1219-resume cpu) (logior (u1219-resume cpu) (ash 1 (u1219-group k)))
        (u1219-ictd cpu) 0)
  nil)

(defun u1219-ic-link (a ka b kb)
  "the cable from A's output channel KA to B's input channel KB: one word, if A holds one and B acknowledges ->
   1, else 0"
  (declare (type u1219 a b) (type (unsigned-byte 32) ka kb))
  (let ((w (u1219-ic-word a ka)))
    (declare (type (unsigned-byte 32) w))
    (if (and (/= w +io-none+)
             (= 1 (if (= (bit-at w 18) 1)
                      (u1219-ext-interrupt b kb (wrap 18 w))
                      (u1219-input b kb (wrap 18 w)))))
        (progn (u1219-ic-resume a ka) (the (unsigned-byte 8) 1))
        (the (unsigned-byte 8) 0))))

;;; ---- the real-time clock -------------------------------------------------------------------

(defun u1219-rtc-tick (cpu)
  (declare (type u1219 cpu))
  (let* ((v (u1219-word cpu #o15)) (nv (wrap 18 (+ v 1))) (b (u1219-icbit cpu)))
    (declare (type (unsigned-byte 32) v nv b))
    (u1219-set-word cpu #o15 nv)
    (when (and (= nv 0) (= (u1219-rtcdisc cpu) 0))
      (setf (u1219-intp cpu) (logior (u1219-intp cpu) +int-rtcovf+)))
    (when (and (= (u1219-rtcen cpu) 1) (= nv (u1219-word cpu #o14)))
      (setf (u1219-intp cpu) (logior (u1219-intp cpu) +int-rtcmon+) (u1219-rtcen cpu) 0))
    (when (and (< b 18) (= (bit-at nv b) 1) (= (bit-at v b) 0) (/= (logand (u1219-resume cpu) 15) 15))
      (if (= (u1219-ictd cpu) 1)
          (setf (u1219-intp cpu) (logior (u1219-intp cpu) +int-ictime+) (u1219-ictd cpu) 0)
          (setf (u1219-ictd cpu) 1))))
  nil)

;; the counts due at the state's time: one each 1/1024 second
(defun u1219-rtc-update (cpu)
  (declare (type u1219 cpu))
  (let ((due (floor (* (u1219-us cpu) 1024) 1000000)))
    (declare (type (unsigned-byte 64) due))
    (loop while (< (u1219-rtcn cpu) due)
          do (setf (u1219-rtcn cpu) (+ (u1219-rtcn cpu) 1))
             (u1219-rtc-tick cpu)))
  nil)

;;; ---- the teletype on channel 0 -------------------------------------------------------------

(defun u1219-tty-out (cpu c)
  (declare (type u1219 cpu) (type (unsigned-byte 32) c) (ignore cpu))
  (host-write-char c)
  nil)

(defun u1219-tty-char (w)
  "the character that the teletype prints for word W, or 256 for none ([U1219-SE] io.rs to_tty_char)"
  (declare (type (unsigned-byte 32) w))
  (let ((c (logand w #o177)))
    (the (unsigned-byte 32)
         (cond ((or (= c 10) (= c 13)) c)
               ((< c 32) 256)
               ((<= c 95) c)
               ((<= c 123) (- c 32))
               (t 256)))))

(defun u1219-tty-print (cpu w)
  (declare (type u1219 cpu) (type (unsigned-byte 32) w))
  (let ((c (u1219-tty-char w)))
    (unless (= c 256) (u1219-tty-out cpu c)))
  nil)

(defun u1219-tty-type (cpu c)
  "a key typed: -> 1, or 0 when 256 keys wait"
  (declare (type u1219 cpu) (type (unsigned-byte 32) c))
  (if (>= (- (u1219-intl cpu) (u1219-inhd cpu)) 256)
      (the (unsigned-byte 8) 0)
      (progn
        (setf (aref (u1219-inq cpu) (logand (u1219-intl cpu) 255)) (logand c 255)
              (u1219-intl cpu) (wrap 32 (+ (u1219-intl cpu) 1)))
        (the (unsigned-byte 8) 1))))

(defun u1219-tape-feed (cpu f)
  "a frame of paper tape (6 bits) put in the reader: -> 1, or 0 when 4096 wait"
  (declare (type u1219 cpu) (type (unsigned-byte 32) f))
  (if (>= (- (u1219-tptl cpu) (u1219-tphd cpu)) 4096)
      (the (unsigned-byte 8) 0)
      (progn
        (setf (aref (u1219-tape cpu) (logand (u1219-tptl cpu) 4095)) (logand f #o77)
              (u1219-tptl cpu) (wrap 32 (+ (u1219-tptl cpu) 1)))
        (the (unsigned-byte 8) 1))))

;; an external function word to the teletype: its new mode, or a refusal
(defun u1219-tty-function (cpu w)
  (declare (type u1219 cpu) (type (unsigned-byte 32) w))
  (case w
    ((9 11) (setf (u1219-ttym cpu) 0))
    (25 (setf (u1219-ttym cpu) 1))
    (105 (setf (u1219-ttym cpu) 2))
    (t (setf (u1219-exc cpu) +exc-refused+ (u1219-refused cpu) +refused-function+ (u1219-bad cpu) w)))
  nil)

(defun u1219-tty-poll (cpu)
  "the teletype's requests: every external function word and output word, then one input word"
  (declare (type u1219 cpu))
  (loop
    (let ((w (u1219-ef-request cpu 0)))
      (declare (type (unsigned-byte 32) w))
      (when (= w +io-none+) (return))
      (u1219-tty-function cpu (wrap 18 w))
      (when (= (bit-at w 19) 1) (return))))
  (loop
    (let ((w (u1219-out-request cpu 0)))
      (declare (type (unsigned-byte 32) w))
      (when (= w +io-none+) (return))
      (u1219-tty-print cpu (wrap 18 w))
      (when (= (bit-at w 19) 1) (return))))
  (cond ((and (= (u1219-ttym cpu) 1) (/= (u1219-inhd cpu) (u1219-intl cpu)))
         (let* ((c (aref (u1219-inq cpu) (logand (u1219-inhd cpu) 255)))
                (v (if (and (>= c 97) (<= c 122)) (- c 32) c)))
           (declare (type (unsigned-byte 32) c v))
           (when (= (u1219-input cpu 0 v) 1)
             (setf (u1219-inhd cpu) (wrap 32 (+ (u1219-inhd cpu) 1)))
             (u1219-tty-print cpu v))))
        ((and (= (u1219-ttym cpu) 2) (/= (u1219-tphd cpu) (u1219-tptl cpu)))
         (when (= (u1219-input cpu 0 (aref (u1219-tape cpu) (logand (u1219-tphd cpu) 4095))) 1)
           (setf (u1219-tphd cpu) (wrap 32 (+ (u1219-tphd cpu) 1))))))
  nil)

;;; ---- the hooks of the devices -----------------------------------------------------------------

(defun u1219-devices (cpu)
  (declare (type u1219 cpu))
  (unless (u1219-chan-ic cpu 0) (u1219-tty-poll cpu))
  nil)

(defun u1219-dev-forced (cpu k w)
  (declare (type u1219 cpu) (type (unsigned-byte 32) k w))
  (when (= k 0)
    (if (= (bit-at w 18) 1) (u1219-tty-function cpu (wrap 18 w)) (u1219-tty-print cpu (wrap 18 w))))
  nil)

;;; ---- after each step -------------------------------------------------------------------------

(defun u1219-io-service (cpu)
  "the I/O section between two instructions: the clock, the intercomputer channels' words, the devices"
  (declare (type u1219 cpu))
  (u1219-rtc-update cpu)
  (loop for k of-type (unsigned-byte 32) from 15 downto 0
        do (u1219-ic-send cpu k))
  (u1219-devices cpu)
  nil)

;;; ---- the console -------------------------------------------------------------------------

(defun u1219-set-console (cpu autorec rtcdisc syncdisc icmask icbit)
  "the console's switches: AUTO RECOVERY, RTC DISC, EXT SYNC DISC (each 0 or 1), the channels with the
   intercomputer switch on (a bit each), the RTC bit wired to the resume circuit (18 or more: none)"
  (declare (type u1219 cpu) (type (unsigned-byte 32) autorec rtcdisc syncdisc icmask icbit))
  (setf (u1219-autorec cpu) (wrap 1 autorec) (u1219-rtcdisc cpu) (wrap 1 rtcdisc)
        (u1219-syncdisc cpu) (wrap 1 syncdisc) (u1219-icmask cpu) (wrap 16 icmask) (u1219-icbit cpu) (min icbit 18))
  nil)
