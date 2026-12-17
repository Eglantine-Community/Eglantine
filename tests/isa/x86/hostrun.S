/* SPDX-License-Identifier: GPL-3.0-or-later
 * host_run(code, state, width): the register file shared with hostdiff.c.
 * No stack or memory operands. r10, r11 and r8 are outside the operand set.
 */
.text
#ifdef __APPLE__
.globl _host_run
_host_run:
#else
.globl host_run
host_run:
#endif
    pushq %rbx
    movq %rdi, %r10
    movq %rsi, %r11
    movl %edx, %r8d
    cmpl $256, %r8d
    ja 1f
    je 2f
    movdqu 64(%r11), %xmm0
    movdqu 128(%r11), %xmm1
    movdqu 192(%r11), %xmm2
    movdqu 256(%r11), %xmm3
    jmp 3f
1:
    vmovdqu64 64(%r11), %zmm0
    vmovdqu64 128(%r11), %zmm1
    vmovdqu64 192(%r11), %zmm2
    vmovdqu64 256(%r11), %zmm3
    jmp 3f
2:
    vmovdqu 64(%r11), %ymm0
    vmovdqu 128(%r11), %ymm1
    vmovdqu 192(%r11), %ymm2
    vmovdqu 256(%r11), %ymm3
3:
    movq 0(%r11), %rax
    movq 8(%r11), %rcx
    movq 16(%r11), %rdx
    movq 24(%r11), %rbx
    movq 48(%r11), %rsi
    movq 56(%r11), %rdi
    stmxcsr 332(%r11)
    ldmxcsr 328(%r11)
    pushq 320(%r11)
    popfq
    call *%r10
    pushfq
    popq 320(%r11)
    cld
    stmxcsr 328(%r11)
    ldmxcsr 332(%r11)
    movq %rax, 0(%r11)
    movq %rcx, 8(%r11)
    movq %rdx, 16(%r11)
    movq %rbx, 24(%r11)
    movq %rsi, 48(%r11)
    movq %rdi, 56(%r11)
    cmpl $256, %r8d
    ja 4f
    je 5f
    movdqu %xmm0, 64(%r11)
    movdqu %xmm1, 128(%r11)
    movdqu %xmm2, 192(%r11)
    movdqu %xmm3, 256(%r11)
    jmp 6f
4:
    vmovdqu64 %zmm0, 64(%r11)
    vmovdqu64 %zmm1, 128(%r11)
    vmovdqu64 %zmm2, 192(%r11)
    vmovdqu64 %zmm3, 256(%r11)
    vzeroupper
    jmp 6f
5:
    vmovdqu %ymm0, 64(%r11)
    vmovdqu %ymm1, 128(%r11)
    vmovdqu %ymm2, 192(%r11)
    vmovdqu %ymm3, 256(%r11)
    vzeroupper
6:
    popq %rbx
    ret
#ifdef __ELF__
.section .note.GNU-stack,"",@progbits
#endif
