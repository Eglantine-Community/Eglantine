;;;; lowerwide.lisp - forms whose temporaries are wider than 64 bits, lowered to C and run: PMOVZXBW, PMOVSXBW,
;;;; PACKUSDW, PUNPCKLBW, VPMOVZXBW ymm, GF2P8AFFINEQB, VPMOVM2B and EVEX.128 VPERMILPS, each on a register whose
;;;; bytes all differ; and IMUL r/m64, whose 128-bit TMP_XP holds a signed product (a negative one trapped,
;;;; "value out of range", when sdmgen declared it unsigned-byte 128).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; ctil grows a local's type at each assignment and freezes it at its storage class after a few: a TEMP
;;;; built by DPBs of 16 bits froze at 64, and the DPB at bit 64 trapped ("value out of unsigned range") in
;;;; the lowered program alone, where the evaluator gave the right value. Each form's temporary is declared
;;;; at its width (sdmgen, gfni.lisp, avx512mask.lisp); this test prints each result, lowered (the golden
;;;; holds the values ctil's evaluator gives).

(in-package :isa.x86)

(defvar *t-cpu* (make-x86))
(declaim (type x86 *t-cpu*))

(defun t-hex128 (v)
  (declare (type (unsigned-byte 128) v))
  (host-write-hex (ldb (byte 64 64) v) 16) (host-write-hex (ldb (byte 64 0) v) 16))

(defun t-show (what)
  "WHAT, then ymm0's high half and xmm0 in hex"
  (host-write-string what) (host-write-string " ")
  (t-hex128 (aref (x86-ymmh *t-cpu*) 0)) (host-write-string ":") (t-hex128 (aref (x86-xmm *t-cpu*) 0))
  (host-newline))

(defun t-fill ()
  "xmm1 the bytes 0x80..0x8F, xmm2 0x10..0x1F; xmm0 and ymm0's high half all ones"
  (setf (aref (x86-xmm *t-cpu*) 1) #x8F8E8D8C8B8A89888786858483828180
        (aref (x86-xmm *t-cpu*) 2) #x1F1E1D1C1B1A19181716151413121110
        (aref (x86-xmm *t-cpu*) 0) #xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF
        (aref (x86-ymmh *t-cpu*) 0) #xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF))

(defun t-imul (what rax src)
  "IMUL r/m64 of RAX by SRC (in rcx): WHAT, then rdx:rax and CF"
  (declare (type u64 rax src))
  (setf (aref (x86-gprs *t-cpu*) 0) rax (aref (x86-gprs *t-cpu*) 1) src (aref (x86-gprs *t-cpu*) 2) 0)
  (x86/imul.r/m64 *t-cpu* 1)
  (host-write-string what) (host-write-string " ")
  (host-write-hex (aref (x86-gprs *t-cpu*) 2) 16) (host-write-string ":")
  (host-write-hex (aref (x86-gprs *t-cpu*) 0) 16) (host-write-string " cf ")
  (host-write-dec (ldb (byte 1 0) (x86-rflags *t-cpu*)))
  (host-newline))

(define-entry main "main" ()
  (t-fill) (x86/pmovzxbw.xmm.xmm/m64 *t-cpu* 0 1) (t-show "pmovzxbw")
  (t-fill) (x86/pmovsxbw.xmm.xmm/m64 *t-cpu* 0 1) (t-show "pmovsxbw")
  (t-fill) (setf (aref (x86-xmm *t-cpu*) 0) #x00000001000080000000FFFF00010000)
  (x86/packusdw.xmm.xmm/m128 *t-cpu* 0 2) (t-show "packusdw")
  (t-fill) (x86/punpcklbw.xmm.xmm/m128 *t-cpu* 1 2) (setf (aref (x86-xmm *t-cpu*) 0) (aref (x86-xmm *t-cpu*) 1))
  (t-show "punpcklbw")
  (t-fill) (x86/vpmovzxbw.ymm.xmm/m128 *t-cpu* 0 1) (t-show "vpmovzxbw ymm")
  (t-fill) (x86/gf2p8affineqb.xmm.xmm/m128.imm8 *t-cpu* 0 2 #x63) (t-show "gf2p8affineqb")
  (t-fill) (setf (aref (x86-k *t-cpu*) 1) #xA55A) (x86/vpmovm2b.xmm.k *t-cpu* 0 1) (t-show "vpmovm2b k1")
  ;; a form whose page's temporary is 512 bits (TMP_DEST[511:0]), wider than ctil stores: left undeclared
  (t-fill) (x86/vpermilps.xmm.xmm/m128.imm8~2 *t-cpu* 0 1 #x1B) (t-show "vpermilps imm 1B (EVEX.128)")
  ;; IMUL r/m64: -1 * 3 = -3 (fits, CF 0); -2^63 * 2 = -2^64 (does not fit, CF 1); 2^62 * 4 = 2^64 (CF 1)
  (t-imul "imul -1*3" #xFFFFFFFFFFFFFFFF 3)
  (t-imul "imul -2^63*2" #x8000000000000000 2)
  (t-imul "imul 2^62*4" #x4000000000000000 4)
  nil)
#-ctil (main)
