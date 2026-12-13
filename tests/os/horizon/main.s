// SPDX-License-Identifier: GPL-3.0-or-later
// The main module of the loader tests' ExeFS (nxpack.c makes it an NSO,
// after the test rtld, rtld.s): it imports helper_fn (a call through the
// PLT, a JUMP_SLOT) and helper_value (GLOB_DAT, and ABS64 in a table) from
// the subsdk0 module (sub.s), and points at its own data (RELATIVE). The
// rtld applies these, then branches here. It leaves what it got in x0-x3
// and ends with svc #0x7 (ExitProcess).
        .section .text.crt0, "ax"
        .global _start
_start: b       start
        .word   __mod0 - _start
start:  mov     x0, #5
        bl      helper_fn               // x0 = x0 * 3 + helper_value
        mov     x19, x0
        adrp    x1, :got:helper_value
        ldr     x1, [x1, :got_lo12:helper_value]
        ldr     x1, [x1]
        adrp    x2, mine
        ldr     x2, [x2, :lo12:mine]    // &own, RELATIVE
        ldr     x2, [x2]
        adrp    x3, theirs
        ldr     x3, [x3, :lo12:theirs]  // &helper_value, ABS64
        ldr     x3, [x3]
        mov     x0, x19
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
own:    .quad   0x3333333333333333
mine:   .quad   own
theirs: .quad   helper_value
