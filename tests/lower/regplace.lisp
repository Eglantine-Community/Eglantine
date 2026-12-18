;;;; regplace.lisp - Lowered C99 test for the zero-allocation table-driven register-placement
;;;; chooser (RP-RT-CHOOSE, RP-RT-SHARED-COST, RP-RT-TOTAL-COST, DEFINE-REGPLACE-RT-TABLE in
;;;; src/core/regplace.lisp). Compiled via ctil --emit to native C99 and executed directly.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :core)

(define-regplace-rt-table init-rt-vec256
  (make-host-file-model
   :name :vec256-rt
   :files (list (make-regfile-spec
                 :name :vec :width 128
                 :regs '(:v0 :v1 :v2 :v3 :v4 :v5 :v6 :v7 :v8 :v9 :v10 :v11 :v12 :v13 :v14 :v15)
                 :roles '((:vec . 0) (:vec-write . 0) (:call . 662) (:upper-clobber . 0)))
                (make-regfile-spec
                 :name :park :width 128
                 :regs '(:p0 :p1 :p2 :p3 :p4 :p5 :p6 :p7 :p8 :p9 :p10 :p11 :p12 :p13 :p14 :p15)
                 :roles '((:call . 2670) (:upper-clobber . 2670))))
   :moves '((:park :vec 1004) (:vec :park 1004))
   :spill-cost 662
   :spill-roles '((:call . 0) (:upper-clobber . 0))
   :unit-shares '((:lane0 (:vec) :units 16 :tiers ((:park 1 ((:vec . 331))))))
   :pair-costs '((:fuse-add :vec :park 331) (:fuse-add :park :vec 331)
                 (:fuse-add :vec :vec 662) (:fuse-add :vec :spill 1324) (:fuse-add :spill :vec 1324)
                 (:fuse-add :spill :spill 1986) (:fuse-add :park :park 1335)
                 (:fuse-add :park :spill 1997) (:fuse-add :spill :park 1997)
                 (:fuse-mul :vec :park 1010) (:fuse-mul :park :vec 1010)
                 (:fuse-mul :vec :vec 2014) (:fuse-mul :vec :spill 2676) (:fuse-mul :spill :vec 2676)
                 (:fuse-mul :spill :spill 3338) (:fuse-mul :park :park 2014)
                 (:fuse-mul :park :spill 3680) (:fuse-mul :spill :park 3680)))
  (:vec :vec-write :call :upper-clobber)
  (:fuse-add :fuse-mul))

;; Role indices: 0=:vec, 1=:vec-write, 2=:call, 3=:upper-clobber
;; Pair-role indices: 0=:fuse-add, 1=:fuse-mul
;; File indices: 0=:vec, 1=:park, 2=:spill

(defun show-case (label cost n)
  (declare (type string label) (type u32 cost) (type u8 n))
  (host-write-string label)
  (host-write-string ": cost=")
  (host-write-udec cost)
  (host-write-string " shared=")
  (host-write-udec (rp-rt-shared-cost))
  (host-write-string " files=")
  (dotimes (i n)
    (when (> i 0) (host-write-string ","))
    (host-write-udec (aref *rp-assign* i)))
  (host-newline))

(define-entry main "main" ()
  (init-rt-vec256)

  ;; 1. 2-way add fusion under spill pressure (1 free :vec), w=1 -> spills (1986)
  (rp-rt-reset-block 2)
  (setf (aref *rp-cap* 0) 1
        (aref *rp-uses* (+ (* 0 8) 1)) 1 (aref *rp-writes* 0) 1
        (aref *rp-uses* (+ (* 1 8) 1)) 1 (aref *rp-writes* 1) 1
        (aref *rp-pair-role* 0) 0 (aref *rp-pair-a* 0) 0 (aref *rp-pair-b* 0) 1 (aref *rp-pair-w* 0) 1
        *rp-npairs* 1)
  (show-case "fuse-add-w1" (rp-rt-choose) 2)

  ;; 2. 2-way add fusion under spill pressure (1 free :vec), w=2 -> packs & fuses (3001, shared=331)
  (setf (aref *rp-pair-w* 0) 2)
  (show-case "fuse-add-w2" (rp-rt-choose) 2)

  ;; 3. Same w=2 across :call -> flips back to spill (3972, shared=0)
  (setf (aref *rp-uses* (+ (* 0 8) 2)) 1
        (aref *rp-uses* (+ (* 1 8) 2)) 1)
  (show-case "fuse-add-w2-call" (rp-rt-choose) 2)

  ;; 4. Same w=2 across :upper-clobber -> flips back to spill (3310, shared=0)
  (setf (aref *rp-uses* (+ (* 0 8) 2)) 0
        (aref *rp-uses* (+ (* 1 8) 2)) 0
        (aref *rp-uses* (+ (* 0 8) 3)) 1
        (aref *rp-uses* (+ (* 1 8) 3)) 1)
  (show-case "fuse-add-w2-upper-clobber" (rp-rt-choose) 2)

  ;; 5. 2-way mul fusion with 2 free :vec (zero spill pressure), w=2 -> stays unfused (4028)
  (rp-rt-reset-block 2)
  (setf (aref *rp-cap* 0) 2
        (aref *rp-uses* (+ (* 0 8) 1)) 1 (aref *rp-writes* 0) 1
        (aref *rp-uses* (+ (* 1 8) 1)) 1 (aref *rp-writes* 1) 1
        (aref *rp-pair-role* 0) 1 (aref *rp-pair-a* 0) 0 (aref *rp-pair-b* 0) 1 (aref *rp-pair-w* 0) 2
        *rp-npairs* 1)
  (show-case "fuse-mul-w2" (rp-rt-choose) 2)

  ;; 6. 2-way mul fusion with 2 free :vec, w=3 -> packs & fuses (5369, shared=331)
  (setf (aref *rp-pair-w* 0) 3)
  (show-case "fuse-mul-w3" (rp-rt-choose) 2)

  ;; 7. 17 written temps on 16 shared units (high spill 5000) -> pigeonhole lane-0 write (2339, shared=331)
  (setf (aref *rp-role-cost* (+ (* 2 8) 1)) 5000)
  (rp-rt-reset-block 17)
  (dotimes (i 17)
    (setf (aref *rp-uses* (+ (* i 8) 1)) 1
          (aref *rp-writes* i) 1))
  (let ((c (rp-rt-choose)))
    (declare (type u32 c))
    (host-write-string "pigeonhole-17: cost=")
    (host-write-udec c)
    (host-write-string " shared=")
    (host-write-udec (rp-rt-shared-cost))
    (host-newline)))
