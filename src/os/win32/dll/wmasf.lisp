;;;; wmasf.lisp - wmasf.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wmasf/wmasf.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wmasf.dll" :path "C:\\Windows\\System32\\wmasf.dll")

;;; STUBS (tools/winspec): 35. A stub says its name at its first call and returns 0.
(defwin32-stub "ASFCreateLibrary")
(defwin32-stub "ASFGetHeaderObject")
(defwin32-stub "ASFGetRootObject")
(defwin32-stub "ASFGetStreamPropertiesObject")
(defwin32-stub "ASFFindHeaderObject")
(defwin32-stub "ASFFindRootObject")
(defwin32-stub "ASFFindStreamPropertiesObject")
(defwin32-stub "CreateAsfCellPoolAllocator")
(defwin32-stub "ASFCreateIndexMaker")
(defwin32-stub "ASFCreateIndexMakerFileSink")
(defwin32-stub "ASFAddPresDelta")
(defwin32-stub "ASFAddSendDelta")
(defwin32-stub "ASFGUIDFromCodecID")
(defwin32-stub "ASFGUIDToCodecID")
(defwin32-stub "ASFReadHeaderFromFile")
(defwin32-stub "ASFCalculatePresDelta")
(defwin32-stub "ASFCreateBitrateTracker")
(defwin32-stub "ASFWriteHeaderToFile")
(defwin32-stub "ASFCreateIOMonitor")
(defwin32-stub "ASFGetDataUnitInfo")
(defwin32-stub "ASFCreateMediaObjectIndexMaker")
(defwin32-stub "ASFCreateStreamSelector")
(defwin32-stub "ASFGetTimeBase")
(defwin32-stub "ASFPresDeltaTimeToTime")
(defwin32-stub "ASFPresDeltaToFull")
(defwin32-stub "ASFPresFullToDelta")
(defwin32-stub "ASFPresTimeToSendTime")
(defwin32-stub "ASFPresTimeToTime")
(defwin32-stub "ASFReadHeaderFromFileHandle")
(defwin32-stub "ASFSendTimeToPresTime")
(defwin32-stub "ASFSendTimeToTime")
(defwin32-stub "ASFSetDataUnitInfo")
(defwin32-stub "ASFTimeToPresDeltaTime")
(defwin32-stub "ASFTimeToPresTime")
(defwin32-stub "ASFTimeToSendTime")
