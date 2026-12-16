// SPDX-License-Identifier: GPL-3.0-or-later
// The sdk module of the RTTI reader's ExeFS (rtti_main.s): the vtables of the type_info classes
// __class_type_info, __si_class_type_info and __vmi_class_type_info, exported as a program's sdk
// exports them, with no RTTI of their own and two slots each, and ext_virtual, a function main's
// vtables give.
        .section .text.crt0, "ax"
        .global _start
_start: b       .
        .word   __mod0 - _start

        .text
        .global ext_virtual
        .type   ext_virtual, %function
ext_virtual: ret
ti_f0:  ret
ti_f1:  ret

        .section .rodata
        .p2align 2
        .hidden __bss_start
        .hidden _end
__mod0: .ascii  "MOD0"
        .word   _DYNAMIC - __mod0
        .word   __bss_start - __mod0
        .word   _end - __mod0
        .word   0, 0, 0

        .section .data.rel.ro, "aw"
        .p2align 3
        .global _ZTVN10__cxxabiv117__class_type_infoE
        .global _ZTVN10__cxxabiv120__si_class_type_infoE
        .global _ZTVN10__cxxabiv121__vmi_class_type_infoE
        .type   _ZTVN10__cxxabiv117__class_type_infoE, %object
        .type   _ZTVN10__cxxabiv120__si_class_type_infoE, %object
        .type   _ZTVN10__cxxabiv121__vmi_class_type_infoE, %object
_ZTVN10__cxxabiv117__class_type_infoE:
        .quad   0, 0, ti_f0, ti_f1
        .size   _ZTVN10__cxxabiv117__class_type_infoE, 32
_ZTVN10__cxxabiv120__si_class_type_infoE:
        .quad   0, 0, ti_f0, ti_f1
        .size   _ZTVN10__cxxabiv120__si_class_type_infoE, 32
_ZTVN10__cxxabiv121__vmi_class_type_infoE:
        .quad   0, 0, ti_f0, ti_f1
        .size   _ZTVN10__cxxabiv121__vmi_class_type_infoE, 32
