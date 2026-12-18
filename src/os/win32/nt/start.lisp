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
          (load-dll (literal-at (+ +buf-base+ #x7100) "apisetschema.dll") 16)
          (dotimes (k *mod-count*) (vm-note-image (aref *mod-base* k) (aref *mod-size* k)))
          (say 1 "win32: start B: " (udec *mod-count*) " modules, " (udec *sys-count*) " system calls")
          fmt-ok))))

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
    (let ((a (module-of-key (dll-hash (literal-at (+ +buf-base+ #x7100) "apisetschema.dll") 16))))
      (when (>= a 0)
        (mem-write 64 (+ +peb-base+ #x68) (section-find (wrap 32 a) (literal-at (+ +buf-base+ #x7100) ".apiset")) :le)))
    (let* ((top (- +stack-end+ #x28))
           (ctx (- (logand top (lognot 15)) +context-size+))
           (start (export-find m (literal-at (+ +buf-base+ #x7100) "RtlUserThreadStart") 0))
           (init (export-find m (literal-at (+ +buf-base+ #x7180) "LdrInitializeThunk") 0)))
      (declare (type u64 top ctx start init))
      (guest-zero (wrap 32 ctx) +context-size+)
      (mem-write 32 (+ ctx #x30) +context-full+ :le)
      (mem-write 32 (+ ctx #x34) #x1F80 :le)
      (mem-write 16 (+ ctx #x38) #x33 :le)
      (mem-write 16 (+ ctx #x42) #x2B :le)
      (mem-write 32 (+ ctx #x44) #x200 :le)
      (mem-write 64 (+ ctx #x80) (aref *mod-entry* 0) :le)
      (mem-write 64 (+ ctx #x88) +peb-base+ :le)
      (mem-write 64 (+ ctx #x98) top :le)
      (mem-write 64 (+ ctx #xF8) start :le)
      (mem-write 16 (+ ctx #x100) #x27F :le)
      (mem-write 32 (+ ctx #x118) #x1F80 :le)
      (mem-write 32 (+ ctx #x11C) #xFFFF :le)
      (setf (gpr 1) ctx)
      (setf (gpr 4) (- ctx 8))
      (setf (isa.x86:x86-rip *cpu*) init)
      (say 1 "win32: start B: LdrInitializeThunk " (hex init 8) " with the context at " (hex ctx 8)
           ", RtlUserThreadStart " (hex start 8) ", entry " (hex (aref *mod-entry* 0) 8))))
  nil)

(defun image-mapped (m)
  "module M was mapped by NtMapViewOfSection of an image section (nt/vm.lisp): known to
   NtQueryVirtualMemory, and its system calls read when it is win32u.dll"
  (declare (type u32 m))
  (vm-note-image (aref *mod-base* m) (aref *mod-size* m))
  (when (= (aref *mod-key* m) (dll-hash (literal-at (+ +buf-base+ #x7100) "win32u.dll") 10))
    (syscall-scan m))
  nil)
