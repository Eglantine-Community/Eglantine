;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later
;; SPDX-FileCopyrightText: Copyright 2017-2018 libnx Authors
;; SPDX-License-Identifier: ISC

(defconstructor "SFDNSRES"
  :namespace "Service::Sockets"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"sfdnsres\"}")
  (register "nn::socket::resolver::IResolver"
    (2 "GetHostByNameRequest")
    (5 "GetGaiStringErrorRequest")
    (6 "GetAddrInfoRequest")
    (10 "GetHostByNameRequestWithOptions")
    (12 "GetAddrInfoRequestWithOptions")
    (14 "ResolverSetOptionRequest")))

(defconstructor "DNS_PRIV"
  :namespace "Service::Sockets"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"dns:priv\"}")
  (register "nn::socket::resolver::IPrivateResolver"))
