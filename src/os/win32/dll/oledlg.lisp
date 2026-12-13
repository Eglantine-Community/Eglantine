;;;; oledlg.lisp - oledlg.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/oledlg/oledlg.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "oledlg.dll" :path "C:\\Windows\\System32\\oledlg.dll")

;;; STUBS (tools/winspec): 23. A stub says its name at its first call and returns 0.
(defwin32-stdcall "OleUIAddVerbMenuA" :ordinal 1 :ret :i32 :args ((object :addr) (shorttype :addr) (h-menu :addr) (u-pos :u32) (u-idverb-min :u32) (u-idverb-max :u32) (add-convert :i32) (id-convert :u32) (lph-menu :addr)) :win-ret win-bool :win-args (win-ioleobject* win-lpcstr win-hmenu win-uint win-uint win-uint win-bool win-uint win-hmenu*))
(defwin32-stdcall "OleUICanConvertOrActivateAs" :ordinal 2 :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64)))
(defwin32-stdcall "OleUIInsertObjectA" :ordinal 3 :ret :u32 :args ((lp-ole-uiinsert-object :addr)) :win-ret win-uint :win-args (win-lpoleuiinsertobjecta))
(defwin32-stdcall "OleUIPasteSpecialA" :ordinal 4 :ret :u32 :args ((ps-a :addr)) :win-ret win-uint :win-args (win-lpoleuipastespeciala))
(defwin32-stdcall "OleUIEditLinksA" :ordinal 5 :ret :u32 :args ((lp-ole-uiedit-links :addr)) :win-ret win-uint :win-args (win-lpoleuieditlinksa))
(defwin32-stdcall "OleUIChangeIconA" :ordinal 6 :ret :u32 :args ((lp-ole-uichange-icon :addr)) :win-ret win-uint :win-args (win-lpoleuichangeicona))
(defwin32-stdcall "OleUIConvertA" :ordinal 7 :ret :u32 :args ((lp-ole-uiconvert :addr)) :win-ret win-uint :win-args (win-lpoleuiconverta))
(defwin32-stdcall "OleUIBusyA" :ordinal 8 :ret :u32 :args ((lp-ole-uibusy :addr)) :win-ret win-uint :win-args (win-lpoleuibusya))
(defwin32-stdcall "OleUIUpdateLinksA" :ordinal 9 :ret :i32 :args ((lp-ole-uilink-cntr :addr) (hwnd-parent :addr) (lpsz-title :addr) (c-links :i32)) :win-ret win-bool :win-args (win-lpoleuilinkcontainera win-hwnd win-lpstr win-int))
(defwin32-cdecl "OleUIPromptUserA" :ordinal 10 :ret :i32 :args ((n-template :i32) (hwnd-parent :addr)) :variadic 1 :win-ret win-int :win-args (win-int win-hwnd))
(defwin32-stdcall "OleUIObjectPropertiesA" :ordinal 11 :ret :u32 :args ((lp-ole-uiobject-props :addr)) :win-ret win-uint :win-args (win-lpoleuiobjectpropsa))
(defwin32-stdcall "OleUIChangeSourceA" :ordinal 12 :ret :u32 :args ((lp-ole-uichange-source :addr)) :win-ret win-uint :win-args (win-lpoleuichangesourcea))
(defwin32-cdecl "OleUIPromptUserW" :ordinal 13 :ret :i32 :args ((n-template :i32) (hwnd-parent :addr)) :variadic 1 :win-ret win-int :win-args (win-int win-hwnd))
(defwin32-stdcall "OleUIAddVerbMenuW" :ordinal 14 :ret :i32 :args ((object :addr) (shorttype :addr) (h-menu :addr) (u-pos :u32) (idmin :u32) (idmax :u32) (add-convert :i32) (id-convert :u32) (ret-submenu :addr)) :win-ret win-bool :win-args (win-ioleobject* win-lpcwstr win-hmenu win-uint win-uint win-uint win-bool win-uint win-hmenu*))
(defwin32-stdcall "OleUIBusyW" :ordinal 15 :ret :u32 :args ((lp-ole-uibusy :addr)) :win-ret win-uint :win-args (win-lpoleuibusyw))
(defwin32-stdcall "OleUIChangeIconW" :ordinal 16 :ret :u32 :args ((lp-ole-uichange-icon :addr)) :win-ret win-uint :win-args (win-lpoleuichangeiconw))
(defwin32-stdcall "OleUIChangeSourceW" :ordinal 17 :ret :u32 :args ((lp-ole-uichange-source :addr)) :win-ret win-uint :win-args (win-lpoleuichangesourcew))
(defwin32-stdcall "OleUIConvertW" :ordinal 18 :ret :u32 :args ((lp-ole-uiconvert :addr)) :win-ret win-uint :win-args (win-lpoleuiconvertw))
(defwin32-stdcall "OleUIEditLinksW" :ordinal 19 :ret :u32 :args ((lp-ole-uiedit-links :addr)) :win-ret win-uint :win-args (win-lpoleuieditlinksw))
(defwin32-stdcall "OleUIInsertObjectW" :ordinal 20 :ret :u32 :args ((lp-ole-uiinsert-object :addr)) :win-ret win-uint :win-args (win-lpoleuiinsertobjectw))
(defwin32-stdcall "OleUIObjectPropertiesW" :ordinal 21 :ret :u32 :args ((lp-ole-uiobject-props :addr)) :win-ret win-uint :win-args (win-lpoleuiobjectpropsw))
(defwin32-stdcall "OleUIPasteSpecialW" :ordinal 22 :ret :u32 :args ((ps :addr)) :win-ret win-uint :win-args (win-lpoleuipastespecialw))
(defwin32-stdcall "OleUIUpdateLinksW" :ordinal 23 :ret :i32 :args ((lp-ole-uilink-cntr :addr) (hwnd-parent :addr) (lpsz-title :addr) (c-links :i32)) :win-ret win-bool :win-args (win-lpoleuilinkcontainerw win-hwnd win-lpwstr win-int))
