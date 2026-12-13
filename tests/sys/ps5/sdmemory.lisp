;;;; sdmemory.lisp - save data memory (savedata.lisp: sceSaveData*SaveDataMemory2) kept in files.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Slot 0 set up (nothing existed: the initial parameters taken), written in two pieces, synced, read
;;;; back; the requests refused (no slot, a piece past the end, the wrong user, parameters without the
;;;; option, a slot set up twice, over the 32 MiB); then the slot forgotten as a new run would and set up
;;;; again: what was written read from the files. Below $KIT_FS_ROOT; the test removes an earlier run's
;;;; files first. Each line: what was done, then what came.

(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-call (f a0 a1)
  "run the HLE function F with the arguments in RDI and RSI -> RAX"
  `(let ((c *cpu*) (x0 ,a0) (x1 ,a1))
     (declare (type u64 x0 x1))
     (setf (gpr 7) x0 (gpr 6) x1 (gpr 0) #xDEAD)
     (,f c)
     (gpr 0)))

(defmacro t-say (label value)
  `(say 0 ,label " " (hex (wrap 64 ,value) 1)))

(defmacro t-lit (ea s) `(progn (mem-write 8 (+ ,ea (put-literal ,ea ,s)) 0) ,ea))

(defun t-setup (setup option user size slot init)
  "SceSaveDataMemorySetup2 at SETUP"
  (declare (type u64 setup option user size slot init))
  (guest-zero (wrap 32 setup) 48)
  (mem-write 32 setup option :le) (mem-write 32 (+ setup 4) user :le) (mem-write 64 (+ setup 8) size :le)
  (mem-write 64 (+ setup 24) init :le) (mem-write 32 (+ setup 40) slot :le)
  nil)

(defun t-data (d buf n off)
  "SceSaveDataMemoryData at D"
  (declare (type u64 d buf n off))
  (guest-zero (wrap 32 d) 64)
  (mem-write 64 d buf :le) (mem-write 64 (+ d 8) n :le) (mem-write 64 (+ d 16) off :le)
  nil)

(defun t-io (io user d param num slot)
  "SceSaveDataMemorySet2 (or Get2, its slot at 32 when NUM is #xFF) at IO"
  (declare (type u64 io user d param num slot))
  (guest-zero (wrap 32 io) 48)
  (mem-write 32 io user :le) (mem-write 64 (+ io 8) d :le) (mem-write 64 (+ io 16) param :le)
  (if (= num #xFF)
      (mem-write 32 (+ io 32) slot :le)
      (progn (mem-write 32 (+ io 32) num :le) (mem-write 32 (+ io 36) slot :le)))
  nil)

(define-entry main "main" ()
  (stage-reset)
  ;; the title id this run's files go under
  (setq *title-id-len* (put-literal (+ +t-mem+ #x10) "SDMTEST00"))
  (dotimes (i *title-id-len*) (setf (aref *title-id* i) (mem-read 8 (+ +t-mem+ #x10 i))))
  (let ((setup (+ +t-mem+ #x100)) (res (+ +t-mem+ #x140)) (io (+ +t-mem+ #x180)) (d (+ +t-mem+ #x200))
        (init (+ +t-mem+ #x1000)) (param (+ +t-mem+ #x2000)) (buf (+ +t-mem+ #x3000)) (path (+ +t-mem+ #x4000)))
    ;; an earlier run's files
    (host-fs-unlink (wrap 32 path) (sdm-path path 0 0))
    (host-fs-unlink (wrap 32 path) (sdm-path path 0 1))
    (guest-zero (wrap 32 init) 1328)
    (t-lit init "Initial title")
    ;; set up: nothing existed
    (t-setup setup 1 1 64 0 init)
    (t-say "setup slot 0, 64 bytes, parameters kept" (t-call hle/scesavedatasetupsavedatamemory2 setup res))
    (t-say "  existed" (mem-read 64 res :le))
    (t-say "setup slot 0 again (busy)" (t-call hle/scesavedatasetupsavedatamemory2 setup res))
    (t-setup setup 0 1 #x1FFFFC1 1 0)
    (t-say "setup slot 1 past 32 MiB in all" (t-call hle/scesavedatasetupsavedatamemory2 setup res))
    (t-setup setup 0 #xFFFFFFFF 64 1 0)
    (t-say "setup for user -1" (t-call hle/scesavedatasetupsavedatamemory2 setup res))
    (t-setup setup 0 1 64 4 0)
    (t-say "setup slot 4" (t-call hle/scesavedatasetupsavedatamemory2 setup res))
    ;; two pieces written, the parameters with them
    (t-lit buf "HELLO")
    (t-lit (+ buf 16) "WORLD")
    (t-data d buf 5 0)
    (t-data (+ d 64) (+ buf 16) 5 59)
    (guest-zero (wrap 32 param) 1328)
    (t-lit param "My save")
    (mem-write 32 (+ param 1280) 7 :le)
    (t-io io 1 d param 2 0)
    (t-say "set 2 pieces" (t-call hle/scesavedatasetsavedatamemory2 io 0))
    (t-data (+ d 64) (+ buf 16) 6 59)
    (t-io io 1 d 0 2 0)
    (t-say "set a piece past the end" (t-call hle/scesavedatasetsavedatamemory2 io 0))
    (t-io io 1 d 0 6 0)
    (t-say "set 6 pieces" (t-call hle/scesavedatasetsavedatamemory2 io 0))
    (t-io io 1 d 0 1 2)
    (t-say "set in slot 2, not set up" (t-call hle/scesavedatasetsavedatamemory2 io 0))
    (mem-write 32 io 1 :le) (mem-write 32 (+ io 4) 0 :le) (mem-write 32 (+ io 8) 0 :le)
    (t-say "sync" (t-call hle/scesavedatasyncsavedatamemory io 0))
    (let ((ev (+ +t-mem+ #x5000)))
      (t-say "  its event" (t-call hle/scesavedatageteventresult 0 ev))
      (say 0 "  type " (udec (mem-read 32 ev :le)) ", user " (udec (mem-read 32 (+ ev 8) :le)) ", title "
           (text (wrap 32 (+ ev 16)) 9) ", dir " (text (wrap 32 (+ ev 32)) 12)))
    (mem-write 32 (+ io 8) 2 :le)
    (t-say "sync with option 2" (t-call hle/scesavedatasyncsavedatamemory io 0))
    ;; read back
    (guest-zero (wrap 32 buf) 64)
    (t-data d buf 64 0)
    (t-io io 1 d 0 #xFF 0)
    (t-say "get all 64" (t-call hle/scesavedatagetsavedatamemory2 io 0))
    (say 0 "  " (text (wrap 32 buf) 5) " ... " (text (wrap 32 (+ buf 59)) 5) ", byte 5 " (hex (mem-read 8 (+ buf 5)) 2))
    ;; forgotten, as at the next run, and set up again (no parameters kept this time: get refuses them)
    (let ((m (aref *sdm-mem* 0)))
      (kmem-free m (+ 64 1328) 0)
      (setf (aref *sdm-mem* 0) 0))
    (t-setup setup 0 1 128 0 init)
    (t-say "setup slot 0 at the next run, 128 bytes" (t-call hle/scesavedatasetupsavedatamemory2 setup res))
    (t-say "  existed" (mem-read 64 res :le))
    (guest-zero (wrap 32 buf) 128)
    (t-data d buf 128 0)
    (t-io io 1 d param #xFF 0)
    (t-say "get with the parameters, not kept" (t-call hle/scesavedatagetsavedatamemory2 io 0))
    (t-io io 1 d 0 #xFF 0)
    (t-say "get all 128" (t-call hle/scesavedatagetsavedatamemory2 io 0))
    (say 0 "  " (text (wrap 32 buf) 5) " ... " (text (wrap 32 (+ buf 59)) 5) ", byte 64 " (hex (mem-read 8 (+ buf 64)) 2))
    (let ((p (+ (aref *sdm-mem* 0) 128)))
      (say 0 "  parameters: " (text (wrap 32 p) (cstr-len (wrap 32 p) 128)) ", user " (udec (mem-read 32 (+ p 1280) :le))))
    (t-io io 2 d 0 #xFF 0)
    (t-say "get for user 2" (t-call hle/scesavedatagetsavedatamemory2 io 0)))
  nil)
#-ctil (main)
