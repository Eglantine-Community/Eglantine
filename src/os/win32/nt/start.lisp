;;;; start.lisp - start B: Wine's ntdll.dll loads the process, its system calls answered here.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; When ntdll.dll is overridden (--dll-dir, README.md "DLL override"), the machine maps only the
;;;; executable, Wine's ntdll.dll and apisetschema.dll, and Wine's own loader does the rest through the
;;;; system calls (nt/syscall.lisp). What Wine's Unix side does before its PE side runs, done here:
;;;;
;;;; - ntdll's data exports ([WINESRC] dlls/ntdll/unix/loader.c, load_ntdll_functions):
;;;;   __wine_syscall_dispatcher the syscall thunk, __wine_unix_call_dispatcher the unix-call thunk,
;;;;   __wine_unixlib_handle ntdll's Unix library's handle;
;;;; - the PEB's ApiSetMap (68h) the `.apiset` section of apisetschema.dll ([WINESRC]
;;;;   dlls/ntdll/unix/loader.c, load_apiset_dll; dlls/ntdll/unix/virtual.c, init_peb);
;;;; - KUSER_SHARED_DATA (nt/sysinfo.lisp's KUSER-INIT, syscall.lisp's KUSER-SYSCALL-INIT);
;;;; - the main thread's start ([WINESRC] dlls/ntdll/unix/signal_x86_64.c, call_init_thunk): a CONTEXT
;;;;   below the stack's top with Rcx the executable's entry, Rdx the PEB, Rsp StackBase - 28h, Rip
;;;;   RtlUserThreadStart, EFlags 200h, MxCsr 1F80h, FPU control word 27Fh; then LdrInitializeThunk
;;;;   with RCX the CONTEXT and RSP the CONTEXT - 8. LdrInitializeThunk ends with NtContinue of it
;;;;   ([WINESRC] dlls/ntdll/signal_x86_64.c, LdrInitializeThunk and signal_start_thread).

(in-package :os.win32)

(defmacro literal-at (at s)
  "the NUL-ended ASCII literal S at AT -> AT"
  (let ((a (gensym "A")))
    `(let ((,a ,at)) (put-literal ,a ,s) (mem-write 8 (+ ,a ,(length s)) 0) ,a)))

(defun wine-ntdll-p ()
  "start B: ntdll.dll is overridden"
  (override-p (literal-at (+ +buf-base+ #x7100) "ntdll.dll") 9))

(defun section-find (m name)
  "the address of the section of module M whose 8-byte name is the NUL-ended NAME, 0 when none"
  (declare (type u32 m name))
  (let* ((base (aref *mod-base* m)) (opt (aref *mod-opt* m)) (c (- opt (guest-sizeof coff-header)))
         (sec (+ opt (guest-ref coff-header optsize c))) (n (cstr-len name 8)) (r 0))
    (declare (type u64 r))
    (dotimes (i (guest-ref coff-header nsections c))
      (let ((s (wrap 32 (+ sec (* i (guest-sizeof pe-section))))))
        (when (and (= r 0) (bytes-same-p s name n) (or (= n 8) (= (mem-read 8 (+ s n)) 0)))
          (setq r (+ base (guest-ref pe-section vaddr s))))))
    r))

(declaim (type u32 *apiset-size*))
(defparameter *apiset-size* 0)      ; the API-set map's bytes at +apiset-base+, 0 none

(defun apiset-load ()
  "the .apiset section of the apisetschema.dll of a --dll-dir directory copied to +APISET-BASE+ (the image is
   not mapped: it has no relocations and wants a base above 4 GiB) -> its size, 0 when none"
  (let ((path (+ +buf-base+ #x4000)) (k 0) (more 1))
    (declare (type u32 k) (type u8 more))
    (setq *apiset-size* 0)
    (loop while (and (= more 1) (= *apiset-size* 0))
          do (let ((n (arg-item *opt-dll-dir* k 58 path)))
               (if (< n 0)
                   (setq more 0)
                   (let ((len (wrap 32 (+ n 17))))
                     (mem-write 8 (+ path n) 47)
                     (literal-at (+ path n 1) "apisetschema.dll")
                     (let ((h (host-file-open path len)))
                       (when (>= h 0)
                         (stage-reset)
                         (let* ((size (host-file-size h)) (f (if (> size 0) (stage-alloc (wrap 32 size)) 0)))
                           (when (and (/= f 0) (= (host-file-read h 0 f (wrap 32 size)) size))
                             (let ((coff (pe-check f size)))
                               (when (>= coff 0)
                                 (let* ((c (+ f coff)) (opt (+ c (guest-sizeof coff-header)))
                                        (sec (+ opt (guest-ref coff-header optsize c))))
                                   (dotimes (i (guest-ref coff-header nsections c))
                                     (let ((s (wrap 32 (+ sec (* i (guest-sizeof pe-section))))))
                                       (when (and (= *apiset-size* 0) (bytes= s ".apiset")
                                                  (<= (guest-ref pe-section raw-size s) +apiset-max+)
                                                  (<= (+ (guest-ref pe-section raw-ptr s) (guest-ref pe-section raw-size s)) size))
                                         (guest-move +apiset-base+ (+ f (guest-ref pe-section raw-ptr s))
                                                     (guest-ref pe-section raw-size s))
                                         (setq *apiset-size* (guest-ref pe-section raw-size s)))))))))
                           (host-file-close h)
                           (stage-reset)))))))
             (setq k (+ k 1)))
    (say 1 "win32: the API-set map, " (hex *apiset-size* 1) " bytes")
    *apiset-size*))

(declaim (type u32 *wine-ntdll*))
(defparameter *wine-ntdll* 0)       ; ntdll.dll's module

(defun wine-load ()
  "start B's modules after the executable (module 0): Wine's ntdll.dll and apisetschema.dll -> FMT-OK or a code"
  (let ((m (load-dll (literal-at (+ +buf-base+ #x7100) "ntdll.dll") 9)))
    (if (< m 0)
        (progn (say 0 "win32: ntdll.dll is overridden, but no --dll-dir has it") fmt-e-io)
        (let ((n (wrap 32 m)))
          (setq *wine-ntdll* n)
          (syscall-scan n)
          (let ((u (module-of-key (dll-hash (literal-at (+ +buf-base+ #x7100) "win32u.dll") 10))))
            (when (>= u 0) (syscall-scan (wrap 32 u))))
          (apiset-load)
          (dotimes (k *mod-count*) (vm-note-image (aref *mod-base* k) (aref *mod-size* k)))
          (say 1 "win32: start B: " (udec *mod-count*) " modules, " (udec *sys-count*) " system calls")
          fmt-ok))))

(defmacro wine-export (name)
  "the address Wine's ntdll.dll exports for the literal NAME"
  `(export-find *wine-ntdll* (literal-at (+ +buf-base+ #x7180) ,name) 0))

(defun start-context (top start arg)
  "a thread's start CONTEXT below TOP (its Rsp TOP, its Rip RtlUserThreadStart, Rcx START, Rdx ARG), as
   call_init_thunk makes it -> its address"
  (declare (type u64 top start arg))
  (let ((ctx (- (logand top (lognot 15)) +context-size+)))
    (declare (type u64 ctx))
    (guest-zero (wrap 32 ctx) +context-size+)
    (mem-write 32 (+ ctx #x30) +context-full+ :le)
    (mem-write 32 (+ ctx #x34) #x1F80 :le)
    (mem-write 16 (+ ctx #x38) #x33 :le)
    (mem-write 16 (+ ctx #x42) #x2B :le)
    (mem-write 32 (+ ctx #x44) #x200 :le)
    (mem-write 64 (+ ctx #x80) start :le)
    (mem-write 64 (+ ctx #x88) arg :le)
    (mem-write 64 (+ ctx #x98) top :le)
    (mem-write 64 (+ ctx #xF8) (wine-export "RtlUserThreadStart") :le)
    (mem-write 16 (+ ctx #x100) #x27F :le)
    (mem-write 32 (+ ctx #x118) #x1F80 :le)
    (mem-write 32 (+ ctx #x11C) #xFFFF :le)
    ctx))

(defun wine-start ()
  "start B's main thread: the PEB, the TEB, KUSER_SHARED_DATA, ntdll's data, LdrInitializeThunk to run"
  (cpu-clear)
  (w32-process-init)
  (kuser-init)
  (kuser-syscall-init)
  (thread-env +teb-base+ +stack-end+ +main-stack-size+ +main-tid+)
  ;; the TEB's StaticUnicodeString (1258h): its buffer the TEB's StaticUnicodeBuffer (1268h), 261 characters
  (mem-write 16 (+ +teb-base+ #x125A) 522 :le)
  (mem-write 64 (+ +teb-base+ #x1260) (+ +teb-base+ #x1268) :le)
  (let ((m *wine-ntdll*))
    (syscall-data-set m "__wine_syscall_dispatcher" +syscall-thunk+)
    (syscall-data-set m "__wine_unix_call_dispatcher" +unixcall-thunk+)
    (syscall-data-set m "__wine_unixlib_handle" +ntdll-unixlib+)
    (when (/= *apiset-size* 0) (mem-write 64 (+ +peb-base+ #x68) +apiset-base+ :le))
    (let ((ctx (start-context (- +stack-end+ #x28) (aref *mod-entry* 0) +peb-base+)))
      (setf (gpr 1) ctx)
      (setf (gpr 4) (- ctx 8))
      (setf (isa.x86:x86-rip *cpu*) (wine-export "LdrInitializeThunk"))
      (say 1 "win32: start B: LdrInitializeThunk " (hex (isa.x86:x86-rip *cpu*) 8) " with the context at " (hex ctx 8)
           ", entry " (hex (aref *mod-entry* 0) 8))))
  nil)

(defun image-mapped (m)
  "module M was mapped by NtMapViewOfSection of an image section (nt/vm.lisp): known to
   NtQueryVirtualMemory, and its system calls read when it is win32u.dll"
  (declare (type u32 m))
  (vm-note-image (aref *mod-base* m) (aref *mod-size* m))
  (when (= (aref *mod-key* m) (dll-hash (literal-at (+ +buf-base+ #x7100) "win32u.dll") 10))
    (syscall-scan m))
  nil)

;;; ---- a new thread ------------------------------------------------------------------------------------------

(defun thread-new (start arg reserve suspended)
  "a new thread that runs START (ARG): its block, its stack (RESERVE bytes, 1 MiB at least), its start
   CONTEXT -> its index, +MAX-THREADS+ when none is free"
  (declare (type u64 start arg reserve) (type u8 suspended))
  (let ((i *thr-count*) (size (align-up (max reserve #x100000) #x10000)))
    (declare (type u32 i) (type u64 size))
    (dotimes (k *thr-count*)
      (when (and (= i *thr-count*) (= (aref *thr-state* k) +thr-exited+)) (setq i (wrap 32 k))))
    (cond ((or (>= i +max-threads+) (< (- *thr-stack-next* size) +stack-base+)) +max-threads+)
          (t
           (let* ((top *thr-stack-next*) (teb (thread-teb i)))
             (declare (type u64 top teb))
             (setq *thr-stack-next* (- top size))
             (when (= i *thr-count*) (setq *thr-count* (+ i 1)))
             (setf (aref *thr-state* i) +thr-run+ (aref *thr-suspend* i) (if (= suspended 1) 1 0)
                   (aref *thr-stack-low* i) (- top size) (aref *thr-exit* i) #x103 (aref *thr-wake-at* i) 0
                   (aref *thr-timed-out-at* i) 0)
             (let ((saved-gs (isa.x86:x86-gsbase *cpu*)))
               (thread-env teb top size (thread-id-of i))
               (setf (isa.x86:x86-gsbase *cpu*) saved-gs))
             (mem-write 16 (+ teb #x125A) 522 :le)
             (mem-write 64 (+ teb #x1260) (+ teb #x1268) :le)
             ;; its registers: those of a fresh CPU, then the start CONTEXT
             (dotimes (r 16) (setf (aref *thr-gpr* (+ (* i 16) r)) 0 (aref *thr-ymmh* (+ (* i 16) r)) 0))
             (guest-zero (wrap 32 (+ teb +fx-offset+)) 512)
             (mem-write 16 (+ teb +fx-offset+) #x27F :le)
             (mem-write 32 (+ teb +fx-offset+ #x18) #x1F80 :le)
             (mem-write 32 (+ teb +fx-offset+ #x1C) #xFFFF :le)
             (let ((ctx (start-context top start arg)))
               (setf (aref *thr-gpr* (+ (* i 16) 1)) ctx (aref *thr-gpr* (+ (* i 16) 4)) (- ctx 8)
                     (aref *thr-rip* i) (wine-export "LdrInitializeThunk") (aref *thr-rflags* i) #x202
                     (aref *thr-fs* i) 0 (aref *thr-gs* i) teb))
             i)))))
