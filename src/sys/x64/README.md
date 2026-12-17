<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/x64: an x86-64 guest run by the interpreter

The area a machine with an x86-64 CPU and an HLE system loads, as its `XSPE_MACHINE_BASE` or
through its OS layer (the Xbox Series X|S, `src/sys/xsx`, through `src/os/xbox`). Package `SYS.X64`.

- `package.lisp`: the package.
- the machine's `params.lisp` (`XSPE_X64_PARAMS`): `+thunk-base+`, `+thunk-size+` (the HLE
  thunks' range, 16 bytes a thunk), `*x64-abi*` (the guest's calling convention, `:win64` or
  `:sysv-x86-64`, a build-time constant).
- `cpu.lisp`: one x86 state (`*cpu*`), `cpu-run` (at most N instructions; a call that lands
  on a thunk runs `thunk-call`, the machine's hook, then returns as RET), `guest-call` (a
  guest function with four integer arguments in the ABI's registers, the home space for
  `:win64`, run until it returns), `cpu-clear`, the trail of the last addresses, the stop
  report.
- `pe.lisp`: the PE32+ loader of the Xbox Series X|S and Windows (src/sys/win32): map,
  rebase, imports bound to a loaded module, the HLE or an unknown thunk, TLS, DllMain; its HLE
  functions (HLE-RESOLVE, HLE-CALL, DLL-HASH, EXPORT-FORWARD, ...) are the machine's hooks.

## The Orbis family: moved, WIP (not tested)

`src/os/orbis` (the PS4 and the PS5) now runs on this area: `src/os/orbis/files.cmake`
loads `package.lisp` before Orbis's and `cpu.lisp` right after its params; `OS.ORBIS` uses
`SYS.X64`, imports and exports again the CPU's symbols; `*x64-abi*` is `:sysv-x86-64`
(`src/os/orbis/package.lisp`); Orbis's `thunk-call` (the NID thunks, the unknown imports) is
its definition of this area's hook, the return is `thunk-enter`'s; `tls-setup` and `cpu-reset`
(now on `cpu-clear`) stay in `OS.ORBIS`; every `guest-call` has four arguments (np.lisp's
legacy callback passes its userdata as the fourth instead of setting RCX by hand); the PS4's
and PS5's save states name `:sys.x64` (their format changed: older states do not load).

The ps5 ctil pass and kit build are clean. Left to do:

- `ctest -R '^(ps5_boot|ps5_thread|ps5_fiber|orbis_hookdecl|ps5_agc|ps5_ime)$'` in a build
  with the tests configured (build-ps5 had none), and the ps4 ctil pass.
- Orbis's stop report lost its `cpu: bytes` line (this area's has none).
