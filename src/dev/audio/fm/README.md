<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/dev/audio/fm: shared Yamaha FM synthesis core

Shared Data-Oriented FM synthesis primitives (`:dev.audio.fm`) reused across Yamaha OPM/OPN/OPLL/OPNB
chips (`src/dev/audio/ym2151`, `ym2203`, `ym2413`, `ym2610`):

- **Tables:** 64-entry quarter-sine (`*fm-qsin*`), 64-entry exponential attenuation (`*fm-exp64*`),
  and OPM/OPN register-slot permutation (`*fm-slot-from-reg*`).
- **Operator maths:** `fm-sin-eval`, `fm-sine`, `fm-atten`, `fm-feedback`, `fm-mul-inc`, `fm-clamp16`.
- **Envelope & key state:** `fm-key-slots`, `fm-step-op-eg` (OPM/OPN 4-state ADSR), `fm-step-phases`,
  and `fm-eval-4op-alg` (all 8 OPM/OPN 4-operator algorithms).
- **Timers (`fm-timers`):** shared OPM/OPN Timer A (10-bit) and Timer B (8-bit, /16 prescaler)
  register control, stepping, overflow flags, and IRQ predicate.
