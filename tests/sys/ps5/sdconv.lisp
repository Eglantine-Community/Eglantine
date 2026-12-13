;;;; sdconv.lisp - the rest of save data (savedata.lisp): counts and sizes, backups and their progress,
;;;; conversion, the first save data memory interface.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Calls before and after sceSaveDataInitialize3; a directory made by Mount3, counted and sized; a
;;;; backup made, then looked for (none is kept); the directory converted to more blocks under another
;;;; name, with its event; slot 0's memory set up, written and read by the first interface. Below
;;;; $KIT_FS_ROOT; the test deletes an earlier run's directories first. Each line: what was done, then
;;;; what came.

(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-call (f &optional (a0 0) (a1 0) (a2 0) (a3 0))
  "run the HLE function F with the arguments in RDI, RSI, RDX and RCX -> RAX"
  `(let ((c *cpu*) (x0 ,a0) (x1 ,a1) (x2 ,a2) (x3 ,a3))
     (declare (type u64 x0 x1 x2 x3))
     (setf (gpr 7) x0 (gpr 6) x1 (gpr 2) x2 (gpr 1) x3 (gpr 0) #xDEAD)
     (,f c)
     (gpr 0)))

(defmacro t-say (label value) `(let ((v ,value)) (say 0 ,label " " (hex (wrap 64 v) 1))))
(defmacro t-lit (ea s) `(progn (mem-write 8 (+ ,ea (put-literal ,ea ,s)) 0) ,ea))

(defun t-event ()
  "the next save data event, said"
  (let* ((ev (+ +t-mem+ #x2000)) (r (t-call hle/scesavedatageteventresult 0 ev)))
    (if (/= r 0)
        (t-say "event" r)
        (say 0 "event type " (udec (mem-read 32 ev :le)) ", error " (hex (mem-read 32 (+ ev 4) :le) 1)
             ", title " (text (wrap 32 (+ ev 16)) (cstr-len (wrap 32 (+ ev 16)) 16))
             ", dir " (text (wrap 32 (+ ev 32)) (cstr-len (wrap 32 (+ ev 32)) 32))))))

(define-entry main "main" ()
  (stage-reset)
  (setq *title-id-len* (put-literal (+ +t-mem+ #x10) "SDTEST002"))
  (dotimes (i *title-id-len*) (setf (aref *title-id* i) (mem-read 8 (+ +t-mem+ #x10 i))))
  (let ((m (+ +t-mem+ #x100)) (res (+ +t-mem+ #x180)) (dir (+ +t-mem+ #x200)) (dst (+ +t-mem+ #x240))
        (title (+ +t-mem+ #x280)) (del (+ +t-mem+ #x2C0)) (rq (+ +t-mem+ #x300)) (out (+ +t-mem+ #x380))
        (buf (+ +t-mem+ #x1000)) (got (+ +t-mem+ #x1800)))
    (t-lit dir "SAVE0001")
    (t-lit dst "SAVE0002")
    (t-lit title "CUSA00001")
    ;; an earlier run's directories
    (guest-zero (wrap 32 del) 48)
    (mem-write 32 del 1 :le) (mem-write 64 (+ del 16) dir :le)
    (t-call hle/scesavedatadelete del)
    (mem-write 64 (+ del 16) dst :le)
    (t-call hle/scesavedatadelete del)
    ;; not initialized
    (t-say "count, not initialized" (t-call hle/scesavedatagetsavedatacount 0 out))
    (t-say "initialize3" (t-call hle/scesavedatainitialize3 0))
    (t-say "count, no pointer" (t-call hle/scesavedatagetsavedatacount 0 0))
    (t-say "count" (t-call hle/scesavedatagetsavedatacount 0 out))
    (say 0 "  is " (udec (mem-read 32 out :le)))
    ;; one directory, with a file
    (guest-zero (wrap 32 m) 80)
    (mem-write 32 m 1 :le) (mem-write 64 (+ m 8) dir :le) (mem-write 64 (+ m 16) 96 :le)
    (mem-write 32 (+ m 32) #x22 :le)
    (t-say "mount3" (t-call hle/scesavedatamount3 m res))
    (let ((len (sd-dir-path buf dir)))
      (setq len (+ len (put-literal (+ buf len) "/data.bin")))
      (guest-zero (wrap 32 got) 3000)
      (sd-file-write buf len got 3000))
    (t-say "count" (t-call hle/scesavedatagetsavedatacount 0 out))
    (say 0 "  is " (udec (mem-read 32 out :le)))
    (t-say "all size" (t-call hle/scesavedatagetallsize 0 out))
    (say 0 "  KiB " (udec (mem-read 64 out :le)))
    ;; a backup, then looked for
    (t-say "progress" (t-call hle/scesavedatagetprogress out))
    (say 0 "  is " (hex (mem-read 32 out :le) 1))
    (guest-zero (wrap 32 rq) 64)
    (mem-write 32 rq 1 :le) (mem-write 64 (+ rq 16) dir :le)
    (t-say "backup" (t-call hle/scesavedatabackup rq))
    (t-event)
    (t-say "progress" (t-call hle/scesavedatagetprogress out))
    (say 0 "  is " (hex (mem-read 32 out :le) 1))
    (t-say "check backup while mounted" (t-call hle/scesavedatacheckbackupdata rq))
    (mem-write 64 (+ rq 8) title :le)
    (t-say "check another title's backup" (t-call hle/scesavedatacheckbackupdata rq))
    (t-say "umount" (t-call hle/scesavedataumount res))
    (mem-write 64 (+ rq 8) 0 :le)
    (t-say "check backup" (t-call hle/scesavedatacheckbackupdata rq))
    (t-say "restore backup" (t-call hle/scesavedatarestorebackupdata rq))
    (t-say "required blocks" (t-call hle/scesavedatagetrequiredblocksforcdlg out))
    ;; conversion
    (guest-zero (wrap 32 rq) 64)
    (mem-write 32 rq 1 :le) (mem-write 64 (+ rq 8) dir :le) (mem-write 64 (+ rq 24) 96 :le)
    (t-say "convert to the same blocks" (t-call hle/scesavedataconvert rq))
    (mem-write 64 (+ rq 24) 64 :le)
    (t-say "convert to fewer" (t-call hle/scesavedataconvert rq))
    (mem-write 64 (+ rq 24) 200 :le) (mem-write 64 (+ rq 16) dst :le)
    (t-say "convert progress" (t-call hle/scesavedatagetconvertprogress out))
    (say 0 "  is " (hex (mem-read 32 out :le) 1))
    (t-say "convert to 200 as SAVE0002" (t-call hle/scesavedataconvert rq))
    (t-event)
    (t-say "convert progress" (t-call hle/scesavedatagetconvertprogress out))
    (say 0 "  is " (hex (mem-read 32 out :le) 1))
    (t-say "convert the old name" (t-call hle/scesavedataconvert rq))
    (let ((len (sd-dir-path buf dst))) (say 0 "  SAVE0002 blocks " (udec (sd-blocks buf len))))
    ;; the first save data memory interface: slot 0
    (guest-zero (wrap 32 buf) 1328)
    (t-lit buf "Memory title")
    (t-say "setup memory, 4096 bytes" (t-call hle/scesavedatasetupsavedatamemory 1 4096 buf))
    (t-say "set 4 bytes at 100" (progn (mem-write 32 got #xC0FFEE :le) (t-call hle/scesavedatasetsavedatamemory 1 got 4 100)))
    (t-say "set past the end" (t-call hle/scesavedatasetsavedatamemory 1 got 4 4094))
    (mem-write 32 got 0 :le)
    (t-say "get 4 bytes at 100" (t-call hle/scesavedatagetsavedatamemory 1 got 4 100))
    (say 0 "  are " (hex (mem-read 32 got :le) 1))
    (t-say "get for user 2" (t-call hle/scesavedatagetsavedatamemory 2 got 4 100))
    (t-say "debug" (t-call hle/scesavedatadebug))
    (t-say "save icon by path" (t-call hle/scesavedatasaveiconbypath res 0))
    (t-say "terminate" (t-call hle/scesavedataterminate))
    (t-say "cancel, not initialized" (t-call hle/scesavedatacancel 0)))
  nil)
#-ctil (main)
