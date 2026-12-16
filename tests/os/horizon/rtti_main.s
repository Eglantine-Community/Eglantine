// SPDX-License-Identifier: GPL-3.0-or-later
// The main module of the RTTI reader's ExeFS (rtti.lisp; nxpack.c makes it an NSO, after the test
// rtld, rtld.s, and before its sdk, rtti_sdk.s). C++ classes laid out as aapcs64 says ([ITANIUMCXX]
// 2.5.2, 2.9.4), each vtable exported with its size: Base (a __class_type_info), Derived : Base (a
// __si_class_type_info) and Extra, of no RTTI. The type_info classes' vtables and a function a slot
// of Base and of Derived gives are the sdk's (imports). Two more symbols the loader refuses: one
// into Extra's group, one past the module. Every pointer is a relocation, which rtld applies; then
// main ends with svc #0x7 (ExitProcess).
        .section .text.crt0, "ax"
        .global _start
_start: b       start
        .word   __mod0 - _start
start:  mov     x0, #0
        svc     #0x7

        .text
        .global base_f0, base_f1, derived_f0, derived_f3, extra_f0
        .type   base_f0, %function
        .type   base_f1, %function
        .type   derived_f0, %function
        .type   derived_f3, %function
        .type   extra_f0, %function
base_f0:    ret
base_f1:    ret
derived_f0: ret
derived_f3: ret
extra_f0:   ret

        .section .rodata
        .p2align 2
        .hidden __bss_start
        .hidden _end
__mod0: .ascii  "MOD0"
        .word   _DYNAMIC - __mod0
        .word   __bss_start - __mod0
        .word   _end - __mod0
        .word   0, 0, 0
        .global _ZTS4Base, _ZTS7Derived
        .type   _ZTS4Base, %object
        .type   _ZTS7Derived, %object
_ZTS4Base:    .asciz "4Base"
        .size   _ZTS4Base, 6
_ZTS7Derived: .asciz "7Derived"
        .size   _ZTS7Derived, 9

        .section .data.rel.ro, "aw"
        .p2align 3
        .global _ZTI4Base, _ZTI7Derived
        .type   _ZTI4Base, %object
        .type   _ZTI7Derived, %object
_ZTI4Base:
        .quad   _ZTVN10__cxxabiv117__class_type_infoE + 16
        .quad   _ZTS4Base
        .size   _ZTI4Base, 16
_ZTI7Derived:
        .quad   _ZTVN10__cxxabiv120__si_class_type_infoE + 16
        .quad   _ZTS7Derived
        .quad   _ZTI4Base
        .size   _ZTI7Derived, 24
        // the vtable groups: offset to top, type_info, the slots
        .global _ZTV4Base, _ZTV7Derived, _ZTV5Extra, _ZTV7Overlap, _ZTV8Straddle
        .type   _ZTV4Base, %object
        .type   _ZTV7Derived, %object
        .type   _ZTV5Extra, %object
        .type   _ZTV7Overlap, %object
        .type   _ZTV8Straddle, %object
_ZTV4Base:
        .quad   0, _ZTI4Base, base_f0, base_f1, ext_virtual
        .size   _ZTV4Base, 40
_ZTV7Derived:
        .quad   0, _ZTI7Derived, derived_f0, base_f1, ext_virtual, derived_f3
        .size   _ZTV7Derived, 48
_ZTV5Extra:
        .quad   0, 0, extra_f0, extra_f0
        .size   _ZTV5Extra, 32
        // into Extra's group: both refused
        .set    _ZTV7Overlap, _ZTV5Extra + 16
        .size   _ZTV7Overlap, 24
        // past the module: refused
        .set    _ZTV8Straddle, _ZTV4Base
        .size   _ZTV8Straddle, 0x1000000
