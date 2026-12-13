#!/usr/bin/env python3
# i486ops.py - the i486 instructions each keyboard path executes for each key event, by class, and their price on
# the intel486 cost model (src/isa/i386/cost/i486.lisp); docs/hid.md, "Paths".
# SPDX-License-Identifier: GPL-3.0-or-later
#
# ops.lisp is lowered with ctil -R dos and compiled as for MS-DOS (clang -m32 -march=i486 -O2), linked with stub.c
# (the real hiddos.c and hid.c, the loader's calls stubbed) into a FreeBSD/i386 program, and run under trace.c, which
# single-steps it and writes every EIP. Each path runs with N patterns and with 0; the difference over 6N key events
# is the path's work for an event. Each executed instruction is classed from llvm-objdump's disassembly (AT&T): a
# branch taken or not by the next EIP, an ALU operation on memory as a load (and a store when memory is its
# destination) beside the ALU, and so on. Each EIP is also put on the host's side (stub.o's functions and the
# compiler's runtime: the back end's decode, queue, clock) or the guest's (the lowered program: the device).
# The classes the model has no row for are priced by [I486PRM] appendix E as noted in PRICE_EXTRA *(unverified:
# from memory)*.
#
#   i486ops.py --ctil CTIL --rt RESOLUTE --cc CLANG --out DIR --model i486.lisp --inputs "a.lisp;b.lisp;..." [--n N]
import argparse, os, re, subprocess, sys
from collections import Counter

PRICE_EXTRA = {'call': 3, 'ret': 5, 'movx': 3, 'push': 1, 'pop': 1, 'brnt': 1, 'jmp': 3, 'other': 2}
BR = re.compile(r'^(j[a-z]+|loop[a-z]*|jcxz|jecxz)$')


def sh(cmd, **kw):
    r = subprocess.run(cmd, capture_output=True, text=True, **kw)
    if r.returncode != 0:
        sys.exit('i486ops: %s failed: %s%s' % (cmd[0], r.stdout[-2000:], r.stderr[-2000:]))
    return r.stdout


def model_rows(path):
    rows = {}
    for m in re.finditer(r'\(:([a-z0-9]+) \(:x ([0-9.]+) ([0-9.]+)', open(path).read()):
        rows[m.group(1)] = float(m.group(3))
    return rows


def classes(mn, ops):
    """the cost classes of one instruction (mnemonic, operand text)"""
    mem = '(' in ops
    dst_mem = mem and ops.rstrip().endswith(')')
    base = re.sub(r'[bwlq]$', '', mn) if mn not in ('call', 'calll', 'jl', 'jle', 'setl', 'setle') else mn
    if mn.startswith('call'):
        return ['call']
    if mn.startswith('ret'):
        return ['ret']
    if mn.startswith('push'):
        return ['push'] + (['load'] if mem else [])
    if mn.startswith('pop'):
        return ['pop']
    if mn.startswith('movz') or mn.startswith('movs') and mn[4:5] in 'bw':
        return ['movx']
    if mn.startswith('mov'):
        return ['store'] if dst_mem else (['load'] if mem else ['alu'])
    if mn.startswith('lea'):
        return ['lea']
    if mn.startswith('set'):
        return ['setcc'] + (['store'] if mem else [])
    if base in ('shl', 'shr', 'sar', 'rol', 'ror', 'shld', 'shrd', 'sal'):
        k = ['shiftcl' if '%cl' in ops else 'shift']
        return (['load'] + k + ['store']) if dst_mem else k
    if base in ('imul',):
        return ['imul']
    if base in ('mul',):
        return ['mulx']
    if base in ('div', 'idiv'):
        return ['div32']
    if base in ('add', 'sub', 'and', 'or', 'xor', 'cmp', 'test', 'inc', 'dec', 'neg', 'not', 'adc', 'sbb', 'xchg',
                'cltd', 'cwtl', 'bswap', 'cmov'):
        if dst_mem and base not in ('cmp', 'test'):
            return ['load', 'alu', 'store']
        return (['load', 'alu'] if mem else ['alu'])
    if mn in ('nop', 'nopl', 'nopw'):
        return []
    return ['other']


def main():
    ap = argparse.ArgumentParser()
    for k in ('ctil', 'rt', 'cc', 'out', 'model', 'inputs'):
        ap.add_argument('--' + k, required=True)
    ap.add_argument('--n', type=int, default=40)
    a = ap.parse_args()
    here = os.path.dirname(os.path.abspath(__file__))
    os.makedirs(a.out, exist_ok=True)
    c = os.path.join(a.out, 'ops.c')
    sh([a.ctil, '--emit', c, '-R', 'dos', '--prefix', 'kit'] + a.inputs.split(';') + [os.path.join(here, 'ops.lisp')])
    # (INPUTS: core, lib, dev.input.ps2, the m6502 package and src/sys/nes's package.lisp and pad.lisp, then this ops.lisp)
    inc = ['-I' + os.path.join(a.rt, d) for d in ('dos', 'unix', 'common', 'hid')]
    flags = ['-m32', '-march=i486', '-O2', '-fno-pic', '-fno-stack-protector', '-DCTIL_PREFIX=kit',
             '-DCTIL_MEM_WINDOW=0x40000000u', '-w'] + inc
    sh([a.cc] + flags + ['-ffreestanding', '-c', c, '-o', os.path.join(a.out, 'ops.o')])
    sh([a.cc] + flags + ['-c', os.path.join(here, 'stub.c'), '-o', os.path.join(a.out, 'stub.o')])
    prog = os.path.join(a.out, 'ops')
    sh([a.cc, '-m32', '-static', '-no-pie', os.path.join(a.out, 'stub.o'), os.path.join(a.out, 'ops.o'), '-o', prog])
    tracer = os.path.join(a.out, 'trace')
    sh([a.cc, '-m32', '-O2', os.path.join(here, 'trace.c'), '-o', tracer])
    # the disassembly: address -> (mnemonic, operands, next address); the host's functions
    dis, order = {}, []
    for line in sh(['llvm-objdump', '-d', '--no-show-raw-insn', prog]).splitlines():
        m = re.match(r'^\s*([0-9a-f]+):\s+(\S+)\s*(.*)$', line)
        if m:
            ad = int(m.group(1), 16)
            dis[ad] = (m.group(2), m.group(3))
            order.append(ad)
    nxt = {order[i]: order[i + 1] for i in range(len(order) - 1)}
    host_syms = set(l.split()[-1] for l in sh(['nm', '--defined-only', os.path.join(a.out, 'stub.o')]).splitlines()
                    if ' T ' in l or ' t ' in l)
    host_syms |= {'__udivdi3', '__umoddi3', '__divdi3', '__moddi3'}
    syms = sorted((int(l.split()[0], 16), l.split()[-1]) for l in sh(['nm', '-n', '--defined-only', prog]).splitlines()
                  if len(l.split()) == 3 and l.split()[1] in 'Tt')
    import bisect
    starts = [s[0] for s in syms]

    def side(ad):
        i = bisect.bisect_right(starts, ad) - 1
        return 'host' if i >= 0 and syms[i][1] in host_syms else 'guest'

    def run(path, n):
        f = os.path.join(a.out, 'trace.%s.%d' % (path, n))
        subprocess.run([tracer, f, prog, path, str(n)], capture_output=True, check=True)
        raw = open(f, 'rb').read()
        os.remove(f)
        eips = [int.from_bytes(raw[i:i + 4], 'little') for i in range(0, len(raw), 4)]
        cnt = Counter()
        for i, ad in enumerate(eips):
            if ad not in dis:
                continue                # the kernel's, a signal's
            mn, ops = dis[ad]
            s = side(ad)
            if BR.match(mn):
                taken = i + 1 < len(eips) and eips[i + 1] != nxt.get(ad)
                cnt[(s, 'jmp' if mn == 'jmp' else ('br' if taken else 'brnt'))] += 1
            else:
                for k in classes(mn, ops):
                    cnt[(s, k)] += 1
        return cnt

    rows = model_rows(a.model)
    events = 6 * a.n
    print('i486ops: %d key events a path (%d patterns of 8 bytes), per event; cycles on intel486' % (events, a.n))
    base = {}
    for path, name in (('f', 'floor'), ('d', 'direct'), ('c', 'decode'), ('e', 'event'), ('r', 'raw'),
                       ('m', 'nesflr'), ('n', 'nesdir'), ('s', 'nesstr')):
        d = run(path, a.n)
        d.subtract(run(path, 0))
        if path == 'f':
            base = d
        for s in ('guest', 'host'):
            per = {k: v / events for (sd, k), v in d.items() if sd == s and v}
            cyc = sum(v * rows.get(k, PRICE_EXTRA.get(k, 1)) for k, v in per.items())
            print('%-6s %-5s %6.1f cycles  %s' % (name, s, cyc,
                  ' '.join('%s %.1f' % (k, v) for k, v in sorted(per.items()))))
            # the same, for 10 events, as the Lisp's :ops lists hold them
            print('       ops10 (%s)' % ' '.join('(:%s . %d)' % (k, round(v * 10)) for k, v in sorted(per.items())
                                                 if round(v * 10) > 0))


main()
