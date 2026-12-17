;; the firmware's flash on the unix resolute: /dev_flash is the directory --flash DIR names, a
;; firmware dump, read through cellFs and never changed; the kit says the
;; setting in effect the first time the guest looks at the flash. The test's dump is a directory it
;; makes itself through /dev_hdd0, where its --flash points (tests/CMakeLists.txt:
;; FS-ROOT/dev_hdd0/lf), so the first look finds no directory there yet.
(in-package :sys.ps3.lv2)

(defvar *cpu* (make-ppu))
(declaim (type ppu *cpu*))

(defconstant mem #x00100000)

(defmacro say (label value)
  `(progn (host-write-string ,label)
          (host-write-string " ")
          (host-write-hex ,value 8)
          (host-newline)))

;; the guest string literal S at EA -> EA
(defmacro lit (ea s) `(progn (guest-write-literal ,ea ,s) ,ea))

(define-entry main "main" ()
  (hle-reset)
  (let ((cpu *cpu*) (p (+ mem #x100)) (fd (+ mem #x900)) (n (+ mem #x910)) (sb (+ mem #x980)) (buf (+ mem #xA00)))
    ;; an earlier run's leftovers
    (call-hle "sys_fs" "cellFsUnlink" cpu (lit p "/dev_hdd0/lf/data/a.txt"))
    (call-hle "sys_fs" "cellFsRmdir" cpu (lit p "/dev_hdd0/lf/data"))
    (call-hle "sys_fs" "cellFsRmdir" cpu (lit p "/dev_hdd0/lf"))
    (say "stat, no dump" (call-hle "sys_fs" "cellFsStat" cpu (lit p "/dev_flash") sb))
    ;; the dump: one file
    (call-hle "sys_fs" "cellFsMkdir" cpu (lit p "/dev_hdd0/lf") #o777)
    (call-hle "sys_fs" "cellFsMkdir" cpu (lit p "/dev_hdd0/lf/data") #o777)
    (call-hle "sys_fs" "cellFsOpen" cpu (lit p "/dev_hdd0/lf/data/a.txt") (logior 1 #o100) fd 0 0)
    (call-hle "sys_fs" "cellFsWrite" cpu (mem-read 32 fd) (lit buf "a flash file") 12 n)
    (call-hle "sys_fs" "cellFsClose" cpu (mem-read 32 fd))
    #-ctil (progn (dolist (d '("/dev_flash" "/dev_flash/data")) (setf (gethash d *ref-fs-dirs*) t))
                  (ref-fs-put "/dev_flash/data/a.txt" "a flash file"))
    (say "stat, a dump" (call-hle "sys_fs" "cellFsStat" cpu (lit p "/dev_flash") sb))
    (say "mode" (mem-read 32 sb))
    (say "stat a file" (call-hle "sys_fs" "cellFsStat" cpu (lit p "/dev_flash/data/a.txt") sb))
    (say "size" (wrap 32 (mem-read 64 (+ sb 36))))
    (say "mode" (mem-read 32 sb))
    (say "open" (call-hle "sys_fs" "cellFsOpen" cpu p 0 fd 0 0))
    (say "read" (call-hle "sys_fs" "cellFsRead" cpu (mem-read 32 fd) buf 100 n))
    (say "got" (wrap 32 (mem-read 64 n)))
    (host-tty-write 0 buf (wrap 32 (mem-read 64 n)))
    (host-newline)
    (say "write" (call-hle "sys_fs" "cellFsWrite" cpu (mem-read 32 fd) buf 4 n))
    (say "close" (call-hle "sys_fs" "cellFsClose" cpu (mem-read 32 fd)))
    (say "open for writing" (call-hle "sys_fs" "cellFsOpen" cpu p 1 fd 0 0))
    (say "create" (call-hle "sys_fs" "cellFsOpen" cpu (lit p "/dev_flash/data/b.txt") (logior 0 #o100) fd 0 0))
    (say "unlink" (call-hle "sys_fs" "cellFsUnlink" cpu (lit p "/dev_flash/data/a.txt")))
    (say "a file it lacks" (call-hle "sys_fs" "cellFsOpen" cpu (lit p "/dev_flash/data/none.txt") 0 fd 0 0))
    (say "the dump's file" (call-hle "sys_fs" "cellFsStat" cpu (lit p "/dev_hdd0/lf/data/a.txt") sb))
    (say "size" (wrap 32 (mem-read 64 (+ sb 36))))
    (say "nothing made" (call-hle "sys_fs" "cellFsStat" cpu (lit p "/dev_hdd0/lf/data/b.txt") sb))
    (call-hle "sys_fs" "cellFsUnlink" cpu (lit p "/dev_hdd0/lf/data/a.txt"))
    (call-hle "sys_fs" "cellFsRmdir" cpu (lit p "/dev_hdd0/lf/data"))
    (call-hle "sys_fs" "cellFsRmdir" cpu (lit p "/dev_hdd0/lf"))
    #-ctil (progn (remhash "/dev_flash/data/a.txt" *ref-fs-files*)
                  (dolist (d '("/dev_flash" "/dev_flash/data")) (remhash d *ref-fs-dirs*)))
    (say "stat, the dump gone" (call-hle "sys_fs" "cellFsStat" cpu (lit p "/dev_flash") sb)))
  (host-process-exit 0))
