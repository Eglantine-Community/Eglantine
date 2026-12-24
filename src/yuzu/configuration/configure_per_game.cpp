// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <algorithm>
#include <filesystem>
#include <memory>
#include <string>
#include <utility>
#include <vector>

#include <fmt/ranges.h>

#include <array>
#include <span>

#include <QImage>
#include <QKeyEvent>
#include <QPalette>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickWidget>
#include <QScreen>
#include <QString>
#include <QUrl>

#include "common/fs/fs_util.h"
#include "common/game_presets.h"
#include "common/settings_enums.h"
#include "common/settings_input.h"
#include "configuration/shared_widget.h"
#include "core/core.h"
#include "core/file_sys/control_metadata.h"
#include "core/file_sys/patch_manager.h"
#include "core/file_sys/xts_archive.h"
#include "core/loader/loader.h"
#include "frontend_common/config.h"
#include "qt_common/config/uisettings.h"
#include "qt_common/qt_common.h"
#include "qt_common/util/vk.h"
#include "yuzu/configuration/configuration_shared.h"
#include "yuzu/configuration/configure_applets.h"
#include "yuzu/configuration/configure_audio.h"
#include "yuzu/configuration/configure_cpu.h"
#include "yuzu/configuration/configure_frame_generation.h"
#include "yuzu/configuration/configure_graphics.h"
#include "yuzu/configuration/configure_graphics_advanced.h"
#include "yuzu/configuration/configure_graphics_extensions.h"
#include "yuzu/configuration/configure_input_per_game.h"
#include "yuzu/configuration/configure_network.h"
#include "yuzu/configuration/configure_per_game.h"
#include "yuzu/configuration/vtx_hle_grey.h"
#include "yuzu/configuration/configure_per_game_addons.h"
#include "yuzu/configuration/configure_per_game_tweaks.h"
#include "yuzu/configuration/configure_system.h"
#include "yuzu/configuration/settings_frame.h"
#include "yuzu/util/image_store_provider.h"
#include "yuzu/util/util.h"

namespace SettingsPages {

#include "yuzu/configuration/settings_pages.inc"

}

using namespace SettingsPages;

ConfigurePerGame::ConfigurePerGame(QWidget* parent, u64 title_id_, const std::string& file_name,
                                   std::vector<VkDeviceInfo::Record>& vk_device_records_,
                                   Core::System& system_)
    : QDialog(parent), title_id{title_id_},
      system{system_},
      builder{std::make_unique<ConfigurationShared::Builder>(this, !system_.IsPoweredOn())},
      tab_group{std::make_shared<std::vector<ConfigurationShared::Tab*>>()},
      vk_device_records{vk_device_records_} {
    const auto file_path = std::filesystem::path(Common::FS::ToU8String(file_name));
    const auto config_file_name = title_id == 0 ? Common::FS::PathToUTF8String(file_path.filename())
                                                : fmt::format("{:016X}", title_id);
    game_config = std::make_unique<QtConfig>(config_file_name, Config::ConfigType::PerGameConfig);
    addons_tab = std::make_unique<ConfigurePerGameAddons>(system_, this);
    input_tab = std::make_unique<ConfigureInputPerGame>(system_, game_config.get(), this);
    network_tab = std::make_unique<ConfigureNetwork>(system_, this);
    BuildSettingTabs();
    if (ConfigurePerGameTweaks::HasContent(title_id)) {
        tweaks_tab = std::make_unique<ConfigurePerGameTweaks>(title_id, system_, *builder, this);
        connect(tweaks_tab.get(), &ConfigurePerGameTweaks::ApplyRecommendedRequested, this,
                &ConfigurePerGame::ApplyRecommendedSettings);
    }

    info_view = new QQuickWidget(this);
    info_view->setObjectName(QStringLiteral("perGameInfo"));
    info_view->setResizeMode(QQuickWidget::SizeRootObjectToView);
    info_view->setClearColor(palette().color(QPalette::Window));
    info_view->setFixedWidth(330);
    icon_store = new ImageStoreProvider;
    info_view->engine()->addImageProvider(QStringLiteral("pergame"), icon_store);

    frame = new ConfigurationShared::SettingsFrame(this, info_view, nullptr, system.IsPoweredOn());
    frame->SetFooterNote(tr("Some settings are only available when a game is not running."));
    connect(frame, &ConfigurationShared::SettingsFrame::applyRequested, this,
            &ConfigurePerGame::HandleApplyButtonClicked);
    connect(frame, &ConfigurationShared::SettingsFrame::currentChanged, this,
            &ConfigurePerGame::OnPageChanged);

    info_view->rootContext()->setContextProperty(QStringLiteral("theme"), &frame->Theme());
    info_view->rootContext()->setContextProperty(QStringLiteral("game"), this);
    info_view->setSource(QUrl{QStringLiteral("qrc:/qml/PerGameInfo.qml")});

    AddTabs();

    setFocusPolicy(Qt::ClickFocus);
    setWindowTitle(tr("Properties"));
    setMinimumWidth(900);
    resize(980, 607);

    addons_tab->SetTitleId(title_id);

    LoadConfiguration();
    applied_settings = CaptureState();

    if (UISettings::values.game_properties_size.isValid()) {
        resize(UISettings::values.game_properties_size);
    }
    if (const QScreen* current_screen = parent ? parent->screen() : screen()) {
        const int available_height = std::max(1, current_screen->availableGeometry().height() - 64);
        resize(width(), std::min(height(), available_height));
    }
}

ConfigurePerGame::~ConfigurePerGame() {
    UISettings::values.game_properties_size = size();
    frame->blockSignals(true);
    delete info_view;
    info_view = nullptr;
    delete frame;
    frame = nullptr;
}

void ConfigurePerGame::OnPageChanged() {
    QWidget* const page = frame->CurrentPage();
    if (rebuilding_tabs || page == last_page) {
        return;
    }
    last_page = page;
    if (tweaks_tab != nullptr && page == tweaks_tab.get() && !system.IsPoweredOn()) {
        ApplySettingTabs();
        tweaks_tab->RefreshRecommendations();
    }
}

void ConfigurePerGame::BuildSettingTabs() {
    tab_group->clear();
    audio_tab = std::make_unique<ConfigureAudio>(system, tab_group, *builder, this);
    cpu_tab = std::make_unique<ConfigureCpu>(system, tab_group, *builder, this);
    graphics_advanced_tab =
        std::make_unique<ConfigureGraphicsAdvanced>(system, tab_group, *builder, this);
    graphics_advanced_tab->SetUpMeshShaderMode(vk_device_records);
    graphics_extensions_tab =
        std::make_unique<ConfigureGraphicsExtensions>(system, tab_group, *builder, this);
    graphics_tab = std::make_unique<ConfigureGraphics>(
        system, vk_device_records, [&]() { graphics_advanced_tab->ExposeComputeOption(); },
        [](Settings::AspectRatio, Settings::ResolutionSetup) {}, tab_group, *builder, this);
    frame_gen_tab = std::make_unique<ConfigureFrameGeneration>(system, tab_group, *builder, this);
    system_tab = std::make_unique<ConfigureSystem>(system, tab_group, *builder, this);
    applets_tab = std::make_unique<ConfigureApplets>(system, tab_group, *builder, this);
}

void ConfigurePerGame::AddTabs() {
    const auto page_of = [this](SettingsPage page) -> QWidget* {
        switch (page) {
        case SettingsPage::Addons:
            return addons_tab.get();
        case SettingsPage::Tweaks:
            return tweaks_tab.get();
        case SettingsPage::System:
            return system_tab.get();
        case SettingsPage::Cpu:
            return cpu_tab.get();
        case SettingsPage::Graphics:
            return graphics_tab.get();
        case SettingsPage::GraphicsAdvanced:
            return graphics_advanced_tab.get();
        case SettingsPage::GraphicsExtensions:
            return graphics_extensions_tab.get();
        case SettingsPage::FrameGeneration:
            return frame_gen_tab.get();
        case SettingsPage::Audio:
            return audio_tab.get();
        case SettingsPage::InputProfiles:
            return input_tab.get();
        case SettingsPage::Network:
            return network_tab.get();
        case SettingsPage::Applets:
            return applets_tab.get();
        default:
            return nullptr;
        }
    };
    ConfigurationShared::SettingsFrame::Category category;
    for (const GameTabInfo& info : game_tabs) {
        if (QWidget* const page = page_of(info.page)) {
            category.tabs.push_back({tr(info.label), page});
        }
    }
    std::vector<ConfigurationShared::SettingsFrame::Category> categories;
    categories.push_back(std::move(category));
    frame->SetCategories(std::move(categories));
}

void ConfigurePerGame::ApplySettingTabs() {
    for (const auto tab : *tab_group) {
        tab->ApplyConfiguration();
    }
}

void ConfigurePerGame::ApplyRecommendedSettings(const std::set<std::string>& keys) {
    const auto* preset = Settings::FindGamePreset(title_id);
    if (preset == nullptr || keys.empty() || system.IsPoweredOn()) {
        return;
    }
    ApplySettingTabs();
    Settings::SetRecommendedSettings(Settings::values, *preset, false, &keys);

    rebuilding_tabs = true;
    BuildSettingTabs();
    AddTabs();
    rebuilding_tabs = false;
    last_page = frame->CurrentPage();
    tweaks_tab->RefreshRecommendations();
}

void ConfigurePerGame::ApplyConfiguration() {
    ApplySettingTabs();
    if (tweaks_tab != nullptr) {
        tweaks_tab->ApplyConfiguration();
    }
    addons_tab->ApplyConfiguration();
    input_tab->ApplyConfiguration();
    network_tab->ApplyConfiguration();
    applets_tab->ApplyConfiguration();

    if (Settings::IsDockedMode() && Settings::values.players.GetValue()[0].controller_type ==
                                        Settings::ControllerType::Handheld) {
        Settings::values.use_docked_mode.SetValue(Settings::ConsoleMode::Handheld);
        Settings::values.use_docked_mode.SetGlobal(true);
    }

    system.ApplySettings();
    Settings::LogSettings();

    game_config->SaveAllValues();

    Settings::SettingsSnapshot current = CaptureState();
    const Settings::RestartChanges changes = Settings::CompareSettings(applied_settings, current);
    applied_settings = std::move(current);
    RequestRestart(changes);
}

Settings::SettingsSnapshot ConfigurePerGame::CaptureState() const {
    return Settings::CaptureSettings({&Settings::values.linkage, &UISettings::values.linkage});
}

void ConfigurePerGame::RequestRestart(const Settings::RestartChanges& changes) {
    if (!changes.RequiresAnyRestart()) {
        return;
    }
    const auto choice =
        ConfigurationShared::AskRestart(this, changes, system.IsPoweredOn());
    if (choice == ConfigurationShared::RestartChoice::Emulator) {
        emit RestartEmulatorRequested();
    } else if (choice == ConfigurationShared::RestartChoice::Game) {
        emit RestartGameRequested();
    } else {
        return;
    }
    if (isVisible()) {
        reject();
    }
}

void ConfigurePerGame::changeEvent(QEvent* event) {
    if (event->type() == QEvent::LanguageChange) {
        RetranslateUI();
    } else if ((event->type() == QEvent::PaletteChange ||
                event->type() == QEvent::ApplicationPaletteChange) &&
               frame != nullptr) {
        frame->RefreshPalette();
        info_view->setClearColor(palette().color(QPalette::Window));
    }

    QDialog::changeEvent(event);
}

void ConfigurePerGame::keyPressEvent(QKeyEvent* event) {
    if (event->key() == Qt::Key_Return || event->key() == Qt::Key_Enter) {
        event->accept();
        if (qobject_cast<QQuickWidget*>(focusWidget()) == nullptr) {
            accept();
        }
        return;
    }
    QDialog::keyPressEvent(event);
}

void ConfigurePerGame::RetranslateUI() {
    if (frame == nullptr) {
        return;
    }
    setWindowTitle(tr("Properties"));
    frame->SetFooterNote(tr("Some settings are only available when a game is not running."));
    frame->Retranslate();
    info_view->engine()->retranslate();
    AddTabs();
}

void ConfigurePerGame::SetIcon(const std::vector<u8>& bytes) {
    QImage image;
    if (!image.loadFromData(bytes.data(), static_cast<int>(bytes.size()))) {
        return;
    }
    icon_store->Set(QStringLiteral("icon"),
                    image.scaled(256, 256, Qt::IgnoreAspectRatio, Qt::SmoothTransformation));
    icon_source = QStringLiteral("image://pergame/icon?r=%1").arg(++icon_revision);
}

void ConfigurePerGame::HandleApplyButtonClicked() {
    UISettings::values.configuration_applied = true;
    ApplyConfiguration();
}

void ConfigurePerGame::LoadFromFile(FileSys::VirtualFile file_) {
    file = std::move(file_);
    ConfigurationShared::VtxHleGrey& vtx_hle = builder->VtxHle();
    vtx_hle.SetSwitch2Program(Loader::IsSwitch2Program(file, title_id, 0));
    vtx_hle.SetTargetIsRunningGame(system.IsPoweredOn() &&
                                   title_id == system.GetApplicationProcessProgramID());
    LoadConfiguration();
}

void ConfigurePerGame::LoadConfiguration() {
    if (file == nullptr) {
        return;
    }

    addons_tab->LoadFromFile(file);

    title_id_text = QStringLiteral("%1").arg(title_id, 16, 16, QLatin1Char{'0'}).toUpper();

    const FileSys::PatchManager pm{title_id, system.GetFileSystemController(),
                                   system.GetContentProvider()};
    const auto control = pm.GetControlMetadata();
    const auto loader = Loader::GetLoader(system, file);

    if (control.first != nullptr) {
        version_text = QString::fromStdString(control.first->GetVersionString());
        game_name = QString::fromStdString(control.first->GetApplicationName());
        developer_text = QString::fromStdString(control.first->GetDeveloperName());
    } else {
        std::string title;
        if (loader->ReadTitle(title) == Loader::ResultStatus::Success) {
            game_name = QString::fromStdString(title);
        }

        FileSys::NACP nacp;
        if (loader->ReadControlData(nacp) == Loader::ResultStatus::Success) {
            developer_text = QString::fromStdString(nacp.GetDeveloperName());
        }

        version_text = QStringLiteral("1.0.0");
    }

    if (control.second != nullptr) {
        SetIcon(control.second->ReadAllBytes());
    } else {
        std::vector<u8> bytes;
        if (loader->ReadIcon(bytes) == Loader::ResultStatus::Success) {
            SetIcon(bytes);
        }
    }

    file_name_text = QString::fromStdString(file->GetName());
    format_text = QString::fromStdString(Loader::GetFileTypeString(loader->GetFileType()));
    size_text = QtCommon::ReadableByteSize(file->GetSize());
    emit infoChanged();
}
