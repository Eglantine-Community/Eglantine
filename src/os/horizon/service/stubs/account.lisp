;;;; account.lisp - the IPC declarations of account's interfaces that have no body here yet.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Imported once from the user's all_ipc.json ([ALLIPC]) and Switch-Ghidra-Guides' IPC dumps
;;;; ([SWGHIDRA]); edited here from then on (README.md in this folder).

(in-package :os.horizon.service)

(defipc-interface "nn::account::IAccountEntityServiceForAccountPolicy" :services ("acc:e") :fallback "stub_ok")
(defipc-interface "nn::account::IAccountEntityServiceForApplication" :fallback "stub_ok")
(defipc-interface "nn::account::IAccountServiceForSystemServiceWithProfileEditor" :services ("acc:e:u2") :fallback "stub_ok")
(defipc-interface "nn::account::IBaasAccessTokenAccessor" :services ("acc:aa") :fallback "stub_ok")
(defipc-interface "nn::account::baas::IAsyncContextForLoginForOnlinePlay" :fallback "stub_ok")
(defipc-interface "nn::account::baas::IFloatingRegistrationRequest" :fallback "stub_ok")
(defipc-interface "nn::account::baas::IGuestLoginRequest" :fallback "stub_ok")
(defipc-interface "nn::account::detail::IAsyncNetworkServiceLicenseKindContext" :fallback "stub_ok")
(defipc-interface "nn::account::detail::INotifier" :fallback "stub_ok")
(defipc-interface "nn::account::detail::ISessionObject" :fallback "stub_ok")
(defipc-interface "nn::account::detail::IUserStateManager" :fallback "stub_ok")
(defipc-interface "nn::account::http::IOAuthProcedure" :fallback "stub_ok")
(defipc-interface "nn::account::nas::IAuthorizationRequest" :fallback "stub_ok")
(defipc-interface "nn::account::nas::IOAuthProcedureForExternalNsa" :fallback "stub_ok")
(defipc-interface "nn::account::nas::IOAuthProcedureForNintendoAccountLinkage" :fallback "stub_ok")
(defipc-interface "nn::account::nas::IOAuthProcedureForUserRegistration" :fallback "stub_ok")

(defipc-alias "acc:e:u1" "nn::account::IAccountServiceForSystemService")

(defipc-command "nn::account::IAccountEntityServiceForAccountPolicy" 191 "UpdateNotificationReceiverInfo"
  :unserved t :nosig t :firmware "13.0.0-19.0.1")

(defipc-command "nn::account::IAccountEntityServiceForAccountPolicy" 402 "GetPinCode"
  :unserved t :nosig t :firmware "18.0.0-19.0.1")

(defipc-command "nn::account::IAccountEntityServiceForAccountPolicy" 411 "ResetPinCodeErrorCount"
  :unserved t :nosig t :firmware "18.0.0-19.0.1")

(defipc-command "nn::account::IAccountEntityServiceForAccountPolicy" 412 "IncrementPinCodeErrorCount"
  :unserved t :nosig t :firmware "18.0.0-19.0.1")

(defipc-command "nn::account::IAccountServiceForAdministrator" 150 "AuthenticateApplicationAsync"
  :unserved t :nosig t :firmware "10.0.0-10.2.0")

(defipc-command "nn::account::IAccountServiceForAdministrator" 190 "GetUserLastOpenedApplication"
  :unserved t :nosig t :firmware "1.0.0-9.2.0")

(defipc-command "nn::account::IAccountServiceForAdministrator" 191 "UpdateNotificationReceiverInfo"
  :unserved t :nosig t :firmware "ActivateOpenContextHolder 5.0.0-5.1.0; UpdateNotificationReceiverInfo 7.0.0-19.0.1")

(defipc-command "nn::account::IAccountServiceForAdministrator" 402 "GetPinCode"
  :unserved t :nosig t :firmware "18.0.0-19.0.1")

(defipc-command "nn::account::IAccountServiceForAdministrator" 411 "ResetPinCodeErrorCount"
  :unserved t :nosig t :firmware "18.0.0-19.0.1")

(defipc-command "nn::account::IAccountServiceForAdministrator" 412 "IncrementPinCodeErrorCount"
  :unserved t :nosig t :firmware "18.0.0-19.0.1")

(defipc-command "nn::account::IAccountServiceForSystemService" 150 "AuthenticateApplicationAsync"
  :unserved t :nosig t :firmware "10.0.0-10.2.0")

(defipc-command "nn::account::IAccountServiceForSystemService" 190 "GetUserLastOpenedApplication"
  :unserved t :nosig t :firmware "1.0.0-9.2.0")

(defipc-command "nn::account::IAccountServiceForSystemService" 191 "UpdateNotificationReceiverInfo"
  :unserved t :nosig t :firmware "UpdateNotificationReceiverInfo 0.0.0+; ActivateOpenContextHolder 5.0.0-5.1.0; UpdateNotificationReceiverInfo 7.0.0-19.0.1")

(defipc-command "nn::account::IAccountServiceForSystemService" 402 "GetPinCode"
  :unserved t :nosig t :firmware "18.0.0-19.0.1")

(defipc-command "nn::account::IAccountServiceForSystemServiceWithProfileEditor" 191 "UpdateNotificationReceiverInfo"
  :unserved t :nosig t :firmware "13.0.0-19.0.1")

(defipc-command "nn::account::IAccountServiceForSystemServiceWithProfileEditor" 402 "GetPinCode"
  :unserved t :nosig t :firmware "18.0.0-19.0.1")

(defipc-command "nn::account::IBaasAccessTokenAccessor" 50 "RegisterNotificationTokenAsync"
  :unserved t :nosig t :firmware "1.0.0-6.2.0")

(defipc-command "nn::account::IBaasAccessTokenAccessor" 51 "UnregisterNotificationTokenAsync"
  :unserved t :nosig t :firmware "1.0.0-6.2.0")

(defipc-command "nn::account::baas::IAdministrator" 112 "InvalidateTokenCache"
  :unserved t :nosig t :firmware "4.0.0-6.2.0")

(defipc-command "nn::account::baas::IAdministrator" 180 "GetRequestForNintendoAccountReauthentication"
  :unserved t :nosig t :firmware "18.0.0-19.0.1")

(defipc-command "nn::account::baas::IAdministrator" 204 "UnregisterDeviceAsync"
  :unserved t :nosig t :firmware "19.0.0-19.0.1")

(defipc-command "nn::account::baas::IAdministrator" 290 "GetRequestForNintendoAccountUserResourceView"
  :buffers ((buf0 #x1A))
  :unserved t :firmware "8.0.0+" :layout "ns1/23.0.1")

(defipc-command "nn::account::baas::IManagerForSystemService" 130 "GetNintendoAccountUserResourceCache"
  :buffers ((buf0 #x1A) (buf1 #x6))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+" :layout "ns1/23.0.1")

(defipc-command "nn::account::baas::IManagerForSystemService" 133 "GetNintendoAccountVerificationUrlCache"
  :buffers ((buf0 #xA))
  :outs ((out-raw (bytes #x10 8)))
  :unserved t :firmware "0.0.0+" :layout "ns1/23.0.1")

(defipc-command "nn::account::baas::IManagerForSystemService" 180 "GetRequestForNintendoAccountReauthentication"
  :unserved t :nosig t :firmware "18.0.0-19.0.1")

(defipc-command "nn::account::detail::IAsyncNetworkServiceLicenseKindContext" 0 "GetSystemEvent"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::account::detail::IAsyncNetworkServiceLicenseKindContext" 1 "Cancel"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::account::detail::IAsyncNetworkServiceLicenseKindContext" 2 "HasDone"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::account::detail::IAsyncNetworkServiceLicenseKindContext" 3 "GetResult"
  :unserved t :nosig t :firmware "0.0.0+")

(defipc-command "nn::account::detail::IAsyncNetworkServiceLicenseKindContext" 100 "GetNetworkServiceLicenseKind"
  :unserved t :nosig t :firmware "0.0.0+")
