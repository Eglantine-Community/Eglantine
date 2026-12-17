#!/bin/sh
# kitrun.sh KIT [FRAMES] - a kit's frame schedule measured (docs/hostisa.md, "Measured in kits"): an NROM image whose
# program turns the PPU's rendering on and spins (the NES draws a frame of its own every 1/60 s), run on an Xvfb of
# its own (tests/window/xvfb.sh: from :90 up, never the desktop's) with --frame-stats 2, the table on and off
# (--frame-table 0: pace-wait and the display thread). Vulkan on lavapipe alone (VK_DRIVER_FILES). Scratch in
# ~/.cache/cmdisa2/kitrun.
# SPDX-License-Identifier: GPL-3.0-or-later
kit=${1:?kitrun.sh KIT [FRAMES]}
frames=${2:-600}
src=$(cd "$(dirname "$0")/../.." && pwd)
out=$HOME/.cache/cmdisa2/kitrun
mkdir -p "$out"
python3 - "$out/spin.nes" <<'EOF'
import sys
prog = bytes([0x78, 0xD8, 0xA9, 0x1E, 0x8D, 0x01, 0x20, 0x4C, 0x07, 0x80])  # SEI CLD LDA #$1E STA $2001 JMP $8007
prg = bytearray(16384)
prg[:len(prog)] = prog
for at, to in ((0x3FFA, 0x8007), (0x3FFC, 0x8000), (0x3FFE, 0x8007)):
    prg[at], prg[at + 1] = to & 0xFF, to >> 8
chr_ = bytes((i * 37) & 0xFF for i in range(8192))
open(sys.argv[1], "wb").write(b"NES\x1a" + bytes([1, 1, 0, 0]) + bytes(8) + bytes(prg) + chr_)
EOF
icd=/usr/local/share/vulkan/icd.d/lvp_icd.x86_64.json
for table in 0 1; do
	echo "== --frame-table $table"
	VK_DRIVER_FILES=$icd VK_ICD_FILENAMES=$icd \
		"$src/tests/window/xvfb.sh" "$out/x$table" "$kit" --frame-table "$table" --frame-stats 2 --frames "$frames" \
		"$out/spin.nes" 2>&1 |
		grep -E "^(frame|present|run: paced)"
done
