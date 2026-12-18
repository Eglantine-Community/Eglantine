;;;; sysforms.lisp - 64-bit mode's system instructions as forms whose bodies call the machine's system level (X86-SYS).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded in a build with the x86-sys switch (XSPE_X86_SYSTEM: a machine
;;;; whose x86-64 processor runs its own operating system, the Q35 PC), after
;;;; the generated forms and before the tables, so that a form here is one of
;;;; the decoder's: a form of a name sdmgen gave replaces it, the others are
;;;; added. Each is a page of [SDM] Vol. 2 (325383-093US) whose Operation
;;;; sdmgen does not read ("a system or segment operand is not modelled", "an
;;;; I/O port", gen/unread.lisp) or reads for a program with no operating
;;;; system (CLI and POPF as no-ops, RDTSC from 0): HLT, CLI, STI, PUSHF,
;;;; POPF, IN, OUT, INT n, INT3, INT1, IRET, SYSCALL, SYSRET, SWAPGS, LGDT,
;;;; LIDT, SGDT, SIDT, LLDT, LTR, SLDT, STR, LMSW, SMSW, CLTS, MOV to and from
;;;; CR0-CR8 and DR0-DR7, INVLPG, INVD, WBINVD, RDMSR, WRMSR, RDTSC, the far
;;;; JMP, CALL and RET, MOV Sreg, r/m16, PUSH and POP of FS and GS, LSL.
;;;;
;;;; The work is the system level's: a body names the operation and its
;;;; operands to X86-SYS, which the machine defines again (src/isa/i386's
;;;; long.lisp, the one system level of the i386 and x86 guests: segments,
;;;; descriptor tables, the IDT, paging, the MSRs). Here X86-SYS is the
;;;; processor of no system level: each operation #UD. A fault the system
;;;; level raises is its own (i386's I386-FAULT with an error code), which the
;;;; machine's step sees after the form.

(in-package :isa.x86)

;; the operations (X86-SYS's OP)
(defconstant +xs-hlt+ 1)
(defconstant +xs-cli+ 2)
(defconstant +xs-sti+ 3)
(defconstant +xs-pushf+ 4)         ; A: the size in bytes (2, 8)
(defconstant +xs-popf+ 5)          ; A: the size in bytes
(defconstant +xs-in+ 6)            ; A: the port, B: the width in bits -> the value
(defconstant +xs-out+ 7)           ; A: the port, B: the width, C: the value
(defconstant +xs-int+ 8)           ; A: the vector, B: 0 INT n, 1 INT3, 2 INT1
(defconstant +xs-iret+ 9)          ; A: the operand size in bytes (2, 4, 8)
(defconstant +xs-syscall+ 10)
(defconstant +xs-sysret+ 11)       ; A: 4 (to compatibility mode) or 8 (to 64-bit mode)
(defconstant +xs-swapgs+ 12)
(defconstant +xs-load-sreg+ 13)    ; A: the segment register, B: the selector (MOV, POP)
(defconstant +xs-dt-load+ 15)      ; A: the address, B: 0 GDTR, 1 IDTR
(defconstant +xs-dt-store+ 16)     ; A: the address, B: 0 GDTR, 1 IDTR
(defconstant +xs-lldt+ 17)         ; A: the selector
(defconstant +xs-ltr+ 18)          ; A: the selector
(defconstant +xs-sldt+ 19)         ; -> LDTR's selector
(defconstant +xs-str+ 20)          ; -> TR's selector
(defconstant +xs-lmsw+ 21)         ; A: the value
(defconstant +xs-smsw+ 22)         ; -> CR0
(defconstant +xs-clts+ 23)
(defconstant +xs-cr+ 24)           ; A: the register -> its value
(defconstant +xs-set-cr+ 25)       ; A: the register, B: the value
(defconstant +xs-dr+ 26)           ; A: the register -> its value
(defconstant +xs-set-dr+ 27)       ; A: the register, B: the value
(defconstant +xs-invlpg+ 28)       ; A: the address
(defconstant +xs-invd+ 29)
(defconstant +xs-rdmsr+ 30)
(defconstant +xs-wrmsr+ 31)
(defconstant +xs-rdtsc+ 32)
(defconstant +xs-retf+ 33)         ; A: the operand size in bytes, B: the bytes to release
(defconstant +xs-jmpf+ 34)         ; A: the address of the far pointer, B: the offset's size in bytes
(defconstant +xs-callf+ 35)        ; A: the address of the far pointer, B: the offset's size in bytes
(defconstant +xs-push-sreg+ 36)    ; A: the segment register, B: the size in bytes
(defconstant +xs-pop-sreg+ 37)     ; A: the segment register, B: the size in bytes
(defconstant +xs-lsl+ 38)          ; A: the selector -> the limit, or 2^32 when it has none (ZF 0)
(defconstant +xs-ins+ 39)          ; A: the size in bytes: one INS (the port DX to [RDI])
(defconstant +xs-outs+ 40)         ; A: the size in bytes: one OUTS ([RSI] to the port DX)
(defconstant +xs-rdmsrlist+ 41)
(defconstant +xs-wrmsrlist+ 42)
(defconstant +xs-rdpmc+ 43)
(defconstant +xs-invpcid+ 44)      ; A: type (r64), B: descriptor address (m128)
(defconstant +xs-lkgs+ 45)         ; A: selector (r/m16)
(defconstant +xs-monitor+ 46)
(defconstant +xs-mwait+ 47)
(defconstant +xs-pconfig+ 48)
(defconstant +xs-rsm+ 49)
(defconstant +xs-sysenter+ 50)
(defconstant +xs-sysexit+ 51)      ; A: operand size in bytes (4 compatibility, 8 64-bit)
(defconstant +xs-erets+ 52)
(defconstant +xs-eretu+ 53)
(defconstant +xs-verr+ 54)         ; A: selector -> 1 if readable (ZF=1), 0 otherwise (ZF=0)
(defconstant +xs-verw+ 55)         ; A: selector -> 1 if writable (ZF=1), 0 otherwise (ZF=0)
(defconstant +xs-xsetbv+ 56)       ; A: XCR index (ECX), B: value (EDX:EAX)
(defconstant +xs-xsaves+ 57)       ; A: save area address, B: 0 XSAVES / 1 XSAVES64
(defconstant +xs-xrstors+ 58)      ; A: save area address, B: 0 XRSTORS / 1 XRSTORS64
(defconstant +xs-clrssbsy+ 59)     ; A: token address (m64)
(defconstant +xs-setssbsy+ 60)

(declaim (notinline x86-sys))
(defun x86-sys (cpu op a b c)
  "system operation OP with the operands A, B, C -> its value; a machine with a system level defines it again"
  (declare (type x86 cpu) (type u8 op) (type u64 a b c) (ignorable cpu op a b c))
  (setf (x86-fault cpu) 7)                        ; #UD (state.lisp's kinds: the vector + 1)
  0)

;;; ---- the processor's state ---------------------------------------------------------------

(defx86 hlt "F4" () (:asm "HLT") (:page "HLT") (:opsize 32) (x86-sys cpu +xs-hlt+ 0 0 0))
(defx86 cli "FA" () (:asm "CLI") (:page "CLI") (:opsize 32) (x86-sys cpu +xs-cli+ 0 0 0))
(defx86 sti "FB" () (:asm "STI") (:page "STI") (:opsize 32) (x86-sys cpu +xs-sti+ 0 0 0))
(defx86 pushf "9C" () (:asm "PUSHF") (:page "PUSHF/PUSHFD/PUSHFQ") (:opsize 16) (x86-sys cpu +xs-pushf+ 2 0 0))
(defx86 pushfq "9C" () (:asm "PUSHFQ") (:page "PUSHF/PUSHFD/PUSHFQ") (:opsize 64) (x86-sys cpu +xs-pushf+ 8 0 0))
(defx86 popf "9D" () (:asm "POPF") (:page "POPF/POPFD/POPFQ") (:opsize 16) (x86-sys cpu +xs-popf+ 2 0 0))
(defx86 popfq "9D" () (:asm "POPFQ") (:page "POPF/POPFD/POPFQ") (:opsize 64) (x86-sys cpu +xs-popf+ 8 0 0))
(defx86 rdtsc "0F 31" () (:asm "RDTSC") (:page "RDTSC") (:opsize 32) (x86-sys cpu +xs-rdtsc+ 0 0 0))
(defx86 rdmsr "0F 32" () (:asm "RDMSR") (:page "RDMSR") (:opsize 32) (x86-sys cpu +xs-rdmsr+ 0 0 0))
(defx86 wrmsr "0F 30" () (:asm "WRMSR") (:page "WRMSR") (:opsize 32) (x86-sys cpu +xs-wrmsr+ 0 0 0))
(defx86 wrmsrns "NP 0F 01 C6" () (:asm "WRMSRNS") (:page "WRMSRNS") (:opsize 32) (:cpuid :wrmsrns)
  (x86-sys cpu +xs-wrmsr+ 0 0 0))
(defx86 rdmsrlist "F2 0F 01 C6" () (:asm "RDMSRLIST") (:page "RDMSRLIST") (:opsize 32) (:cpuid :msrlist)
  (x86-sys cpu +xs-rdmsrlist+ 0 0 0))
(defx86 wrmsrlist "F3 0F 01 C6" () (:asm "WRMSRLIST") (:page "WRMSRLIST") (:opsize 32) (:cpuid :msrlist)
  (x86-sys cpu +xs-wrmsrlist+ 0 0 0))
(defx86 rdpmc "0F 33" () (:asm "RDPMC") (:page "RDPMC") (:opsize 32) (x86-sys cpu +xs-rdpmc+ 0 0 0))
(defx86 invd "0F 08" () (:asm "INVD") (:page "INVD") (:opsize 32) (x86-sys cpu +xs-invd+ 0 0 0))
(defx86 wbinvd "0F 09" () (:asm "WBINVD") (:page "WBINVD") (:opsize 32) (x86-sys cpu +xs-invd+ 0 0 0))
(defx86 wbnoinvd "F3 0F 09" () (:asm "WBNOINVD") (:page "WBNOINVD") (:opsize 32) (:cpuid :wbnoinvd)
  (x86-sys cpu +xs-invd+ 0 0 0))
(defx86 clts "0F 06" () (:asm "CLTS") (:page "CLTS") (:opsize 32) (x86-sys cpu +xs-clts+ 0 0 0))
(defx86 invlpg.m "0F 01 /7" ((src :rm mem 8 :r :mem 8)) (:asm "INVLPG m") (:page "INVLPG") (:opsize 32)
  (x86-sys cpu +xs-invlpg+ src-ea 0 0))
(defx86 invpcid.r64.m128 "66 0F 38 82 /r" ((dest :reg gpr 64 :r) (src :rm mem 128 :r :mem 128))
  (:asm "INVPCID r64, m128") (:page "INVPCID") (:opsize 64) (:cpuid :invpcid)
  (x86-sys cpu +xs-invpcid+ dest src-ea 0))
(defx86 monitor "0F 01 C8" () (:asm "MONITOR") (:page "MONITOR") (:opsize 32) (x86-sys cpu +xs-monitor+ 0 0 0))
(defx86 mwait "0F 01 C9" () (:asm "MWAIT") (:page "MWAIT") (:opsize 32) (x86-sys cpu +xs-mwait+ 0 0 0))
(defx86 pconfig "NP 0F 01 C5" () (:asm "PCONFIG") (:page "PCONFIG") (:opsize 32) (:cpuid :pconfig)
  (x86-sys cpu +xs-pconfig+ 0 0 0))
(defx86 rsm "0F AA" () (:asm "RSM") (:page "RSM") (:opsize 32) (x86-sys cpu +xs-rsm+ 0 0 0))
(defx86 xsetbv "NP 0F 01 D1" () (:asm "XSETBV") (:page "XSETBV") (:opsize 32)
  (x86-sys cpu +xs-xsetbv+ (wrap 32 rcx) (logior (wrap 32 rax) (ash (wrap 32 rdx) 32)) 0))
(defx86 xsaves.mem "NP 0F C7 /5" ((dest :rm mem 64 :w :mem 8)) (:asm "XSAVES mem") (:page "XSAVES")
  (:opsize 32) (:cpuid :xss) (x86-sys cpu +xs-xsaves+ dest-ea 0 0))
(defx86 xsaves64.mem "NP REX.W + 0F C7 /5" ((dest :rm mem 64 :w :mem 8)) (:asm "XSAVES64 mem") (:page "XSAVES")
  (:opsize 64) (:cpuid :xss) (x86-sys cpu +xs-xsaves+ dest-ea 1 0))
(defx86 xrstors.mem "NP 0F C7 /3" ((src :rm mem 64 :r :mem 8)) (:asm "XRSTORS mem") (:page "XRSTORS")
  (:opsize 32) (:cpuid :xss) (x86-sys cpu +xs-xrstors+ src-ea 0 0))
(defx86 xrstors64.mem "NP REX.W + 0F C7 /3" ((src :rm mem 64 :r :mem 8)) (:asm "XRSTORS64 mem") (:page "XRSTORS")
  (:opsize 64) (:cpuid :xss) (x86-sys cpu +xs-xrstors+ src-ea 1 0))
(defx86 clrssbsy.m64 "F3 0F AE /6" ((dest :rm mem 64 :rw :mem 64)) (:asm "CLRSSBSY m64") (:page "CLRSSBSY")
  (:opsize 32) (:cpuid :cet-ss) (x86-sys cpu +xs-clrssbsy+ dest-ea 0 0))
(defx86 setssbsy "F3 0F 01 E8" () (:asm "SETSSBSY") (:page "SETSSBSY") (:opsize 32) (:cpuid :cet-ss)
  (x86-sys cpu +xs-setssbsy+ 0 0 0))

;; MOV to and from CRn and DRn: 64-bit operands whatever REX.W; the r/m a register whatever the mod
;; ("the 2 bits in the mod field are ignored"; this decoder takes mod 11 only); REX.R names CR8
(defx86 mov.r64.cr "0F 20 /r" ((dest :rm gpr 64 :w) (src :reg gpr 64 :r)) (:asm "MOV r64, CR0-CR8")
  (:page "MOV-Move to/from Control Registers") (:opsize 64)
  (setq dest (x86-sys cpu +xs-cr+ src-n 0 0)))
(defx86 mov.cr.r64 "0F 22 /r" ((dest :reg gpr 64 :w) (src :rm gpr 64 :r)) (:asm "MOV CR0-CR8, r64")
  (:page "MOV-Move to/from Control Registers") (:opsize 64)
  (x86-sys cpu +xs-set-cr+ dest-n src 0))
(defx86 mov.r64.dr "0F 21 /r" ((dest :rm gpr 64 :w) (src :reg gpr 64 :r)) (:asm "MOV r64, DR0-DR7")
  (:page "MOV-Move to/from Debug Registers") (:opsize 64)
  (setq dest (x86-sys cpu +xs-dr+ src-n 0 0)))
(defx86 mov.dr.r64 "0F 23 /r" ((dest :reg gpr 64 :w) (src :rm gpr 64 :r)) (:asm "MOV DR0-DR7, r64")
  (:page "MOV-Move to/from Debug Registers") (:opsize 64)
  (x86-sys cpu +xs-set-dr+ dest-n src 0))

(defx86 lmsw.r/m16 "0F 01 /6" ((src :rm gpr 16 :r :mem 16)) (:asm "LMSW r/m16") (:page "LMSW") (:opsize 32)
  (x86-sys cpu +xs-lmsw+ src 0 0))
(defx86 smsw.r/m16 "0F 01 /4" ((dest :rm gpr 16 :w :mem 16)) (:asm "SMSW r/m16") (:page "SMSW") (:opsize 16)
  (setq dest (wrap 16 (x86-sys cpu +xs-smsw+ 0 0 0))))
(defx86 smsw.r32/m16 "0F 01 /4" ((dest :rm gpr 32 :w :mem 16)) (:asm "SMSW r32/m16") (:page "SMSW") (:opsize 32)
  (setq dest (wrap 32 (x86-sys cpu +xs-smsw+ 0 0 0))))
(defx86 smsw.r64/m16 "REX.W + 0F 01 /4" ((dest :rm gpr 64 :w :mem 16)) (:asm "SMSW r64/m16") (:page "SMSW")
  (:opsize 64)
  (setq dest (x86-sys cpu +xs-smsw+ 0 0 0)))

;;; ---- descriptor tables --------------------------------------------------------------------

;; LGDT and LIDT m16&64: 64-bit mode's operand is a limit of 16 bits and a base of 64 whatever the
;; operand size; SGDT and SIDT store them so ([SDM] LGDT/LIDT, SGDT, SIDT)
(defx86 lgdt.m "0F 01 /2" ((src :rm mem 64 :r :mem 8)) (:asm "LGDT m16&64") (:page "LGDT/LIDT") (:opsize 32)
  (x86-sys cpu +xs-dt-load+ src-ea 0 0))
(defx86 lidt.m "0F 01 /3" ((src :rm mem 64 :r :mem 8)) (:asm "LIDT m16&64") (:page "LGDT/LIDT") (:opsize 32)
  (x86-sys cpu +xs-dt-load+ src-ea 1 0))
(defx86 sgdt.m "0F 01 /0" ((dest :rm mem 64 :w :mem 8)) (:asm "SGDT m") (:page "SGDT") (:opsize 32)
  (x86-sys cpu +xs-dt-store+ dest-ea 0 0))
(defx86 sidt.m "0F 01 /1" ((dest :rm mem 64 :w :mem 8)) (:asm "SIDT m") (:page "SIDT") (:opsize 32)
  (x86-sys cpu +xs-dt-store+ dest-ea 1 0))
(defx86 lldt.r/m16 "0F 00 /2" ((src :rm gpr 16 :r :mem 16)) (:asm "LLDT r/m16") (:page "LLDT") (:opsize 32)
  (x86-sys cpu +xs-lldt+ src 0 0))
(defx86 ltr.r/m16 "0F 00 /3" ((src :rm gpr 16 :r :mem 16)) (:asm "LTR r/m16") (:page "LTR") (:opsize 32)
  (x86-sys cpu +xs-ltr+ src 0 0))
(defx86 sldt.r/m16 "0F 00 /0" ((dest :rm gpr 16 :w :mem 16)) (:asm "SLDT r/m16") (:page "SLDT") (:opsize 16)
  (setq dest (wrap 16 (x86-sys cpu +xs-sldt+ 0 0 0))))
(defx86 str.r/m16 "0F 00 /1" ((dest :rm gpr 16 :w :mem 16)) (:asm "STR r/m16") (:page "STR") (:opsize 16)
  (setq dest (wrap 16 (x86-sys cpu +xs-str+ 0 0 0))))
;; VERR / VERW (gen/gp.lisp's m~5, m~6): verify segment readability/writability, setting ZF accordingly
(defx86 m~5 "0F 00 /4" ((src :rm gpr 16 :r :mem 16)) (:asm "VERR r/m16") (:page "VERR/VERW") (:opsize 32)
  (setq zf (if (/= (x86-sys cpu +xs-verr+ src 0 0) 0) 1 0)))
(defx86 m~6 "0F 00 /5" ((src :rm gpr 16 :r :mem 16)) (:asm "VERW r/m16") (:page "VERR/VERW") (:opsize 32)
  (setq zf (if (/= (x86-sys cpu +xs-verw+ src 0 0) 0) 1 0)))
(defx86 lkgs.r/m16 "F2 0F 00 /6" ((src :rm gpr 16 :r :mem 16)) (:asm "LKGS r/m16") (:page "LKGS") (:opsize 16)
  (x86-sys cpu +xs-lkgs+ src 0 0))
;; LSL: the segment limit of a selector the CPL may see, ZF set; else ZF clear and the destination kept
(defx86 lsl.r32.r32/m16 "0F 03 /r" ((dest :reg gpr 32 :rw) (src :rm gpr 32 :r :mem 16)) (:asm "LSL r32, r32/m16")
  (:page "LSL") (:opsize 32)
  (let ((l (x86-sys cpu +xs-lsl+ (wrap 16 src) 0 0)))
    (if (logbitp 32 l)
        (set-reg rflags (logand (reg rflags) (wrap 64 (lognot #x40))))
        (progn (setq dest (wrap 32 l)) (set-reg rflags (logior (reg rflags) #x40))))))
(defx86 lsl.r64.r32/m16 "REX.W + 0F 03 /r" ((dest :reg gpr 64 :rw) (src :rm gpr 32 :r :mem 16))
  (:asm "LSL r64, r32/m16") (:page "LSL") (:opsize 64)
  (let ((l (x86-sys cpu +xs-lsl+ (wrap 16 src) 0 0)))
    (if (logbitp 32 l)
        (set-reg rflags (logand (reg rflags) (wrap 64 (lognot #x40))))
        (progn (setq dest (wrap 32 l)) (set-reg rflags (logior (reg rflags) #x40))))))

;;; ---- segment registers --------------------------------------------------------------------

(defx86 mov.sreg.r/m16 "8E /r" ((dest :reg sreg 16 :w) (src :rm gpr 16 :r :mem 16)) (:asm "MOV Sreg, r/m16")
  (:page "MOV") (:opsize 32)
  (x86-sys cpu +xs-load-sreg+ dest-n src 0))
(defx86 mov.sreg.r/m64 "REX.W + 8E /r" ((dest :reg sreg 16 :w) (src :rm gpr 64 :r :mem 64)) (:asm "MOV Sreg, r/m64")
  (:page "MOV") (:opsize 64)
  (x86-sys cpu +xs-load-sreg+ dest-n (wrap 16 src) 0))
(defx86 push.fs "0F A0" () (:asm "PUSH FS") (:page "PUSH") (:opsize 64) (x86-sys cpu +xs-push-sreg+ 4 8 0))
(defx86 push.gs "0F A8" () (:asm "PUSH GS") (:page "PUSH") (:opsize 64) (x86-sys cpu +xs-push-sreg+ 5 8 0))
(defx86 pop.fs "0F A1" () (:asm "POP FS") (:page "POP") (:opsize 64) (x86-sys cpu +xs-pop-sreg+ 4 8 0))
(defx86 pop.gs "0F A9" () (:asm "POP GS") (:page "POP") (:opsize 64) (x86-sys cpu +xs-pop-sreg+ 5 8 0))
(defx86 swapgs "0F 01 F8" () (:asm "SWAPGS") (:page "SWAPGS") (:opsize 32) (x86-sys cpu +xs-swapgs+ 0 0 0))

;;; ---- I/O ports ----------------------------------------------------------------------------

(defx86 in.al.imm8 "E4 ib" ((dest :fixed gpr 8 :w :fixed 0) (src :imm imm 8 :r))
  (:asm "IN AL, imm8") (:page "IN") (:opsize 8)
  (setq dest (wrap 8 (x86-sys cpu +xs-in+ src 8 0))))
(defx86 in.ax.imm8 "E5 ib" ((dest :fixed gpr 16 :w :fixed 0) (src :imm imm 8 :r))
  (:asm "IN AX, imm8") (:page "IN") (:opsize 16)
  (setq dest (wrap 16 (x86-sys cpu +xs-in+ src 16 0))))
(defx86 in.eax.imm8 "E5 ib" ((dest :fixed gpr 32 :w :fixed 0) (src :imm imm 8 :r))
  (:asm "IN EAX, imm8") (:page "IN") (:opsize 32)
  (setq dest (wrap 32 (x86-sys cpu +xs-in+ src 32 0))))
(defx86 in.al.dx "EC" ((dest :fixed gpr 8 :w :fixed 0) (src :fixed gpr 16 :r :fixed 2))
  (:asm "IN AL, DX") (:page "IN") (:opsize 8)
  (setq dest (wrap 8 (x86-sys cpu +xs-in+ src 8 0))))
(defx86 in.ax.dx "ED" ((dest :fixed gpr 16 :w :fixed 0) (src :fixed gpr 16 :r :fixed 2))
  (:asm "IN AX, DX") (:page "IN") (:opsize 16)
  (setq dest (wrap 16 (x86-sys cpu +xs-in+ src 16 0))))
(defx86 in.eax.dx "ED" ((dest :fixed gpr 32 :w :fixed 0) (src :fixed gpr 16 :r :fixed 2))
  (:asm "IN EAX, DX") (:page "IN") (:opsize 32)
  (setq dest (wrap 32 (x86-sys cpu +xs-in+ src 32 0))))
(defx86 out.imm8.al "E6 ib" ((dest :imm imm 8 :r) (src :fixed gpr 8 :r :fixed 0))
  (:asm "OUT imm8, AL") (:page "OUT") (:opsize 8)
  (x86-sys cpu +xs-out+ dest 8 src))
(defx86 out.imm8.ax "E7 ib" ((dest :imm imm 8 :r) (src :fixed gpr 16 :r :fixed 0))
  (:asm "OUT imm8, AX") (:page "OUT") (:opsize 16)
  (x86-sys cpu +xs-out+ dest 16 src))
(defx86 out.imm8.eax "E7 ib" ((dest :imm imm 8 :r) (src :fixed gpr 32 :r :fixed 0))
  (:asm "OUT imm8, EAX") (:page "OUT") (:opsize 32)
  (x86-sys cpu +xs-out+ dest 32 src))
(defx86 out.dx.al "EE" ((dest :fixed gpr 16 :r :fixed 2) (src :fixed gpr 8 :r :fixed 0))
  (:asm "OUT DX, AL") (:page "OUT") (:opsize 8)
  (x86-sys cpu +xs-out+ dest 8 src))
(defx86 out.dx.ax "EF" ((dest :fixed gpr 16 :r :fixed 2) (src :fixed gpr 16 :r :fixed 0))
  (:asm "OUT DX, AX") (:page "OUT") (:opsize 16)
  (x86-sys cpu +xs-out+ dest 16 src))
(defx86 out.dx.eax "EF" ((dest :fixed gpr 16 :r :fixed 2) (src :fixed gpr 32 :r :fixed 0))
  (:asm "OUT DX, EAX") (:page "OUT") (:opsize 32)
  (x86-sys cpu +xs-out+ dest 32 src))

;;; ---- LOOP, LOOPE, LOOPNE ---------------------------------------------------------------------

;; RCX less one, and the jump while it is not 0 (and ZF 1, 0): their SDM page has no operation the
;; generator reads (gen/gp.lisp leaves them unread); 64-bit mode's count is RCX ([SDM] LOOP/LOOPcc;
;; an address-size prefix's ECX is not described)
(defx86 loop.rel8 "E2 cb" ((src :imm rel 8 :r)) (:asm "LOOP rel8") (:page "LOOP/LOOPcc") (:opsize 64)
  (setq rcx (wrap 64 (- rcx 1)))
  (when (/= rcx 0) (setq rip (wrap 64 (+ rip (sext 8 src))))))
(defx86 loope.rel8 "E1 cb" ((src :imm rel 8 :r)) (:asm "LOOPE rel8") (:page "LOOP/LOOPcc") (:opsize 64)
  (setq rcx (wrap 64 (- rcx 1)))
  (when (and (/= rcx 0) (= zf 1)) (setq rip (wrap 64 (+ rip (sext 8 src))))))
(defx86 loopne.rel8 "E0 cb" ((src :imm rel 8 :r)) (:asm "LOOPNE rel8") (:page "LOOP/LOOPcc") (:opsize 64)
  (setq rcx (wrap 64 (- rcx 1)))
  (when (and (/= rcx 0) (= zf 0)) (setq rip (wrap 64 (+ rip (sext 8 src))))))

;;; ---- INS, OUTS --------------------------------------------------------------------------------

;; one element each, RDI or RSI stepped by DF; a REP prefix repeats them (guest.lisp's string forms); the
;; segment is ES's or DS's, whose base 64-bit mode ignores (a segment override and an address-size prefix
;; are not described)
(defx86 insb "6C" () (:asm "INSB") (:page "INS/INSB/INSW/INSD") (:opsize 32) (x86-sys cpu +xs-ins+ 1 0 0))
(defx86 insw "6D" () (:asm "INSW") (:page "INS/INSB/INSW/INSD") (:opsize 16) (x86-sys cpu +xs-ins+ 2 0 0))
(defx86 insd "6D" () (:asm "INSD") (:page "INS/INSB/INSW/INSD") (:opsize 32) (x86-sys cpu +xs-ins+ 4 0 0))
(defx86 outsb "6E" () (:asm "OUTSB") (:page "OUTS/OUTSB/OUTSW/OUTSD") (:opsize 32) (x86-sys cpu +xs-outs+ 1 0 0))
(defx86 outsw "6F" () (:asm "OUTSW") (:page "OUTS/OUTSB/OUTSW/OUTSD") (:opsize 16) (x86-sys cpu +xs-outs+ 2 0 0))
(defx86 outsd "6F" () (:asm "OUTSD") (:page "OUTS/OUTSB/OUTSW/OUTSD") (:opsize 32) (x86-sys cpu +xs-outs+ 4 0 0))

;;; ---- interrupts and far transfers ----------------------------------------------------------

(defx86 int.imm8 "CD ib" ((src :imm imm 8 :r)) (:asm "INT imm8") (:page "INT n/INTO/INT3/INT1") (:opsize 32)
  (x86-sys cpu +xs-int+ src 0 0))
(defx86 int3 "CC" () (:asm "INT3") (:page "INT n/INTO/INT3/INT1") (:opsize 32) (x86-sys cpu +xs-int+ 3 1 0))
(defx86 int1 "F1" () (:asm "INT1") (:page "INT n/INTO/INT3/INT1") (:opsize 32) (x86-sys cpu +xs-int+ 1 2 0))
(defx86 iret "CF" () (:asm "IRET") (:page "IRET/IRETD/IRETQ") (:opsize 16) (x86-sys cpu +xs-iret+ 2 0 0))
(defx86 iretd "CF" () (:asm "IRETD") (:page "IRET/IRETD/IRETQ") (:opsize 32) (x86-sys cpu +xs-iret+ 4 0 0))
(defx86 iretq "REX.W + CF" () (:asm "IRETQ") (:page "IRET/IRETD/IRETQ") (:opsize 64) (x86-sys cpu +xs-iret+ 8 0 0))
(defx86 syscall "0F 05" () (:asm "SYSCALL") (:page "SYSCALL") (:opsize 32) (x86-sys cpu +xs-syscall+ 0 0 0))
(defx86 sysret "0F 07" () (:asm "SYSRET") (:page "SYSRET") (:opsize 32) (x86-sys cpu +xs-sysret+ 4 0 0))
(defx86 sysret~2 "REX.W + 0F 07" () (:asm "SYSRET") (:page "SYSRET") (:opsize 64) (x86-sys cpu +xs-sysret+ 8 0 0))
(defx86 sysenter "0F 34" () (:asm "SYSENTER") (:page "SYSENTER") (:opsize 32) (x86-sys cpu +xs-sysenter+ 0 0 0))
(defx86 sysexit "0F 35" () (:asm "SYSEXIT") (:page "SYSEXIT") (:opsize 32) (x86-sys cpu +xs-sysexit+ 4 0 0))
(defx86 sysexit~2 "REX.W + 0F 35" () (:asm "SYSEXIT") (:page "SYSEXIT") (:opsize 64) (x86-sys cpu +xs-sysexit+ 8 0 0))
(defx86 erets "F2 0F 01 CA" () (:asm "ERETS") (:page "ERETS") (:opsize 32) (x86-sys cpu +xs-erets+ 0 0 0))
(defx86 eretu "F3 0F 01 CA" () (:asm "ERETU") (:page "ERETU") (:opsize 32) (x86-sys cpu +xs-eretu+ 0 0 0))
(defx86 ret~2 "CB" () (:asm "RET") (:page "RET") (:opsize 32) (x86-sys cpu +xs-retf+ 4 0 0))
(defx86 retq.far "REX.W + CB" () (:asm "RET") (:page "RET") (:opsize 64) (x86-sys cpu +xs-retf+ 8 0 0))
(defx86 ret.imm16~2 "CA iw" ((src :imm imm 16 :r)) (:asm "RET imm16") (:page "RET") (:opsize 32)
  (x86-sys cpu +xs-retf+ 4 src 0))
(defx86 retq.far.imm16 "REX.W + CA iw" ((src :imm imm 16 :r)) (:asm "RET imm16") (:page "RET") (:opsize 64)
  (x86-sys cpu +xs-retf+ 8 src 0))
(defx86 jmp.m16.32 "FF /5" ((src :rm mem 64 :r :mem 8)) (:asm "JMP m16:32") (:page "JMP") (:opsize 32)
  (x86-sys cpu +xs-jmpf+ src-ea 4 0))
(defx86 jmp.m16.64 "REX.W + FF /5" ((src :rm mem 64 :r :mem 8)) (:asm "JMP m16:64") (:page "JMP") (:opsize 64)
  (x86-sys cpu +xs-jmpf+ src-ea 8 0))
(defx86 call.m16.32 "FF /3" ((src :rm mem 64 :r :mem 8)) (:asm "CALL m16:32") (:page "CALL") (:opsize 32)
  (x86-sys cpu +xs-callf+ src-ea 4 0))
(defx86 call.m16.64 "REX.W + FF /3" ((src :rm mem 64 :r :mem 8)) (:asm "CALL m16:64") (:page "CALL") (:opsize 64)
  (x86-sys cpu +xs-callf+ src-ea 8 0))
