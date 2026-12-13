;;;; mpu.lisp - the SB16's MPU-401 in UART mode: MIDI out of the bytes a program writes, the commands' acknowledge.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Two ports at the MPU's base (330h by default; [SB16HW], Roland's MPU-401
;;;; as the SB16 has it, [86BOX] snd_mpu401.c): the data port (base + 0) and
;;;; the status (read) and command (write) port (base + 1). Status bit 7 is
;;;; clear while a byte waits to be read (DSR), bit 6 clear while the port
;;;; takes a byte (DRR: always here). The commands: FFh resets (out of UART
;;;; mode), 3Fh goes to UART mode; each is answered FEh on the data port
;;;; (the acknowledge), with the SB IRQ's MPU source (mixer 82h bit 2) until
;;;; it is read. In UART mode a byte written to the data port is a MIDI byte
;;;; out; the DSP's 38h writes one too. The intelligent mode's other commands
;;;; are acknowledged and refused once.
;;;;
;;;; MIDI out goes to the card's MIDI ring (SB-MIDI-COUNT, the last 256
;;;; bytes): no synthesizer takes it yet (the wavetable path of the audio
;;;; state, docs/audio.md, "Wavetable voices"), so it is counted and said
;;;; once. There is no MIDI in.

(in-package :dev.audio.sb16)

(defun midi-out (b v)
  "a MIDI byte V out"
  (declare (type sb b) (type u32 v))
  (setf (aref (sb-midi b) (logand (+ (sb-midi-head b) (sb-midi-n b)) 255)) (logand v #xFF)
        (sb-midi-count b) (+ (sb-midi-count b) 1))
  (if (< (sb-midi-n b) 256)
      (setf (sb-midi-n b) (+ (sb-midi-n b) 1))
      (setf (sb-midi-head b) (logand (+ (sb-midi-head b) 1) 255)))
  (sb-refuse b 4 0)
  nil)


(defun sb-mpu-read (b port)
  "a read of the MPU's port PORT (0 data, 1 status)"
  (declare (type sb b) (type u32 port))
  (if (= port 0)
      (if (> (sb-mpu-ack b) 0)
          (progn (setf (sb-mpu-ack b) (- (sb-mpu-ack b) 1))
                 (when (= (sb-mpu-ack b) 0) (setf (sb-irqmpu b) 0))
                 #xFE)
          #xFF)
      (logior (if (> (sb-mpu-ack b) 0) 0 #x80) #x3F)))

(defun sb-mpu-write (b port v)
  (declare (type sb b) (type u32 port v))
  (if (= port 0)
      (when (= (sb-mpu-uart b) 1) (midi-out b v))
      (let ((c (logand v #xFF)))
        (declare (type u32 c))
        (cond ((= c #xFF) (setf (sb-mpu-uart b) 0))
              ((= c #x3F) (setf (sb-mpu-uart b) 1))
              (t (sb-refuse b 3 c)))
        ;; in UART mode only the reset is answered *unverified*
        (when (or (= (sb-mpu-uart b) 0) (= c #x3F))
          (setf (sb-mpu-ack b) (min 4 (+ (sb-mpu-ack b) 1)) (sb-irqmpu b) 1))))
  nil)
