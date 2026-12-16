;;;; reglanes.lisp - the register families and lanes the descriptions' views give (REGS-FAMILY, REGS-LANES).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The alias facts are the DEFREGS views (src/core/regs.lisp): x86's ymm (:join xmm ymmh) and zmm (:join xmm
;;;; ymmh zmmh), mm (:alias st 0); A64's q, d, s, h and b (:alias vreg 0). From them alone, this prints where a
;;;; value of 128 bits can live on each host, and which register and lane names each place, then the places of
;;;; other widths by count. Checked against the manuals:
;;;;
;;;;   x86-64 ([SDM] Vol. 1, 14.1.1 and 15.1), with AVX-512 (hostall.lisp's model has every feature): ZMMn is
;;;;   YMMn in bits 255-0 and ZMMHn above; YMMn is XMMn in bits 127-0 and YMMHn above; 32 of each. MMn is bits
;;;;   63-0 of the x87's Rn (Vol. 1, 9.5.1).
;;;;   A64 (Arm ARM A1.4, C1.2.5): Qn, Dn, Sn, Hn and Bn are the low 128, 64, 32, 16 and 8 bits of Vn; 32 of each.

(in-package :core)

(defvar *rl-bad* 0)

(defun rl-check (what got want)
  (if (equal got want)
      (format t "~A: ~S~%" what got)
      (progn (incf *rl-bad*) (format t "~A: ~S, MISMATCH: the manual gives ~S~%" what got want))))

(defun rl-names (names)
  "NAMES as keywords, so that the output does not show their package"
  (mapcar (lambda (s) (intern (symbol-name s) :keyword)) names))

(defun rl-place (p)
  "a place of REGS-LANES as one line: its slots, then each (name n lane) as NAMEn.lane"
  (format nil "~S:~{ ~A~}" (first p)
          (mapcar (lambda (e) (format nil "~A~@[~D~].~D" (symbol-name (first e)) (second e) (third e))) (rest p))))

(defun rl-named (p name n lane)
  "does place P list register N of NAME at LANE?"
  (and (find-if (lambda (e) (and (same-name-p (first e) name) (eql (second e) n) (eql (third e) lane))) (rest p)) t))

(defun rl-where (key file width name n lane)
  "the slots of the place of KEY's FILE family of WIDTH bits that NAME's register N names at LANE"
  (first (find-if (lambda (p) (rl-named p name n lane)) (regs-lanes key file width))))

(defun rl-table (key file width)
  (let ((places (regs-lanes key file width)))
    (format t "~&~A ~A, ~D-bit places: ~D~%" (symbol-name key) (symbol-name file) width (length places))
    (dolist (p places) (format t "  ~A~%" (rl-place p)))))

(defun rl-count (key file width)
  (format t "~&~A ~A, ~D-bit places: ~D~%" (symbol-name key) (symbol-name file) width
          (length (regs-lanes key file width))))

;; ---- x86-64 with AVX-512 ----------------------------------------------------------------------------------
(defparameter *rl-x86* 'isa.x86::x86)
(rl-check "x86 family of xmm" (rl-names (regs-family *rl-x86* 'isa.x86::xmm)) '(:xmm :ymmh :zmmh :ymm :zmm))
(rl-check "x86 family of zmm" (rl-names (regs-family *rl-x86* 'isa.x86::zmm)) '(:xmm :ymmh :zmmh :ymm :zmm))
(rl-check "x86 family of mm" (rl-names (regs-family *rl-x86* 'isa.x86::mm)) '(:st :mm))
(rl-check "x86 family of gpr" (rl-names (regs-family *rl-x86* 'isa.x86::gpr)) '(:gpr))
;; units (rec_slots): xmm 16-47, ymmh 48-79, zmmh 80-111, st 125-132; A64 vreg 33-64
(rl-check "x86 128 bits, xmm5 lane 0" (rl-where *rl-x86* 'isa.x86::xmm 128 'isa.x86::xmm 5 0) '((21 0 128)))
(rl-check "x86 128 bits, ymm5 lane 1" (rl-where *rl-x86* 'isa.x86::xmm 128 'isa.x86::ymm 5 1) '((53 0 128)))
(rl-check "x86 128 bits, zmm5 lane 1" (rl-where *rl-x86* 'isa.x86::xmm 128 'isa.x86::zmm 5 1) '((53 0 128)))
(rl-check "x86 128 bits, zmm5 lane 2" (rl-where *rl-x86* 'isa.x86::xmm 128 'isa.x86::zmm 5 2) '((85 0 128)))
(rl-check "x86 128 bits, zmm31 lane 3" (rl-where *rl-x86* 'isa.x86::xmm 128 'isa.x86::zmm 31 3) '((111 128 128)))
(rl-check "x86 256 bits, ymm5" (rl-where *rl-x86* 'isa.x86::xmm 256 'isa.x86::ymm 5 0) '((21 0 128) (53 0 128)))
(rl-check "x86 256 bits, zmm5 lane 1" (rl-where *rl-x86* 'isa.x86::xmm 256 'isa.x86::zmm 5 1) '((85 0 256)))
(rl-check "x86 64 bits, mm3" (rl-where *rl-x86* 'isa.x86::mm 64 'isa.x86::mm 3 0) '((128 0 64)))
(rl-check "x86 128-bit places: 4 in each of 32 zmm" (length (regs-lanes *rl-x86* 'isa.x86::xmm 128)) 128)
(rl-table *rl-x86* 'isa.x86::xmm 128)
(rl-count *rl-x86* 'isa.x86::xmm 512)
(rl-count *rl-x86* 'isa.x86::xmm 256)
(rl-count *rl-x86* 'isa.x86::xmm 64)
(rl-count *rl-x86* 'isa.x86::xmm 32)
;; st is 80 bits, which 64 does not divide: only mm's lane
(rl-table *rl-x86* 'isa.x86::mm 64)

;; ---- A64 --------------------------------------------------------------------------------------------------
(defparameter *rl-a64* 'isa.a64::a64)
(rl-check "a64 family of vreg" (rl-names (regs-family *rl-a64* 'isa.a64::vreg)) '(:vreg :q :d :s :h :b))
(rl-check "a64 family of d" (rl-names (regs-family *rl-a64* 'isa.a64::d)) '(:vreg :q :d :s :h :b))
(rl-check "a64 128 bits, q7" (rl-where *rl-a64* 'isa.a64::vreg 128 'isa.a64::q 7 0) '((40 0 128)))
(rl-check "a64 64 bits, d7" (rl-where *rl-a64* 'isa.a64::vreg 64 'isa.a64::d 7 0) '((40 0 64)))
(rl-check "a64 64 bits, v7 lane 1" (rl-where *rl-a64* 'isa.a64::vreg 64 'isa.a64::vreg 7 1) '((40 64 64)))
(rl-table *rl-a64* 'isa.a64::vreg 128)
(rl-table *rl-a64* 'isa.a64::vreg 64)
(rl-count *rl-a64* 'isa.a64::vreg 32)
(rl-count *rl-a64* 'isa.a64::vreg 8)

(format t "~&mismatches: ~D~%" *rl-bad*)
