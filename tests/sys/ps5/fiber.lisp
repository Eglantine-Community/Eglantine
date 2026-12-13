;;;; fiber.lisp - libSceFiber through the HLE: the register and stack switches, without running code.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each call is made as from a CALL: its return address on the stack. The checks of initialisation;
;;;; sceFiberRun entering fiber A (RIP its entry, RDI and RSI its arguments, RSP the top of its context
;;;; less 8); A switching to B; B returning to the thread (the thread's registers back, RAX 0, the
;;;; argument at *argOnReturn); the thread running A again, which resumes after its switch with the
;;;; argument at *argOnRunOut; info, names, the size check. Each line: the call and RAX (or where the
;;;; CPU goes), then what it wrote.

(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)
(defconstant +t-fa+ (+ +t-mem+ #x100))
(defconstant +t-fb+ (+ +t-mem+ #x200))
(defconstant +t-out+ (+ +t-mem+ #x300))
(defconstant +t-name+ (+ +t-mem+ #x400))
(defconstant +t-ctx-a+ (+ +t-mem+ #x1000))
(defconstant +t-ctx-b+ (+ +t-mem+ #x2000))
(defconstant +t-stack+ (+ +t-mem+ #x8000))

(defmacro t-call (label f &optional (a0 0) (a1 0) (a2 0) (a3 0) (a4 0) (a5 0))
  "push the return address #x4000 + the line's RSP, run F with RDI .. R9; say LABEL, RAX and where it goes"
  `(let ((c *cpu*))
     (setf (gpr 7) ,a0 (gpr 6) ,a1 (gpr 2) ,a2 (gpr 1) ,a3 (gpr 8) ,a4 (gpr 9) ,a5 (gpr 0) #xDEAD)
     (cpu-push (+ #x4000 (logand (gpr 4) #xFFF)))
     (setq *cpu-rip-set* 0)
     (,f c)
     (if (= *cpu-rip-set* 1)
         (progn (setq *cpu-rip-set* 0)
                (say 0 ,label " -> rip " (hex (isa.x86:x86-rip c) 1) " rsp " (hex (gpr 4) 1) " rax " (hex (gpr 0) 1)
                     " rdi " (hex (gpr 7) 1) " rsi " (hex (gpr 6) 1) " rbx " (hex (gpr 3) 1)))
         (progn (cpu-pop) (say 0 ,label " " (hex (gpr 0) 1))))
     (gpr 0)))

(define-entry main "main" ()
  (stage-reset)
  (setf (gpr 4) +t-stack+ (gpr 3) #xB0B0)
  (mem-write 8 (+ +t-name+ (put-literal +t-name+ "fiber a")) 0)
  ;; checks
  (t-call "init null name" hle/_scefiberinitializeimpl +t-fa+ 0 #x7000 1 +t-ctx-a+ #x800)
  (t-call "init unaligned" hle/_scefiberinitializeimpl (+ +t-fa+ 4) +t-name+ #x7000 1 +t-ctx-a+ #x800)
  (t-call "init context unaligned" hle/_scefiberinitializeimpl +t-fa+ +t-name+ #x7000 1 (+ +t-ctx-a+ 8) #x800)
  (t-call "init context small" hle/_scefiberinitializeimpl +t-fa+ +t-name+ #x7000 1 +t-ctx-a+ #x1F0)
  (t-call "init size, no context" hle/_scefiberinitializeimpl +t-fa+ +t-name+ #x7000 1 0 #x800)
  (t-call "switch from the thread" hle/scefiberswitch +t-fa+ 0 0)
  (t-call "run not a fiber" hle/scefiberrun +t-fa+ 0 0)
  (t-call "run null" hle/scefiberrun 0 0 0)
  (t-call "size check start" hle/scefiberstartcontextsizecheck 0)
  (t-call "size check start again" hle/scefiberstartcontextsizecheck 0)
  (t-call "init a" hle/_scefiberinitializeimpl +t-fa+ +t-name+ #x7000 #xA1 +t-ctx-a+ #x800)
  (t-call "size check stop" hle/scefiberstopcontextsizecheck)
  (t-call "init b" hle/_scefiberinitializeimpl +t-fb+ +t-name+ #x7100 #xB1 +t-ctx-b+ #x800)
  (mem-write 8 (+ +t-name+ (put-literal +t-name+ "fiber b, a name longer than thirty-one")) 0)
  (t-call "rename b" hle/scefiberrename +t-fb+ +t-name+)
  (mem-write 64 +t-out+ #x80 :le)
  (t-call "info a" hle/scefibergetinfo +t-fa+ +t-out+)
  (say 0 "  entry " (hex (mem-read 64 (+ +t-out+ 8) :le) 1) " arg " (hex (mem-read 64 (+ +t-out+ 16) :le) 1)
       " ctx " (hex (mem-read 64 (+ +t-out+ 24) :le) 1) " size " (hex (mem-read 64 (+ +t-out+ 32) :le) 1)
       " name " (text (+ +t-out+ 40) (cstr-len (+ +t-out+ 40) 32)) " margin " (hex (mem-read 64 (+ +t-out+ 72) :le) 1))
  (mem-write 64 +t-out+ #x80 :le)
  (t-call "info b" hle/scefibergetinfo +t-fb+ +t-out+)
  (say 0 "  name " (text (+ +t-out+ 40) (cstr-len (+ +t-out+ 40) 32)) " margin " (hex (mem-read 64 (+ +t-out+ 72) :le) 1))
  (mem-write 64 +t-out+ #x40 :le)
  (t-call "info size #x40" hle/scefibergetinfo +t-fa+ +t-out+)
  (t-call "getself on the thread" hle/scefibergetself +t-out+)
  (t-call "return on the thread" hle/scefiberreturntothread 0 0)
  ;; the thread runs A: A starts
  (t-call "run a" hle/scefiberrun +t-fa+ #xA2 (+ +t-out+ #x10))
  (t-call "run b from a fiber" hle/scefiberrun +t-fb+ 0 0)
  (t-call "switch to self" hle/scefiberswitch +t-fa+ 0 0)
  (t-call "getself" hle/scefibergetself +t-out+) (say 0 "  " (hex (mem-read 64 +t-out+ :le) 1))
  (t-call "finalize a running" hle/scefiberfinalize +t-fa+)
  ;; A switches to B, which starts
  (setf (gpr 3) #xA0A0)
  (t-call "switch a to b" hle/scefiberswitch +t-fb+ #xB2 (+ +t-out+ #x18))
  ;; B returns to the thread: its registers back, #xB3 at *argOnReturn
  (setf (gpr 3) #xB3B3)
  (t-call "b returns" hle/scefiberreturntothread #xB3 (+ +t-out+ #x20))
  (say 0 "  argOnReturn " (hex (mem-read 64 (+ +t-out+ #x10) :le) 1))
  ;; the thread runs A again: it resumes after its switch, #xA4 at *argOnRunOut
  (t-call "run a again" hle/scefiberrun +t-fa+ #xA4 0)
  (say 0 "  argOnRunOut " (hex (mem-read 64 (+ +t-out+ #x18) :le) 1))
  (t-call "frame pointer" hle/scefibergetthreadframepointeraddress +t-out+)
  ;; A switches to B, which resumes after its return
  (t-call "switch a to b again" hle/scefiberswitch +t-fb+ #xB5 0)
  (say 0 "  argOnRun " (hex (mem-read 64 (+ +t-out+ #x20) :le) 1))
  (t-call "b returns" hle/scefiberreturntothread 0 0)
  (t-call "finalize a" hle/scefiberfinalize +t-fa+)
  (t-call "finalize a again" hle/scefiberfinalize +t-fa+)
  (t-call "optparam" hle/scefiberoptparaminitialize +t-out+) (say 0 "  " (hex (mem-read 32 +t-out+ :le) 1))
  (t-call "optparam unaligned" hle/scefiberoptparaminitialize (+ +t-out+ 4))
  nil)
#-ctil (main)
