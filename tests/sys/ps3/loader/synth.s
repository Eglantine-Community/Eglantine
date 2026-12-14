# SPDX-License-Identifier: GPL-3.0-or-later
# ps3_synth's program (tests/sys/ps3/loader/synth.cmake): a PPU executable of ours, no import, no
# process parameter: LV2's syscalls by sc alone. It adds 1 to 100 in a loop on the count register,
# writes the sum as 8 hex digits into its line, writes the line with sys_tty_write (403: channel,
# buffer, length, a word for the count written) and exits with _sys_process_exit (22) and status 0
# when the sum is 5050 (13BAh) and the count written is the line's length, else 1. Its addresses are
# below 4 GiB (lis/ori make them); the entry is an OPD of two words, the code and the TOC (unused).
        .text
        .globl  main
main:
        li      31, 0                   # the sum
        li      10, 1                   # the term
        li      9, 100
        mtctr   9
1:      add     31, 31, 10
        addi    10, 10, 1
        bdnz    1b
        # the sum as hex digits, from the top nibble
        lis     8, digits@h
        ori     8, 8, digits@l
        addi    8, 8, -1
        mr      6, 31
        li      9, 8
        mtctr   9
2:      rlwinm  6, 6, 4, 0, 31          # the top nibble to the bottom
        andi.   5, 6, 15
        cmpwi   5, 10
        addi    5, 5, '0'
        blt     3f
        addi    5, 5, 'A' - '0' - 10
3:      stbu    5, 1(8)
        bdnz    2b
        # sys_tty_write(0, line, length, &written)
        li      3, 0
        lis     4, line@h
        ori     4, 4, line@l
        li      5, end - line
        lis     6, written@h
        ori     6, 6, written@l
        li      11, 403
        sc
        # the status: 0 when the sum and the count written are right
        lis     6, written@h
        ori     6, 6, written@l
        lwz     7, 0(6)
        li      3, 1
        cmpwi   31, 5050
        bne     4f
        cmpwi   7, end - line
        bne     4f
        li      3, 0
4:      li      4, 0
        li      5, 0
        li      11, 22
        sc
5:      b       5b

        .data
        .globl  opd
opd:    .long   main, 0
written: .long  0
line:   .ascii  "synth: a PPU program of ours, sum "
digits: .ascii  "????????"
        .ascii  "\n"
end:
