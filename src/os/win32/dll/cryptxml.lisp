;;;; cryptxml.lisp - cryptxml.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/cryptxml/cryptxml.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "cryptxml.dll" :path "C:\\Windows\\System32\\cryptxml.dll")

;;; STUBS (tools/winspec): 19. A stub says its name at its first call and returns 0.
(defwin32-stub "CryptXmlAddObject")
(defwin32-stdcall "CryptXmlClose" :ret :i32 :args ((handle :addr)) :win-ret win-hresult :win-args (win-hcryptxml))
(defwin32-stub "CryptXmlCreateReference")
(defwin32-stub "CryptXmlDigestReference")
(defwin32-stub "CryptXmlEncode")
(defwin32-stub "CryptXmlEnumAlgorithmInfo")
(defwin32-stub "CryptXmlFindAlgorithmInfo")
(defwin32-stub "CryptXmlGetAlgorithmInfo")
(defwin32-stdcall "CryptXmlGetDocContext" :ret :i32 :args ((handle :addr) (ctx :addr)) :win-ret win-hresult :win-args (win-hcryptxml win-crypt_xml_doc_ctxt**))
(defwin32-stub "CryptXmlGetReference")
(defwin32-stdcall "CryptXmlGetSignature" :ret :i32 :args ((handle :addr) (ret-sig :addr)) :win-ret win-hresult :win-args (win-hcryptxml win-crypt_xml_signature**))
(defwin32-stdcall "CryptXmlGetStatus" :ret :i32 :args ((handle :addr) (status :addr)) :win-ret win-hresult :win-args (win-hcryptxml win-crypt_xml_status*))
(defwin32-stub "CryptXmlGetTransforms")
(defwin32-stub "CryptXmlImportPublicKey")
(defwin32-stdcall "CryptXmlOpenToDecode" :ret :i32 :args ((config :addr) (flags :u32) (property :addr) (property-count :u32) (blob :addr) (handle :addr)) :win-ret win-hresult :win-args (win-crypt_xml_transform_chain_config* win-dword win-crypt_xml_property* win-ulong win-crypt_xml_blob* win-hcryptxml*))
(defwin32-stub "CryptXmlOpenToEncode")
(defwin32-stub "CryptXmlSetHMACSecret")
(defwin32-stub "CryptXmlSign")
(defwin32-stdcall "CryptXmlVerifySignature" :ret :i32 :args ((handle :addr) (key :addr) (flags :u32)) :win-ret win-hresult :win-args (win-hcryptxml win-bcrypt_key_handle win-dword))
