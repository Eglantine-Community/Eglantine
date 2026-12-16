;;;; kbl.lisp - the Intel GPU model kbl: Kaby Lake GT2, the HD Graphics 620 (gen 9.5; the i3-7020U's GPU).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Coffee Lake's generation (cfl.lisp): gen 9.5, gen90.xml's commands and the Pre_Xe encoding of the EU
;;;; ([MESAINTEL] intel_device_info.c: KBL_CONFIG takes GFX9_FEATURES and GFX9_MAX_THREADS, as CFL_CONFIG
;;;; does; the rest of gen 9's facts are devinfo.lisp's). :device-id is the PCI id of the i3-7020U's GPU,
;;;; 8086:5921, which iris_pci_ids.h names kbl_gt2, "KBL GT2F", "Intel(R) HD Graphics 620" ([MESAPCI]; the id
;;;; read on popola, lspci -nn, 00:02.0). The topology is intel_device_info_kbl_gt2's: GT 2, one slice of 3
;;;; subslices of 8 EUs (24), 4 L3 banks. The GPU's clock, 300 MHz to 1 GHz (Intel's ARK for the i3-7020U,
;;;; SKU 122590; popola's sysfs gt_RPn_freq_mhz and gt_RP0_freq_mhz), is the part's, not the model's: Mesa's
;;;; table has none and nothing here reads one.

(in-package :isa.i915)

(defi915-model kbl
  :doc "Kaby Lake GT2 (gen 9.5): Intel HD Graphics 620"
  :gen 90 :eu-encoding "Pre_Xe" :device-id #x5921 :platform "KBL" :gt 2
  :num-slices 1 :num-subslices 3 :max-eus-per-subslice 8 :l3-banks 4)
