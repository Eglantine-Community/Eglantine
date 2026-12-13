;;;; hpet.lisp - an IA-PC HPET: capabilities, configuration, interrupt status, the main counter, three timers.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From [HPET] (IA-PC HPET Specification 1.0a): the general capabilities
;;;; and ID register at 000h (bits 63:32 the counter's period in fs, 31:16
;;;; the vendor, 15 legacy replacement capable, 13 the counter 64 bits,
;;;; 12:8 the last timer, 7:0 the revision), the general configuration at
;;;; 010h (bit 0 the counter runs, bit 1 legacy replacement: timer 0 on
;;;; IRQ0 and timer 1 on IRQ8), the general interrupt status at 020h (a
;;;; level-triggered timer's bit, cleared by a 1 written), the main counter
;;;; at 0F0h, and timer N's configuration and capabilities at 100h + 20h N
;;;; (bit 1 level triggered, 2 enabled, 3 periodic, 4 periodic capable, 5
;;;; 64-bit capable, 6 the next comparator write sets the accumulator, 8
;;;; 32-bit mode, 13:9 the I/O APIC input, 63:32 the inputs it may use),
;;;; its comparator at 108h + 20h N. Values of QEMU's model ([QEMU-Q35] runs
;;;; *unverified*): a period of 10 ns (100 MHz), vendor 8086h, three timers,
;;;; each routable to inputs 20-23, periodic only timer 0.
;;;;
;;;; The counter is the machine's time: HPET-ADVANCE takes NOW in 100 MHz
;;;; ticks. A timer in 32-bit mode (bit 8, as Linux sets it) matches the
;;;; counter's low 32 bits: its comparator is kept as the counter value of
;;;; the next match. FSB (MSI) delivery is refused by name.

(in-package :dev.timer.hpet)

(defconstant +hpet-hz+ 100000000)
(defconstant +rf-fsb+ 0)
(defconstant +route-cap+ #x00F00000)

(defstruct (hpet (:include dev) (:conc-name hpet-))
  (conf 0 :type u64)
  (isr 0 :type u64)
  (base 0 :type u64)          ; the counter's value at START (or while stopped)
  (start 0 :type u64)
  (now 0 :type u64)
  (tconf (make-array 3 :element-type 'u64 :initial-element 0) :type (simple-array u64 (3)))
  (cmp (make-array 3 :element-type 'u64 :initial-element #xFFFFFFFFFFFFFFFF) :type (simple-array u64 (3)))
  (period (make-array 3 :element-type 'u64 :initial-element 0) :type (simple-array u64 (3)))
  (armed (make-array 3 :element-type 'u8 :initial-element 0) :type (simple-array u8 (3)))
  (fired 0 :type u32))        ; edge-triggered timers that fired since HPET-TAKE-FIRED, a bit each

(defun hpet-reset (h)
  (declare (type hpet h))
  (setf (hpet-conf h) 0 (hpet-isr h) 0 (hpet-base h) 0 (hpet-start h) 0 (hpet-now h) 0 (hpet-fired h) 0)
  (dotimes (n 3)
    (setf (aref (hpet-tconf h) n) (logior (ash +route-cap+ 32) #x20 (if (= n 0) #x10 0))
          (aref (hpet-cmp h) n) #xFFFFFFFFFFFFFFFF (aref (hpet-period h) n) 0 (aref (hpet-armed h) n) 0))
  nil)

(defun running-p (h) (declare (type hpet h)) (logbitp 0 (hpet-conf h)))
(defun hpet-legacy-p (h) (declare (type hpet h)) (logbitp 1 (hpet-conf h)))

(defun counter (h)
  (declare (type hpet h))
  (if (running-p h) (wrap 64 (+ (hpet-base h) (- (hpet-now h) (hpet-start h)))) (hpet-base h)))

(defun due32 (h v)
  "a 32-bit timer's comparator V as the counter value it next matches: the low 32 bits equal V, at the counter
   or after"
  (declare (type hpet h) (type u64 v))
  (let* ((c (counter h)) (d (+ (- c (wrap 32 c)) (wrap 32 v))))
    (declare (type u64 c d))
    (if (< d c) (+ d #x100000000) d)))

(defun hpet-route (h n)
  "timer N's I/O APIC input"
  (declare (type hpet h) (type u32 n))
  (ldb (byte 5 9) (aref (hpet-tconf h) n)))

(defun hpet-advance (h now)
  "the counter at NOW (100 MHz ticks): the timers whose comparator it passed fire"
  (declare (type hpet h) (type u64 now))
  (when (> now (hpet-now h)) (setf (hpet-now h) now))
  (when (running-p h)
    (let ((c (counter h)))
      (declare (type u64 c))
      (dotimes (n 3)
        (let ((tc (aref (hpet-tconf h) n)))
          (declare (type u64 tc))
          (when (and (= (aref (hpet-armed h) n) 1) (>= c (aref (hpet-cmp h) n)))
            (if (and (logbitp 3 tc) (> (aref (hpet-period h) n) 0))
                (let ((p (aref (hpet-period h) n)))
                  (declare (type u64 p))
                  (setf (aref (hpet-cmp h) n) (+ (aref (hpet-cmp h) n) (* p (+ 1 (floor (- c (aref (hpet-cmp h) n)) p))))))
                (setf (aref (hpet-armed h) n) 0))
            (when (logbitp 2 tc)
              (if (logbitp 1 tc)
                  (setf (hpet-isr h) (logior (hpet-isr h) (ash 1 n)))
                  (setf (hpet-fired h) (logior (hpet-fired h) (ash 1 n))))))))))
  nil)

(defun hpet-next-event (h)
  "ticks from the last NOW to the next comparator match, or #xFFFFFFFF"
  (declare (type hpet h))
  (let ((r #xFFFFFFFF) (c (counter h)))
    (declare (type u64 r c))
    (when (running-p h)
      (dotimes (n 3)
        (when (and (= (aref (hpet-armed h) n) 1) (logbitp 2 (aref (hpet-tconf h) n)))
          (setq r (min r (if (> (aref (hpet-cmp h) n) c) (- (aref (hpet-cmp h) n) c) 1))))))
    r))

(defun hpet-take-fired (h)
  "the edge-triggered timers that fired since the last call, a bit each"
  (declare (type hpet h))
  (prog1 (hpet-fired h) (setf (hpet-fired h) 0)))

(defun hpet-levels (h)
  "the level-triggered timers asserted (their status bits)"
  (declare (type hpet h))
  (logand (hpet-isr h) 7))

(defun reg64 (h r)
  "the 64-bit register at byte offset R (a multiple of 8)"
  (declare (type hpet h) (type u32 r))
  (cond ((= r #x000) (logior (ash 10000000 32) (ash #x8086 16) #x8000 #x2000 #x200 1))
        ((= r #x010) (hpet-conf h))
        ((= r #x020) (hpet-isr h))
        ((= r #x0F0) (counter h))
        ((and (>= r #x100) (< r #x160))
         (let ((n (floor (- r #x100) #x20)) (k (logand r #x18)))
           (declare (type u32 n k))
           (case k
             (0 (aref (hpet-tconf h) n))
             (8 (if (logbitp 8 (aref (hpet-tconf h) n)) (wrap 32 (aref (hpet-cmp h) n)) (aref (hpet-cmp h) n)))
             (otherwise 0))))
        (t 0)))

(defun hpet-read (h off size)
  "SIZE (4 or 8) bytes at byte offset OFF"
  (declare (type hpet h) (type u32 off size))
  (let ((v (reg64 h (logand off #xFF8))))
    (declare (type u64 v))
    (if (= size 8) v (ldb (byte 32 (* 8 (logand off 4))) v))))

(defun write64 (h r v)
  (declare (type hpet h) (type u32 r) (type u64 v))
  (cond ((= r #x010)
         (let ((was (running-p h)))
           (when (and was (not (logbitp 0 v))) (setf (hpet-base h) (counter h)))
           (when (and (not was) (logbitp 0 v)) (setf (hpet-start h) (hpet-now h)))
           (setf (hpet-conf h) (logand v 3))))
        ((= r #x020) (setf (hpet-isr h) (logand (hpet-isr h) (lognot v))))
        ((= r #x0F0) (setf (hpet-base h) v (hpet-start h) (hpet-now h)))
        ((and (>= r #x100) (< r #x160))
         (let ((n (floor (- r #x100) #x20)) (k (logand r #x18)))
           (declare (type u32 n k))
           (case k
             (0 (when (logbitp 14 v) (dev-refuse h +rf-fsb+ "hpet: FSB (MSI) delivery of timer " (udec n) " is not described"))
                (let ((was32 (logbitp 8 (aref (hpet-tconf h) n))))
                  (setf (aref (hpet-tconf h) n)
                        (logior (logand (aref (hpet-tconf h) n) (lognot #x3F4E)) (logand v (if (= n 0) #x3F4E #x3F46))))
                  ;; into 32-bit mode: the comparator and the period lose their high halves
                  (when (and (not was32) (logbitp 8 v))
                    (setf (aref (hpet-cmp h) n) (due32 h (aref (hpet-cmp h) n))
                          (aref (hpet-period h) n) (wrap 32 (aref (hpet-period h) n))))))
             (8 (let* ((tc (aref (hpet-tconf h) n)) (v (if (logbitp 8 tc) (wrap 32 v) v)))
                  (declare (type u64 tc v))
                  ;; periodic: the value is the period, and the comparator too when bit 6 says so or the timer
                  ;; was not running; one-shot: the comparator
                  (if (and (logbitp 3 tc) (not (logbitp 6 tc)) (= (aref (hpet-armed h) n) 1))
                      (setf (aref (hpet-period h) n) v)
                      (setf (aref (hpet-cmp h) n) (if (logbitp 8 tc) (due32 h v) v)
                            (aref (hpet-period h) n) (if (logbitp 3 tc) v 0)))
                  (setf (aref (hpet-armed h) n) 1
                        (aref (hpet-tconf h) n) (logand (aref (hpet-tconf h) n) (lognot #x40)))))
             (otherwise nil))))
        (t nil))
  nil)

(defun hpet-write (h off size v)
  "SIZE (4 or 8) bytes at byte offset OFF written V"
  (declare (type hpet h) (type u32 off size) (type u64 v))
  (let ((r (logand off #xFF8)))
    (declare (type u32 r))
    (if (= size 8)
        (write64 h r v)
        (let* ((old (if (= r #x020) 0 (reg64 h r))) (sh (* 8 (logand off 4))))
          (declare (type u64 old) (type u32 sh))
          (write64 h r (dpb (logand v #xFFFFFFFF) (byte 32 sh) old)))))
  nil)
