;;;; t2embed.lisp - t2embed.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/t2embed/t2embed.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "t2embed.dll" :path "C:\\Windows\\System32\\t2embed.dll")

;;; STUBS (tools/winspec): 25. A stub says its name at its first call and returns 0.
(defwin32-stub "TTCharToUnicode")
(defwin32-stdcall "TTDeleteEmbeddedFont" :ret :i32 :args ((h-font-reference :addr) (flags :u32) (status :addr)) :win-ret win-long :win-args (win-handle win-ulong win-ulong*))
(defwin32-stdcall "TTEmbedFont" :ret :i32 :args ((h-dc :addr) (ul-flags :u32) (ul-char-set :u32) (pul-priv-status :addr) (pul-status :addr) (lpfn-write-to-stream :addr) (lpv-write-stream :addr) (pus-char-code-set :addr) (us-char-code-count :u16) (us-language :u16) (p-ttembed-info :addr)) :win-ret win-long :win-args (win-hdc win-ulong win-ulong win-ulong* win-ulong* win-writeembedproc win-lpvoid win-ushort* win-ushort win-ushort win-ttembedinfo*))
(defwin32-stub "TTEmbedFontFromFileA")
(defwin32-stub "TTEnableEmbeddingForFacename")
(defwin32-stub "TTGetEmbeddedFontInfo")
(defwin32-stdcall "TTGetEmbeddingType" :ret :i32 :args ((h-dc :addr) (status :addr)) :win-ret win-long :win-args (win-hdc win-ulong*))
(defwin32-stdcall "TTIsEmbeddingEnabled" :ret :i32 :args ((h-dc :addr) (enabled :addr)) :win-ret win-long :win-args (win-hdc win-bool*))
(defwin32-stdcall "TTIsEmbeddingEnabledForFacename" :ret :i32 :args ((facename :addr) (enabled :addr)) :win-ret win-long :win-args (win-lpcstr win-bool*))
(defwin32-stdcall "TTLoadEmbeddedFont" :ret :i32 :args ((ph-font-reference :addr) (ul-flags :u32) (pul-priv-status :addr) (ul-privs :u32) (pul-status :addr) (lpfn-read-from-stream :addr) (lpv-read-stream :addr) (sz-win-family-name :addr) (sz-mac-family-name :addr) (p-ttload-info :addr)) :win-ret win-long :win-args (win-handle* win-ulong win-ulong* win-ulong win-ulong* win-readembedproc win-lpvoid win-lpwstr win-lpstr win-ttloadinfo*))
(defwin32-stub "TTRunValidationTests")
(defwin32-stub "_TTCharToUnicode@24")
(defwin32-stub "_TTDeleteEmbeddedFont@12")
(defwin32-stdcall "_TTEmbedFont@44" :ret :i32 :args ((h-dc :addr) (ul-flags :u32) (ul-char-set :u32) (pul-priv-status :addr) (pul-status :addr) (lpfn-write-to-stream :addr) (lpv-write-stream :addr) (pus-char-code-set :addr) (us-char-code-count :u16) (us-language :u16) (p-ttembed-info :addr)) :win-ret win-long :win-args (win-hdc win-ulong win-ulong win-ulong* win-ulong* win-writeembedproc win-lpvoid win-ushort* win-ushort win-ushort win-ttembedinfo*))
(defwin32-stub "_TTEmbedFontFromFileA@52")
(defwin32-stub "_TTEnableEmbeddingForFacename@8")
(defwin32-stub "_TTGetEmbeddedFontInfo@28")
(defwin32-stdcall "_TTGetEmbeddingType@8" :ret :i32 :args ((h-dc :addr) (status :addr)) :win-ret win-long :win-args (win-hdc win-ulong*))
(defwin32-stdcall "_TTIsEmbeddingEnabled@8" :ret :i32 :args ((h-dc :addr) (enabled :addr)) :win-ret win-long :win-args (win-hdc win-bool*))
(defwin32-stdcall "_TTIsEmbeddingEnabledForFacename@8" :ret :i32 :args ((facename :addr) (enabled :addr)) :win-ret win-long :win-args (win-lpcstr win-bool*))
(defwin32-stdcall "_TTLoadEmbeddedFont@40" :ret :i32 :args ((ph-font-reference :addr) (ul-flags :u32) (pul-priv-status :addr) (ul-privs :u32) (pul-status :addr) (lpfn-read-from-stream :addr) (lpv-read-stream :addr) (sz-win-family-name :addr) (sz-mac-family-name :addr) (p-ttload-info :addr)) :win-ret win-long :win-args (win-handle* win-ulong win-ulong* win-ulong win-ulong* win-readembedproc win-lpvoid win-lpwstr win-lpstr win-ttloadinfo*))
(defwin32-stub "_TTRunValidationTests@8")
(defwin32-stub "TTEmbedFontEx")
(defwin32-stub "TTRunValidationTestsEx")
(defwin32-stub "TTGetNewFontName")
