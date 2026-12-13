<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/dev/usb/core: shared USB host controller core

Shared Data-Oriented USB host controller base (`:dev.usb.core`) reused by OpenHCI
(`src/dev/usb/ohci`), EHCI (`src/dev/usb/ehci`), and xHCI (`src/dev/usb/xhci`):

- **Base struct (`usb-hc`, `(:include dev)`):** common bus-master DMA memory window
  (`mem`, `mask`, `limit`, `fault`), per-frame/microframe visit budget (`visits`), and next
  boundary countdown (`frame-left`).
- **Bus-master memory accessors:** `usb-hc-set-memory`, `usb-hc-rd32`, `usb-hc-wr32`,
  `usb-hc-rd64`, `usb-hc-reg64` with bounds-checked system-error faulting.
- **Root-hub & scheduler helpers:** `usb-port-index`, `usb-hc-line`, `usb-hc-visit-p`,
  `usb-hc-to-event`, and `usb-hc-advance-loop`.
- **Standard USB protocol constants & SETUP decoders:** PID tokens, standard descriptor types,
  standard request codes, and SETUP packet field accessors.
