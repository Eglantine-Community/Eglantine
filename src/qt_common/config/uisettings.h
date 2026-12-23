// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: 2016 Citra Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <array>
#include <atomic>
#include <set>
#include <string_view>
#include <vector>
#include <QByteArray>
#include <QMetaType>
#include <QPalette>
#include <QSize>
#include <QString>
#include <QStringList>
#include <QVector>
#include <qdir.h>
#include "common/common_types.h"
#include "common/settings.h"
#include "common/settings_enums.h"
#include "qt_common/config/qt_config.h"

using Settings::Category;
using Settings::ConfirmStop;
using Settings::Setting;
using Settings::SwitchableSetting;

#ifndef CANNOT_EXPLICITLY_INSTANTIATE
namespace Settings {
extern template class Setting<bool>;
extern template class Setting<std::string>;
extern template class Setting<u16, true>;
extern template class Setting<u32>;
extern template class Setting<u8, true>;
extern template class Setting<u8>;
extern template class Setting<unsigned long long>;
}
#endif

namespace UISettings {

struct ContextualShortcut {
    std::string keyseq;
    std::string controller_keyseq;
    int context;
    bool repeat;
};

struct Shortcut {
    std::string name;
    std::string group;
    ContextualShortcut shortcut;
};

struct Theme {
    const char* name;
    const char* id;
    bool dark;
    bool branded;
    u32 gpu_fast_color = 0;
    u32 gpu_accurate_color = 0;
};

inline constexpr char system_theme[] = "system";
inline constexpr char default_theme[] = "system";
extern const std::array<Theme, 5> themes;
const Theme& GetTheme(std::string_view id);
QPalette MakePalette(const Theme& theme);

struct GameDir {
    std::string path;
    bool deep_scan = false;
    bool expanded = false;
    bool operator==(const GameDir& rhs) const {
        return path == rhs.path;
    }
    bool operator!=(const GameDir& rhs) const {
        return !operator==(rhs);
    }
};

struct Values {
#include "qt_common/config/uisettings_values.inc"
};

extern Values values;

u32 CalculateWidth(u32 height, Settings::AspectRatio ratio);

constexpr u32 MinGameIconSize = 64;
constexpr u32 MaxGameIconSize = 256;
constexpr u32 GameIconSizeStep = 32;

constexpr u32 MaxGameIconSizeForMode(Settings::GameListMode mode) {
    return mode == Settings::GameListMode::CarouselView ? 512 : MaxGameIconSize;
}

Settings::Setting<u32, true>& GameIconSizeSetting(Settings::GameListMode mode);
u32 GameIconSize(Settings::GameListMode mode);
u32 GameIconSize();

void SaveWindowState();
void RestoreWindowState(std::unique_ptr<QtConfig>& qtConfig);

extern const std::array<Shortcut, 36> default_hotkeys;

}

Q_DECLARE_METATYPE(UISettings::GameDir*);

Q_DECLARE_METATYPE(Settings::GpuAccuracy);
Q_DECLARE_METATYPE(Settings::DmaAccuracy);
Q_DECLARE_METATYPE(Settings::FullscreenMode);
Q_DECLARE_METATYPE(Settings::NvdecEmulation);
Q_DECLARE_METATYPE(Settings::ResolutionSetup);
Q_DECLARE_METATYPE(Settings::ScalingFilter);
Q_DECLARE_METATYPE(Settings::AntiAliasing);
Q_DECLARE_METATYPE(Settings::RendererBackend);
Q_DECLARE_METATYPE(Settings::AstcRecompression);
Q_DECLARE_METATYPE(Settings::AstcDecodeMode);
Q_DECLARE_METATYPE(Settings::SpirvOptimizeMode);
