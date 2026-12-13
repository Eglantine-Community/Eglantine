;; a directory of the Orbis HLE's writable mounts opened and listed, lowered to C with the unix resolute ("/data"
;; below $KIT_FS_ROOT): a folder with two files and a folder in it, opened with no write flag, its records read by
;; getdents ("." and ".." first, then the entries by name), the end, the listing begun again after lseek to 0, a
;; buffer that holds one record, one too small for any; fstat and read of it; getdents of a file and of no
;; descriptor; the folder opened for writing. Each record: its d_fileno, d_reclen, d_type and name. The test
;; removes an earlier run's files first.
(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-say (label value)
  `(progn (host-write-string ,label) (host-write-string " ") (host-write-hex (wrap 64 ,value) 1) (host-newline)))

;; the guest string literal S, NUL-terminated, at EA -> EA
(defmacro t-lit (ea s) `(progn (mem-write 8 (+ ,ea (put-literal ,ea ,s)) 0) ,ea))

(defun t-records (buf n)
  "each record of the N bytes at BUF: d_fileno, d_reclen, d_type, the name"
  (declare (type u64 buf n))
  (let ((at buf))
    (declare (type u64 at))
    (loop while (< at (+ buf n))
          do (host-write-string "  ") (host-write-hex (mem-read 32 at :le) 1)
             (host-write-string " ") (host-write-hex (mem-read 16 (+ at 4) :le) 1)
             (host-write-string " ") (host-write-hex (mem-read 8 (+ at 6)) 1)
             (host-write-string " ") (host-write-bytes (wrap 32 (+ at 8)) (wrap 32 (mem-read 8 (+ at 7))))
             (host-newline)
             (setq at (+ at (max 4 (mem-read 16 (+ at 4) :le)))))))

(define-entry main "main" ()
  (stage-reset)
  (let ((dir (+ +t-mem+ #x100)) (other (+ +t-mem+ #x200)) (buf (+ +t-mem+ #x1000)) (st (+ +t-mem+ #x600)))
    (t-lit dir "/data/orbisdir")
    ;; an earlier run's leftovers
    (path-unlink (t-lit other "/data/orbisdir/b.txt"))
    (path-unlink (t-lit other "/data/orbisdir/a.txt"))
    (path-rmdir (t-lit other "/data/orbisdir/sub"))
    (path-rmdir dir)
    (path-mkdir dir)
    (fd-close (wrap 64 (file-open (t-lit other "/data/orbisdir/b.txt") (logior 1 #x200))))
    (fd-close (wrap 64 (file-open (t-lit other "/data/orbisdir/a.txt") (logior 1 #x200))))
    (path-mkdir (t-lit other "/data/orbisdir/sub"))
    (let ((fd (wrap 64 (file-open dir #x20000))))          ; O_RDONLY | O_DIRECTORY
      (t-say "open the folder" fd)
      (let ((n (fd-getdents fd buf 1024)))
        (t-say "getdents" n)
        (t-records buf n))
      (t-say "getdents at the end" (fd-getdents fd buf 1024))
      (t-say "lseek to 0" (fd-seek fd 0 0))
      (let ((n (fd-getdents fd buf 20)))
        (t-say "getdents of 20 bytes" n)
        (t-records buf n))
      (t-say "getdents of 8 bytes" (fd-getdents fd buf 8))
      (t-say "fstat" (put-stat st (fd-size fd) (fd-dir fd)))
      (t-say "  st_mode" (mem-read 16 (+ st 8) :le))
      (t-say "read" (fd-read-at fd buf 16))
      (t-say "close" (fd-close fd)))
    (let ((fd (wrap 64 (file-open (t-lit other "/data/orbisdir/a.txt") 0))))
      (t-say "getdents of a file" (fd-getdents fd buf 1024))
      (fd-close fd))
    (t-say "getdents of no descriptor" (fd-getdents 40 buf 1024))
    (t-say "open the folder for writing" (file-open dir 1))
    (path-unlink (t-lit other "/data/orbisdir/b.txt"))
    (path-unlink (t-lit other "/data/orbisdir/a.txt"))
    (path-rmdir (t-lit other "/data/orbisdir/sub"))
    (t-say "rmdir" (path-rmdir dir)))
  nil)
#-ctil (main)
