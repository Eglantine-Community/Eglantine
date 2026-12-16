;;;; sys.lisp - the C bitcode's carveout to the system: SYS K.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The one instruction that leaves the machine (the maintainer's choice on
;;;; #214): system call K, the bitcode's own number below, the same on every
;;;; host, its arguments in r0 to r5 and its result in r0: a value, or minus
;;;; an error number of tools/xcc's <errno.h> (ENOENT 2, EBADF 9, ENOMEM 12,
;;;; EACCES 13, EFAULT 14, EEXIST 17, EINVAL 22, ENOSYS 38...). Each host's resolute
;;;; answers it (HOST-CBC-SYS: tools/ctil/resolute/<host>), turning the
;;;; numbers into its own; a host that needs more (DOS) does so in its
;;;; resolute, never in the bitcode or a pair. Pointers are guest addresses.
;;;;
;;;;   0 exit (status)              the program ends: r0 the status, :breakpoint
;;;;   1 read (fd buf n)            -> bytes read
;;;;   2 write (fd buf n)           -> bytes written
;;;;   3 open (path flags mode)     -> fd; flags O_RDONLY 0, O_WRONLY 1, O_RDWR 2,
;;;;                                   O_CREAT #x40, O_TRUNC #x200, O_APPEND #x400;
;;;;                                   -EINVAL for any other bit or access mode 3
;;;;   4 close (fd)                 -> 0
;;;;   5 seek (fd offset whence)    -> the new offset; whence 0 set, 1 current, 2 end,
;;;;                                   -EINVAL for any other
;;;;   6 unlink (path)              -> 0
;;;;   7 rename (from to)           -> 0
;;;;   8 clock (id ts)              -> 0; id 0 the real time, 1 monotonic; ts two
;;;;                                   64-bit words, seconds then nanoseconds
;;;;   9 getpid ()                  -> the process's id
;;;;  10 map (n)                    -> n bytes of zeros aligned to 64 KiB, or -ENOMEM
;;;;  11 unmap (addr n)             -> 0; map never gives those pages again, and
;;;;                                   in the native memory mode their memory goes
;;;;                                   back to the host (pages map did not give:
;;;;                                   -EINVAL)
;;;;  12 arg (i buf max)            -> the length of the program's argument I
;;;;                                   (0 its name), its bytes and a zero at buf
;;;;                                   when they fit max; -ENOENT past the last.
;;;;                                   Where they are on the kit's command line
;;;;                                   is the machine's: *CBC-ARG-NAME* and
;;;;                                   *CBC-ARG-REST* (below)
;;;;  13 env (name buf max)         -> the length of the environment's NAME, its
;;;;                                   bytes and a zero at buf when they fit max;
;;;;                                   -ENOENT where it has none
;;;;
;;;; The calls of a process (B3 to B6, B9 of tools/xcc/README.md), with the
;;;; meaning of POSIX's function of the name ([POSIX]); a signal's number is
;;;; tools/xcc's <signal.h>'s (Linux's), which a resolute turns into its own:
;;;;
;;;;  14 fork ()                    -> 0 in the child, the child's id in the parent
;;;;  15 wait (pid status options)  -> the id of the child that ended; a 32-bit
;;;;                                   status at status (when not 0): the exit
;;;;                                   status times 256, or the signal that ended
;;;;                                   it; options bit 0 WNOHANG (-> 0 when none ended)
;;;;  16 pipe (fds)                 -> 0; two 32-bit descriptors at fds, read then write
;;;;  17 dup (fd)                   -> the new descriptor
;;;;  18 dup2 (fd fd2)              -> fd2
;;;;  19 kill (pid signal)          -> 0
;;;;  20 getppid ()                 -> the parent's id
;;;;  21 poll (fds n timeout)       -> the descriptors ready; n entries of 8 bytes at
;;;;                                   fds: a 32-bit descriptor, the 16-bit events
;;;;                                   asked and those that came (POLLIN 1, POLLPRI
;;;;                                   2, POLLOUT 4, POLLERR 8, POLLHUP 16, POLLNVAL
;;;;                                   32); timeout in ms, -1 none; at most 256
;;;;  22 signal (signal handler)    -> the handler before: 0 the default, 1
;;;;                                   ignored, else a function of the image (void
;;;;                                   f(int)), which a runtime that runs the
;;;;                                   image's blocks runs on a state of its own
;;;;                                   (tools/cbcaot/runtime.c); a machine with no
;;;;                                   such runtime: -ENOSYS for a function
;;;;  23 alarm (seconds)            -> the seconds left of the alarm before
;;;;  24 parent-death (signal)      -> 0; the signal this process gets when its
;;;;                                   parent ends (-ENOSYS where the host has none)
;;;;  25 cpus ()                    -> the processors on line, at least 1
;;;;  26 stat (path buf)            -> 0; tools/xcc's struct stat (<sys/stat.h>,
;;;;                                   144 bytes) at buf
;;;;  27 dir (path buf max)         -> the bytes of the directory's names, each
;;;;                                   ended by a zero, at buf when they fit max
;;;;  28 touch (fd)                 -> 0; the file's times now
;;;;  29 exec (path argv)           -> no return; argv an array of 64-bit string
;;;;                                   addresses ended by 0 (at most 255); the
;;;;                                   environment is the process's
;;;;  30 umask (mask)               -> the mask before
;;;;  31 chmod (path mode)          -> 0
;;;;  32 getcwd (buf max)           -> the bytes of the working directory's path
;;;;                                   with its ending zero, at buf; -ERANGE when
;;;;                                   they do not fit max
;;;;
;;;; A path is a string ending in a zero byte.

(in-package :isa.cbc)

(defconstant +sys-exit+ 0)
(defconstant +sys-read+ 1)
(defconstant +sys-write+ 2)
(defconstant +sys-open+ 3)
(defconstant +sys-close+ 4)
(defconstant +sys-seek+ 5)
(defconstant +sys-unlink+ 6)
(defconstant +sys-rename+ 7)
(defconstant +sys-clock+ 8)
(defconstant +sys-getpid+ 9)
(defconstant +sys-map+ 10)
(defconstant +sys-unmap+ 11)
(defconstant +sys-arg+ 12)
(defconstant +sys-env+ 13)
(defconstant +sys-fork+ 14)
(defconstant +sys-wait+ 15)
(defconstant +sys-pipe+ 16)
(defconstant +sys-dup+ 17)
(defconstant +sys-dup2+ 18)
(defconstant +sys-kill+ 19)
(defconstant +sys-getppid+ 20)
(defconstant +sys-poll+ 21)
(defconstant +sys-signal+ 22)
(defconstant +sys-alarm+ 23)
(defconstant +sys-parent-death+ 24)
(defconstant +sys-cpus+ 25)
(defconstant +sys-stat+ 26)
(defconstant +sys-dir+ 27)
(defconstant +sys-touch+ 28)
(defconstant +sys-exec+ 29)
(defconstant +sys-umask+ 30)
(defconstant +sys-chmod+ 31)
(defconstant +sys-getcwd+ 32)
(defconstant +sys-enoent+ 2)
(defconstant +sys-ebadf+ 9)
(defconstant +sys-enosys+ 38)

;; where the program's arguments are on the kit's command line, as host-arg's indices (the arguments
;; after the kit's name): its argument 0 at *CBC-ARG-NAME*, 1 and on from *CBC-ARG-REST* (#xFFFFFFFF:
;; it has none). A machine sets them (src/sys/cbc/main.lisp: IMAGE, and what follows --); the bare
;; command line's order without one. *CBC-ARG-NAME* +CBC-ARG-SELF+ is the binary's own name, an
;; ahead-of-time program's argument 0 (tools/cbcaot), which the unix resolute answers
(defconstant +cbc-arg-self+ #xFFFFFFFE)
(declaim (type u32 *cbc-arg-name* *cbc-arg-rest*))
(defparameter *cbc-arg-name* 0)
(defparameter *cbc-arg-rest* 1)

(defun cbc-arg-index (i)
  "the host-arg index of the program's argument I, #xFFFFFFFF past the last"
  (declare (type u64 i))
  (cond ((= i 0) *cbc-arg-name*)
        ((or (= *cbc-arg-rest* #xFFFFFFFF) (> i #xFFFF)) #xFFFFFFFF)
        (t (wrap 32 (+ *cbc-arg-rest* (- i 1))))))

;; the reference (what the evaluator and ECL run): write to fds 1 and 2, getpid, map from a bump
;; pointer at 1 GiB, and no argument and no environment; every other call -ENOSYS, said each time
(defvar *cbc-map-next* #x40000000)

(defhost host-cbc-sys ((k (unsigned-byte 32)) (a0 (unsigned-byte 64)) (a1 (unsigned-byte 64))
                       (a2 (unsigned-byte 64)) (a3 (unsigned-byte 64)) (a4 (unsigned-byte 64))
                       (a5 (unsigned-byte 64)))
    (signed-byte 64)
  (cond ((= k +sys-write+)
         (if (or (= a0 1) (= a0 2))
             (let ((s (make-string a2)))
               (dotimes (i a2) (setf (char s i) (code-char (cbc-load 8 (+ a1 i)))))
               (host-write-string s)
               a2)
             (- +sys-ebadf+)))
        ((= k +sys-getpid+) 1)
        ((= k +sys-map+)
         (let ((at *cbc-map-next*))
           (setq *cbc-map-next* (+ at (* (ceiling a0 65536) 65536)))
           at))
        ((= k +sys-unmap+) 0)
        ((or (= k +sys-arg+) (= k +sys-env+)) (- +sys-enoent+))
        (t
         (host-write-string (format nil "cbc sys ~D: the reference answers only write, getpid, map, unmap, arg and env: -ENOSYS~%" k))
         (- +sys-enosys+))))

;; every effect of a call, declared: the call may read and write any of the bitcode's memory and reads its
;; registers r0 to r5; its result is r0; it ends the block
(defcall cbc-sys (cpu cbc) ((k u32)) u64
  (:memory (:read (:mem) :write (:mem))
   :channels nil
   :blocking nil
   :registers (:read (gpr) :write (gpr))
   :flags nil
   :end-block t
   :doc "System call K of the bitcode (src/isa/cbc/sys.lisp), answered by the host's resolute")
  (wrap 64 (host-cbc-sys k (if (= k +sys-arg+) (cbc-arg-index (aref (cbc-r cpu) 0)) (aref (cbc-r cpu) 0))
                         (aref (cbc-r cpu) 1) (aref (cbc-r cpu) 2)
                         (aref (cbc-r cpu) 3) (aref (cbc-r cpu) 4) (aref (cbc-r cpu) 5))))

(defcbc sys #x36 :i (:asm "sys" (simm imm)) (:doc "System call K: r0 to r5 its arguments, r0 its result")
  (if (= (sext 32 imm) +sys-exit+)
      (raise :breakpoint)
      (set-reg gpr 0 (cbc-sys cpu (wrap 32 imm)))))

;;; ---- hcall K: a host function of the image's host table -----------------------------------------
;;; The maintainer's C2 (a) on #214: K indexes the image's host table (each entry a name and a
;;; signature, tools/xcc/README.md), r0 to r7 its arguments, r0 its result. An ahead-of-time object
;;; calls the function itself, by the SysV convention; the interpreter and the JIT have no host
;;; function, and the resolute says so and answers -ENOSYS (src/sys/cbc refuses an image with a
;;; host table before it runs).

(defhost host-cbc-hcall ((k (unsigned-byte 32))) (signed-byte 64)
  (format t "cbc hcall ~D: this machine calls no host function (an ahead-of-time object does): -ENOSYS~%" k)
  (- +sys-enosys+))

(defcall cbc-hcall (cpu cbc) ((k u32)) u64
  (:memory (:read (:mem) :write (:mem))
   :channels nil
   :blocking nil
   :registers (:read (gpr) :write (gpr))
   :flags nil
   :end-block t
   :doc "Host function K of the image's host table: an ahead-of-time object calls it")
  (wrap 64 (+ (host-cbc-hcall k) (* 0 (aref (cbc-r cpu) 0)))))

(defcbc hcall #x37 :i (:asm "hcall" (simm imm)) (:doc "Host function K of the image's host table: r0 to r7 its arguments, r0 its result")
  (set-reg gpr 0 (cbc-hcall cpu (wrap 32 imm))))
