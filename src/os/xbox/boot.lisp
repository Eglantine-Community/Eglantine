;;;; boot.lisp - a title's start: its executable and DLLs loaded and linked, TLS, the main thread, the entry.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (xbox-load-title path len): PATH (LEN bytes) is the title's executable.
;;;; It is module 0; the DLLs it imports that the HLE does not provide are
;;;; loaded from its directory when it has them (pe.lisp's LOAD-DEPS), then
;;;; every module's imports are bound -> FMT-OK or a negative code.
;;;;
;;;; (xbox-start) makes the main thread and starts the title: its TEB at
;;;; +TEB-BASE+, GS pointing at it, with NT_TIB's StackBase (8h) and
;;;; StackLimit (10h), its Self (30h), and ThreadLocalStoragePointer (58h)
;;;; pointing at the slot array: one block a TLS index, the module's
;;;; template copied and its zero fill cleared ([PECOFF] the TLS
;;;; directory; the TEB's offsets are the x64 NT TEB's *(unverified: from
;;;; memory)*, as MSVC's TLS access reads GS:[58h]). Then, as the console's
;;;; loader does, each module's TLS callbacks (DLL_PROCESS_ATTACH, 1), each
;;;; DLL's entry (DllMain: its base, 1, 0), the last loaded first, and the
;;;; executable's entry with the exit thunk as its return address: when it
;;;; returns, the program exits with its RAX as the code.

(in-package :os.xbox)

(defconstant +teb-size+ #x2000)
(defconstant +tls-slots+ #x1000)            ; the slot array's offset in the TEB's page pair (8 bytes an index)
(defconstant +main-stack-size+ #x800000)

(defmacro xbox-say (level &rest parts)
  `(say ,level ,(concatenate 'string *xbox-tag* ": ") ,@parts))


;; the machine's thunks (src/sys/x64/cpu.lisp's hook): the exit thunk, an HLE function, an unknown import
(defun thunk-call (pc)
  (declare (type u64 pc))
  (let ((k (floor (- pc +thunk-base+) 16)))
    (cond ((= pc +exit-thunk+)
           (xbox-say 1 "the program exited (" (udec (wrap 32 (gpr 0))) ")")
           (setq *cpu-stopped* 1 *exit-code* (wrap 32 (gpr 0))))
          ((< k +hle-max+) (hle-call (wrap 32 k)))
          ((< (- k +hle-max+) *unk-count*) (unknown-call (wrap 32 (- k +hle-max+))))
          (t (xbox-say 0 "a call of the unbound thunk " (hex pc 8))
             (setq *cpu-stopped* 1)))
    nil))

(defun xbox-load-title (path len)
  (declare (type u32 path len))
  (pe-reset)
  (hle-boot)
  (let ((r (pe-load path len)) (dir-len 0))
    (declare (type u32 dir-len))
    (dotimes (i len) (when (= (mem-read 8 (+ path i)) 47) (setq dir-len i)))
    (if (< r 0)
        r
        (progn
          (load-deps 0 path dir-len)
          (dotimes (m *mod-count*) (pe-link m))
          (xbox-say 1 (udec *mod-count*) " modules; imports: " (udec *link-module*) " from modules, "
                    (udec *link-hle*) " HLE, " (udec *link-unknown*) " unknown (" (udec *unk-count*) " functions)")
          (xbox-say 1 "API sets: " (udec *link-api-sets*) " import tables resolved, " (udec *link-api-sets-lacking*)
                    " with no host DLL")
          fmt-ok))))

(defun thread-env (teb stack-top stack-size)
  "the TEB at TEB of a thread whose stack is STACK-SIZE bytes below STACK-TOP, its TLS blocks made; GS at it"
  (declare (type u64 teb stack-top stack-size))
  (guest-zero (wrap 32 teb) +teb-size+)
  (mem-write 64 (+ teb #x08) stack-top :le)
  (mem-write 64 (+ teb #x10) (- stack-top stack-size) :le)
  (mem-write 64 (+ teb #x30) teb :le)
  (mem-write 64 (+ teb #x58) (+ teb +tls-slots+) :le)
  (dotimes (m *mod-count*)
    (when (/= (aref *mod-tls-index* m) #xFFFFFFFF)
      (mem-write 64 (+ teb +tls-slots+ (* 8 (aref *mod-tls-index* m))) (tls-block m) :le)))
  (setf (isa.x86:x86-gsbase *cpu*) teb))

(defun xbox-start ()
  "start the loaded title: the main thread, the modules attached, the executable's entry (to run)"
  (cpu-clear)
  (setq *tls-next* (+ +teb-base+ +teb-size+))
  (let ((top (- +stack-end+ 64)))
    (setf (gpr 4) top)
    (thread-env +teb-base+ +stack-end+ +main-stack-size+))
  (loop for k from 0 below *mod-count* do (module-attach (- *mod-count* 1 k)))
  ;; the entry: RSP + 8 a multiple of 16, the home space, the exit thunk as the return address
  (setf (gpr 4) (wrap 64 (- (logand (gpr 4) (lognot 15)) +x64-home+)))
  (cpu-push +exit-thunk+)
  (setf (isa.x86:x86-rip *cpu*) (aref *mod-entry* 0))
  (xbox-say 1 "entry " (hex (aref *mod-entry* 0) 8)))
