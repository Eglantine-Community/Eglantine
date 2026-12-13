;;;; mspatcha.lisp - mspatcha.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mspatcha/mspatcha.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mspatcha.dll" :path "C:\\Windows\\System32\\mspatcha.dll")

;;; STUBS (tools/winspec): 16. A stub says its name at its first call and returns 0.
(defwin32-stdcall "ApplyPatchToFileA" :ret :i32 :args ((patch-file :addr) (old-file :addr) (new-file :addr) (apply-flags :u32)) :win-ret win-bool :win-args (win-lpcstr win-lpcstr win-lpcstr win-ulong))
(defwin32-stdcall "ApplyPatchToFileByBuffers" :ret :i32 :args ((patch-file-view :addr) (patch-file-size :u32) (old-file-view :addr) (old-file-size :u32) (new-file-buf :addr) (new-file-buf-size :u32) (new-file-size :addr) (new-file-time :addr) (apply-option-flags :u32) (progress-fn :addr) (progress-ctx :addr)) :win-ret win-bool :win-args (win-pbyte win-ulong win-pbyte win-ulong win-pbyte* win-ulong win-ulong* win-filetime* win-ulong win-ppatch_progress_callback win-pvoid))
(defwin32-stdcall "ApplyPatchToFileByHandles" :ret :i32 :args ((patch-file-hndl :addr) (old-file-hndl :addr) (new-file-hndl :addr) (apply-option-flags :u32)) :win-ret win-bool :win-args (win-handle win-handle win-handle win-ulong))
(defwin32-stdcall "ApplyPatchToFileByHandlesEx" :ret :i32 :args ((patch-file-hndl :addr) (old-file-hndl :addr) (new-file-hndl :addr) (apply-option-flags :u32) (progress-fn :addr) (progress-ctx :addr)) :win-ret win-bool :win-args (win-handle win-handle win-handle win-ulong win-ppatch_progress_callback win-pvoid))
(defwin32-stdcall "ApplyPatchToFileExA" :ret :i32 :args ((patch-file :addr) (old-file :addr) (new-file :addr) (apply-flags :u32) (progress-fn :addr) (progress-ctx :addr)) :win-ret win-bool :win-args (win-lpcstr win-lpcstr win-lpcstr win-ulong win-ppatch_progress_callback win-pvoid))
(defwin32-stdcall "ApplyPatchToFileExW" :ret :i32 :args ((patch-file-name :addr) (old-file-name :addr) (new-file-name :addr) (apply-option-flags :u32) (progress-fn :addr) (progress-ctx :addr)) :win-ret win-bool :win-args (win-lpcwstr win-lpcwstr win-lpcwstr win-ulong win-ppatch_progress_callback win-pvoid))
(defwin32-stdcall "ApplyPatchToFileW" :ret :i32 :args ((patch-file-name :addr) (old-file-name :addr) (new-file-name :addr) (apply-option-flags :u32)) :win-ret win-bool :win-args (win-lpcwstr win-lpcwstr win-lpcwstr win-ulong))
(defwin32-stdcall "GetFilePatchSignatureA" :ret :i32 :args ((filename :addr) (flags :u32) (data :addr) (ignore-range-count :u32) (ignore-range :addr) (retain-range-count :u32) (retain-range :addr) (bufsize :u32) (buffer :addr)) :win-ret win-bool :win-args (win-lpcstr win-ulong win-pvoid win-ulong win-ppatch_ignore_range win-ulong win-ppatch_retain_range win-ulong win-lpstr))
(defwin32-stdcall "GetFilePatchSignatureByBuffer" :ret :i32 :args ((file-buf :addr) (file-size :u32) (flags :u32) (options :addr) (ignore-range-count :u32) (ignore-range :addr) (retain-range-count :u32) (retain-range :addr) (bufsize :u32) (buffer :addr)) :win-ret win-bool :win-args (win-pbyte win-ulong win-ulong win-pvoid win-ulong win-ppatch_ignore_range win-ulong win-ppatch_retain_range win-ulong win-lpstr))
(defwin32-stdcall "GetFilePatchSignatureByHandle" :ret :i32 :args ((handle :addr) (flags :u32) (options :addr) (ignore-range-count :u32) (ignore-range :addr) (retain-range-count :u32) (retain-range :addr) (bufsize :u32) (buffer :addr)) :win-ret win-bool :win-args (win-handle win-ulong win-pvoid win-ulong win-ppatch_ignore_range win-ulong win-ppatch_retain_range win-ulong win-lpstr))
(defwin32-stdcall "GetFilePatchSignatureW" :ret :i32 :args ((filename :addr) (flags :u32) (data :addr) (ignore-range-count :u32) (ignore-range :addr) (retain-range-count :u32) (retain-range :addr) (bufsize :u32) (buffer :addr)) :win-ret win-bool :win-args (win-lpcwstr win-ulong win-pvoid win-ulong win-ppatch_ignore_range win-ulong win-ppatch_retain_range win-ulong win-lpwstr))
(defwin32-stdcall "NormalizeFileForPatchSignature" :ret :i32 :args ((file-buffer :addr) (file-size :u32) (flags :u32) (options :addr) (new-coff-base :u32) (new-coff-time :u32) (ignore-range-count :u32) (ignore-range :addr) (retain-range-count :u32) (retain-range :addr)) :win-ret win-int :win-args (win-pvoid win-ulong win-ulong win-patch_option_data* win-ulong win-ulong win-ulong win-ppatch_ignore_range win-ulong win-ppatch_retain_range))
(defwin32-stdcall "TestApplyPatchToFileA" :ret :i32 :args ((patch-file :addr) (old-file :addr) (apply-flags :u32)) :win-ret win-bool :win-args (win-lpcstr win-lpcstr win-ulong))
(defwin32-stdcall "TestApplyPatchToFileByBuffers" :ret :i32 :args ((patch-file-buf :addr) (patch-file-size :u32) (old-file-buf :addr) (old-file-size :u32) (new-file-size :addr) (apply-option-flags :u32)) :win-ret win-bool :win-args (win-byte* win-ulong win-byte* win-ulong win-ulong* win-ulong))
(defwin32-stdcall "TestApplyPatchToFileByHandles" :ret :i32 :args ((patch-file-hndl :addr) (old-file-hndl :addr) (apply-option-flags :u32)) :win-ret win-bool :win-args (win-handle win-handle win-ulong))
(defwin32-stdcall "TestApplyPatchToFileW" :ret :i32 :args ((patch-file-name :addr) (old-file-name :addr) (apply-option-flags :u32)) :win-ret win-bool :win-args (win-lpcwstr win-lpcwstr win-ulong))
