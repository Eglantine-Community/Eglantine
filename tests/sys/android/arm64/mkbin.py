#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Generate a synthetic Android arm64 ET_DYN shared/PIE ELF64 (with DT_RELA R_AARCH64_RELATIVE,
R_AARCH64_GLOB_DAT and R_AARCH64_JUMP_SLOT bionic imports) and a static ET_EXEC ELF64
for android_kit_dyn and android_kit_exec tests."""

import os
import struct
import sys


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

def add_xi(rd, rn, imm12):
    return 0x91000000 | ((imm12 & 0xFFF) << 10) | ((rn & 31) << 5) | (rd & 31)

def ldr_x(rt, rn, off):
    assert off % 8 == 0
    return 0xF9400000 | ((off // 8) << 10) | ((rn & 31) << 5) | (rt & 31)

def str_w(rt, rn, off):
    assert off % 4 == 0
    return 0xB9000000 | ((off // 4) << 10) | ((rn & 31) << 5) | (rt & 31)

def blr(rn):
    return 0xD63F0000 | ((rn & 31) << 5)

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


def main():
    if len(sys.argv) != 3:
        sys.exit("usage: mkbin.py <out_dyn.so> <out_exec.elf>")
    for p in sys.argv[1:]:
        d = os.path.dirname(p)
        if d:
            os.makedirs(d, exist_ok=True)
    build_et_dyn(sys.argv[1])
    build_et_exec(sys.argv[2])


if __name__ == "__main__":
    main()
