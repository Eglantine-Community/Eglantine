# src/lib/mii - the Mii

Package `LIB.MII` (uses `CL`, `CORE` and `LIB`). The Mii the 3DS and the Switch share, and the parts a Mii's head is
drawn from, in the static subset of [docs/lisp.md](../../../docs/lisp.md). It is not an area of every build:
`src/files.cmake` keeps its files in `XSPE_MII`, and the machines with Miis (`src/os/horizon`'s, `src/sys/ctr`) load
them after `XSPE_LIB`. Ported from ScarletNX's `src/common/utilities/mii_db.c`, `mii_model.c` and the 3DS's Mii
selector, which owe the six default Miis and the 3DS's colours to Eden's `raw_data.cpp`.

| File | Contents |
|---|---|
| `db.lisp` | ScarletNX's database of eleven Miis and the console's six default Miis, by their fields; a Mii as the Switch's `nn::mii::CharInfo` (`mii-build`) or in the 3DS's form with its CRC-16 (`mii-ctr-build`, `mii-ctr-crc`: 3dbrew's Mii, the common colours of ScarletNX's own three taken down by Eden's FromVer3 tables) |
| `model.lisp` | the parts' list (which kinds, how many, which absent, each texture's size, format and levels), every shape a parametric surface (a plush's head, hair with tails, drills and an ahoge, caps, ties, a headband, a bow, a clip, noses, the mask, the beards), its normals, texture coordinates, the budgets a part of each quality keeps within, a shape's bytes, the hair's and the facelines' transforms |
| `tex.lisp` | every texture a drawing of distance functions (eyes, brows, mouths, beards, wrinkles, makeup, glasses, a mole, mustaches, noselines, hats), encoded as BC4, BC5 or ASTC 4x4 and laid out block-linear in GOBs, a full mip chain |
| `cfl.lisp` | the 3DS's Mii data archive (0004009B00010202): CFL_Res.dat's 20 sections of meshes (the same shapes, 256 vertices at most, in fixed point) and RGBA4 textures (the same drawings, 8 to 64 a side) in its RomFS |
| `file.lisp` | the Switch's MiiModel (system data 0100000000000802): its six files (NFTR, NFSR) as the SDK reads them, each part a zlib stream (`src/lib/deflate.lisp`), the SRGB textures the Linear ones' bytes |

Held to ScarletNX's own: the textures the same bytes, the shapes but a normal's or a tangent's step. The Switch serves
the MiiModel through fsp-srv (`src/os/horizon/fs/sysdata.lisp`), the 3DS the Mii data archive through fs:USER's NCCH
archive (`src/sys/ctr/service/fs.lisp`).

Tests: `lib_mii` and `lower_lib_mii` (the 3DS's form field by field, `tests/lib/mii/db.lisp`), `lower_lib_miimodel`
(the six files against the SDK's layout, `tests/lib/mii/model.lisp`), `lower_lib_miicfl` (CFL_Res.dat read back,
`tests/lib/mii/cfl.lisp`), `horizon_mii` (mii:u), `lower_horizon_sysdata`, the `ctr_load_` tests (the Mii data archive
through fs:USER).
