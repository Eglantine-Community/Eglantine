;;;; format.lisp - Direct3D 8's surface and vertex formats, as the core's canonical formats.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A D3DFORMAT is a word of fields, most significant first [MINGW-D3D8] d3d8types.h; in memory the word is
;;;; little-endian (the host's): A8R8G8B8's bytes are B G R A. Codes: #x1D000 + the D3DFORMAT value
;;;; (docs/texfmt.md, "Guest code bases": a host format below #x10000 is a VkFormat's, and D3DFORMAT's small
;;;; numbers are other VkFormats'). The vertex elements a flexible vertex format (FVF) names are at #x1D100:
;;;; D3DFVF_XYZRHW's four floats, D3DFVF_DIFFUSE's D3DCOLOR (an A8R8G8B8 word), a texture coordinate's two floats.
;;;;
;;;; Which of them a device takes as a render target is the device's (CheckDeviceFormat): the D600's 855GM
;;;; takes all five (tests/hostisa/d3d8clip.c, 2026-12-14).

(in-package :hostisa.d3d8)

(defconstant +d3d8-format-base+ #x1D000)

(defmacro d3d8-format-code (d3dfmt)
  "the canonical code of D3DFORMAT value D3DFMT"
  `(+ +d3d8-format-base+ ,d3dfmt))

(deftexfmt d3d8-a8r8g8b8 (:code #x1D015 :usage (:color :texture) :props (:endian :little))
  (32 (a 8 unorm) (r 8 unorm) (g 8 unorm) (b 8 unorm)))
(deftexfmt d3d8-x8r8g8b8 (:code #x1D016 :usage (:color :texture) :props (:endian :little))
  (32 (x 8 unorm) (r 8 unorm) (g 8 unorm) (b 8 unorm)))
(deftexfmt d3d8-r5g6b5 (:code #x1D017 :usage (:color :texture) :props (:endian :little))
  (16 (r 5 unorm) (g 6 unorm) (b 5 unorm)))
(deftexfmt d3d8-x1r5g5b5 (:code #x1D018 :usage (:color :texture) :props (:endian :little))
  (16 (x 1 unorm) (r 5 unorm) (g 5 unorm) (b 5 unorm)))
(deftexfmt d3d8-a1r5g5b5 (:code #x1D019 :usage (:color :texture) :props (:endian :little))
  (16 (a 1 unorm) (r 5 unorm) (g 5 unorm) (b 5 unorm)))

;; the FVF's elements
(deftexfmt d3d8-vtx-xyzrhw (:code #x1D100 :usage (:vertex) :props (:endian :little)
                            :channels (x y z w))
  (32 (x 32 sfloat)) (32 (y 32 sfloat)) (32 (z 32 sfloat)) (32 (w 32 sfloat)))
(deftexfmt d3d8-vtx-color (:code #x1D101 :usage (:vertex) :props (:endian :little))
  (32 (a 8 unorm) (r 8 unorm) (g 8 unorm) (b 8 unorm)))
(deftexfmt d3d8-vtx-uv (:code #x1D102 :usage (:vertex) :props (:endian :little) :channels (x y 0 1))
  (32 (x 32 sfloat)) (32 (y 32 sfloat)))
