<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/xsx: Microsoft Xbox Series X|S

A Gen9 (GDK) title is a native x86-64 PE32+ executable that imports the console's DLLs
(`xgameruntime.dll`, `xmem.dll`, `d3d12_xs.dll`, ...). xspe runs its code on the x86-64
interpreter and answers the DLLs' functions with HLE. Build: `-DXSPE_MACHINE=xsx` (mode `hle`).
Run: `build-xsx/kit.xsx.x86.hle --no-gpu IMAGE.exe`.

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--game-dir DIR` | the folder IMAGE is in | the folder the title sees as its drive G: (read only) |

## What is there

| File | What |
|---|---|
| `machine.cmake` | the guest `x86`; the OS layer `src/os/xbox` (`XSPE_MACHINE_OS`), which loads the shared x86-64 CPU area `src/sys/x64` with `params.lisp`; the HLE area `src/os/xbox/hle` |
| `params.lisp` | the shared area's parameters: the Windows x64 ABI (`:win64`, [MSX64ABI]), the thunks at `10000h` |
| `profile.lisp` | the Series X profile: device type 7, the title working set, no ESRAM, the log tag |
| `main.lisp` | the machine as a program: the run interface's hooks |

The OS layer's files (`src/os/xbox`, [README](../../os/xbox/README.md)):

| File | What |
|---|---|
| `package.lisp` | `OS.XBOX` |
| `layout.lisp` | the memory map in the core's flat 4 GiB (images, stacks, TEBs, the HLE's objects, the XMem heap, store and range) |
| `../x64/pe.lisp` (shared with win32) | the PE32+ loader ([PECOFF]): map, rebase, imports by name and ordinal, delay-load imports, API-set names, the DLLs a title ships, TLS, `.pdata` kept |
| `boot.lisp` | the main thread (TEB, GS, TLS slots), TLS callbacks, DllMain, the entry; the thunks (exit, HLE, unknown) |
| `gen/exports.lisp` | every console DLL export with its prototype, imported by hand from Blackwall 04b83c3 by `tools/xgdkgen` ([BLACKWALL2]) |
| `hle/hle.lisp` (in `src/os/xbox`) | `defxhle`, `defxhle-todo`, `defxdll`, the dispatch (`define-xbox-dispatch`) |
| `hle/xmem.lisp` | XMemAlloc/Free, the default allocator (a heap over src/lib/arena.lisp), the allocation hooks; XMemVirtualAlloc/Free/Query; the physical pages (allocate, map, map scatter, unmap, free: aliases of a store, `host-fmem-alias`); the working set statistics, XMemTransferMemory, XMemGetPageSize; kernel32's VirtualAlloc/Protect/Free/Query over the same granules |
| `hle/xseh.lisp` | the `.pdata` lookup (RtlLookupFunctionEntry), the x64 unwind (RtlVirtualUnwind), RaiseException's first pass, RtlUnwindEx's second pass, _CxxThrowException; the refusals are counted and said once |
| `hle/xgr.lisp` | XGameRuntimeInitialize(WithOptions), Uninitialize, IsFeatureAvailable; InitializeApiImpl(Ex, Ex2), UninitializeApiImpl, XErrorReport; the app state and constrained notifications (tokens only: the routine is never called) |
| `hle/xcom.lisp`, `xareas.lisp`, `xapi.lisp` | QueryApiImpl: an API area is a COM object (16 bytes of the title's heap) whose vtable holds HLE thunks; a slot that is a flat export is an adapter (arguments one place down), a slot with no method is E_NOTIMPL. Areas: ApiImpl (XAsync, XTaskQueue, XThread), XGame, XSystem, XUser (and the gamertag's own interface), XFeature, XGameEvent |
| `hle/xsave.lisp` | XGameSave (33 flat exports and the table's interface): providers by configuration id, containers, updates, blob data, in memory for the run (named limit: 8 configurations, 64 containers, 256 blobs, names of 127 characters); the folder is E_NOT_SUPPORTED |
| `hle/xpack.lisp` | XPackage's interface (39 slots, and the older 40-slot one): the one package, chunks listed as none, monitors, mounts, write stats; install calls E_NOTIMPL |
| `hle/xmisc.lisp` | the offline areas of QueryApiImpl: XNetworking, XStore (one licensed title, no product), XGameUI (no UI), XPersistentLocalStorage, XDisplay (HDR, shell, capture), XSpeechSynthesizer (silent stream); the async calls with a result use a payload block |
| `hle/xsapi.lisp` | XSAPI's Xbl calls, offline (the service configuration id, a context, the profile and gamertag, presence, achievements and their list, one statistic, a multiplayer session) |
| `hle/xwinrt.lisp` | XWinRT, offline: HSTRINGs, the activation-factory registry (20 built-in classes), factories, instances and the typed interface id |
| `hle/xapu.lisp` | AcpHal's APU heap (device window, first-fit aligned blocks, the address maps) |
| `hle/xaud2.lisp`, `xapush.lisp`, `xchad.lisp` | xaudio2_9 (a null sink: engines, voices, queues, counters), xapu (the command ring) and chad (convolver streams); XMA2, Opus and a loaded impulse response are refused and counted |
| `hle/xginput.lisp`, `xgxs.lisp` | GameInput (readings, the keyboard and mouse map, rumble, HID reports; no pad offline) and xg_xs (swizzle choice, buffer layout; the computers and the texture layouts are refused) |
| `hle/xcurl.lisp`, `xhttp.lisp` | XCurl and libHttpClient, offline (handles, mock rules, the 503 offline answer) |
| `hle/xdstor.lisp`, `xbink.lisp`, `xffx.lisp`, `xbvh.lisp` | DStorage (queues, memory copies; files, zlib, GDeflate and BCPack refused), Bink2Scarlett (settings and stream state; no decoder), FidelityFX (contexts, queries; dispatch refused) and XboxBvhBuilder (objects; builds refused) |
| `hle/xuserx.lisp` | XUser's gamer picture (a 70-byte PNG of ours), token and signature (8-bit and UTF-16), resolves with no UI, the sign-out deferral, the change events' tokens |
| `hle/xmemid.lisp` | XMem's physical allocations by id: XMemAllocatePhysical and Free, XMemMapVirtual and Unmap (a mapping aliases the run's pages), the physical statistics, the title's memory (13.5 GiB) |
| `hle/xtask.lisp` | XTaskQueue (the four dispatch modes, delays, composite queues, termination, monitors, the process's queue) and XAsync (providers in guest code, XAsyncRun, the HLE's own operations), deterministic on the machine's thread |
| `hle/xsys.lisp` | XSystem, XPackageGetUserLocale, XGameGetXboxTitleId, XThread, XUser offline (one local user) |
| `hle/xsync.lisp` | kernel32 events (CreateEventW/A, SetEvent, ResetEvent), semaphores (CreateSemaphoreExW, kernelbase CreateSemaphoreW, ReleaseSemaphore), mutexes (CreateMutexW/A, ReleaseMutex), WaitForSingleObject(Ex), WaitForMultipleObjects(Ex), TlsAlloc, TlsFree, TlsGetValue, TlsSetValue |
| `hle/xthread.lisp` | kernel32's CreateThread, ExitThread, GetCurrentThreadId, Sleep, SwitchToThread, GetExitCodeThread, CloseHandle (the threads of `src/os/xbox/thread.lisp`) |

## Writing an HLE function

```lisp
(defxhle "xgameruntime.dll" "XGameRuntimeIsFeatureAvailable"
  (if (= is-available 0) +e-pointer+ (progn (mem-write 8 is-available 1) 0)))
```

The prototype comes from the table when the form gives no `:ret`; the arguments are bound by
the names the table gives (`is-available`). A list of DLLs defines one body for each
(`("xgameruntime.dll" "xmem.dll") "XMemAlloc"`). Every export of the table with no body is a
stub: its first call says `hle: TODO dll!name`, and it returns 0 (S_OK).

## Coverage

678 exports in 25 DLLs (580 with a prototype). Bodies: xgameruntime.dll 144 of its 193 (XGameRuntime
12, XMem 24, XTaskQueue 15, XAsync 8, XSystem 9, XUser 35, XThread 4, XPackageGetUserLocale,
XGameGetXboxTitleId, XErrorReport), xmem.dll all 14; the other 23 DLLs' 571 exports are stubs. The Win32
exports with no prototype (kernel32, ucrtbase, ...) stay unprototyped stubs.

## Approximate, and not done yet

- Images are placed below 4 GiB (the guest's flat memory): an image with no relocations whose
  base is not in the image range is refused, by name.
- The XMem attributes' alignment and memory type are not read (16-byte blocks): their layout is
  in no reference we may read (the GDK's XMem.h is under NDA; Blackwall does not read them).
- XMemVirtualAlloc's range is cut into 64 KiB granules: a commit or decommit of 4 KiB pages is
  one of their whole granules. The memory types (MEM_GRAPHICS, the page sizes) are not kept
  apart; a 2 MiB or 4 MiB page is a run of granules. XMemVirtualQuery outside the range says
  committed read-write memory (images, stacks, the heap) of 4 KiB.
- The physical pages are a 768 MiB store; the console's 13.5 GiB are what the statistics say.
- XTaskQueue's thread-pool callbacks run on the one thread: at the end of the HLE call that
  made them due, or between two slices of the run (a million instructions); time is the
  instructions run (a million a millisecond), and a wait with only a delayed callback left moves
  it on. A wait runs what it waits for itself, from a Manual port too. Waiters (events,
  semaphores, threads; a mutex is E_NOT_SUPPORTED) queue their callback when the handle is ready. At most 32 queues, 256 queued callbacks, 64 operations.
- XUser is offline: one local user; its xuid, gamertag ("xspe"), the device and console ids,
  the versions (10.0.0.0), the locale ("en-US") and the title id (58535045h) are ours. The
  table has one XPackage function (XPackageGetUserLocale).
- Not yet: the QueryApiImpl areas XNetworking, XStore, XGameUI, XPersistentLocalStorage, XDisplay and XSpeechSynthesizer, and the other functions Blackwall's runtime adds
  (stubs); the unwinder over `.pdata`; the GPU (D3D12 as the `dx12*` pairs,
  (stubs); threads; the unwinder over `.pdata` is written but untested (xseh.lisp: no epilog decode, no XMM restore); the GPU (D3D12 as the `dx12*` pairs,
  `src/isa/dx12/README.md`).
- The TEB's offsets (StackBase 8h, StackLimit 10h, Self 30h, ThreadLocalStoragePointer 58h)
  are from memory *(unverified)*.

## Tests

`tests/sys/xsx`: `mkxsx.c` writes PE32+ images of our own (no console's, game's or
Microsoft's file); `xsx_load`, `xsx_xmem`, `xsx_xmem_virtual`, `xsx_taskqueue`, `xsx_lifecycle`, `xsx_user`, `xsx_queryapi`, `xsx_gamesave`, `xsx_areas`, `xsx_xbl` and `xsx_xwinrt` run them, and their exit code says that every
check passed.
`xsx_hookdecl` (no kit) reads and expands every file of the machine with ctil and checks that each
declaration tools/ipclist collects from the forms (`defxdll`, `defxhle`, `defxhle-todo`) is in
ctil's table of hooks.

With `XSPE_XSX_TIRAMISU` naming the user's Tiramisu.msix (a UWP Dev Mode app, a "Windows PE
runtime", not a GDK title; nothing of it in git), `xsx_guest_hello` runs its guest_hello.exe to its
exit (its two tiramisu_host.dll imports unknown: 0) and `xsx_tiramisu_map` maps and binds its
tiramisu.exe (`--insns 1`), every API set's import table bound to a host DLL (`xsx: API sets:`).
`--insns N` stops the run after N instructions.

## Left to do (round 2's end)

- XALLOC_ATTRIBUTES (XMemAlloc's attributes) are not read: their layout is not in any source we
  may use. The allocator ignores them.
- XPackage beyond the user's locale, XUser sign-in with a UI, XTaskQueue's thread-pool ports
  timed as on the console: not done.
- The Orbis move onto src/sys/x64 (src/sys/x64/README.md) is WIP: its ps5 and ps4 tests are
  not run yet.
