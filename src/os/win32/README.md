<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/os/win32: Windows OS/HLE layer and virtual DLLs

The Windows OS/HLE layer (`:os.win32`), following the [src/os/README.md](../README.md) contract:
the virtual shared libraries a Windows x64 program imports (`kernel32.dll`, `ntdll.dll`,
`user32.dll`, `msvcrt.dll`, ...), Windows type table, API-set map, and NT process/DLL manager
(`nt/`).

## Files

| File | What it holds |
| --- | --- |
| `package.lisp` | the `OS.WIN32` package |
| `win32.lisp` | the forms: `defwin32-dll`, a function by its convention (`defwin32-stdcall`, `-cdecl`, `-thiscall`, `-fastcall`, `-stub`), data (`-extern`, `-variable`, `-equate`), `defwin32-apiset`; the tables they fill |
| `dll/<name>.lisp` | one file a DLL, and only one: its `defwin32-dll`, the forms written by hand, then its stubs |
| `types.lisp` | the Windows types the prototypes name, what each one is (tools/winspec; `defwin32-type`) |
| `dll/files.cmake` | the DLLs' files in order (tools/winspec) |
| `nt/layout.lisp` | the Windows process memory map |
| `nt/dlls.lisp` | the DLL manager: `define-win32-dispatch`, `HLE-RESOLVE`, `HLE-CALL`, the API-set map (`DLL-HASH`, `DLL-FILE-NAME`) |
| `nt/process.lisp` | PE32+ DLL loading (`LOAD-DLL`, `LOAD-DEPS-OF`, `EXPORT-FORWARD`), PEB, process parameters, TEB, start and exit |
| `nt/dispatch.lisp` | the dispatch, made last; `THUNK-CALL` |

## The stubs and tools/winspec

`tools/winspec/winspec.py` reads a Wine tree's `dlls/<dir>/<dir>.spec` ([WINESRC]: names, ordinals,
calling conventions, argument kinds and forwards, facts only; Wine's code is not taken) and writes one file a
DLL: 649 DLLs and their x86-64 exports (the 16-bit modules and the entries only a 32-bit or ARM build
exports left out). Each function a stub: it says its name at its first call and returns 0.

The files are **patched**, never overwritten (`XSPE_REGEN=ON`, `XSPE_WINE_DIR=<a Wine checkout>`, the
target `win32_spec_gen`; the test `win32_spec_regen` in `tests/os/win32/tests.cmake` fails when a run
would change a file).

## Composition

The Windows x64 machine ([src/sys/win32](../../sys/win32/README.md)) composes `src/sys/x64`
(`XSPE_MACHINE_BASE`) with `os/win32` and `os/win32/nt` (`XSPE_MACHINE_AREAS` /
`XSPE_MACHINE_HLE_AREAS`).
