#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Generate a synthetic Android arm64 ET_DYN shared/PIE ELF64 (with DT_RELA R_AARCH64_RELATIVE,
R_AARCH64_GLOB_DAT and R_AARCH64_JUMP_SLOT bionic imports) and a static ET_EXEC ELF64
for android_kit_dyn and android_kit_exec tests."""

import os
import struct
import sys
import zipfile


def movz_x(rd, imm16, hw=0):
    return 0xD2800000 | ((hw & 3) << 21) | ((imm16 & 0xFFFF) << 5) | (rd & 31)

def movk_x(rd, imm16, hw):
    return 0xF2800000 | ((hw & 3) << 21) | ((imm16 & 0xFFFF) << 5) | (rd & 31)

def movz_w(rd, imm16, hw=0):
    return 0x52800000 | ((hw & 3) << 21) | ((imm16 & 0xFFFF) << 5) | (rd & 31)

def movk_w(rd, imm16, hw):
    return 0x72800000 | ((hw & 3) << 21) | ((imm16 & 0xFFFF) << 5) | (rd & 31)

def mov_x(rd, rm):
    return 0xAA0003E0 | ((rm & 31) << 16) | (rd & 31)

def movn_x(rd, imm16, hw=0):
    return 0x92800000 | ((hw & 3) << 21) | ((imm16 & 0xFFFF) << 5) | (rd & 31)

def add_x(rd, rn, rm):
    return 0x8B000000 | ((rm & 31) << 16) | ((rn & 31) << 5) | (rd & 31)

def add_xi(rd, rn, imm12):
    return 0x91000000 | ((imm12 & 0xFFF) << 10) | ((rn & 31) << 5) | (rd & 31)

def add_wi(rd, rn, imm12):
    return 0x11000000 | ((imm12 & 0xFFF) << 10) | ((rn & 31) << 5) | (rd & 31)

def lsl_w4(rd, rn):
    # UBFM Wd, Wn, #28, #27  (LSL Wd, Wn, #4)
    return 0x531C6C00 | ((rn & 31) << 5) | (rd & 31)

def ldr_x(rt, rn, off):
    assert off % 8 == 0
    return 0xF9400000 | ((off // 8) << 10) | ((rn & 31) << 5) | (rt & 31)

def ldr_w(rt, rn, off):
    assert off % 4 == 0
    return 0xB9400000 | ((off // 4) << 10) | ((rn & 31) << 5) | (rt & 31)

def str_w(rt, rn, off):
    assert off % 4 == 0
    return 0xB9000000 | ((off // 4) << 10) | ((rn & 31) << 5) | (rt & 31)

def blr(rn):
    return 0xD63F0000 | ((rn & 31) << 5)

def ret():
    return 0xD65F03C0

def mrs_tpidr(rt):
    return 0xD53BD040 | (rt & 31)

def svc0():
    return 0xD4000001

def adr(rd, byte_off):
    imm = byte_off & 0x1FFFFF
    return ((imm & 3) << 29) | (0x10 << 24) | (((imm >> 2) & 0x7FFFF) << 5) | (rd & 31)


def build_et_dyn(path):
    """Build an ET_DYN AArch64 PIE/shared object loaded at bias 0x00400000.
    Layout inside single PT_LOAD segment (vaddr 0x0000 -> runtime 0x00400000):
      0x0000: ELF64 header + 2 program headers (PT_LOAD, PT_DYNAMIC)
      0x0200: entry code
      0x0800: .got (5 8-byte slots relocated via DT_RELA + DT_JMPREL):
                [0] R_AARCH64_RELATIVE  (+0x1000 -> 0x00401000)
                [1] R_AARCH64_GLOB_DAT  (malloc)
                [2] R_AARCH64_JUMP_SLOT (__android_log_print)
                [3] R_AARCH64_JUMP_SLOT (android_present_frame)
                [4] R_AARCH64_JUMP_SLOT (exit)
      0x0900: .dynstr
      0x0A00: .dynsym
      0x0B00: .rela.dyn
      0x0B80: .rela.plt
      0x0C00: .dynamic
      0x1000: .data (dummy target of R_AARCH64_RELATIVE)
    """
    entry_vaddr = 0x0200
    got_vaddr = 0x0800
    strtab_vaddr = 0x0900
    symtab_vaddr = 0x0A00
    rela_vaddr = 0x0B00
    jmprel_vaddr = 0x0B80
    dyn_vaddr = 0x0C00
    data_vaddr = 0x1000

    # Code at 0x0200 uses ADR X22 to locate .got at 0x0800 cleanly regardless of bias!
    code = []
    # Instruction 0 (at +0x0200): ADR X22, (got_vaddr - entry_vaddr)
    code.append(adr(22, got_vaddr - entry_vaddr))
    # X20 = 0x00100000 results buffer
    code.append(movz_x(20, 0x0010, 1))
    # [0] TPIDR_EL0 TLS_SLOT_SELF (low32 -> 01000000h), [4] stack guard (low32 -> D4E5F600h)
    code.append(mrs_tpidr(19))
    code.append(ldr_x(0, 19, 0))
    code.append(str_w(0, 20, 0))
    code.append(ldr_x(0, 19, 40))
    code.append(str_w(0, 20, 4))
    # [8] Linux SVC getpid (172) -> 000003E8h
    code.append(movz_x(8, 172))
    code.append(svc0())
    code.append(str_w(0, 20, 8))
    # [12] Linux SVC brk(0) (214) -> 10000000h
    code.append(movz_x(0, 0))
    code.append(movz_x(8, 214))
    code.append(svc0())
    code.append(str_w(0, 20, 12))
    # [16] Linux SVC mmap(0, 0x4000) (222) -> 40000000h
    code.append(movz_x(0, 0))
    code.append(movz_x(1, 0x4000))
    code.append(movz_x(8, 222))
    code.append(svc0())
    code.append(str_w(0, 20, 16))
    # [20] Call relocated GOT[1] = malloc(12288) -> 20000000h (saved in X21)
    code.append(movz_x(0, 12288))
    code.append(ldr_x(16, 22, 8))
    code.append(blr(16))
    code.append(mov_x(21, 0))
    code.append(str_w(21, 20, 20))
    # [24] Read GOT[0] (R_AARCH64_RELATIVE -> 00401000h)
    code.append(ldr_x(0, 22, 0))
    code.append(str_w(0, 20, 24))
    # Write "OK\0" at [64], call GOT[2] = __android_log_print(4, &msg, &msg)
    code.append(movz_w(1, 0x4B4F, 0))
    code.append(str_w(1, 20, 64))
    code.append(movz_x(0, 4))
    code.append(add_xi(1, 20, 64))
    code.append(add_xi(2, 20, 64))
    code.append(ldr_x(16, 22, 16))
    code.append(blr(16))
    # Paint 4 RGBA8888 corners in 64x48 FB at X21 and call GOT[3] = android_present_frame
    code.extend([
        movz_w(5, 0x00FF, 0), movk_w(5, 0xFF00, 1), str_w(5, 21, 0),
        movz_w(5, 0xFF00, 0), movk_w(5, 0xFF00, 1), str_w(5, 21, 252),
        movz_w(5, 0x0000, 0), movk_w(5, 0xFFFF, 1), str_w(5, 21, 12032),
        movz_w(5, 0xFFFF, 0), movk_w(5, 0xFFFF, 1), str_w(5, 21, 12284),
        mov_x(0, 21), movz_x(1, 64), movz_x(2, 48),
        ldr_x(16, 22, 24), blr(16),
    ])
    # [28] Sentinel 600DA640h
    code.extend([movz_w(5, 0xA640, 0), movk_w(5, 0x600D, 1), str_w(5, 20, 28)])
    # Call GOT[4] = exit(0)
    code.extend([movz_x(0, 0), ldr_x(16, 22, 32), blr(16)])

    code_bytes = b"".join(struct.pack("<I", w) for w in code)
    assert entry_vaddr + len(code_bytes) <= got_vaddr

    # Build .dynstr and .dynsym (index 0 = STN_UNDEF, 1..4 = external bionic symbols)
    names = ["", "malloc", "__android_log_print", "android_present_frame", "exit"]
    dynstr = bytearray()
    name_offs = []
    for nm in names:
        name_offs.append(len(dynstr))
        dynstr.extend(nm.encode("ascii") + b"\x00")
    dynsym = bytearray()
    for off in name_offs:
        # Elf64_Sym: st_name(u32), st_info(u8), st_other(u8), st_shndx(u16=0 undef), st_value(u64), st_size(u64)
        dynsym.extend(struct.pack("<IBBHQQ", off, 0x12 if off else 0, 0, 0, 0, 0))

    # .rela.dyn: GOT[0] R_AARCH64_RELATIVE (+data_vaddr), GOT[1] R_AARCH64_GLOB_DAT (sym 1 = malloc)
    rela_dyn = (
        struct.pack("<QQq", got_vaddr + 0, 1027, data_vaddr)
        + struct.pack("<QQq", got_vaddr + 8, (1 << 32) | 1025, 0)
    )
    # .rela.plt: GOT[2..4] R_AARCH64_JUMP_SLOT (syms 2, 3, 4)
    rela_plt = (
        struct.pack("<QQq", got_vaddr + 16, (2 << 32) | 1026, 0)
        + struct.pack("<QQq", got_vaddr + 24, (3 << 32) | 1026, 0)
        + struct.pack("<QQq", got_vaddr + 32, (4 << 32) | 1026, 0)
    )
    # .dynamic entries
    dyn_entries = [
        (5, strtab_vaddr),         # DT_STRTAB
        (6, symtab_vaddr),         # DT_SYMTAB
        (11, 24),                  # DT_SYMENT
        (7, rela_vaddr),           # DT_RELA
        (8, len(rela_dyn)),        # DT_RELASZ
        (9, 24),                   # DT_RELAENT
        (23, jmprel_vaddr),        # DT_JMPREL
        (2, len(rela_plt)),        # DT_PLTRELSZ
        (0, 0),                    # DT_NULL
    ]
    dynamic = b"".join(struct.pack("<QQ", t, v) for t, v in dyn_entries)

    total_sz = data_vaddr + 0x100
    img = bytearray(total_sz)
    ehdr = struct.pack(
        "<16sHHIQQQIHHHHHH",
        b"\x7fELF\x02\x01\x01\x00" + b"\x00" * 8,
        3,       # ET_DYN
        183,     # EM_AARCH64
        1,       # EV_CURRENT
        entry_vaddr,
        64,      # e_phoff
        0, 0,
        64,      # e_ehsize
        56,      # e_phentsize
        2,       # e_phnum (PT_LOAD + PT_DYNAMIC)
        0, 0, 0,
    )
    ph_load = struct.pack("<IIQQQQQQ", 1, 7, 0, 0, 0, total_sz, total_sz, 0x1000)
    ph_dyn = struct.pack("<IIQQQQQQ", 2, 6, dyn_vaddr, dyn_vaddr, dyn_vaddr, len(dynamic), len(dynamic), 8)

    img[0:64] = ehdr
    img[64:120] = ph_load
    img[120:176] = ph_dyn
    img[entry_vaddr:entry_vaddr + len(code_bytes)] = code_bytes
    img[strtab_vaddr:strtab_vaddr + len(dynstr)] = dynstr
    img[symtab_vaddr:symtab_vaddr + len(dynsym)] = dynsym
    img[rela_vaddr:rela_vaddr + len(rela_dyn)] = rela_dyn
    img[jmprel_vaddr:jmprel_vaddr + len(rela_plt)] = rela_plt
    img[dyn_vaddr:dyn_vaddr + len(dynamic)] = dynamic

    with open(path, "wb") as f:
        f.write(img)


def build_et_exec(path):
    """Build a static ET_EXEC AArch64 ELF64 loaded at 0x00400000 using direct Linux SVCs."""
    entry = 0x00400000
    code = [
        movz_x(20, 0x0010, 1),
        mrs_tpidr(19),
        ldr_x(0, 19, 0), str_w(0, 20, 0),
        ldr_x(0, 19, 40), str_w(0, 20, 4),
        movz_x(8, 172), svc0(), str_w(0, 20, 8),
        movz_x(0, 0), movz_x(8, 214), svc0(), str_w(0, 20, 12),
        movz_x(0, 0), movz_x(1, 0x4000), movz_x(8, 222), svc0(), str_w(0, 20, 16),
        movz_w(5, 0xA640, 0), movk_w(5, 0x600D, 1), str_w(5, 20, 20),
        movz_x(0, 0), movz_x(8, 94), svc0(),
    ]
    code_bytes = b"".join(struct.pack("<I", w) for w in code)
    seg_off = 64 + 56
    ehdr = struct.pack(
        "<16sHHIQQQIHHHHHH",
        b"\x7fELF\x02\x01\x01\x00" + b"\x00" * 8,
        2, 183, 1, entry, 64, 0, 0, 64, 56, 1, 0, 0, 0,
    )
    phdr = struct.pack("<IIQQQQQQ", 1, 5, seg_off, entry, entry, len(code_bytes), len(code_bytes), 0x1000)
    with open(path, "wb") as f:
        f.write(ehdr + phdr + code_bytes)


def build_libfoo(path):
    """Build a dependent ET_DYN shared library (libfoo.so) with:
      - DT_INIT constructor: writes 0x4200 to [0x00100020] and appends nibble 1 to [0x00100004]
      - Exported STB_GLOBAL STT_FUNC symbol 'foo_compute(x0)': returns x0 * 3 + 7 + *(u32*)0x00100020
      - DT_NEEDED 'libc.so' (HLE skip) and self-cyclic DT_NEEDED 'libfoo.so' (cycle guard)
      - SysV DT_HASH table (nchain = 2)
    """
    init_vaddr = 0x0200
    func_vaddr = 0x0280
    strtab_vaddr = 0x0400
    symtab_vaddr = 0x0500
    hash_vaddr = 0x0600
    dyn_vaddr = 0x0700

    # DT_INIT: *(u32*)0x00100020 = 0x4200; *(u32*)0x00100004 = (*(u32*)0x00100004 << 4) + 1; ret
    init_code = [
        movz_x(9, 0x0010, 1),
        movz_w(10, 0x4200, 0),
        str_w(10, 9, 0x20),
        ldr_w(10, 9, 4),
        lsl_w4(10, 10),
        add_wi(10, 10, 1),
        str_w(10, 9, 4),
        ret(),
    ]
    # foo_compute(x0): x2 = x0 + x0; x0 = x2 + x0; x0 += 7; x1 = *(u32*)0x00100020; x0 += x1; ret
    func_code = [
        add_x(2, 0, 0),
        add_x(0, 2, 0),
        add_xi(0, 0, 7),
        movz_x(9, 0x0010, 1),
        ldr_w(1, 9, 0x20),
        add_x(0, 0, 1),
        ret(),
    ]

    names = ["", "foo_compute", "libc.so", "libfoo.so"]
    dynstr = bytearray()
    offs = []
    for nm in names:
        offs.append(len(dynstr))
        dynstr.extend(nm.encode("ascii") + b"\x00")

    # .dynsym: [0] STN_UNDEF, [1] foo_compute (STB_GLOBAL=1, STT_FUNC=2 -> 0x12, shndx=1, value=func_vaddr)
    dynsym = (
        struct.pack("<IBBHQQ", 0, 0, 0, 0, 0, 0)
        + struct.pack("<IBBHQQ", offs[1], 0x12, 0, 1, func_vaddr, len(func_code) * 4)
    )
    # Minimal SysV DT_HASH: nbucket=1, nchain=2, bucket[0]=1, chain=[0, 0]
    dt_hash = struct.pack("<IIIII", 1, 2, 1, 0, 0)

    dyn_entries = [
        (1, offs[2]),           # DT_NEEDED libc.so (HLE skip)
        (1, offs[3]),           # DT_NEEDED libfoo.so (cycle guard)
        (4, hash_vaddr),        # DT_HASH
        (5, strtab_vaddr),      # DT_STRTAB
        (10, len(dynstr)),      # DT_STRSZ
        (6, symtab_vaddr),      # DT_SYMTAB
        (11, 24),               # DT_SYMENT
        (12, init_vaddr),       # DT_INIT
        (0, 0),                 # DT_NULL
    ]
    dynamic = b"".join(struct.pack("<QQ", t, v) for t, v in dyn_entries)

    total_sz = 0x1000
    img = bytearray(total_sz)
    ehdr = struct.pack(
        "<16sHHIQQQIHHHHHH",
        b"\x7fELF\x02\x01\x01\x00" + b"\x00" * 8,
        3, 183, 1, 0, 64, 0, 0, 64, 56, 2, 0, 0, 0,
    )
    ph_load = struct.pack("<IIQQQQQQ", 1, 7, 0, 0, 0, total_sz, total_sz, 0x1000)
    ph_dyn = struct.pack("<IIQQQQQQ", 2, 6, dyn_vaddr, dyn_vaddr, dyn_vaddr, len(dynamic), len(dynamic), 8)
    img[0:64] = ehdr
    img[64:120] = ph_load
    img[120:176] = ph_dyn
    init_bytes = b"".join(struct.pack("<I", w) for w in init_code)
    func_bytes = b"".join(struct.pack("<I", w) for w in func_code)
    img[init_vaddr:init_vaddr + len(init_bytes)] = init_bytes
    img[func_vaddr:func_vaddr + len(func_bytes)] = func_bytes
    img[strtab_vaddr:strtab_vaddr + len(dynstr)] = dynstr
    img[symtab_vaddr:symtab_vaddr + len(dynsym)] = dynsym
    img[hash_vaddr:hash_vaddr + len(dt_hash)] = dt_hash
    img[dyn_vaddr:dyn_vaddr + len(dynamic)] = dynamic
    with open(path, "wb") as f:
        f.write(img)


def build_test_need(path):
    """Build an ET_DYN main executable that:
      - Depends on DT_NEEDED 'libfoo.so' and 'libc.so'
      - Has a DT_INIT_ARRAY constructor appending nibble 2 to [0x00100004] (after libfoo's 1 -> 0x12)
      - Calls cross-library relocated GOT[0]=foo_compute(10) -> [0x00100000] = 0x00004225
      - Exercises guest VFS syscalls (openat, fstat, lseek, read, write, close, traversal -EACCES, -ENOENT)
      - Exits via bionic GOT[1]=exit(0)
    """
    entry_vaddr = 0x0200
    ctor_vaddr = 0x0500
    got_vaddr = 0x0600
    initarr_vaddr = 0x0680
    rodata_vaddr = 0x0700
    strtab_vaddr = 0x0900
    symtab_vaddr = 0x0A00
    rela_vaddr = 0x0B00
    jmprel_vaddr = 0x0B80
    dyn_vaddr = 0x0C00

    # Strings in rodata (runtime VA = 0x00400000 + rodata_vaddr + off):
    #   +0x00: "/data/hello.txt\0"
    #   +0x20: "/data/out.bin\0"
    #   +0x40: "/../escape.txt\0"
    #   +0x60: "/data/missing.txt\0"
    rodata = bytearray(0x100)
    for off, s in [
        (0x00, b"/data/hello.txt\x00"),
        (0x20, b"/data/out.bin\x00"),
        (0x40, b"/../escape.txt\x00"),
        (0x60, b"/data/missing.txt\x00"),
    ]:
        rodata[off:off + len(s)] = s

    # DT_INIT_ARRAY[0] constructor at ctor_vaddr: *(u32*)0x00100004 = (*(u32*)0x00100004 << 4) + 2; ret
    ctor_code = [
        movz_x(9, 0x0010, 1),
        ldr_w(10, 9, 4),
        lsl_w4(10, 10),
        add_wi(10, 10, 2),
        str_w(10, 9, 4),
        ret(),
    ]

    code = []
    # X22 = &GOT (0x0600), X23 = &rodata (0x0700), X20 = 0x00100000 results buffer
    code.append(adr(22, got_vaddr - entry_vaddr))
    code.append(adr(23, rodata_vaddr - (entry_vaddr + 4)))
    code.append(movz_x(20, 0x0010, 1))
    # [0] Call GOT[0] = foo_compute(10) -> 0x00004225
    code.extend([movz_x(0, 10), ldr_x(16, 22, 0), blr(16), str_w(0, 20, 0)])
    # openat(AT_FDCWD, "/data/hello.txt", O_RDONLY=0, 0) -> X21 = fd
    code.extend([
        movn_x(0, 99),          # -100 = AT_FDCWD
        mov_x(1, 23),           # rodata + 0x00
        movz_x(2, 0),           # O_RDONLY
        movz_x(3, 0),
        movz_x(8, 56), svc0(),
        mov_x(21, 0),
    ])
    # fstat(fd, 0x00100200) -> st_size at [0x00100230] -> store low32 at [8] (0x0000000B = 11)
    code.extend([
        mov_x(0, 21),
        add_xi(1, 20, 0x200),
        movz_x(8, 80), svc0(),
        ldr_w(0, 20, 0x230),
        str_w(0, 20, 8),
    ])
    # lseek(fd, 6, SEEK_SET=0)
    code.extend([mov_x(0, 21), movz_x(1, 6), movz_x(2, 0), movz_x(8, 62), svc0()])
    # read(fd, 0x0010000C, 5) -> writes "WORLD", low32 at [12] = "WORL" = 0x4C524F57
    code.extend([mov_x(0, 21), add_xi(1, 20, 12), movz_x(2, 5), movz_x(8, 63), svc0()])
    # close(fd)
    code.extend([mov_x(0, 21), movz_x(8, 57), svc0()])
    # openat(AT_FDCWD, "/data/out.bin", O_WRONLY|O_CREAT|O_TRUNC = 1|64|512 = 577, 0644)
    code.extend([
        movz_w(5, 0xBABE, 0), movk_w(5, 0xCAFE, 1), str_w(5, 20, 0x100),
        movn_x(0, 99), add_xi(1, 23, 0x20), movz_x(2, 577), movz_x(3, 0o644),
        movz_x(8, 56), svc0(), mov_x(21, 0),
        # write(fd, 0x00100100, 4)
        mov_x(0, 21), add_xi(1, 20, 0x100), movz_x(2, 4), movz_x(8, 64), svc0(),
        # close(fd)
        mov_x(0, 21), movz_x(8, 57), svc0(),
        # openat(AT_FDCWD, "/data/out.bin", O_RDONLY=0, 0) -> read back to [16] (0xCAFEBABE)
        movn_x(0, 99), add_xi(1, 23, 0x20), movz_x(2, 0), movz_x(3, 0),
        movz_x(8, 56), svc0(), mov_x(21, 0),
        mov_x(0, 21), add_xi(1, 20, 16), movz_x(2, 4), movz_x(8, 63), svc0(),
        mov_x(0, 21), movz_x(8, 57), svc0(),
    ])
    # [20] openat(AT_FDCWD, "/../escape.txt", O_RDONLY, 0) -> -EACCES (0xFFFFFFF3)
    code.extend([
        movn_x(0, 99), add_xi(1, 23, 0x40), movz_x(2, 0), movz_x(3, 0),
        movz_x(8, 56), svc0(), str_w(0, 20, 20),
    ])
    # [24] openat(AT_FDCWD, "/data/missing.txt", O_RDONLY, 0) -> -ENOENT (0xFFFFFFFE)
    code.extend([
        movn_x(0, 99), add_xi(1, 23, 0x60), movz_x(2, 0), movz_x(3, 0),
        movz_x(8, 56), svc0(), str_w(0, 20, 24),
    ])
    # [28] Sentinel 0x600DF00D + GOT[1] = exit(0)
    code.extend([
        movz_w(5, 0xF00D, 0), movk_w(5, 0x600D, 1), str_w(5, 20, 28),
        movz_x(0, 0), ldr_x(16, 22, 8), blr(16),
    ])

    code_bytes = b"".join(struct.pack("<I", w) for w in code)
    assert entry_vaddr + len(code_bytes) <= ctor_vaddr
    ctor_bytes = b"".join(struct.pack("<I", w) for w in ctor_code)

    names = ["", "foo_compute", "exit", "libfoo.so", "libc.so"]
    dynstr = bytearray()
    offs = []
    for nm in names:
        offs.append(len(dynstr))
        dynstr.extend(nm.encode("ascii") + b"\x00")
    dynsym = (
        struct.pack("<IBBHQQ", 0, 0, 0, 0, 0, 0)
        + struct.pack("<IBBHQQ", offs[1], 0x12, 0, 0, 0, 0)
        + struct.pack("<IBBHQQ", offs[2], 0x12, 0, 0, 0, 0)
    )
    # Relocate DT_INIT_ARRAY[0] via R_AARCH64_RELATIVE (+ctor_vaddr)
    rela_dyn = struct.pack("<QQq", initarr_vaddr, 1027, ctor_vaddr)
    # Relocate GOT[0]=foo_compute (sym 1), GOT[1]=exit (sym 2) via R_AARCH64_JUMP_SLOT
    rela_plt = (
        struct.pack("<QQq", got_vaddr + 0, (1 << 32) | 1026, 0)
        + struct.pack("<QQq", got_vaddr + 8, (2 << 32) | 1026, 0)
    )
    dyn_entries = [
        (1, offs[3]),               # DT_NEEDED libfoo.so
        (1, offs[4]),               # DT_NEEDED libc.so
        (5, strtab_vaddr),          # DT_STRTAB
        (10, len(dynstr)),          # DT_STRSZ
        (6, symtab_vaddr),          # DT_SYMTAB
        (11, 24),                   # DT_SYMENT
        (7, rela_vaddr),            # DT_RELA
        (8, len(rela_dyn)),         # DT_RELASZ
        (9, 24),                    # DT_RELAENT
        (23, jmprel_vaddr),         # DT_JMPREL
        (2, len(rela_plt)),         # DT_PLTRELSZ
        (25, initarr_vaddr),        # DT_INIT_ARRAY
        (27, 8),                    # DT_INIT_ARRAYSZ
        (0, 0),                     # DT_NULL
    ]
    dynamic = b"".join(struct.pack("<QQ", t, v) for t, v in dyn_entries)

    total_sz = 0x1000
    img = bytearray(total_sz)
    ehdr = struct.pack(
        "<16sHHIQQQIHHHHHH",
        b"\x7fELF\x02\x01\x01\x00" + b"\x00" * 8,
        3, 183, 1, entry_vaddr, 64, 0, 0, 64, 56, 2, 0, 0, 0,
    )
    ph_load = struct.pack("<IIQQQQQQ", 1, 7, 0, 0, 0, total_sz, total_sz, 0x1000)
    ph_dyn = struct.pack("<IIQQQQQQ", 2, 6, dyn_vaddr, dyn_vaddr, dyn_vaddr, len(dynamic), len(dynamic), 8)
    img[0:64] = ehdr
    img[64:120] = ph_load
    img[120:176] = ph_dyn
    img[entry_vaddr:entry_vaddr + len(code_bytes)] = code_bytes
    img[ctor_vaddr:ctor_vaddr + len(ctor_bytes)] = ctor_bytes
    img[rodata_vaddr:rodata_vaddr + len(rodata)] = rodata
    img[strtab_vaddr:strtab_vaddr + len(dynstr)] = dynstr
    img[symtab_vaddr:symtab_vaddr + len(dynsym)] = dynsym
    img[rela_vaddr:rela_vaddr + len(rela_dyn)] = rela_dyn
    img[jmprel_vaddr:jmprel_vaddr + len(rela_plt)] = rela_plt
    img[dyn_vaddr:dyn_vaddr + len(dynamic)] = dynamic
    with open(path, "wb") as f:
        f.write(img)


def build_test_apk_main():
    """Return ELF64 bytes for lib/arm64-v8a/libmain.so inside test_app.apk:
      - DT_NEEDED 'libfoo.so' (resolved from APK lib/arm64-v8a/libfoo.so) and 'libc.so'
      - DT_INIT_ARRAY constructor appending nibble 2 to [0x00100004] (after libfoo's 1 -> 0x12)
      - Calls GOT[0]=foo_compute(10) -> [0x00100000] = 0x00004225
      - Reads Deflated '/assets/hello.txt' from APK: fstat size=11 -> [0x00100008],
        lseek(6)+read -> 'WORL' (0x4C524F57) -> [0x0010000C], write on ro APK fd -> -EBADF (0xFFFFFFF7) -> [0x00100014]
      - Reads Stored '/assets/stored.bin' from APK -> 0xDEADBEEF -> [0x00100010]
      - openat('/../escape.txt') -> -EACCES (0xFFFFFFF3) -> [0x00100018]
      - Sentinel 0x600DA9C0 -> [0x0010001C], exits via GOT[1]=exit(0).
    """
    entry_vaddr = 0x0200
    ctor_vaddr = 0x0500
    got_vaddr = 0x0600
    initarr_vaddr = 0x0680
    rodata_vaddr = 0x0700
    strtab_vaddr = 0x0900
    symtab_vaddr = 0x0A00
    rela_vaddr = 0x0B00
    jmprel_vaddr = 0x0B80
    dyn_vaddr = 0x0C00

    rodata = bytearray(0x100)
    for off, s in [
        (0x00, b"/assets/hello.txt\x00"),
        (0x20, b"/assets/stored.bin\x00"),
        (0x40, b"/../escape.txt\x00"),
    ]:
        rodata[off:off + len(s)] = s

    ctor_code = [
        movz_x(9, 0x0010, 1),
        ldr_w(10, 9, 4),
        lsl_w4(10, 10),
        add_wi(10, 10, 2),
        str_w(10, 9, 4),
        ret(),
    ]

    code = [
        adr(22, got_vaddr - entry_vaddr),
        adr(23, rodata_vaddr - (entry_vaddr + 4)),
        movz_x(20, 0x0010, 1),
        # [0] GOT[0] = foo_compute(10) -> 0x00004225
        movz_x(0, 10), ldr_x(16, 22, 0), blr(16), str_w(0, 20, 0),
        # openat("/assets/hello.txt", O_RDONLY) -> X21
        movn_x(0, 99), mov_x(1, 23), movz_x(2, 0), movz_x(3, 0), movz_x(8, 56), svc0(), mov_x(21, 0),
        # [8] fstat st_size = 11 (0x0000000B)
        mov_x(0, 21), add_xi(1, 20, 0x200), movz_x(8, 80), svc0(), ldr_w(0, 20, 0x230), str_w(0, 20, 8),
        # [12] lseek(6) + read(5) -> "WORL" (0x4C524F57)
        mov_x(0, 21), movz_x(1, 6), movz_x(2, 0), movz_x(8, 62), svc0(),
        mov_x(0, 21), add_xi(1, 20, 12), movz_x(2, 5), movz_x(8, 63), svc0(),
        # [20] write on read-only APK fd -> -EBADF (0xFFFFFFF7)
        mov_x(0, 21), add_xi(1, 20, 12), movz_x(2, 1), movz_x(8, 64), svc0(), str_w(0, 20, 20),
        mov_x(0, 21), movz_x(8, 57), svc0(),
        # [16] openat("/assets/stored.bin", O_RDONLY) -> read 4 bytes (0xDEADBEEF)
        movn_x(0, 99), add_xi(1, 23, 0x20), movz_x(2, 0), movz_x(3, 0), movz_x(8, 56), svc0(), mov_x(21, 0),
        mov_x(0, 21), add_xi(1, 20, 16), movz_x(2, 4), movz_x(8, 63), svc0(),
        mov_x(0, 21), movz_x(8, 57), svc0(),
        # [24] openat("/../escape.txt", O_RDONLY) -> -EACCES (0xFFFFFFF3)
        movn_x(0, 99), add_xi(1, 23, 0x40), movz_x(2, 0), movz_x(3, 0), movz_x(8, 56), svc0(), str_w(0, 20, 24),
        # [28] Sentinel 0x600DA9C0 + GOT[1] = exit(0)
        movz_w(5, 0xA9C0, 0), movk_w(5, 0x600D, 1), str_w(5, 20, 28),
        movz_x(0, 0), ldr_x(16, 22, 8), blr(16),
    ]
    code_bytes = b"".join(struct.pack("<I", w) for w in code)
    assert entry_vaddr + len(code_bytes) <= ctor_vaddr
    ctor_bytes = b"".join(struct.pack("<I", w) for w in ctor_code)

    names = ["", "foo_compute", "exit", "libfoo.so", "libc.so"]
    dynstr = bytearray()
    offs = []
    for nm in names:
        offs.append(len(dynstr))
        dynstr.extend(nm.encode("ascii") + b"\x00")
    dynsym = (
        struct.pack("<IBBHQQ", 0, 0, 0, 0, 0, 0)
        + struct.pack("<IBBHQQ", offs[1], 0x12, 0, 0, 0, 0)
        + struct.pack("<IBBHQQ", offs[2], 0x12, 0, 0, 0, 0)
    )
    rela_dyn = struct.pack("<QQq", initarr_vaddr, 1027, ctor_vaddr)
    rela_plt = (
        struct.pack("<QQq", got_vaddr + 0, (1 << 32) | 1026, 0)
        + struct.pack("<QQq", got_vaddr + 8, (2 << 32) | 1026, 0)
    )
    dyn_entries = [
        (1, offs[3]), (1, offs[4]),
        (5, strtab_vaddr), (10, len(dynstr)),
        (6, symtab_vaddr), (11, 24),
        (7, rela_vaddr), (8, len(rela_dyn)), (9, 24),
        (23, jmprel_vaddr), (2, len(rela_plt)),
        (25, initarr_vaddr), (27, 8),
        (0, 0),
    ]
    dynamic = b"".join(struct.pack("<QQ", t, v) for t, v in dyn_entries)

    total_sz = 0x1000
    img = bytearray(total_sz)
    ehdr = struct.pack(
        "<16sHHIQQQIHHHHHH",
        b"\x7fELF\x02\x01\x01\x00" + b"\x00" * 8,
        3, 183, 1, entry_vaddr, 64, 0, 0, 64, 56, 2, 0, 0, 0,
    )
    ph_load = struct.pack("<IIQQQQQQ", 1, 7, 0, 0, 0, total_sz, total_sz, 0x1000)
    ph_dyn = struct.pack("<IIQQQQQQ", 2, 6, dyn_vaddr, dyn_vaddr, dyn_vaddr, len(dynamic), len(dynamic), 8)
    img[0:64] = ehdr
    img[64:120] = ph_load
    img[120:176] = ph_dyn
    img[entry_vaddr:entry_vaddr + len(code_bytes)] = code_bytes
    img[ctor_vaddr:ctor_vaddr + len(ctor_bytes)] = ctor_bytes
    img[rodata_vaddr:rodata_vaddr + len(rodata)] = rodata
    img[strtab_vaddr:strtab_vaddr + len(dynstr)] = dynstr
    img[symtab_vaddr:symtab_vaddr + len(dynsym)] = dynsym
    img[rela_vaddr:rela_vaddr + len(rela_dyn)] = rela_dyn
    img[jmprel_vaddr:jmprel_vaddr + len(rela_plt)] = rela_plt
    img[dyn_vaddr:dyn_vaddr + len(dynamic)] = dynamic
    return bytes(img)


def build_test_apks(libfoo_path, apk_ok_path, apk_bad_path):
    with open(libfoo_path, "rb") as f:
        libfoo_bytes = f.read()
    libmain_bytes = build_test_apk_main()
    with zipfile.ZipFile(apk_ok_path, "w") as zf:
        zf.writestr("lib/arm64-v8a/libmain.so", libmain_bytes, compress_type=zipfile.ZIP_DEFLATED)
        zf.writestr("lib/arm64-v8a/libfoo.so", libfoo_bytes, compress_type=zipfile.ZIP_STORED)
        zf.writestr("assets/hello.txt", b"HELLO WORLD", compress_type=zipfile.ZIP_DEFLATED)
        zf.writestr("assets/stored.bin", struct.pack("<I", 0xDEADBEEF), compress_type=zipfile.ZIP_STORED)
    with zipfile.ZipFile(apk_bad_path, "w") as zf:
        zf.writestr("assets/hello.txt", b"NO ARM64", compress_type=zipfile.ZIP_STORED)
        zf.writestr("lib/armeabi-v7a/libmain.so", b"not-arm64", compress_type=zipfile.ZIP_STORED)


def main():
    if len(sys.argv) not in (3, 6, 8):
        sys.exit("usage: mkbin.py <out_dyn.so> <out_exec.elf> [<out_libfoo.so> <out_need.elf> <out_vfsroot> [<out_app.apk> <out_bad.apk>]]")
    for p in sys.argv[1:]:
        if p == sys.argv[5] if len(sys.argv) >= 6 else False:
            continue
        d = os.path.dirname(p)
        if d:
            os.makedirs(d, exist_ok=True)
    build_et_dyn(sys.argv[1])
    build_et_exec(sys.argv[2])
    if len(sys.argv) >= 6:
        build_libfoo(sys.argv[3])
        build_test_need(sys.argv[4])
        vfs_data = os.path.join(sys.argv[5], "data")
        os.makedirs(vfs_data, exist_ok=True)
        with open(os.path.join(vfs_data, "hello.txt"), "wb") as f:
            f.write(b"HELLO WORLD")
    if len(sys.argv) == 8:
        build_test_apks(sys.argv[3], sys.argv[6], sys.argv[7])


if __name__ == "__main__":
    main()
