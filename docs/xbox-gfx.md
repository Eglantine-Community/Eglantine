# The Xbox Series X|S: D3D12 frames on the abstract graphics state

## Index

* [The rule](#the-rule)
* [The layers](#the-layers)
* [What holds what](#what-holds-what)
* [The machine hook (src/sys/xsx)](#the-machine-hook-srcsysxsx)
* [What moves from dx12frame.lisp to common.lisp](#what-moves-from-dx12framelisp-to-commonlisp)
* [Step 2: the first slice](#step-2-the-first-slice)
* [Questions for the maintainer](#questions-for-the-maintainer)
* [Not in this slice](#not-in-this-slice)

Status: design (step 1). Step 2 implements its first slice: clears of a render target and `D3D12XboxPresentX`
of the cleared target, through the abstract state and the shared presenter. Everything else is refused and counted.

## The rule

A D3D12 title on `xsx` must run on a host that has only Vulkan, only Metal, or only the CPU (`XSPE_GPU=vk`,
`mtl`, `sw`). No vkd3d or DXVK-style wrapper is used. The D3D12 calls lower to the abstract graphics state
(`src/core/gfx/gfx.lisp`, `docs/gfx.md`), and the shared presenter draws that state on the build's host. The
host-specific code is the presenter's API emitters (`src/present/mtlframe.lisp`, `src/present/frame.lisp`, and so on)
and the back end layer that already exists. `src/os/xbox` and `src/isa/dx12` name no host API.

## The layers

| Layer | Files | Holds |
|---|---|---|
| Guest calls | `src/os/xbox/hle/xd3d12.lisp` (device, fence, queue, list), `xd3d12r.lisp` (resources, heaps, views, copies), `xd3gfx.lisp` (step 2: clears and the present hook) | the COM objects the title sees, their vtables and their refusals |
| Reference state | `src/isa/dx12/defdx12.lisp` (`dx12-state`, the static record), `src/isa/dx12/sem*.lisp` (the `defdx12` bodies) | the resources, views, heaps, root signatures and fences as integers and typed arrays; each `defdx12` body changes a `core:gfx` (`GFX`) |
| Abstract state | `src/core/gfx/gfx.lisp` (`gs`, `gfx-ref`, `gfx-clear`, `gfx-flip`) | the target, the pass, the clear and the flip as groups and events |
| Presenter, shared | `src/present/frame.lisp` (Vulkan), `src/present/mtlframe.lisp` (Metal), `src/core/gfx/common.lisp` (both) | `present-pass`, `present-clear`, `present-target`, `present-frame-end`, `present-show-black` |
| Machine hook | `src/sys/xsx/main.lisp` (step 2) | the two calls the HLE makes into the presenter; the Switch's `src/sys/nx/gpudx12.lisp` is the same kind of glue for its engine |

The guest's D3D12 is not a presenter back end. It is a source of `core:gfx` state, as the Maxwell engine
(`src/isa/sm53`) and the RSX are. Its objects are described in `defdx12`; the presenter draws what they say.

## What holds what

| D3D12 object | Core object | Where |
|---|---|---|
| committed resource (a render target) | the image's guest address (its GPU virtual address, `dx12-resource-gpu-va`), width, height, DXGI format | `dx12-state` resource arrays |
| render target view (RTV) | an attachment: `attachment 0` (`view`, `address`, `pitch`, `layout`) and `color-target 0 format` | `core:gfx` `attachment` and `color-target` groups |
| pass (the render area) | `pass` (`active`, `x`, `y`, `width`, `height`, `layers`) | `core:gfx` `pass` |
| ClearRenderTargetView | `gfx-clear` (`aspects` 1, attachment, r g b a, the rectangle) | the `clear` event |
| descriptor heap, CBV/SRV/UAV | the views table (`dx12-state` view arrays, 256 slots) | `dx12-view-put`; not drawn in step 2 |
| pipeline state, root signature | `pipeline` and the `program` fields, through `defdx12` bodies | not served in step 2 |
| fence, queue | the reference counters (`dx12-state` fence and queue slots) | served already |
| device present (`D3D12XboxPresentX`) | the presenter's `present-frame-end` of the image | the machine hook |

The `defdx12` body of `ClearRenderTargetView` (`src/isa/dx12/sem.lisp`) already names this: it reads the pass and
calls `gfx-clear` on the attachment whose RTV matches. What is missing is a model that holds a `gfx`: only
`dx12-model` does, and the bridge holds a `dx12-state`. Step 2 calls the same `gfx-clear` from the bridge.
Question (a) asks whether the bridge should hold a `dx12-model` instead.

## The machine hook (src/sys/xsx)

The HLE does not know the presenter. It calls two hooks that the machine defines (in `src/sys/xsx/main.lisp`,
as `os.xbox::` functions, the way the Switch's `mx-show` is the engine's glue):

- `xd3g-hook-clear (g)`: when the presenter is open (`present:*present*`, `present:pr-open`), `present:present-clear`
  records the clear of `g` into the frame. With no presenter (`--no-gpu`) it does nothing.
- `xd3g-hook-show (address width height format)`: `present:present-target` gives the image of the target at
  `address` (the key the clear used), and `present:present-frame-end` shows it. Address 0 shows black
  (`present-show-black`). The result is 1 when a picture was shown, 0 otherwise.

The run layer opens the presenter for every machine (`src/run/machine.lisp`, `present:present-open`), so the
hook needs no per-GPU code. The hook is the same for every presenter host.

## What moves from dx12frame.lisp to common.lisp

`src/present/dx12frame.lisp` re-implements the shared presenter surface. Its clears, pass, pipeline and draw
emit every dynamic state per draw, with no planner. The shared pieces that are not API specific are:

| Function in dx12frame.lisp | Shared home | Note |
|---|---|---|
| `present-pass` (render targets, viewports, scissors) | `present-pass (p g)` in `src/core/gfx/common.lisp`, its planning kept | frame.lisp's signature is `(p g)`, dx12's is `(g)` |
| `present-clear`, `present-clear-masked`, `present-dx12-clear-*` | `present-clear (p g)` and `present-clear-masked`, the pass and the clear's rectangle | the masked clear is a draw on Vulkan and Metal; dx12 keeps the rule |
| `present-pipeline`, `dx12-pipeline-key` | `present-pipeline-key` (`define-present-key-fn`) | the key is hashed from the same fields |
| `present-draw` | `present-draw (p g ...)` with `present-emit-dynamic-state`'s planner | dx12 emits all state per draw (no planner) |
| `present-picture`, `present-show`, `present-show-black`, `present-shot` | `src/present/picture.lisp` (shared) | identical in all three |

What stays in `dx12frame.lisp` is the API emitter: `host-dx12-*` calls, the command list, the root signature, the
descriptor heap, the upload ring and the retired-resource queues. `mtlframe.lisp` is the model for the split: its
clear and pass bodies match Vulkan's, and only the emitter calls differ. Audit finding (1) stands: the dx12 bodies
should move, as a separate step after step 2.

## Step 2: the first slice

Served:

- `ID3D12GraphicsCommandList::ClearRenderTargetView` (list slot 48, IDL order): the RTV is found in the view table
  (kind 4). The resource's format must be `DXGI_FORMAT_R8G8B8A8_UNORM` (28, the guest surface `a8b8g8r8`). The
  rectangle is the first of `pRects`, or the resource's full size. The clear goes through `gfx-clear`, then
  `xd3g-hook-clear`.
- `D3D12XboxPresentX`: the flip shows the target of the last clear through `xd3g-hook-show`. The plane's resource
  field is not read, because its layout is not verified (question (c)). With no clear yet, black is shown and counted.
- `D3D12XboxSetTextureSwizzleMode(resource, mode)`: the modes 1, 5 and 9 are kept in the reference state. A texture is
  refused until one is set, and a render target is a texture, so this call is on the clear's path. The mode is one for
  the whole state, not per resource (question (h)); the resource argument is only checked for null.

Refused, counted and named once, with no change of state:

- every other `ID3D12GraphicsCommandList` method: draws, dispatches, copies, pipeline and root bindings, render
  target sets, barriers. These are `void` methods, so no HRESULT is returned; the refusal is the count and the line;
- a clear of a view that is not a render target, or of a format other than 28;
- the flip's other cases stay as before (the null plane -1, the unknown device -2, the suspended device -4).

## Questions for the maintainer

(a) The clear's `defdx12` body needs a `gfx`, which only `dx12-model` holds. For the bridge: (a) hold a
`dx12-model` in place of the `dx12-state` (the body runs unchanged, and the hash tables of the model come with it);
(b) hold a `core:gfx` beside the `dx12-state` and call `gfx-clear` with the same arguments as the body (step 2's
choice, one line of duplicated meaning); (c) hold a `dx12-model` only for the presenter's frame.

(b) The shared presenter surface: should `dx12frame.lisp`'s `present-pass`, `present-clear` and `present-pipeline`
move to `src/core/gfx/common.lisp` before the next D3D12 slice (audit finding 1), or after the first draw is served?

(c) D3D12XBOX_PRESENT_PLANE_PARAMETERS: which field names the resource to show? The repo reads only the token at
+8. Options: (a) the plane's resource pointer at an offset to be found in the shim's header (*unverified*, not in
this tree); (b) the last cleared target, as step 2 does; (c) the back buffer of the swap chain, once a swap chain
exists (not in this slice).

(d) Formats: only R8G8B8A8_UNORM is served. Map B8G8R8A8_UNORM (87) to a guest surface format of the presenter
(`a8r8g8b8`, if the presenter has one), or to a swizzle of `a8b8g8r8` on the presenter side? Step 2 refuses it.

(e) Command list methods: one refusal index for all of them, or one per class (draws, copies, state)? Step 2 uses
one; its text names the classes.

(f) The `xd3d12` refusal arrays were declared with 85 entries, while `xd3d12r.lisp` uses indices up to 92 and the
reset loop runs to 93: a latent out-of-bounds write, found by reading. Step 2 sizes them to 97 (the indices 93 to 95
are its own). Please confirm this is the fix you want, rather than a wider refusal table.

(h) D3D12XboxSetTextureSwizzleMode takes a resource (the generated export table says so). The reference state holds
one mode for every texture, so a title that sets two modes gets the last one for both. Options: (a) a mode per
resource, recorded at CreateCommittedResource (the layout is computed then, so the record is the resource's);
(b) keep one mode, and refuse a second, different mode by count; (c) keep step 2's state-wide mode.

(g) Machine GPU: `src/sys/xsx/machine.cmake` leaves `XSPE_MACHINE_GPUS` at its default (Vulkan, plus `sw`). Should
xsx also list `mtl` and `dx12`, so that the presenter's Metal and Direct3D 12 hosts are accepted for it? The hook
above does not depend on the answer.

## Not in this slice

Draws (`draw`, `draw-indirect`), compute (`dispatch`), copies, pipelines and root signatures, the descriptor heaps as
bindings, the texture swizzle, Map and readback. Each already has a `defdx12` body (sem*.lisp), so the next slices
lower them through the same state; the presenter's draw path is `present-draw (p g ...)`.
