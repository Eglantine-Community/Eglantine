#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""xgdkgen: the Xbox Series X|S console DLLs' exports and their prototypes, src/os/xbox/gen/exports.lisp,
imported one time and committed: Blackwall is not pinned, so no build step and no test reads its tree.
A person runs the import again by hand, and the header and docs/refs.md then name the new commit.

  tools/xgdkgen/xgdkgen.py --blackwall DIR --out FILE [--from VERSION]

Facts only, no code is taken (Blackwall, GPL-3.0-or-later, read for facts and documented signatures;
docs/refs.md [BLACKWALL2]). From a blackwall-core tree:
- CMakeLists.txt: each DLL the runner builds from src/shims (add_library(T SHARED ...)), its file name
  (OUTPUT_NAME, + ".dll") and its BLACKWALL_BUILDING_* definition (target_compile_definitions).
- include/blackwall/*/*_abi.h: the macro each header exports with under a BLACKWALL_BUILDING_* definition
  (#if defined(BLACKWALL_BUILDING_Y) / #define MACRO __declspec(dllexport)), and every declaration
  "MACRO RET NAME(PARAMS);": the DLLs built with Y export NAME, with that prototype.
- src/shims/*.def: a DLL whose sources have a .def exports exactly its EXPORTS (NAME or NAME=INTERNAL,
  @ORDINAL, NONAME); a name's prototype is the declaration of NAME (or of INTERNAL) in any header.
- src/runtime/hle_api.cpp: the Windows DLLs' functions the runner overrides ({"x.dll", "Name", ...});
  their prototypes are Microsoft's, not in the tree: none.
The tests' .def files (tests/**/*.def) are Blackwall's own probe DLLs, not the console's: left out.

A C type becomes a formal type of src/core/hook.lisp: a pointer, an array, a handle or a function pointer
:addr; bool :bool; [u]intN_t :uN/:iN; int, long :i32 (long is 32 bits in [MSX64ABI]); size_t :usize; float
:f32, double :f64; an enum its underlying type (a plain enum :i32); a typedef what it names; a struct by
value of 1, 2, 4 or 8 bytes the unsigned integer of its size, a larger one :addr ([MSX64ABI]: by the
address of a copy). A result struct larger than 8 bytes comes back through a hidden first argument
(RET-BUF :addr), the result then that address. A prototype with a type none of these reads gets no
prototype, and its DLL's comment names it. The output is sorted: a run on the same tree gives the same
file."""

import argparse
import glob
import os
import re
import subprocess
import sys

SCALARS = {
    'void': (':void', 0), 'bool': (':bool', 1), '_Bool': (':bool', 1),
    'char': (':i8', 1), 'signed char': (':i8', 1), 'int8_t': (':i8', 1),
    'unsigned char': (':u8', 1), 'uint8_t': (':u8', 1),
    'short': (':i16', 2), 'int16_t': (':i16', 2), 'unsigned short': (':u16', 2), 'uint16_t': (':u16', 2),
    'wchar_t': (':u16', 2), 'char16_t': (':u16', 2),
    'int': (':i32', 4), 'signed': (':i32', 4), 'signed int': (':i32', 4), 'long': (':i32', 4), 'int32_t': (':i32', 4),
    'unsigned': (':u32', 4), 'unsigned int': (':u32', 4), 'unsigned long': (':u32', 4), 'uint32_t': (':u32', 4),
    'char32_t': (':u32', 4),
    'long long': (':i64', 8), 'int64_t': (':i64', 8), 'intptr_t': (':i64', 8), 'ptrdiff_t': (':isize', 8),
    'unsigned long long': (':u64', 8), 'uint64_t': (':u64', 8), 'uintptr_t': (':u64', 8),
    'size_t': (':usize', 8),
    'float': (':f32', 4), 'double': (':f64', 8),
}
UNSIGNED_OF_SIZE = {1: ':u8', 2: ':u16', 4: ':u32', 8: ':u64'}


def strip_comments(s):
    s = re.sub(r'/\*.*?\*/', ' ', s, flags=re.S)
    return re.sub(r'//[^\n]*', '', s)


def norm(s):
    return ' '.join(s.split())


def block_at(s, i):
    """the text between the brace at S[I] and its match, and the index after the match"""
    depth = 0
    for j in range(i, len(s)):
        if s[j] == '{':
            depth += 1
        elif s[j] == '}':
            depth -= 1
            if depth == 0:
                return s[i + 1:j], j + 1
    return s[i + 1:], len(s)


class Types:
    """the type names of the headers: typedefs, enums and structs"""

    def __init__(self):
        self.alias = {}       # name -> C type text it names
        self.enum = {}        # name -> underlying C type
        self.struct = {}      # name -> body text
        self.funcs = set()    # function types (a pointer to one is :addr; a typedef of a pointer is in alias)
        self.cc = set()       # calling-convention macros, dropped from types

    def scan(self, s):
        for m in re.finditer(r'#\s*define\s+(BLACKWALL_\w+_(?:CALL|CALLBACK))\b', s):
            self.cc.add(m.group(1))
        for m in re.finditer(r'\busing\s+(\w+)\s*=\s*([^;]+);', s):
            self.alias[m.group(1)] = m.group(2)
        for m in re.finditer(r'\b(?:typedef\s+)?enum\s+(?:class\s+)?(\w+)\s*(?::\s*([\w ]+?))?\s*\{', s):
            self.enum[m.group(1)] = m.group(2) or 'int'
            body, end = block_at(s, m.end() - 1)
            t = re.match(r'\s*(\w+)\s*;', s[end:])
            if m.group(0).startswith('typedef') and t:
                self.enum[t.group(1)] = self.enum[m.group(1)]
        for m in re.finditer(r'\b(typedef\s+)?(struct|union)\s+(\w+)\s*\{', s):
            body, end = block_at(s, m.end() - 1)
            self.struct[m.group(3)] = (m.group(2), body)
            if m.group(1):
                t = re.match(r'\s*(\w+)\s*;', s[end:])
                if t:
                    self.struct[t.group(1)] = (m.group(2), body)
        # typedef R (CC NAME)(...); a function type. typedef R (CC *NAME)(...); a pointer to one
        for m in re.finditer(r'\btypedef\s+[^;{}()]*?\(\s*(?:\w+\s+)*?(\*?)\s*(\w+)\s*\)\s*\(', s):
            if m.group(1):
                self.alias[m.group(2)] = 'void*'
            else:
                self.funcs.add(m.group(2))
        # typedef T NAME; (T no braces, no parentheses), typedef struct X* NAME;
        for m in re.finditer(r'\btypedef\s+([^;{}()]+?)\s*\b(\w+)\s*;', s):
            if m.group(2) not in self.struct and m.group(2) not in self.enum:
                self.alias[m.group(2)] = m.group(1)

    def base(self, t):
        """T without qualifiers, struct/enum keywords and calling conventions; and its pointer depth"""
        t = re.sub(r'\b(const|volatile|struct|enum|union|class)\b', ' ', t)
        for cc in self.cc:
            t = re.sub(r'\b%s\b' % cc, ' ', t)
        stars = t.count('*') + t.count('&')
        return norm(t.replace('*', ' ').replace('&', ' ')), stars

    def size(self, name, seen=()):
        """the size and alignment of the type NAME, or None"""
        if name in SCALARS:
            n = SCALARS[name][1]
            return (n, n) if n else None
        if name in seen:
            return None
        if name in self.enum:
            return self.size(self.base(self.enum[name])[0], seen + (name,))
        if name in self.alias:
            b, stars = self.base(self.alias[name])
            return (8, 8) if stars else self.size(b, seen + (name,))
        if name in self.struct:
            kind, body = self.struct[name]
            return self.body_size(kind, body, seen + (name,))
        return None

    def body_size(self, kind, body, seen):
        off, align, i = 0, 1, 0
        body = body.strip()
        members = []
        while i < len(body):
            m = re.match(r'\s*(struct|union)\s*\{', body[i:])
            if m:
                inner, end = block_at(body, i + m.end() - 1)
                tail = re.match(r'\s*(\w*)\s*;', body[end:])
                members.append(self.body_size(m.group(1), inner, seen))
                i = end + (tail.end() if tail else 0)
                continue
            j = body.find(';', i)
            if j < 0:
                break
            decl = norm(body[i:j])
            i = j + 1
            if not decl:
                continue
            a = re.match(r'(.*?)\b(\w+)\s*((?:\[\s*\w+\s*\])*)$', decl)
            if not a or ':' in decl:
                return None
            b, stars = self.base(a.group(1))
            sz = (8, 8) if stars else self.size(b, seen)
            if sz is None:
                return None
            for d in re.findall(r'\[\s*(\w+)\s*\]', a.group(3)):
                if not d.isdigit():
                    return None
                sz = (sz[0] * int(d), sz[1])
            members.append(sz)
        if not members or None in members:
            return None
        for n, al in members:
            align = max(align, al)
            if kind == 'union':
                off = max(off, n)
            else:
                off = (off + al - 1) // al * al + n
        return ((off + align - 1) // align * align, align)

    def formal(self, t, seen=()):
        """the formal type of the C type T: (':TYPE', None), ('struct', SIZE) for a struct by value, or None"""
        if re.search(r'\[', t):
            return (':addr', None)
        b, stars = self.base(t)
        if stars:
            return (':addr', None)
        if b in SCALARS:
            return (SCALARS[b][0], None)
        if b in seen:
            return None
        if b in self.funcs:
            return None             # a function type by value: not a parameter's type
        if b in self.enum:
            return self.formal(self.enum[b], seen + (b,))
        if b in self.alias:
            return self.formal(self.alias[b], seen + (b,))
        if b in self.struct:
            sz = self.size(b)
            return ('struct', sz[0]) if sz else None
        return None


def lisp_name(c, used):
    """C's parameter name as a Lisp variable: camelCase -> camel-case, _ -> -; unique among USED"""
    s = re.sub(r'([a-z0-9])([A-Z])', r'\1-\2', c)
    s = re.sub(r'([A-Z]+)([A-Z][a-z])', r'\1-\2', s).replace('_', '-').strip('-').lower() or 'arg'
    if s in ('t', 'nil', 'pi', 'cpu') or s[0].isdigit():
        s = 'a-' + s
    base, k = s, 2
    while s in used:
        s = '%s-%d' % (base, k)
        k += 1
    used.add(s)
    return s


def split_params(p):
    out, depth, cur = [], 0, ''
    for ch in p:
        if ch in '([':
            depth += 1
        elif ch in ')]':
            depth -= 1
        if ch == ',' and depth == 0:
            out.append(cur)
            cur = ''
        else:
            cur += ch
    out.append(cur)
    return [norm(x) for x in out if norm(x)]


def prototype(types, ret, params):
    """(plist text) of a declaration, or None when a type cannot be read"""
    r = types.formal(ret)
    if r is None:
        return None
    args, used, variadic = [], set(), False
    if r[0] == 'struct':
        if r[1] in UNSIGNED_OF_SIZE:
            r = (UNSIGNED_OF_SIZE[r[1]], None)
        else:
            args.append((lisp_name('ret_buf', used), ':addr'))
            r = (':addr', None)
    ps = split_params(params)
    if ps == ['void']:
        ps = []
    for i, p in enumerate(ps):
        if p == '...':
            variadic = True
            continue
        if '(' in p:                        # a function pointer written in place
            m = re.search(r'\(\s*\*\s*(\w*)\s*\)', p)
            args.append((lisp_name(m.group(1) if m and m.group(1) else 'a%d' % i, used), ':addr'))
            continue
        m = re.match(r'(.*?[\s*&])(\w+)\s*((?:\[[^\]]*\])*)$', p)
        if m and norm(m.group(1)) and not (m.group(2) in SCALARS and not m.group(3)) \
                and norm(m.group(1)) not in ('const', 'struct', 'enum', 'unsigned', 'signed'):
            ctype, cname = m.group(1) + m.group(3), m.group(2)
        else:
            ctype, cname = p, 'a%d' % i
        f = types.formal(ctype)
        if f is None or f[0] == ':void':
            return None
        if f[0] == 'struct':
            f = (UNSIGNED_OF_SIZE.get(f[1], ':addr'), None)
        args.append((lisp_name(cname, used), f[0]))
    text = ':ret %s :args (%s)' % (r[0], ' '.join('(%s %s)' % a for a in args))
    if variadic:
        text += ' :variadic 1'
    return text


def cmake_dlls(top):
    """{target: (dll file name, [sources], building definition or None)} of the shims"""
    s = strip_comments(open(os.path.join(top, 'CMakeLists.txt'), encoding='utf-8').read())
    s = re.sub(r'#[^\n]*', '', s)
    out = {}
    for m in re.finditer(r'add_library\(\s*(\w+)\s+SHARED\s+([^)]*)\)', s):
        srcs = m.group(2).split()
        if srcs and all(x.startswith('src/shims/') for x in srcs):
            out[m.group(1)] = [m.group(1), srcs, None]
    for m in re.finditer(r'set_target_properties\(\s*(\w+)\s+PROPERTIES\s+([^)]*)\)', s):
        o = re.search(r'OUTPUT_NAME\s+"?([\w.]+)"?', m.group(2))
        if o and m.group(1) in out:
            out[m.group(1)][0] = o.group(1)
    for m in re.finditer(r'target_compile_definitions\(\s*(\w+)\s+PRIVATE\s+([^)]*)\)', s):
        b = re.search(r'\b(BLACKWALL_BUILDING_\w+?)(?:=\w+)?\b', m.group(2))
        if b and m.group(1) in out:
            out[m.group(1)][2] = b.group(1)
    return {t: (v[0] + '.dll', v[1], v[2]) for t, v in out.items()}


def read_def(path):
    """[(name, internal, ordinal or None)] of a .def's EXPORTS"""
    out, on = [], False
    for line in open(path, encoding='utf-8'):
        line = line.split(';')[0].strip()
        if not line:
            continue
        if re.match(r'(LIBRARY|NAME)\b', line):
            continue
        if line == 'EXPORTS':
            on = True
            continue
        if not on:
            continue
        m = re.match(r'([^\s=]+)(?:\s*=\s*(\S+))?(?:\s+@\s*(\d+))?', line)
        if m:
            out.append((m.group(1), m.group(2) or m.group(1), int(m.group(3)) if m.group(3) else None))
    return out


def scan(top):
    types = Types()
    texts = {}
    for h in sorted(glob.glob(os.path.join(top, 'include', 'blackwall', '*', '*_abi.h'))):
        texts[h] = strip_comments(open(h, encoding='utf-8').read())
        types.scan(texts[h])
    macro_def = {}           # export macro -> BLACKWALL_BUILDING_*
    decls = {}               # name -> (macro, ret, params)
    unread = {}              # macro -> names declared in a form the scan does not take
    for h, s in texts.items():
        for m in re.finditer(r'defined\s*\(\s*(BLACKWALL_BUILDING_\w+)\s*\)\s*\n\s*#\s*define\s+(BLACKWALL_\w+_API)\s+'
                             r'__declspec\s*\(\s*dllexport\s*\)', s):
            macro_def[m.group(2)] = m.group(1)
        for m in re.finditer(r'\b(BLACKWALL_\w+_API)\s+([^;{}#]*?)\b(\w+)\s*\(', s):
            if m.group(1) not in macro_def and not re.search(r'#\s*define\s+%s\b' % m.group(1), s):
                continue
            body, k, depth = '', m.end(), 1
            while k < len(s) and depth:
                depth += {'(': 1, ')': -1}.get(s[k], 0)
                if depth:
                    body += s[k]
                k += 1
            tail = re.match(r'\s*(?:noexcept\s*)?;', s[k:])
            if not tail:
                unread.setdefault(m.group(1), []).append(m.group(3))
                continue
            decls[m.group(3)] = (m.group(1), norm(m.group(2)), norm(body))
    return types, macro_def, decls


def hle_api_names(top):
    p = os.path.join(top, 'src', 'runtime', 'hle_api.cpp')
    out = {}
    if os.path.exists(p):
        for m in re.finditer(r'\{\s*"([\w.-]+\.dll)"\s*,\s*"(\w+)"', strip_comments(open(p, encoding='utf-8').read())):
            out.setdefault(m.group(1), set()).add(m.group(2))
    return out


def collect(top):
    """{dll: {name: (ordinal or None, plist text or None)}}"""
    types, macro_def, decls = scan(top)
    def_macros = {}
    for mac, d in macro_def.items():
        def_macros.setdefault(d, []).append(mac)
    dlls = {}
    for target, (dll, srcs, building) in sorted(cmake_dlls(top).items()):
        exp = dlls.setdefault(dll, {})
        defs = [x for x in srcs if x.endswith('.def')]
        if defs:
            for d in defs:
                for name, internal, ordinal in read_def(os.path.join(top, d)):
                    dec = decls.get(name) or decls.get(internal)
                    exp[name] = (ordinal, prototype(types, dec[1], dec[2]) if dec else None)
        elif building:
            for name, (mac, ret, params) in decls.items():
                if mac in def_macros.get(building, []):
                    exp[name] = (None, prototype(types, ret, params))
    for dll, names in hle_api_names(top).items():
        exp = dlls.setdefault(dll, {})
        for n in names:
            exp.setdefault(n, (None, None))
    return {d: e for d, e in dlls.items() if e}


def rev(d):
    try:
        return subprocess.run(['git', '-C', d, 'rev-parse', '--short=7', 'HEAD'], check=True, capture_output=True,
                              text=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return 'a tree of no git commit'


def lisp_string(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


def wrap_names(prefix, names, width=110):
    lines, cur = [], prefix
    for n in names:
        if len(cur) + len(n) + 1 > width:
            lines.append(cur.rstrip())
            cur = ';;   '
        cur += n + ' '
    lines.append(cur.rstrip())
    return lines


def write(dlls, out, frm):
    n = sum(len(e) for e in dlls.values())
    np = sum(1 for e in dlls.values() for v in e.values() if v[1])
    lines = [';;;; exports.lisp - the Xbox Series X|S console DLLs\' exports, generated by tools/xgdkgen: do not edit.',
             ';;;; SPDX-License-Identifier: GPL-3.0-or-later',
             ';;;;',
             ';;;; Facts only (DLL names, export names, ordinals, prototypes as formal types), no code: Blackwall',
             ';;;; %s, GPL-3.0-or-later, read for facts and documented signatures ([BLACKWALL2] in docs/refs.md):' % frm,
             ';;;; its shims\' CMake targets, src/shims/*.def, include/blackwall/*/*_abi.h, src/runtime/hle_api.cpp.',
             ';;;; %d exports in %d DLLs, %d with a prototype. Each entry: (NAME ORDINAL-or-nil [:ret T :args' % (n, len(dlls), np),
             ';;;; ((VAR T) ...) [:variadic 1]]), in the hook grammar of src/core/hook.lisp; an entry with no plist has',
             ';;;; no prototype the scan could read. Imported one time; made again only by hand (tools/xgdkgen).',
             '',
             '(in-package :os.xbox)',
             '']
    for dll in sorted(dlls, key=str.lower):
        e = dlls[dll]
        bare = sorted((k for k in e if not e[k][1]), key=str.lower)
        if bare:
            lines += wrap_names(';; %s: %d with no prototype: ' % (dll, len(bare)), bare)
        lines.append('(defxdll %s' % lisp_string(dll))
        for name in sorted(e, key=lambda k: (k.lower(), k)):
            ordinal, proto = e[name]
            o = str(ordinal) if ordinal is not None else 'nil'
            lines.append('  (%s %s%s)' % (lisp_string(name), o, ' ' + proto if proto else ''))
        lines[-1] += ')'
        lines.append('')
    with open(out, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--blackwall', required=True)
    ap.add_argument('--out', required=True)
    ap.add_argument('--from', dest='frm', help='the Blackwall version the header names (default: its git commit)')
    a = ap.parse_args(argv)
    write(collect(a.blackwall), a.out, 'commit ' + (a.frm or rev(a.blackwall)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
