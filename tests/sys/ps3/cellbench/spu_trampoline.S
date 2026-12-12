/* spu_trampoline.S - Minimal SPU trampoline preserving $lr/$sp around cellplan.lisp kernels.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * void spu_call_kernel(uint32_t ls_entry_addr);
 *   $3 = LS entry address (0x2000).
 *   cellplan.lisp and handwritten SPU kernels touch only $1..$32 (never $0 or $80..$127).
 *   Save $lr ($0) and $sp ($1) into dedicated Local Store slots via stqa/lqa so ZERO
 *   callee-saved registers ($80..$127) are clobbered across the call.
 */
    .data
    .align 4
cb_tramp_save_lr:
    .long 0, 0, 0, 0
cb_tramp_save_sp:
    .long 0, 0, 0, 0

    .text
    .align 4
    .globl spu_call_kernel
spu_call_kernel:
    stqa    $0, cb_tramp_save_lr
    stqa    $1, cb_tramp_save_sp
    sync
    bisl    $0, $3
    lqa     $1, cb_tramp_save_sp
    lqa     $0, cb_tramp_save_lr
    bi      $0
