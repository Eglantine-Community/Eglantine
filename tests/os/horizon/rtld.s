// SPDX-License-Identifier: GPL-3.0-or-later
// A small rtld for the loader's ExeFS tests (nxpack.c makes it an NSO, the
// ExeFS's first module). On the console the loader only places the
// modules, and rtld relocates them and binds their symbols (Switchbrew
// "Rtld"). This one does the same for the test programs:
//   * it finds the modules: itself, then each module right after the
//     previous one's end (MOD0's BSS end, up to a page), while the word at
//     +4 names a MOD0;
//   * for each module, in load order: its RELA table and its jump slots
//     (RELATIVE: B + A; ABS64, GLOB_DAT, JUMP_SLOT: S + A) and its RELR
//     table ([AAELF64] 5.7.12, [ELF] gABI DT_RELR). S is the first global
//     or weak definition of the name in load order (st_shndx not 0), each
//     module's symbol count from DT_HASH's nchain; a type it does not know
//     ends the run with brk #1, a symbol no module defines with brk #2;
//   * then it branches to the second module (main) with the stack as given.
// It has no relocation of its own: it is linked with -Bsymbolic and reads
// its data PC-relative. At most 8 modules.
        .section .text.crt0, "ax"
        .global _start
_start: b       start
        .word   __mod0 - _start
start:  mov     x28, sp
        adr     x9, _start
        adrp    x20, mods
        add     x20, x20, :lo12:mods     // 8 records of 5 words: base, symtab, strtab, nsyms, dynamic
        mov     x21, #0                  // the module count
.Lfind: ldr     w10, [x9, #4]            // MOD0's offset
        add     x11, x9, x10
        ldr     w12, [x11]
        movz    w13, #0x4f4d             // "MO"
        movk    w13, #0x3044, lsl #16    // "D0"
        cmp     w12, w13
        b.ne    .Lfound
        ldrsw   x12, [x11, #4]           // the dynamic table, from MOD0
        add     x12, x11, x12
        mov     x13, #40
        madd    x14, x21, x13, x20
        str     x9, [x14]
        str     x12, [x14, #32]
        mov     x0, x14
        bl      dynscan                  // symtab, strtab, nsyms
        add     x21, x21, #1
        ldrsw   x12, [x11, #12]          // MOD0's BSS end
        add     x9, x11, x12
        add     x9, x9, #0xfff
        and     x9, x9, #~0xfff
        cmp     x21, #8
        b.lo    .Lfind
.Lfound:
        mov     x22, #0                  // each module in load order
.Lmod:  cmp     x22, x21
        b.hs    .Lmain
        mov     x13, #40
        madd    x23, x22, x13, x20       // its record
        bl      relocate
        add     x22, x22, #1
        b       .Lmod
.Lmain: ldr     x9, [x20, #40]           // the second module's base: main
        mov     sp, x28
        br      x9

// x0: a record: fill its symtab, strtab and nsyms from its dynamic table
dynscan:
        ldr     x1, [x0]                 // the base
        ldr     x2, [x0, #32]
.Lds:   ldp     x3, x4, [x2], #16
        cbz     x3, .Ldsend
        add     x4, x4, x1
        cmp     x3, #6                   // DT_SYMTAB
        b.ne    1f
        str     x4, [x0, #8]
1:      cmp     x3, #5                   // DT_STRTAB
        b.ne    2f
        str     x4, [x0, #16]
2:      cmp     x3, #4                   // DT_HASH: nchain at +4
        b.ne    .Lds
        ldr     w5, [x4, #4]
        str     x5, [x0, #24]
        b       .Lds
.Ldsend:
        ret

// x23: the record of the module to relocate; x20, x21: the modules
relocate:
        stp     x29, x30, [sp, #-16]!
        ldr     x24, [x23]               // B
        ldr     x2, [x23, #32]
        mov     x25, #0                  // DT_RELA
        mov     x26, #0                  // DT_RELASZ
        mov     x27, #0                  // DT_JMPREL
        mov     x19, #0                  // DT_PLTRELSZ
        mov     x5, #0                   // DT_RELR
        mov     x6, #0                   // DT_RELRSZ
.Lrd:   ldp     x3, x4, [x2], #16
        cbz     x3, .Lrdend
        cmp     x3, #7
        csel    x25, x4, x25, eq
        cmp     x3, #8
        csel    x26, x4, x26, eq
        cmp     x3, #23
        csel    x27, x4, x27, eq
        cmp     x3, #2
        csel    x19, x4, x19, eq
        cmp     x3, #36
        csel    x5, x4, x5, eq
        cmp     x3, #35
        csel    x6, x4, x6, eq
        b       .Lrd
.Lrdend:
        stp     x5, x6, [sp, #-16]!
        add     x0, x24, x25
        mov     x1, x26
        bl      rela
        add     x0, x24, x27
        mov     x1, x19
        bl      rela
        ldp     x5, x6, [sp], #16
        add     x5, x24, x5              // the RELR entries
        add     x6, x5, x6               // their end
        mov     x7, #0                   // the word the next bitmap starts at
.Lent:  cmp     x5, x6
        b.hs    .Lrelrend
        ldr     x9, [x5], #8
        tbnz    x9, #0, .Lmap
        add     x7, x24, x9
        ldr     x10, [x7]
        add     x10, x10, x24
        str     x10, [x7], #8
        b       .Lent
.Lmap:  mov     x8, x7
        lsr     x9, x9, #1
.Lbit:  cbz     x9, .Lnext
        tbz     x9, #0, .Lskip
        ldr     x10, [x8]
        add     x10, x10, x24
        str     x10, [x8]
.Lskip: add     x8, x8, #8
        lsr     x9, x9, #1
        b       .Lbit
.Lnext: add     x7, x7, #63 * 8
        b       .Lent
.Lrelrend:
        ldp     x29, x30, [sp], #16
        ret

// x0: RELA entries, x1: their size; x24: B, x23: the module's record
rela:
        stp     x29, x30, [sp, #-16]!
        stp     x19, x22, [sp, #-16]!
        mov     x19, x0
        add     x22, x0, x1
.Lrela: cmp     x19, x22
        b.hs    .Lrelaend
        ldp     x9, x10, [x19]           // r_offset, r_info
        ldr     x11, [x19, #16]          // r_addend
        add     x19, x19, #24
        add     x9, x9, x24              // the place
        mov     w12, w10                 // the type
        cmp     w12, #1027               // RELATIVE
        b.ne    1f
        add     x11, x11, x24
        str     x11, [x9]
        b       .Lrela
1:      cmp     w12, #257                // ABS64
        b.eq    2f
        cmp     w12, #1025               // GLOB_DAT
        b.eq    2f
        cmp     w12, #1026               // JUMP_SLOT
        b.eq    2f
        brk     #1
2:      lsr     x10, x10, #32            // the symbol's index
        ldr     x12, [x23, #8]
        mov     x13, #24
        madd    x12, x10, x13, x12
        ldr     w13, [x12]               // st_name
        ldr     x0, [x23, #16]
        add     x0, x0, x13              // its name
        stp     x9, x11, [sp, #-16]!
        bl      lookup
        ldp     x9, x11, [sp], #16
        cbnz    x0, 3f
        brk     #2
3:      add     x0, x0, x11
        str     x0, [x9]
        b       .Lrela
.Lrelaend:
        ldp     x19, x22, [sp], #16
        ldp     x29, x30, [sp], #16
        ret

// x0: a name -> x0: the address of its first definition in load order, else 0
lookup:
        mov     x1, #0                   // the module
.Llm:   cmp     x1, x21
        b.hs    .Lnone
        mov     x13, #40
        madd    x2, x1, x13, x20
        ldr     x3, [x2, #8]             // symtab
        ldr     x4, [x2, #16]            // strtab
        ldr     x5, [x2, #24]            // nsyms
        mov     x6, #1                   // symbol 0 is the null one
.Lls:   cmp     x6, x5
        b.hs    .Llnext
        mov     x13, #24
        madd    x7, x6, x13, x3
        add     x6, x6, #1
        ldrh    w8, [x7, #6]             // st_shndx
        cbz     w8, .Lls
        ldrb    w8, [x7, #4]             // st_info: its binding
        lsr     w8, w8, #4
        cmp     w8, #1
        b.eq    1f
        cmp     w8, #2
        b.ne    .Lls
1:      ldr     w8, [x7]
        add     x8, x4, x8               // its name
        mov     x9, x0
.Lcmp:  ldrb    w10, [x8], #1
        ldrb    w11, [x9], #1
        cmp     w10, w11
        b.ne    .Lls
        cbnz    w10, .Lcmp
        ldr     x0, [x7, #8]             // st_value
        ldr     x2, [x2]
        add     x0, x0, x2
        ret
.Llnext:
        add     x1, x1, #1
        b       .Llm
.Lnone: mov     x0, #0
        ret

        .section .rodata
        .p2align 2
        .hidden __bss_start
        .hidden _end
__mod0: .ascii  "MOD0"
        .word   _DYNAMIC - __mod0
        .word   __bss_start - __mod0
        .word   _end - __mod0
        .word   0, 0, 0

        .bss
        .p2align 3
mods:   .space  8 * 40
