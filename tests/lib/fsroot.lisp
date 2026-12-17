;;;; fsroot.lisp - an fs root the unix resolute cannot make, said with the system's words (tools/ctil/resolute/unix/unix.c).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Lowered only (lower_lib_fsroot gives --fs-root /dev/null/xspe-root, a path no mkdir can make): the root
;;;; and each of its mounts are said once, at the first look at the root; the guest's mkdir below it is ENOTDIR (-8).

(in-package :lib)

(defhost host-fs-mkdir ((path u32) (len u32)) s32 0)

(define-entry main "main" ()
  (let ((n (put-literal #x1000 "/dev_hdd0/x")))
    (declare (type u32 n))
    (host-write-string "mkdir /dev_hdd0/x: ") (host-write-dec (host-fs-mkdir #x1000 n)) (host-newline)
    (host-write-string "again: ") (host-write-dec (host-fs-mkdir #x1000 n)) (host-newline)))
