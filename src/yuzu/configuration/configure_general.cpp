// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2016 Citra Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "yuzu/configuration/configure_general.h"

#include <algorithm>
#include <utility>

#include <QDir>
#include <QFileDialog>
#include <QQuickWidget>
#include <QUrl>
#include <QVariant>
#ifdef ENABLE_UPDATE_CHECKER
#include "yuzu/configuration/configure_updates.h"
#endif
#include "common/settings.h"
#include "core/core.h"
#include "qt_common/config/uisettings.h"
#include "yuzu/configuration/setting_row.h"
#include "yuzu/configuration/shared_widget.h"
#include "yuzu/util/qml_message_box.h"

ConfigureGeneral::ConfigureGeneral(const Core::System& system_,
                                   std::shared_ptr<std::vector<ConfigurationShared::Tab*>> group,
                                   const ConfigurationShared::Builder& builder, QWidget* parent)
    : QmlTab(std::move(group), parent), system{system_} {
    setAccessibleName(tr("General"));
    Setup(builder);
    SetConfiguration();
    Expose(QStringLiteral("page"), this);
    LoadQml(QUrl(QStringLiteral("qrc:/qml/ConfigureGeneral.qml")));
}

ConfigureGeneral::~ConfigureGeneral() = default;

void ConfigureGeneral::SetConfiguration() {
    UpdateExternalContentList();
}

void ConfigureGeneral::Setup(const ConfigurationShared::Builder& builder) {
    std::vector<Settings::BasicSetting*> settings;
    for (auto* setting : UISettings::values.linkage.by_category[Settings::Category::UiGeneral]) {
        settings.push_back(setting);
    }

    for (auto* setting : settings) {
        if (setting->Id() == UISettings::values.update_channel.Id() ||
            setting->Id() == UISettings::values.update_variant.Id() ||
            setting->Id() == UISettings::values.check_for_updates.Id()) {
            continue;
        }
        auto* row = builder.BuildRow(setting, apply_funcs, View());
        if (row == nullptr) {
            continue;
        }
        if (!row->Valid()) {
            row->deleteLater();
            continue;
        }
        row->SetSearchGroup(tr("General"));
        row_list.push_back(row);
    }

    std::sort(row_list.begin(), row_list.end(),
              [](ConfigurationShared::SettingRow* lhs, ConfigurationShared::SettingRow* rhs) {
                  return lhs->Setting()->Id() < rhs->Setting()->Id();
              });

#ifdef ENABLE_UPDATE_CHECKER
    updates_page = std::make_unique<ConfigureUpdates>(system, builder);
    connect(updates_page.get(), &ConfigureUpdates::OpenVersionManagerRequested, this,
            &ConfigureGeneral::OpenVersionManagerRequested);
    connect(updates_page.get(), &ConfigureUpdates::LaunchExperimentalBuildRequested, this,
            &ConfigureGeneral::LaunchExperimentalBuildRequested);
#endif
}

QWidget* ConfigureGeneral::UpdatesPage() const {
#ifdef ENABLE_UPDATE_CHECKER
    return updates_page.get();
#else
    return nullptr;
#endif
}

void ConfigureGeneral::SetResetCallback(std::function<void()> callback) {
    reset_callback = std::move(callback);
}

void ConfigureGeneral::ResetDefaults() {
    const auto answer = QmlMessageBox::question(
        this, tr("Eglantine"),
        tr("This reset all settings and remove all per-game configurations. This will not delete "
           "game directories, profiles, or input profiles. Proceed?"),
        QmlMessageBox::Yes | QmlMessageBox::No, QmlMessageBox::No);
    if (answer == QmlMessageBox::No) {
        return;
    }
    UISettings::values.reset_to_defaults = true;
    UISettings::values.is_game_list_reload_pending.exchange(true);
    if (reset_callback) {
        reset_callback();
    }
}

void ConfigureGeneral::ApplyConfiguration() {
    const bool powered_on = system.IsPoweredOn();
    for (const auto& func : apply_funcs) {
        func(powered_on);
    }
#ifdef ENABLE_UPDATE_CHECKER
    updates_page->ApplyConfiguration();
#endif

    std::vector<std::string> new_dirs;
    new_dirs.reserve(static_cast<size_t>(external_directories_.size()));
    for (const QString& dir : external_directories_) {
        new_dirs.push_back(dir.toStdString());
    }
    if (new_dirs != Settings::values.external_content_dirs) {
        Settings::values.external_content_dirs = std::move(new_dirs);
        emit ExternalContentDirsChanged();
    }
}

void ConfigureGeneral::UpdateExternalContentList() {
    QStringList dirs;
    dirs.reserve(static_cast<qsizetype>(Settings::values.external_content_dirs.size()));
    for (const auto& dir : Settings::values.external_content_dirs) {
        dirs.push_back(QString::fromStdString(dir));
    }
    if (dirs == external_directories_) {
        return;
    }
    external_directories_ = std::move(dirs);
    emit externalDirectoriesChanged();
}

void ConfigureGeneral::addExternalContentDirectory() {
    const QString dir_path = QFileDialog::getExistingDirectory(
        this, tr("Select External Content Directory..."), QString());
    if (dir_path.isEmpty()) {
        return;
    }
    QString normalized_path = QDir::toNativeSeparators(dir_path);
    if (!normalized_path.endsWith(QDir::separator())) {
        normalized_path.append(QDir::separator());
    }
    if (external_directories_.contains(normalized_path)) {
        QmlMessageBox::information(this, tr("Directory Already Added"),
                                   tr("This directory is already in the list."));
        return;
    }
    external_directories_.append(normalized_path);
    emit externalDirectoriesChanged();
}

void ConfigureGeneral::removeExternalContentDirectory(int index) {
    if (index < 0 || index >= external_directories_.size()) {
        return;
    }
    external_directories_.removeAt(index);
    emit externalDirectoriesChanged();
}

void ConfigureGeneral::resetDefaults() {
    ResetDefaults();
}

QVariantList ConfigureGeneral::rows() const {
    QVariantList list;
    list.reserve(static_cast<qsizetype>(row_list.size()));
    for (auto* row : row_list) {
        list.push_back(QVariant::fromValue(static_cast<QObject*>(row)));
    }
    return list;
}

bool ConfigureGeneral::canReset() const {
    return Settings::IsConfiguringGlobal();
}
