;;;; kproc.lisp - libkernel's process calls on the PS5: ids, groups, limits, priorities, children, exec.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The game is the one process (pid 1, getpid's), of user and group 0, its own session and group;
;;;; it has no parent (getppid 0) and no children (wait ECHILD). Another id than 0 in the set*id
;;;; calls is EPERM. Limits (struct rlimit, two int64s; resources as FreeBSD's, 15): the stack 2 MiB,
;;;; files the descriptor table's 64, processes 1, the rest infinite; setrlimit keeps a smaller
;;;; open-file, process or core limit, takes the same values again, and refuses another change (EPERM).
;;;; The nice value is 0; a negative one is EACCES. exec* checks its arguments and the file, then
;;;; ENOEXEC: no second program runs. system has no shell (127 << 8). As [ANYPS5]
;;;; core/libs/prx/libkernel/System/src/Process.cpp and Login.cpp (the checks, errors and values).

(in-package :os.orbis)

(defconstant +rlim-inf+ #x7FFFFFFFFFFFFFFF)
(declaim (type (simple-array u64 (15)) *rlim-cur* *rlim-max*))
(defparameter *rlim-cur* (make-array 15 :element-type 'u64 :initial-element +rlim-inf+))
(defparameter *rlim-max* (make-array 15 :element-type 'u64 :initial-element +rlim-inf+))
(defparameter *rlim-set* 0)
(declaim (type (simple-array u32 (16)) *groups*) (type u32 *groups-n* *rlim-set*))
(defparameter *groups* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *groups-n* 1)

(defun rlim-init ()
  "the limits at the start (stack 3, core 4, nproc 7, nofile 8)"
  (when (= *rlim-set* 0)
    (setq *rlim-set* 1)
    (setf (aref *rlim-cur* 3) #x200000 (aref *rlim-max* 3) #x200000
          (aref *rlim-cur* 7) 1 (aref *rlim-max* 7) 1
          (aref *rlim-cur* 8) +max-fds+ (aref *rlim-max* 8) +max-fds+))
  nil)

(defun id-zero-p (id) (declare (type u64 id)) (or (= (wrap 32 id) 0) (= (wrap 32 id) #xFFFFFFFF)))
(defun put-ids (a b c)
  "write 0 to the three u32 ids at A, B and C -> 0, EFAULT for a NULL"
  (declare (type u64 a b c))
  (if (or (= a 0) (= b 0) (= c 0))
      (kerr -14)
      (progn (mem-write 32 a 0 :le) (mem-write 32 b 0 :le) (mem-write 32 c 0 :le) 0)))
(defun self-pid-p (pid) (declare (type u64 pid)) (or (= (wrap 32 pid) 0) (= (wrap 32 pid) 1)))

(defhle "libkernel" "getargc" :ret :u64 :args () 1)
(defhle "libkernel" "getargv" :ret :u64 :args () (+ +kdata-base+ #x10008))
(defhle "libkernel" "getuid" :ret :u64 :args () 0)
(defhle "libkernel" "geteuid" :ret :u64 :args () 0)
(defhle "libkernel" "getgid" :ret :u64 :args () 0)
(defhle "libkernel" "getegid" :ret :u64 :args () 0)
(defhle "libkernel" "issetugid" :ret :u64 :args () 0)
(defhle "libkernel" "getppid" :ret :u64 :args () 0)
(defposix ("getresuid") (a b c) (put-ids a b c))
(defposix ("getresgid") (a b c) (put-ids a b c))
(defposix ("setuid") (id) (if (= (wrap 32 id) 0) 0 (kerr -1)))
(defposix ("seteuid") (id) (if (= (wrap 32 id) 0) 0 (kerr -1)))
(defposix ("setgid") (id) (if (= (wrap 32 id) 0) 0 (kerr -1)))
(defposix ("setegid") (id) (if (= (wrap 32 id) 0) 0 (kerr -1)))
(defposix ("setreuid") (r e) (if (and (id-zero-p r) (id-zero-p e)) 0 (kerr -1)))
(defposix ("setregid") (r e) (if (and (id-zero-p r) (id-zero-p e)) 0 (kerr -1)))
(defposix ("setresuid") (r e s) (if (and (id-zero-p r) (id-zero-p e) (id-zero-p s)) 0 (kerr -1)))
(defposix ("setresgid") (r e s) (if (and (id-zero-p r) (id-zero-p e) (id-zero-p s)) 0 (kerr -1)))

;; (count *groups): at most NGROUPS_MAX + 1 (1024); the first (the effective group) must be 0; 16 kept
(defposix ("setgroups") (n g)
  (let ((n (wrap 32 n)))
    (cond ((> n 1024) (kerr -22))
          ((and (> n 0) (= g 0)) (kerr -14))
          ((and (> n 0) (/= (mem-read 32 g :le) 0)) (kerr -1))
          (t (setq *groups-n* (max 1 (min n 16)))
             (dotimes (i *groups-n*) (setf (aref *groups* i) (if (< i n) (mem-read 32 (+ g (* 4 i)) :le) 0)))
             0))))
;; (capacity *groups) -> the count; 0 asks it
(defposix ("getgroups") (cap g)
  (let ((cap (wrap 32 cap)))
    (cond ((= cap 0) *groups-n*)
          ((< cap *groups-n*) (kerr -22))
          ((= g 0) (kerr -14))
          (t (dotimes (i *groups-n*) (mem-write 32 (+ g (* 4 i)) (aref *groups* i) :le)) *groups-n*))))

(defposix ("getsid") (pid) (if (self-pid-p pid) 1 (kerr -3)))
;; (pid pgid): the game leads its group already; moving it is not permitted
(defposix ("setpgid") (pid pgid)
  (cond ((logbitp 31 pgid) (kerr -22)) ((not (self-pid-p pid)) (kerr -3)) (t (kerr -1))))
(defposix ("setpgrp") (pid pgid)
  (cond ((logbitp 31 pgid) (kerr -22)) ((not (self-pid-p pid)) (kerr -3)) (t (kerr -1))))

(defun prio-check (which who)
  "PRIO_PROCESS 0, PRIO_PGRP 1, PRIO_USER 2 of WHO -> 0, EINVAL or ESRCH"
  (declare (type u64 which who))
  (cond ((> (wrap 32 which) 2) (kerr -22))
        ((not (self-pid-p who)) (kerr -3))
        (t 0)))
(defposix ("getpriority") (which who) (prio-check which who))
(defposix ("setpriority") (which who nice)
  (let ((e (prio-check which who))) (cond ((/= e 0) e) ((logbitp 31 nice) (kerr -13)) (t 0))))

(defposix ("getrlimit") (res out)
  (rlim-init)
  (cond ((>= (wrap 32 res) 15) (kerr -22))
        ((= out 0) (kerr -14))
        (t (mem-write 64 out (aref *rlim-cur* res) :le) (mem-write 64 (+ out 8) (aref *rlim-max* res) :le) 0)))
(defposix ("setrlimit") (res in)
  (rlim-init)
  (if (= in 0)
      (kerr -14)
      (let* ((c0 (mem-read 64 in :le)) (m0 (mem-read 64 (+ in 8) :le))
             (m (if (logbitp 63 m0) +rlim-inf+ m0)) (c (min m (if (logbitp 63 c0) +rlim-inf+ c0))))
        (cond ((>= (wrap 32 res) 15) (kerr -22))
              ((= res 8) (let ((m2 (min m +max-fds+))) (setf (aref *rlim-max* 8) m2 (aref *rlim-cur* 8) (min c m2))) 0)
              ((= res 7) (setf (aref *rlim-max* 7) 1 (aref *rlim-cur* 7) 1) 0)
              ((and (= res 4) (= m (aref *rlim-max* 4))) (setf (aref *rlim-cur* 4) c) 0)
              ((and (= c (aref *rlim-cur* res)) (= m (aref *rlim-max* res))) 0)
              ((and (or (= res 2) (= res 3)) (= c (aref *rlim-cur* res)) (> m (aref *rlim-max* res))) 0)
              (t (kerr -1))))))
(defhle "libkernel" "getdtablesize" :ret :u64 :args () (rlim-init) (aref *rlim-cur* 8))

;; getlogin_r(buf size) -> 0 or the error itself (no errno): no session has a login, so the name is ""
(defhle "libkernel" "getlogin_r" :ret :u64 :args ((buf :u64) (size :u64))
  (cond ((or (= (wrap 32 size) 0) (logbitp 31 size)) 34) ((= buf 0) 14) (t (mem-write 8 buf 0) 0)))
(defhle "libkernel" "getlogin" :ret :u64 :args () 0)

(defhle "libkernel" "system" :ret :u64 :args ((cmd :u64)) (if (= cmd 0) 1 (ash 127 8)))
(defposix ("waitpid") (pid status options) (kerr -10))
(defposix ("wait") (status) (kerr -10))

(defun exec-check (file args)
  "exec's checks of FILE and ARGS, then ENOEXEC: no second program runs"
  (declare (type u64 file args))
  (cond ((= file 0) (kerr -9))
        ((= args 0) (kerr -14))
        ((= (mem-read 8 file) 0) (kerr -2))
        (t (let* ((top *stage-top*) (st (stage-alloc 120)) (r (path-stat file st)))
             (setq *stage-top* top)
             (if (/= r 0) r (kerr -8))))))
;; execl and its kin take the arguments in their registers and on the stack: only the first is checked
(defposix ("execve") (file args env) (exec-check file args))
(defposix ("execv") (file args) (exec-check file args))
(defposix ("execvp") (file args) (exec-check file args))
(defposix ("execl") (file arg) (exec-check file 1))
(defposix ("execle") (file arg) (exec-check file 1))
(defposix ("execlp") (file arg) (exec-check file 1))

;; sync: the files are the host's, written as they go
(defhle "libkernel" "sync" :ret :u64 :args () 0)
