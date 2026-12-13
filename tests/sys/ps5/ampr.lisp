;;;; ampr.lisp - a PS5 game's file reads through libSceAmpr's command buffers and the kernel's APR.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The game's directory is the first argument: a folder the test's CMake makes, holding
;;;; Media/data.bin, "0123456789abcdef". Its id and size resolved (and again: the same id), a missing
;;;; file's error; a command buffer made, two reads written (8 bytes at 4, 4 bytes at 0), submitted
;;;; and waited for; the bytes read, the result buffer; the commands CRI's middleware adds (sizes,
;;;; a write to an address, a marker, a kernel event, a NOP) run in order. Each line: the call and RAX.

(in-package :os.orbis)

(defmacro t-call (label f a0 a1 a2 a3 &optional (a4 0) (a5 0) (s0 0))
  "run the HLE function F with RDI .. R9 and the first stack argument; say LABEL and RAX -> RAX"
  `(let ((c *cpu*))
     (setf (gpr 7) ,a0 (gpr 6) ,a1 (gpr 2) ,a2 (gpr 1) ,a3 (gpr 8) ,a4 (gpr 9) ,a5 (gpr 0) #xDEAD)
     (mem-write 64 (+ (gpr 4) 8) ,s0 :le)
     (,f c)
     (say 0 ,label " " (hex (gpr 0) 1))
     (gpr 0)))

(define-entry main "main" ()
  (stage-reset)
  (let* ((dir (stage-alloc 1024)) (m (stage-alloc #x1000)) (list m) (paths (+ m #x40)) (ids (+ m #x100))
         (sizes (+ m #x120)) (err (+ m #x140)) (cb (+ m #x200)) (buf (+ m #x300)) (dst (+ m #x400))
         (res (+ m #x500)) (sid (+ m #x510)))
    (setq *game-dir* dir *game-dir-len* (wrap 32 (max 0 (host-arg 0 dir 1000))))
    (setf (gpr 4) (+ m #xF00))
    (put-literal paths "/app0/Media/data.bin") (mem-write 8 (+ paths 20) 0)
    (put-literal (+ paths #x40) "/app0/Media/none.bin") (mem-write 8 (+ paths #x54) 0)
    (mem-write 64 list paths :le)
    (mem-write 64 (+ list 8) paths :le)
    (t-call "sceKernelAprResolveFilepathsToIdsAndFileSizes 2 paths" hle/scekernelaprresolvefilepathstoidsandfilesizes
            list 2 ids sizes err)
    (say 0 "  ids " (udec (mem-read 32 ids :le)) " " (udec (mem-read 32 (+ ids 4) :le))
         " sizes " (udec (mem-read 64 sizes :le)) " " (udec (mem-read 64 (+ sizes 8) :le)))
    (mem-write 64 (+ list 8) (+ paths #x40) :le)
    (mem-write 32 err 99 :le)
    (t-call "sceKernelAprResolveFilepathsToIds, the second missing" hle/scekernelaprresolvefilepathstoids
            list 2 ids err)
    (say 0 "  error index " (udec (mem-read 32 err :le)) " id " (hex (mem-read 32 (+ ids 4) :le) 1)
         " errno " (udec (mem-read 32 (errno-ea) :le)))
    (t-call "sceAmprCommandBufferConstructor" hle/sceamprcommandbufferconstructor cb 0 0 0)
    (t-call "sceAmprAprCommandBufferConstructor" hle/sceampraprcommandbufferconstructor cb 0 0 0)
    (t-call "sceAmprAprCommandBufferReadFile before a buffer" hle/sceampraprcommandbufferreadfile
            cb (+ cb #x18) (+ cb #x20) 1 dst 8 4)
    (t-call "sceAmprCommandBufferSetBuffer 0x100" hle/sceamprcommandbuffersetbuffer cb buf #x100 0)
    (t-call "sceAmprCommandBufferSetBuffer again" hle/sceamprcommandbuffersetbuffer cb buf #x100 0)
    (t-call "sceAmprAprCommandBufferReadFile 8 at 4" hle/sceampraprcommandbufferreadfile
            cb (+ cb #x18) (+ cb #x20) 1 dst 8 4)
    (t-call "sceAmprAprCommandBufferReadFile 4 at 0" hle/sceampraprcommandbufferreadfile
            cb (+ cb #x18) (+ cb #x20) 1 (+ dst 8) 4 0)
    (say 0 "  offset " (hex (mem-read 32 (+ cb 4) :le) 1) " commands " (udec (mem-read 32 (+ cb 8) :le)))
    (t-call "sceKernelAprSubmitCommandBufferAndGetResult" hle/scekernelaprsubmitcommandbufferandgetresult
            cb 3 res sid)
    (t-call "sceKernelAprWaitCommandBuffer" hle/scekernelaprwaitcommandbuffer (mem-read 32 sid :le) 0 0 0)
    (say 0 "  read '" (text (wrap 32 dst) 12) "' result " (hex (mem-read 32 res :le) 1)
         " submission " (udec (mem-read 32 sid :le)))
    (t-call "sceAmprCommandBufferReset" hle/sceamprcommandbufferreset cb 0 0 0)
    (say 0 "  offset " (hex (mem-read 32 (+ cb 4) :le) 1) " commands " (udec (mem-read 32 (+ cb 8) :le)))
    ;; CRI's commands: the sizes measured; a read, a write of 7 to a label, a marker, a kernel event on
    ;; a queue that added the AMPR event 5, a NOP; submitted: the label, the event triggered
    (t-call "sceAmprMeasureCommandSizeReadFile" hle/sceamprmeasurecommandsizereadfile 0 0 #xFFFFFFFF #xFFFFFFFFFF)
    (t-call "sceAmprMeasureCommandSizeWriteAddress_04_00" hle/sceamprmeasurecommandsizewriteaddress_04_00 8 #x1234567 0 0)
    (t-call "sceAmprMeasureCommandSizeWriteKernelEventQueue_04_00"
            hle/sceamprmeasurecommandsizewritekerneleventqueue_04_00 0 0 0 0)
    (t-call "sceAmprMeasureCommandSizeWaitOnAddress_04_00 misaligned"
            hle/sceamprmeasurecommandsizewaitonaddress_04_00 4 0 0 0)
    (let ((label (+ m #x600)) (eqp (+ m #x610)))
      (mem-write 64 label 0 :le)
      (t-call "sceKernelCreateEqueue" hle/scekernelcreateequeue eqp 0 0 0)
      (t-call "sceKernelAddAmprEvent 5" hle/scekerneladdamprevent (mem-read 32 eqp :le) 5 #x77 0)
      (t-call "sceAmprAprCommandBufferReadFile 4 at 12" hle/sceampraprcommandbufferreadfile
              cb (+ cb #x18) (+ cb #x20) 1 dst 4 12)
      (t-call "sceAmprCommandBufferWriteAddress_04_00 7" hle/sceamprcommandbufferwriteaddress_04_00 cb label 7 0)
      (put-literal (+ m #x620) "load") (mem-write 8 (+ m #x624) 0)
      (t-call "sceAmprCommandBufferPushMarker" hle/sceamprcommandbufferpushmarker cb (+ m #x620) 0 0)
      (t-call "sceAmprCommandBufferWriteKernelEventQueue_04_00 5"
              hle/sceamprcommandbufferwritekerneleventqueue_04_00 cb (mem-read 32 eqp :le) 5 #xABC)
      (t-call "sceAmprCommandBufferNop 2" hle/sceamprcommandbuffernop cb 2 0 0)
      (say 0 "  offset " (hex (mem-read 32 (+ cb 4) :le) 1) " commands " (udec (mem-read 32 (+ cb 8) :le))
           " size " (hex (mem-read 32 (+ cb #xC) :le) 1))
      (t-call "sceKernelAprSubmitCommandBuffer" hle/scekernelaprsubmitcommandbuffer cb 0 0 0)
      (say 0 "  read '" (text (wrap 32 dst) 4) "' label " (udec (mem-read 64 label :le))
           " event triggered " (udec (aref *ev-triggered* (eq-find (eq-index (mem-read 32 eqp :le)) 5 #xFFE7))))
      ;; the gather/scatter reads from the last read's file, destination and offset; a counter set and
      ;; written to the label; a map bracket; then the state reset: a gather refused
      (t-call "sceAmprCommandBufferReset" hle/sceamprcommandbufferreset cb 0 0 0)
      (t-call "sceAmprAprCommandBufferReadFileGather before a read" hle/sceampraprcommandbufferreadfilegather
              cb (+ cb #x18) (+ cb #x20) 4 8)
      (t-call "sceAmprAprCommandBufferReadFile 4 at 0" hle/sceampraprcommandbufferreadfile
              cb (+ cb #x18) (+ cb #x20) 1 dst 4 0)
      (say 0 "  type " (hex (mem-read 32 cb :le) 1))
      (t-call "sceAmprAprCommandBufferReadFileGather 4 at 8" hle/sceampraprcommandbufferreadfilegather
              cb (+ cb #x18) (+ cb #x20) 4 8)
      (t-call "sceAmprAprCommandBufferReadFileScatter 4" hle/sceampraprcommandbufferreadfilescatter
              cb (+ cb #x18) (+ cb #x20) (+ dst 8) 4)
      (t-call "sceAmprAprCommandBufferReadFileGatherScatter 2 at 4"
              hle/sceampraprcommandbufferreadfilegatherscatter cb (+ cb #x18) (+ cb #x20) (+ dst 12) 2 4)
      (t-call "sceAmprMeasureCommandSizeReadFileGather 4 at 2^20" hle/sceamprmeasurecommandsizereadfilegather
              4 #x100000 0 0)
      (t-call "sceAmprMeasureCommandSizeWaitOnCounter_04_00 masked"
              hle/sceamprmeasurecommandsizewaitoncounter_04_00 3 1 #x10000 0 1 1)
      (t-call "sceAmprMeasureCommandSizeWriteCounter_04_00 42" hle/sceamprmeasurecommandsizewritecounter_04_00
              3 1 42 0 0)
      (t-call "sceAmprCommandBufferWriteCounter_04_00 3 = 42" hle/sceamprcommandbufferwritecounter_04_00
              cb 3 1 42 0 0)
      (t-call "sceAmprCommandBufferWaitOnCounter_04_00 3 = 42" hle/sceamprcommandbufferwaitoncounter_04_00
              cb 3 1 42 0 0 0)
      (t-call "sceAmprCommandBufferWriteAddressFromCounter_04_00 3"
              hle/sceamprcommandbufferwriteaddressfromcounter_04_00 cb label 3 0)
      (t-call "sceAmprAprCommandBufferMapEnd with no map" hle/sceampraprcommandbuffermapend cb 0 0 0)
      (t-call "sceAmprAprCommandBufferMapBegin misaligned" hle/sceampraprcommandbuffermapbegin cb #x1000 #x4000 0)
      (t-call "sceAmprAprCommandBufferMapBegin" hle/sceampraprcommandbuffermapbegin cb #x10000 #x4000 0)
      (say 0 "  type " (hex (mem-read 32 cb :le) 1))
      (t-call "sceAmprCommandBufferWriteCounter_04_00 in a map" hle/sceamprcommandbufferwritecounter_04_00
              cb 3 1 43 0 0)
      (t-call "sceAmprAprCommandBufferMapEnd" hle/sceampraprcommandbuffermapend cb 0 0 0)
      (put-literal (+ m #x620) "abc") (mem-write 8 (+ m #x623) 0)
      (t-call "sceAmprCommandBufferSetMarkerWithColor" hle/sceamprcommandbuffersetmarkerwithcolor cb (+ m #x620) 5 0)
      (t-call "sceAmprCommandBufferConstructNop 5 bytes" hle/sceamprcommandbufferconstructnop cb 0 0 5)
      (say 0 "  offset " (hex (mem-read 32 (+ cb 4) :le) 1) " commands " (udec (mem-read 32 (+ cb 8) :le)))
      (t-call "sceKernelAprSubmitCommandBuffer" hle/scekernelaprsubmitcommandbuffer cb 0 0 0)
      (say 0 "  read '" (text (wrap 32 dst) 14) "' label " (udec (mem-read 64 label :le)))
      (t-call "sceAmprAprCommandBufferResetGatherScatterState"
              hle/sceampraprcommandbufferresetgatherscatterstate cb 0 0 0)
      (say 0 "  type " (hex (mem-read 32 cb :le) 1))
      (t-call "sceAmprAprCommandBufferReadFileScatter after the reset" hle/sceampraprcommandbufferreadfilescatter
              cb (+ cb #x18) (+ cb #x20) dst 4)
      (t-call "sceAmprCommandBufferClearBuffer" hle/sceamprcommandbufferclearbuffer cb 0 0 0)))
  nil)
#-ctil (main)
