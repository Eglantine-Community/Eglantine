;;;; dp.lisp - the RDP's command registers (DPC); its span registers (DPS) passed on; a command list handed to the RDP.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From [AETHER64] src/rdp/rdp.c, its register interface ([N64BREW]
;;;; "Reality Display Processor/Interface"). At 0410_0000h:
;;;;
;;;;   00h DPC_START     the list's start (sets START_VALID; while that is
;;;;                     set a second write is ignored)
;;;;   04h DPC_END       the list's end; writing it starts the RDP: CURRENT
;;;;                     goes to START if START_VALID was set
;;;;   08h DPC_CURRENT   where the RDP reads
;;;;   0Ch DPC_STATUS    read: XBUS (0), FREEZE (1), FLUSH (2), START_GCLK
;;;;                     (3), TMEM busy (4), PIPE_BUSY (5), CMD busy (6),
;;;;                     CBUF_READY (7), DMA busy (8), END_VALID (9),
;;;;                     START_VALID (10); written: clear/set bits for XBUS,
;;;;                     FREEZE, FLUSH, and clears of TMEM, PIPEBUSY,
;;;;                     BUFBUSY and the clock
;;;;   10h DPC_CLOCK     the RCP's clock (2/3 of PClock) in 24 bits, from
;;;;                     its last clear
;;;;   14h DPC_BUFBUSY, 18h DPC_PIPEBUSY, 1Ch DPC_TMEM
;;;;
;;;; The RDP (src/isa/rdp, the contract in README.md) reads the list from
;;;; RDRAM, or from DMEM with XBUS, as soon as END is written (not while
;;;; FREEZE is set; unfreezing resumes), and runs it to the end: it always
;;;; looks idle. CURRENT only moves forward: an END below it (Ocarina of
;;;; Time writes 0) leaves the RDP nothing to do. Writing END starts the
;;;; pipeline's clock: PIPE_BUSY and START_GCLK stay set until a SYNC_FULL,
;;;; which also raises the DP interrupt (RDP-SYNC-FULL).
;;;;
;;;; The span registers at 0420_0000h (DPS_TBIST, TEST_MODE, BUFTEST_ADDR,
;;;; BUFTEST_DATA: the rasterizer's own buffer, for test programs) go to the
;;;; RDP (rdp-span-read, rdp-span-write), which does not describe them: it
;;;; refuses them, reads 0, and counts and names the gap ('rdp: ...').
;;;;
;;;; The graphics HLE's check (the n64-gfx-check switch, src/sys/n64/gfx):
;;;; while *DP-CAPTURE* is 1 or 2, a list goes to the capture buffer of
;;;; that number instead of the RDP (DP-CAPTURE, which also moves CURRENT
;;;; to END: the RDP looks done with it).
;;;;
;;;; LLE only: nothing.

(in-package :sys.n64)

(defconstant dpc-xbus #x1)
(defconstant dpc-freeze #x2)
(defconstant dpc-flush #x4)
(defconstant dpc-start-gclk #x8)
(defconstant dpc-pipe-busy #x20)
(defconstant dpc-cbuf-ready #x80)
(defconstant dpc-start-valid #x400)

(declaim (type u32 *dpc-start* *dpc-end* *dpc-current* *dpc-status* *dpc-bufbusy* *dpc-pipebusy* *dpc-tmem*
)
         (type u64 *dpc-clock-zero*))
(defparameter *dpc-start* 0)
(defparameter *dpc-end* 0)
(defparameter *dpc-current* 0)
(defparameter *dpc-status* dpc-cbuf-ready)
(defparameter *dpc-bufbusy* 0)
(defparameter *dpc-pipebusy* 0)
(defparameter *dpc-tmem* 0)
(defparameter *dpc-clock-zero* 0)

(defun dp-reset ()
  (setq *dpc-start* 0 *dpc-end* 0 *dpc-current* 0 *dpc-status* dpc-cbuf-ready *dpc-bufbusy* 0
        *dpc-pipebusy* 0 *dpc-tmem* 0 *dpc-clock-zero* 0)
  nil)

;; the RDP's SYNC_FULL (src/isa/rdp declares it notinline; this is the machine's)
(defun rdp-sync-full ()
  "everything drawn: the pipeline idle, the DP interrupt"
  (setq *dpc-status* (logand *dpc-status* (lognot (logior dpc-pipe-busy dpc-start-gclk))))
  (mi-raise +mi-dp+))

;; The lists recorded for a replay (--rdp-record FILE, --rdp-frames A-B, the unix
;; resolute; tests/sys/n64/rdpreplay.lisp): (host-n64-rdp-recorded FRAME) is 1 for a frame
;; recorded; (host-n64-rdp-record KIND A B), KIND 1 RDRAM's word at A is B; 2 the hidden bytes
;; of 16-bit words A..A+3 are B; 3 a list from A to B ran (B's bit 31: from DMEM); 4 DMEM's
;; word at A is B; 5 frame A ended. What changed since the last list is found against a copy at +DP-SHADOW+
;; (RDRAM's words, then their hidden bytes), touched only while recording.
(defhost host-n64-rdp-recorded ((frame u32)) u32 0)
(defhost host-n64-rdp-record ((kind u32) (a u32) (b u32)) nil nil)
(defconstant +dp-shadow+ #x30000000)
(declaim (type u32 *dp-record-frame*))
(defparameter *dp-record-frame* #xFFFFFFFF)

(defun dp-record-changes (out)
  "RDRAM's words and hidden bytes that differ from the copy: the copy updated, each recorded
   when OUT is 1"
  (declare (type u8 out))
  (let ((size (rdp-rdram-size *rdp*)))
    (declare (type u32 size))
    (loop for a of-type u32 from 0 below size by 4 do
      (let ((w (mem-read 32 a)))
        (unless (= w (mem-read 32 (+ +dp-shadow+ a)))
          (mem-write 32 (+ +dp-shadow+ a) w)
          (when (= out 1) (host-n64-rdp-record 1 a w)))))
    (loop for i of-type u32 from 0 below (ash size -1) by 4 do
      (let ((w (mem-read 32 (+ +rdp-hidden-base+ i))))
        (unless (= w (mem-read 32 (+ +dp-shadow+ size i)))
          (mem-write 32 (+ +dp-shadow+ size i) w)
          (when (= out 1) (host-n64-rdp-record 2 i w))))))
  nil)

;; the check's capture (src/sys/n64/gfx/check.lisp defines DP-CAPTURE again)
(declaim (type u8 *dp-capture*))
(defparameter *dp-capture* 0)
(declaim (notinline dp-capture))
(defun dp-capture () nil)

(defun dp-process ()
  "the list from CURRENT to END to the RDP, unless frozen"
  (when (and (= (logand *dpc-status* dpc-freeze) 0) (< *dpc-current* *dpc-end*))
    (if (build-case (:n64-gfx-check (/= *dp-capture* 0)) (t nil))
        (dp-capture)
        (let ((xbus (logand *dpc-status* dpc-xbus)) (rec (host-n64-rdp-recorded *frames*)))
          (declare (type u32 xbus rec))
          (when (= rec 1)
            (unless (= *dp-record-frame* *frames*)
              (unless (= *dp-record-frame* #xFFFFFFFF) (host-n64-rdp-record 5 *dp-record-frame* 0))
              (setq *dp-record-frame* *frames*))
            (dp-record-changes 1)
            (when (= xbus 1)
              (loop for a of-type u32 from (logand *dpc-current* #xFF8) below #x1000 by 4 do
                (host-n64-rdp-record 4 a (mem-read 32 (+ #x04000000 a)))))
            (host-n64-rdp-record 3 *dpc-current* (logior *dpc-end* (ash xbus 31))))
          (setq *dpc-current* (rdp-process *rdp* *dpc-current* *dpc-end* xbus))
          ;; what the RDP wrote is the replay's own
          (when (= rec 1) (dp-record-changes 0)))))
  nil)

;; on the RSP's thread (rspthr.lisp) the time is its window's start, not the CPU's
(defun rcp-cycles () (floor (* (if (rsp-side-p) *rsp-from* *now*) 2) 3))

(defun dp-reg-read (p)
  (declare (type u32 p))
  (case (ash (logand p #x1F) -2)
    (0 *dpc-start*)
    (1 *dpc-end*)
    (2 *dpc-current*)
    (3 *dpc-status*)
    (4 (logand (- (rcp-cycles) *dpc-clock-zero*) #xFFFFFF))
    (5 *dpc-bufbusy*)
    (6 *dpc-pipebusy*)
    (t *dpc-tmem*)))

(defun dp-reg-write (p v)
  (declare (type u32 p v))
  (case (ash (logand p #x1F) -2)
    (0 (when (= (logand *dpc-status* dpc-start-valid) 0)
         (setq *dpc-start* (logand v #x00FFFFF8)))
       (setq *dpc-status* (logior *dpc-status* dpc-start-valid)))
    (1 (setq *dpc-end* (logand v #x00FFFFF8))
       (when (/= (logand *dpc-status* dpc-start-valid) 0)
         (setq *dpc-current* *dpc-start* *dpc-status* (logand *dpc-status* (lognot dpc-start-valid))))
       (setq *dpc-status* (logior *dpc-status* dpc-pipe-busy dpc-start-gclk))
       (dp-process))
    (3 (when (logbitp 0 v) (setq *dpc-status* (logand *dpc-status* (lognot dpc-xbus))))
       (when (logbitp 1 v) (setq *dpc-status* (logior *dpc-status* dpc-xbus)))
       (when (logbitp 2 v) (setq *dpc-status* (logand *dpc-status* (lognot dpc-freeze))))
       (when (logbitp 3 v) (setq *dpc-status* (logior *dpc-status* dpc-freeze)))
       (when (logbitp 4 v) (setq *dpc-status* (logand *dpc-status* (lognot dpc-flush))))
       (when (logbitp 5 v) (setq *dpc-status* (logior *dpc-status* dpc-flush)))
       (when (logbitp 6 v) (setq *dpc-tmem* 0))
       (when (logbitp 7 v) (setq *dpc-pipebusy* 0))
       (when (logbitp 8 v) (setq *dpc-bufbusy* 0))
       (when (logbitp 9 v) (setq *dpc-clock-zero* (rcp-cycles)))
       (when (logbitp 2 v) (dp-process)))         ; unfreezing resumes a list
    (t nil))                                      ; the counters are read only
  nil)

(defun dp-span-read (p)
  "a span register: the RDP's (refused there, a named gap)"
  (declare (type u32 p))
  (rdp-span-read *rdp* (logand (ash p -2) 3)))

(defun dp-span-write (p v)
  (declare (type u32 p v))
  (rdp-span-write *rdp* (logand (ash p -2) 3) v)
  nil)
