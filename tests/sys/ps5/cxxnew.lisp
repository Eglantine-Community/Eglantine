;;;; cxxnew.lisp - the C++ library's operators new and delete on the HLE's one heap.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each form of [CXX17] 21.6.2 a PS5 game imports: a block from operator new freed by the sized
;;;; delete (_ZdlPvm) is the heap's again (the next new of its size gets it back); the aligned new
;;;; gives a 256-aligned block; the nothrow forms. Then a game that brings its own allocator
;;;; (process parameters -> the C library's -> the malloc and new tables, as a Unity game's): malloc,
;;;; _Znwm, the sized delete (its entry null: delete's) and the aligned new (memalign's, its
;;;; arguments swapped) jump to the game's functions, RAX untouched. Each line: the call, then a check.

(in-package :os.orbis)

(defmacro t-call (f a0 a1 a2)
  `(let ((c *cpu*))
     (setf (gpr 7) ,a0 (gpr 6) ,a1 (gpr 2) ,a2 (gpr 0) #xDEAD)
     (,f c)
     (gpr 0)))

(define-entry main "main" ()
  (stage-reset)
  (let ((a (t-call hle/_znwm #x58 0 0)) (b 0))
    (declare (type u64 a b))
    (say 0 "_Znwm 0x58: nonzero " (udec (if (/= a 0) 1 0)))
    (t-call hle/_zdlpvm a #x58 0)
    (setq b (t-call hle/_znwm #x58 0 0))
    (say 0 "_ZdlPvm then _Znwm 0x58: the same block " (udec (if (= a b) 1 0)))
    (t-call hle/_zdlpvrkst9nothrow_t b 0 0)
    (setq a (t-call hle/_znwmst11align_val_t #x40 #x100 0))
    (say 0 "_ZnwmSt11align_val_t 0x40 0x100: aligned " (udec (if (and (/= a 0) (= (logand a #xFF) 0)) 1 0)))
    (t-call hle/_zdlpvmst11align_val_t a #x40 #x100)
    (setq a (t-call hle/_znamrkst9nothrow_t #x20 0 0))
    (say 0 "_ZnamRKSt9nothrow_t 0x20: nonzero " (udec (if (/= a 0) 1 0)))
    (t-call hle/_zdapvm a #x20 0))
  ;; the game's allocator: process parameters at #x200000, the C library's at #x200100, the tables
  ;; at #x200200 (malloc, size #x78) and #x200300 (new, size #xC0); its functions at #x7000xx
  (let ((pp #x200000) (lp #x200100) (mt #x200200) (nt #x200300))
    (mem-write 64 pp #x60 :le) (mem-write 32 (+ pp 8) #x4942524F :le) (mem-write 64 (+ pp #x38) lp :le)
    (mem-write 64 lp #x58 :le) (mem-write 64 (+ lp #x30) mt :le) (mem-write 64 (+ lp #x38) nt :le)
    (mem-write 64 mt #x78 :le)
    (dotimes (i 10) (mem-write 64 (+ mt #x20 (* 8 i)) (+ #x700000 (* 16 i)) :le))
    (mem-write 64 nt #xC0 :le)
    (dotimes (i 22) (mem-write 64 (+ nt #x10 (* 8 i)) 0 :le))
    (dotimes (i 8) (mem-write 64 (+ nt #x10 (* 8 i)) (+ #x700100 (* 16 i)) :le))
    (setq *mod-count* 1 *repl-read* 0)
    (setf (aref *mod-procparam* 0) pp)
    (t-call hle/malloc #x40 0 0)
    (say 0 "malloc, replaced: rip " (hex (isa.x86:x86-rip *cpu*) 1) " jumps " (udec *cpu-rip-set*) " rax " (hex (gpr 0) 1))
    (setq *cpu-rip-set* 0)
    (t-call hle/_znwm #x40 0 0)
    (say 0 "_Znwm, replaced: rip " (hex (isa.x86:x86-rip *cpu*) 1))
    (setq *cpu-rip-set* 0)
    (t-call hle/_zdlpvm #x1234 #x40 0)
    (say 0 "_ZdlPvm, its entry null: delete's, rip " (hex (isa.x86:x86-rip *cpu*) 1) " rdi " (hex (gpr 7) 1))
    (setq *cpu-rip-set* 0)
    (t-call hle/_znwmst11align_val_t #x40 #x100 0)
    (say 0 "_ZnwmSt11align_val_t: memalign's, rip " (hex (isa.x86:x86-rip *cpu*) 1) " rdi " (hex (gpr 7) 1)
         " rsi " (hex (gpr 6) 1))
    (setq *cpu-rip-set* 0))
  nil)
#-ctil (main)
