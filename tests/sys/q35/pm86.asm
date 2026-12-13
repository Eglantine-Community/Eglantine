; pm86.asm - a boot sector for tests/sys/q35 (boot.cmake): call gates, a 16-bit TSS, the I/O bit map, virtual-8086 mode.
; SPDX-License-Identifier: GPL-3.0-or-later
;
; The sector reads its next 8 sectors (INT 13h) and enters protected mode ([SDM3] 10.9.1) with a flat
; GDT. Debugcon (port 402h) says each step:
;   P  CPL 0, a 32-bit TSS loaded (ESP0 6000h, an I/O bit map that allows port 402h alone). The switch
;      runs with CS 0003h: CS's low bits are not the CPL until a load of CS in protected mode, so the
;      far jump to the DPL 0 code segment is taken ([SDM3] 10.9.1, real-address mode runs at CPL 0)
;   S  SAHF at CPL 0 with IOPL 3 keeps IOPL ('s' if it cleared it)
;   L  LAR of the code segment and of a null selector ('l' if either is wrong)
;   G  CPL 3 called a 32-bit call gate of DPL 3 with one parameter; at CPL 0 the parameter, the caller's
;      CS, SS and ESP are on the TSS's stack ([SDM3] 6.8.5); RETF 4 releases it from both stacks
;   g  CPL 3 (IOPL 0) writes port 402h through the bit map ([SDM3], Vol. 1, 19.5.2)
;   X  IN from port 80h at CPL 3: #GP(0)
;   T  a CALL to a 16-bit TSS: the task's AX ('T') from it ([SDM3] 9.6)
;   t  its IRET (NT) back to the 32-bit task
;   V  IRETD to virtual-8086 mode with IOPL 3 ([SDM3] 22.2.1), OUT through the bit map
;   i  INT 31h from virtual-8086 mode to a DPL 0 handler, which clears IOPL in the frame and returns
;   v  INT 31h again, at IOPL 0: #GP(0) with VM set in the frame ([SDM3] 22.3.1.1)
;   n  DS nulled by the exit from virtual-8086 mode
;   K  and a newline: the end
bits 16
org 0x7c00
  cli
  xor ax, ax
  mov ds, ax
  mov es, ax
  mov ss, ax
  mov sp, 0x7c00
  mov ax, 0x0208                ; the next 8 sectors to 7E00h (DL the BIOS's drive)
  mov cx, 2
  xor dh, dh
  mov bx, 0x7e00
  int 0x13
  jmp 0:setup
times 510-($-$$) db 0
dw 0xaa55

setup:
  mov di, 0x1000                ; 1000h-6FFFh: the TSSes, the IDT, the stacks
  mov cx, 0x3000
  xor ax, ax
  rep stosw
  mov dword [0x1004], 0x6000    ; the 32-bit TSS: ESP0, SS0, the bit map at 68h
  mov word [0x1008], 0x10
  mov word [0x1066], 0x68
  mov di, 0x1068                ; ports 0-407h denied, but 402h
  mov cx, 0x81
  mov al, 0xff
  rep stosb
  and byte [0x1068 + 0x80], 0xfb
  mov word [0x300e], task16     ; the 16-bit TSS: IP, FLAGS, AX, SP, ES, CS, SS, DS
  mov word [0x3010], 2
  mov word [0x3012], 'T'
  mov word [0x301a], 0x5800
  mov word [0x3022], 0x48
  mov word [0x3024], 0x40
  mov word [0x3026], 0x48
  mov word [0x3028], 0x48
  mov word [0x2000 + 13*8], gp  ; the IDT: #GP and INT 31h (DPL 3), interrupt gates
  mov word [0x2000 + 13*8 + 2], 0x08
  mov word [0x2000 + 13*8 + 4], 0x8e00
  mov word [0x2000 + 0x31*8], int31
  mov word [0x2000 + 0x31*8 + 2], 0x08
  mov word [0x2000 + 0x31*8 + 4], 0xee00
  jmp 0x0003:(rpl3 - 0x30)     ; a real-address CS whose low bits are 3: still CPL 0 after PE is set
rpl3:
  lgdt [gdtr]
  lidt [idtr]
  mov eax, cr0
  or al, 1
  mov cr0, eax
  jmp 0x08:pm32

bits 32
pm32:
  mov ax, 0x10
  mov ds, ax
  mov es, ax
  mov ss, ax
  mov fs, ax
  mov gs, ax
  mov esp, 0x7000
  mov dx, 0x402
  mov al, 'P'
  out dx, al
  push dword 0x3002             ; IOPL 3, then SAHF with AH 0: IOPL stays ([SDM] SAHF writes SF ZF AF PF CF)
  popfd
  xor ah, ah
  sahf
  pushfd
  pop eax
  and eax, 0x3000
  cmp eax, 0x3000
  mov al, 'S'
  je sahf_kept
  mov al, 's'
sahf_kept:
  out dx, al
  push dword 0x2
  popfd
  mov ecx, 0x08                 ; LAR: the code segment's rights (ZF 1, P DPL 0 code, 9Ah or 9Bh), and
  lar eax, ecx                  ; a null selector's none (ZF 0) ([SDM] LAR)
  jnz lar_bad
  and eax, 0xFE00
  cmp eax, 0x9A00
  jne lar_bad
  xor ecx, ecx
  lar eax, ecx
  jz lar_bad
  mov al, 'L'
  jmp lar_said
lar_bad:
  mov al, 'l'
lar_said:
  out dx, al
  mov ax, 0x28
  ltr ax
  push dword 0x23               ; to CPL 3: SS, ESP, EFLAGS (IOPL 0), CS, EIP
  push dword 0x5000
  push dword 0x2
  push dword 0x1b
  push dword ring3
  iretd
ring3:
  mov ax, 0x23
  mov ds, ax
  mov es, ax
  push dword 0x55
  mov ebx, esp
  call 0x33:0                   ; the call gate (RPL 3)
  lea ecx, [ebx + 4]
  cmp esp, ecx
  jne fail
  mov dx, 0x402
  mov al, 'g'
  out dx, al
  in al, 0x80
  jmp fail
gate:
  cmp dword [esp + 8], 0x55     ; EIP, CS, the parameter, ESP, SS
  jne fail
  cmp dword [esp + 4], 0x1b
  jne fail
  cmp dword [esp + 16], 0x23
  jne fail
  mov dx, 0x402
  mov al, 'G'
  out dx, al
  retf 4
gp:
  mov dx, 0x402
  cmp byte [cs:phase], 0
  jne .vm
  mov al, 'X'
  out dx, al
  mov ax, 0x10
  mov ds, ax
  mov es, ax
  mov esp, 0x7000
  call 0x38:0                   ; the 16-bit task
  mov dx, 0x402
  mov al, 't'
  out dx, al
  mov byte [phase], 1
  push dword 0                  ; to virtual-8086 mode: GS, FS, DS, ES, SS, ESP, EFLAGS (VM, IOPL 3), CS, EIP
  push dword 0
  push dword 0
  push dword 0
  push dword 0
  push dword 0x4800
  push dword 0x23002
  push dword 0
  push dword vm86
  iretd
.vm:
  mov cx, ds
  test dword [esp + 12], 0x20000 ; the error code, EIP, CS, EFLAGS
  jz fail
  mov al, 'v'
  out dx, al
  test cx, cx
  jnz fail
  mov al, 'n'
  out dx, al
  mov al, 'K'
  out dx, al
  mov al, 10
  out dx, al
.end:
  hlt
  jmp .end
int31:
  mov dx, 0x402
  mov al, 'i'
  out dx, al
  and dword [esp + 8], ~0x3000  ; EIP, CS, EFLAGS: IOPL 0
  iretd
fail:
  mov dx, 0x402
  mov al, '!'
  out dx, al
.end:
  hlt
  jmp .end

bits 16
task16:
  mov dx, 0x402
  out dx, al
  iret
vm86:
  mov dx, 0x402
  mov al, 'V'
  out dx, al
  int 0x31
  int 0x31
  jmp fail

align 8
gdt:
  dq 0
  dq 0x00cf9a000000ffff         ; 08h code, DPL 0
  dq 0x00cf92000000ffff         ; 10h data, DPL 0
  dq 0x00cffa000000ffff         ; 18h code, DPL 3
  dq 0x00cff2000000ffff         ; 20h data, DPL 3
  dw 0x68 + 0x81, 0x1000        ; 28h the 32-bit TSS (its limit 1 past the bit map: two bytes are read)
  db 0, 0x89, 0, 0
  dw gate, 0x08                 ; 30h a 32-bit call gate, DPL 3, one parameter
  db 1, 0xec
  dw 0
  dw 0x2b, 0x3000               ; 38h the 16-bit TSS
  db 0, 0x81, 0, 0
  dq 0x00009a000000ffff         ; 40h 16-bit code, DPL 0
  dq 0x000092000000ffff         ; 48h 16-bit data, DPL 0
gdtr: dw $ - gdt - 1
  dd gdt
idtr: dw 0x7ff
  dd 0x2000
phase: db 0
