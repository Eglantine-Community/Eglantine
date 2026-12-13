// SPDX-License-Identifier: GPL-3.0-or-later
// A one-module program for the loader's tests (nxpack.c makes it an NRO):
// its own symbols reached through the GOT and a pointer table. Linked with
// -Bsymbolic and -z pack-relative-relocs (mkfix.cmake), each of those words
// is a RELR entry. An NRO relocates itself, as libnx's crt0 does
// (__nx_dynamic): the code at start applies the RELR table ([ELF] gABI,
// DT_RELR) before anything reads a pointer, so each word gets the base one
// time if the loader applies none. It leaves what it read in x0-x6 and
// ends with svc #0x7 (ExitProcess).
        .section .text.crt0, "ax"
        .global _start
_start: b       start
        .word   __mod0 - _start         // MOD0's offset (Switchbrew "NSO", "MOD")
        .space  0x78                    // room for the NRO header, 0x10-0x7F
start:  adr     x19, _start             // the base
        adrp    x20, _DYNAMIC
        add     x20, x20, :lo12:_DYNAMIC
        mov     x21, #0                 // DT_RELR's offset
        mov     x22, #0                 // DT_RELRSZ
.Ldyn:  ldp     x9, x10, [x20], #16
        cbz     x9, .Lrelr              // DT_NULL
        cmp     x9, #36                 // DT_RELR
        csel    x21, x10, x21, eq
        cmp     x9, #35                 // DT_RELRSZ
        csel    x22, x10, x22, eq
        b       .Ldyn
.Lrelr: add     x21, x19, x21           // the entries
        add     x22, x21, x22           // their end
        mov     x23, #0                 // the word that the next bitmap starts at
.Lent:  cmp     x21, x22
        b.hs    .Ldone
        ldr     x9, [x21], #8
        tbnz    x9, #0, .Lmap
        add     x23, x19, x9            // an even entry: the offset of a word
        ldr     x10, [x23]
        add     x10, x10, x19
        str     x10, [x23], #8
        b       .Lent
.Lmap:  mov     x24, x23                // a bitmap: bit i, the word i - 1 on
        lsr     x9, x9, #1
.Lbit:  cbz     x9, .Lnext
        tbz     x9, #0, .Lskip
        ldr     x10, [x24]
        add     x10, x10, x19
        str     x10, [x24]
.Lskip: add     x24, x24, #8
        lsr     x9, x9, #1
        b       .Lbit
.Lnext: add     x23, x23, #63 * 8
        b       .Lent
.Ldone: adrp    x0, :got:counter
        ldr     x0, [x0, :got_lo12:counter]
        ldr     x1, [x0]                // counter's value, through the GOT
        adrp    x2, table
        add     x2, x2, :lo12:table
        ldr     x3, [x2]                // &local_a
        ldr     x3, [x3]
        ldr     x4, [x2, #8]            // &local_b
        ldr     x4, [x4]
        ldr     x5, [x2, #16]           // &counter
        sub     x5, x5, x0              // 0 when the table and the GOT agree
        adrp    x6, zeroed
        ldr     x6, [x6, :lo12:zeroed]  // BSS reads zero
        svc     #0x7

        .section .rodata
        .p2align 2
        .hidden __bss_start
        .hidden _end
__mod0: .ascii  "MOD0"
        .word   _DYNAMIC - __mod0
        .word   __bss_start - __mod0
        .word   _end - __mod0
        .word   0, 0, 0

        .data
        .p2align 3
        .global counter
counter: .quad  0x0123456789ABCDEF
local_a: .quad  0x1111111111111111
local_b: .quad  0x2222222222222222
table:  .quad   local_a
        .quad   local_b
        .quad   counter

        .bss
        .p2align 3
zeroed: .quad   0
