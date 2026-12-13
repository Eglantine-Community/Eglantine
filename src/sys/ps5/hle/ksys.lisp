;;;; ksys.lisp - libkernel's sysconf, sysctl and the system's versions on the PS5.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; sysconf answers as the console's libkernel (FreeBSD's _SC_ numbers): its own values (ARG_MAX,
;;;; CLK_TCK 128, the page 16 KiB, IOV_MAX 1024, the processors 7, the physical pages of 16 GiB, the
;;;; limits of kproc.lisp) and the POSIX constants of its table; another name EINVAL. sysctl knows
;;;; kern.ostype, osrelease, osrevision, version, argmax, hostname, ngroups, boottime (the guest's
;;;; clock starts at 0), osreldate, arandom, sdk_version, rng_pseudo; vm.loadavg (all 0, fscale 2048);
;;;; hw.machine, model, ncpu, physmem, pagesize, realmem; and by name only machdep.tsc_freq,
;;;; upd_version, curr_manumode, rcmgr_intdev and rcmgr_intdev_for_internal_libc (0). Another name is
;;;; ENOENT, a new value EPERM; a buffer too small takes what fits (ENOMEM), no buffer asks the
;;;; length. The system software is 01.000.000 (#x01000000), as the sources give it. As [ANYPS5]
;;;; core/libs/prx/libkernel/System/src/SystemConfiguration.cpp and SoftwareVersion.cpp.

(in-package :os.orbis)

(defmacro define-sysconf-table (&rest pairs)
  "(sysconf-constant name) of the console's table: (name value) PAIRS -> the value, or :none"
  `(defun sysconf-constant (n)
     (declare (type u64 n))
     (case n ,@(mapcar (lambda (p) `(,(first p) ,(if (< (second p) 0) #xFFFFFFFFFFFFFFFF (second p)))) pairs)
       (otherwise #xFFFFFFFFFFFFFFFE))))
(define-sysconf-table
  (6 1) (7 -1) (8 200112) (9 99) (10 2048) (11 99) (12 1000) (13 0) (14 32) (15 2048) (16 255) (17 199212)
  (18 200112) (19 -1) (20 1) (21 -1) (22 200112) (23 -1) (24 -1) (25 200112) (28 200112) (29 200112) (30 -1)
  (31 200112) (32 200112) (33 200112) (34 -1) (35 200112) (36 200112) (37 200112) (38 200112) (39 200112)
  (40 -1) (41 200112) (42 16) (43 1024) (44 0) (45 2147483647) (46 -1) (48 62) (49 30) (50 2147483647) (51 128)
  (52 32) (59 -1) (60 -1) (61 -1) (62 -1) (63 -1) (64 -1) (65 200112) (66 200112) (67 -1) (68 200112)
  (74 200112) (75 64) (76 200112) (77 1) (78 1) (79 200112) (80 200112) (81 -1) (82 200112) (83 200112)
  (84 200112) (85 4) (86 256) (87 200112) (88 200112) (89 200112) (90 -1) (91 -1) (93 16384) (94 -1)
  (95 200112) (96 200112) (97 -1) (101 255) (102 -1) (103 -1) (104 -1) (105 1) (106 -1) (107 64) (108 -1)
  (109 -1) (110 -1) (111 -1) (112 -1) (113 -1) (114 -1) (115 -1) (118 200112) (119 200112) (120 32) (122 8))

(defhle "libkernel" "sysconf" :ret :u64 :args ((name :u64))
  (rlim-init)
  (let ((n (wrap 32 name)))
    (case n
      (1 262144) (2 (aref *rlim-cur* 7)) (3 128) (4 1023) (5 (aref *rlim-cur* 8)) (26 (min (aref *rlim-cur* 8) 32767))
      (47 #x4000) (56 1024) (57 7) (58 7) (72 255) (73 33) (121 (floor #x400000000 #x4000))
      (27 (set-errno 2) #xFFFFFFFFFFFFFFFF)
      (otherwise (let ((v (sysconf-constant n)))
                   (if (= v #xFFFFFFFFFFFFFFFE) (progn (set-errno 22) #xFFFFFFFFFFFFFFFF) v))))))

;;; ---- sysctl ---------------------------------------------------------------------------------------

(defun sysctl-out (src n old oldlenp)
  "give the N bytes at SRC: none asked (OLD NULL) the length, else what fits -> 0 or ENOMEM"
  (declare (type u64 src n old oldlenp))
  (cond ((= oldlenp 0) (if (= old 0) 0 (kerr -14)))
        ((= old 0) (mem-write 64 oldlenp n :le) 0)
        (t (let ((room (mem-read 64 oldlenp :le)))
             (guest-move (wrap 32 old) (wrap 32 src) (min room n))
             (mem-write 64 oldlenp (min room n) :le)
             (if (< room n) (kerr -12) 0)))))

(defun sysctl-random (buf)
  (declare (type u64 buf))
  (dotimes (i 32) (mem-write 64 (+ buf (* 8 i)) (random-next) :le))
  256)

(defun sysctl-value (a b buf)
  "the value of mib A.B into the staged BUF -> its length, 0 unknown"
  (declare (type u64 a b buf))
  (macrolet ((str (s) `(progn (mem-write 8 (+ buf (put-literal buf ,s)) 0) ,(+ 1 (length s))))
             (i32 (v) `(progn (mem-write 32 buf ,v :le) 4))
             (i64 (v) `(progn (mem-write 64 buf ,v :le) 8)))
    (cond ((= a 1)
           (case b
             (1 (str "FreeBSD")) (2 (str "0.0-prototype")) (3 (i32 199506))
             (4 (str "FreeBSD 11.4-RELEASE
")) (8 (i32 262144)) (10 (str "")) (18 (i32 1023))
             (21 (progn (mem-write 128 buf 0 :le) 16))
             (24 (i32 900000)) (46 (i32 #x01000000))
             (37 (sysctl-random buf)) (50 (sysctl-random buf))
             (otherwise 0)))
          ((and (= a 2) (= b 2)) (guest-zero (wrap 32 buf) 24) (mem-write 64 (+ buf 16) 2048 :le) 24)
          ((= a 6)
           (case b
             (1 (str "amd64")) (2 (str "100-000001020                                  ")) (3 (i32 7))
             (5 (i64 #x400000000)) (12 (i64 #x400000000)) (7 (i32 #x4000))
             (otherwise 0)))
          (t 0))))

(defun sysctl-mib (name len old oldlenp new)
  "sysctl of the LEN ints at NAME"
  (declare (type u64 name len old oldlenp new))
  (if (or (< len 2) (> len 24))
      (kerr -22)
      (let* ((top *stage-top*) (buf (stage-alloc 512))
             (a (mem-read 32 name :le)) (b (mem-read 32 (+ name 4) :le))
             (n (if (= len 2) (sysctl-value a b buf) 0))
             (r (cond ((= n 0) (kerr -2)) ((/= new 0) (kerr -1)) (t (sysctl-out buf n old oldlenp)))))
        (setq *stage-top* top)
        r)))

(defhle "libkernel" "sysctl" :ret :u64 :args ((name :u64) (len :u64) (old :u64) (oldlenp :u64) (new :u64) (newlen :u64))
  (posix-ret (if (= name 0) (kerr -14) (sysctl-mib name (wrap 32 len) old oldlenp new))))

(defmacro define-sysctl-names (&rest entries)
  "(sysctl-name-mib name out): the mib of the C string NAME (ENTRIES of (\"name\" a b)) into OUT -> 2,
   0 for a name not known"
  `(defun sysctl-name-mib (name out)
     (declare (type u64 name out))
     (cond ,@(mapcar (lambda (e)
                       `((and (bytes= name ,(first e)) (= (mem-read 8 (+ name ,(length (first e)))) 0))
                         (mem-write 32 out ,(second e) :le) (mem-write 32 (+ out 4) ,(third e) :le) 2))
                     entries)
           (t 0))))
(define-sysctl-names
  ("kern.ostype" 1 1) ("kern.osrelease" 1 2) ("kern.osrevision" 1 3) ("kern.version" 1 4) ("kern.argmax" 1 8)
  ("kern.hostname" 1 10) ("kern.ngroups" 1 18) ("kern.boottime" 1 21) ("kern.osreldate" 1 24)
  ("kern.arandom" 1 37) ("kern.sdk_version" 1 46) ("kern.rng_pseudo" 1 50) ("vm.loadavg" 2 2)
  ("hw.machine" 6 1) ("hw.model" 6 2) ("hw.ncpu" 6 3) ("hw.physmem" 6 5) ("hw.pagesize" 6 7) ("hw.realmem" 6 12))

(defun sysctl-machdep (name)
  "the value of a machdep name (by name only) -> 1 tsc_freq (u64), 2 one of the 0s (int), 0 another"
  (declare (type u64 name))
  (macrolet ((is (s) `(and (bytes= name ,s) (= (mem-read 8 (+ name ,(length s))) 0))))
    (cond ((is "machdep.tsc_freq") 1)
          ((or (is "machdep.upd_version") (is "machdep.curr_manumode") (is "machdep.rcmgr_intdev")
               (is "machdep.rcmgr_intdev_for_internal_libc"))
           2)
          (t 0))))

(defun sysctl-by-name (name old oldlenp new)
  (declare (type u64 name old oldlenp new))
  (let* ((top *stage-top*) (mib (stage-alloc 16)) (k (sysctl-machdep name))
         (r (cond ((/= k 0)
                   (if (/= new 0)
                       (kerr -1)
                       (progn (mem-write 64 mib (if (= k 1) 1600000000 0) :le) (sysctl-out mib (if (= k 1) 8 4) old oldlenp))))
                  ((= (sysctl-name-mib name mib) 0) (kerr -2))
                  (t (sysctl-mib mib 2 old oldlenp new)))))
    (setq *stage-top* top)
    r))
;; (name *old *oldlen *new newlen)
(defhle "libkernel" "sysctlbyname" :ret :u64 :args ((name :u64) (old :u64) (oldlenp :u64) (new :u64) (newlen :u64))
  (posix-ret (if (= name 0) (kerr -14) (sysctl-by-name name old oldlenp new))))
;; (name *mib *count): the count in, the mib's length out
(defhle "libkernel" "sysctlnametomib" :ret :u64 :args ((name :u64) (mib :u64) (countp :u64))
  (posix-ret
   (if (or (= name 0) (= countp 0))
       (kerr -14)
       (let* ((top *stage-top*) (tmp (stage-alloc 16)) (n (sysctl-name-mib name tmp))
              (r (cond ((= n 0) (kerr -2))
                       ((< (mem-read 64 countp :le) n) (kerr -12))
                       (t (guest-move (wrap 32 mib) (wrap 32 tmp) 8) (mem-write 64 countp n :le) 0))))
         (setq *stage-top* top)
         r))))

;;; ---- the system's versions and modes ------------------------------------------------------------

(defhle "libkernel" "sysKernelGetIntdevModeForInternalLibc" :ret :u64 :args () 0)
(defhle "libkernel" "sysKernelGetIntdevModeForRcmgr" :ret :u64 :args () 0)
(defhle "libkernel" "sysKernelGetManufacturingMode" :ret :u64 :args () 0)
;; (*version): a string, "" for no lower limit
(defhle "libkernel" "sysKernelGetLowerLimitSysexVersion" :ret :u64 :args ((out :u64))
  (if (= out 0) (+ #x80020000 22) (progn (mem-write 8 out 0) 0)))
(defhle "libkernel" "sysKernelGetLowerLimitUpdVersion" :ret :u64 :args ((out :u64))
  (if (= out 0) (+ #x80020000 22) (progn (mem-write 32 out 0 :le) 0)))
(defhle "libkernel" "sysKernelGetUpdVersion" :ret :u64 :args ((out :u64))
  (if (= out 0) (+ #x80020000 22) (progn (mem-write 32 out 0 :le) 0)))
;; SceKernelSystemSwVersion: its size (u64) at 0, the string (28 bytes) at 8, the number at 36
(defun put-sw-version (v)
  (declare (type u64 v))
  (when (/= v 0)
    (guest-zero (wrap 32 (+ v 8)) 28)
    (mem-write 8 (+ v 8 (put-literal (+ v 8) "01.000.000")) 0)
    (mem-write 32 (+ v 36) #x01000000 :le))
  0)
(defhle "libkernel" "sceKernelGetSystemSwVersion" :ret :u64 :args ((v :u64)) (put-sw-version v))
(defhle "libkernel" "sceKernelGetProsperoSystemSwVersion" :ret :u64 :args ((v :u64)) (put-sw-version v))
(defhle "libkernel" "sceKernelGetAllowedSdkVersionOnSystem" :ret :u64 :args ((out :u64))
  (if (= out 0) (+ #x80020000 22) (progn (mem-write 32 out #x01000FFF :le) 0)))
;; (*address *size): libkernel's code is the HLE's, its thunks
(defhle "libkernel" "sceKernelGetLibkernelTextLocation" :ret :u64 :args ((addr :u64) (size :u64))
  (if (or (= addr 0) (= size 0))
      (+ #x80020000 22)
      (progn (mem-write 64 addr +thunk-base+ :le) (mem-write 64 size (* 16 4096) :le) 0)))
