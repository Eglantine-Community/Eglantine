;;;; g4.lisp - the A64 model of Google's Tensor G4 (Pixel 9: Cortex-X4, A720, A520): ARMv9.2-A.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts read from the attached Pixel 9 (tokay), Android 17, kernel 6.1.194, on 2026-12-14:
;;;;
;;;;   AT_HWCAP  #xefffffff   fp asimd evtstrm aes pmull sha1 sha2 crc32 atomics fphp asimdhp cpuid
;;;;                          asimdrdm jscvt fcma lrcpc dcpop sha3 sm3 sm4 asimddp sha512 sve asimdfhm dit
;;;;                          uscat ilrcpc flagm ssbs paca pacg
;;;;   AT_HWCAP2 #x805ef3ff   dcpodp sve2 sveaes svepmull svebitperm svesha3 svesm4 flagm2 frint svei8mm
;;;;                          bf16 dgh bti mte afp mte3 wfxt
;;;;
;;;; The clusters (src/sys/android/arm64/sched.lisp): 0-3 Cortex-A520 at 1.95 GHz (capacity 191),
;;;; 4-6 Cortex-A720 at 2.6 GHz (741), 7 Cortex-X4 at 3.105 GHz (1024).
;;;;
;;;;   :fp16       FP16 and AdvSIMD half precision (FPHP, ASIMDHP)
;;;;   :lse        LSE atomics (ATOMICS)
;;;;   :rdm        SQRDMLAH/SQRDMLSH (ASIMDRDM)
;;;;   :jscvt      FJCVTZS (JSCVT)
;;;;   :rcpc       LDAPR (LRCPC)
;;;;   :rcpc2      LDAPUR, STLUR (ILRCPC)
;;;;   :dotprod    SDOT, UDOT (ASIMDDP)
;;;;   :flagm      CFINV, RMIF, SETF8, SETF16 (FLAGM)
;;;;   :frintts    FRINT32X/Z, FRINT64X/Z (HWCAP2 FRINT)
;;;;   :pauth      PAC*, AUT* (PACA and PACG)
;;;;   :bti        BTI landing pads (HWCAP2 BTI)
;;;;   :dgh        DC GVA/GZVA (HWCAP2 DGH)
;;;;   :bf16       BFCVT (HWCAP2 BF16)
;;;;   :sve        SVE (HWCAP SVE), :sve2 SVE2 (HWCAP2 SVE2)
;;;;   :i8mm       the 8-bit dot product (HWCAP2 I8MM): USDOT and SUDOT described
;;;;   :mte        memory tagging (HWCAP2 MTE), with tagged addresses enabled in the process
;;;;               (PR_GET_TAGGED_ADDR_CTRL = #x1: enabled, check mode none; GrapheneOS enables MTE).
;;;; The SVE policy, from the measured vector length and throughput: PR_SVE_GET_VL is 16 bytes (128 bits, 4 fp32
;;;; lanes), and SVE fp32 FMA on the X4 is about 55 GFLOP/s against NEON's 59.5 (about 1.0x). SVE here buys
;;;; predication and ISA coverage, not wider vectors: prefer NEON and i8mm for throughput, and use SVE where a
;;;; predicate, a gather/scatter or an instruction NEON lacks is what pays.

(in-package :isa.a64)

(defmodel g4 :family a64 :isa a64
  :doc "Tensor G4 (Pixel 9): ARMv9.2-A, FP16, LSE, RDM, DotProd, FlagM, PAuth, BTI, SVE2 at 128-bit VL, i8mm, BF16, MTE"
  :features (:fp16 :lse :rdm :jscvt :rcpc :rcpc2 :dotprod :flagm :frintts :pauth :bti :dgh :bf16
                  :sve :sve2 :i8mm :mte)
  :hwcap #xefffffff
  :hwcap2 #x805ef3ff
  :sve-vl 16
  :tagged-addr #x1
  ;; the EL1 state the HLE OS owns, which EL0 cannot see (mte.lisp): allocation tag access is
  ;; enabled (SCTLR/HCR/SCR and PSTATE.TCO allow it), no tag is excluded, and GCR_EL1.RRND is 1
  ;; (random tags; RGSR_EL1 is never read)
  :mte-access t
  :gcr-exclude 0
  :gcr-rrnd t)
