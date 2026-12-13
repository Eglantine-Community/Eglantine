;;;; vrange.lisp - the kernel's virtual ranges as a PS5 game walks them, through the HLE's own functions.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A range reserved (sceKernelReserveVirtualRange) and one of flexible memory mapped, then named
;;;; (sceKernelSetVirtualRangeName); sceKernelVirtualQuery asked for the range holding an address
;;;; (flags 0) and for the next one (flags 1), from 0 until it answers EACCES, as Unity's start-up
;;;; walks them; a wrong info size, EINVAL. Then direct memory, two blocks allocated and walked
;;;; with sceKernelDirectMemoryQuery the same way. Each line: the call and RAX, then what the info
;;;; says.
;;;; Addresses are printed as offsets from the first range's start (the allocator's places are the
;;;; machine's layout).

(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-call (label f a0 a1 a2 a3 &optional (a4 0) (a5 0))
  "run the HLE function named F with the arguments in RDI, RSI, RDX, RCX, R8 and R9; say LABEL and RAX
   -> RAX"
  `(let ((c *cpu*))
     (setf (gpr 7) ,a0 (gpr 6) ,a1 (gpr 2) ,a2 (gpr 1) ,a3 (gpr 8) ,a4 (gpr 9) ,a5 (gpr 0) #xDEAD)
     (,f c)
     (host-write-string ,label) (host-write-string " ") (host-write-hex (gpr 0) 1) (host-newline)
     (gpr 0)))

(defun t-info (info base)
  "the info's start and end (from BASE), protection, flags and name"
  (declare (type u64 info base))
  (say 0 "  start +" (hex (- (mem-read 64 info :le) base) 1) " end +" (hex (- (mem-read 64 (+ info 8) :le) base) 1)
       " prot " (hex (mem-read 32 (+ info 24) :le) 1) " flags " (hex (mem-read 32 (+ info 32) :le) 1)
       " name '" (text (wrap 32 (+ info 36)) (cstr-len (wrap 32 (+ info 36)) 32)) "'"))

(define-entry main "main" ()
  (stage-reset)
  (let* ((out (+ +t-mem+ #x100)) (info (+ +t-mem+ #x200)) (name (+ +t-mem+ #x300)) (base 0) (addr 0) (n 0))
    (declare (type u64 base addr) (type u32 n))
    (put-literal name "Heap")
    (mem-write 8 (+ name 4) 0)
    (mem-write 64 out 0 :le)
    (t-call "sceKernelReserveVirtualRange 1 MiB" hle/scekernelreservevirtualrange out #x100000 0 #x40000)
    (setq base (mem-read 64 out :le))
    (say 0 "  aligned " (udec (if (= (logand base #x3FFFF) 0) 1 0)))
    (t-call "sceKernelMapFlexibleMemory 64 KiB" hle/scekernelmapflexiblememory out #x10000 3 0)
    (t-call "sceKernelSetVirtualRangeName" hle/scekernelsetvirtualrangename (mem-read 64 out :le) #x10000 name 0)
    (t-call "sceKernelVirtualQuery the reserved range's middle, flags 0" hle/scekernelvirtualquery
            (+ base #x80000) 0 info 72)
    (t-info info base)
    (t-call "sceKernelVirtualQuery size 64" hle/scekernelvirtualquery base 0 info 64)
    ;; the walk: each next range from the last one's end
    (loop while (and (< n 8) (= (t-call "sceKernelVirtualQuery next" hle/scekernelvirtualquery addr 1 info 72) 0))
          do (t-info info base)
             (setq addr (mem-read 64 (+ info 8) :le) n (+ n 1)))
    ;; direct memory: offsets printed from the first block's
    (t-call "sceKernelAllocateMainDirectMemory 2 MiB type 3" hle/scekernelallocatemaindirectmemory
            #x200000 #x200000 3 out)
    (setq base (mem-read 64 out :le) addr 0 n 0)
    (t-call "sceKernelAllocateDirectMemory 16 KiB type 0" hle/scekernelallocatedirectmemory 0 0 #x4000 0 0 out)
    (t-call "sceKernelDirectMemoryQuery size 16" hle/scekerneldirectmemoryquery base 0 info 16)
    (t-call "sceKernelDirectMemoryQuery the first block's end, flags 0" hle/scekerneldirectmemoryquery
            (+ base #x200000) 0 info 24)
    (setq addr base)
    (loop while (and (< n 4) (= (t-call "sceKernelDirectMemoryQuery next" hle/scekerneldirectmemoryquery addr 1 info 24) 0))
          do (say 0 "  start +" (hex (- (mem-read 64 info :le) base) 1) " end +" (hex (- (mem-read 64 (+ info 8) :le) base) 1)
                  " type " (udec (mem-read 32 (+ info 16) :le)))
             (setq addr (mem-read 64 (+ info 8) :le) n (+ n 1))))
  nil)
#-ctil (main)
