;;;; cpu.lisp - the XPS H266's CPU: its accesses through the board, its interrupts and SMIs, the run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The IA-32 guest with its system level (src/isa/x86/ia32), the pentium2
;;;; model, interpreted. The hooks it leaves to a machine, defined again
;;;; here: the linear accesses (through paging, i386-xlate, to the physical
;;;; map of board.lisp), the page walks' physical accesses, the I/O ports,
;;;; the TSC (*TICKS*) and the code's version for the decode cache.
;;;;
;;;; Interrupts before an instruction ([SDM3] 6.8.3: IF set, no MOV SS or STI
;;;; shadow): the local APIC's first, then the 8259 pair's through LINT0
;;;; (ExtINT while the APIC is software disabled, as after reset). An SMI
;;;; (piix3.lisp's APMC) before any interrupt. A halted CPU waits to the next
;;;; timer event. A hard reset (CF9h, TRC) restarts the board with the DRAM
;;;; kept; an INIT (port 92h, the i8042, a soft CF9h) the CPU only.
;;;;
;;;; The update's order. Dell's A03 update (232 KiB) is four records of
;;;; Intel's flash program, in the file's order: three of 64 KiB and one of
;;;; 40 KiB. The records name no address. They go to the flash at 10000h,
;;;; 0, 30000h and 20000h (main.lisp) *(our reading, from runs: the only
;;;; reset vector is at the third record's end, so it is the top block;
;;;; the boot block reads its packed code at 22000h, in the fourth; the
;;;; main BIOS reads a stream at 04D24h, where the second record has a
;;;; boundary and the first is erased)*. The top record holds the boot
;;;; block, so no stand-in is needed. An image of the whole flash (256 KiB)
;;;; is taken as it is.

(in-package :sys.xpsh266)

(defconstant +cpu-go+ 0)
(defconstant +cpu-stop+ 1)

(declaim (type u32 *cpu-faulted* *resets* *inits* *halts* *smis* *intrs*))
(defparameter *intrs* 0)
(defparameter *cpu-faulted* 0)
(defparameter *resets* 0)
(defparameter *inits* 0)
(defparameter *halts* 0)
(defparameter *smis* 0)

(declaim (type (simple-array u64 (256)) *trail*) (type u32 *trail-at*))
(defparameter *trail* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *trail-at* 0)

(defun say-trail ()
  (dotimes (k 256)
    (let ((e (aref *trail* (logand (+ *trail-at* k) 255))))
      (declare (type u64 e))
      (unless (= e 0)
        (say 2 "xpsh266: trail " (hex (ash e -48) 4) ":" (hex (logand e #xFFFFFFFF) 8)))))
  nil)

;;; ---- the CPU's accesses ----------------------------------------------------------------------------

(defun lin-read (a size)
  "SIZE bytes (1, 2, 4) at linear address A; 0 with #PF raised when a page is not present"
  (declare (type u64 a) (type u32 size))
  (cond ((not (logbitp 31 (i386-cr0 *cpu*))) (phys-read a size))
        ((> (+ (logand a #xFFF) size) #x1000)
         (let ((v 0))
           (declare (type u32 v))
           (dotimes (k size)
             (let ((pa (i386-xlate *cpu* (wrap 64 (+ a k)) 0)))
               (declare (type u64 pa))
               (unless (= pa +no-phys+) (setq v (logior v (ash (phys-read pa 1) (* 8 k)))))))
           v))
        (t (let ((pa (i386-xlate *cpu* a 0)))
             (declare (type u64 pa))
             (if (= pa +no-phys+) 0 (phys-read pa size))))))

(defun lin-write (a size v)
  (declare (type u64 a) (type u32 size v))
  (cond ((not (logbitp 31 (i386-cr0 *cpu*))) (phys-write a size v))
        ((> (+ (logand a #xFFF) size) #x1000)
         (let ((p0 (i386-xlate *cpu* a +acc-write+)) (p1 (i386-xlate *cpu* (wrap 64 (+ a size -1)) +acc-write+)))
           (declare (type u64 p0 p1))
           (unless (or (= p0 +no-phys+) (= p1 +no-phys+))
             (dotimes (k size)
               (phys-write (i386-xlate *cpu* (wrap 64 (+ a k)) +acc-write+) 1 (ldb (byte 8 (* 8 k)) v))))))
        (t (let ((pa (i386-xlate *cpu* a +acc-write+)))
             (declare (type u64 pa))
             (unless (= pa +no-phys+) (phys-write pa size v)))))
  nil)

(in-package :isa.i386)

(defun i386-bus-read8 (a) (declare (type u32 a)) (sys.xpsh266::lin-read a 1))
(defun i386-bus-read16 (a) (declare (type u32 a)) (sys.xpsh266::lin-read a 2))
(defun i386-bus-read32 (a) (declare (type u32 a)) (sys.xpsh266::lin-read a 4))
(defun i386-bus-read64 (a)
  (declare (type u32 a))
  (logior (sys.xpsh266::lin-read a 4) (ash (sys.xpsh266::lin-read (wrap 32 (+ a 4)) 4) 32)))
(defun i386-bus-write8 (a v) (declare (type u32 a) (type u8 v)) (sys.xpsh266::lin-write a 1 v))
(defun i386-bus-write16 (a v) (declare (type u32 a) (type u16 v)) (sys.xpsh266::lin-write a 2 v))
(defun i386-bus-write32 (a v) (declare (type u32 a) (type u32 v)) (sys.xpsh266::lin-write a 4 v))
(defun i386-bus-write64 (a v)
  (declare (type u32 a) (type u64 v))
  (sys.xpsh266::lin-write a 4 (wrap 32 v))
  (sys.xpsh266::lin-write (wrap 32 (+ a 4)) 4 (bit-field v 32 32)))

(defun i386-lread (cpu w a)
  (declare (type i386 cpu) (type u8 w) (type u64 a) (ignorable cpu))
  (sys.xpsh266::lin-read a (ash w -3)))
(defun i386-lwrite (cpu w a v)
  (declare (type i386 cpu) (type u8 w) (type u64 a) (type u32 v) (ignorable cpu))
  (sys.xpsh266::lin-write a (ash w -3) v)
  nil)

(defun i386-phys-read32 (pa) (declare (type u64 pa)) (sys.xpsh266:phys-read pa 4))
(defun i386-phys-read64 (pa)
  (declare (type u64 pa))
  (logior (sys.xpsh266:phys-read pa 4) (ash (sys.xpsh266:phys-read (+ pa 4) 4) 32)))
(defun i386-phys-write32 (pa v) (declare (type u64 pa) (type u32 v)) (sys.xpsh266:phys-write pa 4 v) nil)

(defun i386-port-in (cpu w port)
  (declare (type i386 cpu) (type u8 w) (type u32 port) (ignorable cpu))
  (sys.xpsh266::port-read (logand port #xFFFF) (ash w -3)))
(defun i386-port-out (cpu w port v)
  (declare (type i386 cpu) (type u8 w) (type u32 port v) (ignorable cpu))
  (sys.xpsh266::port-write (logand port #xFFFF) (ash w -3) v)
  nil)

(defun x86-tsc (cpu) (declare (type i386 cpu) (ignorable cpu)) sys.xpsh266:*ticks*)

(defun i386-code-version (cpu lin)
  "the version of the code at linear LIN (board.lisp's CODE-PAGE of its physical page)"
  (declare (type i386 cpu) (type u64 lin))
  (let ((pa (if (logbitp 31 (i386-cr0 cpu)) (i386-xlate cpu lin +acc-fetch+) (wrap 32 lin))))
    (declare (type u64 pa))
    (if (= pa +no-phys+) 0 (sys.xpsh266::code-page pa))))

(in-package :sys.xpsh266)

;;; ---- interrupts ---------------------------------------------------------------------------------------

(defun pic-ack ()
  "the 8259 pair's acknowledge -> the vector, or -1 when no request is pending"
  (let ((n (i8259-pending *pic-m*)))
    (declare (type (signed-byte 32) n))
    (if (< n 0)
        -1
        (let ((v (if (= n 2)
                     (let ((m (i8259-pending *pic-s*)))
                       (declare (type (signed-byte 32) m))
                       (i8259-ack *pic-m* 2)
                       (if (< m 0) (logior (logand (i8259-base *pic-s*) #xF8) 7) (i8259-ack *pic-s* m)))
                     (i8259-ack *pic-m* n))))
          (declare (type u32 v))
          (pic-update)
          v))))

(defun cpu-interrupt ()
  "an external interrupt taken now if one is pending and the CPU takes it -> 1 when the CPU shut down, else 0"
  (let ((v -1))
    (declare (type (signed-byte 32) v))
    (when (i386-intr-ready-p *cpu*)
      (let ((l (lapic-pending *lapic*)))
        (declare (type (signed-byte 32) l))
        (if (>= l 0)
            (progn (lapic-ack *lapic* l) (setq v l))
            (when (and (lapic-extint-p *lapic*) (>= (i8259-pending *pic-m*) 0))
              (setq v (pic-ack))))))
    (if (< v 0)
        0
        (progn
          (setq *intrs* (+ *intrs* 1))
          (setf (i386-halted *cpu*) 0)
          (if (= (i386-intr *cpu* v) +i386-shutdown+) 1 0)))))

(defun wakeable-p ()
  (and (logbitp 9 (i386-eflags *cpu*))
       (or (>= (lapic-pending *lapic*) 0)
           (and (lapic-extint-p *lapic*) (>= (i8259-pending *pic-m*) 0)))))

;;; ---- the log ------------------------------------------------------------------------------------------

(defun say-cpu ()
  (let ((c *cpu*))
    (say 0 "xpsh266: cs:eip " (hex (aref (i386-sel c) 1) 4) ":" (hex (i386-eip c) 8)
         " eax " (hex (aref (i386-gprs c) 0) 8) " ecx " (hex (aref (i386-gprs c) 1) 8)
         " edx " (hex (aref (i386-gprs c) 2) 8) " ebx " (hex (aref (i386-gprs c) 3) 8)
         " esp " (hex (aref (i386-gprs c) 4) 8) " ebp " (hex (aref (i386-gprs c) 5) 8)
         " esi " (hex (aref (i386-gprs c) 6) 8) " edi " (hex (aref (i386-gprs c) 7) 8)
         " eflags " (hex (i386-eflags c) 8) " cr0 " (hex (i386-cr0 c) 8))
    (say 0 "xpsh266: ss " (hex (aref (i386-sel c) 2) 4) " base " (hex (aref (i386-sbase c) 2) 8)
         " ds " (hex (aref (i386-sel c) 3) 4) " base " (hex (aref (i386-sbase c) 3) 8)
         " cs base " (hex (aref (i386-sbase c) 1) 8) " a20 mask " (hex *a20-mask* 8)))
  nil)

(defun say-stop (r)
  "why the CPU stopped (I386-STEP's R)"
  (declare (type u32 r))
  (let* ((c *cpu*) (pc (wrap 32 (+ (aref (i386-sbase c) 1) (i386-eip c)))))
    (declare (type u64 pc))
    (host-write-string "xpsh266: the CPU stops at ")
    (host-write-hex pc 8)
    (host-write-string ": ")
    (cond ((= r +i386-undecoded+) (host-write-string "an instruction the decoder has no form for"))
          ((= r +i386-unread+) (host-write-string "a form whose page is not read: ") (i386-say-form *i386-last-form*))
          ((= r +i386-hireg+) (host-write-string "AH-BH with a register the form also names"))
          ((= r +i386-refused+) (i386-say-refusal))
          ((= r +i386-shut+) (host-write-string "a triple fault (shutdown)"))
          ((= r +i386-port+) (host-write-string "an I/O port the machine refused"))
          (t (host-write-string "stop ") (host-write-udec r)))
    (host-write-string "; bytes")
    (dotimes (k 8)
      (host-write-string " ")
      (host-write-hex (lin-read (wrap 64 (+ pc k)) 1) 2))
    (host-newline)
    (say-cpu)
    (say-trail))
  nil)

;;; ---- the run loop ------------------------------------------------------------------------------------

(defun take-reset ()
  "a reset the program asked for: hard (1) the board, INIT (2) the CPU"
  (if (= *reset-req* 1)
      (progn (setq *resets* (+ *resets* 1)) (say 2 "xpsh266: hard reset") (board-reset))
      (progn (setq *inits* (+ *inits* 1)) (say 2 "xpsh266: INIT") (cpu-init)))
  (setq *reset-req* 0)
  nil)

(defun cpu-run (until)
  "the machine to *TICKS* UNTIL -> +CPU-GO+ or +CPU-STOP+"
  (declare (type u64 until))
  (loop
    (when (>= *ticks* until) (return +cpu-go+))
    (when (/= *reset-req* 0) (take-reset))
    (let* ((ev (next-event)) (stop (min until (+ *ticks* ev))))
      (declare (type u64 ev stop))
      ;; SMI# wakes a HLT whatever IF is ([SDM3] 34.10): the handler's RSM goes on after the HLT
      (when (and (= (i386-halted *cpu*) 1) (= *smi-pending* 1) (= (i386-smm *cpu*) 0))
        (setq *smi-pending* 0 *smis* (+ *smis* 1))
        (i386-smi *cpu*))
      ;; a HLT with IF clear and no SMI to come: the board has no NMI source yet, so nothing wakes it
      (when (and (= (i386-halted *cpu*) 1) (not (logbitp 9 (i386-eflags *cpu*))) (= *smi-pending* 0))
        (say 0 "xpsh266: the CPU halts with IF clear; no SMI is pending and the board has no NMI source")
        (say-cpu)
        (say-trail)
        (setq *cpu-faulted* 1)
        (return +cpu-stop+))
      (if (= (i386-halted *cpu*) 1)
          (if (wakeable-p)
              (when (= (cpu-interrupt) 1) (say-stop +i386-shut+) (setq *cpu-faulted* 1) (return +cpu-stop+))
              (setq *halts* (+ *halts* 1) *ticks* stop))
          (loop while (< *ticks* stop)
                do (when (and (= *smi-pending* 1) (= (i386-smm *cpu*) 0))
                     (setq *smi-pending* 0 *smis* (+ *smis* 1))
                     (i386-smi *cpu*))
                   (when (and (= (i386-shadow *cpu*) 0) (logbitp 9 (i386-eflags *cpu*)) (= (i386-smm *cpu*) 0))
                     (when (= (cpu-interrupt) 1)
                       (say-stop +i386-shut+) (setq *cpu-faulted* 1) (return-from cpu-run +cpu-stop+)))
                   (when (= (i386-halted *cpu*) 1) (return))
                   (let ((at (logior (ash (aref (i386-sel *cpu*) 1) 48) (i386-eip *cpu*)))
                         (last (aref *trail* (logand (- *trail-at* 1) 255))))
                     (declare (type u64 at last))
                     ;; a transfer starts a new entry, but a loop's (the run ended as the one before it) keeps its own
                     (unless (or (= at last) (and (= (ash at -48) (ash last -48)) (> at last) (< (- at last) 16))
                                 (= last (aref *trail* (logand (- *trail-at* 2) 255))))
                       (setf (aref *trail* *trail-at*) at *trail-at* (logand (+ *trail-at* 1) 255)))
                     (setf (aref *trail* (logand (- *trail-at* 1) 255)) at))
                   (let ((r (i386-step *cpu*)))
                     (declare (type u32 r))
                     (setq *ticks* (+ *ticks* 1) *insns* (+ *insns* 1))
                     (unless (= r +i386-ok+)
                       (say-stop r)
                       (setq *cpu-faulted* 1)
                       (return-from cpu-run +cpu-stop+)))
                   (when (/= *reset-req* 0) (return))))
      (timers-sync))))
