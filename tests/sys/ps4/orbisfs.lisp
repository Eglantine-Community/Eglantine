;; the Orbis HLE's writable files lowered to C with the unix resolute: "/data", the user's folder a homebrew
;; program writes, is the host directory ps4/data below $KIT_FS_ROOT, made on its first use; a folder made, a file
;; written there, read back, cut short, its size, the host's own path of it, the file and the folder removed (a
;; folder that is not empty refused); a name that only begins with "/data" is no mount, and the save data's unmount
;; refuses "/data". The test removes an earlier run's file and folders first.
(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-say (label value)
  `(progn (host-write-string ,label) (host-write-string " ") (host-write-hex (wrap 64 ,value) 1) (host-newline)))

;; the guest string literal S, NUL-terminated, at EA -> EA
(defmacro t-lit (ea s) `(progn (mem-write 8 (+ ,ea (put-literal ,ea ,s)) 0) ,ea))

(define-entry main "main" ()
  (stage-reset)
  (let ((dir (+ +t-mem+ #x100)) (file (+ +t-mem+ #x200)) (host (+ +t-mem+ #x300)) (buf (+ +t-mem+ #x400))
        (st (+ +t-mem+ #x500)) (other (+ +t-mem+ #x600)))
    (t-lit dir "/data/orbisfs")
    (t-lit file "/data/orbisfs/f.txt")
    ;; an earlier run's leftovers
    (path-unlink file)
    (path-unlink (t-lit other "/data/orbisfs/sub/g"))
    (path-rmdir (t-lit other "/data/orbisfs/sub"))
    (path-rmdir dir)
    (t-say "mount of /data/orbisfs" (mount-of dir))
    (t-say "mount of /data" (mount-of (t-lit other "/data")))
    (t-say "mount of /datax" (mount-of (t-lit other "/datax/y")))
    (t-say "mkdir" (path-mkdir dir))
    (let ((fd (file-open file (logior 1 #x200 #x400))))
      (t-say "open for writing" fd)
      (t-say "write" (fd-write (wrap 64 fd) (t-lit buf "hello") 5))
      (t-say "close" (fd-close (wrap 64 fd))))
    (t-say "stat" (path-stat file st))
    (t-say "size" (mem-read 64 (+ st 72) :le))
    (t-say "the host's ps4/data/orbisfs/f.txt"
           (host-fs-stat (wrap 32 host) (put-literal host "/ps4/data/orbisfs/f.txt")))
    (let ((fd (file-open file 0)))
      (guest-zero (wrap 32 buf) 16)
      (t-say "read" (fd-read-at (wrap 64 fd) buf 16))
      (host-write-bytes (wrap 32 buf) 5)
      (host-newline)
      (fd-close (wrap 64 fd)))
    (let ((fd (file-open file 2)))
      (t-say "ftruncate to 2" (fd-truncate (wrap 64 fd) 2))
      (t-say "fstat size" (progn (put-stat st (fd-size (wrap 64 fd)) 0) (mem-read 64 (+ st 72) :le)))
      (fd-close (wrap 64 fd)))
    (t-say "ftruncate of standard output" (fd-truncate 1 2))
    (t-say "ftruncate of no descriptor" (fd-truncate 40 2))
    (t-say "unmount /data" (sd-umount (t-lit other "/data")))
    (t-say "unlink" (path-unlink file))
    (t-say "stat after" (path-stat file st))
    (t-say "mkdir sub" (path-mkdir (t-lit other "/data/orbisfs/sub")))
    (let ((fd (file-open (t-lit buf "/data/orbisfs/sub/g") (logior 1 #x200))))
      (fd-close (wrap 64 fd)))
    (t-say "rmdir of a folder that holds a file" (path-rmdir (t-lit other "/data/orbisfs/sub")))
    (path-unlink (t-lit other "/data/orbisfs/sub/g"))
    (t-say "rmdir sub" (path-rmdir (t-lit other "/data/orbisfs/sub")))
    (t-say "rmdir" (path-rmdir dir))
    (t-say "rmdir again" (path-rmdir dir))
    (t-say "rmdir outside a writable mount" (path-rmdir (t-lit other "/app0/x"))))
  nil)
#-ctil (main)
