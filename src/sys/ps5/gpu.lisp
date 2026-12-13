;;;; gpu.lisp - the PS5's GPU in the machine: submissions to the graphics ring, flips, interrupts.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The command processor (src/isa/pm4, with gfx10's packets) runs a
;;;; submitted command buffer at once, whole, as the PS4's does
;;;; (src/sys/ps4/gpu.lisp): the GPU is synchronous with the CPU, its clock the
;;;; guest's (the CPU's instructions at 1.6 GHz, halved). What the machine
;;;; adds is the PS5's flip: libSceAgc writes it into the command buffer as a
;;;; tag in SQ_THREAD_TRACE_USERDATA_2 (bits 31:24 #xC7, the flip mode in
;;;; 11:8, the buffer in 7:3, #x1F none), the flip argument in
;;;; SQ_THREAD_TRACE_USERDATA_3, then a RELEASE_MEM that writes the buffer's
;;;; label and interrupts (KytyPS5's src/libs/agc.cpp, set_flip, and
;;;; src/graphics/guest_gpu/pm4.h [KYTYPS5]). The tag marks a flip pending;
;;;; the end of pipe after it queues it on the display (src/os/orbis/display.lisp).
;;;; Interrupts wait in *lvp* until the machine's libraries take them
;;;; (gpu-take-irq). A draw goes to the presenter (src/isel/rdnavk.lisp:
;;;; the programs translated, the colour target an image), and so does a
;;;; compute dispatch (its buffer stores back in guest memory before the
;;;; next packet). Nothing here
;;;; depends on the HLE.

(in-package :sys.ps5)

(defconstant +flip-tag+ #xC7)

(declaim (type u64 *gpu-submits* *gpu-flip-index* *gpu-flips*) (type u8 *gpu-flip-pending*))
(defparameter *gpu-submits* 0)
(defparameter *gpu-flip-pending* 0)
(defparameter *gpu-flip-index* 0)
(defparameter *gpu-flips* 0)

(defun gpu-submit (addr dwords)
  "run the command buffer of DWORDS dwords at ADDR -> its status (+lvp-ok+, +lvp-error+)"
  (declare (type u64 addr dwords))
  (let ((g *lvp*))
    ;; the first submission finds the registers in their power-on state: the clear state
    (when (= *gpu-submits* 0) (pm4-reset g))
    (setf (lvp-clock g) (floor *cpu-insns* 2))
    (setq *gpu-submits* (+ *gpu-submits* 1))
    (let ((r (pm4-run g (wrap 32 addr) (wrap 32 dwords))))
      (say 2 "gpu: submit " (hex addr 8) " " (udec dwords) " dwords: packets " (udec (lvp-packets g))
           " draws " (udec (lvp-draws g)) " unknown " (udec (lvp-unknown g)) " waits failed "
           (udec (lvp-waits-failed g)))
      r)))

(defun gpu-take-irq ()
  "the interrupts raised since the last call (bits +irq-eop+ ...), cleared"
  (let ((i (lvp-irq *lvp*)))
    (setf (lvp-irq *lvp*) 0)
    i))

;;; ---- what a draw runs, said (log 3) ---------------------------------------------------------------
;;; Registers by Mesa's gfx103.json [MESAREGS] (SH at #xB000, context at #x28000, UCONFIG at #x30000,
;;; four bytes each): SPI_SHADER_PGM_LO_PS #x2C08, SPI_SHADER_PGM_LO_ES #x2CC8 (the PS5's vertex stage,
;;; a GS: KytyPS5's agc.cpp [KYTYPS5]), SPI_SHADER_USER_DATA_PS_0 #x2C0C, _GS_0 #x2C8C, CB_COLOR0_BASE
;;; #xA318, CB_COLOR0_INFO #xA31C, VGT_PRIMITIVE_TYPE #xC242.

(declaim (type (simple-array u32 (32)) *gpu-said*) (type u32 *gpu-said-n*))
(defparameter *gpu-said* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gpu-said-n* 0)

(defun gpu-say-program (what lo hi ud)
  "the program of stage WHAT (0 GS, 1 PS, 2 CS) at PGM_LO/HI LO HI (its user data at register UD): its address, user data, and, the first
   time, its instructions to S_ENDPGM"
  (declare (type u32 what lo hi ud))
  (let ((a (wrap 32 (logior (ash lo 8) (ash (logand hi #xFF) 40)))) (g *lvp*))
    (say-on 3 "gpu:   ") (case what (0 (say-on 3 "GS")) (1 (say-on 3 "PS")) (otherwise (say-on 3 "CS")))
    (say 3 " at " (hex a 8) " user data " (hex (pm4-reg g ud) 8) " " (hex (pm4-reg g (+ ud 1)) 8)
         " " (hex (pm4-reg g (+ ud 2)) 8) " " (hex (pm4-reg g (+ ud 3)) 8))
    (unless (or (= a 0) (dotimes (i *gpu-said-n* nil) (when (= (aref *gpu-said* i) a) (return t))))
      (when (< *gpu-said-n* 32) (setf (aref *gpu-said* *gpu-said-n*) a) (setq *gpu-said-n* (+ *gpu-said-n* 1)))
      (let ((at a) (end (+ a 8192)))
        (declare (type u32 at end))
        (loop while (< at end) do
          (let* ((lo (mem-read 32 at :le)) (hi (mem-read 32 (+ at 4) :le)) (n (isa.rdna:rdna-insn-dwords lo hi)))
            (when (>= *fmt-verbose* 3)
              (host-write-string "gpu:     ") (host-write-hex (- at a) 4) (host-write-string " ")
              (isa.rdna:rdna-say-op (isa.rdna:rdna-decode lo hi))
              (dotimes (i n) (host-write-string " ") (host-write-hex (mem-read 32 (+ at (* 4 i)) :le) 8))
              (host-newline))
            (setq at (if (= lo #xBF810000) end (+ at (* 4 (max n 1)))))))))))

(defun gpu-say-draw (lvp)
  (declare (type lvp lvp))
  (say 3 "gpu: draw " (udec (lvp-draw-count lvp)) " indexed " (udec (lvp-draw-index lvp)) " primitive "
       (hex (pm4-reg lvp #xC242) 1) " CB_COLOR0 " (hex (pm4-reg lvp #xA318) 8) " info " (hex (pm4-reg lvp #xA31C) 8)
       " attrib " (hex (pm4-reg lvp #xA31D) 8))
  (gpu-say-program 0 (pm4-reg lvp #x2CC8) (pm4-reg lvp #x2CC9) #x2C8C)
  (gpu-say-program 1 (pm4-reg lvp #x2C08) (pm4-reg lvp #x2C09) #x2C0C)
  nil)

(defun pm4-event (lvp kind)
  (declare (type lvp lvp) (type u8 kind))
  (cond ((= kind +pm4-event-draw+)
         (when (>= *fmt-verbose* 3) (gpu-say-draw lvp))
         (rdnavk:present-ps5-draw lvp))
        ;; a compute dispatch on the device (src/isel/rdnavk.lisp): its stores are in guest memory when it
        ;; returns, before the packets after it (a label, an EOP)
        ((= kind +pm4-event-dispatch+)
         (let ((skips rdnavk:*ps5-dispatch-skips*))
           (rdnavk:present-ps5-dispatch lvp)
           (say 2 "gpu: dispatch " (udec (lvp-dispatches lvp)) " " (udec (lvp-dispatch-x lvp)) "x"
                (udec (lvp-dispatch-y lvp)) "x" (udec (lvp-dispatch-z lvp)) " threads " (hex (pm4-reg lvp #x2E07) 1)
                " " (hex (pm4-reg lvp #x2E08) 1) " " (hex (pm4-reg lvp #x2E09) 1) " rsrc2 " (hex (pm4-reg lvp #x2E13) 1)
                " initiator " (hex (pm4-reg lvp #x2E00) 1) " skips " (udec (- rdnavk:*ps5-dispatch-skips* skips))
                " why " (udec rdnavk:*ps5-dispatch-why*) " failed op " (hex rdnavk:*ps5-failed-op* 1))
           (when (>= *fmt-verbose* 3)
             (gpu-say-program 2 (pm4-reg lvp #x2E0C) (pm4-reg lvp #x2E0D) #x2E40))))
        ((= kind +pm4-event-userdata+)
         (let ((v (pm4-reg lvp +reg-userdata-2+)))
           (when (= (ldb (byte 8 24) v) +flip-tag+)
             (setq *gpu-flip-pending* 1 *gpu-flip-index* (ldb (byte 5 3) v)))))
        ((and (= kind +pm4-event-eop+) (= *gpu-flip-pending* 1))
         (setq *gpu-flip-pending* 0 *gpu-flips* (+ *gpu-flips* 1))
         (say 2 "gpu: flip to " (udec *gpu-flip-index*) " argument " (hex (lvp-userdata lvp) 1))
         ;; buffer #x1F: none (a flip that shows nothing, -1)
         (display-queue-flip (if (= *gpu-flip-index* #x1F) #xFFFFFFFF *gpu-flip-index*) (lvp-userdata lvp))))
  nil)
