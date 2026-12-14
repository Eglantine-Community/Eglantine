---
paths:
  - "tools/cost-manifest.lisp"
  - "tools/vkcost/**"
  - "src/core/cost/**"
  - "src/isa/*/cost/**"
---

# Benchmarks and cost data

- **Put new benchmarks in Amberlith when possible.** Add hardware cost probes and performance tests to
  `scarletnx/amberlith`, not as separate harnesses.
- That keeps measurements repeatable across consoles, Android and PC, and exports clean cost data back to xspe.
- Use `tools/cost-manifest.lisp` (test `cost_manifest`) to export live cost registries to `scarletnx/amberlith`.
