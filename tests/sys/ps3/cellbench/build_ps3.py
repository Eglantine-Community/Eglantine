#!/usr/bin/env python3
"""Build the real PS3 Cell Broadband Engine silicon benchmark EBOOT.BIN.

Declaratively lowers Cell PPU/SPU payloads from src/sys/ps3/cellplan.lisp via host ctil,
lowers the zero-allocation runtime Cell dispatcher to C99 via ctil --emit, and cross-compiles
the persistent 6-SPU runner + PPU benchmark harness using ps3dev (spu-gcc + ppu-gcc + PSL1GHT).
"""
import argparse
import os
import re
import subprocess
import sys
from pathlib import Path


def run(cmd, env=None, cwd=None):
    print("+", " ".join(str(c) for c in cmd), flush=True)
    r = subprocess.run([str(c) for c in cmd], env=env, cwd=cwd)
    if r.returncode != 0:
        raise SystemExit(r.returncode)


def read_ctil_inputs_from_ctest(build_dir: Path, test_name: str):
    """Extract the exact ordered Lisp file list from a generated CTest command line."""
    ctest_file = build_dir / "tests" / "CTestTestfile.cmake"
    # Walk CTestTestfile.cmake files under build_dir/tests
    for tf in [ctest_file] + sorted((build_dir / "tests").rglob("CTestTestfile.cmake")):
        txt = tf.read_text()
        m = re.search(rf'add_test\((?:\[=\[)?{re.escape(test_name)}(?:\]=\])?\s+.*?"-DINPUT=([^"]+)"', txt)
        if m:
            raw = m.group(1)
            return [p for p in raw.split(";") if p.endswith(".lisp")]
    raise RuntimeError(f"Could not locate {test_name} inputs under {build_dir / 'tests'}")


def main():
    ap = argparse.ArgumentParser(description="Build PS3 Cell silicon benchmark EBOOT.BIN")
    ap.add_argument("--src", required=True, help="xspe source root")
    ap.add_argument("--xspe-build", required=True, help="host xspe build directory (containing tools/ctil/ctil)")
    ap.add_argument("--ps3dev", required=True, help="path to ps3dev root (with bin/, ppu/, spu/)")
    ap.add_argument("--out", required=True, help="output build directory for generated files & EBOOT.BIN")
    ap.add_argument("--content-id", default="UP0001-XSPECELL1_00-0000000000000000",
                    help="NPDRM content ID for make_self_npdrm")
    ap.add_argument("--report-path", default="/dev_hdd0/game/XSPECELL1/USRDIR/cell_silicon_report.json",
                    help="Guest filesystem path for the JSON benchmark report")
    args = ap.parse_args()

    src = Path(args.src).resolve()
    xspe_build = Path(args.xspe_build).resolve()
    ps3dev = Path(args.ps3dev).resolve()
    out = Path(args.out).resolve()
    out.mkdir(parents=True, exist_ok=True)

    ctil = xspe_build / "tools" / "ctil" / "ctil"
    cb_dir = src / "tests" / "sys" / "ps3" / "cellbench"

    # Gather exact Lisp dependency order from ps3_cell_dispatch (dropping cell_dispatch.lisp itself)
    deps = read_ctil_inputs_from_ctest(xspe_build, "ps3_cell_dispatch")
    deps = [p for p in deps if not p.endswith("tests/sys/ps3/cell_dispatch.lisp")]

    # 1. Run export_payloads.lisp via ctil --eval -> cell_payloads_gen.h + ppu_kernels_gen.S
    h_gen = out / "cell_payloads_gen.h"
    s_gen = out / "ppu_kernels_gen.S"
    driver_lisp = out / "export_driver.lisp"
    driver_lisp.write_text(
        f'(defparameter sys.ps3.cellplan::*cellbench-h-path* "{h_gen}")\n'
        f'(defparameter sys.ps3.cellplan::*cellbench-s-path* "{s_gen}")\n'
    )
    rsp_export = out / "export.rsp"
    rsp_export.write_text("\n".join(deps + [str(driver_lisp), str(cb_dir / "export_payloads.lisp")]) + "\n")
    run([ctil, "--eval", f"@{rsp_export}"])

    # 2. Lower rt_dispatch_entry.lisp to pure C99 via ctil --emit -> cell_rt_gen.c
    c_rt = out / "cell_rt_gen.c"
    rsp_rt = out / "rt.rsp"
    rsp_rt.write_text("\n".join(deps + [str(cb_dir / "rt_dispatch_entry.lisp")]) + "\n")
    run([ctil, "--emit", c_rt, f"@{rsp_rt}"])

    # Set PS3DEV / PSL1GHT environment for ps3dev tools
    ps3_env = os.environ.copy()
    ps3_env["PS3DEV"] = str(ps3dev)
    ps3_env["PSL1GHT"] = str(ps3dev)
    ps3_env["PATH"] = f"{ps3dev / 'bin'}:{ps3dev / 'ppu' / 'bin'}:{ps3dev / 'spu' / 'bin'}:{ps3_env.get('PATH', '')}"

    spu_gcc = ps3dev / "spu" / "bin" / "spu-gcc"
    spu_size = ps3dev / "spu" / "bin" / "spu-size"
    ppu_gcc = ps3dev / "ppu" / "bin" / "ppu-gcc"
    ppu_as = ps3dev / "ppu" / "bin" / "ppu-as"
    ppu_strip = ps3dev / "ppu" / "bin" / "ppu-strip"
    bin2s = ps3dev / "bin" / "bin2s"
    sprxlinker = ps3dev / "bin" / "sprxlinker"
    make_self_npdrm = ps3dev / "bin" / "make_self_npdrm"

    # 3. Compile persistent SPU runner ELF and verify it stays strictly below 0x2000 in Local Store
    spu_elf = out / "spu_runner.elf"
    run([
        spu_gcc, "-std=gnu11", "-O2", "-Wall", "-Wextra", "-Werror",
        "-ffunction-sections", "-fdata-sections",
        "-isystem", ps3dev / "spu" / "include",
        cb_dir / "spu_runner.c", cb_dir / "spu_trampoline.S",
        "-Wl,--gc-sections", f"-L{ps3dev / 'spu' / 'lib'}", "-lsputhread",
        "-o", spu_elf,
    ], env=ps3_env)

    sz_out = subprocess.check_output([str(spu_size), str(spu_elf)], env=ps3_env, text=True)
    print(sz_out, end="")
    sz_lines = [ln.strip() for ln in sz_out.splitlines() if ln.strip()]
    if len(sz_lines) >= 2:
        total_ls = int(sz_lines[1].split()[3])
        if total_ls >= 0x1F00:
            raise RuntimeError(f"spu_runner.elf footprint {total_ls} B collides with 0x2000 kernel slot!")

    spu_s = out / "spu_runner_elf.S"
    with open(spu_s, "w") as f:
        r = subprocess.run([str(bin2s), "-a", "64", str(spu_elf)], env=ps3_env, stdout=f)
        if r.returncode != 0:
            raise SystemExit(r.returncode)
    spu_o = out / "spu_runner_elf.o"
    run([ppu_as, spu_s, "-o", spu_o], env=ps3_env)

    # 4. Compile PPU generated kernels, C99-lowered runtime dispatcher, and main harness
    ppu_arch = ["-mhard-float", "-maltivec", "-ffunction-sections", "-fdata-sections"]
    ppu_kernels_o = out / "ppu_kernels_gen.o"
    run([ppu_gcc, "-c", s_gen, "-o", ppu_kernels_o], env=ps3_env)

    # Provide freestanding stub unix.h in build dir (pure static-subset dispatcher needs no POSIX host)
    (out / "unix.h").write_text("/* PS3 freestanding stub for pure static-subset ctil C99 */\n")
    # Wrap cell_rt_gen.c with ps3_ctilrt_shim.h so it needs no host POSIX unix.h
    rt_wrap_c = out / "cell_rt_wrap.c"
    rt_wrap_c.write_text(
        '#include "ps3_ctilrt_shim.h"\n'
        '#include "cell_rt_gen.c"\n'
    )
    rt_o = out / "cell_rt_wrap.o"
    run([
        ppu_gcc, "-std=c99", "-ffp-contract=off", "-O2",
        "-Wall", "-Wextra", "-Wno-unused-variable", "-Wno-unused-label",
        "-Wno-unused-parameter", "-Wno-unused-function", "-Wno-unused-but-set-variable",
        *ppu_arch,
        f"-I{cb_dir}", f"-I{out}", f"-I{src / 'tools' / 'ctil' / 'resolute' / 'common'}",
        "-isystem", ps3dev / "ppu" / "include",
        "-c", rt_wrap_c, "-o", rt_o,
    ], env=ps3_env)

    main_o = out / "ps3_main.o"
    run([
        ppu_gcc, "-std=gnu11", "-O2", "-Wall", "-Wextra",
        *ppu_arch,
        f'-DCB_REPORT_PATH="{args.report_path}"',
        f"-I{cb_dir}", f"-I{out}",
        "-isystem", ps3dev / "ppu" / "include",
        "-c", cb_dir / "ps3_main.c", "-o", main_o,
    ], env=ps3_env)

    # 5. Link PPU ELF, strip, sprxlinker, sign NPDRM EBOOT.BIN
    raw_elf = out / "cellbench.elf"
    eboot_elf = out / "eboot.elf"
    eboot_bin = out / "EBOOT.BIN"
    run([
        ppu_gcc, *ppu_arch,
        f"-L{ps3dev / 'ppu' / 'lib'}",
        main_o, ppu_kernels_o, rt_o, spu_o,
        "-lrsx", "-lgcm_sys", "-lsysutil", "-lrt", "-llv2", "-lm",
        "-o", raw_elf,
    ], env=ps3_env)
    run([ppu_strip, raw_elf, "-o", eboot_elf], env=ps3_env)
    run([sprxlinker, eboot_elf], env=ps3_env)
    run([make_self_npdrm, eboot_elf, eboot_bin, args.content_id], env=ps3_env)
    print(f"SUCCESS: built {eboot_bin} ({eboot_bin.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
