// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "yuzu/configuration/configure_cpu.h"

#include <utility>

#include <QQuickWidget>
#include <QUrl>
#include <QVariant>

#include "common/settings.h"
#include "core/core.h"
#include "yuzu/configuration/setting_row.h"
#include "yuzu/configuration/shared_widget.h"

namespace {

QVariantList ToVariantList(const std::vector<ConfigurationShared::SettingRow*>& rows) {
    QVariantList list;
    list.reserve(static_cast<qsizetype>(rows.size()));
    for (auto* row : rows) {
        list.push_back(QVariant::fromValue(static_cast<QObject*>(row)));
    }
    return list;
}

}

ConfigureCpu::ConfigureCpu(const Core::System& system_,
                           std::shared_ptr<std::vector<ConfigurationShared::Tab*>> group,
                           const ConfigurationShared::Builder& builder, QWidget* parent)
    : QmlTab(std::move(group), parent), system{system_} {
    setAccessibleName(tr("CPU"));
    Setup(builder);
    Expose(QStringLiteral("page"), this);
    LoadQml(QUrl(QStringLiteral("qrc:/qml/ConfigureCpu.qml")));
}

ConfigureCpu::~ConfigureCpu() = default;

void ConfigureCpu::SetConfiguration() {}

void ConfigureCpu::Setup(const ConfigurationShared::Builder& builder) {
    std::vector<Settings::BasicSetting*> settings;
    const auto push = [&](Settings::Category category) {
        for (const auto setting : Settings::values.linkage.by_category[category]) {
            settings.push_back(setting);
        }
    };

    push(Settings::Category::Cpu);

    for (const auto setting : settings) {
        auto* row = builder.BuildRow(setting, apply_funcs, View());
        if (row == nullptr) {
            continue;
        }
        if (!row->Valid()) {
            row->deleteLater();
            continue;
        }

        if (setting->Id() == Settings::values.cpu_backend.Id()) {
            row->SetSearchGroup(tr("CPU Backend"));
            backend_rows.push_back(row);
        } else if (setting->Id() == Settings::values.cpu_ticks.Id() ||
                   setting->Id() == Settings::values.prefer_3d_vcache.Id()) {
            row->SetSearchGroup(tr("General"));
            general_rows.push_back(row);
        }
    }
}

void ConfigureCpu::ApplyConfiguration() {
    const bool is_powered_on = system.IsPoweredOn();
    for (const auto& apply_func : apply_funcs) {
        apply_func(is_powered_on);
    }
}

QVariantList ConfigureCpu::backendRows() const {
    return ToVariantList(backend_rows);
}

QVariantList ConfigureCpu::generalRows() const {
    return ToVariantList(general_rows);
}

bool ConfigureCpu::showBackend() const {
#if defined(HAS_NCE) || defined(HAS_SCARLETNX)
    return true;
#else
    return false;
#endif
}
