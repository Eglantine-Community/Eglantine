// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QString>

#include "common/uuid.h"

class QPixmap;

namespace ProfileImages {

/// Where the account service keeps this profile's picture.
[[nodiscard]] QString Path(const Common::UUID& uuid);

/// Writes the picture, replacing any previous one. Returns false and fills `error` when the NAND
/// folder cannot be written.
bool Save(const Common::UUID& uuid, const QPixmap& pixmap, QString* error = nullptr);

} // namespace ProfileImages
