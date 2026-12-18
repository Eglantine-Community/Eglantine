;;;; win32.lisp - the forms of the virtual DLLs: a DLL, its functions as hooks, its data, the API sets.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each file of dll/ is one DLL (tools/winspec makes its stubs from Wine's spec, [WINESRC]):
;;;;
;;;;   (defwin32-dll "kernel32.dll" :path "C:\\Windows\\System32\\kernel32.dll")
;;;;
;;;; first, then its exports, each a top-level form that names it:
;;;;
;;;;   (defwin32-stdcall "NAME" [:ordinal N] [:noname t] [:private t] [:forward "dll.name"]
;;;;                     :ret TYPE :args ((NAME TYPE) ...) [:variadic 1] [:effects E] [:install I]
;;;;     BODY...)
;;;;
;;;; and the same with defwin32-cdecl (also winebuild's varargs, :variadic 1), defwin32-thiscall and
;;;; defwin32-fastcall: the convention the 32-bit build would use, kept for it; on x86-64 every one
;;;; is the Windows x64 convention (:win64, src/core/hook.lisp). The prototype is the shared grammar's
;;;; (:ret, :args, :variadic, :effects); a function is installed by :import (an import of the DLL,
;;;; or what GetProcAddress gives, bound to its thunk) as :thunk by default, :inline allowed where a
;;;; compiler would expand the function in place (memcpy, memset, strlen: the Orbis libc's marking),
;;;; a thunk until a recompiler takes the call site over. A stub's prototype is Wine's argument kinds
;;;; (long :i64, ptr str wstr :addr, ...) and :ret :u64, which Wine's spec does not give: the whole
;;;; RAX; filling a function gives its documented prototype. :ordinal is the export's ordinal, :noname
;;;; an export by ordinal only (its name "#ORDINAL" when it has none), :private one an import library
;;;; leaves out, :forward the export another DLL's ("DLL.name", or "DLL.#ORDINAL").
;;;;
;;;;   (defwin32-stub "NAME" [:ordinal N] ...)            a function Wine knows no prototype of
;;;;   (defwin32-extern "NAME" [:forward "dll.name"])     a data export
;;;;   (defwin32-variable "NAME" :values (W ...))         a data export of 32-bit words, its values
;;;;   (defwin32-equate "NAME" :value N)                  an absolute symbol
;;;;   (defwin32-apiset "api-ms-win-..." :hosts ("kernelbase.dll" ...))   an API set and its host DLLs
;;;;
;;;; A prototype made from Wine's C source also keeps its Windows types, for later analysis:
;;;; :win-ret SYMBOL :win-args (SYMBOL ...), each win-<the C type> (win-dword, win-lpcwstr, win-void*;
;;;; nil where the type was not read); types.lisp says what each one is:
;;;;
;;;;   (defwin32-type win-lpcwstr :hook :addr :kind :alias :c "LPCWSTR")
;;;;
;;;; A DLL's resources (its .rsrc: string tables, version information, dialogs, menus) may be
;;;; described in its file too, by forms of their own (none yet; README.md).
;;;;
;;;; The forms fill tables at transpile time (*WIN32-DLLS*, *WIN32-EXPORTS*, *WIN32-APISETS*) and
;;;; declare each function in core's *HOOK-DECLS* with :abi :win64 and :dll; a body is kept with its
;;;; export. A machine's DLL manager (to come, with the Xbox Series' loader: README.md) makes the
;;;; modules, the thunks and the dispatch from them. A name defined twice in a DLL is an error.

(in-package :os.win32)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *win32-dll* nil "the DLL of the file being read: its defwin32-dll's")
  (defvar *win32-dlls* nil "((dll path) ...): the virtual DLLs, newest first")
  (defvar *win32-exports* (make-hash-table :test #'equal) "\"dll!name\" -> its entry (a plist)")
  (defvar *win32-export-order* nil "(\"dll!name\" ...): the entries, newest first")
  (defvar *win32-apisets* (make-hash-table :test #'equal) "API set name -> its host DLLs")
  (defvar *win32-types* (make-hash-table :test #'eq) "win-<type> -> (:hook TYPE :kind KIND :c WORDS ...)")
  (defvar *win32-unix* nil "((dll code body) ...): the Unix library calls of the DLLs (defwin32-unix), newest first")

  (defun win32-key (dll name) (concatenate 'string (string-downcase dll) "!" name))

  (defun win32-current (form name)
    (or *win32-dll* (error "~A ~S: no defwin32-dll before it" form name)))

  (defun win32-record (dll name entry)
    (let ((key (win32-key dll name)))
      (when (gethash key *win32-exports*) (error "~A!~A: defined twice" dll name))
      (setf (gethash key *win32-exports*) entry)
      (push key *win32-export-order*)
      nil))

  (defun win32-def-function (conv form name items)
    "the function NAME of the current DLL, by the convention CONV: declared as a hook and recorded"
    (let ((dll (win32-current form name)))
      (multiple-value-bind (plist body) (hook-split items)
        (let ((where (format nil "~A!~A" dll name)))
          (unless (getf plist :ret)
            (if (eq conv :stub)
                (setq plist (list* :ret :u64 :args () plist))
                (error "~A: no :ret" where)))
          (hook-check-proto where plist)
          (hook-check-via where plist '(:import) :import)
          (let ((install (hook-check-install where plist '(:thunk :inline) :thunk)))
            (hook-declare name (list :abi :win64 :dll dll :conv conv
                                     :ret (getf plist :ret) :args (getf plist :args)
                                     :variadic (or (getf plist :variadic) 0)
                                     :effects (or (getf plist :effects) :any)
                                     :via :import :install install))
            (win32-record dll name (list :dll dll :name name :kind :function :conv conv
                                         :ordinal (getf plist :ordinal) :noname (getf plist :noname)
                                         :private (getf plist :private) :forward (getf plist :forward)
                                         :win-ret (getf plist :win-ret) :win-args (getf plist :win-args)
                                         :proto plist :install install :body body)))))))

  (defun win32-def-data (kind form name plist)
    (let ((dll (win32-current form name)))
      (win32-record dll name (list* :dll dll :name name :kind kind plist))))

  (defun win32-find-export (dll name) (gethash (win32-key dll name) *win32-exports*))

  (defun win32-dll-exports (dll)
    "DLL's entries, in the order of its file"
    (let ((prefix (win32-key dll "")))
      (loop for key in (reverse *win32-export-order*)
            when (and (> (length key) (length prefix)) (string= prefix key :end2 (length prefix)))
              collect (gethash key *win32-exports*))))

  (defun win32-apiset-host (name) (first (gethash (string-downcase name) *win32-apisets*))))

(defmacro defwin32-dll (dll &key path)
  (when (find dll *win32-dlls* :key #'first :test #'string-equal) (error "~A: defwin32-dll twice" dll))
  (unless path (error "~A: no :path" dll))
  (push (list dll path) *win32-dlls*)
  (setq *win32-dll* dll)
  nil)

(defmacro defwin32-stdcall (name &rest items) (win32-def-function :stdcall 'defwin32-stdcall name items))
(defmacro defwin32-cdecl (name &rest items) (win32-def-function :cdecl 'defwin32-cdecl name items))
(defmacro defwin32-thiscall (name &rest items) (win32-def-function :thiscall 'defwin32-thiscall name items))
(defmacro defwin32-fastcall (name &rest items) (win32-def-function :fastcall 'defwin32-fastcall name items))
(defmacro defwin32-stub (name &rest items) (win32-def-function :stub 'defwin32-stub name items))
(defmacro defwin32-extern (name &rest plist) (win32-def-data :extern 'defwin32-extern name plist))
(defmacro defwin32-variable (name &rest plist) (win32-def-data :variable 'defwin32-variable name plist))
(defmacro defwin32-equate (name &rest plist) (win32-def-data :equate 'defwin32-equate name plist))

;; (defwin32-unix CODE body...): function CODE of the Unix library of the file's DLL (Wine's __wine_unix_call,
;; nt/syscall.lisp's UNIXCALL-CALL). The body has ARGS, the address of the call's parameters (u64), and gives an
;; NTSTATUS. A code no form names is said and refused.
(defmacro defwin32-unix (code &body body)
  (unless *win32-dll* (error "defwin32-unix ~D: no defwin32-dll before it" code))
  (when (find-if (lambda (e) (and (string-equal (first e) *win32-dll*) (eql (second e) code))) *win32-unix*)
    (error "~A: defwin32-unix ~D twice" *win32-dll* code))
  (push (list *win32-dll* code body) *win32-unix*)
  nil)

(defmacro defwin32-apiset (name &key hosts)
  (setf (gethash (string-downcase name) *win32-apisets*) hosts)
  nil)

(defmacro defwin32-type (sym &rest plist)
  (when (gethash sym *win32-types*) (error "~S: defwin32-type twice" sym))
  (setf (gethash sym *win32-types*) plist)
  nil)
