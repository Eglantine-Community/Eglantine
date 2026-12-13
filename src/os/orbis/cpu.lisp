;;;; cpu.lisp - the CPU: Orbis's thunks on the shared x86-64 CPU (src/sys/x64), the main thread.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The CPU is the shared x86-64 area's (src/sys/x64/cpu.lisp, SYS.X64):
;;;; one x86 state (*CPU*), interpreted; CPU-RUN, the thunks (+THUNK-BASE+'s
;;;; range, params.lisp), GUEST-CALL with four integer arguments in the
;;;; System V registers (*X64-ABI* :sysv-x86-64, package.lisp). Here: what is
;;;; Orbis's: THUNK-CALL, SYS.X64's hook (an HLE function by its index,
;;;; hle.lisp, or an unknown import, RAX 0; SYS.X64 then returns as RET
;;;; would), the HLE's hooks, and the main thread.
;;;;
;;;; The main thread's stack is at the top of +STACK-BASE+'s first slot; its
;;;; thread control block at +TCB-BASE+, FS pointing at it, its first word
;;;; pointing at itself, the static TLS block of the start-up modules below
;;;; it, each module's image copied in and the rest zeroed: TLS variant II of
;;;; Drepper's "ELF Handling For Thread-Local Storage" [DREPPER-TLS], which
;;;; x86-64 uses.

(in-package :os.orbis)

;; the HLE's hooks (hle/hle.lisp defines them again in hle mode): a call of an HLE thunk, a
;; function's name, the run loop's tick (hle/thread.lisp: a thread's time slice); the counts of
;; TODO and unknown calls. An HLE call that sets RIP itself (it switched threads, or returns
;; elsewhere) sets SYS.X64's *CPU-RIP-SET*: the thunk's return is then not done.
(declaim (type u32 *hle-todo-calls* *hle-unknown-calls*))
(defparameter *hle-todo-calls* 0)
(defparameter *hle-unknown-calls* 0)
(declaim (notinline hle-call hle-name hle-tick thread-say-all sched-timer-next sched-timer-due))
(defun hle-call (cpu index)
  (declare (type isa.x86:x86 cpu) (type u32 index) (ignorable cpu index))
  nil)
(defun hle-name (index)
  (declare (type u32 index) (ignorable index))
  nil)
(defun hle-tick ()
  "called by the machine's run loop between runs of the CPU"
  nil)
(defun thread-say-all ()
  "at a run's end: the threads (the HLE's thread.lisp)"
  nil)
;; the scheduler's timer hooks (thread.lisp calls them; a machine's area that keeps time of its own, a
;; display's vblank, defines them again): the guest time (*cpu-insns*) of its next deadline, 0 when
;; none; and its deadline has come (*cpu-insns* reached it): do what is due (wake the threads waiting
;; for it). When every thread waits, the idle clock jumps to the earliest of the threads' deadlines and
;; this one
(defun sched-timer-next ()
  "the next guest time the machine's timer needs, 0 when none"
  0)
(defun sched-timer-due ()
  "the machine's timer deadline has come"
  nil)

(defconstant +main-stack-size+ #x800000)

(defun tls-setup (tcb)
  "the thread control block at TCB: its self pointer, the static TLS images below it"
  (declare (type u64 tcb))
  (mem-write 64 tcb tcb :le)
  (dotimes (m *mod-count*)
    (when (/= (aref *mod-tls-memsz* m) 0)
      (let ((blk (- tcb (aref *mod-tls-offset* m))))
        (guest-zero (wrap 32 blk) (aref *mod-tls-memsz* m))
        (guest-move (wrap 32 blk) (wrap 32 (aref *mod-tls-image* m)) (aref *mod-tls-filesz* m))))))

(defun cpu-reset ()
  (let ((c *cpu*))
    (cpu-clear)
    ;; the main thread: its stack, its TCB and static TLS (an 8 MiB stack; the TCB a page above the
    ;; static TLS block's size)
    (setf (gpr 4) (+ +stack-base+ +main-stack-size+ -64))
    (let ((tcb (+ +tcb-base+ (page-up (+ *tls-static-size* 64) #x1000))))
      (tls-setup tcb)
      (setf (isa.x86:x86-fsbase c) tcb))))

;; SYS.X64's hook: a thunk below +UNK-THUNKS+ is an HLE function's (by its index), one above an unknown
;; import's (RAX 0); the return is SYS.X64's (THUNK-ENTER)
(defun thunk-call (pc)
  "the guest called the thunk at PC: the HLE function or the unknown import"
  (declare (type u64 pc))
  (let ((k (floor (- pc +thunk-base+) 16)) (c *cpu*))
    (cond ((< k (floor +unk-thunks+ 16)) (hle-call c (wrap 32 k)))
          (t (let ((j (- k (floor +unk-thunks+ 16))))
               (when (< j +unk-max+)
                 (setq *hle-unknown-calls* (+ *hle-unknown-calls* 1))
                 (setf (aref *unk-calls* j) (wrap 64 (+ (aref *unk-calls* j) 1)))
                 ;; its first call (every call at --log 3), with the first four integer arguments
                 (when (or (= (aref *unk-calls* j) 1) (>= *fmt-verbose* 3))
                   (say 1 "hle: unknown " (text (wrap 32 (aref *unk-name* j)) 11) " ("
                        (text (wrap 32 (aref *mod-name* (aref *unk-module* j))) (aref *mod-namelen* (aref *unk-module* j)))
                        ") from " (hex (mem-read 64 (gpr 4) :le) 8)
                        " (" (hex (gpr 7) 1) ", " (hex (gpr 6) 1) ", " (hex (gpr 2) 1) ", " (hex (gpr 1) 1) ")"))
                 (setf (gpr 0) 0)))))
    nil))
