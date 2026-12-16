;;;; state.lisp - the AGC Block II state: the central registers, B, the banks, erasable and fixed memory, the channels.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A word is 15 bits: a sign (bit 14 here; the manuals count from 1 and
;;;; call it bit 15) and 14 bits of magnitude, in ones' complement, so +0 is
;;;; 00000 and -0 is 77777 ([E2052] 1-1, 1-17). A and Q have 16 bits: a word
;;;; read into them copies its sign into bit 15 (S2), and S2 /= S1 is an
;;;; overflow, 01 positive and 10 negative ([E2052] 1-18). A 16-bit value
;;;; stored into 15 bits is "overflow-corrected": bit 15 becomes the sign
;;;; and bit 14 is dropped ([M9] "the prime indicates overflow correction").
;;;; Each value here is the 16 bits of the write lines: a 15-bit word W
;;;; reads as (EXT16 W), and a store keeps (CORRECT V).
;;;;
;;;; The registers that have addresses ([M9] p.3 to p.6):
;;;;
;;;;   0 A    16 bits
;;;;   1 L    15 bits: "RL reads L1-14,16,16", so a read is always corrected
;;;;          ([M9] p.31); L is kept corrected when it is written
;;;;   2 Q    16 bits
;;;;   3 EB   the erasable bank, bits 10-8 (EB "000 0EE E00 000 000")
;;;;   4 FB   the fixed bank, bits 14-10 (FB "FFF FF0 000 000 000")
;;;;   5 Z    the address of the next fetch, 16 bits; bits 11-0 address memory
;;;;   6 BB   both banks: FB's bits and EB's bank in bits 2-0. It is not
;;;;          stored: a write to it writes EB and FB ([M9] p.6)
;;;;   7      no storage, reads as +0 ([M9] p.19)
;;;;
;;;; The registers without an address:
;;;;
;;;;   b        the next instruction, already fetched: each sequence ends
;;;;            with the fetch of the next word (RAD WB in [M9]'s pulses),
;;;;            and INDEX ends with a sum in its place
;;;;   s        the address that B came from (the instruction's I): core's pc
;;;;   raw      1 when B came from a fetch, 0 when it is an INDEX sum or the
;;;;            word of RESUME: "the pseudo-codes are found only when a word
;;;;            is fetched" ([M9] p.31, [E2052] 1-30)
;;;;   fetched  1 when the instruction that ran gave B itself (TC, INDEX,
;;;;            RESUME, a RUPT): the step then does not fetch
;;;;   ext      the extracode switch (EXTEND)
;;;;   inhint   1 after INHINT until RELINT
;;;;   irupt    1 in an interrupt, until RESUME ([M9] p.21)
;;;;   feb      channel 7: the fixed extension (superbank) bits, bits 6-4
;;;;   mct      the memory cycle times that ran (1 MCT = 11.7 us, [AGCIS32] 32-4)
;;;;
;;;; Memory ([M9] p.4 to p.6, figures 1 and 2), by the 12-bit address S:
;;;;
;;;;   0000-1377  unswitched erasable (banks E0, E1, E2)
;;;;   1400-1777  switched erasable: the bank in EB, 8 banks of 400 (octal) words
;;;;   2000-3777  switched fixed: the bank in FB; FB 30-37 with the superbank
;;;;              bit (channel 7, bit 6) select banks 40-47
;;;;   4000-7777  fixed-fixed: banks 2 and 3
;;;;
;;;; Fixed banks 00-43 exist (36 banks of 2000 octal words). A read of a bank
;;;; 44-47 raises :absent. A write to fixed memory changes nothing.
;;;; The editing registers 0020-0023 change a word as it is written ([M9] p.6
;;;; figure 3, p.32 "WG"): CYR, SR, CYL, EDOP.
;;;;
;;;; The channels (a third address space, 9 bits): 1 is L, 2 is Q, 7 is FEB.
;;;; The others are call effects (AGC-CH-IN, AGC-CH-OUT). The reference keeps
;;;; them in CHAN, and a machine defines AGC-CHANNEL-INPUT and
;;;; AGC-CHANNEL-OUTPUT again. The counters 0024-0057 are words of erasable
;;;; memory here: their increments (PINC, MINC ...) and interrupts are a part
;;;; of a machine.

(in-package :isa.agc)

(defconstant +fixed-banks+ 36)

(defstruct (agc (:conc-name agc-))
  (a 0 :type (unsigned-byte 16))
  (l 0 :type (unsigned-byte 16))
  (q 0 :type (unsigned-byte 16))
  (eb 0 :type (unsigned-byte 16))
  (fb 0 :type (unsigned-byte 16))
  (z 0 :type (unsigned-byte 16))
  (b 0 :type (unsigned-byte 16))
  (s 0 :type (unsigned-byte 16))
  (raw 1 :type (unsigned-byte 8))
  (fetched 0 :type (unsigned-byte 8))
  (ext 0 :type (unsigned-byte 8))
  (inhint 0 :type (unsigned-byte 8))
  (irupt 0 :type (unsigned-byte 8))
  (feb 0 :type (unsigned-byte 16))
  (e (make-array 2048 :element-type '(unsigned-byte 16) :initial-element 0)
   :type (simple-array (unsigned-byte 16) (2048)))
  (f (make-array 36864 :element-type '(unsigned-byte 16) :initial-element 0)
   :type (simple-array (unsigned-byte 16) (36864)))
  (chan (make-array 512 :element-type '(unsigned-byte 16) :initial-element 0)
   :type (simple-array (unsigned-byte 16) (512)))
  (mct 0 :type (unsigned-byte 64))
  (exc 0 :type (unsigned-byte 8))
  (bad 0 :type (unsigned-byte 16)))

;; The decoded word is 17 bits: RAW, EXT, then the 15 bits of B (ops.lisp)
(defisa agc :width 17 :endian :big :state agc
  :doc "Apollo Guidance Computer, Block II: RAW, the extracode switch and the 15-bit word")

;;; the interrupt's save words ([M9] p.4 figure 1, p.21)
(defconstant +zrupt+ #o15)
(defconstant +brupt+ #o17)

;;; pending exceptions (agc-exc)
(defconstant +exc-none+ 0)
(defconstant +exc-absent+ 1)      ; a read of fixed bank 44 to 47, which does not exist
(defconstant +exc-undefined+ 2)   ; DV with |divisor| < |dividend|: "total nonsense" ([E2052] 1-37)

(defexceptions agc :place (agc-exc cpu)
  :record ((:address (agc-bad cpu) 16))
  :kinds ((:absent +exc-absent+) (:undefined +exc-undefined+)))

(defregs agc
  (a :width 16 :slot agc-a)
  (l :width 15 :storage 16 :slot agc-l)
  (q :width 16 :slot agc-q)
  (eb :width 15 :storage 16 :slot agc-eb)
  (fb :width 15 :storage 16 :slot agc-fb)
  (z :width 16 :slot agc-z))

(defcontrol agc :pc (agc-s cpu) :npc (agc-z cpu) :addr-width 16 :insn-bytes 1 :rel-base :pc)

;;; ---- the words -------------------------------------------------------------------------------

(declaim (inline ext16 correct))

(defun ext16 (w)
  "the 15-bit word W as 16 bits: its sign copied into bit 15"
  (declare (type (unsigned-byte 16) w))
  (let ((x (logand w #x7FFF)))
    (the (unsigned-byte 16) (logior x (ash (bit-at x 14) 15)))))

(defun correct (v)
  "the 16-bit V overflow-corrected to 15 bits: bit 15 is the sign, bit 14 is dropped"
  (declare (type (unsigned-byte 16) v))
  (the (unsigned-byte 16) (logior (ash (bit-at v 15) 14) (logand v #x3FFF))))

;;; ---- memory ----------------------------------------------------------------------------------

(defun agc-erasable-index (cpu k)
  "the index in E of the erasable address K (0010 to 1777)"
  (declare (type agc cpu) (type (unsigned-byte 16) k))
  (the (unsigned-byte 16)
       (if (< k #o1400)
           k
           (+ (* (ldb (byte 3 8) (agc-eb cpu)) 256) (- k #o1400)))))

(defun agc-fixed-bank (cpu k)
  "the fixed bank of the address K (2000 to 7777): FB with the superbank bit, or 2 or 3"
  (declare (type agc cpu) (type (unsigned-byte 16) k))
  (the (unsigned-byte 16)
       (cond ((>= k #o6000) 3)
             ((>= k #o4000) 2)
             (t (let ((bank (ldb (byte 5 10) (agc-fb cpu))))
                  (if (and (>= bank #o30) (= (bit-at (agc-feb cpu) 6) 1))
                      (+ bank 8)
                      bank))))))

(defun agc-read (cpu k)
  "the 16 bits of the address K (12 bits): a register, erasable or fixed memory"
  (declare (type agc cpu) (type (unsigned-byte 16) k))
  (the (unsigned-byte 16)
       (case k
         (0 (agc-a cpu))
         (1 (ext16 (agc-l cpu)))
         (2 (agc-q cpu))
         (3 (ext16 (agc-eb cpu)))
         (4 (ext16 (agc-fb cpu)))
         (5 (agc-z cpu))
         (6 (ext16 (logior (logand (agc-fb cpu) #o76000) (ldb (byte 3 8) (agc-eb cpu)))))
         (7 0)
         (t (if (< k #o2000)
                (ext16 (aref (agc-e cpu) (agc-erasable-index cpu k)))
                (let ((bank (agc-fixed-bank cpu k)))
                  (if (>= bank +fixed-banks+)
                      (progn (with-isa (agc) (raise :absent :address k)) 0)
                      (ext16 (aref (agc-f cpu) (+ (* bank 1024) (logand k #o1777)))))))))))

(defun agc-edit (k w)
  "the 15-bit word W as the editing register K (0020 to 0023) stores it ([M9] figure 3)"
  (declare (type (unsigned-byte 16) k w))
  (the (unsigned-byte 16)
       (case k
         (#o20 (logior (ash w -1) (ash (logand w 1) 14)))             ; CYR: cycle right
         (#o21 (logior (ash w -1) (logand w #x4000)))                 ; SR: shift right, sign kept
         (#o22 (logior (logand (ash w 1) #x7FFF) (ash w -14)))        ; CYL: cycle left
         (t (logand (ash w -7) #x7F)))))                              ; EDOP: bits 13-7 to 6-0

(defun agc-write (cpu k v)
  "write the 16 bits V to the address K: a register keeps its own width, memory the corrected word"
  (declare (type agc cpu) (type (unsigned-byte 16) k v))
  (case k
    (0 (setf (agc-a cpu) v))
    (1 (setf (agc-l cpu) (correct v)))
    (2 (setf (agc-q cpu) v))
    (3 (setf (agc-eb cpu) (logand (correct v) #o3400)))
    (4 (setf (agc-fb cpu) (logand (correct v) #o76000)))
    (5 (setf (agc-z cpu) v))
    (6 (let ((w (correct v)))
         (setf (agc-fb cpu) (logand w #o76000)
               (agc-eb cpu) (ash (logand w 7) 8))))
    (7 nil)
    (t (when (< k #o2000)
         (let ((w (correct v)))
           (setf (aref (agc-e cpu) (agc-erasable-index cpu k))
                 (if (and (>= k #o20) (<= k #o23)) (agc-edit k w) w))))))
  nil)

;;; ---- the channels ----------------------------------------------------------------------------

(declaim (notinline agc-channel-input agc-channel-output))

(defun agc-channel-input (cpu kc)
  "the 15-bit word of channel KC (not 1, 2 or 7): the reference reads CHAN"
  (declare (type agc cpu) (type (unsigned-byte 16) kc))
  (the (unsigned-byte 16) (aref (agc-chan cpu) kc)))

(defun agc-channel-output (cpu kc w)
  "write the 15-bit word W to channel KC (not 1, 2 or 7): the reference writes CHAN"
  (declare (type agc cpu) (type (unsigned-byte 16) kc w))
  (setf (aref (agc-chan cpu) kc) w)
  nil)

(defcall agc-ch-in (cpu agc) ((kc u16)) u16
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "The word of an I/O channel (READ, RAND, WAND, ROR, WOR, RXOR)")
  (agc-channel-input cpu kc))

(defcall agc-ch-out (cpu agc) ((kc u16) (w u16)) nil
  (:memory nil :channels (:read nil :write (chan)) :blocking nil :registers nil :flags nil :end-block nil
   :doc "A word to an I/O channel (WRITE, WAND, WOR)")
  (agc-channel-output cpu kc w))

(defun agc-read-channel (cpu kc)
  "the 16 bits that RCH puts on the write lines: channel bits 1-14,16,16 ([M9] p.31)"
  (declare (type agc cpu) (type (unsigned-byte 16) kc))
  (the (unsigned-byte 16)
       (case kc
         (1 (ext16 (agc-l cpu)))
         (2 (ext16 (correct (agc-q cpu))))
         (7 (agc-feb cpu))
         (t (ext16 (agc-ch-in cpu kc))))))

(defun agc-write-channel (cpu kc v)
  "WCH: the write lines 1-14 and 16 of V to channel KC ([M9] p.32)"
  (declare (type agc cpu) (type (unsigned-byte 16) kc v))
  (let ((w (correct v)))
    (case kc
      (1 (setf (agc-l cpu) w))
      (2 (setf (agc-q cpu) (ext16 w)))
      (7 (setf (agc-feb cpu) (logand w #o160)))
      (t (agc-ch-out cpu kc w))))
  nil)

;;; ---- for tests and machines ------------------------------------------------------------------

(defun agc-peek (cpu k)
  "the 15-bit word at the address K, as the CPU reads it now"
  (declare (type agc cpu) (type (unsigned-byte 16) k))
  (the (unsigned-byte 16) (correct (agc-read cpu k))))

(defun agc-poke (cpu bank k w)
  "a loader: the 15-bit word W at the address K; for 2000-3777, in fixed bank BANK"
  (declare (type agc cpu) (type (unsigned-byte 16) bank k w))
  (if (< k #o2000)
      (setf (aref (agc-e cpu) (agc-erasable-index cpu k)) (logand w #x7FFF))
      (let ((fb (cond ((>= k #o6000) 3) ((>= k #o4000) 2) (t bank))))
        (setf (aref (agc-f cpu) (+ (* fb 1024) (logand k #o1777))) (logand w #x7FFF))))
  nil)
