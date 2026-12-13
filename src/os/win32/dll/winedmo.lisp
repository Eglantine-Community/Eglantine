;;;; winedmo.lisp - winedmo.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/winedmo/winedmo.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "winedmo.dll" :path "C:\\Windows\\System32\\winedmo.dll")

;;; STUBS (tools/winspec): 8. A stub says its name at its first call and returns 0.
(defwin32-cdecl "winedmo_demuxer_check" :ret :i32 :args ((mime-type :addr)) :win-ret win-ntstatus :win-args (win-char*))
(defwin32-cdecl "winedmo_demuxer_create" :ret :i32 :args ((url :addr) (stream :addr) (stream-size :u64) (duration :addr) (stream-count :addr) (mime-type :addr) (demuxer :addr)) :win-ret win-ntstatus :win-args (win-wchar* win-struct-winedmo_stream* win-uint64 win-int64* win-uint* win-wchar* win-struct-winedmo_demuxer*))
(defwin32-cdecl "winedmo_demuxer_destroy" :ret :i32 :args ((demuxer :addr)) :win-ret win-ntstatus :win-args (win-struct-winedmo_demuxer*))
(defwin32-cdecl "winedmo_demuxer_read" :ret :i32 :args ((demuxer :u64) (stream :addr) (buffer :addr) (buffer-size :addr)) :win-ret win-ntstatus :win-args (win-struct-winedmo_demuxer win-uint* win-dmo_output_data_buffer* win-uint*))
(defwin32-cdecl "winedmo_demuxer_seek" :ret :i32 :args ((demuxer :u64) (timestamp :i64)) :win-ret win-ntstatus :win-args (win-struct-winedmo_demuxer win-int64))
(defwin32-cdecl "winedmo_demuxer_stream_lang" :ret :i32 :args ((demuxer :u64) (stream :u32) (buffer :addr) (len :u32)) :win-ret win-ntstatus :win-args (win-struct-winedmo_demuxer win-uint win-wchar* win-uint))
(defwin32-cdecl "winedmo_demuxer_stream_name" :ret :i32 :args ((demuxer :u64) (stream :u32) (buffer :addr) (len :u32)) :win-ret win-ntstatus :win-args (win-struct-winedmo_demuxer win-uint win-wchar* win-uint))
(defwin32-cdecl "winedmo_demuxer_stream_type" :ret :i32 :args ((demuxer :u64) (stream :u32) (major :addr) (format :addr)) :win-ret win-ntstatus :win-args (win-struct-winedmo_demuxer win-uint win-guid* win-union-winedmo_format**))
