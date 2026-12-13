;;;; pad.lisp - the controller (pad.lisp of the Orbis HLE) as a game's code calls it.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Calls before and after scePadInit, the pad's information and types, the handle checks, the
;;;; reports a pad does not give, a port's data inside the system, the checks of the update calls,
;;;; the VR controllers (none open). Each line: what was done, then what came.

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

(define-entry main "main" ()
  (stage-reset)
  (let ((p (+ +t-mem+ #x100)) (r (+ +t-mem+ #x400)))
    (guest-zero (wrap 32 p) 1024)
    (t-say "controller type, not initialized" (t-call hle/scepadgetcontrollertype 1 r))
    (t-say "internal data, not initialized" (t-call hle/scepadgetdatainternal 0 p))
    (t-say "  sticks" (mem-read 32 (+ p 4) :le))
    (t-say "  orientation w" (mem-read 32 (+ p 24) :le))
    (t-say "  acceleration y" (mem-read 32 (+ p 32) :le))
    (t-say "init" (t-call hle/scepadinit))
    (t-say "info" (t-call hle/scepadgetinfo p))
    (t-say "  bytes 0-7" (mem-read 64 p :le))
    (t-say "  bytes 8-15" (mem-read 64 (+ p 8) :le))
    (t-say "controller type of handle 2" (t-call hle/scepadgetcontrollertype 2 r))
    (t-say "controller type" (t-call hle/scepadgetcontrollertype 1 r))
    (t-say "  is" (mem-read 32 r :le))
    (t-say "bus type" (t-call hle/scepadgetcontrollerbustype 1 r))
    (t-say "  is" (mem-read 32 r :le))
    (t-say "audio path 5" (t-call hle/scepadsetaudiooutpath 1 5))
    (t-say "audio path 4" (t-call hle/scepadsetaudiooutpath 1 4))
    (t-say "valid handle, standard" (t-call hle/scepadisvalidhandle 1 0))
    (t-say "valid handle, special" (t-call hle/scepadisvalidhandle 1 2))
    (t-say "read 65 samples" (t-call hle/scepadread 1 p 65))
    (t-say "bluetooth address" (t-call hle/scepadgetbluetoothaddress 1 r))
    (mem-write 32 r #x12345678 :le)
    (t-say "motion timer unit" (t-call hle/scepadgetmotiontimerunit 1 r))
    (t-say "  is" (mem-read 32 r :le))
    (t-say "internal data of port 4" (t-call hle/scepadgetdatainternal 4 p))
    (mem-write 64 p #x4000 :le)
    (t-say "update data of #x4000 bytes" (t-call hle/scepadcontrollerupdatesenddata 0 p))
    (t-say "reset light bars of port type 3" (t-call hle/scepadresetlightbarallbyporttype 3))
    (t-say "particular mode" (t-call hle/scepadgetparticularmode))
    (t-say "set it" (t-call hle/scepadsetparticularmode 1))
    (t-say "particular mode" (t-call hle/scepadgetparticularmode))
    (mem-write 64 p #xFFFFFFFFFFFFFFFF :le)
    (t-say "clear 4 bytes" (t-call hle/nid-9F79125FAD9F80DA p 0 0 4))
    (t-say "  left" (mem-read 64 p :le))
    (t-say "vr read state of 1" (t-call hle/scepadvrcontrollerreadstate 1 p))
    (t-say "vr vibration mode 6" (t-call hle/scepadvrcontrollersetvibrationmode #x10 6))
    (t-say "vr vibration mode 1" (t-call hle/scepadvrcontrollersetvibrationmode #x10 1)))
  nil)
#-ctil (main)
