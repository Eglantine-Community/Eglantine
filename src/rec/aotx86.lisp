;;;; aotx86.lisp - the C bitcode ahead of time on x86-64: what aot.lisp's blocks write in x86-64's own forms.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The host's part of the ahead-of-time object (aot.lisp, the cbcx86 pair): the jumps between blocks, the
;;;; instructions the object writes itself (hcall by the SysV convention, the atomics as locked instructions, a
;;;; function's branches), the thunks, and the relocations each of them leaves ([X86PSABI]). aota64.lisp is the
;;;; same for AArch64.

(in-package :rec)

;;; ---- the relocations and the jumps between blocks ----------------------------------------------------

(defun aot-text-align (n)
  "int3 to the next multiple of N in .text"
  (declare (type u32 n))
  (loop while (/= (logand elfout:*elf-ntext* (- n 1)) 0) do (elfout:elf-text-byte #xCC))
  nil)

(defun aot-reloc (place kind sym)
  "the rel32 at PLACE of .text: KIND 0 a call of symbol SYM (PLT32), 4 its address (PC32)"
  (declare (type u32 place sym) (type u8 kind))
  (elfout:elf-reloc elfout:+elf-text+ place sym (if (= kind 4) elfout:+r-x86-64-pc32+ elfout:+r-x86-64-plt32+)
                    (ldb (byte 64 0) -4))
  nil)

(defun aot-jump-write (at target)
  "the rel32 at AT of .text goes to TARGET, an offset in .text"
  (declare (type u32 at target))
  (let ((rel (wrap 32 (- target (+ at 4)))))
    (declare (type u32 rel))
    (dotimes (i 4) (mem-write 8 (+ +aot-text+ at i) (ldb (byte 8 (* 8 i)) rel))))
  nil)

(defun aot-elf-machine ()
  "the object's and the executable's e_machine"
  elfout:+em-x86-64+)

(defun aot-abs64 ()
  "the relocation of an address in 8 bytes"
  elfout:+r-x86-64-64+)

(defun aot-int-reg (k)
  "SysV's integer argument K: rdi rsi rdx rcx r8 r9"
  (declare (type u8 k))
  (case k (0 7) (1 6) (2 2) (3 1) (4 8) (t 9)))

(defun aot-extend-rax (r)
  "rax's low bits extended to 64 by the result class R (tools/xcc/README.md, Calls of the host)"
  (declare (type u8 r))
  (cond ((= r (aot-ch #\b)) (rec-x86 (rec-form movsx.r64.r/m8) 0 0 0 0))
        ((= r (aot-ch #\B)) (rec-x86 (rec-form movzx.r32.r/m8) 0 0 0 0))
        ((= r (aot-ch #\h)) (rec-x86 (rec-form movsx.r64.r/m16) 0 0 0 0))
        ((= r (aot-ch #\H)) (rec-x86 (rec-form movzx.r32.r/m16) 0 0 0 0))
        ((= r (aot-ch #\w)) (rec-x86 (rec-form movsxd.r64.r/m32) 0 0 0 0))
        ((= r (aot-ch #\W)) (rec-x86 (rec-form mov.r32.r/m32) 0 0 0 0)))
  nil)

(defun aot-link (pc)
  "the jump to the block at PC: within the function's frame past its prologue, the aliases kept; else to its
   entry, which takes the state in rdi and the memory in rsi, the aliases stored and this frame undone"
  (declare (type u64 pc))
  (when (aot-frame-p pc)
    (rec-x86 (rec-form jmp.rel32) 0 0 0 0)
    (rec-aot-note pc 5)
    (return-from aot-link nil))
  (aot-frame-store)
  (rec-mov 7 (rec-reg :context))
  (rec-mov 6 (rec-reg :membase))
  (rec-emit-pops)
  (rec-x86 (rec-form jmp.rel32) 0 0 0 0)
  (rec-aot-note pc 3)
  nil)

(defun aot-link-if (pc)
  "the jump to the block at PC when the stored next pc (rax) is PC"
  (declare (type u64 pc))
  (rec-x86 (rec-form cmp.r/m64.imm32) 0 0 0 pc)
  (rec-x86 (rec-form jne.rel8) 0 0 0 0)
  (let ((skip *rec-pos*))
    (declare (type u32 skip))
    (aot-link pc)
    (setf (aref *rec-code* (- skip 1)) (- *rec-pos* skip)))
  nil)

(defun aot-link-indirect ()
  "the jump to the block cbc_aot_table names at the stored next pc (rax), when one starts there: rcx the
   word's index, ecx its entry (its offset in .text + 1), rdx the block; past the code or 0: on to what
   follows (the return)"
  (aot-frame-store)
  (rec-x86 (rec-form mov.r64.r/m64) 1 0 0 0)
  (rec-x86 (rec-form sub.r/m64.imm32) 0 1 0 *aot-base*)
  (rec-x86 (rec-form cmp.r/m64.imm32) 0 1 0 (* 8 *aot-ncode*))
  (rec-x86 (rec-form jae.rel32) 0 0 0 0)
  (let ((past *rec-pos*) (none 0))
    (declare (type u32 past none))
    (rec-x86 (rec-form shr.r/m64.imm8) 0 1 0 3)
    (rec-emit-m (rec-form lea.r64.m) 2 16 (rec-no-index) 1 0 0 0)
    (rec-aot-note *aot-table-sym* 4)
    (rec-emit-m (rec-form mov.r32.r/m32) 1 2 1 4 0 0 0)
    (rec-x86 (rec-form test.r/m32.r32) 1 1 0 0)
    (rec-x86 (rec-form je.rel32) 0 0 0 0)
    (setq none *rec-pos*)
    (rec-emit-m (rec-form lea.r64.m) 2 16 (rec-no-index) 1 0 0 0)
    (rec-aot-note *aot-text-sym* 4)
    (rec-emit-m (rec-form lea.r64.m) 2 2 1 1 -1 0 0)
    (rec-mov 7 (rec-reg :context))
    (rec-mov 6 (rec-reg :membase))
    (rec-emit-pops)
    (rec-x86 (rec-form jmp.r/m64) 0 2 0 0)
    (rec-patch-rel32 past)
    (rec-patch-rel32 none))
  nil)

(defun rec-aot-end (pc n)
  (declare (type u64 pc) (type u32 n))
  (if (= *rec-npc-set* 0)
      (if (aot-code-p pc)
          (aot-link pc)
          (progn (aot-frame-store) (rec-x86 (rec-form mov.r32.imm32) 0 0 0 n) (rec-emit-epilogue)))
      (let* ((w *rec-insn-word*) (at *rec-insn-pc*) (op (ldb (byte 8 56) w))
             (target (wrap 64 (+ at (sext 32 (ldb (byte 32 0) w))))))
        (declare (type u64 w at target) (type u8 op))
        ;; br bnz bz call: the target; bnz bz: the fallthrough too
        (when (and (>= op #x30) (<= op #x33) (aot-code-p target))
          (aot-link-if target))
        (when (and (or (= op #x31) (= op #x32)) (aot-code-p (+ at 8)))
          (aot-link-if (+ at 8)))
        (when (or (= op #x34) (= op #x35))
          (aot-link-indirect))
        (aot-frame-store)
        (rec-x86 (rec-form mov.r32.imm32) 0 0 0 n)
        (rec-emit-epilogue)))
  nil)

(defun aot-go (pc n)
  "on to the block at PC from the end of a block cbcaot writes itself, N instructions run: a block of the
   code by aot-link; out of the code, back to the runtime with pc and npc in the state, the aliases stored"
  (declare (type u64 pc) (type u32 n))
  (if (aot-code-p pc)
      (aot-link pc)
      (progn (rec-store-pc (rec-pc-off) pc)
             (rec-store-pc (rec-npc-off) pc)
             (aot-frame-store)
             (rec-x86 (rec-form mov.r32.imm32) 0 0 0 n)
             (rec-emit-epilogue)))
  nil)

;; br, bnz and bz in a function's frame, the block's last instruction: the jumps themselves, to the target's
;; block and (bnz, bz) on to the next word's, within the frame past the prologue with no pc in the state
;; (aot-link), instead of the plan's next pc stored and compared
(defun rec-aot-branch (pc i insn)
  (declare (type u64 pc insn) (type u32 i))
  (let ((op (ldb (byte 8 56) insn)) (target (wrap 64 (+ pc (sext 32 (ldb (byte 32 0) insn)))))
        (fall (wrap 64 (+ pc 8))) (n (+ i 1)))
    (declare (type u8 op) (type u64 target fall) (type u32 n))
    (if (= op #x30)
        (aot-go target n)
        (let ((x (rec-gpr-in (ldb (byte 8 32) insn))))
          (declare (type u8 x))
          (rec-x86 (rec-form test.r/m64.r64) x x 0 0)
          (if (aot-frame-p target)
              (progn (rec-x86 (if (= op #x31) (rec-form jne.rel32) (rec-form je.rel32)) 0 0 0 0)
                     (rec-aot-note target 5))
              (progn (rec-x86 (if (= op #x31) (rec-form je.rel32) (rec-form jne.rel32)) 0 0 0 0)
                     (let ((over *rec-pos*))
                       (declare (type u32 over))
                       (aot-go target n)
                       (rec-patch-rel32 over))))
          (aot-go fall n)))
    (setq *rec-aot-ended* 1))
  nil)

(defun aot-atomic-m (form reg)
  "FORM with REG and the memory operand [membase + rdx]"
  (declare (type u32 form) (type u8 reg))
  (rec-emit-m form reg (rec-reg :membase) 2 1 0 0 0)
  nil)

;; cas, amoadd, amoand, amoor, amoxor, amoxchg (W bits, wc 0 to 3 for 8 to 64) and fence, seq_cst: the
;; address in rdx, then lock cmpxchg (rax the value rd expects, rcx rb), lock xadd, xchg (locked by
;; itself), a lock cmpxchg loop for AND, OR and XOR (rsi rb), or mfence; rd the old W bits, zero-extended.
;; The state is exact around it (the flush, the aliases loaded again)
(defun rec-aot-atomic (insn)
  (declare (type u64 insn))
  (let ((op (ldb (byte 8 56) insn)) (wc (ldb (byte 4 52) insn))
        (rd (ldb (byte 8 32) insn)) (ra (ldb (byte 8 16) insn)) (rb (ldb (byte 8 0) insn)))
    (declare (type u8 op wc rd ra rb))
    (rec-flush-dirty)
    (if (= op #x2A)
        (rec-x86 (rec-form mfence) 0 0 0 0)
        (progn
          (rec-load-gpr 2 ra)
          (cond ((= op #x24)
                 (rec-load-gpr 0 rd) (rec-load-gpr 1 rb)
                 (rec-x86 (rec-form lock) 0 0 0 0)
                 (aot-atomic-m (case wc (0 (rec-form cmpxchg.r/m8.r8)) (1 (rec-form cmpxchg.r/m16.r16))
                                 (2 (rec-form cmpxchg.r/m32.r32)) (t (rec-form cmpxchg.r/m64.r64))) 1))
                ((= op #x25)
                 (rec-load-gpr 0 rb)
                 (rec-x86 (rec-form lock) 0 0 0 0)
                 (aot-atomic-m (case wc (0 (rec-form xadd.r/m8.r8)) (1 (rec-form xadd.r/m16.r16))
                                 (2 (rec-form xadd.r/m32.r32)) (t (rec-form xadd.r/m64.r64))) 0))
                ((= op #x29)
                 (rec-load-gpr 0 rb)
                 (aot-atomic-m (case wc (0 (rec-form xchg.r/m8.r8)) (1 (rec-form xchg.r/m16.r16))
                                 (2 (rec-form xchg.r/m32.r32)) (t (rec-form xchg.r/m64.r64))) 0))
                (t
                 (rec-load-gpr 6 rb)
                 (aot-atomic-m (case wc (0 (rec-form movzx.r32.r/m8)) (1 (rec-form movzx.r32.r/m16))
                                 (2 (rec-form mov.r32.r/m32)) (t (rec-form mov.r64.r/m64))) 0)
                 (let ((again *rec-pos*))
                   (declare (type u32 again))
                   (rec-x86 (rec-form mov.r64.r/m64) 1 0 0 0)
                   (rec-x86 (case op (#x26 (rec-form and.r/m64.r64)) (#x27 (rec-form or.r/m64.r64))
                              (t (rec-form xor.r/m64.r64)))
                            6 1 0 0)
                   (rec-x86 (rec-form lock) 0 0 0 0)
                   (aot-atomic-m (case wc (0 (rec-form cmpxchg.r/m8.r8)) (1 (rec-form cmpxchg.r/m16.r16))
                                   (2 (rec-form cmpxchg.r/m32.r32)) (t (rec-form cmpxchg.r/m64.r64))) 1)
                   (rec-x86 (rec-form jne.rel8) 0 0 0 0)
                   (setf (aref *rec-code* (- *rec-pos* 1)) (ldb (byte 8 0) (- again *rec-pos*))))))
          (case wc
            (0 (rec-x86 (rec-form movzx.r32.r/m8) 0 0 0 0))
            (1 (rec-x86 (rec-form movzx.r32.r/m16) 0 0 0 0))
            (2 (rec-x86 (rec-form mov.r32.r/m32) 0 0 0 0)))
          (rec-store-gpr rd 0)))
    (rec-load-hot)
    nil))

;; hcall K at PC: the arguments from r0 to r7 of the state (exact after the flush; the host registers that
;; hold aliases are not read, as an argument register may be one) into the SysV registers the signature
;; says, the call (a PLT32 relocation to the name), the result into r0, extended by its class. Context
;; (r10) is no argument register; membase (r9) is pushed with it, which keeps rsp aligned. hcall ends its
;; block: the translator ends it after this, at the next word
(defun rec-aot-hcall (pc i insn)
  (declare (type u64 pc insn) (type u32 i) (ignore i))
  (let ((k (ldb (byte 32 0) insn)))
    (when (>= k *aot-nhosts*)
      (aot-refuse-start) (host-write-string "hcall ") (host-write-udec k) (host-write-string " at ")
      (host-write-hex pc 8) (host-write-string ": the host table has ") (host-write-udec *aot-nhosts*)
      (host-write-string " entries") (host-newline)
      (return-from rec-aot-hcall nil))
    (let* ((e (aot-image-at (+ *aot-hosts* (* 24 k)))) (sig (aot-image-at (aot-word (+ e 8))))
           (nsig (aot-strlen sig)) (ni 0) (nf 0) (a 2))
      (declare (type u8 ni nf) (type u32 a))
      (when (= (mem-read 8 sig) (aot-ch #\*))
        (aot-refuse-start) (host-write-string "hcall ") (host-write-udec k) (host-write-string " at ")
        (host-write-hex pc 8) (host-write-string ": entry ") (host-write-udec k)
        (host-write-string " of the host table is an object") (host-newline)
        (return-from rec-aot-hcall nil))
      (rec-flush-dirty)
      (rec-x86 (rec-form push.r64) 0 (rec-reg :membase) 0 0)
      (rec-x86 (rec-form push.r64) 0 (rec-reg :context) 0 0)
      (loop
        (when (>= a nsig) (return))
        (let ((c (mem-read 8 (+ sig a))) (g (- a 2)))
          (declare (type u8 c) (type u16 g))
          (cond ((= c (aot-ch #\i))
                 (rec-load-gpr (aot-int-reg ni) g) (setq ni (+ ni 1)))
                ((= c (aot-ch #\d))
                 (rec-x86-ctx (rec-form movq.xmm.xmm/m64) nf (rec-gpr-off g)) (setq nf (+ nf 1)))
                ((= c (aot-ch #\f))
                 (rec-x86-ctx (rec-form movd.xmm.r/m32) nf (rec-gpr-off g)) (setq nf (+ nf 1)))))
        (setq a (+ a 1)))
      (rec-x86 (rec-form call.rel32) 0 0 0 0)
      (rec-aot-note (aot-host-symbol k) 2)
      (rec-x86 (rec-form pop.r64) 0 (rec-reg :context) 0 0)
      (rec-x86 (rec-form pop.r64) 0 (rec-reg :membase) 0 0)
      (let ((r (mem-read 8 sig)))
        (declare (type u8 r))
        (cond ((= r (aot-ch #\i)) (rec-store-gpr 0 0))
              ((= r (aot-ch #\d)) (rec-x86-ctx (rec-form movq.xmm/m64.xmm) 0 (rec-gpr-off 0)))
              ((= r (aot-ch #\f))
               (rec-x86 (rec-form movd.r/m32.xmm) 0 0 0 0)   ; movd eax, xmm0: the high half cleared
               (rec-store-gpr 0 0))
              ((= r (aot-ch #\v)) nil)
              (t (aot-extend-rax r) (rec-store-gpr 0 0))))
      (rec-load-hot)
      nil)))

(defmacro aot-text (&rest bs)
  `(progn ,@(mapcar (lambda (b) `(elfout:elf-text-byte ,b)) bs) nil))

;; A thunk, for each function of an image without an entry that the symbol table gives a signature: the
;; SysV registers saved below rsp (rdi to r9, then xmm0 to xmm7), then cbc_aot_call (runtime.c) with the
;; function's descriptor and their address, which runs it on the thread's state; r0 back in rax and in
;; xmm0. 106 bytes:
;;   sub rsp, 120; mov [rsp+8k], rdi .. r9; movsd [rsp+48+8k], xmm0 .. xmm7; lea rdi, [rip+desc];
;;   mov rsi, rsp; call cbc_aot_call; movq xmm0, rax; add rsp, 120; ret
(defun aot-thunk (desc name nlen sig nsig data call)
  "the thunk of the function whose descriptor is at DESC of .data (its name at NAME, NLEN bytes, its
   signature at SIG, NSIG bytes), DATA and CALL the symbols of .data and cbc_aot_call; a function whose
   arguments SysV passes on the stack has none, which is said"
  (declare (type u64 name sig) (type u32 desc nlen nsig data call))
  (let ((ni 0))
    (declare (type u32 ni))
    (dotimes (j nsig) (when (= (mem-read 8 (+ sig j)) (aot-ch #\i)) (setq ni (+ ni 1))))
    ;; the result's class counts if it is i: one fewer argument
    (when (= (mem-read 8 sig) (aot-ch #\i)) (setq ni (- ni 1)))
    (when (> ni 6)
      (host-write-string "cbcaot: no thunk for ")
      (dotimes (j nlen) (run:host-write-char (mem-read 8 (+ name j))))
      (host-write-string ": its ") (host-write-udec ni)
      (host-write-string " integer arguments pass the seventh on the stack") (host-newline)
      (return-from aot-thunk nil)))
  (loop while (/= (logand elfout:*elf-ntext* 15) 0) do (elfout:elf-text-byte #xCC))
  (let ((stub elfout:*elf-ntext*))
    (declare (type u32 stub))
    (aot-text #x48 #x83 #xEC #x78
              #x48 #x89 #x3C #x24  #x48 #x89 #x74 #x24 #x08  #x48 #x89 #x54 #x24 #x10
              #x48 #x89 #x4C #x24 #x18  #x4C #x89 #x44 #x24 #x20  #x4C #x89 #x4C #x24 #x28
              #xF2 #x0F #x11 #x44 #x24 #x30  #xF2 #x0F #x11 #x4C #x24 #x38  #xF2 #x0F #x11 #x54 #x24 #x40
              #xF2 #x0F #x11 #x5C #x24 #x48  #xF2 #x0F #x11 #x64 #x24 #x50  #xF2 #x0F #x11 #x6C #x24 #x58
              #xF2 #x0F #x11 #x74 #x24 #x60  #xF2 #x0F #x11 #x7C #x24 #x68
              #x48 #x8D #x3D 0 0 0 0
              #x48 #x89 #xE6
              #xE8 0 0 0 0
              #x66 #x48 #x0F #x6E #xC0
              #x48 #x83 #xC4 #x78
              #xC3)
    (elfout:elf-reloc elfout:+elf-text+ (+ stub 84) data elfout:+r-x86-64-pc32+ (ldb (byte 64 0) (- desc 4)))
    (elfout:elf-reloc elfout:+elf-text+ (+ stub 92) call elfout:+r-x86-64-plt32+ (ldb (byte 64 0) -4))
    (elfout:elf-symbol name nlen elfout:+elf-text+ stub 106 elfout:+elf-func+ 1))
  nil)
