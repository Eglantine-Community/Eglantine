// SPDX-License-Identifier: GPL-3.0-or-later
// A64's atomics (FEAT_LSE, src/isa/a64/lse.lisp) from four threads (a64_lse_kernel in the deterministic mode,
// a64_lse_host lowered in the host mode: a host thread for each guest thread, the atomics host atomics). Three
// workers on cores 0, 1 and 2 and the main thread each run lse_loop ITERS times (ITERS at res + 0x30, which the
// test writes), then the main thread joins them and ends with svc #0x7 (ExitProcess). An atomic that another
// thread splits loses an update, and a count comes out short. The results are at `res`, the first bytes of .data:
//   +0x00  CreateThread's result for each worker (words)
//   +0x40  ldaddal: a word + 1            +0x48  staddl: a doubleword + 1
//   +0x50  ldaddb: a byte + 1             +0x52  ldaddlh: a halfword + 1
//   +0x54  a lock that swpa takes and stlr releases; +0x58: a word that a plain ldr, add, str in it adds 1 to
//   +0x60  a casal loop: a doubleword + 1
//   +0x70  a caspal loop: a pair of doublewords + (1, 2)
//   +0x80  ldeoral: a word ^ 1            +0x84  ldumax with the iteration's count (ITERS .. 1)
//   +0x88  ldsmin with minus it           +0x8c  ldset of the thread's bit, once
//   +0x90  ldclr of the thread's bit from all ones, once
        .arch_extension lse
        .section .text.crt0, "ax"
        .global _start
_start: b       start
        .word   __mod0 - _start         // MOD0's offset
        .space  0x78                    // room for the NRO header
start:  adrp    x20, res
        add     x20, x20, :lo12:res
        mov     w24, #0                 // three workers on cores 0, 1, 2, their index the argument
        adrp    x23, hs
        add     x23, x23, :lo12:hs
        adrp    x25, stacks
        add     x25, x25, :lo12:stacks
w_make: adr     x1, worker
        mov     w2, w24
        add     x25, x25, #0x4000
        mov     x3, x25
        mov     w4, #44
        mov     w5, w24
        svc     #0x8
        str     w0, [x20, w24, uxtw #2]
        str     w1, [x23, w24, uxtw #2]
        mov     w0, w1
        svc     #0x9
        add     w24, w24, #1
        cmp     w24, #3
        b.ne    w_make
        mov     w0, #3                  // the main thread is the fourth
        bl      lse_loop
        mov     w24, #0                 // join them
w_join: add     x1, x23, w24, uxtw #2
        mov     w2, #1
        mov     x3, #-1
        svc     #0x18
        add     w24, w24, #1
        cmp     w24, #3
        b.ne    w_join
        svc     #0x7

worker: bl      lse_loop
        svc     #0xa

// w0: the thread's index (0 to 3). Uses x0-x18 only.
lse_loop:
        adrp    x8, res
        add     x8, x8, :lo12:res
        ldr     w9, [x8, #0x30]         // ITERS
        add     x8, x8, #0x40           // the counters
        mov     w1, #1
        lsl     w1, w1, w0              // the thread's bit
        add     x2, x8, #0x4c
        ldsetal w1, w3, [x2]
        add     x2, x8, #0x50
        ldclral w1, w3, [x2]
        mov     x10, #1
        add     x11, x8, #0x08
        add     x12, x8, #0x10
        add     x13, x8, #0x12
        add     x14, x8, #0x14
        add     x15, x8, #0x20
        add     x16, x8, #0x30
        add     x17, x8, #0x40
        add     x18, x8, #0x44
1:      ldaddal w10, w2, [x8]
        staddl  x10, [x11]
        ldaddb  w10, w2, [x12]
        ldaddlh w10, w2, [x13]
2:      swpa    w10, w3, [x14]          // the lock: 1 in, the old value out
        cbnz    w3, 2b
        ldr     w4, [x14, #4]
        add     w4, w4, #1
        str     w4, [x14, #4]
        stlr    wzr, [x14]
        ldr     x2, [x15]               // a compare-and-swap loop
3:      add     x3, x2, #1
        mov     x4, x2
        casal   x4, x3, [x15]
        cmp     x4, x2
        mov     x2, x4
        b.ne    3b
        ldp     x2, x3, [x16]           // a compare-and-swap of a pair
4:      add     x4, x2, #1
        add     x5, x3, #2
        mov     x6, x2
        mov     x7, x3
        caspal  x6, x7, x4, x5, [x16]
        cmp     x6, x2
        ccmp    x7, x3, #0, eq
        mov     x2, x6
        mov     x3, x7
        b.ne    4b
        ldeoral w10, w2, [x17]
        ldumax  w9, w2, [x18]
        neg     w3, w9
        add     x2, x18, #4
        ldsmin  w3, w2, [x2]
        subs    w9, w9, #1
        b.ne    1b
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

        .data
        .p2align 4
res:    .space  0x30                    // CreateThread's results
iters:  .quad   0                       // res + 0x30: ITERS, the test writes it
        .space  8
cnt:    .space  0x50                    // res + 0x40: the counters
        .word   0xffffffff              // res + 0x90: ldclr's word
        .space  12
hs:     .space  16

        .bss
        .p2align 4
stacks: .space  0xc000
