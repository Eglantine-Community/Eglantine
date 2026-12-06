# VTX-HLE cache trials

Compare pipeline stalls without deleting or temporarily renaming a live profile's cache. These
trials control two independent *application files*: the VTX-HLE portable recipe file and the
opaque Vulkan driver-cache file. They do not measure cache hits or flush an independent
vendor-managed disk cache.

From the Eglantine checkout, create an existing parent directory once (for example,
`cache-tests`), then use a different, nonexistent output path for every run:

```sh
python3 -I tools/nx2/vtx_hle_cache_trials.py --mode cold --output cache-tests/cold-01
python3 -I tools/nx2/vtx_hle_cache_trials.py --mode recipe-only --output cache-tests/recipe-01 \
    --recipe /path/to/nvn_pipelines.k0123456789abcdef.bin
python3 -I tools/nx2/vtx_hle_cache_trials.py --mode driver-file-only --output cache-tests/driver-01 \
    --driver-file /path/to/nvn_pipelines.vkcache
python3 -I tools/nx2/vtx_hle_cache_trials.py --mode both --output cache-tests/both-01 \
    --recipe /path/to/nvn_pipelines.k0123456789abcdef.bin \
    --driver-file /path/to/nvn_pipelines.vkcache
```

With no command, these only prepare directories. Set the environment overrides listed in
`trial.json` in your foreground emulator or in your normal bounded lab runner. To make the trial
tool run a foreground executable itself, append `--timeout-seconds 120 -- /path/to/eden-cli`
and the executable's usual arguments. The launch uses its original working directory and
does not use a shell. Do not pass a wrapper that detaches the emulator; use the lab runner's
own bounded launcher instead. A timeout may interrupt shutdown and cache writes, so schedule a
normal exit before it. On Windows, pass the foreground `.exe` directly.

`trial.json` records the requested mode, copied file hashes, environment override, and optional
process result. A foreground launch writes combined output to `child.log`. Neither artifact
proves the settings accepted a seed. Before using a run in an A/B, verify in the emulator log:

- VTX-HLE is active; disk shader cache is on, shader refresh is off, and the pipeline cache
  directory is the trial's `nvn-cache` directory.
- The portable seed's key matches this title, host profile, and binary. The driver seed is from
  the same device and compatible driver. Copy seeds from a completed run, not an active writer.
- The opaque driver-file setting is on for that arm. Mario Kart World on NVIDIA starts with an
  empty driver cache for warm-start rendering compatibility. Use another configuration for the
  driver-file arm.
- Match title version, route, settings and driver. If using the optional
  `--disable-mesa-disk-cache`, use it in both arms. That switch is documented for
  [Mesa's own disk shader cache](https://docs.mesa3d.org/envvars.html#envvar-MESA_SHADER_CACHE_DISABLE)
  and is not a vendor-wide cold-cache guarantee.

Keep the seeds separate from mutable trial outputs. This tool isolates the VTX-HLE cache
location only, not save data, settings, debug logs or other emulator profile writes.
