;;;; gamingtcui.lisp - gamingtcui.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/gamingtcui/gamingtcui.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "gamingtcui.dll" :path "C:\\Windows\\System32\\gamingtcui.dll")

;;; STUBS (tools/winspec): 26. A stub says its name at its first call and returns 0.
(defwin32-stub "CheckGamingPrivilegeSilently")
(defwin32-stub "CheckGamingPrivilegeSilentlyForUser")
(defwin32-stub "CheckGamingPrivilegeWithUI")
(defwin32-stub "CheckGamingPrivilegeWithUIForUser")
(defwin32-stdcall "ProcessPendingGameUI" :ret :i32 :args ((wait-for-completion :i32)) :win-ret win-hresult :win-args (win-bool))
(defwin32-stub "ShowChangeFriendRelationshipUI")
(defwin32-stub "ShowChangeFriendRelationshipUIForUser")
(defwin32-stub "ShowCustomizeUserProfileUI")
(defwin32-stub "ShowCustomizeUserProfileUIForUser")
(defwin32-stub "ShowFindFriendsUI")
(defwin32-stub "ShowFindFriendsUIForUser")
(defwin32-stub "ShowGameInfoUI")
(defwin32-stub "ShowGameInfoUIForUser")
(defwin32-stub "ShowGameInviteUI")
(defwin32-stub "ShowGameInviteUIForUser")
(defwin32-stub "ShowGameInviteUIWithContext")
(defwin32-stub "ShowGameInviteUIWithContextForUser")
(defwin32-stdcall "ShowPlayerPickerUI" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64) (ptr4 :addr) (long5 :i64) (long6 :i64) (long7 :i64) (ptr8 :addr) (ptr9 :addr)))
(defwin32-stub "ShowPlayerPickerUIForUser")
(defwin32-stdcall "ShowProfileCardUI" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stub "ShowProfileCardUIForUser")
(defwin32-stub "ShowTitleAchievementsUI")
(defwin32-stub "ShowTitleAchievementsUIForUser")
(defwin32-stub "ShowUserSettingsUI")
(defwin32-stub "ShowUserSettingsUIForUser")
(defwin32-stub "TryCancelPendingGameUI")
