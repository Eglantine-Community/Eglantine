;;;; mipsi386m.lisp - a MIPS model on IA-32: the host register map.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The first part of a MIPS -> IA-32 pair (the glue is mips.lisp and the
;;;; machine's, n64.lisp or ps1.lisp; its models, cmake/recpairs.cmake): the
;;;; register map must be known before emit.lisp loads. IA-32 has 7
;;;; registers (regmap.lisp): EBP holds the state struct (src/isa/mips/
;;;; state.lisp), ESI EDI the block's hot guest registers, EAX ECX EDX EBX
;;;; the plans' temporaries (EAX ECX EDX are what a cdecl call may
;;;; clobber). Four temporaries: a 64-bit compare (SLT, SLTU) holds four
;;;; 32-bit values at once. The temporaries are the four registers with an
;;;; 8-bit low part, which SETcc writes (ESI and EDI have none). There is
;;;; no membase: a load from RDRAM adds guest memory's host address as a
;;;; displacement (emit.lisp, REC-X86-MEM).
;;;;
;;;; A guest GPR is the model's :xlen bits, held as 32-bit words (src/isel/
;;;; mipsi386.lisp): a 64-bit model's (the VR4300) as two halves, GPR
;;;; numbers 0-31 the low halves, 32-63 the high ones, each a 32-bit word of
;;;; the state's 64-bit slot (:gprs 64); a 32-bit model's (the R3000A) as
;;;; one word, the slot's low one (:gprs 32). :gpr-bits 32 either way. The pc, npc and nnpc are 32-bit words (an HLE build);
;;;; :npc-step 4: after an instruction that does not branch, npc and nnpc
;;;; are the pc + 4, as the step leaves them (exec.lisp, emit.lisp's
;;;; REC-NPC-SYNC).
;;;;
;;;; :slot-bits 16: the block table has 65536 slots (1.3 MiB, block.lisp),
;;;; for a 16 MiB i486 (optn64's target: the N64's 4 MiB RDRAM, its caches
;;;; and the emulator); at most 32768 blocks before every block is dropped.

(in-package :rec)

(defmacro define-mips-i386-regmap ()
  (let* ((cpu (getf (find-model 'build nil) :cpu))
         (xlen (isa.mips::mips-model-prop :xlen cpu)))
    (unless (member xlen '(32 64))
      (error "the MIPS recompiler on IA-32 holds a GPR as 32-bit words: the build's CPU ~S has :xlen ~S" cpu xlen))
    `(define-regmap :mips
         ((:host :i386)
          (:context ebp)
          (:gpr-alias esi edi)
          (:scratch eax ecx edx ebx)
          (:gpr-bits 32)
          (:pc-bits 32)
          (:gprs ,(* 32 (floor xlen 32)))
          (:npc-step 4)
          (:slot-bits 16)))))

(define-mips-i386-regmap)
