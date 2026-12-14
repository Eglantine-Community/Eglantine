---
paths:
  - "src/os/horizon/**"
  - "src/sys/nx/**"
  - "src/sys/ounce/**"
---

# Horizon port rules (`nx` and `ounce`)

- **Port `nx` and `ounce` in batches from ScarletNX (`UNVERIFIED`).** Port changes for `nx` and `ounce` from earlier
  commits of ScarletNX (see the `xspe-port-scarletnx` skill).
- Mark each ported part `UNVERIFIED` until a run tests it.
- Port related items in large batches, as done for `sm53` and `sm86`. Build and test once after a batch to save time
  and reach a boot sooner.
- Keep host GPU and CPU details in `src/present/`, `src/isel/` and `src/hostisa/`, never in `src/sys/`
  (`tools/ci/check-sys.py`).
