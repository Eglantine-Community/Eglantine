;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IServiceGetterInterface"
  :namespace "Service::NS"
  :parameters ("Core::System& system_" "const char* name")
  :initializers ("ServiceFramework{system_, name}")
  (register "nn::ns::detail::IServiceGetterInterface"
    (7988 (d "GetDynamicRightsInterface"))
    (7989 (d "GetReadOnlyApplicationControlDataInterface"))
    (7991 (d "GetReadOnlyApplicationRecordInterface"))
    (7992 (d "GetECommerceInterface"))
    (7993 (d "GetApplicationVersionInterface"))
    (7994 (d "GetFactoryResetInterface"))
    (7995 (d "GetAccountProxyInterface"))
    (7996 (d "GetApplicationManagerInterface"))
    (7997 (d "GetDownloadTaskInterface"))
    (7998 (d "GetContentManagementInterface"))
    (7999 (d "GetDocumentInterface"))))
