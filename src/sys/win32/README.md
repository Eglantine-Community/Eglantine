<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/win32: Windows x64 target

`XSPE_MACHINE=win32` (`machine.cmake`) runs a Windows x64 PE32+ program on the shared x86-64 area
(`src/sys/x64`: the CPU, the PE32+ loader `pe.lisp`, shared with the Xbox Series X|S) composed with
the Windows OS/HLE layer ([src/os/win32](../../os/win32/README.md): the virtual DLLs, Windows type
table, API-set map, and NT process/DLL manager in `src/os/win32/nt/`).

## Files

| File | What it holds |
| --- | --- |
| `machine.cmake`, `params.lisp` | the machine: the guests, `src/sys/x64` base, `os/win32` and `os/win32/nt` HLE areas, the thunks' range (2 MiB: `+hle-max+` 98304 functions, then the unknown imports), the images' range, 256 modules |
| `main.lisp` | the program: IMAGE, `--args`, `--dll-dir`, `--dll-override` |

The virtual DLLs (`package.lisp`, `win32.lisp`, `types.lisp`, `dll/*.lisp`) and process/DLL manager
(`nt/layout.lisp`, `nt/dlls.lisp`, `nt/process.lisp`, `nt/dispatch.lisp`) live in
[src/os/win32](../../os/win32/README.md) (`:os.win32`).

## The stubs and tools/winspec

`tools/winspec/winspec.py` reads a Wine tree's `dlls/<dir>/<dir>.spec` ([WINESRC]: names, ordinals,
calling conventions, argument kinds and forwards, facts only; Wine's code is not taken) and writes one file a
DLL: 649 DLLs and their x86-64 exports (the 16-bit modules and the entries only a 32-bit or ARM build
exports left out). Each function a stub: it says its name at its first call and returns 0.

Its prototype is read from Wine's C source where it can be: the function that implements the export
(the spec's handler, else the export's name) is looked for in the DLL's own `.c` files, then in the DLL
a forward names, then among the declarations of Wine's `include/` headers. Its result type, its
arguments' names and types become the hook grammar's (`:ret`, `:args`), through a small C hoister: the
typedefs of the headers (aliases, enums, structs and unions, `DECLARE_HANDLE`, function pointers)
resolved down to known leaves (`DWORD` `:u32`, `BOOL` `:i32`, `HANDLE`/`LPVOID` `:addr`, `ULONG_PTR`
`:u64`, an enum `:i32`, a pointer `:addr`; a struct by value `:u64` when it fits an eightbyte, as
`POINT`, else by its address, as the Windows x64 convention passes it). The Windows types are kept for
later analysis (`:win-ret`, `:win-args`: `win-dword`, `win-lpcwstr`, ...), and `types.lisp`
(generated) says what each one is. About half the functions are read so (30494 of 64231); where no
prototype is found, or its argument count is not the spec's, the prototype is Wine's argument kinds
(`long` `:i64`, being pointer-sized; `ptr` `str` `wstr` `:addr`; `int128` `:addr`; `float` `:f32`;
`double` `:f64`; `word` `:u16`) with `:ret :u64`: the spec gives no result type.

The files are **patched**, never overwritten (`XSPE_REGEN=ON`, `XSPE_WINE_DIR=<a Wine checkout>`, the
target `win32_spec_gen`; the test `win32_spec_regen` fails when a run would change a file):

- the header (the comment, the package, `defwin32-dll`) and the stub section (after the line `;;; STUBS`)
  are made again;
- everything between them is kept as it is;
- a function a kept form names gets no stub;
- a form in the stub section that is no longer a stub (it has a body, or spans lines) is moved to the end
  of the kept part.

Filling a function: move its form above `;;; STUBS`, give it the documented prototype (`:ret` and `:args`
from Microsoft's documentation) and a body. A function compilers expand in place (`memcpy`, `memset`,
`strlen`) may say `:install :inline`, as the Orbis libc does; every other one is a `:thunk` (the default).

## Resources

A DLL's resources (its `.rsrc`: string tables, version information, dialogs, menus, icons) may be
described in Lisp in its file, by forms written there (none yet). Wine's `.rc` files are not translated.

## The machine win32 (WIP)

1. The DLL manager: the modules made from `*WIN32-DLLS*` at their canonical paths, `LoadLibrary`,
   `GetModuleHandle`, `GetProcAddress`, the thunks and the dispatch of the bodies. The Xbox Series' PE32+
   loader (src/sys/xsx/pe.lisp) and its DLL HLE (src/sys/xsx/hle) are the same mechanism for the console's
   DLLs: one of them, shared.
2. The bodies.
3. The prototypes Wine's C source does not give (macro-made functions, COM, C++ entries): from the
   documentation, as each function is filled.
`XSPE_MACHINE=win32` (machine.cmake) runs a Windows x64 program on the shared x86-64 area
(src/sys/x64: the CPU, the PE32+ loader `pe.lisp`, shared with the Xbox Series X|S). The state:
the tree transpiles (`ninja -C build-win32 kit.c`); the binary is not built or run yet, and no
test exists yet.

| File | What it holds |
| --- | --- |
| `machine.cmake`, `params.lisp` | the machine: the guests, the base area, the thunks' range (2 MiB: `+hle-max+` 98304 functions, then the unknown imports), the images' range, 256 modules |
| `main.lisp` | the program: IMAGE, `--args`, `--dll-dir`, `--dll-override` |
| `nt/layout.lisp` | the memory map |
| `nt/dlls.lisp` | the DLL manager: `define-win32-dispatch` (the keys of every function of the virtual DLLs, forwards followed at transpile time, the bodies first then the stubs; HLE-RESOLVE, HLE-CALL), the API-set map (DLL-HASH, DLL-FILE-NAME) |
| `nt/process.lisp` | the loading (LOAD-DLL, LOAD-DEPS-OF, EXPORT-FORWARD of a real module), the PEB, the process parameters, the TEB, the start, the exit |
| `nt/dispatch.lisp` | the dispatch, made last; THUNK-CALL |

Functions with a body: kernel32.dll's ExitProcess, GetCommandLineW, GetCurrentProcess,
GetCurrentProcessId, GetCurrentThread, GetCurrentThreadId.

## DLL override (written, not yet run)

A DLL in a directory of `--dll-dir DIR[:DIR...]` that `--dll-override` selects (`all`, the
default, or file names split by `,`) is loaded as a module: mapped, relocated, its own imports
loaded and bound, its TLS and DllMain run. It takes the place of the virtual DLL of its name: a
loaded module is found first for every import and forward (pe.lisp's BIND-IMPORT, nt/process.lisp's
EXPORT-FORWARD). An export the real module does not have falls back to the virtual DLL's function
of that name (said at its first call, as a stub). An API-set import is the import of its host's
file name (`api-ms-win-crt-*` is `ucrtbase.dll`). The DLLs Wine 11.18 builds ([WINE],
`/usr/local/lib/wine/x86_64-windows` on the build machine) are a run-time input only, never in git;
a test reads them through `xspe_test_input` (to come: `XSPE_WIN32_WINE_DLLS`, `XSPE_WIN32_MELONDS`,
`XSPE_NDS_SM64DS`).

This is enough while ntdll.dll stays virtual (our loader is the process's loader). With Wine's
own ntdll.dll it is not: Wine's kernelbase and kernel32 need ntdll's process start (its heap, its
loader lists, which GetModuleHandle and GetProcAddress read). So the plan is two ways of start:

- (A) ntdll.dll virtual: our loader loads everything (done as above).
- (B) ntdll.dll overridden: we map only the executable and Wine's ntdll.dll, make the PEB, the
  process parameters, the TEB and KUSER_SHARED_DATA, write ntdll's exports that the Unix side
  fills in Wine (`__wine_syscall_dispatcher`, `__wine_unix_call_dispatcher`,
  `__wine_unixlib_handle`: [WINESRC] dlls/ntdll/unix/loader.c, `load_ntdll_functions`), and call
  its `LdrInitializeThunk`. Wine's own loader then loads every other DLL through the system
  calls below (NtOpenFile on `\??\C:\windows\system32\<name>`, NtCreateSection with SEC_IMAGE,
  NtMapViewOfSection): the DLL manager answers the open from the override directories and maps
  the image with pe.lisp's PE-MAP. The PEB's ApiSetMap is the `.apiset` section of Wine's
  apisetschema.dll. A virtual DLL under (B) needs an image of its own made in memory (headers, an
  export directory whose functions are 16-byte entries in the thunks' range): to come; until then
  a virtual DLL is refused by name under (B).

## The Unix boundary (the plan)

Under (B) the HLE is where Wine's PE side calls its Unix side:

1. **The system calls** of ntdll.dll and win32u.dll. Each Nt*/NtUser*/NtGdi* export is a stub
   ([WINESRC] include/wine/asm.h, `__ASM_SYSCALL_FUNC`, x86-64): `mov r10, rcx; mov eax, N; test
   byte [7FFE0308h], 1; jne; syscall; ret; ...; call [7FFE1000h]; ret`. The machine sets bit 0 of
   KUSER_SHARED_DATA+308h and writes a thunk's address at 7FFE1000h: every system call then lands
   on one thunk with its number in EAX, the first argument in R10, the others in RDX, R8, R9 and on
   the stack 30h above RSP (one return address more than a call). The numbers are the specs'
   (`-syscall=0x0002` in dlls/ntdll/ntdll.spec; win32u's from 1000h), facts read by tools/winspec
   into ntdll.lisp and win32u.lisp (to come: a `:syscall N` key); a call by number runs the Lisp
   body of the function of that name in the virtual DLL's file (one mechanism: the same body as a
   virtual ntdll's export). An undescribed number is said by name, once, and returns
   STATUS_NOT_IMPLEMENTED.
2. **`__wine_unix_call`**: ntdll's `__wine_unix_call_dispatcher` pointer gets a thunk: (handle,
   code, args) with the handle the Unix library's (ntdll's own, win32u's, the drivers'); each
   library's functions are described as a table of bodies by code. The handles are given out by
   NtQueryVirtualMemory(MemoryWineUnixFuncs) for a module that has a Unix side.
3. The first bodies, in the order ntdll's start calls them: NtAllocateVirtualMemory,
   NtProtectVirtualMemory, NtQueryVirtualMemory, NtFreeVirtualMemory (the 80000000-F0000000
   range), NtQuerySystemInformation, NtQueryInformationProcess, NtSetInformationThread,
   NtInitializeNlsFiles and NtGetNlsSectionPtr (Wine's .nls files from the Wine tree's share
   directory, a run-time input), NtOpenKey and NtQueryValueKey (a small registry described in
   Lisp; a key not described is STATUS_OBJECT_NAME_NOT_FOUND), NtOpenFile, NtCreateFile,
   NtReadFile, NtQueryAttributesFile, NtCreateSection, NtMapViewOfSection (files on a virtual C:
   mapped to a host directory, as other machines' --fs-root), NtCreateEvent, NtWaitForSingleObject,
   NtQueryPerformanceCounter, NtQuerySystemTime, NtClose, NtTerminateProcess; then win32u's NtUser*
   and NtGdi* for Qt's window (classes, windows, the message queue, DCs, DIB sections) presented on
   xspe's host display, and NtCreateThreadEx on the machine's scheduler.

## What is left (in order)

1. Build the binary and write the synthetic test `win32_load` (tests/os/win32/mkw32.c, as
   tests/sys/xsx/mkxsx.c): a virtual import with a body, a stub, an unknown DLL, an API set, a
   forward, the PEB's command line read through GS:[60h]; then `win32_override` with a DLL of our
   own in a `--dll-dir`.
2. Run the xsx tests (`xsx_`) on the shared loader (pe.lisp moved to src/sys/x64; transpiles,
   not yet run).
3. Data exports of the virtual DLLs: no key yet (an import of one binds to an unknown thunk).
4. Start (B) and the Unix boundary above; then melonDS.exe with Wine's DLLs: the CRT, Qt's
   window, SM64DS's frames.
5. xsx's defxhle on this dispatch: its console DLLs as `defwin32-*` forms in DLL files of their
   own (xmem.dll, xgameruntime.dll, ...), its table (gen/exports.lisp) made by tools/xgdkgen as
   such files. Not done: it touches the xsx agent's files (xmem.lisp, xgr.lisp).
6. Rebase on main: main's tools/winspec rewrote every dll/*.lisp stub section; keep the forms above
   `;;; STUBS` and run `python3 -I tools/winspec/winspec.py --wine ~/wine --out src/os/win32/dll`.

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--args TEXT` | none | the program's command line after its name, as one argument |
| `--dll-dir DIRS` | none | directories of real PE32+ DLLs (split by `:`) that take the place of the virtual DLLs of their names |
| `--dll-override NAMES` | all | the DLLs `--dll-dir` overrides: `all` or file names split by `,` (`kernel32.dll,ucrtbase.dll`) |
| `--nls-dir DIR` | `/usr/share/wine/nls` | the directory of Wine's `.nls` files (`share/wine/nls`), read by `NtInitializeNlsFiles` and `NtGetNlsSectionPtr` |
