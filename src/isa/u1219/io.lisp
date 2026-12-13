;;;; io.lisp - the UNIVAC 1219's teletype on channel 0: the buffers of IN, OUT and EXF, the keys typed, the characters printed.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The I/O instructions ([PX3943] 1.2-4c.2b and 3, Table 1.2-14) give
;;;; a channel two buffer control words: the terminal address (P + 1, at
;;;; 040 + 2k for output and external functions, 060 + 2k for input) and
;;;; the current address (P + 2, at 041 + 2k and 061 + 2k). In the TAC
;;;; word bit 17 is the continuous data mode; in the current word bit 17
;;;; makes the address go down, bit 16 asks for the monitor interrupt;
;;;; bits 15-0 are the address. The I/O section moves one word for each
;;;; request of the device, writes the current address back modified
;;;; ([PX5010] "I/O Word Transfer Timing", sequence 3), and ends the
;;;; buffer at the terminal address.
;;;;
;;;; The word at the terminal address is moved too: the end is inclusive.
;;;; [PX3943]'s note says that the buffer ends "when the incremented ...
;;;; current address is equal to the terminal address", which would leave
;;;; it out; the machine's own PT BOOT ([U1219-SE] memory.rs: IN 0 with
;;;; both words 2, then SKPIIN, reads one character to 2) and [U1219-SE]
;;;; io.rs (memory[iacw..=tacw]) move it *(unverified on the machine)*.
;;;;
;;;; The device: a teletype, described as [U1219-SE] io.rs does. The
;;;; external function words: 9 and 11 put it in output, 25 in keyboard
;;;; input; 105 is the paper tape reader (refused: not described), any
;;;; other word is refused. An output word prints the character of its low
;;;; 7 bits: 10 and 13 as they are, 32 to 93 as they are, 94 and 95 (the
;;;; teletype's up and left arrows, written here as their ASCII codes ^ and
;;;; _), 96 to 123 as 64 to 91 (the teletype has no lower case); the rest
;;;; print nothing. A key typed (U1219-TTY-TYPE) goes, a to z made upper
;;;; case, to the input buffer of channel 0 when the teletype is in input
;;;; and input is active, one key after each instruction (U1219-TTY-POLL,
;;;; exec.lisp), and is printed back (the echo of io.rs). The buffers move
;;;; their words with no time (as [U1219-SE]; on the machine each robs a
;;;; memory cycle).
;;;;
;;;;   (u1219-tty-out cpu c)    one character to the console (HOST-WRITE-CHAR);
;;;;                            a machine or a test defines it again
;;;;   (u1219-tty-type cpu c)   a key typed: -> 1, or 0 when 256 wait
;;;;   (u1219-tty-poll cpu)     the next key to the input buffer, if any
;;;;   (u1219-tty-check cpu tac cur kind)  -> 0, or the refusal of a buffer
;;;;                            (KIND 0 output, 1 external function, 2 input)
;;;;   (u1219-tty-start cpu kind)  the buffer of KIND from its control words

(in-package :isa.u1219)

(declaim (notinline u1219-tty-out u1219-tty-poll))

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
  (declare (type u1219 cpu) (type (unsigned-byte 32) c))
  (if (>= (- (u1219-intl cpu) (u1219-inhd cpu)) 256)
      (the (unsigned-byte 8) 0)
      (progn
        (setf (aref (u1219-inq cpu) (logand (u1219-intl cpu) 255)) (logand c 255)
              (u1219-intl cpu) (wrap 32 (+ (u1219-intl cpu) 1)))
        (the (unsigned-byte 8) 1))))

;; the control words of channel 0: KIND 2 (input) at 060 and 061, else at 040 and 041
(defun u1219-tty-cw (kind)
  (declare (type (unsigned-byte 8) kind))
  (the (unsigned-byte 32) (if (= kind 2) #o60 #o40)))

;; the current address after word A: A + 1, or A - 1 when bit 17 of the current word is set
(defun u1219-tty-next (a cur)
  (declare (type (unsigned-byte 32) a cur))
  (the (unsigned-byte 32) (wrap 16 (if (= (bit-at cur 17) 1) (- (+ a #x10000) 1) (+ a 1)))))

(defun u1219-tty-function (w)
  "the teletype's mode after the external function word W (0 output, 1 input), or 256 + the refusal"
  (declare (type (unsigned-byte 32) w))
  (the (unsigned-byte 32)
       (case w
         ((9 11) 0)
         (25 1)
         (105 (+ 256 +refused-tape+))
         (t (+ 256 +refused-function+)))))

(defun u1219-tty-check (cpu tac cur kind)
  (declare (type u1219 cpu) (type (unsigned-byte 32) tac cur) (type (unsigned-byte 8) kind))
  (cond ((or (= (bit-at tac 17) 1) (= (bit-at cur 16) 1)) (the (unsigned-byte 8) +refused-io-mode+))
        ((= kind 1)
         ;; each function word of the buffer must be one the teletype knows
         (let ((a (wrap 16 cur)) (r 0) (n 0))
           (declare (type (unsigned-byte 32) a n) (type (unsigned-byte 8) r))
           (loop
             (let ((f (u1219-tty-function (u1219-word cpu a))))
               (when (>= f 256) (setq r (- f 256)) (return)))
             (when (or (= a (wrap 16 tac)) (>= n #xFFFF)) (return))
             (setq a (u1219-tty-next a cur) n (+ n 1)))
           r))
        (t (the (unsigned-byte 8) 0))))

(defun u1219-tty-start (cpu kind)
  (declare (type u1219 cpu) (type (unsigned-byte 8) kind))
  (let* ((cw (u1219-tty-cw kind))
         (tac (u1219-word cpu cw)) (cur (u1219-word cpu (+ cw 1))))
    (declare (type (unsigned-byte 32) cw tac cur))
    (if (= kind 2)
        (setf (u1219-ttyin cpu) 1)
        ;; output and the external functions: every word now, the current address written back past the last
        (let ((a (wrap 16 cur)) (n 0))
          (declare (type (unsigned-byte 32) a n))
          (loop
            (let ((w (u1219-word cpu a)))
              (if (= kind 0)
                  (u1219-tty-print cpu w)
                  (setf (u1219-ttym cpu) (u1219-tty-function w))))
            (when (or (= a (wrap 16 tac)) (>= n #xFFFF)) (return))
            (setq a (u1219-tty-next a cur) n (+ n 1)))
          (u1219-set-word cpu (+ cw 1) (logior (logand cur #o600000) (u1219-tty-next a cur))))))
  nil)

(defun u1219-tty-poll (cpu)
  (declare (type u1219 cpu))
  (when (and (= (u1219-ttyin cpu) 1) (= (u1219-ttym cpu) 1) (/= (u1219-inhd cpu) (u1219-intl cpu)))
    (let* ((c (aref (u1219-inq cpu) (logand (u1219-inhd cpu) 255)))
           (v (if (and (>= c 97) (<= c 122)) (- c 32) c))
           (tac (u1219-word cpu #o60)) (cur (u1219-word cpu #o61)) (a (wrap 16 cur)))
      (declare (type (unsigned-byte 32) c v tac cur a))
      (setf (u1219-inhd cpu) (wrap 32 (+ (u1219-inhd cpu) 1)))
      (u1219-set-word cpu a v)
      (u1219-tty-print cpu v)
      (u1219-set-word cpu #o61 (logior (logand cur #o600000) (u1219-tty-next a cur)))
      (when (= a (wrap 16 tac)) (setf (u1219-ttyin cpu) 0))))
  nil)
