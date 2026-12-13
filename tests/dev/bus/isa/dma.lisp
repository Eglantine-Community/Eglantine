;;;; dma.lisp - tests of the PC's 8237 pair (src/dev/bus/isa/dma.lisp): programmed by its ports as a driver does.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each case writes the ports as a DOS driver does ([8237A], [PCAT-TR]):
;;;; the mask, the flip-flop, the mode, the address and count low byte first,
;;;; the page, then the card's transfers. The cases: a byte channel's
;;;; addresses and its terminal count with auto-initialise (the count and
;;;; address reloaded, the status's TC bit, cleared by its read); a byte
;;;; buffer that crosses a 64 KiB boundary wraps to its page's start; a word
;;;; channel's address (the page's bit 0 ignored, the address x 2) and its
;;;; 128 KiB wrap; a channel without auto-initialise masked at its terminal
;;;; count; a write transfer to memory; the direction, the mask and the
;;;; cascade's mask refusing a transfer; the flip-flop's reads of the
;;;; current address and count.

(in-package :dev.bus.isa)

(declaim (type isadma *d*) (type u32 *fails*))
(defparameter *d* (make-isadma))
(defparameter *fails* 0)

(defun chk (what got want)
  (declare (type u64 got want))
  (host-write-string (if (= got want) "ok " "FAIL ")) (host-write-string what) (host-write-string ": ")
  (host-write-hex got 8)
  (unless (= got want)
    (host-write-string " want ") (host-write-hex want 8)
    (setq *fails* (+ *fails* 1)))
  (host-newline))

(defun pout (port v) (declare (type u32 port v)) (isadma-port-write *d* port v))
(defun pin (port) (declare (type u32 port)) (isadma-port-read *d* port))

(defun prog8 (ch mode addr count page)
  "byte channel CH programmed as a driver does: masked, the flip-flop cleared, the mode, address, count, page, unmasked"
  (declare (type u32 ch mode addr count page))
  (pout #x0A (logior 4 ch))
  (pout #x0C 0)
  (pout #x0B (logior mode ch))
  (pout (* 2 ch) (logand addr #xFF)) (pout (* 2 ch) (ash addr -8))
  (pout (+ 1 (* 2 ch)) (logand count #xFF)) (pout (+ 1 (* 2 ch)) (ash count -8))
  (pout (+ #x80 (case ch (0 7) (1 3) (2 1) (t 2))) page)
  (pout #x0A ch))

(defun prog16 (ch mode addr count page)
  "word channel CH (5-7) programmed on controller 2's ports"
  (declare (type u32 ch mode addr count page))
  (let ((c (- ch 4)))
    (declare (type u32 c))
    (pout #xD4 (logior 4 c))
    (pout #xD8 0)
    (pout #xD6 (logior mode c))
    (pout (+ #xC0 (* 4 c)) (logand addr #xFF)) (pout (+ #xC0 (* 4 c)) (ash addr -8))
    (pout (+ #xC2 (* 4 c)) (logand count #xFF)) (pout (+ #xC2 (* 4 c)) (ash count -8))
    (pout (+ #x80 (case ch (5 11) (6 9) (t 10))) page)
    (pout #xD4 c)))

(defun fill-mem (pa n)
  "N bytes at PA: each its address's low byte plus 1"
  (declare (type u32 pa n))
  (dotimes (k n) (dev-dma-write8 (+ pa k) (logand (+ pa k 1) #xFF))))

(defun main ()
  (isadma-reset *d*)
  (pout #x0D 0) (pout #xDA 0) (pout #xDE #xE)               ; master clears; controller 2's channels 5-7 masked, 4 not
  ;; ---- channel 1, single mode, read from memory, auto-initialise: 4 bytes at 12340h
  (fill-mem #x12340 4)
  (prog8 1 #x58 #x2340 3 #x01)
  (chk "ch1 address" (isadma-addr *d* 1) #x12340)
  (chk "ch1 byte 0" (isadma-read *d* 1) #x41)
  (chk "ch1 byte 1" (isadma-read *d* 1) #x42)
  (chk "ch1 byte 2" (isadma-read *d* 1) #x43)
  (chk "ch1 byte 3 with TC" (isadma-read *d* 1) (logior #x44 +isadma-tc+))
  (chk "ch1 auto-initialised: the address again" (isadma-addr *d* 1) #x12340)
  (chk "ch1 auto-initialised: the count again" (isadma-count *d* 1) 3)
  (chk "status: TC of channel 1" (logand (pin #x08) #xF) 2)
  (chk "status: TC cleared by the read" (logand (pin #x08) #xF) 0)
  (chk "ch1 again after the reload" (isadma-read *d* 1) #x41)
  ;; ---- the flip-flop: the current address and count, low byte first
  (pout #x0C 0)
  (chk "ch1 current address low" (pin #x02) #x41)
  (chk "ch1 current address high" (pin #x02) #x23)
  (chk "ch1 current count low" (pin #x03) 2)
  (chk "ch1 current count high" (pin #x03) 0)
  ;; ---- a byte buffer across a 64 KiB boundary wraps to its page's start
  (fill-mem #x1FFFE 2) (fill-mem #x10000 2)
  (prog8 3 #x48 #xFFFE 3 #x01)
  (chk "ch3 at 1FFFEh" (isadma-read *d* 3) #xFF)
  (chk "ch3 at 1FFFFh" (isadma-read *d* 3) #x00)
  (chk "ch3 wrapped to 10000h, not 20000h" (isadma-addr *d* 3) #x10000)
  (chk "ch3 at 10000h" (isadma-read *d* 3) #x01)
  (chk "ch3's last, TC" (isadma-read *d* 3) (logior #x02 +isadma-tc+))
  (chk "ch3 without auto-initialise: masked" (isadma-masked *d* 3) 1)
  (chk "ch3 masked: no transfer" (isadma-read *d* 3) +isadma-none+)
  (chk "mask bits at 0Fh: 3 again, 0 and 2 since the master clear" (logand (pin #x0F) #xF) #xD)
  ;; ---- a word channel: page 03h (bit 0 ignored), word address FFFFh -> 3FFFEh, then 20000h
  (fill-mem #x3FFFE 2) (fill-mem #x20000 2)
  (prog16 5 #x58 #xFFFF 1 #x03)
  (chk "ch5 address: the page's bits 7:1 x 128 KiB + the address x 2" (isadma-addr *d* 5) #x3FFFE)
  (chk "ch5 word at 3FFFEh" (isadma-read *d* 5) #x00FF)
  (chk "ch5 wrapped inside its 128 KiB page" (isadma-addr *d* 5) #x20000)
  (chk "ch5 word at 20000h, TC" (isadma-read *d* 5) (logior #x0201 +isadma-tc+))
  (chk "controller 2's status: TC of channel 5" (logand (pin #xD0) #xF) 2)
  ;; ---- a write transfer to memory; a read on it is refused
  (prog8 0 #x44 #x5000 1 #x00)
  (chk "ch0 read on a write channel: none" (isadma-read *d* 0) +isadma-none+)
  (chk "ch0 write" (isadma-write *d* 0 #xA5) 0)
  (chk "ch0 write, TC" (isadma-write *d* 0 #x5A) +isadma-tc+)
  (chk "ch0's bytes in memory" (logior (dev-dma-read8 #x5000) (ash (dev-dma-read8 #x5001) 8)) #x5AA5)
  ;; ---- controller 1 through the cascade: channel 4 masked stops channels 0-3
  (prog8 1 #x58 #x2340 3 #x01)
  (pout #xD4 4)
  (chk "ch1 with the cascade masked: none" (isadma-read *d* 1) +isadma-none+)
  (pout #xD4 0)
  (chk "ch1 with the cascade unmasked" (isadma-read *d* 1) #x41)
  (pout #x08 4)
  (chk "ch1 with controller 1 disabled: none" (isadma-read *d* 1) +isadma-none+)
  (pout #x08 0)
  ;; ---- the page registers' scratch bytes
  (pout #x84 #x5C)
  (chk "scratch page register 84h" (pin #x84) #x5C)
  (host-write-string (if (= *fails* 0) "PASS" "FAILED")) (host-newline))

(define-entry dma-main "main" () (main))
#-ctil (main)
