;;;; dmemalias.lisp - Orbis direct memory mapped at two virtual addresses (MAP_FIXED and non-fixed aliases).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Allocates one 128 KiB direct memory block and maps its first 64 KiB twice without MAP_FIXED, then maps
;;;; its second 64 KiB via MAP_FIXED into a reserved range and again without MAP_FIXED: writes through either
;;;; virtual address appear at the other. Unmapping the aliased view unaliases it cleanly while preserving
;;;; the primary mapping's bytes; releasing the direct block cleans up. Evaluated (reference memory) and
;;;; lowered (Unix mmap aliases via host_fmem_alias) produce the same output.

(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-call (f a0 a1 a2 a3 &optional (a4 0) (a5 0))
  `(let ((c *cpu*))
     (setf (gpr 7) ,a0 (gpr 6) ,a1 (gpr 2) ,a2 (gpr 1) ,a3 (gpr 8) ,a4 (gpr 9) ,a5 (gpr 0) #xDEAD)
     (,f c)
     (gpr 0)))

(define-entry main "main" ()
  (stage-reset)
  (let ((out (+ +t-mem+ #x100)) (off 0) (p1 0) (p2 0) (res 0) (p3 0) (p4 0))
    (declare (type u64 off p1 p2 res p3 p4))
    ;; Allocate 128 KiB direct memory block
    (say 0 "alloc " (hex (t-call hle/scekernelallocatemaindirectmemory #x20000 #x4000 0 out) 1))
    (setq off (mem-read 64 out :le))

    ;; First non-fixed map of [off, off + 64 KiB)
    (mem-write 64 out 0 :le)
    (say 0 "map1 " (hex (t-call hle/scekernelmapdirectmemory out #x10000 3 0 off #x4000) 1))
    (setq p1 (mem-read 64 out :le))

    ;; Second non-fixed map of the same [off, off + 64 KiB): must get a distinct aliased address
    (mem-write 64 out 0 :le)
    (say 0 "map2 " (hex (t-call hle/scekernelmapdirectmemory out #x10000 3 0 off #x4000) 1))
    (setq p2 (mem-read 64 out :le))
    (say 0 "distinct12 " (udec (if (/= p1 p2) 1 0)))

    ;; Coherency in both directions across pages
    (mem-write 32 (+ p1 #x100) #x11223344 :le)
    (say 0 "p2_sees_p1 " (hex (mem-read 32 (+ p2 #x100) :le) 8))
    (mem-write 32 (+ p2 #x2004) #x55667788 :le)
    (say 0 "p1_sees_p2 " (hex (mem-read 32 (+ p1 #x2004) :le) 8))

    ;; Reserve a 64 KiB range and MAP_FIXED (#x10) the second half [off + 64 KiB, off + 128 KiB) there
    (mem-write 64 out 0 :le)
    (say 0 "reserve " (hex (t-call hle/scekernelreservevirtualrange out #x10000 0 #x4000) 1))
    (setq res (mem-read 64 out :le))
    (mem-write 64 out res :le)
    (say 0 "map3_fixed " (hex (t-call hle/scekernelmapdirectmemory out #x10000 3 #x10 (+ off #x10000) #x4000) 1))
    (setq p3 (mem-read 64 out :le))
    (say 0 "fixed_eq " (udec (if (= p3 res) 1 0)))

    ;; Non-fixed map of the second half gets the primary address (+ p1 #x10000), distinct from p3
    (mem-write 64 out 0 :le)
    (say 0 "map4 " (hex (t-call hle/scekernelmapdirectmemory out #x10000 3 0 (+ off #x10000) #x4000) 1))
    (setq p4 (mem-read 64 out :le))
    (say 0 "distinct34 " (udec (if (/= p3 p4) 1 0)))

    ;; Coherency between MAP_FIXED alias p3 and primary p4
    (mem-write 32 (+ p3 #x3008) #xCAFEBABE :le)
    (say 0 "p4_sees_p3 " (hex (mem-read 32 (+ p4 #x3008) :le) 8))
    (mem-write 32 (+ p4 #x4010) #xDEADBEEF :le)
    (say 0 "p3_sees_p4 " (hex (mem-read 32 (+ p3 #x4010) :le) 8))

    ;; Unmap aliased views p2 and p3: primary views p1 and p4 retain their data, p3 becomes isolated
    (say 0 "unmap2 " (hex (t-call hle/scekernelmunmap p2 #x10000 0 0) 1))
    (say 0 "p1_after_unmap2 " (hex (mem-read 32 (+ p1 #x100) :le) 8) " " (hex (mem-read 32 (+ p1 #x2004) :le) 8))
    (say 0 "unmap3 " (hex (t-call hle/scekernelmunmap p3 #x10000 0 0) 1))
    (say 0 "p3_after_unmap3 " (hex (mem-read 32 (+ p3 #x3008) :le) 8))
    (say 0 "p4_after_unmap3 " (hex (mem-read 32 (+ p4 #x3008) :le) 8) " " (hex (mem-read 32 (+ p4 #x4010) :le) 8))
    (mem-write 32 (+ p3 #x3008) #x99999999 :le)
    (say 0 "p4_isolated " (hex (mem-read 32 (+ p4 #x3008) :le) 8))

    ;; Release the direct memory block cleanly
    (say 0 "release " (hex (t-call hle/scekernelreleasedirectmemory off #x20000 0 0) 1)))
  nil)
#-ctil (main)
