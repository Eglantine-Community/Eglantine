#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# make.sh - the JPEG corpus of the i915 MFX back end's tests (tests/media/mfxjpeg.c, media_mfxcs; docs/media.md,
# "The i915 MFX back end"): FFmpeg's lavfi test patterns, nothing of a game, coded by libjpeg-turbo's cjpeg. Made
# 2026-12-16 with FFmpeg 8.1.3 and libjpeg-turbo 3.1.4.1. Run in this folder to make them again (the bytes may
# differ with other versions; the tests compare the MFX decode with libavcodec's on the same bytes).
#   y420 y422 y444 y411 y440   one interleaved scan, the MCU structures YUV420 (2x2 1x1 1x1), YUV422H_2Y (2x1),
#                              YUV444 (1x1), YUV411 (4x1), YUV422V_2Y (1x2); 250x142: partial MCUs right and down
#   y422h4y y422v4y            YUV422H_4Y (2x2 1x2 1x2), YUV422V_4Y (2x2 2x1 2x1)
#   grey                       one component, 250x142
#   restart restart_grey       restart markers every 3 MCUs (4:2:0), every 5 blocks (grey); 250x142
#   optimize q100              Huffman tables of the picture's own (-optimize), 320x240; quality 100 (every
#                              quantisation element 1), 4:4:4, 176x144
#   scans                      a scan for each component (sequential, not interleaved), 4:2:0, 250x142
#   hd720                      1280x720, 4:2:0 (the timing's)
#   swapped                    y420 with its tables' destinations swapped (0 and 1 of DQT, DHT and the headers'
#                              selectors): Y's tables are 1, Cb's and Cr's 0 (the engine's tables are a component's)
#   Refused, each by name: progressive (SOF2), arithmetic (SOF9), p12 (12-bit samples), partial (a scan of Y,
#   then one of Cb and Cr together)
set -e
src() { ffmpeg -hide_banner -loglevel error -y -f lavfi -i "$1=size=$2:rate=30" -frames:v 1 -pix_fmt rgb24 "$3"; }
src testsrc2 250x142 /tmp/mfxjpeg-a.ppm
src testsrc 320x240 /tmp/mfxjpeg-b.ppm
src testsrc2 176x144 /tmp/mfxjpeg-c.ppm
src testsrc2 1280x720 /tmp/mfxjpeg-d.ppm
c() { out=$1; shift; cjpeg -outfile "$out.jpg" "$@"; }
c y420 -quality 85 -sample 2x2 /tmp/mfxjpeg-a.ppm
c y422 -quality 85 -sample 2x1 /tmp/mfxjpeg-a.ppm
c y444 -quality 85 -sample 1x1 /tmp/mfxjpeg-a.ppm
c y411 -quality 85 -sample 4x1 /tmp/mfxjpeg-a.ppm
c y440 -quality 85 -sample 1x2 /tmp/mfxjpeg-a.ppm
c y422h4y -quality 85 -sample 2x2,1x2,1x2 /tmp/mfxjpeg-a.ppm
c y422v4y -quality 85 -sample 2x2,2x1,2x1 /tmp/mfxjpeg-a.ppm
c grey -quality 85 -grayscale /tmp/mfxjpeg-a.ppm
c restart -quality 85 -sample 2x2 -restart 3B /tmp/mfxjpeg-a.ppm
c restart_grey -quality 85 -grayscale -restart 5B /tmp/mfxjpeg-a.ppm
c optimize -quality 90 -sample 2x2 -optimize /tmp/mfxjpeg-b.ppm
c q100 -quality 100 -sample 1x1 /tmp/mfxjpeg-c.ppm
printf '0;\n1;\n2;\n' > /tmp/mfxjpeg-scans.txt
c scans -quality 85 -sample 2x2 -scans /tmp/mfxjpeg-scans.txt /tmp/mfxjpeg-a.ppm
c hd720 -quality 85 -sample 2x2 /tmp/mfxjpeg-d.ppm
python3 -I -c '
import sys
d = bytearray(open(sys.argv[1], "rb").read())
i = 2
while i + 4 <= len(d) and d[i] == 0xFF and d[i + 1] != 0xDA:
    code, n = d[i + 1], d[i + 2] << 8 | d[i + 3]
    j, end = i + 4, i + 2 + n
    if code == 0xDB:                          # DQT: Pq Tq, 64 elements
        while j < end:
            d[j] ^= 1; j += 1 + 64 * (1 + (d[j] >> 4))
    elif code == 0xC4:                        # DHT: Tc Th, 16 counts, the values
        while j < end:
            d[j] ^= 1; j += 17 + sum(d[j + 1:j + 17])
    elif code == 0xC0:                        # SOF0: each component C, H V, Tq
        for k in range(d[i + 9]):
            d[i + 12 + 3 * k] ^= 1
    i = end
for k in range(d[i + 4]):                     # SOS: each component Cs, Td Ta
    d[i + 6 + 2 * k] ^= 0x11
open(sys.argv[2], "wb").write(d)
' y420.jpg swapped.jpg
c progressive -quality 85 -sample 2x2 -progressive /tmp/mfxjpeg-c.ppm
c arithmetic -quality 85 -sample 2x2 -arithmetic /tmp/mfxjpeg-c.ppm
c p12 -quality 85 -sample 2x2 -precision 12 /tmp/mfxjpeg-c.ppm
printf '0;\n1,2;\n' > /tmp/mfxjpeg-scans.txt
c partial -quality 85 -sample 2x2 -scans /tmp/mfxjpeg-scans.txt /tmp/mfxjpeg-c.ppm
rm -f /tmp/mfxjpeg-a.ppm /tmp/mfxjpeg-b.ppm /tmp/mfxjpeg-c.ppm /tmp/mfxjpeg-d.ppm /tmp/mfxjpeg-scans.txt
