;;;; msacm32.lisp - msacm32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msacm32/msacm32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msacm32.dll" :path "C:\\Windows\\System32\\msacm32.dll")

;;; STUBS (tools/winspec): 44. A stub says its name at its first call and returns 0.
(defwin32-stdcall "acmDriverAddA" :ret :u32 :args ((phadid :addr) (hinst-module :addr) (l-param :i64) (dw-priority :u32) (fdw-add :u32)) :win-ret win-mmresult :win-args (win-phacmdriverid win-hinstance win-lparam win-dword win-dword))
(defwin32-stdcall "acmDriverAddW" :ret :u32 :args ((phadid :addr) (hinst-module :addr) (l-param :i64) (dw-priority :u32) (fdw-add :u32)) :win-ret win-mmresult :win-args (win-phacmdriverid win-hinstance win-lparam win-dword win-dword))
(defwin32-stdcall "acmDriverClose" :ret :u32 :args ((had :addr) (fdw-close :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-dword))
(defwin32-stdcall "acmDriverDetailsA" :ret :u32 :args ((hadid :addr) (padd :addr) (fdw-details :u32)) :win-ret win-mmresult :win-args (win-hacmdriverid win-pacmdriverdetailsa win-dword))
(defwin32-stdcall "acmDriverDetailsW" :ret :u32 :args ((hadid :addr) (padd :addr) (fdw-details :u32)) :win-ret win-mmresult :win-args (win-hacmdriverid win-pacmdriverdetailsw win-dword))
(defwin32-stdcall "acmDriverEnum" :ret :u32 :args ((fn-callback :addr) (dw-instance :u64) (fdw-enum :u32)) :win-ret win-mmresult :win-args (win-acmdriverenumcb win-dword_ptr win-dword))
(defwin32-stdcall "acmDriverID" :ret :u32 :args ((hao :addr) (phadid :addr) (fdw-driver-id :u32)) :win-ret win-mmresult :win-args (win-hacmobj win-phacmdriverid win-dword))
(defwin32-stdcall "acmDriverMessage" :ret :i64 :args ((had :addr) (u-msg :u32) (l-param1 :i64) (l-param2 :i64)) :win-ret win-lresult :win-args (win-hacmdriver win-uint win-lparam win-lparam))
(defwin32-stdcall "acmDriverOpen" :ret :u32 :args ((phad :addr) (hadid :addr) (fdw-open :u32)) :win-ret win-mmresult :win-args (win-phacmdriver win-hacmdriverid win-dword))
(defwin32-stdcall "acmDriverPriority" :ret :u32 :args ((hadid :addr) (dw-priority :u32) (fdw-priority :u32)) :win-ret win-mmresult :win-args (win-hacmdriverid win-dword win-dword))
(defwin32-stdcall "acmDriverRemove" :ret :u32 :args ((hadid :addr) (fdw-remove :u32)) :win-ret win-mmresult :win-args (win-hacmdriverid win-dword))
(defwin32-stdcall "acmFilterChooseA" :ret :u32 :args ((pafltrc :addr)) :win-ret win-mmresult :win-args (win-pacmfilterchoosea))
(defwin32-stdcall "acmFilterChooseW" :ret :u32 :args ((pafltrc :addr)) :win-ret win-mmresult :win-args (win-pacmfilterchoosew))
(defwin32-stdcall "acmFilterDetailsA" :ret :u32 :args ((had :addr) (pafd :addr) (fdw-details :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmfilterdetailsa win-dword))
(defwin32-stdcall "acmFilterDetailsW" :ret :u32 :args ((had :addr) (pafd :addr) (fdw-details :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmfilterdetailsw win-dword))
(defwin32-stdcall "acmFilterEnumA" :ret :u32 :args ((had :addr) (pafda :addr) (fn-callback :addr) (dw-instance :u64) (fdw-enum :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmfilterdetailsa win-acmfilterenumcba win-dword_ptr win-dword))
(defwin32-stdcall "acmFilterEnumW" :ret :u32 :args ((had :addr) (pafd :addr) (fn-callback :addr) (dw-instance :u64) (fdw-enum :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmfilterdetailsw win-acmfilterenumcbw win-dword_ptr win-dword))
(defwin32-stdcall "acmFilterTagDetailsA" :ret :u32 :args ((had :addr) (paftda :addr) (fdw-details :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmfiltertagdetailsa win-dword))
(defwin32-stdcall "acmFilterTagDetailsW" :ret :u32 :args ((had :addr) (paftd :addr) (fdw-details :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmfiltertagdetailsw win-dword))
(defwin32-stdcall "acmFilterTagEnumA" :ret :u32 :args ((had :addr) (paftda :addr) (fn-callback :addr) (dw-instance :u64) (fdw-enum :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmfiltertagdetailsa win-acmfiltertagenumcba win-dword_ptr win-dword))
(defwin32-stdcall "acmFilterTagEnumW" :ret :u32 :args ((had :addr) (paftd :addr) (fn-callback :addr) (dw-instance :u64) (fdw-enum :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmfiltertagdetailsw win-acmfiltertagenumcbw win-dword_ptr win-dword))
(defwin32-stdcall "acmFormatChooseA" :ret :u32 :args ((pafmtc :addr)) :win-ret win-mmresult :win-args (win-pacmformatchoosea))
(defwin32-stdcall "acmFormatChooseW" :ret :u32 :args ((pafmtc :addr)) :win-ret win-mmresult :win-args (win-pacmformatchoosew))
(defwin32-stdcall "acmFormatDetailsA" :ret :u32 :args ((had :addr) (pafd :addr) (fdw-details :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmformatdetailsa win-dword))
(defwin32-stdcall "acmFormatDetailsW" :ret :u32 :args ((had :addr) (pafd :addr) (fdw-details :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmformatdetailsw win-dword))
(defwin32-stdcall "acmFormatEnumA" :ret :u32 :args ((had :addr) (pafda :addr) (fn-callback :addr) (dw-instance :u64) (fdw-enum :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmformatdetailsa win-acmformatenumcba win-dword_ptr win-dword))
(defwin32-stdcall "acmFormatEnumW" :ret :u32 :args ((had :addr) (pafd :addr) (fn-callback :addr) (dw-instance :u64) (fdw-enum :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmformatdetailsw win-acmformatenumcbw win-dword_ptr win-dword))
(defwin32-stdcall "acmFormatSuggest" :ret :u32 :args ((had :addr) (pwfx-src :addr) (pwfx-dst :addr) (cbwfx-dst :u32) (fdw-suggest :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pwaveformatex win-pwaveformatex win-dword win-dword))
(defwin32-stdcall "acmFormatTagDetailsA" :ret :u32 :args ((had :addr) (paftda :addr) (fdw-details :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmformattagdetailsa win-dword))
(defwin32-stdcall "acmFormatTagDetailsW" :ret :u32 :args ((had :addr) (paftd :addr) (fdw-details :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmformattagdetailsw win-dword))
(defwin32-stdcall "acmFormatTagEnumA" :ret :u32 :args ((had :addr) (paftda :addr) (fn-callback :addr) (dw-instance :u64) (fdw-enum :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmformattagdetailsa win-acmformattagenumcba win-dword_ptr win-dword))
(defwin32-stdcall "acmFormatTagEnumW" :ret :u32 :args ((had :addr) (paftd :addr) (fn-callback :addr) (dw-instance :u64) (fdw-enum :u32)) :win-ret win-mmresult :win-args (win-hacmdriver win-pacmformattagdetailsw win-acmformattagenumcbw win-dword_ptr win-dword))
(defwin32-stdcall "acmGetVersion" :ret :u32 :args () :win-ret win-dword :win-args ())
(defwin32-stub "acmMessage32")
(defwin32-stdcall "acmMetrics" :ret :u32 :args ((hao :addr) (u-metric :u32) (p-metric :addr)) :win-ret win-mmresult :win-args (win-hacmobj win-uint win-lpvoid))
(defwin32-stdcall "acmStreamClose" :ret :u32 :args ((has :addr) (fdw-close :u32)) :win-ret win-mmresult :win-args (win-hacmstream win-dword))
(defwin32-stdcall "acmStreamConvert" :ret :u32 :args ((has :addr) (pash :addr) (fdw-convert :u32)) :win-ret win-mmresult :win-args (win-hacmstream win-pacmstreamheader win-dword))
(defwin32-stdcall "acmStreamMessage" :ret :u32 :args ((has :addr) (u-msg :u32) (l-param1 :i64) (l-param2 :i64)) :win-ret win-mmresult :win-args (win-hacmstream win-uint win-lparam win-lparam))
(defwin32-stdcall "acmStreamOpen" :ret :u32 :args ((phas :addr) (had :addr) (pwfx-src :addr) (pwfx-dst :addr) (pwfltr :addr) (dw-callback :u64) (dw-instance :u64) (fdw-open :u32)) :win-ret win-mmresult :win-args (win-phacmstream win-hacmdriver win-pwaveformatex win-pwaveformatex win-pwavefilter win-dword_ptr win-dword_ptr win-dword))
(defwin32-stdcall "acmStreamPrepareHeader" :ret :u32 :args ((has :addr) (pash :addr) (fdw-prepare :u32)) :win-ret win-mmresult :win-args (win-hacmstream win-pacmstreamheader win-dword))
(defwin32-stdcall "acmStreamReset" :ret :u32 :args ((has :addr) (fdw-reset :u32)) :win-ret win-mmresult :win-args (win-hacmstream win-dword))
(defwin32-stdcall "acmStreamSize" :ret :u32 :args ((has :addr) (cb-input :u32) (pdw-output-bytes :addr) (fdw-size :u32)) :win-ret win-mmresult :win-args (win-hacmstream win-dword win-lpdword win-dword))
(defwin32-stdcall "acmStreamUnprepareHeader" :ret :u32 :args ((has :addr) (pash :addr) (fdw-unprepare :u32)) :win-ret win-mmresult :win-args (win-hacmstream win-pacmstreamheader win-dword))
(defwin32-stdcall "DriverProc" :private t :ret :i64 :args ((dw-dev-id :u64) (h-driv :addr) (w-msg :u32) (dw-param1 :i64) (dw-param2 :i64)) :win-ret win-lresult :win-args (win-dword_ptr win-hdrvr win-uint win-lparam win-lparam))
