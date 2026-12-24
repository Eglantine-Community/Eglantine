;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :core)

(%engine 'zbic)

(define-engine-entry zbic zbic-decompress "decompress" (src n dst max)
  (declare (type u32 src n dst max))
  (lib::zbic-frame src n dst max))
