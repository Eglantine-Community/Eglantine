;; svctrace.lisp - the trace of the SVCs, the exceptions and the imports (*HORIZON-TRACE*, --log 4):
;; src/os/horizon/kernel/svc.lisp's DEFSVC line, kernel/thread.lisp's SVC-TRACE-LATE, kernel/boot.lisp's
;; FAULT-TRACE and loader/relocate.lisp's IMPORT-TRACE, SAY-SYMBOL-AT and SAY-WORDS-AROUND. The values to
;; check by hand:
;;  - an SVC's line: the thread's id, the SVC's name (ScarletNX's hos.svc), the address of the SVC (the pc
;;    less 4), x30, each argument in by the name of hos.svc (64-bit ones in 10 digits or more, 32-bit ones in
;;    8), and the result: InvalidAddress CC01, InvalidCurrentMemory D401, InvalidEnumValue F001, TimedOut
;;    EA01 (Switchbrew "Error codes", module 1). A signed argument of -1 is all ones;
;;  - Success and the trace off write no line;
;;  - a wait that ends with TimedOut names the SVC at the pc less 4 (svc #0x18, WaitSynchronization);
;;  - the module: "main" at 0x08000000. Its symbols: 1 "missing_fn" (global, undefined), 2 "weak_fn" (weak,
;;    undefined), 3 "here_fn" (global, defined at +0x100, size 0x40). Its jump slots at +0x4000, +0x4008,
;;    +0x4010 name them, its RELA table has a GLOB_DAT of symbol 1 at +0x4018 and a RELATIVE at +0x4020;
;;  - at the boot: missing_fn twice (the slot and the GLOB_DAT) and weak_fn, not here_fn;
;;  - at an exception at 0: the slots that hold 0 (all but here_fn's), and x30 as main+0x124;
;;  - at an exception in here_fn: the pc and the lr in their symbol, and the 9 words around the pc.
(in-package :os.horizon.kernel)

(defun cpu0 () (aref *k-cpu* 0))
(defun call (fn &rest args)
  "run the SVC FN with ARGS in X0.., as the SVC at 0x08000100 called from 0x08000200 -> X0"
  (let ((cpu (cpu0)))
    (loop for a in args for i from 0 do (setf (aref (a64-x cpu) i) a))
    (setf (aref (a64-x cpu) 30) #x08000204 (a64-pc cpu) #x08000104)
    (funcall fn cpu)
    (aref (a64-x cpu) 0)))
(defun show (what r) (format t "~A: ~X~%" what r))

(kernel-reset)
(setq *thr-current* 0)
(vm-reset)
(vm-change #x10000000 #x10000 7 ms-normal perm-rw ma-all 0)

;;; ---- the trace off: no line -------------------------------------------------------------------

(show "SetMemoryPermission off a page, the trace off" (call #'svc-set-memory-permission #x10000010 #x1000 1))
(setq *horizon-trace* 1)

;;; ---- SVCs ---------------------------------------------------------------------------------------

(show "SetMemoryPermission off a page" (call #'svc-set-memory-permission #x10000010 #x1000 1))
(show "SetMemoryPermission of free pages" (call #'svc-set-memory-permission #x20000000 #x1000 1))
(show "SetMemoryPermission of normal pages: Success, no line" (call #'svc-set-memory-permission #x10000000 #x1000 1))
(show "WaitForAddress of type 9: the value and the timeout -1" (call #'svc-wait-for-address #x10000000 9
                                                                     #xFFFFFFFF #xFFFFFFFFFFFFFFFF))

;;; ---- a wait that ends with a result -----------------------------------------------------------

(ww32 #x10000100 (logior #xD4000001 (ash #x18 5)))      ; svc #0x18
(setf (a64-pc (cpu0)) #x10000104 (aref (a64-x (cpu0)) 30) #x10000200)
(setf (aref *thr-wait* 0) wait-sync)
(format t "WaitSynchronization's wait ends with TimedOut~%")
(os-set-result 0 rc-timed-out)
(format t "the same wait ends with Success: no line~%")
(os-set-result 0 rc-ok)
(setf (aref *thr-wait* 0) wait-sleep)
(format t "SleepThread's wait ends: no line~%")
(os-set-result 0 rc-timed-out)

;;; ---- a module and its imports -----------------------------------------------------------------

(defconstant +base+ #x08000000)
(defun put-string (a s)
  (dotimes (i (length s)) (ww8 (+ a i) (char-code (char s i))))
  (ww8 (+ a (length s)) 0))
(defun put-sym (i name info shndx value size)
  (let ((s (+ +base+ #x1000 (* i +sym-size+))))
    (ww32 s name) (ww8 (+ s 4) info) (ww8 (+ s 5) 0) (ww8 (+ s 6) shndx) (ww8 (+ s 7) 0)
    (ww64 (+ s 8) value) (ww64 (+ s 16) size)))
(defun put-rela (a offset sym type addend)
  (ww64 a offset) (ww64 (+ a 8) (logior (ash sym 32) type)) (ww64 (+ a 16) addend))

(module-reset)
(let ((p (stage-alloc 8)))
  (dotimes (i 4) (mem-write 8 (+ p i) (char-code (char "main" i))))
  (setq *mod-count* 1)
  (os.horizon::module-clear 0)
  (setf (aref *mod-base* 0) +base+ (aref *mod-size* 0) #x10000 (aref *mod-name* 0) p (aref *mod-namelen* 0) 4))
(ww8 (+ +base+ #x2000) 0)
(put-string (+ +base+ #x2001) "missing_fn")
(put-string (+ +base+ #x2010) "weak_fn")
(put-string (+ +base+ #x2020) "here_fn")
(put-sym 0 0 0 0 0 0)
(put-sym 1 1 #x12 0 0 0)
(put-sym 2 #x10 #x22 0 0 0)
(put-sym 3 #x20 #x12 1 #x100 #x40)
(put-rela (+ +base+ #x3000) #x4000 1 +r-jump-slot+ 0)
(put-rela (+ +base+ #x3018) #x4008 2 +r-jump-slot+ 0)
(put-rela (+ +base+ #x3030) #x4010 3 +r-jump-slot+ 0)
(put-rela (+ +base+ #x3100) #x4018 1 +r-glob-dat+ 0)
(put-rela (+ +base+ #x3118) #x4020 0 +r-relative+ #x200)
(setf (aref *mod-symtab* 0) #x1000 (aref *mod-strtab* 0) #x2000 (aref *mod-nsyms* 0) 4
      (aref os.horizon::*mod-jmprel* 0) #x3000 (aref os.horizon::*mod-pltrelsz* 0) 72
      (aref os.horizon::*mod-pltrel* 0) os.horizon::dt-rela
      (aref os.horizon::*mod-rela* 0) #x3100 (aref os.horizon::*mod-relasz* 0) 48)

(format t "the imports at the boot: those no module defines~%")
(import-trace 0)

(ww64 (+ +base+ #x4000) 0)
(ww64 (+ +base+ #x4008) 0)
(ww64 (+ +base+ #x4010) (+ +base+ #x100))
(ww64 (+ +base+ #x4018) 0)
(ww64 (+ +base+ #x4020) (+ +base+ #x200))

;;; ---- an exception at 0 --------------------------------------------------------------------------

(let ((cpu (cpu0)))
  (dotimes (i 30) (setf (aref (a64-x cpu) i) (* i #x1111)))
  (setf (aref (a64-x cpu) 30) (+ +base+ #x124) (aref (a64-x cpu) 31) #x07FFFF00 (a64-pc cpu) 0)
  (format t "an exception at 0: x30, the registers, the slots that hold 0~%")
  (fault-trace cpu)
  (setf (aref (a64-x cpu) 30) #x20000000 (a64-pc cpu) #x10000000)
  (format t "an exception at another address, x30 in no module: no import lines~%")
  (fault-trace cpu))

;;; ---- an exception in a function -----------------------------------------------------------------

(let ((cpu (cpu0)))
  (dotimes (i 9) (ww32 (+ +base+ #x100 (* i 4)) (logior #xABCD0000 i)))
  (dotimes (i 30) (setf (aref (a64-x cpu) i) (* i #x1111)))
  (setf (aref (a64-x cpu) 30) (+ +base+ #x124) (aref (a64-x cpu) 31) #x07FFFF00
        (a64-pc cpu) (+ +base+ #x110))
  (format t "an exception in here_fn: the pc and the lr in their symbol, the 9 words around the pc~%")
  (fault-trace cpu))

(setq *horizon-trace* 0)
(format t "the trace off: an SVC that fails writes no line~%")
(show "SetMemoryPermission off a page" (call #'svc-set-memory-permission #x10000010 #x1000 1))
