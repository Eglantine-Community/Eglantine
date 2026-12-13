;;;; mscat32.lisp - mscat32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mscat32/mscat32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mscat32.dll" :path "C:\\Windows\\System32\\mscat32.dll")

;;; STUBS (tools/winspec): 35. A stub says its name at its first call and returns 0.
(defwin32-stub "CryptCATVerifyMember" :ordinal 1)
(defwin32-stdcall "CryptCATAdminAcquireContext" :ret :i32 :args ((cat-admin :addr) (sys :addr) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcatadmin* win-guid* win-dword) :forward "wintrust.CryptCATAdminAcquireContext")
(defwin32-stdcall "CryptCATAdminAddCatalog" :ret :addr :args ((cat-admin :addr) (catalog-file :addr) (select-base-name :addr) (flags :u32)) :win-ret win-hcatinfo :win-args (win-hcatadmin win-pwstr win-pwstr win-dword) :forward "wintrust.CryptCATAdminAddCatalog")
(defwin32-stdcall "CryptCATAdminCalcHashFromFileHandle" :ret :i32 :args ((h-file :addr) (pcb-hash :addr) (pb-hash :addr) (dw-flags :u32)) :win-ret win-bool :win-args (win-handle win-dword* win-byte* win-dword) :forward "wintrust.CryptCATAdminCalcHashFromFileHandle")
(defwin32-stdcall "CryptCATAdminEnumCatalogFromHash" :ret :addr :args ((h-cat-admin :addr) (pb-hash :addr) (cb-hash :u32) (dw-flags :u32) (ph-prev-cat-info :addr)) :win-ret win-hcatinfo :win-args (win-hcatadmin win-byte* win-dword win-dword win-hcatinfo*) :forward "wintrust.CryptCATAdminEnumCatalogFromHash")
(defwin32-stdcall "CryptCATAdminReleaseCatalogContext" :ret :i32 :args ((h-cat-admin :addr) (h-cat-info :addr) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcatadmin win-hcatinfo win-dword) :forward "wintrust.CryptCATAdminReleaseCatalogContext")
(defwin32-stdcall "CryptCATAdminReleaseContext" :ret :i32 :args ((h-cat-admin :addr) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcatadmin win-dword) :forward "wintrust.CryptCATAdminReleaseContext")
(defwin32-stdcall "CryptCATCDFClose" :ret :i32 :args ((p-cdf :addr)) :win-ret win-bool :win-args (win-cryptcatcdf*) :forward "wintrust.CryptCATCDFClose")
(defwin32-stub "CryptCATCDFEnumAttributes")
(defwin32-stdcall "CryptCATCDFEnumAttributesWithCDFTag" :ret :u64 :args ((ptr1 :addr) (wstr2 :addr) (ptr3 :addr) (ptr4 :addr) (ptr5 :addr)) :forward "wintrust.CryptCATCDFEnumAttributesWithCDFTag")
(defwin32-stdcall "CryptCATCDFEnumCatAttributes" :ret :addr :args ((p-cdf :addr) (p-prev-attr :addr) (pfn-parse-error :addr)) :win-ret win-cryptcatattribute* :win-args (win-cryptcatcdf* win-cryptcatattribute* win-pfn_cdf_parse_error_callback) :forward "wintrust.CryptCATCDFEnumCatAttributes")
(defwin32-stub "CryptCATCDFEnumMembers")
(defwin32-stdcall "CryptCATCDFEnumMembersByCDFTag" :ret :u64 :args ((ptr1 :addr) (wstr2 :addr) (ptr3 :addr) (ptr4 :addr) (long5 :i64)) :forward "wintrust.CryptCATCDFEnumMembersByCDFTag")
(defwin32-stdcall "CryptCATCDFEnumMembersByCDFTagEx" :ret :addr :args ((p-cdf :addr) (pwsz-prev-cdftag :addr) (pfn-parse-error :addr) (pp-member :addr) (f-continue-on-error :i32) (pv-reserved :addr)) :win-ret win-lpwstr :win-args (win-cryptcatcdf* win-lpwstr win-pfn_cdf_parse_error_callback win-cryptcatmember** win-bool win-lpvoid) :forward "wintrust.CryptCATCDFEnumMembersByCDFTagEx")
(defwin32-stdcall "CryptCATCDFOpen" :ret :addr :args ((pwsz-file-path :addr) (pfn-parse-error :addr)) :win-ret win-cryptcatcdf* :win-args (win-lpwstr win-pfn_cdf_parse_error_callback) :forward "wintrust.CryptCATCDFOpen")
(defwin32-stdcall "CryptCATCatalogInfoFromContext" :ret :i32 :args ((hcatinfo :addr) (info :addr) (flags :u32)) :win-ret win-bool :win-args (win-hcatinfo win-catalog_info* win-dword) :forward "wintrust.CryptCATCatalogInfoFromContext")
(defwin32-stdcall "CryptCATClose" :ret :i32 :args ((h-catalog :addr)) :win-ret win-bool :win-args (win-handle) :forward "wintrust.CryptCATClose")
(defwin32-stdcall "CryptCATEnumerateAttr" :ret :addr :args ((h-catalog :addr) (member :addr) (prev :addr)) :win-ret win-cryptcatattribute* :win-args (win-handle win-cryptcatmember* win-cryptcatattribute*) :forward "wintrust.CryptCATEnumerateAttr")
(defwin32-stdcall "CryptCATEnumerateCatAttr" :ret :addr :args ((h-catalog :addr) (prev :addr)) :win-ret win-cryptcatattribute* :win-args (win-handle win-cryptcatattribute*) :forward "wintrust.CryptCATEnumerateCatAttr")
(defwin32-stdcall "CryptCATEnumerateMember" :ret :addr :args ((h-catalog :addr) (prev :addr)) :win-ret win-cryptcatmember* :win-args (win-handle win-cryptcatmember*) :forward "wintrust.CryptCATEnumerateMember")
(defwin32-stdcall "CryptCATGetAttrInfo" :ret :addr :args ((h-catalog :addr) (member :addr) (tag :addr)) :win-ret win-cryptcatattribute* :win-args (win-handle win-cryptcatmember* win-lpwstr) :forward "wintrust.CryptCATGetAttrInfo")
(defwin32-stdcall "CryptCATGetCatAttrInfo" :ret :addr :args ((h-catalog :addr) (tag :addr)) :win-ret win-cryptcatattribute* :win-args (win-handle win-lpwstr) :forward "wintrust.CryptCATGetCatAttrInfo")
(defwin32-stdcall "CryptCATGetMemberInfo" :ret :addr :args ((h-catalog :addr) (tag :addr)) :win-ret win-cryptcatmember* :win-args (win-handle win-lpwstr) :forward "wintrust.CryptCATGetMemberInfo")
(defwin32-stdcall "CryptCATHandleFromStore" :ret :u64 :args ((ptr1 :addr)) :forward "wintrust.CryptCATHandleFromStore")
(defwin32-stdcall "CryptCATOpen" :ret :addr :args ((filename :addr) (flags :u32) (h-prov :u64) (dw-public-version :u32) (dw-encoding-type :u32)) :win-ret win-handle :win-args (win-wchar* win-dword win-hcryptprov win-dword win-dword) :forward "wintrust.CryptCATOpen")
(defwin32-stdcall "CryptCATPersistStore" :ret :i32 :args ((catalog :addr)) :win-ret win-bool :win-args (win-handle) :forward "wintrust.CryptCATPersistStore")
(defwin32-stdcall "CryptCATPutAttrInfo" :ret :addr :args ((catalog :addr) (member :addr) (name :addr) (flags :u32) (size :u32) (data :addr)) :win-ret win-cryptcatattribute* :win-args (win-handle win-cryptcatmember* win-wchar* win-dword win-dword win-byte*) :forward "wintrust.CryptCATPutAttrInfo")
(defwin32-stdcall "CryptCATPutCatAttrInfo" :ret :addr :args ((catalog :addr) (name :addr) (flags :u32) (size :u32) (data :addr)) :win-ret win-cryptcatattribute* :win-args (win-handle win-wchar* win-dword win-dword win-byte*) :forward "wintrust.CryptCATPutCatAttrInfo")
(defwin32-stdcall "CryptCATPutMemberInfo" :ret :addr :args ((catalog :addr) (filename :addr) (member :addr) (subject :addr) (version :u32) (size :u32) (data :addr)) :win-ret win-cryptcatmember* :win-args (win-handle win-wchar* win-wchar* win-guid* win-dword win-dword win-byte*) :forward "wintrust.CryptCATPutMemberInfo")
(defwin32-stdcall "CryptCATStoreFromHandle" :ret :u64 :args ((ptr1 :addr)) :forward "wintrust.CryptCATStoreFromHandle")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args () :forward "wintrust.mscat32DllRegisterServer")
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args () :forward "wintrust.mscat32DllUnregisterServer")
(defwin32-stdcall "IsCatalogFile" :ret :i32 :args ((h-file :addr) (pwsz-file-name :addr)) :win-ret win-bool :win-args (win-handle win-wchar*) :forward "wintrust.IsCatalogFile")
(defwin32-stub "MsCatConstructHashTag")
(defwin32-stub "MsCatFreeHashTag")
