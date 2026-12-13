;;;; xpssvcs.lisp - xpssvcs.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/xpssvcs/xpssvcs.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "xpssvcs.dll" :path "C:\\Windows\\System32\\xpssvcs.dll")

;;; STUBS (tools/winspec): 9. A stub says its name at its first call and returns 0.
(defwin32-stub "CreateContainerConsumer")
(defwin32-stub "CreateContainerProducer")
(defwin32-stub "CreateReachPackageReceiver")
(defwin32-stub "CreateReachPackageSender")
(defwin32-stub "CreateSeekableBuffer")
(defwin32-stub "CreateStreamReceiverOnFileHandle")
(defwin32-stub "CreateStreamSenderOnFileHandle")
(defwin32-stub "CreateStreamSenderOnIStream")
(defwin32-stub "DDLogHelper")
