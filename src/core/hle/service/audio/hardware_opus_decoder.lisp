;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IHardwareOpusDecoder"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_" "HardwareOpus& hardware_opus")
  :initializers ("ServiceFramework{system_, \"IHardwareOpusDecoder\"}" "impl{std::make_unique<AudioCore::OpusDecoder::OpusDecoder>(system_, hardware_opus)}")
  (register "nn::codec::detail::IHardwareOpusDecoder"
    (0 (d "DecodeInterleavedOld"))
    (1 (d "SetContext"))
    (2 (d "DecodeInterleavedForMultiStreamOld"))
    (3 (d "SetContextForMultiStream"))
    (4 (d "DecodeInterleavedWithPerfOld"))
    (5 (d "DecodeInterleavedForMultiStreamWithPerfOld"))
    (6 (d "DecodeInterleavedWithPerfAndResetOld"))
    (7 (d "DecodeInterleavedForMultiStreamWithPerfAndResetOld"))
    (8 (d "DecodeInterleaved"))
    (9 (d "DecodeInterleavedForMultiStream"))))
