;;;; ksig.lisp - libkernel's signal calls on the PS5 with no signal delivered, its jumps and contexts.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; No signal ever comes (services.lisp keeps no mask or action): a set is checked and the pending
;;;; set is empty; kill and raise check the process and the signal, then the signal is not delivered
;;;; (said once); a wait for a signal waits for ever (pause, sigsuspend, sigwait), or until its time
;;;; (sigtimedwait: EAGAIN). The alternate stack and the interval timers are kept (a timer runs down,
;;;; and sends nothing). Signals are 1..128 (sigset_t: four u32 words, signal N bit N - 1).
;;;;
;;;; sigsetjmp's buffer: 0 the return address, 8 RBX, 16 RSP (at the return address), 24 RBP, 32..56
;;;; R12..R15, 64 the x87 control word, 72 the mask (16 bytes), 88 the save-mask flag; siglongjmp goes
;;;; back there with its value (0 is 1). ucontext_t (#x500 bytes): the mask at 0, mcontext_t at #x40
;;;; (RDI 8, RSI 16, RDX 24, RCX 32, R8 40, R9 48, RAX 56, RBX 64, RBP 72, R10..R15 80..120, RIP 160,
;;;; RFLAGS 176, RSP 184, its length #x480 at 200, fpformat 208, ownedfp 216); getcontext keeps the
;;;; integer registers only (thread.lisp's *mc-gpr* order), and the context goes on at its return with RAX 0. As [ANYPS5]
;;;; core/libs/prx/libkernel/System/src/Signals.cpp, SignalSets.cpp, UserContext.cpp and
;;;; System/include/UserContext.hpp (checks, errors, layouts).

(in-package :os.orbis)

(defconstant +wait-signal+ 21)          ; a wait for a signal: never woken
(defparameter *sig-said* 0)
(defparameter *altstack-sp* 0)
(defparameter *altstack-size* 0)
(defparameter *altstack-flags* 4)       ; SS_DISABLE
(declaim (type u64 *sig-said* *altstack-sp* *altstack-size* *altstack-flags*))
(declaim (type (simple-array u64 (3)) *itimer-int* *itimer-end*))
(defparameter *itimer-int* (make-array 3 :element-type 'u64 :initial-element 0))   ; usec
(defparameter *itimer-end* (make-array 3 :element-type 'u64 :initial-element 0))   ; guest-usec, 0 off

(defun sig-ok (sig) (declare (type u64 sig)) (and (>= (wrap 32 sig) 1) (<= (wrap 32 sig) 128)))
(defun sig-wait-ever ()
  "block the calling thread for good -> 0 (nothing to block in a guest-call: EINTR)"
  (if (= (thread-block +wait-signal+ 0 0) 1) 0 (kerr -4)))
(defun sig-dropped (sig)
  (declare (type u64 sig))
  (when (= *sig-said* 0)
    (setq *sig-said* 1)
    (say 1 "kernel: signal " (udec (wrap 32 sig)) " raised and not delivered (no signals; said once)"))
  0)

(defhle "libkernel" "sigismember" :ret :u64 :args ((set :u64) (sig :u64))
  (cond ((not (sig-ok sig)) (set-errno 22) #xFFFFFFFF)
        ((= set 0) (set-errno 14) #xFFFFFFFF)
        (t (if (logbitp (mod (- sig 1) 32) (mem-read 32 (+ set (* 4 (floor (- sig 1) 32))) :le)) 1 0))))
(defposix ("sighold") (sig) (if (sig-ok sig) 0 (kerr -22)))
(defposix ("sigrelse") (sig) (if (sig-ok sig) 0 (kerr -22)))
(defposix ("sigignore") (sig) (if (sig-ok sig) 0 (kerr -22)))
;; sigset(sig handler) -> the disposition before, SIG_DFL (0); SIG_ERR (-1) for a bad signal
(defhle "libkernel" "sigset" :ret :u64 :args ((sig :u64) (handler :u64))
  (if (sig-ok sig) 0 (progn (set-errno 22) #xFFFFFFFFFFFFFFFF)))
(defposix ("sigpending") (set) (if (= set 0) (kerr -14) (progn (mem-write 128 set 0 :le) 0)))
(defposix ("sigsuspend") (set) (if (= set 0) (kerr -14) (sig-wait-ever)))
(defposix ("_sigsuspend") (set) (if (= set 0) (kerr -14) (sig-wait-ever)))
(defposix ("sigpause") (mask) (sig-wait-ever))
(defposix ("pause") () (sig-wait-ever))
;; sigwait(set *sig) -> 0 or the error itself
(defhle "libkernel" "sigwait" :ret :u64 :args ((set :u64) (out :u64))
  (cond ((or (= set 0) (= out 0)) 22)
        ((= (mem-read 128 set :le) 0) 22)
        (t (sig-wait-ever) 0)))
(defposix ("sigwaitinfo") (set info)
  (cond ((= set 0) (kerr -22)) ((= (mem-read 128 set :le) 0) (kerr -22)) (t (sig-wait-ever))))
;; (set *info *timeout): no signal comes before the time
(defposix ("sigtimedwait") (set info timeout)
  (cond ((= set 0) (kerr -22))
        ((and (= timeout 0) (= (mem-read 128 set :le) 0)) (kerr -22))
        ((= timeout 0) (sig-wait-ever))
        ((>= (mem-read 64 (+ timeout 8) :le) 1000000000) (kerr -22))
        (t (let ((r (thread-sleep (timespec-usec timeout)))) (if (= (thread-phase) 1) r (kerr -35))))))

;; sigaltstack(*ss *old): stack_t {sp, size, flags u32}; SS_DISABLE 4, MINSIGSTKSZ 2048
(defposix ("sigaltstack") (ss old)
  (let ((sp *altstack-sp*) (size *altstack-size*) (flags *altstack-flags*))
    (cond ((and (/= ss 0) (/= (logand (mem-read 32 (+ ss 16) :le) (lognot 4)) 0)) (kerr -22))
          ((and (/= ss 0) (= (logand (mem-read 32 (+ ss 16) :le) 4) 0) (< (mem-read 64 (+ ss 8) :le) 2048)) (kerr -12))
          (t (when (/= ss 0)
               (if (/= (logand (mem-read 32 (+ ss 16) :le) 4) 0)
                   (setq *altstack-flags* 4)
                   (setq *altstack-sp* (mem-read 64 ss :le) *altstack-size* (mem-read 64 (+ ss 8) :le) *altstack-flags* 0)))
             (when (/= old 0)
               (mem-write 64 old sp :le) (mem-write 64 (+ old 8) size :le) (mem-write 64 (+ old 16) flags :le))
             0))))

;; kill(pid sig): the game (1, 0, -1) only; signal 0 asks whether it is there
(defposix ("kill") (pid sig)
  (cond ((> (wrap 32 sig) 128) (kerr -22))
        ((not (or (= (wrap 32 pid) 0) (= (wrap 32 pid) 1) (= (wrap 32 pid) #xFFFFFFFF))) (kerr -3))
        ((= (wrap 32 sig) 0) 0)
        (t (sig-dropped sig))))
(defposix ("killpg") (pgrp sig)
  (cond ((= (wrap 32 pgrp) 1) (kerr -3))
        ((> (wrap 32 sig) 128) (kerr -22))
        ((not (or (= (wrap 32 pgrp) 0) (= (wrap 32 pgrp) #xFFFFFFFF))) (kerr -3))
        ((= (wrap 32 sig) 0) 0)
        (t (sig-dropped sig))))
(defposix ("raise") (sig) (if (sig-ok sig) (sig-dropped sig) (kerr -22)))
;; sleep(seconds) -> 0, the time slept
(defhle "libkernel" "sleep" :ret :u64 :args ((sec :u64)) (thread-sleep (* (wrap 32 sec) 1000000)) 0)

;; interval timers (ITIMER_REAL 0, VIRTUAL 1, PROF 2): struct itimerval {interval, value} of timevals
(defun itimer-put (which out)
  (declare (type u64 which out))
  (let* ((end (aref *itimer-end* which)) (now (guest-usec)) (left (if (> end now) (- end now) 0))
         (iv (aref *itimer-int* which)))
    (mem-write 64 out (floor iv 1000000) :le) (mem-write 64 (+ out 8) (mod iv 1000000) :le)
    (mem-write 64 (+ out 16) (floor left 1000000) :le) (mem-write 64 (+ out 24) (mod left 1000000) :le)))
(defun tv-ok (tv) (declare (type u64 tv)) (and (< (mem-read 64 tv :le) #x8000000000000000) (< (mem-read 64 (+ tv 8) :le) 1000000)))
(defun tv-usec (tv) (declare (type u64 tv)) (+ (* (mem-read 64 tv :le) 1000000) (mem-read 64 (+ tv 8) :le)))
(defposix ("getitimer") (which out)
  (cond ((> (wrap 32 which) 2) (kerr -22)) ((= out 0) (kerr -14)) (t (itimer-put which out) 0)))
(defposix ("setitimer") (which v old)
  (cond ((> (wrap 32 which) 2) (kerr -22))
        ((and (= v 0) (= old 0)) (kerr -14))
        ((and (/= v 0) (not (tv-ok (+ v 16)))) (kerr -22))
        ((and (/= v 0) (/= (tv-usec (+ v 16)) 0) (not (tv-ok v))) (kerr -22))
        (t (when (/= old 0) (itimer-put which old))
           (when (/= v 0)
             (let ((val (tv-usec (+ v 16))))
               (setf (aref *itimer-end* which) (if (= val 0) 0 (+ (guest-usec) val))
                     (aref *itimer-int* which) (if (= val 0) 0 (tv-usec v)))))
           0)))

;;; ---- jumps and contexts ----------------------------------------------------------------------------

(defun ctx-go (rip rsp rax)
  "go on at RIP with RSP and RAX (the call does not return)"
  (declare (type u64 rip rsp rax))
  (setf (gpr 4) rsp (gpr 0) rax (isa.x86:x86-rip *cpu*) rip)
  (setq *cpu-rip-set* 1)
  rax)

(defhle "libkernel" "sigsetjmp" :ret :u64 :args ((env :u64) (save :u64))
  (let ((sp (gpr 4)))
    (mem-write 64 env (mem-read 64 sp :le) :le)
    (mem-write 64 (+ env 8) (gpr 3) :le)
    (mem-write 64 (+ env 16) sp :le)
    (mem-write 64 (+ env 24) (gpr 5) :le)
    (dotimes (i 4) (mem-write 64 (+ env 32 (* 8 i)) (gpr (+ 12 i)) :le))
    (mem-write 16 (+ env 64) #x37F :le)
    (when (/= (wrap 32 save) 0) (mem-write 128 (+ env 72) 0 :le))
    (mem-write 32 (+ env 88) (wrap 32 save) :le)
    0))
(defhle "libkernel" "siglongjmp" :ret :u64 :args ((env :u64) (val :u64))
  (setf (gpr 3) (mem-read 64 (+ env 8) :le) (gpr 5) (mem-read 64 (+ env 24) :le))
  (dotimes (i 4) (setf (gpr (+ 12 i)) (mem-read 64 (+ env 32 (* 8 i)) :le)))
  (ctx-go (mem-read 64 env :le) (+ (mem-read 64 (+ env 16) :le) 8) (if (= (wrap 32 val) 0) 1 (wrap 32 val))))

(defun ctx-save (uc)
  "getcontext into UC: it goes on at the caller's return with RAX 0"
  (declare (type u64 uc))
  (let ((mc (+ uc #x40)) (sp (gpr 4)))
    (guest-zero (wrap 32 uc) #x500)
    (dotimes (k 15) (mem-write 64 (+ mc 8 (* 8 k)) (gpr (aref *mc-gpr* k)) :le))
    (mem-write 64 (+ mc 56) 0 :le)
    (mem-write 64 (+ mc 160) (mem-read 64 sp :le) :le)
    (mem-write 64 (+ mc 176) #x202 :le)
    (mem-write 64 (+ mc 184) (+ sp 8) :le)
    (mem-write 64 (+ mc 200) #x480 :le)
    (mem-write 64 (+ mc 208) #x10000 :le)          ; no FPU state kept
    (mem-write 64 (+ mc 216) #x20000 :le)
    0))
(defun ctx-load (uc)
  "setcontext from UC"
  (declare (type u64 uc))
  (let ((mc (+ uc #x40)))
    (dotimes (k 15) (setf (gpr (aref *mc-gpr* k)) (mem-read 64 (+ mc 8 (* 8 k)) :le)))
    (ctx-go (mem-read 64 (+ mc 160) :le) (mem-read 64 (+ mc 184) :le) (mem-read 64 (+ mc 56) :le))))
(defposix ("getcontext") (uc) (if (= uc 0) (kerr -22) (ctx-save uc)))
(defposix ("setcontext") (uc)
  (cond ((= uc 0) (kerr -22)) ((/= (mem-read 64 (+ uc #x40 200) :le) #x480) (kerr -22)) (t (ctx-load uc))))
(defposix ("swapcontext") (save next)
  (cond ((or (= save 0) (= next 0)) (kerr -22))
        ((/= (mem-read 64 (+ next #x40 200) :le) #x480) (kerr -22))
        (t (ctx-save save) (ctx-load next))))
