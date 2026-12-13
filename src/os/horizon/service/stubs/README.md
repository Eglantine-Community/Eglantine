<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/os/horizon/service/stubs: the IPC commands with no body yet

The declarations of Horizon's IPC interfaces and commands that no service of
src/os/horizon/service answers yet, one file for each family of services
(`account.lisp` for `nn::account`, `fssrv.lisp` for `nn::fssrv`, ...), and
`stubs.lisp`, the stand-in interface `xspe::stub::IObject` for an object
whose interface no dump names. The forms are the IPC area's
(src/os/horizon/ipc/README.md, "Declarations"): `defipc-interface` for an
interface that src/os/horizon/ipc/ifaces.lisp does not have, `defipc-alias` for a service
name of one they have, and a `defipc-command` with no body for each command.

They were imported once, on 2026-12-10, from two references (docs/refs.md):
the user's `all_ipc.json` ([ALLIPC]: the interfaces, the commands, their
names and firmware versions) and Switch-Ghidra-Guides' IPC dumps
([SWGHIDRA]: the layouts). Neither is tracked: these files are the source
now. Edit a declaration here, or move it to its service when the service
gets a body for it.

Each command is `:unserved t`: dispatch.lisp checks the request against its
layout and answers success with zeros, a stand-in object of each object's
interface and an event that no one signals for each handle out, counted and
said once. In an interface whose fallback is a function of its service
(`bsd_unknown`, `acc_system_manager_other`, ...) that function answers it, as
it answers an undeclared command. Raw data is `(bytes N ALIGN)`: the dumps
give the sizes, not the fields. A pid comes first (`:unsorted t`). A command
that no dump has is `:nosig t`: its arguments are not known, the request is
not checked, and the answer is success with no data. `:firmware` gives the
versions that have it ("+": still there; `ounceOnly`: the Switch 2 only;
`nxOnly`: the Switch only), `:layout` the dump its layout is from, `:note`
what else the dumps say.

Counts at the import: 394 interfaces added, 72 extended, 6525 commands
(5615 with a layout, 910 `:nosig`), 128 service names registered.
