;;;; snmpapi.lisp - snmpapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/snmpapi/snmpapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "snmpapi.dll" :path "C:\\Windows\\System32\\snmpapi.dll")

;;; STUBS (tools/winspec): 45. A stub says its name at its first call and returns 0.
(defwin32-stub "SnmpSvcAddrIsIpx")
(defwin32-stub "SnmpSvcAddrToSocket")
(defwin32-stub "SnmpSvcBufRevAndCpy")
(defwin32-stub "SnmpSvcBufRevInPlace")
(defwin32-stub "SnmpSvcDecodeMessage")
(defwin32-stub "SnmpSvcEncodeMessage")
(defwin32-stub "SnmpSvcGenerateAuthFailTrap")
(defwin32-stub "SnmpSvcGenerateColdStartTrap")
(defwin32-stub "SnmpSvcGenerateLinkDownTrap")
(defwin32-stub "SnmpSvcGenerateLinkUpTrap")
(defwin32-stub "SnmpSvcGenerateTrap")
(defwin32-stub "SnmpSvcGenerateWarmStartTrap")
(defwin32-stub "SnmpSvcGetEnterpriseOID")
(defwin32-stdcall "SnmpSvcGetUptime" :ret :u32 :args () :win-ret win-dword :win-args ())
(defwin32-stub "SnmpSvcInitUptime")
(defwin32-stub "SnmpSvcReleaseMessage")
(defwin32-stub "SnmpSvcReportEvent")
(defwin32-stub "SnmpSvcSetLogLevel")
(defwin32-stub "SnmpSvcSetLogType")
(defwin32-stub "SnmpUtilAnsiToUnicode")
(defwin32-stdcall "SnmpUtilAsnAnyCpy" :ret :i32 :args ((dst :addr) (src :addr)) :win-ret win-int :win-args (win-asnany* win-asnany*))
(defwin32-stdcall "SnmpUtilAsnAnyFree" :ret :void :args ((any :addr)) :win-ret win-void :win-args (win-asnany*))
(defwin32-cdecl "SnmpUtilDbgPrint" :ret :void :args ((loglevel :i32) (format :addr)) :variadic 1 :win-ret win-void :win-args (win-int win-lpstr))
(defwin32-stdcall "SnmpUtilIdsToA" :ret :addr :args ((ids :addr) (length :u32)) :win-ret win-lpstr :win-args (win-uint* win-uint))
(defwin32-stdcall "SnmpUtilMemAlloc" :ret :addr :args ((nbytes :u32)) :win-ret win-lpvoid :win-args (win-uint))
(defwin32-stdcall "SnmpUtilMemFree" :ret :void :args ((mem :addr)) :win-ret win-void :win-args (win-lpvoid))
(defwin32-stdcall "SnmpUtilMemReAlloc" :ret :addr :args ((mem :addr) (nbytes :u32)) :win-ret win-lpvoid :win-args (win-lpvoid win-uint))
(defwin32-stdcall "SnmpUtilOctetsCmp" :ret :i32 :args ((octets1 :addr) (octets2 :addr)) :win-ret win-int :win-args (win-asnoctetstring* win-asnoctetstring*))
(defwin32-stdcall "SnmpUtilOctetsCpy" :ret :i32 :args ((dst :addr) (src :addr)) :win-ret win-int :win-args (win-asnoctetstring* win-asnoctetstring*))
(defwin32-stdcall "SnmpUtilOctetsFree" :ret :void :args ((octets :addr)) :win-ret win-void :win-args (win-asnoctetstring*))
(defwin32-stdcall "SnmpUtilOctetsNCmp" :ret :i32 :args ((octets1 :addr) (octets2 :addr) (count :u32)) :win-ret win-int :win-args (win-asnoctetstring* win-asnoctetstring* win-uint))
(defwin32-stdcall "SnmpUtilOidAppend" :ret :i32 :args ((dst :addr) (src :addr)) :win-ret win-int :win-args (win-asnobjectidentifier* win-asnobjectidentifier*))
(defwin32-stdcall "SnmpUtilOidCmp" :ret :i32 :args ((oid1 :addr) (oid2 :addr)) :win-ret win-int :win-args (win-asnobjectidentifier* win-asnobjectidentifier*))
(defwin32-stdcall "SnmpUtilOidCpy" :ret :i32 :args ((dst :addr) (src :addr)) :win-ret win-int :win-args (win-asnobjectidentifier* win-asnobjectidentifier*))
(defwin32-stdcall "SnmpUtilOidFree" :ret :void :args ((oid :addr)) :win-ret win-void :win-args (win-asnobjectidentifier*))
(defwin32-stdcall "SnmpUtilOidNCmp" :ret :i32 :args ((oid1 :addr) (oid2 :addr) (count :u32)) :win-ret win-int :win-args (win-asnobjectidentifier* win-asnobjectidentifier* win-uint))
(defwin32-stdcall "SnmpUtilOidToA" :ret :addr :args ((oid :addr)) :win-ret win-lpstr :win-args (win-asnobjectidentifier*))
(defwin32-stdcall "SnmpUtilPrintAsnAny" :ret :void :args ((any :addr)) :win-ret win-void :win-args (win-asnany*))
(defwin32-stdcall "SnmpUtilPrintOid" :ret :void :args ((oid :addr)) :win-ret win-void :win-args (win-asnobjectidentifier*))
(defwin32-stub "SnmpUtilStrlenW")
(defwin32-stub "SnmpUtilUnicodeToAnsi")
(defwin32-stdcall "SnmpUtilVarBindCpy" :ret :i32 :args ((dst :addr) (src :addr)) :win-ret win-int :win-args (win-snmpvarbind* win-snmpvarbind*))
(defwin32-stdcall "SnmpUtilVarBindFree" :ret :void :args ((vb :addr)) :win-ret win-void :win-args (win-snmpvarbind*))
(defwin32-stdcall "SnmpUtilVarBindListCpy" :ret :i32 :args ((dst :addr) (src :addr)) :win-ret win-int :win-args (win-snmpvarbindlist* win-snmpvarbindlist*))
(defwin32-stdcall "SnmpUtilVarBindListFree" :ret :void :args ((vb :addr)) :win-ret win-void :win-args (win-snmpvarbindlist*))
