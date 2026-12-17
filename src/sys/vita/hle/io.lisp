;;;; io.lisp - files: app0: over the game and its update, ux0: and savedata0: on the host, the TTY.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; SceIofilemgr's calls on paths "device:path" [VITAHEADERS psp2/io/fcntl.h,
;;;; stat.h, dirent.h]. Two kinds of file:
;;;;
;;;;   app0:      the game, read-only, read in place through the host's file
;;;;              interface (lib/hosts.lisp, absolute host paths): the update's
;;;;              file when it has one, the game's otherwise (loader/boot.lisp
;;;;              keeps both folders) [SCARLETNX docs/platforms/vita/README.md]
;;;;   ux0:, savedata0:, cache0:, addcont0:, ...
;;;;              directories of the platform's file system (the host-fs
;;;;              functions below --fs-root, as the PS3's lv2 and the Orbis HLE
;;;;              use them): ux0:x is /vita/ux0/x, savedata0:x the game's save
;;;;              data, /vita/ux0/user/00/savedata/<title ID>/x, as the console
;;;;              keeps it; another device D: /vita/D/; read and written in place
;;;;
;;;; A descriptor is a small number from 3 (0, 1 and 2 the standard streams:
;;;; writes to 1 and 2 go to the host's output). The console's ttys, ttyN: and
;;;; sdttyN: (N 0 to 9), always open: the C libraries open tty0: for their
;;;; standard streams at start, and libc.suprx refuses to set up stdio when one
;;;; fails. A tty's write goes to the host's output; its read gives 0 (nothing
;;;; typed); it has no position (a seek: EINVAL); its stat is a character
;;;; device's, mode #x31B6 and attribute #x36 [SCARLETNX src/vita/hle/io.c]. Flags: SCE_O_RDONLY 1,
;;;; WRONLY 2, RDWR 3, APPEND #x100, CREAT #x200, TRUNC #x400, EXCL #x800;
;;;; errors #x80010000 + errno. A file's SceIoStat (#x58 bytes): st_mode
;;;; (SCE_S_IFDIR #x1000, SCE_S_IFREG #x2000, and the permission bits), st_attr,
;;;; st_size (64 bits at 8), the three SceDateTimes from #x10. A directory
;;;; listing's SceIoDirent is a SceIoStat, then the name (256 bytes) at #x58.
;;;; An app0: directory lists the update's entries, then the game's that the
;;;; update does not have, each by name in byte order (the host's
;;;; GAME-DIRENT, loader/gamefs.lisp).

(in-package :sys.vita)

;; the platform's guest file system (the host-fs functions) and the game's files (GAME-OPEN, ...):
;; loader/gamefs.lisp

(defconstant +max-fds+ 64)
(defconstant +fd-free+ 0)
(defconstant +fd-app+ 1)           ; an app0: file: a host file, its position kept here
(defconstant +fd-fs+ 2)            ; a host-fs file
(defconstant +fd-dir+ 3)           ; a host-fs directory being listed: the path kept, the next index
(defconstant +fd-appdir+ 4)        ; an app0: directory: its path in the game kept, the next index (bit 32:
                                   ; the game's entries, after the update's)
(defconstant +fd-tty+ 5)           ; a tty: its device number kept
(defconstant +io-paths+ (+ +kdata-base+ #x8000))   ; a directory's path, 256 bytes a descriptor
(defconstant +io-scratch+ (+ +kdata-base+ #x7000))

(declaim (type (simple-array u32 (64)) *fd-kind* *fd-host* *fd-len*) (type (simple-array u64 (64)) *fd-pos* *fd-size*)
         (type u32 *io-len* *io-dev*))
(defparameter *fd-kind* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *fd-host* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *fd-len* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *fd-pos* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *fd-size* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *io-len* 0)          ; the length of the last host path made
(defparameter *io-dev* 0)          ; its device: 0 app0:, 1 the platform's file system

(defun io-error (errno) (declare (type u32 errno)) (logior #x80010000 errno))

(defun fs-errno (e)
  "a host-fs error -> an errno"
  (declare (type (signed-byte 64) e))
  (case e (-1 2) (-2 17) (-3 21) (-4 9) (-6 24) (-7 22) (-8 20) (-9 39) (t 5)))

(defun io-path (path)
  "the host path of guest PATH in the staging area -> its address; *IO-LEN* its length, *IO-DEV* 0
   for app0: (a host path) or 1 (a host-fs path)"
  (declare (type u32 path))
  (let* ((len (cstr-len path 1023)) (colon len) (buf (stage-alloc 2048)))
    (declare (type u32 len colon))
    (dotimes (i len) (when (and (= colon len) (= (mem-read 8 (+ path i)) 58)) (setq colon i)))
    (let* ((rest (if (= colon len) path (+ path colon 1))) (rlen (- len (if (= colon len) 0 (+ colon 1))))
           (app (or (= colon len) (and (= colon 4) (bytes= path "app0")))))
      ;; skip the path's leading slashes
      (loop while (and (> rlen 0) (= (mem-read 8 rest) 47)) do (setq rest (+ rest 1) rlen (- rlen 1)))
      (if app
          (progn
            (setq *io-dev* 0)
            (let ((p (game-file rest rlen)))
              (setq *io-len* *game-path-len*)
              p))
          (let ((n (put-literal buf "/vita/")))
            (setq *io-dev* 1)
            (cond ((and (= colon 9) (bytes= path "savedata0"))
                   (setq n (+ n (put-literal (+ buf n) "ux0/user/00/savedata/")))
                   (guest-move (+ buf n) +game-title+ *game-title-len*)
                   (setq n (+ n *game-title-len*)))
                  (t (guest-move (+ buf n) path colon)
                     (setq n (+ n colon))))
            (when (> rlen 0)
              (mem-write 8 (+ buf n) 47)
              (guest-move (+ buf n 1) rest rlen)
              (setq n (+ n 1 rlen)))
            (setq *io-len* n)
            buf)))))

(defun fd-new ()
  (let ((fd 0))
    (declare (type u32 fd))
    (loop for i from 3 below +max-fds+ do (when (and (= fd 0) (= (aref *fd-kind* i) +fd-free+)) (setq fd i)))
    fd))

(defun say-path (what path r)
  (declare (type u32 path) (type u64 r))
  (when (>= *fmt-verbose* 2)
    (host-write-string "io: ") (host-write-string what) (host-write-string " ")
    (host-write-bytes path (cstr-len path 1023))
    (say 2 " -> " (hex r 8)))
  nil)

(defun tty-device (path)
  "the tty device number (0 to 9) the guest PATH names, ttyN: or sdttyN:, or -1"
  (declare (type u32 path))
  (let ((n (cond ((bytes= path "sdtty") (+ path 5)) ((bytes= path "tty") (+ path 3)) (t 0))))
    (declare (type u32 n))
    (if (and (/= n 0) (<= 48 (mem-read 8 n) 57) (= (mem-read 8 (+ n 1)) 58)) (- (mem-read 8 n) 48) -1)))

(defvhle "sceIoOpen" :ret :u32 :args ((file :addr) (flags :u32) (mode :u32))
  (let* ((top *stage-top*) (p (io-path file)) (fd (fd-new)) (r (io-error 2)) (tty (tty-device file)))
    (declare (type u64 r))
    (cond
      ((= fd 0) (setq r (io-error 24)))
      ((>= tty 0) (setf (aref *fd-kind* fd) +fd-tty+ (aref *fd-host* fd) tty) (setq r fd))
      ((= *io-dev* 0)
       (if (/= (logand flags 2) 0)
           (setq r (io-error 30))                         ; EROFS: app0: is the game's
           (let ((h (game-open p *io-len*)))
             (when (>= h 0)
               (setf (aref *fd-kind* fd) +fd-app+ (aref *fd-host* fd) h (aref *fd-pos* fd) 0
                     (aref *fd-size* fd) (max 0 (game-size h)))
               (setq r fd)))))
      (t
       (let ((hf (logior (- (logand flags 3) 1) (if (logbitp 9 flags) #o100 0) (if (logbitp 11 flags) #o200 0)
                         (if (logbitp 10 flags) #o1000 0) (if (logbitp 8 flags) #o2000 0))))
         (when (logbitp 9 flags) (fs-mkdirs p *io-len*))
         (let ((h (host-fs-open p *io-len* (wrap 32 hf))))
           (if (< h 0)
               (setq r (io-error (fs-errno h)))
               (progn (setf (aref *fd-kind* fd) +fd-fs+ (aref *fd-host* fd) h (aref *fd-pos* fd) 0)
                      (setq r fd)))))))
    (setq *stage-top* top)
    (say-path "open" file r)
    r))

(defun fd-ok (fd) (declare (type u32 fd)) (and (< fd +max-fds+) (/= (aref *fd-kind* fd) +fd-free+)))

(defvhle "sceIoClose" :ret :u32 :args ((fd :u32))
  (if (not (fd-ok fd))
      (io-error 9)
      (progn
        (case (aref *fd-kind* fd)
          (1 (game-close (aref *fd-host* fd)))
          (2 (host-fs-close (aref *fd-host* fd))))
        (setf (aref *fd-kind* fd) +fd-free+)
        0)))

(defun fd-read (fd buf size off)
  "SIZE bytes of descriptor FD at OFF (its position when OFF is all ones) into BUF -> the count or an error"
  (declare (type u32 fd buf size) (type u64 off))
  (cond ((not (fd-ok fd)) (io-error 9))
        ((= (aref *fd-kind* fd) +fd-tty+) 0)
        ((= (aref *fd-kind* fd) +fd-app+)
         (let* ((at (if (= off #xFFFFFFFFFFFFFFFF) (aref *fd-pos* fd) off))
                (n (min size (max 0 (- (aref *fd-size* fd) (min at (aref *fd-size* fd))))))
                (r (if (= n 0) 0 (game-read (aref *fd-host* fd) at buf (wrap 32 n)))))
           (if (< r 0)
               (io-error 5)
               (progn (when (= off #xFFFFFFFFFFFFFFFF) (setf (aref *fd-pos* fd) (+ at r))) r))))
        ((= (aref *fd-kind* fd) +fd-fs+)
         (let ((h (aref *fd-host* fd)) (back 0))
           (declare (type s64 back))
           (unless (= off #xFFFFFFFFFFFFFFFF)
             (setq back (host-fs-seek h 0 1))
             (host-fs-seek h off 0))
           (let ((r (host-fs-read h buf size)))
             (unless (= off #xFFFFFFFFFFFFFFFF) (host-fs-seek h back 0))
             (if (< r 0) (io-error (fs-errno r)) r))))
        (t (io-error 21))))

(defvhle "sceIoRead" :ret :u32 :args ((fd :u32) (buf :addr) (size :u32)) (fd-read fd buf size #xFFFFFFFFFFFFFFFF))
(defvhle "sceIoPread" :ret :u32 :args ((fd :u32) (buf :addr) (size :u32) (offset :i64)) (fd-read fd buf size offset))

(defvhle "sceIoWrite" :ret :u32 :args ((fd :u32) (buf :addr) (size :u32))
  (cond ((or (= fd 1) (= fd 2)) (host-write-bytes buf size) size)
        ((not (fd-ok fd)) (io-error 9))
        ((= (aref *fd-kind* fd) +fd-tty+) (host-write-bytes buf size) size)
        ((= (aref *fd-kind* fd) +fd-fs+)
         (let ((r (host-fs-write (aref *fd-host* fd) buf size))) (if (< r 0) (io-error (fs-errno r)) r)))
        (t (io-error 30))))

(defun fd-seek (fd off whence)
  "descriptor FD's position moved by OFF from WHENCE (0 the start, 1 the position, 2 the end) -> it, or an error"
  (declare (type u32 fd whence) (type u64 off))
  (cond ((not (fd-ok fd)) (io-error 9))
        ((= (aref *fd-kind* fd) +fd-app+)
         (let ((p (wrap 64 (+ off (case whence (1 (aref *fd-pos* fd)) (2 (aref *fd-size* fd)) (t 0))))))
           (if (logbitp 63 p) (io-error 22) (progn (setf (aref *fd-pos* fd) p) p))))
        ((= (aref *fd-kind* fd) +fd-fs+)
         (let ((r (host-fs-seek (aref *fd-host* fd) (sext 64 off) whence))) (if (< r 0) (io-error (fs-errno r)) r)))
        (t (io-error 22))))

(defvhle "sceIoLseek" :ret :u64 :args ((fd :u32) (offset :i64) (whence :i32))
  (let ((r (fd-seek fd offset whence))) (if (>= r #x80010000) (logior r #xFFFFFFFF00000000) r)))
(defvhle "sceIoLseek32" :ret :u32 :args ((fd :u32) (offset :i32) (whence :i32)) (wrap 32 (fd-seek fd (wrap 64 (sext 32 offset)) whence)))
(defvhle "sceIoSyncByFd" :ret :u32 :args ((fd :u32)) 0)

(defun stat-write (out mode size)
  "a SceIoStat at OUT: MODE and SIZE, the dates the RTC's"
  (declare (type u32 out mode) (type u64 size))
  (guest-zero out #x58)
  (mem-write 32 out mode :le)
  (mem-write 64 (+ out 8) size :le)
  (rtc-write-date (+ out #x10) +rtc-epoch-tick+)
  (rtc-write-date (+ out #x20) +rtc-epoch-tick+)
  (rtc-write-date (+ out #x30) +rtc-epoch-tick+)
  nil)

(defconstant +mode-dir+ #x11FF)    ; SCE_S_IFDIR and rwx for all
(defconstant +mode-file+ #x21B6)   ; SCE_S_IFREG and rw for all

(defvhle "sceIoGetstat" :ret :u32 :args ((file :addr) (stat :addr))
  (let* ((top *stage-top*) (p (io-path file)) (r (io-error 2)))
    (declare (type u64 r))
    (if (= *io-dev* 0)
        (let ((st (game-stat p *io-len*)))
          (cond ((= st +host-fs-isdir+) (stat-write stat +mode-dir+ 0) (setq r 0))
                ((>= st 0) (stat-write stat +mode-file+ st) (setq r 0))))
        (let ((s (host-fs-stat p *io-len*)))
          (cond ((= s +host-fs-isdir+) (stat-write stat +mode-dir+ 0) (setq r 0))
                ((>= s 0) (stat-write stat +mode-file+ s) (setq r 0)))))
    (setq *stage-top* top)
    (say-path "stat" file r)
    r))

(defvhle "sceIoGetstatByFd" :ret :u32 :args ((fd :u32) (out :addr))
  (cond ((not (fd-ok fd)) (io-error 9))
        ((= (aref *fd-kind* fd) +fd-tty+) (stat-write out #x31B6 0) (mem-write 32 (+ out 4) #x36 :le) 0)
        ((= (aref *fd-kind* fd) +fd-app+) (stat-write out +mode-file+ (aref *fd-size* fd)) 0)
        ((= (aref *fd-kind* fd) +fd-fs+) (stat-write out +mode-file+ (max 0 (host-fs-size (aref *fd-host* fd)))) 0)
        (t (stat-write out +mode-dir+ 0) 0)))

(defvhle "sceIoMkdir" :ret :u32 :args ((dir :addr) (mode :u32))
  (let* ((top *stage-top*) (p (io-path dir))
         (r (if (= *io-dev* 0) (io-error 30) (progn (fs-mkdirs p *io-len*) (host-fs-mkdir p *io-len*)))))
    (setq *stage-top* top)
    (cond ((= *io-dev* 0) r) ((< r 0) (io-error (fs-errno r))) (t 0))))

(defvhle "sceIoRemove" :ret :u32 :args ((file :addr))
  (let* ((top *stage-top*) (p (io-path file)) (r (if (= *io-dev* 0) -7 (host-fs-unlink p *io-len*))))
    (setq *stage-top* top)
    (if (< r 0) (io-error (fs-errno r)) 0)))

(defun app-rel (path)
  "the start of the app0: guest PATH's path in the game (after the device and leading slashes)"
  (declare (type u32 path))
  (let ((rest (if (bytes= path "app0:") (+ path 5) path)))
    (loop while (= (mem-read 8 rest) 47) do (setq rest (+ rest 1)))
    rest))

(defun app-dir-path (top rel n name name-len)
  "TOP's (the update's or the game's folder) REL (N bytes)/NAME (NAME-LEN bytes, 0: none) in the staging
   area -> its address; *IO-LEN* its length"
  (declare (type u32 top rel n name name-len))
  (let* ((tl (if (= top +game-patch+) *game-patch-len* *game-app-len*)) (p (stage-alloc (+ tl n name-len 3))) (k tl))
    (declare (type u32 k))
    (guest-move p top tl)
    (when (> n 0) (mem-write 8 (+ p k) 47) (guest-move (+ p k 1) rel n) (setq k (+ k 1 n)))
    (when (> name-len 0) (mem-write 8 (+ p k) 47) (guest-move (+ p k 1) name name-len) (setq k (+ k 1 name-len)))
    (setq *io-len* k)
    p))

(defvhle "sceIoDopen" :ret :u32 :args ((dirname :addr))
  (let* ((top *stage-top*) (p (io-path dirname)) (fd (fd-new)) (r (io-error 2)))
    (declare (type u64 r))
    (cond ((= fd 0) (setq r (io-error 24)))
          ((= *io-dev* 0)
           (let* ((rel (app-rel dirname)) (n (min 255 (cstr-len rel 255)))
                  (in-patch (and (/= *game-patch-len* 0)
                                 (= (game-file-p (app-dir-path +game-patch+ rel n 0 0) *io-len*) 1)))
                  (in-app (= (game-file-p (app-dir-path +game-app+ rel n 0 0) *io-len*) 1)))
             (when (or in-patch in-app)
               (guest-move (+ +io-paths+ (* 256 fd)) rel n)
               (setf (aref *fd-kind* fd) +fd-appdir+ (aref *fd-len* fd) n (aref *fd-pos* fd) (if in-patch 0 #x100000000))
               (setq r fd))))
          ((= (host-fs-stat p *io-len*) +host-fs-isdir+)
           (guest-move (+ +io-paths+ (* 256 fd)) p (min *io-len* 255))
           (setf (aref *fd-kind* fd) +fd-dir+ (aref *fd-len* fd) (min *io-len* 255) (aref *fd-pos* fd) 0)
           (setq r fd)))
    (setq *stage-top* top)
    (say-path "dopen" dirname r)
    r))

(defun app-dread (fd out)
  "the next entry of the app0: directory FD into OUT -> 1, or 0 at its end"
  (declare (type u32 fd out))
  (let ((top *stage-top*) (rel (+ +io-paths+ (* 256 fd))) (n (aref *fd-len* fd)) (got 0) (name (+ out #x58)))
    (declare (type u32 got))
    (loop while (= got 0) do
      (let* ((pos (aref *fd-pos* fd)) (game (logbitp 32 pos)) (i (wrap 32 pos))
             (d (app-dir-path (if game +game-app+ +game-patch+) rel n 0 0))
             (e (game-dirent d *io-len* i name 255)))
        (cond ((< e 0)
               (if game (return) (setf (aref *fd-pos* fd) #x100000000)))
              (t (setf (aref *fd-pos* fd) (+ pos 1))
                 (let ((k (logand e #xFFFF)))
                   ;; the game's entry that the update has too was listed already
                   (unless (and game (/= *game-patch-len* 0)
                                (= (game-file-p (app-dir-path +game-patch+ rel n name k) *io-len*) 1))
                     (mem-write 8 (+ name k) 0)
                     (if (/= (logand e +host-fs-dirent-dir+) 0)
                         (stat-write out +mode-dir+ 0)
                         (let ((f (app-dir-path (if game +game-app+ +game-patch+) rel n name k)))
                           (stat-write out +mode-file+ (max 0 (game-stat f *io-len*)))))
                     (setq got 1)))))))
    (setq *stage-top* top)
    got))

(defvhle "sceIoDread" :ret :u32 :args ((fd :u32) (out :addr))
  (cond ((not (fd-ok fd)) (io-error 9))
        ((= (aref *fd-kind* fd) +fd-appdir+) (app-dread fd out))
        ((/= (aref *fd-kind* fd) +fd-dir+) (io-error 9))
        (t (let ((r (host-fs-dirent (+ +io-paths+ (* 256 fd)) (aref *fd-len* fd) (wrap 32 (aref *fd-pos* fd))
                                    (+ out #x58) 255)))
             (if (< r 0)
                 0
                 (progn
                   (mem-write 8 (+ out #x58 (logand r #xFFFF)) 0)
                   (stat-write out (if (/= (logand r +host-fs-dirent-dir+) 0) +mode-dir+ +mode-file+) 0)
                   (setf (aref *fd-pos* fd) (+ (aref *fd-pos* fd) 1))
                   1))))))

(defvhle "sceIoDclose" :ret :u32 :args ((fd :u32))
  (if (or (not (fd-ok fd)) (and (/= (aref *fd-kind* fd) +fd-dir+) (/= (aref *fd-kind* fd) +fd-appdir+)))
      (io-error 9)
      (progn (setf (aref *fd-kind* fd) +fd-free+) 0)))
