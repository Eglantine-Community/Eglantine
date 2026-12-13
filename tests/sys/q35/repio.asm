; repio.asm - a boot sector for tests/sys/q35 (boot.cmake): REP INS and REP OUTS repeat ([SDM] Vol. 2B, REP).
; SPDX-License-Identifier: GPL-3.0-or-later
;
; Debugcon (port 402h) says each step:
;   Ro    REP OUTSB of the two bytes "Ro" from DS:SI
;   c     CX 0 and SI past the two bytes after it ('x' if not)
;   QEMU  REP INSB of fw_cfg's signature (selector 510h key 0000h, data 511h) to ES:DI, four bytes, then REP OUTSB
;         of them; 'y' if DI is not past them
;   K     and a newline: the end
; QEMU 11.1.4 (-machine q35) says RocQEMUK for this sector; before REP repeated INS and OUTS, the kit said RxyQK.
bits 16
org 0x7c00
  cli
  cld
  xor ax, ax
  mov ds, ax
  mov es, ax
  mov ss, ax
  mov sp, 0x7c00
  mov dx, 0x402
  mov si, msg
  mov cx, 2
  rep outsb
  mov al, 'c'
  cmp cx, 0
  jne .bad
  cmp si, msg + 2
  je .said
.bad:
  mov al, 'x'
.said:
  out dx, al
  mov dx, 0x510                 ; fw_cfg's selector: key 0, the signature
  xor ax, ax
  out dx, ax
  inc dx                        ; 511h, the data port
  mov di, buf
  mov cx, 4
  rep insb
  cmp di, buf + 4
  je .read
  mov dx, 0x402
  mov al, 'y'
  out dx, al
.read:
  mov dx, 0x402
  mov si, buf
  mov cx, 4
  rep outsb
  mov al, 'K'
  out dx, al
  mov al, 10
  out dx, al
.halt:
  hlt
  jmp .halt
msg: db 'Ro'
buf: db 0, 0, 0, 0
times 510-($-$$) db 0
dw 0xaa55
