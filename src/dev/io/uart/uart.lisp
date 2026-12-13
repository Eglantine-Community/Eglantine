;;;; uart.lisp - a 16550 UART: the divisor latch, IER, IIR and FCR, LCR, MCR with loopback, LSR, MSR, the scratch register.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From [PC16550D] (National Semiconductor's PC16550D datasheet): eight
;;;; registers at offsets 0-7, the divisor latch at 0 and 1 while LCR's
;;;; DLAB (bit 7) is set. A byte written to THR is sent at once: the machine
;;;; takes it (UART-TAKE-SENT) and writes it to its console, and THR and the
;;;; shift register are empty again (LSR's THRE and TEMT always set). The
;;;; received data comes from the machine (UART-RECEIVE) into a FIFO of 16.
;;;;
;;;; The interrupt (UART-LINE: its INTR, with MCR's OUT2 gating it as a PC
;;;; does) has IIR's priorities: receiver line status (not raised: no error
;;;; is modelled), received data available, THR empty (cleared by an IIR
;;;; read that reports it, or a THR write), modem status. Loopback (MCR bit 4)
;;;; sends THR back to the receiver and MCR's outputs to MSR's inputs.

(in-package :dev.io.uart)

(defstruct (uart (:include dev) (:conc-name uart-))
  (ier 0 :type u8) (lcr 0 :type u8) (mcr 0 :type u8) (scr 0 :type u8) (fcr 0 :type u8)
  (dll 0 :type u8) (dlm 0 :type u8)
  (thri 0 :type u8)           ; 1: the THR-empty interrupt is pending
  (sent 0 :type u32)          ; the byte sent + 256, 0 for none (the machine takes it)
  (rx (make-array 16 :element-type 'u8 :initial-element 0) :type (simple-array u8 (16)))
  (rxn 0 :type u32) (rxh 0 :type u32)
  (chars 0 :type u64))        ; bytes sent

(defun uart-reset (u)
  (declare (type uart u))
  (setf (uart-ier u) 0 (uart-lcr u) 0 (uart-mcr u) 0 (uart-scr u) 0 (uart-fcr u) 0 (uart-dll u) 12 (uart-dlm u) 0
        (uart-thri u) 0 (uart-sent u) 0 (uart-rxn u) 0 (uart-rxh u) 0)
  nil)

(defun uart-receive (u b)
  "byte B arrives on the receive line -> 1, or 0 when the FIFO is full (the byte is lost: an overrun)"
  (declare (type uart u) (type u32 b))
  (if (>= (uart-rxn u) 16)
      0
      (progn (setf (aref (uart-rx u) (logand (+ (uart-rxh u) (uart-rxn u)) 15)) (wrap 8 b)
                   (uart-rxn u) (+ (uart-rxn u) 1))
             1)))

(defun uart-take-sent (u)
  "the byte last sent -> it + 256, or 0 when none is waiting"
  (declare (type uart u))
  (prog1 (uart-sent u) (setf (uart-sent u) 0)))

(defun iir (u)
  "IIR's interrupt identification: 1 none, 4 received data, 2 THR empty, 0 modem status"
  (declare (type uart u))
  (cond ((and (logbitp 0 (uart-ier u)) (> (uart-rxn u) 0)) 4)
        ((and (logbitp 1 (uart-ier u)) (= (uart-thri u) 1)) 2)
        (t 1)))

(defun uart-line (u)
  "INTR as the PC's board gates it by OUT2 (MCR bit 3)"
  (declare (type uart u))
  (if (and (/= (iir u) 1) (logbitp 3 (uart-mcr u))) 1 0))

(defun msr (u)
  "MSR: in loopback the outputs DTR, RTS, OUT1, OUT2 as DSR, CTS, RI, DCD; else CTS, DSR and DCD set"
  (declare (type uart u))
  (if (logbitp 4 (uart-mcr u))
      (let ((m (uart-mcr u)))
        (declare (type u32 m))
        (logior (ash (logand m 1) 5) (ash (logand m 2) 3) (ash (logand m 4) 4) (ash (logand m 8) 4)))
      #xB0))

(defun uart-read (u off)
  "the register at offset OFF (0-7)"
  (declare (type uart u) (type u32 off))
  (let ((dlab (logbitp 7 (uart-lcr u))))
    (case off
      (0 (if dlab
             (uart-dll u)
             (if (= (uart-rxn u) 0)
                 0
                 (prog1 (aref (uart-rx u) (uart-rxh u))
                   (setf (uart-rxh u) (logand (+ (uart-rxh u) 1) 15) (uart-rxn u) (- (uart-rxn u) 1))))))
      (1 (if dlab (uart-dlm u) (uart-ier u)))
      (2 (let ((id (iir u)))
           (declare (type u32 id))
           (when (= id 2) (setf (uart-thri u) 0))
           (logior id (if (logbitp 0 (uart-fcr u)) #xC0 0))))
      (3 (uart-lcr u))
      (4 (uart-mcr u))
      (5 (logior #x60 (if (> (uart-rxn u) 0) 1 0)))
      (6 (msr u))
      (otherwise (uart-scr u)))))

(defun uart-write (u off v)
  "the register at offset OFF (0-7) written V"
  (declare (type uart u) (type u32 off v))
  (let ((dlab (logbitp 7 (uart-lcr u))) (b (wrap 8 v)))
    (declare (type u8 b))
    (case off
      (0 (if dlab
             (setf (uart-dll u) b)
             (progn
               (if (logbitp 4 (uart-mcr u))
                   (uart-receive u b)
                   (setf (uart-sent u) (+ b 256) (uart-chars u) (+ (uart-chars u) 1)))
               (setf (uart-thri u) 1))))
      (1 (if dlab
             (setf (uart-dlm u) b)
             (progn
               ;; enabling the THR-empty interrupt with THR empty raises it ([PC16550D], IER)
               (when (and (logbitp 1 b) (not (logbitp 1 (uart-ier u)))) (setf (uart-thri u) 1))
               (setf (uart-ier u) (logand b 15)))))
      (2 (setf (uart-fcr u) b)
         (when (logbitp 1 b) (setf (uart-rxn u) 0 (uart-rxh u) 0)))
      (3 (setf (uart-lcr u) b))
      (4 (setf (uart-mcr u) (logand b #x1F)))
      (7 (setf (uart-scr u) b))
      (otherwise nil)))
  nil)
