;;;; pad.lisp - the NES's two controller ports: the standard controller's shift register, its strobe.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [NESDEV] "Standard controller", "Controller reading". A write to $4016
;;;; sets the strobe (bit 0) for both ports, which the 2A03's OUT0 pin gives
;;;; them at the next put cycle's start, as the APU's cycles clock that pin
;;;; [ACCURACYCOIN "Controller Strobing", errors 3-4]: while it is 1 each controller
;;;; reloads its buttons; when it falls they stay latched. A read of $4016 or
;;;; $4017 gives the next button in bit 0 (A, B, Select, Start, Up, Down, Left,
;;;; Right), then 1 once the eight are read; with the strobe on, A each time. The
;;;; port drives bits 0-4 (1-4 0 with the standard controller and nothing on the
;;;; expansion port); bits 5-7 are the data bus's (mem.lisp). The host's slot 0 is
;;;; port 1's controller, slot 1 port 2's, by the solved path (PAD-FEED).

(in-package :sys.nes)

(declaim (type (simple-array u8 (2)) *pad-buttons* *pad-shift* *pad-count*) (type u8 *strobe* *strobe-out*))
(defparameter *pad-buttons* (make-array 2 :element-type 'u8 :initial-element 0))   ; bit 0 A ... bit 7 Right
(defparameter *pad-shift* (make-array 2 :element-type 'u8 :initial-element 0))
(defparameter *pad-count* (make-array 2 :element-type 'u8 :initial-element 0))     ; buttons read since the latch
(defparameter *strobe* 0)               ; OUT0 as the ports see it
(defparameter *strobe-out* 0)           ; the value written, for the next put cycle

;;; the standard controller (docs/hid.md): its eight buttons by place, as [NESDEV] "Standard controller" draws them
;;; (A right of B, Select and Start in the middle, the cross on the left), each at its bit of the shift register
(defhid-pad nes-pad
  (a      :button :place (40 0)    :bit 0)
  (b      :button :place (30 10)   :bit 1)
  (select :button :place (-10 -5)  :bit 2 :role :select)
  (start  :button :place (10 -5)   :bit 3 :role :start)
  (up     :button :place (-30 -10) :bit 4)
  (down   :button :place (-30 10)  :bit 5)
  (left   :button :place (-40 0)   :bit 6)
  (right  :button :place (-20 0)   :bit 7))

(defun pad-word (port)
  "PORT's eight buttons from the host's slot PORT, sampled now, by the pad's solve"
  (declare (type u8 port))
  (let ((s (host-hid-sample port)))
    (declare (type u64 s))
    (logand (hid-pad-buttons nes-pad s port) #xFF)))

;;; port 1's controller straight from a PC keyboard's set-1 bytes (src/lib/hidpath.lisp, docs/hid.md "Paths"): the
;;; keyboard-as-pad's keys composed with the pad's solve, a table made at build time; the state is the buttons the
;;; keys hold and the decode's prefix
(defmacro define-pad-kbd-table ()
  `(progn
     (declaim (type (simple-array u8 (512)) *pad-kbd-table*))
     (defparameter *pad-kbd-table*
       (make-array 512 :element-type 'u8 :initial-contents ',(coerce (hid-pad-kbd-table 'nes-pad) 'list)))))
(define-pad-kbd-table)
(declaim (type u32 *pad-kbd* *pad-kst*))
(defparameter *pad-kbd* 0)              ; the buttons the keys hold
(defparameter *pad-kst* 0)              ; the set-1 decode's prefix

(defun pad-kbd-byte (b)
  "one byte of the host keyboard's set-1 stream onto port 1's buttons"
  (declare (type u32 b))
  (hid-pad-kbd-byte *pad-kbd-table* *pad-kst* *pad-kbd* b)
  nil)

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; each path's work for 10 key events, guest and host, with the frame's sample and the game's read of the eight
  ;; buttons (six events a frame), traced in the lowered i486 code (FreeBSD clang 19.1.7 -O2 -march=i486,
  ;; 2026-12-09, via the retired i486ops harness); :direct's raw reads are *HID-SOURCES*' :stream row
  (defparameter *nes-pad-paths*
    `((:path :struct :needs (:sample :abstract) :script-ok t :mem 0 :hops 1
       :ops ((:alu . 963) (:br . 132) (:brnt . 115) (:call . 45) (:div32 . 53) (:imul . 53) (:jmp . 52) (:lea . 30)
             (:load . 242) (:movx . 110) (:mulx . 53) (:other . 30) (:pop . 113) (:push . 240) (:ret . 45)
             (:setcc . 15) (:shift . 32) (:store . 133)))
      (:path :direct :needs (:stream :pc-set1) :from :keyboard :mem 520 :hops 0
       :refused ,(hid-pad-kbd-refusal 'nes-pad)
       :ops ((:alu . 512) (:br . 83) (:brnt . 132) (:call . 12) (:div32 . 13) (:imul . 13) (:jmp . 17) (:lea . 7)
             (:load . 134) (:movx . 80) (:mulx . 13) (:other . 10) (:pop . 27) (:push . 60) (:ret . 12) (:setcc . 7)
             (:shift . 23) (:shiftcl . 12) (:store . 72))))))

;; (pad-feed): the host's input onto both ports' buttons once a frame, by the path this build solved for port 1's
;; controller: :struct, slot 0's abstract row (the keyboard as a pad, a gamepad, the pad script) through the pad's
;; transform; :direct, the keyboard's bytes taken first, then slot 0's row (on dos the gameport alone: the raw reads
;; claim the keyboard) ORed in. Port 2 is slot 1's row.
(defmacro pad-feed ()
  (if (eq (getf (hid-path-choose :pad :nes-pad *nes-pad-paths*) :path) :direct)
      `(progn
         (dotimes (k 64)
           (let ((b (host-kbd-byte)))
             (declare (type u32 b))
             (when (> b #xFF) (return))
             (pad-kbd-byte b)))
         (setf (aref *pad-buttons* 0) (logior (logand *pad-kbd* #xFF) (pad-word 0))
               (aref *pad-buttons* 1) (pad-word 1)))
      `(setf (aref *pad-buttons* 0) (pad-word 0) (aref *pad-buttons* 1) (pad-word 1))))

(defun pad-latch ()
  (dotimes (p 2) (setf (aref *pad-shift* p) (aref *pad-buttons* p) (aref *pad-count* p) 0))
  nil)

(defun pad-strobe (v)
  "a write to $4016: bit 0 for OUT0"
  (declare (type u8 v))
  (setq *strobe-out* (logand v 1))
  nil)

(defun pad-cycle (put)
  "a CPU cycle's start: on a put cycle (PUT 1) OUT0 takes the written strobe"
  (declare (type u8 put))
  (when (= put 1)
    (setq *strobe* *strobe-out*)
    (when (= *strobe* 1) (pad-latch)))
  nil)

(defun pad-read (port)
  "a read of port PORT's register: bit 0 its next button (bits 1-4 0)"
  (declare (type u8 port))
  (when (= *strobe* 1) (pad-latch))
  (if (>= (aref *pad-count* port) 8)
      1
      (let ((b (logand (aref *pad-shift* port) 1)))
        (declare (type u8 b))
        (when (= *strobe* 0)
          (setf (aref *pad-shift* port) (ash (aref *pad-shift* port) -1)
                (aref *pad-count* port) (+ (aref *pad-count* port) 1)))
        b)))
