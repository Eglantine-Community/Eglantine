#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""dos86.py: run an xspe DOS program (an i386 ELF for XSPE.COM) in 86Box, headless.

  dos86.py --out DIR --loader XSPE.COM --prog PROG.ELF [--data FILE]... [--machine 486|p5|p2]
           [--mem KIB] [--voodoo] [--sound CARD] [--timeout S] [--env NAME=VALUE]... [--shots S] [--regs S]
           [--keys-after TEXT --keys CODE,...] [--gfx CARD] [--shot-after TEXT --shot PNG]
           [--cache DIR] [--freedos-zip ZIP] [--box 86BOX] [--roms DIR] [-- ARGS...]

The disks, after [OPTN64] dos/mkdisks.sh and dos/run86.py (commit 75bdb30), made under
--cache (default ~/.cache/xspe-dos), never in the tree:
  boot.img  FreeDOS 1.4 Lite (the zip --freedos-zip, default ~/mb/FD14-LiteUSB.zip) without its
            packages, free space zeroed, made once: FDAUTO.BAT runs C:\\RUN\\RUN.BAT, then powers
            off. DIR/boot.img is the run's copy: C:\\RUN holds XSPE.COM, PROG.ELF, RUN.BAT.
  data.img  FAT32 with a CHS partition (old BIOSes: no LBA, at most 1024 cylinders), each --data
            file once by its path's hash (D:\\F<hash>.<ext>), added under a lock; read only by
            guests. In ARGS, @1, @2 ... name the --data files as the guest sees them.
86Box (~/86Box/build/src/86Box with [OPTN64] dos/86box.patch, which this tree's 86Box has) runs
offscreen as its manager socket's server: ESC (F1 on p2) every 4 s in the first minute (a fresh
machine's BIOS stops at a CMOS prompt), no floppy drives on p2, a screenshot every --shots s, the CPU's registers into
DIR/con.txt every --regs s. With --keys-after, once DIR/con.txt has TEXT the BIOS's ESC presses stop and
each of --keys is pressed and released (86Box's manager command "key": a set-1 code, 100h for the E0h
prefix, held 120 ms), 0.5 s apart. The guest's port 0xE9 goes to
DIR/con.txt (XSPECON=1); the loader writes the program's exit code to port 0xEA (XSPEEXIT=1),
which ends 86Box with that status. The exit status: the program's, 124 for a timeout.
The x87 is 86Box's SoftFloat one (fpu_softfloat = 1): with its default x87, case 4 of
tests/lower/x87.lisp (a 64-bit FILD then a store to single) came out rounded twice (5F000000). Machines: 486 (Intel Classic/PCI i420TX, i486DX2-66, no TSC, a Cirrus GD5430 PCI; 16 MiB unless
--mem), p5 (Intel TC430HX, Pentium 200, the board's video; 64 MiB unless --mem), p2 (Intel SE440BX-2,
i440BX, a Pentium II (Deschutes) 400: MMX, SYSENTER, FXSAVE, no SSE (86Box has no Pentium III), a
Cirrus GD5446 PCI; 512 MiB unless --mem; the baseline of a PS3 build). --voodoo adds a
3dfx Voodoo2 (86Box's voodoo_2) on PCI. --gfx puts another video card (86Box's internal name) in the machine's
place: bochs_svga, the Bochs VBE (VGABIOS-lgpl's VBE 2.0, linear framebuffers, 32 bpp), for the VBE tests. With
--shot-after, once DIR/con.txt has TEXT, 86Box writes its display (its manager's "screenshot", into the VM's
screenshots folder), copied to the PNG file --shot, once.
"""
import argparse, hashlib, os, shutil, socket, subprocess, sys, tempfile, time

HERE = os.path.dirname(os.path.abspath(__file__))
# where the disks are kept, the FreeDOS zip, the 86Box binary and its ROMs (--cache, --freedos-zip, --box, --roms)
CACHE = os.path.expanduser('~/.cache/xspe-dos')
FREEDOS_ZIP = os.path.expanduser('~/mb/FD14-LiteUSB.zip')
BOX = os.path.expanduser('~/86Box/build/src/86Box')
ROMS = os.path.expanduser('~/86Box-roms')
DATA_SECTORS = 1000 * 16 * 63           # 1000 cylinders, 16 heads, 63 sectors (~492 MiB)
MENV = dict(os.environ, MTOOLS_SKIP_CHECK='1')


def mt(*cmd, **kw):
    subprocess.run(list(cmd), check=True, env=MENV, **kw)


def chs(lba):
    c, r = divmod(lba, 16 * 63)
    h, s = divmod(r, 63)
    return bytes([h, ((c >> 2) & 0xC0) | (s + 1), c & 0xFF])


# Guest names on DOS (tools/ctil/resolute/dos/dos.c, "Names"): a name that is not a valid 8.3 name
# in upper case has an alias in its DOS folder, recorded with its real name in the folder's
# XSPENAME.LST. --fs makes the aliases and lists for the folder it copies in, and gives the real
# names back to what it copies out.
LST = 'XSPENAME.LST'
C83 = set(b'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-!#$%&\'(){}@^`')
DEVICES = {'CON', 'PRN', 'AUX', 'NUL', 'COM1', 'COM2', 'COM3', 'COM4', 'LPT1', 'LPT2', 'LPT3', 'CLOCK$'}


def valid83(name):
    b = name.encode('utf-8', 'surrogateescape')
    base, dot, ext = b.partition(b'.')
    return (1 <= len(base) <= 8 and all(x in C83 for x in base) and (not dot or 1 <= len(ext) <= 3)
            and all(x in C83 for x in ext) and base.upper().decode() not in DEVICES)


def alias(name, salt):
    """dos.c's fs_alias"""
    b = name.encode('utf-8', 'surrogateescape')
    h = ((2166136261 ^ (salt & 0xFF)) * 16777619) & 0xFFFFFFFF
    for x in b:
        h = ((h ^ x) * 16777619) & 0xFFFFFFFF
    dot = b.rfind(b'.')
    head = b if dot < 0 else b[:dot]
    pre = bytes(x if x in C83 else ord('_') for x in head.replace(b'.', b''))[:3].upper()
    a = pre + b'~' + bytes(b'0123456789ABCDEFGHIJKLMNOPQRSTUV'[h >> (5 * i) & 31] for i in range(4))
    ext = b[dot + 1:] if dot > 0 else b''
    if 1 <= len(ext) <= 3 and all(x in C83 for x in ext):
        a += b'.' + ext.upper()
    return a.decode()


PATH_MAX = 66        # DOS's longest whole path, with its drive (dos.c, DOS_PATH_MAX)
FS_ABS = len('C:\\RUN\\FS')


def fs_stage(src, dst, top=None, dos='FS'):
    """the folder SRC copied to DST under DOS names, a list in each folder that needs one; a
    folder whose entries' DOS paths could pass PATH_MAX far, in TOP/~FAR (dos.c, "Far directories")"""
    top = top or dst
    os.makedirs(dst)
    used, lines = set(), []
    for n in sorted(os.listdir(src)):
        u = n.upper()
        if valid83(n) and u not in used and u != LST:
            d = u
        else:
            d = next(alias(n, s) for s in range(256) if alias(n, s) not in used)
        used.add(d)
        s = os.path.join(src, n)
        if os.path.isdir(s) and len(dos) + 1 + len(d) + 13 - 2 + FS_ABS > PATH_MAX:
            far = next(f for f in (hashlib.sha1(('%s\\%s %d' % (dos, n, i)).encode('utf-8', 'surrogateescape'))
                                   .hexdigest()[:8].upper() for i in range(256))
                       if not os.path.lexists(os.path.join(top, '~FAR', f)))
            lines.append('*%s %s\r\n' % (far, n))
            fs_stage(s, os.path.join(top, '~FAR', far), top, 'FS\\~FAR\\' + far)
            continue
        if d != n:
            lines.append('%s %s\r\n' % (d, n))
        if os.path.isdir(s):
            fs_stage(s, os.path.join(dst, d), top, dos + '\\' + d)
        else:
            shutil.copyfile(s, os.path.join(dst, d))
    if lines:
        with open(os.path.join(dst, LST), 'w', encoding='utf-8', errors='surrogateescape', newline='') as f:
            f.write(''.join(lines))


def fs_unstage(top):
    """the real names back below TOP, from the lists, which go; the far folders back in their
    parents (a far folder's own far folders first)"""
    def lines(d):
        with open(os.path.join(d, LST), encoding='utf-8', errors='surrogateescape', newline='') as f:
            return [(a, real) for a, sp, real in (x.partition(' ') for x in f.read().splitlines()) if sp and real]
    for d, _, files in os.walk(top, topdown=False):
        for a, real in lines(d) if LST in files else []:
            if not a.startswith('*') and os.path.lexists(os.path.join(d, a)):
                os.rename(os.path.join(d, a), os.path.join(d, real))
    far = []
    for d, _, files in os.walk(top):
        if LST in files:
            far += [(os.path.join(top, '~FAR', a[1:]), os.path.join(d, real)) for a, real in lines(d) if a.startswith('*')]
            os.unlink(os.path.join(d, LST))
    while far:
        f, to = next(m for m in far if not any(o[1].startswith(m[0] + os.sep) for o in far))
        far.remove((f, to))
        if os.path.isdir(f):
            os.rename(f, to)
        far = [(a, b.replace(f + os.sep, to + os.sep, 1) if b.startswith(f + os.sep) else b) for a, b in far]
    if os.path.isdir(os.path.join(top, '~FAR')) and not os.listdir(os.path.join(top, '~FAR')):
        os.rmdir(os.path.join(top, '~FAR'))


def boot_base():
    """the FreeDOS boot disk, made once"""
    b = os.path.join(CACHE, 'boot.img')
    if os.path.exists(b):
        return b
    t = tempfile.mkdtemp(dir=CACHE)
    mt('unzip', '-o', '-q', '-d', t, FREEDOS_ZIP, 'FD14LITE.img')
    img = os.path.join(t, 'FD14LITE.img') + '@@32256'
    mt('mdeltree', '-i', img, '::/PACKAGES')
    mt('mdel', '-i', img, '::/SETUP.BAT')
    auto = os.path.join(t, 'fdauto.bat')
    with open(auto, 'wb') as f:
        f.write(b'@echo off\r\nSET DOSDIR=\\FREEDOS\r\nSET PATH=%DOSDIR%\\BIN\r\nC:\r\nCD \\RUN\r\n'
                b'CALL RUN.BAT\r\nC:\r\nFDAPM POWEROFF\r\n')
    mt('mcopy', '-o', '-i', img, auto, '::/FDAUTO.BAT')
    out = subprocess.run(['mdir', '-i', img, '::/'], env=MENV, capture_output=True, text=True).stdout
    free = int([l for l in out.splitlines() if 'bytes free' in l][0].split('bytes free')[0].replace(' ', ''))
    zero = os.path.join(t, 'zero')
    with open(zero, 'wb') as f:
        f.truncate((free // 65536 - 1) * 65536)
    mt('mcopy', '-i', img, zero, '::/ZERO.BIN')
    mt('mdel', '-i', img, '::/ZERO.BIN')
    os.replace(os.path.join(t, 'FD14LITE.img'), b)
    shutil.rmtree(t)
    return b


def data_disk(files):
    """the data disk, with FILES on it once each; their guest names"""
    d = os.path.join(CACHE, 'data.img')
    names = []
    for f in files:
        ext = os.path.splitext(f)[1][1:4].upper() or 'BIN'
        names.append('F%s.%s' % (hashlib.md5(os.path.realpath(f).encode()).hexdigest()[:7].upper(), ext))
    script = ['set -e']
    script.append('if [ ! -f "%s" ]; then truncate -s %d "%s.new"; python3 "%s" --mbr "%s.new";'
                  ' mformat -i "%s.new@@1048576" -F -T %d -H 2048 -h 16 -s 63 -v DATA ::; mv "%s.new" "%s"; fi'
                  % (d, DATA_SECTORS * 512, d, os.path.abspath(__file__), d, d, DATA_SECTORS - 2048, d, d))
    for f, n in zip(files, names):
        script.append('mdir -b -i "%s@@1048576" ::/%s >/dev/null 2>&1 || mcopy -i "%s@@1048576" "%s" ::/%s'
                      % (d, n, d, os.path.realpath(f), n))
    mt('lockf', '-k', os.path.join(CACHE, 'data.lock'), 'sh', '-c', '\n'.join(script))
    return d, ['D:\\' + n for n in names]


def write_mbr(path):
    e = b'\0' + chs(2048) + bytes([0x0B]) + chs(DATA_SECTORS - 1) + \
        (2048).to_bytes(4, 'little') + (DATA_SECTORS - 2048).to_bytes(4, 'little')
    with open(path, 'r+b') as f:
        f.seek(446)
        f.write(e)
        f.seek(510)
        f.write(b'\x55\xaa')


def main():
    if len(sys.argv) == 3 and sys.argv[1] == '--mbr':
        write_mbr(sys.argv[2])
        return 0
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', required=True)
    ap.add_argument('--loader', required=True)
    ap.add_argument('--prog', required=True)
    ap.add_argument('--data', action='append', default=[])
    ap.add_argument('--machine', default='486')
    ap.add_argument('--mem', type=int)
    ap.add_argument('--voodoo', action='store_true')
    ap.add_argument('--sound', help="86Box's sound card (its internal name: sb16, sbprov2, sb2.0, gus), muted")
    ap.add_argument('--timeout', type=float, default=1800)
    ap.add_argument('--shots', type=float, default=0)
    ap.add_argument('--regs', type=float, default=0)
    ap.add_argument('--env', action='append', default=[])
    ap.add_argument('--keys-after', help='TEXT in the console after which --keys are typed')
    ap.add_argument('--keys', default='', help='86Box key codes, hex, apart by commas')
    ap.add_argument('--gfx', help="86Box's video card in place of the machine's (its internal name: bochs_svga)")
    ap.add_argument('--shot-after', help='TEXT in the console after which the display is written to --shot')
    ap.add_argument('--shot', help='the PNG file --shot-after writes')
    ap.add_argument('--fs', help='a folder copied to C:\\RUN\\FS before the run, and back to OUT/fs after it '
                    '(a guest file system the program writes, such as the PS3\'s --fs-root FS); names that '
                    'are not upper-case 8.3 names go through aliases and XSPENAME.LST lists, both ways')
    ap.add_argument('--cache', default=CACHE, help='where the disks are kept (not tmpfs: they are large)')
    ap.add_argument('--freedos-zip', default=FREEDOS_ZIP, help='FreeDOS 1.4 Lite USB (FD14-LiteUSB.zip)')
    ap.add_argument('--box', default=BOX, help="an 86Box binary with tools/dosload's debug ports")
    ap.add_argument('--roms', default=ROMS, help="86Box's ROM folder")
    ap.add_argument('args', nargs='*')
    a = ap.parse_args()
    global CACHE, FREEDOS_ZIP, BOX, ROMS
    CACHE, FREEDOS_ZIP, BOX, ROMS = a.cache, a.freedos_zip, a.box, a.roms
    os.makedirs(CACHE, exist_ok=True)
    out = os.path.abspath(a.out)
    vm = os.path.join(out, 'vm')
    shutil.rmtree(vm, ignore_errors=True)
    os.makedirs(vm)
    base = boot_base()
    data, dnames = data_disk(a.data)
    args = []
    for x in a.args:
        for i, n in enumerate(dnames):
            x = x.replace('@%d' % (i + 1), n)
        args.append(x)
    boot = os.path.join(out, 'boot.img')
    shutil.copyfile(base, boot)
    img = boot + '@@32256'
    mt('mmd', '-i', img, '::/RUN')
    mt('mcopy', '-i', img, a.loader, '::/RUN/XSPE.COM')
    mt('mcopy', '-i', img, a.prog, '::/RUN/PROG.ELF')
    if a.fs:
        mt('mmd', '-i', img, '::/RUN/FS')
        stage = os.path.join(out, 'fs-in')
        shutil.rmtree(stage, ignore_errors=True)
        fs_stage(a.fs, stage)
        for e in sorted(os.listdir(stage)):
            mt('mcopy', '-s', '-i', img, os.path.join(stage, e), '::/RUN/FS/')
        shutil.rmtree(stage)
    bat = os.path.join(out, 'run.bat')
    with open(bat, 'wb') as f:
        for e in ['XSPECON=1', 'XSPEEXIT=1'] + a.env:
            f.write(b'SET %s\r\n' % e.encode())
        line = 'XSPE PROG.ELF %s' % ' '.join(args)
        if len(line) > 126:
            sys.exit('dos86.py: the command line passes 126 bytes: ' + line)
        f.write(line.encode() + b'\r\n')
    mt('mcopy', '-i', img, bat, '::/RUN/RUN.BAT')
    if a.machine == '486':
        machine, family, speed, multi, mem, gfx = 'alfredo', 'i486dx2', 66666666, 2, 16384, 'cl_gd5430_pci'
    elif a.machine == 'p5':
        machine, family, speed, multi, mem, gfx = 'tc430hx', 'pentium_p54c', 200000000, 3, 65536, 'internal'
    elif a.machine == 'p2':
        machine, family, speed, multi, mem, gfx = 'se440bx2', 'pentium2_deschutes', 400000000, 4, 524288, 'cl_gd5446_pci'
    else:
        sys.exit('dos86.py: --machine 486, p5 or p2')
    mem = a.mem or mem
    if a.gfx:
        gfx = a.gfx
    with open(os.path.join(vm, '86box.cfg'), 'w') as f:
        f.write('[General]\nconfirm_exit = 0\nconfirm_reset = 0\nconfirm_save = 0\nvid_renderer = qt_software\nsound_muted = 1\n\n'
                '[Machine]\nmachine = %s\ncpu_family = %s\ncpu_speed = %d\ncpu_multi = %d\ncpu_use_dynarec = 1\n'
                'fpu_type = internal\nfpu_softfloat = 1\nmem_size = %d\ntime_sync = disabled\n\n'
                '[Video]\ngfxcard = %s\n%s\n'
                '[Storage controllers]\nhdc = internal\n\n'
                '[Hard disks]\nhdd_01_parameters = 63, 16, 65, 0, ide\nhdd_01_fn = %s\nhdd_01_ide_channel = 0:0\n'
                'hdd_02_parameters = 63, 16, 1000, 0, ide\nhdd_02_fn = %s\nhdd_02_ide_channel = 0:1\n\n'
                '%s%s%s'
                % (machine, family, speed, multi, mem, gfx, 'voodoo = 1\n' if a.voodoo else '', boot, data,
                   '[Floppy and CD-ROM drives]\nfdd_01_type = none\nfdd_02_type = none\n\n' if a.machine == 'p2' else '',
                   '[3Dfx Voodoo Graphics]\ntype = voodoo_2\n' if a.voodoo else '',
                   '\n[Sound]\nsndcard = %s\n' % a.sound if a.sound else ''))
    con = os.path.join(out, 'con.txt')
    if os.path.exists(con):
        os.unlink(con)
    sock = os.path.join(vm, 'mgr.sock')
    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(sock)
    srv.listen(1)
    env = dict(os.environ, QT_QPA_PLATFORM='offscreen', O64_DEBUGCON=con, O64_EXITPORT='1',
               **{'86BOX_MANAGER_SOCKET': sock})
    log = open(os.path.join(vm, 'run86.log'), 'w')
    p = subprocess.Popen([BOX, '-P', vm, '-R', ROMS, '-N', '-L', os.path.join(vm, '86box.log')],
                         env=env, stdout=log, stderr=subprocess.STDOUT)
    srv.settimeout(120)                 # (86Box can be slow to start)
    try:
        c, _ = srv.accept()
    except socket.timeout:
        c = None
    keys = [t for t in range(4, 61, 4)]
    typed = [int(k, 16) for k in a.keys.split(',') if k] if a.keys_after else []
    next_typed = None
    shot_due = bool(a.shot_after and a.shot)
    t0 = time.time()
    nshot = a.shots
    nregs = a.regs
    rc = 124
    try:
        while time.time() - t0 < a.timeout:
            if p.poll() is not None:
                rc = p.returncode
                break
            now = time.time() - t0
            try:
                if c and typed and next_typed is None and os.path.exists(con):
                    with open(con, 'rb') as f:
                        if a.keys_after.encode() in f.read():
                            keys = []
                            next_typed = now + 0.5
                if c and typed and next_typed is not None and now >= next_typed:
                    c.sendall(b'key %x\n' % typed.pop(0))
                    next_typed = now + 0.5
                if c and keys and now >= keys[0]:
                    keys.pop(0)
                    # the Award BIOS of the p2 board stops at its CMOS error for F1, the others for ESC
                    c.sendall(b'key 3b\n' if a.machine == 'p2' else b'key 01\n')
                if c and shot_due and os.path.exists(con):
                    with open(con, 'rb') as f:
                        if a.shot_after.encode() in f.read():
                            shot_due = False
                            time.sleep(1)       # (a frame of 86Box's drawn after the stores)
                            # the manager's "screenshot" takes no path: its PNG goes into VM/screenshots, then to --shot
                            shots_dir = os.path.join(vm, 'screenshots')
                            before = set(os.listdir(shots_dir)) if os.path.isdir(shots_dir) else set()
                            c.sendall(b'screenshot\n')
                            for _ in range(40):
                                time.sleep(0.25)
                                new = sorted(set(os.listdir(shots_dir)) - before) if os.path.isdir(shots_dir) else []
                                if new:
                                    time.sleep(0.5)     # (the file written whole)
                                    shutil.copyfile(os.path.join(shots_dir, new[0]), a.shot)
                                    break
                if c and a.shots and now >= nshot:
                    c.sendall(b'screenshot\n')
                    nshot += a.shots
                if c and a.regs and now >= nregs:
                    c.sendall(b'regs\n')
                    nregs += a.regs
            except OSError:             # (86Box ended meanwhile)
                c = None
            time.sleep(0.25)
    finally:
        if p.poll() is None:
            if c:
                try:
                    c.sendall(b'screenshot\n')
                    time.sleep(2)
                except OSError:
                    pass
            p.send_signal(1)            # (86Box ignores SIGTERM)
            try:
                p.wait(10)
            except subprocess.TimeoutExpired:
                p.kill()
                p.wait()
        srv.close()
        os.unlink(sock)
    if a.fs:
        back = os.path.join(out, 'fs')
        shutil.rmtree(back, ignore_errors=True)
        os.makedirs(back)
        # an empty folder, or a file mcopy cannot copy, is said, not fatal: the rest comes back
        r = subprocess.run(['mcopy', '-s', '-n', '-i', img, '::/RUN/FS/*', back + '/'], env=MENV)
        if r.returncode != 0:
            print('dos86: warning: mcopy of C:\\RUN\\FS back to %s ended with %d' % (back, r.returncode))
        fs_unstage(back)
    print('dos86: status %d after %.0f s' % (rc, time.time() - t0))
    return rc


if __name__ == '__main__':
    sys.exit(main())
