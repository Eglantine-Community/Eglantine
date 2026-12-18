;;;; process.lisp - a Windows process: the program and its DLLs loaded, the PEB, the TEB, the main thread.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (w32-load-program) loads the PE32+ executable the command line names (module 0), then the
;;;; DLLs it needs (LOAD-DLL: an override, a virtual DLL, the program's directory; dlls.lisp),
;;;; each loaded DLL's own the same way, then binds every module's imports -> FMT-OK or a
;;;; negative code. (w32-start) makes the process's blocks and its main thread and starts it:
;;;;
;;;; - the PEB (layout.lisp's offsets): ImageBaseAddress (10h), ProcessParameters (20h),
;;;;   NumberOfProcessors (B8h) 1, OSMajorVersion (118h) 10, OSMinorVersion 0, OSBuildNumber
;;;;   19045, OSPlatformId 2 (VER_PLATFORM_WIN32_NT): Windows 10 22H2 *(unverified: the build
;;;;   number from memory)*;
;;;; - RTL_USER_PROCESS_PARAMETERS, normalized (Flags 1: its strings' Buffers are addresses):
;;;;   CurrentDirectory (38h) "C:\", ImagePathName (60h) "C:\" and the file's name, CommandLine
;;;;   (70h) the image path (quoted when it has a space), a space and --args, Environment (80h)
;;;;   empty, UTF-16LE: a byte of the command line is one character (Latin-1; UTF-8 is not
;;;;   decoded yet);
;;;; - the main thread's TEB: NT_TIB's StackBase (08h), StackLimit (10h), Self (30h), ClientId
;;;;   (40h: the process 10h, the thread 14h), ThreadLocalStoragePointer (58h) the slot array, its
;;;;   blocks the modules' TLS templates ([PECOFF] the TLS directory), Peb (60h),
;;;;   DeallocationStack (1478h); GS points at it, as Windows x64 does;
;;;; - each module's TLS callbacks and DllMain (DLL_PROCESS_ATTACH), the last loaded first, then
;;;;   the executable's entry with the exit thunk as its return address: when it returns, the
;;;;   program exits with its EAX as the code.

(in-package :os.win32)

(declaim (type u32 *opt-dll-dir* *opt-dll-override* *opt-args* *opt-nls-dir* *prog-path* *prog-len* *prog-dir-len*))
(defparameter *opt-dll-dir* #xFFFFFFFF)       ; --dll-dir: the argument's index, #xFFFFFFFF none
(defparameter *opt-dll-override* #xFFFFFFFF)  ; --dll-override
(defparameter *opt-args* #xFFFFFFFF)          ; --args
(defparameter *opt-nls-dir* #xFFFFFFFF)       ; --nls-dir: Wine's .nls files (nt/reg.lisp)
(defparameter *prog-path* 0)                  ; the executable's host path (+buf-base+)
(defparameter *prog-len* 0)
(defparameter *prog-dir-len* 0)               ; its directory's length, the last slash's index

(defconstant +pid+ #x10)
(defconstant +main-tid+ #x14)

;;; ---- the files ----------------------------------------------------------------------------------

(defun host-file-exists-p (path len)
  (declare (type u32 path len))
  (let ((h (host-file-open path len)))
    (when (>= h 0) (host-file-close h))
    (>= h 0)))

(defun load-image (path len)
  "the PE32+ image of the host file named by the LEN bytes at PATH loaded -> its module, or a negative code;
   the staging area made empty again"
  (declare (type u32 path len))
  (stage-reset)
  (let ((r (pe-load path len)))
    (stage-reset)
    r))

(defun arg-item (i k sep dst)
  "item K (from 0) of command-line argument I split at the byte SEP, written at DST -> its length, -1 when
   there is none"
  (declare (type u32 i k sep dst))
  (let* ((all (+ dst 1024)) (n (host-arg i all 1024)) (item 0) (len 0) (r -1))
    (declare (type u32 item len) (type (signed-byte 32) r))
    (dotimes (j (max n 0))
      (let ((c (mem-read 8 (+ all j))))
        (cond ((= c sep) (when (= item k) (setq r len)) (setq item (+ item 1) len 0))
              ((= item k) (mem-write 8 (+ dst len) c) (setq len (+ len 1))))))
    (when (and (> n 0) (= item k)) (setq r len))
    r))

(defun override-p (name len)
  "the DLL file NAME (LEN bytes) is overridden: there is a --dll-dir, and --dll-override is absent, \"all\",
   or names it among its names split by \",\" (case ignored)"
  (declare (type u32 name len))
  (cond ((= *opt-dll-dir* #xFFFFFFFF) nil)
        ((= *opt-dll-override* #xFFFFFFFF) t)
        (t (let ((buf (+ +buf-base+ #x8000)) (k 0) (hit 0) (more 1) (h (dll-hash name len)))
             (declare (type u32 k) (type u8 hit more))
             (loop while (and (= more 1) (= hit 0))
                   do (let ((n (arg-item *opt-dll-override* k 44 buf)))
                        (cond ((< n 0) (setq more 0))
                              ((and (= n 3) (lower-prefix-p buf 3 "all")) (setq hit 1))
                              ((= (dll-hash buf (wrap 32 n)) h) (setq hit 1)))
                        (setq k (+ k 1))))
             (= hit 1)))))

(defun load-dll (name len)
  "the DLL file NAME (LEN bytes, lower case) loaded from an override directory when it is overridden, else,
   when no virtual DLL has its name, from the program's directory -> its module, -1 when none"
  (declare (type u32 name len))
  (let ((path (+ +buf-base+ #x4000)) (r -1))
    (declare (type (signed-byte 32) r))
    (when (override-p name len)
      (let ((k 0) (more 1))
        (declare (type u32 k) (type u8 more))
        (loop while (and (= more 1) (< r 0))
              do (let ((n (arg-item *opt-dll-dir* k 58 path)))
                   (if (< n 0)
                       (setq more 0)
                       (progn
                         (mem-write 8 (+ path n) 47)
                         (guest-move (+ path n 1) name len)
                         (when (host-file-exists-p path (+ n 1 len))
                           (setq r (load-image path (+ n 1 len)))
                           (say 1 "win32: " (text name len) " from " (text path (+ n 1 len)) " (an override)"))))
                   (setq k (+ k 1))))))
    (when (and (< r 0) (not (hle-dll-p (dll-hash name len))))
      (guest-move path *prog-path* *prog-dir-len*)
      (mem-write 8 (+ path *prog-dir-len*) 47)
      (guest-move (+ path *prog-dir-len* 1) name len)
      (when (host-file-exists-p path (+ *prog-dir-len* 1 len))
        (setq r (load-image path (+ *prog-dir-len* 1 len)))))
    (when (>= r 0) (load-deps-of (wrap 32 r)))
    r))

(defun load-deps-of (m)
  "the DLLs module M imports that no module is yet, loaded (LOAD-DLL)"
  (declare (type u32 m))
  (do-imports (m dll lookup iat)
    (let* ((n (cstr-len dll 256)) (dllh (dll-hash dll n)))
      (when (and (< (module-of-key dllh) 0) (< *mod-count* +max-modules+))
        (let* ((name (+ +buf-base+ (* 256 (+ 64 (logand *mod-count* 63))))) (len (dll-file-name dll n name)))
          (load-dll name len))))))

(defun export-forward (m at)
  "the address the forwarder string at AT (\"DLL.name\" or \"DLL.#ordinal\") of module M names: the export of
   a loaded module (loaded now when it is not yet), else the virtual DLL's thunk; 0 when neither has it"
  (declare (type u32 m) (type u64 at) (ignorable m))
  (let* ((s (wrap 32 at)) (n (cstr-len s 512)) (dot 0) (dll (+ +buf-base+ #x6000)) (file (+ +buf-base+ #x6200)))
    (declare (type u32 dot))
    (dotimes (i n) (when (= (mem-read 8 (+ s i)) 46) (setq dot i)))
    (guest-move dll s dot)
    ;; the DLL part and ".dll"
    (mem-write 8 (+ dll dot) 46) (mem-write 8 (+ dll dot 1) 100) (mem-write 8 (+ dll dot 2) 108)
    (mem-write 8 (+ dll dot 3) 108) (mem-write 8 (+ dll dot 4) 0)
    (let* ((dn (+ dot 4)) (dllh (dll-hash dll dn)) (name (+ s dot 1)) (by-ord (= (mem-read 8 name) 35))
           (ordinal 0) (owner (module-of-key dllh)) (a 0))
      (declare (type u32 ordinal) (type u64 a))
      (when by-ord
        (loop for i from 1 below (- n dot 1)
              do (setq ordinal (wrap 32 (+ (* ordinal 10) (- (mem-read 8 (+ name i)) 48))))))
      (when (and (< owner 0) (< *mod-count* +max-modules+))
        (let ((fl (dll-file-name dll dn file)))
          (when (>= (load-dll file fl) 0) (setq owner (module-of-key dllh)))))
      (when (>= owner 0) (setq a (export-find (wrap 32 owner) (if by-ord 0 name) ordinal)))
      (if (/= a 0)
          a
          (let ((k (hle-resolve (if by-ord (ordinal-hash dllh ordinal) (name-hash dllh name (cstr-len name 256))))))
            (cond ((>= k 0)
                   (hle-bound (wrap 32 k) dll (if by-ord 0 name) ordinal)
                   (+ +thunk-base+ (* 16 k)))
                  (t (say 1 "win32: the forward " (text s n) " names nothing loaded or virtual")
                     0)))))))

;;; ---- the program --------------------------------------------------------------------------------

(defun w32-load-program (image)
  "the executable command-line argument IMAGE names, its DLLs, their imports bound -> FMT-OK or a negative code"
  (declare (type u32 image))
  (pe-reset)
  (hle-boot)
  (stage-reset)
  (setq *prog-path* +buf-base+)
  (let ((n (host-arg image +buf-base+ 4000)))
    (if (<= n 0)
        fmt-e-io
        (progn
          (setq *prog-len* (wrap 32 n) *prog-dir-len* 0)
          (mem-write 8 (+ +buf-base+ n) 0)
          (dotimes (i *prog-len*) (when (= (mem-read 8 (+ +buf-base+ i)) 47) (setq *prog-dir-len* i)))
          (let ((r (load-image +buf-base+ *prog-len*)))
            (if (< r 0)
                r
                (if (wine-ntdll-p)
                    (wine-load)
                    (let ((m 0))
                      (declare (type u32 m))
                      (load-deps-of 0)
                      (loop while (< m *mod-count*) do (pe-link m) (setq m (+ m 1)))
                      (say 1 "win32: " (udec *mod-count*) " modules; imports: " (udec *link-module*) " from modules, "
                           (udec *link-hle*) " virtual, " (udec *link-unknown*) " unknown (" (udec *unk-count*) " functions)")
                      fmt-ok))))))))

;;; ---- the process's blocks -------------------------------------------------------------------------

(declaim (type u32 *pstr-top*))
(defparameter *pstr-top* +pstr-base+)

(defun ustr-set (at buf bytes)
  "the UNICODE_STRING at AT: BYTES bytes at BUF (a NUL after them, outside its Length)"
  (declare (type u32 at buf bytes))
  (mem-write 16 at bytes :le)
  (mem-write 16 (+ at 2) (+ bytes 2) :le)
  (mem-write 64 (+ at 8) buf :le))

(defun pstr-widen (src n)
  "N bytes at SRC as UTF-16LE characters at the next free place of the parameters' strings -> its address"
  (declare (type u32 src n))
  (let ((at *pstr-top*))
    (dotimes (i n) (mem-write 16 (+ at (* 2 i)) (mem-read 8 (+ src i)) :le))
    (mem-write 16 (+ at (* 2 n)) 0 :le)
    (setq *pstr-top* (wrap 32 (align-up (+ at (* 2 n) 2) 16)))
    at))

(defun w32-image-path (dst)
  "\"C:\\\" and the executable's file name at DST -> its length"
  (declare (type u32 dst))
  (let ((n (- *prog-len* *prog-dir-len* 1)))
    (mem-write 8 dst 67) (mem-write 8 (+ dst 1) 58) (mem-write 8 (+ dst 2) 92)
    (guest-move (+ dst 3) (+ *prog-path* *prog-dir-len* 1) n)
    (+ n 3)))

(defun w32-process-init ()
  "the PEB and the process parameters"
  (guest-zero +peb-base+ (- +pstr-end+ +peb-base+))
  (setq *pstr-top* +pstr-base+)
  (let* ((p +params-base+) (tmp (+ +buf-base+ #x8000)) (n (w32-image-path tmp)) (space 0))
    (declare (type u32 space))
    (mem-write 64 (+ +peb-base+ #x10) (aref *mod-base* 0) :le)
    (mem-write 64 (+ +peb-base+ #x20) p :le)
    (mem-write 32 (+ +peb-base+ #xB8) 1 :le)
    (mem-write 32 (+ +peb-base+ #x118) 10 :le)
    (mem-write 32 (+ +peb-base+ #x11C) 0 :le)
    (mem-write 32 (+ +peb-base+ #x120) 19045 :le)
    (mem-write 32 (+ +peb-base+ #x124) 2 :le)
    (mem-write 32 p #x1000 :le)
    (mem-write 32 (+ p 4) #x1000 :le)
    (mem-write 32 (+ p 8) 1 :le)
    (ustr-set (+ p #x60) (pstr-widen tmp n) (* 2 n))
    (ustr-set (+ p #x38) (pstr-widen tmp 3) 6)
    ;; the command line: the image path, quoted when it has a space, then --args
    (dotimes (i n) (when (= (mem-read 8 (+ tmp i)) 32) (setq space 1)))
    (let ((c (+ tmp #x1000)) (k 0))
      (declare (type u32 k))
      (when (= space 1) (mem-write 8 c 34) (setq k 1))
      (guest-move (+ c k) tmp n)
      (setq k (+ k n))
      (when (= space 1) (mem-write 8 (+ c k) 34) (setq k (+ k 1)))
      (when (/= *opt-args* #xFFFFFFFF)
        (let ((a (host-arg *opt-args* (+ c k 1) 3000)))
          (when (> a 0) (mem-write 8 (+ c k) 32) (setq k (wrap 32 (+ k 1 a))))))
      (ustr-set (+ p #x70) (pstr-widen c k) (* 2 k)))
    ;; an empty environment: two NULs
    (mem-write 64 (+ p #x80) (pstr-widen tmp 0) :le)
    nil))

(defun thread-env (teb stack-top stack-size tid)
  "the block at TEB of the thread TID whose stack is STACK-SIZE bytes below STACK-TOP: its TEB, its TLS slot
   array and blocks; GS at it"
  (declare (type u64 teb stack-top stack-size) (type u32 tid))
  (guest-zero (wrap 32 teb) +teb-block+)
  (mem-write 64 (+ teb #x08) stack-top :le)
  (mem-write 64 (+ teb #x10) (- stack-top stack-size) :le)
  (mem-write 64 (+ teb #x30) teb :le)
  (mem-write 64 (+ teb #x40) +pid+ :le)
  (mem-write 64 (+ teb #x48) tid :le)
  (mem-write 64 (+ teb #x58) (+ teb +tls-slots+) :le)
  (mem-write 64 (+ teb #x60) +peb-base+ :le)
  (mem-write 64 (+ teb #x1478) (- stack-top stack-size) :le)
  (setq *tls-next* (+ teb +tls-blocks+))
  (dotimes (m *mod-count*)
    (when (/= (aref *mod-tls-index* m) #xFFFFFFFF)
      (mem-write 64 (+ teb +tls-slots+ (* 8 (aref *mod-tls-index* m))) (tls-block m) :le)))
  (when (> *tls-next* (+ teb +teb-block+))
    (say 0 "win32: the TLS blocks need " (hex (- *tls-next* teb +tls-blocks+) 1) " bytes, more than a thread's block has"))
  (setf (isa.x86:x86-gsbase *cpu*) teb))

(defun w32-start ()
  "start the loaded program: the PEB, the main thread, the modules attached, the executable's entry (to run)"
  (cpu-clear)
  (w32-process-init)
  (let ((top (- +stack-end+ 64)))
    (setf (gpr 4) top)
    (thread-env +teb-base+ +stack-end+ +main-stack-size+ +main-tid+))
  (loop for k from 0 below *mod-count* do (module-attach (- *mod-count* 1 k)))
  ;; the entry: RSP + 8 a multiple of 16, the home space, the exit thunk as the return address
  (setf (gpr 4) (wrap 64 (- (logand (gpr 4) (lognot 15)) +x64-home+)))
  (cpu-push +exit-thunk+)
  (setf (isa.x86:x86-rip *cpu*) (aref *mod-entry* 0))
  (say 1 "win32: entry " (hex (aref *mod-entry* 0) 8)))

(defun w32-exit (code)
  "the process ends with CODE"
  (declare (type u32 code))
  (say 1 "win32: the program exited (" (udec code) ")")
  (setq *cpu-stopped* 1 *exit-code* code *cpu-rip-set* 1)
  nil)
