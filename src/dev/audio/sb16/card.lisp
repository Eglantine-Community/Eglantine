;;;; card.lisp - the Sound Blaster card: its ports from its base, its IRQ line, its time, its output.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The ports from the base 2x0h ([SB16HW]):
;;;;
;;;;   2x0h-2x3h  the FM: an OPL3's two banks (the Pro 2, the SB16); the first
;;;;              Pro's left OPL2 at 2x0h/2x1h (its right one, 2x2h/2x3h, is
;;;;              not described: said once)
;;;;   2x4h 2x5h  the mixer (mixer.lisp), from the Pro
;;;;   2x6h 2xAh 2xCh 2xEh 2xFh  the DSP (dsp.lisp)
;;;;   2x8h 2x9h  the FM as an OPL2 sees it: the first bank's address and
;;;;              data (every model)
;;;;
;;;; The machine maps 388h-38Bh to the FM too (SB-OPL), when no AdLib card is
;;;; there, and the SB16's MPU-401 at its own base (mpu.lisp).
;;;;
;;;; The machine gives its time to each access (NOW, in the units of the HZ
;;;; it gave SB-RESET): the DSP and the OPL make their samples up to it
;;;; first. The card's output (SB-TAKE) is the DSP's source and the OPL's,
;;;; each at the output's rate, through the mixer's gains.

(in-package :dev.audio.sb16)

(defun sb-reset (b version hz out interp)
  "the card of model VERSION (+SB-V1+ .. +SB-16+) at power-on: the machine's time counts HZ a second, the output is
   OUT frames a second by the rule INTERP. The card's place (SB-CARD) is the machine's to set"
  (declare (type sb b) (type u32 version out) (type u64 hz) (type u8 interp))
  (setf (sb-version b) version (sb-hz b) hz (sb-rate b) 0 (sb-tbase b) 0 (sb-tdone b) 0 (sb-frames b) 0
        (sb-inputs b) 0 (sb-reset-latch b) 0 (sb-rlast b) 0 (sb-mixidx b) 0 (sb-mpu-uart b) 0 (sb-mpu-ack b) 0
        (sb-irqmpu b) 0 (sb-midi-head b) 0 (sb-midi-n b) 0 (sb-midi-count b) 0 (sb-test b) 0)
  (opl-reset (sb-opl b) (if (>= version +sb-pro2+) 3 2) out interp)
  (aud-src-set (sb-dsp-src b) 22050 out interp)
  (mixer-defaults b)
  (dsp-reset b)
  (setf (sb-rn b) 0)
  nil)

(defun sb-catch-up (b dma now)
  "the DSP and the OPL brought to the machine's time NOW"
  (declare (type sb b) (type isadma dma) (type u64 now))
  (dsp-catch-up b dma now)
  (opl-catch-up (sb-opl b) (aud-clock-sample now (sb-hz b) +opl-rate+))
  nil)

(defun sb-port-p (b port)
  "1 when PORT is one of the card's (its 16 from the base)"
  (declare (type sb b) (type u32 port))
  (isa-card-hit (sb-card b) port 0 16))

(defun sb-mpu-p (b port base)
  "1 when PORT is the SB16's MPU-401 at BASE"
  (declare (type sb b) (type u32 port base))
  (if (and (= (sb-version b) +sb-16+) (= (isa-card-present (sb-card b)) 1) (>= port base) (<= port (+ base 1))) 1 0))

(defun sb-read (b dma port now)
  "a byte read at PORT"
  (declare (type sb b) (type isadma dma) (type u32 port) (type u64 now))
  (sb-catch-up b dma now)
  (let ((r (- port (isa-card-iobase (sb-card b)))) (new (if (= (sb-version b) +sb-16+) 1 0)))
    (declare (type u32 r new))
    (case r
      ((0 1 2 3) (if (or (>= (sb-version b) +sb-pro2+) (< r 2)) (opl-read (sb-opl b) r) #xFF))
      ((8 9) (opl-read (sb-opl b) (- r 8)))
      (5 (mixer-read b))
      (#xA (rq-get b))
      (#xC (if (= new 1) #x7F #x2A))
      (#xE (setf (sb-irq8 b) 0)
           (when (= new 0) (setf (sb-irq16 b) 0))
           (if (> (sb-rn b) 0) (if (= new 1) #xFF #xAA) (if (= new 1) #x7F #x2A)))
      (#xF (when (= new 1) (setf (sb-irq16 b) 0)) #xFF)
      (t #xFF))))

(defun sb-write (b dma port v now)
  "a byte V written at PORT"
  (declare (type sb b) (type isadma dma) (type u32 port v) (type u64 now))
  (sb-catch-up b dma now)
  (let ((r (- port (isa-card-iobase (sb-card b)))))
    (declare (type u32 r))
    (case r
      ((0 1 2 3)
       (if (or (>= (sb-version b) +sb-pro2+) (< r 2))
           (opl-write (sb-opl b) r v)
           (when (= (sb-version b) +sb-pro+) (sb-refuse b 6 r))))
      ((8 9) (opl-write (sb-opl b) (- r 8) v))
      (4 (setf (sb-mixidx b) (logand v #xFF)))
      (5 (mixer-write b v))
      (6 (let ((bit (logand v 1)))
           (declare (type u32 bit))
           (when (and (= (sb-reset-latch b) 1) (= bit 0)) (dsp-reset b))
           (setf (sb-reset-latch b) bit)))
      (#xC (dsp-write b dma now v))
      (t nil)))
  nil)

(defun sb-line (b)
  "the card's IRQ line: any of its sources pending"
  (declare (type sb b))
  (if (= (sb-irq-status b) 0) 0 1))

(defun sb-next (b now)
  "the machine's time units from NOW to the DSP's next IRQ, or #xFFFFFFFFFFFFFFFF"
  (declare (type sb b) (type u64 now))
  (let ((n (dsp-next b)))
    (declare (type u64 n))
    (if (or (= n #xFFFFFFFF) (= (sb-rate b) 0))
        #xFFFFFFFFFFFFFFFF
        (let ((at (+ (sb-tbase b) (ceiling (* (+ (sb-tdone b) n) (sb-hz b)) (sb-rate b)))))
          (declare (type u64 at))
          (if (> at now) (- at now) 1)))))

(defun sb-take (b side)
  "the card's next output frame's SIDE (0 left: the frame is taken; 1 right of the same frame)"
  (declare (type sb b) (type u32 side))
  (let ((d (aud-src-take (sb-dsp-src b) side)) (f (aud-src-take (opl-src (sb-opl b)) side)))
    (declare (type s32 d f))
    (aud-sat16 (+ (aud-q15 d (sb-gain b 0 side)) (aud-q15 f (sb-gain b 1 side))))))
