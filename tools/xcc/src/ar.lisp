;;;; ar.lisp - the members of an archive, which the link takes as a set of xcc's objects (ar.c)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The format is the common one of ar(1) ([FBSD-AR5]; "/SYM64/" from memory of GNU's, unverified): the magic
;;;; "!<arch>\n", then for each member a head of 60 bytes (the name in 16, the date in 12, the owner in 6, the
;;;; group in 6, the mode in 8, the size in 10, in decimal, then "`\n") and its bytes, to an even place. GNU's form
;;;; ends a name with '/', keeps the long names in the member "//" (a name "/N" is at N there) and its symbol
;;;; table in "/" or "/SYM64/"; BSD's form gives a long name as "#1/N", its N bytes first in the member's bytes,
;;;; and its symbol table in "__.SYMDEF". The symbol tables are left out: the link reads each member's
;;;; definitions from its C. ar.c's cc_ar_is has no caller, and is not here.

(in-package :xcc)

(defconstant +members-cap+ (cap "members" 16384) "the members of every archive of the link")
(defconstant +member-name-max+ 512 "ar.c's name[512]: a member's name, its 0 counted")

(defstore mb *mb*
  ;; each member (cc.h's struct cc_member): "ARCHIVE(MEMBER)" (a string), its bytes in the text pool with a 0
  ;; after them, their size
  (n) (name +members-cap+) (start +members-cap+) (size +members-cap+))
(defaccess mb *mb*)

(defun c-space-at (c)
  "isspace (C) of C's locale"
  (declare (type (unsigned-byte 32) c))
  (or (= c 32) (and (>= c 9) (<= c 13))))

(defun text-udec (at max)
  "strtoul (AT, NULL, 10) of the text pool, at most MAX bytes from AT"
  (declare (type (unsigned-byte 32) at max))
  (let ((k 0) (v 0))
    (declare (type (unsigned-byte 32) k) (type (unsigned-byte 64) v))
    (loop while (and (< k max) (c-space-at (tx text (+ at k)))) do (setq k (+ k 1)))
    (when (and (< k max) (= (tx text (+ at k)) 43)) (setq k (+ k 1)))
    (loop while (and (< k max) (>= (tx text (+ at k)) 48) (<= (tx text (+ at k)) 57))
          do (setq v (min #xFFFFFFFFFFFFFFFF (+ (* v 10) (- (tx text (+ at k)) 48))) k (+ k 1)))
    v))

(defun member-add (path nm nl data size)
  "a member: its name \"PATH(NAME)\" of NL bytes at NM of the text pool, and a copy of its SIZE bytes at DATA,
   a 0 after them"
  (declare (type (unsigned-byte 32) path nm nl data size))
  (let ((b (st-begin)) (at (tx ntext)))
    (declare (type (unsigned-byte 32) b at))
    (dotimes (k (st-length path)) (st-byte (st-at path k)))
    (st-byte 40)
    (dotimes (k nl) (st-byte (tx text (+ nm k))))
    (st-byte 41)
    (cond ((>= (mb n) +members-cap+) (xcc-full +full-strs+))
          ((> (+ at size 1) +text-cap+) (xcc-full +full-text+))
          (t (dotimes (k size) (setf (tx text (+ at k)) (tx text (+ data k))))
             (setf (tx text (+ at size)) 0 (tx ntext) (+ at size 1)
                   (mb name (mb n)) (st-end b) (mb start (mb n)) at (mb size (mb n)) size
                   (mb n) (+ (mb n) 1))))))

(defmacro text-starts (at text)
  `(and ,@(loop for c across text for k from 0 collect `(= (tx text (+ ,at ,k)) ,(char-code c)))))

(defun ar-read (path)
  "the members of the archive at string PATH, after those there are (ar.c's cc_ar_read) -> 1, or 0 with the
   reason in the message (no newline)"
  (declare (type (unsigned-byte 32) path))
  (let ((s (tx nscr)) (p 0) (n 0) (at 8) (names 0) (nnames 0) (have-names 0))
    (declare (type (unsigned-byte 32) s p n at names nnames) (type (unsigned-byte 8) have-names))
    (scr-st path)
    (setq p (text-read s (- (tx nscr) s) 1) n (tx nread))
    (setf (tx nscr) s)
    (block read
      (when (= p #xFFFFFFFF) (msg-lit "xcc: cannot read ") (msg-st path) (return-from read 0))
      (unless (and (>= n 8) (text-starts p "!<arch>
"))
        (msg-lit "xcc: ") (msg-st path) (msg-lit " is not an archive: no \"!<arch>\" at its start")
        (return-from read 0))
      (loop while (<= (+ at 60) n)
            do (let* ((h (+ p at)) (data (+ h 60)) (size 0) (len 16))
                 (declare (type (unsigned-byte 32) h data len) (type (unsigned-byte 64) size))
                 (unless (and (= (tx text (+ h 58)) 96) (= (tx text (+ h 59)) 10))
                   (msg-lit "xcc: ") (msg-st path) (msg-lit ": the head of a member at byte ") (msg-udec at)
                   (msg-lit " is not an archive's")
                   (return-from read 0))
                 (setq size (text-udec (+ h 48) 10))
                 (when (> (+ at 60 size) n)
                   (msg-lit "xcc: ") (msg-st path) (msg-lit ": a member at byte ") (msg-udec at)
                   (msg-lit " goes past the end")
                   (return-from read 0))
                 (setq at (+ at 60 size (logand size 1)))
                 (loop while (and (> len 0) (= (tx text (+ h len -1)) 32)) do (setq len (- len 1)))
                 (cond
                   ;; the symbol tables
                   ((or (and (= len 1) (= (tx text h) 47)) (and (= len 7) (text-starts h "/SYM64/"))
                        (and (>= len 9) (text-starts h "__.SYMDEF"))))
                   ;; GNU's long names
                   ((and (= len 2) (text-starts h "//")) (setq names data nnames size have-names 1))
                   ((and (> len 1) (= (tx text h) 47) (>= (tx text (+ h 1)) 48) (<= (tx text (+ h 1)) 57))
                    (let ((off (text-udec (+ h 1) 15)) (k 0))
                      (declare (type (unsigned-byte 64) off) (type (unsigned-byte 32) k))
                      (when (or (= have-names 0) (>= off nnames))
                        (msg-lit "xcc: ") (msg-st path) (msg-lit ": a member's long name is past the table of names")
                        (return-from read 0))
                      (loop while (and (< (+ off k) nnames) (/= (tx text (+ names off k)) 47)
                                       (/= (tx text (+ names off k)) 10) (< (+ k 1) +member-name-max+))
                            do (setq k (+ k 1)))
                      (member-add path (+ names off) k data size)))
                   ;; BSD's long names
                   ((and (> len 3) (text-starts h "#1/"))
                    (let ((nl (text-udec (+ h 3) 13)))
                      (declare (type (unsigned-byte 64) nl))
                      (when (or (> nl size) (> (+ nl 1) +member-name-max+))
                        (msg-lit "xcc: ") (msg-st path) (msg-lit ": a member's long name is past its bytes")
                        (return-from read 0))
                      (member-add path data nl (+ data nl) (- size nl))))
                   (t (when (and (> len 0) (= (tx text (+ h len -1)) 47)) (setq len (- len 1)))
                      (member-add path h len data size)))))
      1)))
