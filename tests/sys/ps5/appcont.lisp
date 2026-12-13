;;;; appcont.lisp - the application's content (appcont.lisp of the Orbis HLE) as a game's code calls it.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Calls before and after sceAppContentInitialize; add-on content (none) by entitlement label, its
;;;; padding checked; the flags; download data's mount points, block size and quotas; temporary data.
;;;; Each line: what was done, then what came.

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

(define-entry main "main" ()
  (stage-reset)
  (let ((label (+ +t-mem+ #x100)) (out (+ +t-mem+ #x200)) (mp (+ +t-mem+ #x300)) (boot (+ +t-mem+ #x400)))
    (guest-zero (wrap 32 label) 32)
    (t-lit label "ADDON00000000001")
    (t-say "info, not initialized" (t-call hle/sceappcontentgetaddcontinfo 0 label out))
    (t-say "initialize" (t-call hle/sceappcontentinitialize 0 boot))
    (t-say "info, no pointer" (t-call hle/sceappcontentgetaddcontinfo 0 label 0))
    (t-say "info" (t-call hle/sceappcontentgetaddcontinfo 0 label out))
    (t-say "entitlement key" (t-call hle/sceappcontentgetentitlementkey 0 label out))
    (t-say "store country" (t-call hle/sceappcontentgetdownloadedstorecountry 0 label out))
    (t-say "playable status" (t-call hle/sceappcontentgetplayablestatus 0 label out))
    (t-say "delete" (t-call hle/sceappcontentaddcontdelete 0 label))
    (mem-write 8 (+ label 18) 1)
    (t-say "delete, padding not 0" (t-call hle/sceappcontentaddcontdelete 0 label))
    (t-say "enqueue by id" (t-call hle/sceappcontentaddcontenqueuedownloadbyentitlemetid label))
    (mem-write 32 out 7 :le)
    (t-say "list by iro tag" (t-call hle/sceappcontentgetaddcontinfolistbyirotag 1 0 0 out))
    (say 0 "  hits " (udec (mem-read 32 out :le)))
    (t-say "list by iro tag, nothing" (t-call hle/sceappcontentgetaddcontinfolistbyirotag 1 0 0 0))
    (mem-write 32 out 7 :le)
    (t-say "game trials flag" (t-call hle/sceappcontentgetgametrialsflag out))
    (say 0 "  is " (udec (mem-read 32 out :le)))
    ;; download data
    (guest-zero (wrap 32 mp) 16)
    (t-lit mp "/download1")
    (t-say "block size" (t-call hle/sceappcontentdownloaddatagetblocksize mp out))
    (say 0 "  is " (udec (mem-read 64 out :le)))
    (t-say "free" (t-call hle/sceappcontentdownloaddatagetavailablespacekb mp out))
    (say 0 "  KiB " (udec (mem-read 64 out :le)))
    (t-say "expand 1 to 0" (t-call hle/sceappcontentdownload1expand 0))
    (t-say "expand 1 to 1 MiB" (t-call hle/sceappcontentdownload1expand #x100000))
    (t-say "expand 1 to 4 KiB" (t-call hle/sceappcontentdownload1expand #x1000))
    (t-say "free" (t-call hle/sceappcontentdownloaddatagetavailablespacekb mp out))
    (say 0 "  KiB " (udec (mem-read 64 out :le)))
    (t-say "format" (t-call hle/sceappcontentdownloaddataformat mp))
    (t-lit mp "/download3")
    (t-say "format /download3" (t-call hle/sceappcontentdownloaddataformat mp))
    ;; temporary data
    (t-say "temporary mount" (t-call hle/sceappcontenttemporarydatamount mp))
    (say 0 "  at " (text (wrap 32 mp) (cstr-len (wrap 32 mp) 16)))
    (t-say "temporary mount again" (t-call hle/sceappcontenttemporarydatamount (+ mp 16)))
    (t-say "temporary unmount" (t-call hle/sceappcontenttemporarydataunmount mp))
    (t-say "temporary unmount again" (t-call hle/sceappcontenttemporarydataunmount mp)))
  nil)
#-ctil (main)
