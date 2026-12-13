;;;; profapi.lisp - profapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/profapi/profapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "profapi.dll" :path "C:\\Windows\\System32\\profapi.dll")

;;; STUBS (tools/winspec): 17. A stub says its name at its first call and returns 0.
(defwin32-stub "#101" :ordinal 101 :noname t)
(defwin32-stub "#102" :ordinal 102 :noname t)
(defwin32-stub "#103" :ordinal 103 :noname t)
(defwin32-stub "#104" :ordinal 104 :noname t)
(defwin32-stub "#105" :ordinal 105 :noname t)
(defwin32-stub "#106" :ordinal 106 :noname t)
(defwin32-stub "#107" :ordinal 107 :noname t)
(defwin32-stub "#108" :ordinal 108 :noname t)
(defwin32-stub "#109" :ordinal 109 :noname t)
(defwin32-stub "#110" :ordinal 110 :noname t)
(defwin32-stub "#111" :ordinal 111 :noname t)
(defwin32-stub "#112" :ordinal 112 :noname t)
(defwin32-stub "#113" :ordinal 113 :noname t)
(defwin32-stub "#114" :ordinal 114 :noname t)
(defwin32-stub "#115" :ordinal 115 :noname t)
(defwin32-stub "#116" :ordinal 116 :noname t)
(defwin32-stub "#117" :ordinal 117 :noname t)
