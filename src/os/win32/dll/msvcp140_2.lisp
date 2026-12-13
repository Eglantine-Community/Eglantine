;;;; msvcp140_2.lisp - msvcp140_2.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msvcp140_2/msvcp140_2.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msvcp140_2.dll" :path "C:\\Windows\\System32\\msvcp140_2.dll")

;;; STUBS (tools/winspec): 44. A stub says its name at its first call and returns 0.
(defwin32-stub "__std_smf_assoc_laguerre")
(defwin32-stub "__std_smf_assoc_laguerref")
(defwin32-stub "__std_smf_assoc_legendre")
(defwin32-stub "__std_smf_assoc_legendref")
(defwin32-stub "__std_smf_beta")
(defwin32-stub "__std_smf_betaf")
(defwin32-stub "__std_smf_comp_ellint_1")
(defwin32-stub "__std_smf_comp_ellint_1f")
(defwin32-stub "__std_smf_comp_ellint_2")
(defwin32-stub "__std_smf_comp_ellint_2f")
(defwin32-stub "__std_smf_comp_ellint_3")
(defwin32-stub "__std_smf_comp_ellint_3f")
(defwin32-stub "__std_smf_cyl_bessel_i")
(defwin32-stub "__std_smf_cyl_bessel_if")
(defwin32-stub "__std_smf_cyl_bessel_j")
(defwin32-stub "__std_smf_cyl_bessel_jf")
(defwin32-stub "__std_smf_cyl_bessel_k")
(defwin32-stub "__std_smf_cyl_bessel_kf")
(defwin32-stub "__std_smf_cyl_neumann")
(defwin32-stub "__std_smf_cyl_neumannf")
(defwin32-stub "__std_smf_ellint_1")
(defwin32-stub "__std_smf_ellint_1f")
(defwin32-stub "__std_smf_ellint_2")
(defwin32-stub "__std_smf_ellint_2f")
(defwin32-stub "__std_smf_ellint_3")
(defwin32-stub "__std_smf_ellint_3f")
(defwin32-stub "__std_smf_expint")
(defwin32-stub "__std_smf_expintf")
(defwin32-stub "__std_smf_hermite")
(defwin32-stub "__std_smf_hermitef")
(defwin32-stdcall "__std_smf_hypot3" :ret :f64 :args ((x :f64) (y :f64) (z :f64)) :win-ret win-double :win-args (win-double win-double win-double))
(defwin32-stdcall "__std_smf_hypot3f" :ret :f32 :args ((x :f32) (y :f32) (z :f32)) :win-ret win-float :win-args (win-float win-float win-float))
(defwin32-stub "__std_smf_laguerre")
(defwin32-stub "__std_smf_laguerref")
(defwin32-stub "__std_smf_legendre")
(defwin32-stub "__std_smf_legendref")
(defwin32-stub "__std_smf_riemann_zeta")
(defwin32-stub "__std_smf_riemann_zetaf")
(defwin32-stub "__std_smf_sph_bessel")
(defwin32-stub "__std_smf_sph_besself")
(defwin32-stub "__std_smf_sph_legendre")
(defwin32-stub "__std_smf_sph_legendref")
(defwin32-stub "__std_smf_sph_neumann")
(defwin32-stub "__std_smf_sph_neumannf")
