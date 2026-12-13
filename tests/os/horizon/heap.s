// SPDX-License-Identifier: GPL-3.0-or-later
// A heap, and a run with no end of its own (the kit_nx_heap test): the main
// thread sets a heap of 64 MiB with svcSetHeapSize and counts on, never
// exiting: the run ends at the kit's --insns limit, not at ExitProcess or a
// stop.
        .section .text.crt0, "ax"
        .global _start
_start: b       start
        .word   __mod0 - _start         // MOD0's offset
        .space  0x78                    // room for the NRO header
start:  mov     x1, #0x4000000          // SetHeapSize(64 MiB)
        svc     #0x1

2:      add     x5, x5, #1              // no end: the kit's limit ends the run
        b       2b

        .section .rodata
        .p2align 2
        .hidden __bss_start
        .hidden _end
__mod0: .ascii  "MOD0"
        .word   _DYNAMIC - __mod0
        .word   __bss_start - __mod0
        .word   _end - __mod0
        .word   0, 0, 0
