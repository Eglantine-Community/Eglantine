#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""winspec: the Windows DLLs' exports as stubs, one Lisp file a DLL (src/os/win32/dll, cmake/win32.cmake).

  tools/winspec/winspec.py --wine DIR --out DIR [--check]

Facts only, no code is taken (Wine is LGPL-2.1-or-later; docs/refs.md [WINESRC]): each dlls/<dir>/<dir>.spec
of a Wine tree gives a DLL's exports, their ordinals, calling conventions, argument kinds and forwards
(winebuild's spec format, tools/winebuild/winebuild.man.in). The 16-bit modules (*.dll16, *.drv16, *.exe16,
*.vxd) are left out, and every entry the x86-64 build of the DLL does not export (-arch, -i386, the 16-bit
argument kinds). A directory with no suffix is <dir>.dll; a suffix that is not a PE module's (windows.media)
is part of the name.

A function's prototype is read from Wine's C source when it can be (the implementing function in the DLL's
.c files, the DLL a forward names, then include/'s declarations): its result, its arguments' names and types
in the hook grammar, through the typedefs hoisted from the headers down to known leaves (HARD), and its
Windows types kept (:win-ret, :win-args; ../types.lisp says what each is). Else Wine's argument kinds.

A file is patched, never overwritten: its header (the comment, the package, the defwin32-dll form) and its
stub section (after the line STUBS) are made again; everything between them is kept as it is: the forms
written by hand (a function with a body, a prototype made exact, helpers, resources). A function a form of
the kept part names gets no stub. A form of the stub section that is no longer a stub (a body, or more than
one line) is moved to the end of the kept part. A run on the same tree changes nothing; --check says which
files a run would change and exits 1 if any."""

import argparse
import os
import re
import sys

SKIP_SUFFIX = {'dll16', 'drv16', 'exe16', 'vxd', 'mod16'}
PE_SUFFIX = {'dll', 'drv', 'sys', 'cpl', 'ocx', 'acm', 'ds', 'ax', 'exe', 'tlb', 'tsp', 'msstyles', 'efi'}
CONV = {'stdcall', 'cdecl', 'varargs', 'thiscall', 'fastcall'}
# winebuild's argument kinds -> (the argument's name stem, the hook type) on x86-64: long is pointer-sized,
# int128 goes by its address (the Windows x64 convention)
KIND = {'word': ('word', ':u16'), 's_word': ('sword', ':i16'), 'long': ('long', ':i64'),
        'int64': ('int64-', ':i64'), 'int128': ('int128-', ':addr'), 'float': ('float', ':f32'),
        'double': ('double', ':f64'), 'ptr': ('ptr', ':addr'), 'str': ('str', ':addr'),
        'wstr': ('wstr', ':addr')}
KIND16 = {'segptr', 'segstr'}
STUBS = ';;; STUBS'
PROTO = '@PROTO@'


def module_name(d):
    """the DLL's file name for the directory D"""
    if '.' in d:
        suffix = d.rsplit('.', 1)[1]
        if suffix in PE_SUFFIX:
            return d
    return d + '.dll'


def lisp_name(module):
    return (module[:-4] if module.lower().endswith('.dll') else module) + '.lisp'


def canonical_path(module):
    """where the DLL manager says the DLL is: System32, a driver in System32\\drivers"""
    sub = 'System32\\drivers\\' if module.lower().endswith('.sys') else 'System32\\'
    return 'C:\\Windows\\' + sub + module


def lstr(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


def arch_ok(flags):
    """the entry is exported by the x86-64 build"""
    for f in flags:
        if f == '-i386':
            return False
        if f.startswith('-arch='):
            ok = None
            for a in f[6:].split(','):
                neg = a.startswith('!')
                a = a.lstrip('!')
                hit = a in ('x86_64', 'win64')
                if neg:
                    if hit:
                        return False
                    ok = True if ok is None else ok
                elif hit:
                    ok = True
                else:
                    ok = bool(ok)
            if not ok:
                return False
    return True


def number(tok):
    t = tok.strip()
    neg = t.startswith('-')
    t = t.lstrip('-')
    v = int(t, 16) if t.lower().startswith('0x') else int(t)
    return ('-' if neg else '') + ('#x%X' % v if tok.strip().lstrip('-').lower().startswith('0x') else str(v))


def spec_lines(path):
    text = open(path, encoding='utf-8', errors='replace').read()
    text = text.replace('\\\n', ' ')
    for line in text.split('\n'):
        line = re.sub(r'(^|\s)#.*$', '', line).strip()
        if line:
            yield line


def parse_spec(path):
    """-> ([entry], [note]); an entry (kind, name, plist-text, info): a function's plist holds PROTO where
    its prototype goes, info its spec argument kinds, whether it is variadic, its forward and the name of the
    C function that implements it (the spec's handler, else the export's own name)"""
    out, notes, seen = [], [], set()
    for line in spec_lines(path):
        info = None
        tok = line.split()
        if tok[0] == 'apiset':
            # apiset NAME = [TARGET ...]
            m = re.match(r'apiset\s+(\S+)\s*=\s*(.*)$', line)
            if not m:
                notes.append('unread: ' + line)
                continue
            hosts = [h for h in m.group(2).split() if not h.startswith('-')]
            plist = ':hosts (' + ' '.join(lstr(h) for h in hosts) + ')'
            out.append(('apiset', m.group(1), plist, None))
            continue
        if not (tok[0] == '@' or tok[0].isdigit()) or len(tok) < 3:
            notes.append('unread: ' + line)
            continue
        ordinal = None if tok[0] == '@' else int(tok[0])
        kind = tok[1]
        i = 2
        flags = []
        while i < len(tok) and tok[i].startswith('-') and tok[i] != '-':
            flags.append(tok[i])
            i += 1
        rest = ' '.join(tok[i:])
        if kind == 'pascal' or '-ret16' in flags or not arch_ok(flags):
            continue
        keys = []
        if ordinal is not None:
            keys.append(':ordinal %d' % ordinal)
        if '-noname' in flags:
            keys.append(':noname t')
        if '-private' in flags:
            keys.append(':private t')
        if kind in CONV:
            m = re.match(r'([^\s(]+)\s*\(([^)]*)\)\s*(\S*)', rest)
            if not m:
                notes.append('unread: ' + line)
                continue
            name, args, target = m.group(1), m.group(2).split(), m.group(3)
            if any(a in KIND16 for a in args):
                continue
            if any(a not in KIND for a in args):
                notes.append('unknown kind: ' + line)
                continue
            forward = target if '.' in target and not target.startswith('.') else None
            info = {'args': args, 'variadic': kind == 'varargs', 'forward': forward,
                    'impl': target if target and not forward else name}
            keys.append(PROTO)
            if forward:
                keys.append(':forward ' + lstr(forward))
            head = {'varargs': 'cdecl'}.get(kind, kind)
        elif kind == 'stub':
            name = tok[i] if i < len(tok) else None
            head = 'stub'
        elif kind == 'extern':
            name = tok[i] if i < len(tok) else None
            target = tok[i + 1] if i + 1 < len(tok) else ''
            if '.' in target and not target.startswith('.'):
                keys.append(':forward ' + lstr(target))
            head = 'extern'
        elif kind == 'variable':
            m = re.match(r'([^\s(]+)\s*\(([^)]*)\)', rest)
            if not m:
                notes.append('unread: ' + line)
                continue
            name = m.group(1)
            keys.append(':values (%s)' % ' '.join(number(v) for v in m.group(2).split()))
            head = 'variable'
        elif kind == 'equate':
            name = tok[i]
            keys.append(':value ' + number(tok[i + 1]))
            head = 'equate'
        else:
            notes.append('unknown type: ' + line)
            continue
        if name == '@' and ordinal is not None:
            # an export by ordinal only, with no name: "#ORDINAL", as the Orbis HLE names a function known
            # by its NID only
            name = '#%d' % ordinal
            if ':noname t' not in keys:
                keys.append(':noname t')
        if name is None or name == '@':
            notes.append('no name: ' + line)
            continue
        if name in seen:
            notes.append('again, left out: ' + name)
            continue
        seen.add(name)
        out.append((head, name, ' '.join(keys), info))
    return out, notes


# --- the C side: prototypes from Wine's sources, types hoisted from its headers

# the leaves the hoister does not derive (Wine's headers define them under #if: LLP64, _WIN64)
HARD = {
    'void': ':void', 'VOID': ':void',
    'char': ':i8', 'signed char': ':i8', 'unsigned char': ':u8', 'short': ':i16', 'signed short': ':i16',
    'unsigned short': ':u16', 'short int': ':i16', 'unsigned short int': ':u16', 'int': ':i32', 'signed': ':i32',
    'signed int': ':i32', 'unsigned': ':u32', 'unsigned int': ':u32', 'long': ':i32', 'long int': ':i32',
    'signed long': ':i32', 'unsigned long': ':u32', 'unsigned long int': ':u32', 'long long': ':i64',
    'signed long long': ':i64', 'unsigned long long': ':u64', '__int64': ':i64', 'unsigned __int64': ':u64',
    'float': ':f32', 'double': ':f64', 'long double': ':f64', 'size_t': ':usize', 'ssize_t': ':isize',
    'intptr_t': ':i64', 'uintptr_t': ':u64', 'ptrdiff_t': ':i64', 'wchar_t': ':u16', '_Bool': ':bool',
    'bool': ':bool', 'int8_t': ':i8', 'uint8_t': ':u8', 'int16_t': ':i16', 'uint16_t': ':u16', 'int32_t': ':i32',
    'uint32_t': ':u32', 'int64_t': ':i64', 'uint64_t': ':u64',
    'BOOL': ':i32', 'BOOLEAN': ':u8', 'BYTE': ':u8', 'UCHAR': ':u8', 'CHAR': ':i8', 'CCHAR': ':i8',
    'WCHAR': ':u16', 'WORD': ':u16', 'USHORT': ':u16', 'SHORT': ':i16', 'INT': ':i32', 'UINT': ':u32',
    'LONG': ':i32', 'ULONG': ':u32', 'DWORD': ':u32', 'LONGLONG': ':i64', 'ULONGLONG': ':u64',
    'DWORDLONG': ':u64', 'DWORD64': ':u64', 'INT64': ':i64', 'UINT64': ':u64', 'LONG64': ':i64',
    'ULONG64': ':u64', 'INT32': ':i32', 'UINT32': ':u32', 'LONG32': ':i32', 'ULONG32': ':u32', 'DWORD32': ':u32',
    'INT8': ':i8', 'UINT8': ':u8', 'INT16': ':i16', 'UINT16': ':u16',
    'INT_PTR': ':i64', 'UINT_PTR': ':u64', 'LONG_PTR': ':i64', 'ULONG_PTR': ':u64', 'DWORD_PTR': ':u64',
    'HALF_PTR': ':i32', 'UHALF_PTR': ':u32', 'SIZE_T': ':usize', 'SSIZE_T': ':isize',
    'WPARAM': ':u64', 'LPARAM': ':i64', 'LRESULT': ':i64', 'HRESULT': ':i32', 'NTSTATUS': ':i32',
    'FLOAT': ':f32', 'DOUBLE': ':f64', 'ATOM': ':u16', 'COLORREF': ':u32', 'LCID': ':u32', 'LANGID': ':u16',
    'HANDLE': ':addr', 'PVOID': ':addr', 'LPVOID': ':addr', 'LPCVOID': ':addr', 'PCVOID': ':addr',
    'va_list': ':addr', '__ms_va_list': ':addr', '__builtin_ms_va_list': ':addr', 'FARPROC': ':addr',
    'PROC': ':addr', 'NEARPROC': ':addr', 'HMODULE': ':addr', 'HINSTANCE': ':addr', 'HGLOBAL': ':addr',
    'HLOCAL': ':addr', 'HKEY': ':addr', 'HWND': ':addr', 'HDC': ':addr', 'BSTR': ':addr', 'LPSTR': ':addr',
    'LPCSTR': ':addr', 'LPWSTR': ':addr', 'LPCWSTR': ':addr', 'PSTR': ':addr', 'PCSTR': ':addr', 'PWSTR': ':addr',
    'PCWSTR': ':addr', 'LPTSTR': ':addr', 'LPCTSTR': ':addr',
}
# structs passed by value in one eightbyte (the Windows x64 convention passes larger ones by address)
SMALL_STRUCT = {'POINT': ':u64', 'POINTL': ':u64', 'SIZE': ':u64', 'SIZEL': ':u64', 'POINTS': ':u32',
                'FILETIME': ':u64', 'LARGE_INTEGER': ':i64', 'ULARGE_INTEGER': ':u64', 'LUID': ':u64',
                'D2D1_POINT_2F': ':u64', 'D2D_POINT_2F': ':u64', 'D2D1_SIZE_F': ':u64', 'D2D_SIZE_F': ':u64',
                'D2D1_SIZE_U': ':u64', 'D2D_SIZE_U': ':u64', 'COORD': ':u32'}
QUALS = {'const', 'volatile', 'CONST', 'register', 'IN', 'OUT', 'OPTIONAL', 'restrict', '__restrict',
         'UNALIGNED', '__unaligned', 'FAR', 'NEAR', 'far', 'near', 'static', 'inline', '__inline', 'extern',
         '__forceinline', 'EXTERN_C'}
CALLCONV = {'WINAPI', 'CDECL', 'NTAPI', '__cdecl', '__stdcall', '__fastcall', '__thiscall', 'WINAPIV', 'APIENTRY',
            'CALLBACK', 'STDMETHODCALLTYPE', 'STDAPICALLTYPE', 'STDAPIVCALLTYPE', 'PASCAL', 'pascal', 'WINGDIPAPI',
            'APIPRIVATE', 'RPC_ENTRY', 'NET_API_FUNCTION', 'WSAAPI', 'FASTCALL', 'IMAGEAPI', '__ms_abi__'}
KEYWORDS = {'if', 'while', 'for', 'switch', 'return', 'sizeof', 'else', 'case', 'goto', 'do', 'typedef',
            '__attribute__', 'defined', '__TRY', '__EXCEPT', 'C_ASSERT'}
CRET = {'STDAPI': 'HRESULT', 'WINOLEAPI': 'HRESULT', 'STDMETHODIMP': 'HRESULT', 'WINOLEAUTAPI': 'HRESULT'}


def c_clean(text):
    """C TEXT with its comments, preprocessor lines, string and character literals blanked"""
    text = re.sub(r'\\\n', ' ', text)
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if text.startswith('/*', i):
            j = text.find('*/', i + 2)
            i = n if j < 0 else j + 2
            out.append(' ')
        elif text.startswith('//', i):
            j = text.find('\n', i)
            i = n if j < 0 else j
        elif c == '"' or c == "'":
            j = i + 1
            while j < n and text[j] != c and text[j] != '\n':
                j += 2 if text[j] == '\\' else 1
            out.append(c + c)
            i = j + 1
        else:
            out.append(c)
            i += 1
    text = ''.join(out)
    return re.sub(r'(?m)^[ \t]*#.*$', '', text)


def c_words(t):
    return re.findall(r'[A-Za-z_]\w*|\*|\[', t)


class CTypes:
    """the hoisted typedefs of Wine's headers: NAME -> (kind, base words, pointers)"""

    def __init__(self):
        self.defs = {}
        self.text = {}

    def add(self, name, kind, base, ptr, text):
        if name not in self.defs:
            self.defs[name] = (kind, base, ptr)
            self.text[name] = text

    def scan(self, text):
        for m in re.finditer(r'\bDECLARE_HANDLE\s*\(\s*(\w+)\s*\)', text):
            self.add(m.group(1), 'handle', [], 1, 'DECLARE_HANDLE(%s)' % m.group(1))
        for m in re.finditer(r'\btypedef\b', text):
            i, d, n = m.end(), 0, len(text)
            j = i
            while j < n:
                if text[j] in '({':
                    d += 1
                elif text[j] in ')}':
                    d -= 1
                elif text[j] == ';' and d == 0:
                    break
                j += 1
            self.typedef(' '.join(text[i:j].split()))

    def typedef(self, t):
        fp = re.search(r'\(\s*(?:[A-Za-z_]\w*\s+)*\*\s*([A-Za-z_]\w*)\s*\)\s*\(', t)
        if fp:
            self.add(fp.group(1), 'function-pointer', [], 1, t)
            return
        if '{' in t:
            head = t[:t.index('{')].split()
            kind = head[0] if head and head[0] in ('struct', 'union', 'enum') else 'struct'
            decls = t[t.rindex('}') + 1:]
            for dcl in decls.split(','):
                w = c_words(dcl)
                names = [x for x in w if x not in ('*', '[') and x not in QUALS and not x.startswith('DECLSPEC')]
                if not names:
                    continue
                ptr = w.count('*') + w.count('[')
                self.add(names[-1], kind if not ptr else 'pointer', [kind], ptr, t if not ptr else '%s *' % kind)
            return
        parts = [p.strip() for p in t.split(',')]
        w = c_words(parts[0])
        if '(' in parts[0] or len(w) < 2:
            return
        base = [x for x in w[:-1] if x not in QUALS and x != '*']
        name = w[-1]
        if name == '[' or not base:
            return
        self.add(name, 'alias', base, w.count('*') + w.count('['), t)
        for p in parts[1:]:
            pw = c_words(p)
            nm = [x for x in pw if x not in ('*', '[') and x not in QUALS]
            if nm:
                self.add(nm[-1], 'alias', base, pw.count('*') + pw.count('['), t)

    def resolve(self, base, ptr, depth=0):
        """-> (hook type or None, kind) of the C type BASE (its words) with PTR pointers"""
        if ptr:
            return ':addr', 'pointer'
        words = [x for x in base if x not in QUALS]
        if not words:
            return None, None
        key = ' '.join(words)
        if key in HARD:
            return HARD[key], 'scalar'
        if words[0] == 'enum':
            return ':i32', 'enum'
        if words[0] in ('struct', 'union'):
            tag = words[-1].lstrip('_')
            return SMALL_STRUCT.get(tag), 'struct'
        if len(words) > 1:
            return None, None
        name = words[0]
        if name in SMALL_STRUCT:
            return SMALL_STRUCT[name], 'struct'
        d = self.defs.get(name)
        if not d or depth > 12:
            return None, None
        kind, b, p = d
        if kind in ('handle', 'function-pointer', 'pointer') or p:
            return ':addr', kind if kind != 'alias' else 'pointer'
        if kind == 'enum':
            return ':i32', 'enum'
        if kind in ('struct', 'union'):
            return SMALL_STRUCT.get(name), kind
        return self.resolve(b, 0, depth + 1)


def c_param(p):
    """-> (name or None, base words, pointers, function pointer?) of one C parameter"""
    fp = re.search(r'\(\s*(?:[A-Za-z_]\w*\s+)*\*\s*([A-Za-z_]\w*)?\s*\)\s*\(', p)
    if fp:
        return fp.group(1), [], 1, True
    p = re.sub(r'\b__attribute__\s*\(\(.*?\)\)', ' ', p)
    w = [x for x in c_words(p) if x not in QUALS and not x.startswith('__WINE_') and not x.startswith('_In')
         and not x.startswith('_Out') and not x.startswith('_Inout') and x not in CALLCONV]
    ptr = w.count('*') + w.count('[')
    w = [x for x in w if x not in ('*', '[')]
    if not w:
        return None, [], ptr, False
    if len(w) == 1 or (len(w) == 2 and w[0] in ('struct', 'union', 'enum')) or ' '.join(w) in HARD:
        return None, w, ptr, False
    return w[-1], w[:-1], ptr, False


DEF_RE = re.compile(r'(?:^|(?<=[;{}]))\s*((?:[A-Za-z_]\w*[\s\*]+)+?)([A-Za-z_]\w*)\s*'
                    r'\(([^()]*(?:\([^()]*(?:\([^()]*\)[^()]*)*\)[^()]*)*)\)\s*(\{|;)')


def c_protos(text, defs_only):
    """{name: (ret words, ret pointers, [params], variadic, static)} of the function definitions (and, with
    DEFS_ONLY false, declarations) in the cleaned C TEXT"""
    res = {}
    for m in DEF_RE.finditer(text):
        if defs_only and m.group(4) != '{':
            continue
        name = m.group(2)
        head = c_words(m.group(1))
        if name in KEYWORDS or any(h in KEYWORDS for h in head):
            continue
        static = 'static' in head
        hw = [h for h in head if h not in QUALS and h not in CALLCONV and not h.startswith('DECLSPEC')
              and not h.startswith('__ASM') and h != 'NTSYSAPI' and not h.endswith('API')
              or h in CRET]
        hw = [CRET.get(h, h) for h in hw]
        ptr = hw.count('*')
        hw = [h for h in hw if h != '*']
        if not hw:
            continue
        params, variadic, depth, cur = [], False, 0, ''
        for ch in m.group(3) + ',':
            if ch == ',' and depth == 0:
                cur = cur.strip()
                if cur == '...':
                    variadic = True
                elif cur and cur != 'void':
                    params.append(c_param(cur))
                cur = ''
                continue
            depth += ch == '('
            depth -= ch == ')'
            cur += ch
        old = res.get(name)
        if old is None or (old[4] and not static):
            res[name] = (hw, ptr, params, variadic, static)
    return res


def lisp_var(name, used):
    v = re.sub(r'([a-z0-9])([A-Z])', r'\1-\2', name).replace('_', '-').strip('-').lower() or 'arg'
    v = re.sub(r'-+', '-', v)
    if v in ('t', 'nil', 'pi') or v in used:
        v = v + '-arg'
    k = 2
    base = v
    while v in used:
        v = '%s-%d' % (base, k)
        k += 1
    used.add(v)
    return v


def win_sym(words, ptr):
    """the type's name kept for later analysis: win-<the C type, lower case>, a * a pointer"""
    return 'win-' + '-'.join(w.lower() for w in words) + '*' * ptr if words else None


# --- the Lisp file: its top-level forms, read far enough to tell a stub from a form written by hand

def forms(text):
    """-> [(start, end)] of the top-level forms of TEXT"""
    res, i, n, depth, start = [], 0, len(text), 0, None
    while i < n:
        c = text[i]
        if c == ';':
            while i < n and text[i] != '\n':
                i += 1
            continue
        if c == '#' and text.startswith('#|', i):
            j = text.find('|#', i + 2)
            i = n if j < 0 else j + 2
            continue
        if c == '#' and text.startswith('#\\', i):
            i += 3
            while i < n and not text[i].isspace() and text[i] not in '()':
                i += 1
            continue
        if c == '"':
            i += 1
            while i < n and text[i] != '"':
                i += 2 if text[i] == '\\' else 1
            i += 1
            continue
        if c == '(':
            if depth == 0:
                start = i
            depth += 1
        elif c == ')':
            depth -= 1
            if depth == 0:
                res.append((start, i + 1))
        i += 1
    return res


def elements(form):
    """the top-level elements of FORM's list, as text"""
    res, i, n = [], 1, len(form) - 1
    while i < n:
        c = form[i]
        if c.isspace():
            i += 1
            continue
        j = i
        if c == '"':
            j += 1
            while j < n and form[j] != '"':
                j += 2 if form[j] == '\\' else 1
            j += 1
        elif c == '(':
            d = 0
            while j < n:
                if form[j] == '"':
                    j += 1
                    while j < n and form[j] != '"':
                        j += 2 if form[j] == '\\' else 1
                elif form[j] == '(':
                    d += 1
                elif form[j] == ')':
                    d -= 1
                    if d == 0:
                        j += 1
                        break
                j += 1
        else:
            while j < n and not form[j].isspace() and form[j] not in '()':
                j += 1
        res.append(form[i:j])
        i = j
    return res


DEF = re.compile(r'\(defwin32-([a-z0-9]+)\s+"((?:[^"\\]|\\.)*)"')


def is_stub(form):
    """a one-line defwin32 form with no body: its elements after the name are keys and their values"""
    if '\n' in form or not DEF.match(form):
        return False
    el = elements(form)
    if el[0] == 'defwin32-dll':
        return False
    rest = el[2:]
    return len(rest) % 2 == 0 and all(rest[k].startswith(':') for k in range(0, len(rest), 2))


def unstring(s):
    return re.sub(r'\\(.)', r'\1', s)


def defined_names(text):
    return {(m.group(1) == 'apiset', unstring(m.group(2))) for m in DEF.finditer(text)
            if m.group(1) != 'dll'}


def render(module, spec_rel, commit, kept, entries):
    head = [
        ';;;; %s - %s, a virtual DLL: its exports, the stubs made from Wine\'s spec (tools/winspec).'
        % (lisp_name(module), module),
        ';;;; SPDX-License-Identifier: GPL-3.0-or-later',
        ';;;;',
        ';;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line',
        ';;;; STUBS are made again from Wine %s %s ([WINESRC]: names, ordinals, argument' % (commit, spec_rel),
        ';;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved',
        ';;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).',
        '',
        '(in-package :os.win32)',
        '',
        '(defwin32-dll %s :path %s)' % (lstr(module), lstr(canonical_path(module))),
    ]
    body = kept.strip('\n')
    have = defined_names(body)
    stubs = ['(defwin32-%s %s%s)' % (h, lstr(n), (' ' + p) if p else '') for h, n, p in entries
             if (h == 'apiset', n) not in have]
    out = '\n'.join(head) + '\n'
    if body:
        out += '\n' + body + '\n'
    out += '\n' + STUBS + ' (tools/winspec): %d. A stub says its name at its first call and returns 0.\n' % len(stubs)
    out += ''.join(s + '\n' for s in stubs)
    return out


def split_file(text):
    """-> the kept part of an existing file: after its defwin32-dll form, the stub section's non-stubs added"""
    k = text.find('\n' + STUBS)
    upper, lower = (text, '') if k < 0 else (text[:k + 1], text[k + 1:])
    m = re.search(r'^\(defwin32-dll [^\n]*\)\n', upper, re.M)
    kept = upper[m.end():] if m else ''
    moved = [lower[a:b] for a, b in forms(lower) if not is_stub(lower[a:b])]
    if moved:
        kept = kept.rstrip('\n') + '\n\n' + '\n\n'.join(moved) + '\n'
    return kept


class Protos:
    """the C prototypes of a Wine tree: each DLL directory's .c files (definitions), then its include/ headers
    (declarations), the typedefs hoisted from the headers"""

    def __init__(self, wine):
        self.wine = wine
        self.dirs = {}
        self.types = CTypes()
        self.used = {}
        hdr = {}
        inc = os.path.join(wine, 'include')
        for root, _, files in os.walk(inc):
            for f in sorted(files):
                if f.endswith('.h'):
                    t = c_clean(open(os.path.join(root, f), encoding='utf-8', errors='replace').read())
                    self.types.scan(t)
                    for k, v in c_protos(t, False).items():
                        hdr.setdefault(k, v)
        self.headers = hdr

    def of_dir(self, d):
        if d not in self.dirs:
            res = {}
            top = os.path.join(self.wine, 'dlls', d)
            if os.path.isdir(top):
                for root, _, files in sorted(os.walk(top)):
                    for f in sorted(files):
                        if f.endswith('.c') or f.endswith('.h'):
                            t = c_clean(open(os.path.join(root, f), encoding='utf-8', errors='replace').read())
                            if f.endswith('.h'):
                                self.types.scan(t)
                            for k, v in c_protos(t, f.endswith('.c')).items():
                                if k not in res or (res[k][4] and not v[4]):
                                    res[k] = v
            self.dirs[d] = res
        return self.dirs[d]

    def find(self, d, info, name):
        cands = [(d, info['impl']), (d, name)]
        if info['forward']:
            fdll, _, fsym = info['forward'].partition('.')
            fd = fdll.lower()
            fd = fd[:-4] if fd.endswith('.dll') else fd
            cands.append((fd, fsym))
        for dd, nm in cands:
            v = self.of_dir(dd).get(nm)
            if v and not v[4]:
                return v
        for nm in (name, info['impl']):
            if nm in self.headers:
                return self.headers[nm]
        return None

    def note(self, words, ptr, hook, kind):
        sym = win_sym(words, ptr)
        if sym and sym not in self.used:
            self.used[sym] = (hook, kind, words, ptr)
        return sym

    def proto(self, d, name, info):
        """-> (the plist text of the prototype, from C?)"""
        kinds = info['args']
        spec = [(KIND[a][0] + str(n + 1), KIND[a][1]) for n, a in enumerate(kinds)]
        c = self.find(d, info, name)
        if c is not None and len(c[2]) == len(kinds):
            rw, rp, params, variadic, _ = c
            ret, rkind = self.types.resolve(rw, rp)
            used, args, wargs, ok = set(), [], [], ret is not None
            for (pname, pw, pp, fp), (sname, stype), k in zip(params, spec, kinds):
                if fp:
                    t, kind, sym = ':addr', 'function-pointer', 'win-function-pointer'
                else:
                    t, kind = self.types.resolve(pw, pp)
                    if t is None and kind == 'struct':
                        t = ':addr' if k in ('ptr', 'int128') else (':u64' if k in ('int64', 'long') else None)
                    sym = self.note(pw, pp, t, kind)
                if t is None:
                    ok = False
                    break
                args.append('(%s %s)' % (lisp_var(pname, used) if pname else sname, t))
                wargs.append(sym or 'nil')
            if ok:
                rsym = self.note(rw, rp, ret, rkind)
                text = ':ret %s :args (%s)' % (ret, ' '.join(args))
                if info['variadic'] or variadic:
                    text += ' :variadic 1'
                text += ' :win-ret %s :win-args (%s)' % (rsym or 'nil', ' '.join(wargs))
                return text, True
        text = ':ret :u64 :args (%s)' % ' '.join('(%s %s)' % x for x in spec)
        if info['variadic']:
            text += ' :variadic 1'
        return text, False

    def types_lisp(self, commit):
        lines = [
            ';;;; types.lisp - the Windows types the DLLs\' prototypes name, hoisted from Wine\'s headers (tools/winspec).',
            ';;;; SPDX-License-Identifier: GPL-3.0-or-later',
            ';;;;',
            ';;;; Made again by tools/winspec (XSPE_REGEN, cmake/win32.cmake) from Wine %s include/ and' % commit,
            ';;;; dlls/ ([WINESRC]: typedefs, facts only): do not edit. Each type a prototype names (its :win-ret',
            ';;;; and :win-args), kept for later analysis: (defwin32-type SYMBOL :hook TYPE :kind KIND :c "WORDS"',
            ';;;; [:pointers N]); KIND scalar, enum, struct, union, handle, pointer, function-pointer.',
            '',
            '(in-package :os.win32)',
            '']
        for sym in sorted(self.used):
            hook, kind, words, ptr = self.used[sym]
            lines.append('(defwin32-type %s :hook %s :kind :%s :c %s%s)' % (
                sym, hook or 'nil', kind or 'unknown', lstr(' '.join(words)), (' :pointers %d' % ptr) if ptr else ''))
        return '\n'.join(lines) + '\n'


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--wine', required=True, help='a Wine tree (its dlls/)')
    ap.add_argument('--out', required=True, help='src/os/win32/dll')
    ap.add_argument('--check', action='store_true', help='change nothing; exit 1 if a run would change a file')
    a = ap.parse_args()
    head_file = os.path.join(a.wine, '.git', 'HEAD')
    commit = 'tree'
    try:
        import subprocess
        commit = subprocess.run(['git', '-C', a.wine, 'rev-parse', '--short=9', 'HEAD'], capture_output=True,
                                text=True, check=True).stdout.strip()
    except Exception:
        pass
    dlls = os.path.join(a.wine, 'dlls')
    protos = Protos(a.wine)
    ctotal = [0, 0]
    names, changed, total, notes_all = [], [], 0, []
    for d in sorted(os.listdir(dlls)):
        spec = os.path.join(dlls, d, d + '.spec')
        if not os.path.isfile(spec) or ('.' in d and d.rsplit('.', 1)[1] in SKIP_SUFFIX):
            continue
        module = module_name(d)
        fn = lisp_name(module)
        if fn.lower() in (x.lower() for x in names):
            sys.exit('winspec: two DLLs make %s' % fn)
        names.append(fn)
        entries, notes = parse_spec(spec)
        filled = []
        for h, n, pl, info in entries:
            if info is not None:
                proto, from_c = protos.proto(d, n, info)
                ctotal[0] += from_c
                ctotal[1] += 1
                pl = pl.replace(PROTO, proto)
            filled.append((h, n, pl))
        entries = filled
        notes_all += ['%s: %s' % (d, x) for x in notes]
        total += len(entries)
        path = os.path.join(a.out, fn)
        old = open(path, encoding='utf-8').read() if os.path.exists(path) else ''
        new = render(module, 'dlls/%s/%s.spec' % (d, d), commit, split_file(old) if old else '', entries)
        if new != old:
            changed.append(fn)
            if not a.check:
                with open(path, 'w', encoding='utf-8') as f:
                    f.write(new)
    listing = ('# SPDX-License-Identifier: GPL-3.0-or-later\n'
               '# The virtual DLLs, one file each (tools/winspec: made again with the files; do not edit).\n'
               'list(APPEND XSPE_LISP\n' + ''.join('    ${CMAKE_CURRENT_LIST_DIR}/%s\n' % n for n in names) + ')\n')
    lpath = os.path.join(a.out, 'files.cmake')
    old = open(lpath, encoding='utf-8').read() if os.path.exists(lpath) else ''
    if listing != old:
        changed.append('files.cmake')
        if not a.check:
            with open(lpath, 'w', encoding='utf-8') as f:
                f.write(listing)
    tpath = os.path.join(a.out, '..', 'types.lisp')
    tl = protos.types_lisp(commit)
    old = open(tpath, encoding='utf-8').read() if os.path.exists(tpath) else ''
    if tl != old:
        changed.append('types.lisp')
        if not a.check:
            with open(tpath, 'w', encoding='utf-8') as f:
                f.write(tl)
    print('winspec: %d of %d functions prototyped from C, %d types' % (ctotal[0], ctotal[1], len(protos.used)))
    for x in notes_all:
        print('winspec: ' + x, file=sys.stderr)
    print('winspec: %d DLLs, %d exports; %d files %s' % (len(names), total, len(changed),
                                                        'would change' if a.check else 'written'))
    if a.check and changed:
        print('\n'.join(changed[:40]))
        sys.exit(1)


if __name__ == '__main__':
    main()
