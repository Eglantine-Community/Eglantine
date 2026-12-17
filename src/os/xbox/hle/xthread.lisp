;;;; xthread.lisp - kernel32's threads and handles: CreateThread, ExitThread, Sleep, SwitchToThread, the thread ids, CloseHandle.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The bodies over thread.lisp (the threads on the machinery) and handle.lisp (the handle table). Their prototypes
;;;; are the Win32 ones [MSDOCS-CREATETHREAD], [MSDOCS-EXITTHREAD], [MSDOCS-SLEEP], [MSDOCS-SWITCHTOTHREAD],
;;;; [MSDOCS-GETCURRENTTHREADID], [MSDOCS-CLOSEHANDLE], [MSDOCS-GETEXITCODETHREAD]; the table of exports
;;;; (gen/exports.lisp) has none of them for kernel32 except CreateThread and CloseHandle, so each form gives :ret
;;;; and :args. A blocking body (Sleep) leaves the thread at the call (thread.lisp).
;;;;
;;;; Approximate: the stack size of a thread is the fixed +THREAD-STACK-SIZE+; a larger request fails
;;;; (ERROR_NOT_ENOUGH_MEMORY). CREATE_SUSPENDED fails (ERROR_INVALID_PARAMETER): there is no ResumeThread yet.

(in-package :os.xbox)

(defxhle "kernel32.dll" "CreateThread" :ret :addr
  :args ((attributes :addr) (stack :u64) (start :addr) (param :addr) (flags :u32) (tid :addr))
  (xt-create start param stack flags tid))

(defxhle "kernel32.dll" "ExitThread" :ret :void :args ((code :u32))
  (xt-exit *thr-current* code))

(defxhle "kernel32.dll" "GetCurrentThreadId" :ret :u32 :args ()
  (mem-read 32 (+ (isa.x86:x86-gsbase *cpu*) #x48) :le))

(defxhle "kernel32.dll" "Sleep" :ret :void :args ((milliseconds :u32))
  (xt-sleep milliseconds))

(defxhle "kernel32.dll" "SwitchToThread" :ret :i32 :args ()
  (xt-yield))

(defxhle "kernel32.dll" "GetExitCodeThread" :ret :i32 :args ((thread :addr) (code :addr))
  (xt-exit-code thread code))

(defxhle "kernel32.dll" "CloseHandle" :ret :i32 :args ((handle :addr))
  (cond ((= (handle-kind handle) +hk-thread+)
         (xt-release (handle-object handle))
         (handle-close handle)
         1)
        ((handle-close handle) 1)
        (t (xt-last-error +error-invalid-handle+) 0)))
