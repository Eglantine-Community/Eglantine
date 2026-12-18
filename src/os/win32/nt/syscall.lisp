;;;; syscall.lisp - Wine's system calls: the numbers of an overriding ntdll.dll and win32u.dll, one thunk.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Wine's ntdll.dll and win32u.dll (README.md, start B) make each Nt*, NtUser* and NtGdi* export a
;;;; stub ([WINESRC] include/wine/asm.h, __ASM_SYSCALL_FUNC, x86-64):
;;;;
;;;;     4C 8B D1        mov r10, rcx
;;;;     B8 nn nn nn nn  mov eax, N
;;;;     F6 04 25 08 03 FE 7F 01   test byte [7FFE0308h], 1
;;;;     75 03           jne +3
;;;;     0F 05 C3        syscall; ret
;;;;     ...             call [7FFE1000h]; ret
;;;;
;;;; KUSER_SHARED_DATA+308h bit 0 set, and the syscall thunk's address at 7FFE1000h: every system call
;;;; lands on the one thunk with its number in EAX, its first argument in R10, the others in RDX, R8, R9
;;;; and on the stack 30h above RSP (the stub's return address is one more than a call's).
;;;;
;;;; The numbers are read from the stubs of the DLL loaded (SYSCALL-SCAN), not from a Wine tree: they are
;;;; given by Wine's build, and the DLL is what runs. A number's function is the virtual DLL's function of
;;;; the export's name (dll/ntdll.lisp, dll/win32u.lisp): one body for a virtual ntdll's export and for the
;;;; system call of that name. A number with no body is said by name once and returns
;;;; STATUS_NOT_IMPLEMENTED (C0000002h), never STATUS_SUCCESS.
;;;;
;;;; __wine_unix_call_dispatcher (ntdll's data export, [WINESRC] dlls/ntdll/unix/loader.c,
;;;; load_ntdll_functions) gets the unix-call thunk: (handle, code, args) -> NTSTATUS, the handle a Unix
;;;; library's (__wine_unixlib_handle for ntdll's own). No Unix library is described yet: a call is said
;;;; once a (handle, code) and returns STATUS_NOT_IMPLEMENTED.

(in-package :os.win32)

(defconstant +syscall-max+ #x2000 "the numbers: ntdll's from 0, win32u's from 1000h")
(defconstant +status-not-implemented+ #xC0000002)
(defconstant +ntdll-unixlib+ 1 "__wine_unixlib_handle of ntdll.dll")
(defconstant +unixlib-base+ #x100 "the Unix library handle of module M: +UNIXLIB-BASE+ + M")

(declaim (type (simple-array u32 (#.+syscall-max+)) *sys-fn* *sys-calls*)
         (type u32 *sys-count* *unix-said*))
(defparameter *sys-fn* (make-array +syscall-max+ :element-type 'u32 :initial-element 0))     ; index + 1, 0: none
(defparameter *sys-calls* (make-array +syscall-max+ :element-type 'u32 :initial-element 0))
(defparameter *sys-count* 0)       ; the numbers read
(defparameter *unix-said* 0)

(defun syscall-reset ()
  (dotimes (i +syscall-max+) (setf (aref *sys-fn* i) 0 (aref *sys-calls* i) 0))
  (setq *sys-count* 0 *unix-said* 0)
  nil)

(defun syscall-stub-number (a)
  "the system call number of the stub at A (4C 8B D1 B8 imm32), #xFFFFFFFF when A is not one"
  (declare (type u32 a))
  (if (and (= (mem-read 8 a) #x4C) (= (mem-read 8 (+ a 1)) #x8B) (= (mem-read 8 (+ a 2)) #xD1)
           (= (mem-read 8 (+ a 3)) #xB8))
      (mem-read 32 (+ a 4) :le)
      #xFFFFFFFF))

(defun syscall-scan (m)
  "the system call stubs module M exports (an overriding ntdll.dll or win32u.dll): each number bound to the
   virtual DLL's function of its export's name -> the count of numbers read"
  (declare (type u32 m))
  (let* ((base (aref *mod-base* m)) (rva (dir-rva m +dir-export+)) (d (+ base rva))
         (dllh (aref *mod-key* m)) (dll (aref *mod-name* m)) (got 0))
    (declare (type u32 got))
    (when (/= (dir-size m +dir-export+) 0)
      (dotimes (i (guest-ref pe-export nnames d))
        (let* ((s (wrap 32 (+ base (mem-read 32 (+ base (guest-ref pe-export names d) (* 4 i)) :le))))
               (o (mem-read 16 (+ base (guest-ref pe-export ordinals d) (* 2 i)) :le))
               (f (mem-read 32 (+ base (guest-ref pe-export funcs d) (* 4 o)) :le))
               (n (if (= f 0) #xFFFFFFFF (syscall-stub-number (wrap 32 (+ base f))))))
          (when (< n +syscall-max+)
            (let ((k (hle-resolve (name-hash dllh s (cstr-len s 256)))))
              (setq got (+ got 1))
              ;; Nt* and Zw* name one stub: the name whose function has a body keeps the number
              (when (and (>= k 0) (or (= (aref *sys-fn* n) 0) (< k w32-body-count)))
                (hle-bound (wrap 32 k) dll s 0)
                (setf (aref *sys-fn* n) (wrap 32 (+ k 1)))))))))
    (setq *sys-count* (+ *sys-count* got))
    (say 1 "win32: " (udec got) " system calls of " (text dll (cstr-len dll 256)))
    got))

(defun syscall-call ()
  "the syscall thunk: the function of the number in EAX, its arguments where a call would have them"
  (let* ((n (wrap 32 (gpr 0))) (fn (if (< n +syscall-max+) (aref *sys-fn* n) 0)))
    (declare (type u32 fn))
    (when (< n +syscall-max+) (setf (aref *sys-calls* n) (wrap 32 (+ (aref *sys-calls* n) 1))))
    (cond ((and (> fn 0) (<= fn w32-body-count))
           (setf (gpr 1) (gpr 10))
           (setf (gpr 4) (wrap 64 (+ (gpr 4) 8)))
           (hle-call (- fn 1))
           ;; RSP back, unless the body set the registers itself (NtContinue); a call that blocked is made
           ;; again from the thunk (thread.lisp), with the registers it came with
           (when (or (= *cpu-rip-set* 0) (= *thr-switch-pending* 1)) (setf (gpr 4) (wrap 64 (- (gpr 4) 8)))))
          (t
           (setq *hle-todo-calls* (+ *hle-todo-calls* 1))
           (when (or (>= n +syscall-max+) (= (aref *sys-calls* n) 1))
             (host-write-string "win32: system call ")
             (if (> fn 0) (hle-name (- fn 1)) (host-write-string "(no export)"))
             (say 0 " #" (hex n 1) " (" (hex (gpr 10) 1) ", " (hex (gpr 2) 1) ", " (hex (gpr 8) 1) ", "
                  (hex (gpr 9) 1) "): not implemented"))
           (setf (gpr 0) +status-not-implemented+)))
    nil))

(defun unixlib-load (addr buf len res)
  "NtQueryVirtualMemory's MemoryWineLoadUnixLib (1000, [WINESRC] include/winternl.h; dlls/winecrt0/unix_lib.c,
   __wine_init_unix_call): the module at ADDR gets a Unix library handle (a unixlib_handle_t, 8 bytes at BUF).
   No module's Unix library is described yet: each of its calls is said and refused (UNIXCALL-CALL)"
  (declare (type u64 addr buf len res))
  (let ((m -1))
    (declare (type (signed-byte 32) m))
    (dotimes (k *mod-count*) (when (= (aref *mod-base* k) addr) (setq m k)))
    (cond ((< m 0) +status-invalid-parameter+)
          ((< len 8) +status-info-length-mismatch+)
          (t (mem-write 64 buf (+ +unixlib-base+ m) :le)
             (when (/= res 0) (mem-write 64 res 8 :le))
             0))))

(defmacro define-win32-unix-dispatch ()
  "UNIXLIB-CALL: the defwin32-unix forms of the DLLs' files (win32.lisp), by the DLL's key and the code"
  `(defun unixlib-call (key code args)
     "the Unix library call CODE of the DLL whose key is KEY, ARGS its parameters -> 1 when a form has it (its
      NTSTATUS in RAX), 0 when none"
     (declare (type u64 key args) (type u32 code) (ignorable args))
     (cond ,@(loop for (dll c body) in (reverse *win32-unix*)
                   collect `((and (= key ,(dll-key-of dll)) (= code ,c))
                             (setf (gpr 0) (wrap 64 (progn ,@body)))
                             1))
           (t 0))))

(define-win32-unix-dispatch)

(defun unixcall-call ()
  "the unix-call thunk: __wine_unix_call (handle RCX, code EDX, args R8). ntdll's own library ([WINESRC]
   dlls/ntdll/unixlib.h, enum ntdll_unix_funcs; dlls/ntdll/unix/loader.c, unix_call_funcs): 2
   wine_dbg_write (args: str, len) said, its length the result; 7 system_time_precise (args: a LONGLONG)
   the system time. Every other call said, STATUS_NOT_IMPLEMENTED"
  (let ((h (gpr 1)) (code (wrap 32 (gpr 2))) (args (gpr 8)))
    (cond ((and (= h +ntdll-unixlib+) (= code 2))
           (let* ((s (mem-read 64 args :le)) (n (mem-read 32 (+ args 8) :le))
                  (m (if (and (> n 0) (= (mem-read 8 (+ s n -1)) 10)) (- n 1) n)))
             (say 0 "wine: " (text (wrap 32 s) (wrap 32 m)))
             (setf (gpr 0) n)))
          ((and (= h +ntdll-unixlib+) (= code 7))
           (mem-write 64 args (nt-system-time) :le)
           (setf (gpr 0) 0))
          ((and (>= h +unixlib-base+) (< h (+ +unixlib-base+ *mod-count*))
                (= (unixlib-call (aref *mod-key* (- h +unixlib-base+)) code args) 1))
           nil)
          (t
           (setq *hle-todo-calls* (+ *hle-todo-calls* 1))
           (when (< *unix-said* 64)
             (setq *unix-said* (+ *unix-said* 1))
             (host-write-string "win32: unix call ")
             (if (and (>= h +unixlib-base+) (< h (+ +unixlib-base+ *mod-count*)))
                 (let ((m (- h +unixlib-base+))) (say-on 0 (text (aref *mod-name* m) (aref *mod-namelen* m))))
                 (say-on 0 (hex h 1)))
             (say 0 " #" (udec code) " (" (hex args 1) ") from " (hex (mem-read 64 (gpr 4) :le) 1) ": not implemented"))
           (setf (gpr 0) +status-not-implemented+))))
  nil)

(defmacro syscall-data-set (m name value)
  "the 8-byte data export NAME (a string literal) of module M set to VALUE -> 1, 0 when M exports none"
  (let ((at (gensym "AT")) (a (gensym "A")))
    `(let ((,at (+ +buf-base+ #x7000)))
       (put-literal ,at ,name)
       (mem-write 8 (+ ,at ,(length name)) 0)
       (let ((,a (export-find ,m ,at 0)))
         (if (= ,a 0)
             (progn (say 0 "win32: " ,name " is not exported") 0)
             (progn (mem-write 64 ,a ,value :le) 1))))))

(defun kuser-syscall-init ()
  "KUSER_SHARED_DATA's system call fields: +308h bit 0 (call [7FFE1000h], not SYSCALL), +1000h the thunk"
  (mem-write 8 (+ +kuser-base+ #x308) (logior (mem-read 8 (+ +kuser-base+ #x308)) 1))
  (mem-write 64 (+ +kuser-base+ #x1000) +syscall-thunk+ :le)
  nil)
