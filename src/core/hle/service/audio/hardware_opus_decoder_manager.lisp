;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IHardwareOpusDecoderManager"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"hwopus\"}" "system{system_}" "impl{system}")
  (register "nn::codec::detail::IHardwareOpusDecoderManager"
    (0 (d "OpenHardwareOpusDecoder"))
    (1 (d "GetWorkBufferSize"))
    (2 (d "OpenHardwareOpusDecoderForMultiStream"))
    (3 (d "GetWorkBufferSizeForMultiStream"))
    (4 (d "OpenHardwareOpusDecoderEx"))
    (5 (d "GetWorkBufferSizeEx"))
    (6 (d "OpenHardwareOpusDecoderForMultiStreamEx"))
    (7 (d "GetWorkBufferSizeForMultiStreamEx"))
    (8 (d "GetWorkBufferSizeExEx"))
    (9 (d "GetWorkBufferSizeForMultiStreamExEx"))
    (100 "OpenHwacodClient")))
