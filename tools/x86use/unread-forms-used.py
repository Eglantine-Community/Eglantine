#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""unread-forms-used.py: the x86 forms an x86-64 program's code uses that src/isa/x86 leaves unread.

  unread-forms-used.py [--src TREE] [--objdump PROGRAM] [--all] [--segments] BINARY

BINARY is an x86-64 ELF (a program, a module or an object file); with --segments, one whose section headers are
not there (a decrypted PS4 or PS5 module: eboot.bin, a .prx or .sprx), whose executable segments are read.
PROGRAM (objdump by default: GNU's or LLVM's) disassembles its code in Intel syntax; each instruction's operands become kinds (xmm, ymm, r64, r32, m8 ...
m256, imm8), and the form it is is the form of src/isa/x86 whose name has its mnemonic and whose operands each
take its kind ("xmm/m128" takes xmm and m128). The forms are TREE's (this checkout by default): those of gen/,
then each defined again in src/isa/x86's own files, which take the generated one's place (also through a macro of
the file's: pcmpstr.lisp's DEFPCMPSTR).

Prints each unread form the code uses, by how often: its count, the first address and why the form is unread
(its :unread). With --all, then each instruction no form is named for, by how often: a row sdmgen did not make
a form of, or a name objdump gives that the SDM does not (VCMPLTSD for VCMPSD with an immediate, an implicit
operand), which is for a look.

Exit 0; 1 when the disassembler fails or BINARY is not x86-64 (its words, or the format it has); 2 on an
argument refused (argparse's words)."""

import argparse
import collections
import os
import re
import struct
import subprocess
import sys
import tempfile

MEMORY = {
    "BYTE": "m8",
    "WORD": "m16",
    "DWORD": "m32",
    "QWORD": "m64",
    "TBYTE": "m80",
    "XMMWORD": "m128",
    "YMMWORD": "m256",
    "ZMMWORD": "m512",
}
# what no form describes, and a prefix objdump writes as an instruction of its own
SKIP = ("nop", "nopw", "nopl", "int3", "data16", "cs", "ds", "es", "ss", "fs", "gs", "rex", "rex.w", "lock", "bnd")


def forms_of(tree):
    """{form name: why it is unread, or None}: gen/'s forms, then the ones src/isa/x86's files define again"""
    x86 = os.path.join(tree, "src", "isa", "x86")
    gen = os.path.join(x86, "gen")
    if not os.path.isdir(gen):
        raise SystemExit(f"unread-forms-used.py: {gen} is not a folder: --src names a checkout of xspe")
    forms = {}
    files = [os.path.join(gen, f) for f in sorted(os.listdir(gen)) if f.endswith(".lisp")]
    own = [os.path.join(x86, f) for f in sorted(os.listdir(x86)) if f.endswith(".lisp")]
    for path in files + own:
        with open(path, encoding="utf-8") as f:
            text = f.read()
        # gen/'s forms are DEFINSNs of the ISA x86 (sdmgen), their :unread in (:props ...); a file's own, DEFX86s
        starts = [m.start() for m in re.finditer(r"^\s*\((?:defx86|definsn x86) ", text, re.M)] + [len(text)]
        for a, b in zip(starts, starts[1:]):
            m = re.match(r'\s*\((?:defx86|definsn x86) (\S+) "', text[a:b])
            if m:
                u = re.search(r'(?:\(|\s):unread "((?:[^"\\]|\\.)*)"\)', text[a:b])
                forms[m.group(1)] = u.group(1) if u else None
        if path in own:
            # a form defined again through a macro of the file's own (pcmpstr.lisp's DEFPCMPSTR, gfni.lisp's
            # DEFGF2P8AFFINE, whose DEFX86 is ,NAME): a call of it with a form's name and an opcode string, read
            for m in re.finditer(r'^\s*\((def[a-z0-9-]+) (\S+) "', text, re.M):
                if m.group(1) not in ("defx86", "definsn") and m.group(2) in forms:
                    forms[m.group(2)] = None
    return forms


def with_sections(binary, out):
    """OUT: a copy of the ELF BINARY with a section .textN for each of its executable PT_LOAD segments, and no other,
    for an ELF whose section headers are not there (a PS4 or PS5 module: e_shoff past its end); its type ET_DYN and
    its OS/ABI 0, which objdump takes. None, if BINARY is no 64-bit little-endian ELF"""
    with open(binary, "rb") as f:
        d = bytearray(f.read())
    if d[:4] != b"\x7fELF" or d[4] != 2 or d[5] != 1:
        return None
    (phoff,) = struct.unpack_from("<Q", d, 0x20)
    phentsize, phnum = struct.unpack_from("<HH", d, 0x36)
    texts = []
    for i in range(phnum):
        p_type, p_flags, p_off, p_vaddr, _, p_filesz, _, _ = struct.unpack_from("<IIQQQQQQ", d, phoff + i * phentsize)
        if p_type == 1 and p_flags & 1 and p_filesz:
            texts.append((p_off, p_vaddr, p_filesz))
    names = b"\0.shstrtab\0" + b"".join(b".text%d\0" % i for i in range(len(texts)))
    stroff = len(d)
    d += names
    d += bytes(-len(d) % 8)
    shoff = len(d)
    sh = [bytes(64), struct.pack("<IIQQQQIIQQ", 1, 3, 0, 0, stroff, len(names), 0, 0, 1, 0)]
    pos = len(b"\0.shstrtab\0")
    for i, (off, va, size) in enumerate(texts):
        sh.append(struct.pack("<IIQQQQIIQQ", pos, 1, 6, va, off, size, 0, 0, 16, 0))
        pos += len(b".text%d\0" % i)
    d += b"".join(sh)
    d[7] = 0
    struct.pack_into("<H", d, 0x10, 3)
    struct.pack_into("<Q", d, 0x28, shoff)
    struct.pack_into("<HHH", d, 0x3A, 64, len(sh), 1)
    with open(out, "wb") as f:
        f.write(d)
    return out


def kind(op):
    op = op.strip()
    m = re.match(r"([A-Za-z]+) ptr", op, re.I)  # GNU's XMMWORD PTR, LLVM's xmmword ptr
    if m:
        return MEMORY.get(m.group(1).upper(), "m")
    if re.fullmatch(r"xmm\d+", op):
        return "xmm"
    if re.fullmatch(r"ymm\d+", op):
        return "ymm"
    if re.fullmatch(r"zmm\d+", op):
        return "zmm"
    if re.fullmatch(r"k[0-7]", op):
        return "k"
    if re.fullmatch(r"st(\(\d\))?", op):
        return "st"
    if re.fullmatch(r"r[0-9]+[dwb]|e[a-z]{2}|[a-d][xl]|[sd]il?|[sb]pl?", op):
        return "r32"
    if re.fullmatch(r"r[a-z0-9]+", op):
        return "r64"
    if re.fullmatch(r"0x[0-9a-f]+|\d+", op):
        return "imm8"
    return "?"


def takes(spec, k):
    """does the form's operand SPEC (its name's part: xmm, r/m64, xmm/m128, imm8...) take an operand of kind K?"""
    if spec.startswith("r/m"):
        return k in ("r64", "r32") or (k.startswith("m") and k[1:] == spec[3:])
    for alt in spec.split("/"):
        if (
            alt == k
            or (alt.startswith("imm") and k == "imm8")
            or (alt in ("r32", "r64", "reg") and k in ("r32", "r64"))
        ):
            return True
    return False


def form_of(mn, ops, by_mnemonic):
    hit = None
    for name in by_mnemonic.get(mn, ()):
        parts = name.split("~")[0].split(".")[1:]
        if len(parts) == len(ops) and all(takes(p, k) for p, k in zip(parts, ops)):
            if "~" not in name:
                return name
            hit = hit or name
    return hit


def main(argv):
    p = argparse.ArgumentParser(prog="unread-forms-used.py", description=__doc__.split("\n")[0])
    here = os.path.dirname(os.path.abspath(__file__))
    p.add_argument("--src", default=os.path.dirname(os.path.dirname(here)), help="the xspe checkout (this one)")
    p.add_argument("--objdump", default="objdump", help="the disassembler (objdump)")
    p.add_argument("--all", action="store_true", help="also the instructions no form is named for")
    p.add_argument(
        "--segments",
        action="store_true",
        help="disassemble the executable segments (a PS4 or PS5 module, whose section headers are not there)",
    )
    p.add_argument("binary")
    a = p.parse_args(argv)
    forms = forms_of(a.src)
    by_mnemonic = collections.defaultdict(list)
    for name in forms:
        by_mnemonic[name.split(".")[0]].append(name)
    with tempfile.TemporaryDirectory() as tmp:
        binary = a.binary
        if a.segments:
            binary = with_sections(a.binary, os.path.join(tmp, "segments.elf"))
            if binary is None:
                print(f"unread-forms-used.py: {a.binary} is no 64-bit little-endian ELF (--segments)", file=sys.stderr)
                return 1
        try:
            # its words in English, whatever the locale: the format line is read
            r = subprocess.run(
                [a.objdump, "-d", "--no-show-raw-insn", "-M", "intel", binary],
                capture_output=True,
                text=True,
                env=dict(os.environ, LC_ALL="C"),
            )
        except OSError as e:
            print(f"unread-forms-used.py: {a.objdump} does not run: {e}", file=sys.stderr)
            return 1
    if r.returncode != 0:
        print(f"unread-forms-used.py: {a.objdump} failed ({r.returncode}): {r.stderr.strip()}", file=sys.stderr)
        return 1
    fmt = re.search(r"file format (\S+)", r.stdout)
    if not fmt or fmt.group(1) not in ("elf64-x86-64", "elf64-x86_64"):
        print(
            f"unread-forms-used.py: {a.binary} is {fmt.group(1) if fmt else 'no format objdump names'}, "
            "not elf64-x86-64",
            file=sys.stderr,
        )
        return 1
    used, unnamed, first = collections.Counter(), collections.Counter(), {}
    for line in r.stdout.splitlines():
        m = re.match(r"\s+([0-9a-f]+):\s+(\S+)\s*(.*)", line)
        if not m:
            continue
        addr, mn, rest = m.groups()
        if mn in SKIP or mn.startswith(("rep", "(bad)")):
            continue
        rest = re.sub(r"\s*(#|<).*", "", rest)
        ops = [kind(o) for o in re.split(r",(?![^\[]*\])", rest) if o.strip()]
        name = form_of(mn, ops, by_mnemonic)
        if name is None:
            unnamed[f"{mn} {' '.join(ops)}".strip()] += 1
        elif forms[name] is not None:
            used[name] += 1
            first.setdefault(name, addr)
    for name, n in used.most_common():
        print(f"unread {name}: {n} at 0x{first[name]} ({forms[name]})")
    if a.all:
        for k, n in unnamed.most_common():
            print(f"no form named: {k}: {n}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
