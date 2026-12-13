;;;; savedata.lisp - save data directories (savedata.lisp): Mount3, parameters, mount information,
;;;; transactions, backups and their events, search, deletion.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A directory made by Mount3 (with its blocks; too few refused), its parameters set whole and by field
;;;; and read back, its mount information, a commit and a backup with their events, a memory sync's event,
;;;; another title's save data mounted to be read, the search (the library's own sce_ directories not
;;;; listed, the parameters and blocks filled), then deletion (refused while mounted). Below
;;;; $KIT_FS_ROOT; the test deletes an earlier run's directories first. Each line: what was done, then
;;;; what came.

(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-call (f a0 a1 a2)
  "run the HLE function F with the arguments in RDI, RSI and RDX -> RAX"
  `(let ((c *cpu*) (x0 ,a0) (x1 ,a1) (x2 ,a2))
     (declare (type u64 x0 x1 x2))
     (setf (gpr 7) x0 (gpr 6) x1 (gpr 2) x2 (gpr 0) #xDEAD)
     (,f c)
     (gpr 0)))

(defmacro t-say (label value) `(say 0 ,label " " (hex (wrap 64 ,value) 1)))
(defmacro t-lit (ea s) `(progn (mem-write 8 (+ ,ea (put-literal ,ea ,s)) 0) ,ea))

(defun t-mount3 (m dir blocks mode)
  "SceSaveDataMount3 at M"
  (declare (type u64 m dir blocks mode))
  (guest-zero (wrap 32 m) 80)
  (mem-write 32 m 1 :le) (mem-write 64 (+ m 8) dir :le) (mem-write 64 (+ m 16) blocks :le)
  (mem-write 32 (+ m 32) mode :le)
  nil)

(defun t-event ()
  "the next save data event, said"
  (let* ((ev (+ +t-mem+ #x2000)) (r (t-call hle/scesavedatageteventresult 0 ev 0)))
    (if (/= r 0)
        (t-say "event" r)
        (say 0 "event type " (udec (mem-read 32 ev :le)) ", error " (hex (mem-read 32 (+ ev 4) :le) 1) ", user "
             (udec (mem-read 32 (+ ev 8) :le)) ", title " (text (wrap 32 (+ ev 16)) (cstr-len (wrap 32 (+ ev 16)) 16))
             ", dir " (text (wrap 32 (+ ev 32)) (cstr-len (wrap 32 (+ ev 32)) 32))))))

(define-entry main "main" ()
  (stage-reset)
  (setq *title-id-len* (put-literal (+ +t-mem+ #x10) "SDTEST001"))
  (dotimes (i *title-id-len*) (setf (aref *title-id* i) (mem-read 8 (+ +t-mem+ #x10 i))))
  (let ((m (+ +t-mem+ #x100)) (res (+ +t-mem+ #x180)) (dir (+ +t-mem+ #x200)) (other (+ +t-mem+ #x240))
        (title (+ +t-mem+ #x280)) (del (+ +t-mem+ #x2C0)) (p (+ +t-mem+ #x1000)) (buf (+ +t-mem+ #x1600))
        (info (+ +t-mem+ #x1A00)) (got (+ +t-mem+ #x1A40)) (cnd (+ +t-mem+ #x1B00)) (sr (+ +t-mem+ #x1B80))
        (names (+ +t-mem+ #x1C00)) (params (+ +t-mem+ #x3000)) (infos (+ +t-mem+ #x5000)))
    (t-lit dir "SAVE0001")
    (t-lit other "OTHER")
    (t-lit title "CUSA00001")
    ;; an earlier run's directories
    (guest-zero (wrap 32 del) 48)
    (mem-write 32 del 1 :le) (mem-write 64 (+ del 16) dir :le)
    (t-call hle/scesavedatadelete del 0 0)
    (mem-write 64 (+ del 8) title :le) (mem-write 64 (+ del 16) other :le)
    (t-call hle/scesavedatadelete del 0 0)
    ;; made by Mount3
    (t-mount3 m dir 10 #x22)
    (t-say "mount3 with 10 blocks" (t-call hle/scesavedatamount3 m res 0))
    (t-mount3 m dir 96 #x22)
    (t-say "mount3 with 96 blocks" (t-call hle/scesavedatamount3 m res 0))
    (say 0 "  at " (text (wrap 32 res) (cstr-len (wrap 32 res) 16)) ", status " (udec (mem-read 32 (+ res 28) :le)))
    (t-say "mount3 again (busy)" (t-call hle/scesavedatamount3 m (+ res #x40) 0))
    ;; its parameters
    (guest-zero (wrap 32 p) 1328)
    (t-lit p "Chapter 1")
    (t-lit (+ p 256) "Forest")
    (mem-write 32 (+ p 1280) 42 :le)
    (t-say "set all parameters" (let ((c *cpu*)) (setf (gpr 7) res (gpr 6) 0 (gpr 2) p (gpr 1) 1328)
                                     (hle/scesavedatasetparam c) (gpr 0)))
    (t-say "set the subtitle" (let ((c *cpu*)) (setf (gpr 7) res (gpr 6) 2 (gpr 2) (t-lit buf "Normal") (gpr 1) 7)
                                  (hle/scesavedatasetparam c) (gpr 0)))
    (guest-zero (wrap 32 buf) 1400)
    (t-say "get all" (let ((c *cpu*)) (setf (gpr 7) res (gpr 6) 0 (gpr 2) buf (gpr 1) 1328 (gpr 8) got)
                         (hle/scesavedatagetparam c) (gpr 0)))
    (say 0 "  " (text (wrap 32 buf) 9) " / " (text (wrap 32 (+ buf 128)) 6) " / " (text (wrap 32 (+ buf 256)) 6)
         ", user " (udec (mem-read 32 (+ buf 1280) :le)) ", got " (udec (mem-read 64 got :le)))
    (t-say "get the title into 4 bytes" (let ((c *cpu*)) (setf (gpr 7) res (gpr 6) 1 (gpr 2) buf (gpr 1) 4 (gpr 8) got)
                                            (hle/scesavedatagetparam c) (gpr 0)))
    (say 0 "  " (text (wrap 32 buf) 3) ", got " (udec (mem-read 64 got :le)) ", byte 3 " (udec (mem-read 8 (+ buf 3))))
    (t-say "get on /savedata9" (let ((c *cpu*)) (setf (gpr 7) (t-lit (+ buf 64) "/savedata9") (gpr 6) 0 (gpr 2) buf
                                                      (gpr 1) 1328 (gpr 8) got)
                                   (hle/scesavedatagetparam c) (gpr 0)))
    (t-say "mount info" (t-call hle/scesavedatagetmountinfo res info 0))
    (say 0 "  blocks " (udec (mem-read 64 info :le)) ", free " (udec (mem-read 64 (+ info 8) :le)))
    (mem-write 64 (+ info 32) #x1234 :le)
    (t-say "load icon" (t-call hle/scesavedataloadicon res info 0))
    (say 0 "  data size " (udec (mem-read 64 (+ info 16) :le)))
    ;; transactions and backups, their events
    (let ((r1 (t-call hle/scesavedatacreatetransactionresource 0 0 0))
          (r2 (t-call hle/scesavedatacreatetransactionresource 0 0 0)))
      (say 0 "transaction resources " (udec r1) " " (udec r2)))
    (guest-zero (wrap 32 buf) 40)
    (t-say "prepare" (t-call hle/scesavedataprepare res buf 0))
    (mem-write 32 (+ buf 4) 1 :le)
    (t-say "commit with a backup" (t-call hle/scesavedatacommit buf 0 0))
    (t-say "delete a resource" (t-call hle/scesavedatadeletetransactionresource 1 0 0))
    (guest-zero (wrap 32 buf) 64)
    (mem-write 32 buf 1 :le) (mem-write 64 (+ buf 16) dir :le)
    (t-say "backup" (t-call hle/scesavedatabackup buf 0 0))
    (t-event)
    (t-event)
    (t-event)
    ;; deletion while mounted, then unmounted with a backup
    (mem-write 64 (+ del 8) 0 :le) (mem-write 64 (+ del 16) dir :le)
    (t-say "delete while mounted" (t-call hle/scesavedatadelete del 0 0))
    (t-say "umount2 with a backup" (t-call hle/scesavedataumount2 #x10000 res 0))
    (t-event)
    ;; another title's save data: missing, then made (as that title would) and mounted to read
    (guest-zero (wrap 32 m) 64)
    (mem-write 32 m 1 :le) (mem-write 64 (+ m 8) title :le) (mem-write 64 (+ m 16) other :le)
    (t-say "transferring mount, missing" (t-call hle/scesavedatatransferringmountps4 m res 0))
    (let ((len (sd-dir-path-of buf title other))) (host-fs-mkdir (wrap 32 buf) (wrap 32 len)))
    (t-say "transferring mount" (t-call hle/scesavedatatransferringmountps4 m res 0))
    (t-say "  then umount" (t-call hle/scesavedataumount res 0 0))
    ;; search: the memory's directory (sce_sdmemory) is not listed
    (let ((len (sd-root buf)))
      (host-fs-mkdir (wrap 32 buf) (wrap 32 (+ len (put-literal (+ buf len) "/sce_sdmemory")))))
    (guest-zero (wrap 32 cnd) 64)
    (mem-write 32 cnd 1 :le)
    (guest-zero (wrap 32 sr) 64)
    (mem-write 64 (+ sr 8) names :le) (mem-write 32 (+ sr 16) 4 :le)
    (mem-write 64 (+ sr 24) params :le) (mem-write 64 (+ sr 32) infos :le)
    (t-say "search" (t-call hle/scesavedatadirnamesearchps4 cnd sr 0))
    (say 0 "  hits " (udec (mem-read 32 sr :le)) ", set " (udec (mem-read 32 (+ sr 20) :le)) ": "
         (text (wrap 32 names) (cstr-len (wrap 32 names) 32)) ", title " (text (wrap 32 params) 9)
         ", blocks " (udec (mem-read 64 infos :le)))
    ;; deleted
    (t-say "delete" (t-call hle/scesavedatadelete del 0 0))
    (t-say "delete again" (t-call hle/scesavedatadelete del 0 0))
    (t-say "search" (t-call hle/scesavedatadirnamesearch cnd sr 0))
    (say 0 "  hits " (udec (mem-read 32 sr :le))))
  nil)
#-ctil (main)
