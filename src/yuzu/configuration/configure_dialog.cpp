// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: 2016 Citra Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <algorithm>
#include <memory>
#include <utility>
#include <array>
#include <span>
#include <QKeyEvent>
#include <QPalette>
#include <QPointer>
#include <QQmlContext>
#include <QQuickItem>
#include <QQuickWidget>
#include <QResizeEvent>
#include <QScreen>
#include <QTimer>
#include <QUrl>
#include "common/logging.h"
#include "common/settings.h"
#include "common/settings_enums.h"
#include "core/core.h"
#include "qt_common/config/uisettings.h"
#include "qt_common/util/vk.h"
#include "yuzu/configuration/configure_applets.h"
#include "yuzu/configuration/configure_audio.h"
#include "yuzu/configuration/configure_cpu.h"
#include "yuzu/configuration/configure_debug_tab.h"
#include "yuzu/configuration/configure_dialog.h"
#include "yuzu/configuration/configure_filesystem.h"
#include "yuzu/configuration/configure_general.h"
#include "yuzu/configuration/configure_frame_generation.h"
#include "yuzu/configuration/configure_graphics.h"
#include "yuzu/configuration/configure_graphics_advanced.h"
#include "yuzu/configuration/configure_graphics_extensions.h"
#include "yuzu/configuration/configure_hotkeys.h"
#include "yuzu/configuration/configure_input.h"
#include "yuzu/configuration/configure_input_player.h"
#include "yuzu/configuration/configure_network.h"
#include "yuzu/configuration/configure_performance.h"
#include "yuzu/configuration/configure_profile_manager.h"
#include "yuzu/configuration/configure_search.h"
#include "yuzu/configuration/setting_row.h"
#include "yuzu/configuration/settings_frame.h"
#include "yuzu/configuration/configure_system.h"
#include "yuzu/configuration/configure_ui.h"
#include "yuzu/configuration/configure_web.h"
#include "yuzu/hotkeys.h"

namespace SettingsPages {

#include "yuzu/configuration/settings_pages.inc"

}

using namespace SettingsPages;

ConfigureDialog::ConfigureDialog(QWidget* parent, HotkeyRegistry& registry_,
                                 InputCommon::InputSubsystem* input_subsystem,
                                 std::vector<VkDeviceInfo::Record>& vk_device_records,
                                 Core::System& system_, bool enable_web_config)
    : QDialog(parent), registry(registry_),
      system{system_},
      builder{std::make_unique<ConfigurationShared::Builder>(this, !system_.IsPoweredOn())},
      applets_tab{std::make_unique<ConfigureApplets>(system_, nullptr, *builder, this)},
      audio_tab{std::make_unique<ConfigureAudio>(system_, nullptr, *builder, this)},
      cpu_tab{std::make_unique<ConfigureCpu>(system_, nullptr, *builder, this)},
      debug_tab_tab{std::make_unique<ConfigureDebugTab>(system_, this)},
      filesystem_tab{std::make_unique<ConfigureFilesystem>(this)},
      general_tab{std::make_unique<ConfigureGeneral>(system_, nullptr, *builder, this)},
      graphics_advanced_tab{
          std::make_unique<ConfigureGraphicsAdvanced>(system_, nullptr, *builder, this)},
      graphics_extensions_tab{
          std::make_unique<ConfigureGraphicsExtensions>(system_, nullptr, *builder, this)},
      frame_gen_tab{std::make_unique<ConfigureFrameGeneration>(system_, nullptr, *builder, this)},
      ui_tab{std::make_unique<ConfigureUi>(system_, this)},
      graphics_tab{std::make_unique<ConfigureGraphics>(
          system_, vk_device_records, [&]() { graphics_advanced_tab->ExposeComputeOption(); },
          [this](Settings::AspectRatio ratio, Settings::ResolutionSetup setup) {
              ui_tab->UpdateScreenshotInfo(ratio, setup);
          },
          nullptr, *builder, this)},
      hotkeys_tab{std::make_unique<ConfigureHotkeys>(system_.HIDCore(), this)},
      input_tab{std::make_unique<ConfigureInput>(system_, this)},
      network_tab{std::make_unique<ConfigureNetwork>(system_, this)},
      performance_state{std::make_unique<Performance::State>()},
      performance_gpu_tab{
          std::make_unique<ConfigureGpu>(*performance_state, vk_device_records, this)},
      performance_shaders_tab{std::make_unique<ConfigureShaders>(
          system_, nullptr, *builder, vk_device_records, this)},
      profile_tab{std::make_unique<ConfigureProfileManager>(system_, this)},
      system_tab{std::make_unique<ConfigureSystem>(system_, nullptr, *builder, this)},
      web_tab{std::make_unique<ConfigureWeb>(this)} {
    Settings::SetConfiguringGlobal(true);

    input_tab->hide();

    web_tab->SetWebServiceConfigEnabled(enable_web_config);
    hotkeys_tab->Populate(registry);
    input_tab->setHotkeys(hotkeys_tab.get());

    input_tab->Initialize(input_subsystem);

    general_tab->SetResetCallback([&] { this->close(); });

    search = std::make_unique<SettingsSearch>(this);
    UpdateSearchColors();
    frame = new ConfigurationShared::SettingsFrame(
        this, nullptr, search.get(), system.IsPoweredOn(), profile_tab->SidebarSource(),
        profile_tab.get());
    frame->SetFooterNote(tr("Some settings are only available when a game is not running."));
    connect(frame, &ConfigurationShared::SettingsFrame::applyRequested, this,
            &ConfigureDialog::HandleApplyButtonClicked);
    search->SetActivateHandler(
        [this](int category, int tab, QObject* target, const QString& anchor) {
            ActivateSearchResult(category, tab, target, anchor);
        });
    search_results = std::make_unique<QQuickWidget>(this);
    search_results->setObjectName(QStringLiteral("settingsSearchResults"));
    search_results->setResizeMode(QQuickWidget::SizeRootObjectToView);
    search_results->setClearColor(Qt::transparent);
    search_results->setAttribute(Qt::WA_TranslucentBackground);
    search_results->setFocusPolicy(Qt::NoFocus);
    search_results->rootContext()->setContextProperty(QStringLiteral("settingsSearch"), search.get());
    search_results->setSource(QUrl(QStringLiteral("qrc:/qml/SettingsSearchResults.qml")));
    search_results->hide();
    connect(search.get(), &SettingsSearch::resultsVisibleChanged, this, [this] {
        UpdateSearchPopup();
    });
    connect(search.get(), &SettingsSearch::resultsChanged, this, [this] {
        UpdateSearchPopup();
    });
    connect(frame, &ConfigurationShared::SettingsFrame::currentChanged, this, [this] {
        if (search) {
            search->dismiss();
        }
        UpdateSearchPopup();
    });

    SetConfiguration();
    PopulateSelectionList();
    applied_settings = CaptureState();

    connect(ui_tab.get(), &ConfigureUi::LanguageChanged, this, &ConfigureDialog::OnLanguageChanged);
    connect(filesystem_tab.get(), &ConfigureFilesystem::ExternalContentDirsChanged, this,
            &ConfigureDialog::ExternalContentDirsChanged);
    connect(general_tab.get(), &ConfigureGeneral::OpenVersionManagerRequested, this, [this] {
        emit OpenVersionManagerRequested();
        accept();
    });
    connect(general_tab.get(), &ConfigureGeneral::LaunchExperimentalBuildRequested, this,
            [this](const QString& install_dir) {
                emit LaunchExperimentalBuildRequested(install_dir);
                accept();
            });

    setWindowTitle(tr("Eglantine Configuration"));
    frame->Select(0, 0);
    const QSize available = screen()->availableGeometry().size() - QSize{48, 64};
    resize(sizeHint().expandedTo(QSize{1280, 860}).boundedTo(available));
}

ConfigureDialog::~ConfigureDialog() {
    delete frame;
    frame = nullptr;
    search_results.reset();
}

void ConfigureDialog::SetConfiguration() {}

void ConfigureDialog::ApplyConfiguration() {
    general_tab->ApplyConfiguration();
    ui_tab->ApplyConfiguration();
    system_tab->ApplyConfiguration();
    profile_tab->ApplyConfiguration();
    filesystem_tab->ApplyConfiguration();
    input_tab->ApplyConfiguration();
    hotkeys_tab->ApplyConfiguration(registry);
    cpu_tab->ApplyConfiguration();
    graphics_tab->ApplyConfiguration();
    graphics_advanced_tab->ApplyConfiguration();
    graphics_extensions_tab->ApplyConfiguration();
    frame_gen_tab->ApplyConfiguration();
    performance_state->Apply();
    performance_shaders_tab->ApplyConfiguration();
    audio_tab->ApplyConfiguration();
    debug_tab_tab->ApplyConfiguration();
    web_tab->ApplyConfiguration();
    network_tab->ApplyConfiguration();
    applets_tab->ApplyConfiguration();
    system.ApplySettings();
    Settings::LogSettings();

    Settings::SettingsSnapshot current = CaptureState();
    const Settings::RestartChanges changes = Settings::CompareSettings(applied_settings, current);
    applied_settings = std::move(current);
    RequestRestart(changes);
}

Settings::SettingsSnapshot ConfigureDialog::CaptureState() const {
    Settings::SettingsSnapshot snapshot =
        Settings::CaptureSettings({&Settings::values.linkage, &UISettings::values.linkage});
    Settings::CaptureSettingValue(snapshot, "nx2_switches", performance_state->Fingerprint(),
                                  Settings::RestartRequirement::Emulator);
    return snapshot;
}

void ConfigureDialog::RequestRestart(const Settings::RestartChanges& changes) {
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

void ConfigureDialog::changeEvent(QEvent* event) {
    if (event->type() == QEvent::LanguageChange) {
        RetranslateUI();
    } else if (event->type() == QEvent::PaletteChange ||
               event->type() == QEvent::ApplicationPaletteChange) {
        UpdateSearchColors();
        if (frame != nullptr) {
            frame->RefreshPalette();
        }
    }

    QDialog::changeEvent(event);
}

void ConfigureDialog::keyPressEvent(QKeyEvent* event) {
    if (event->key() == Qt::Key_Return || event->key() == Qt::Key_Enter) {
        event->accept();
        if (qobject_cast<QQuickWidget*>(focusWidget()) == nullptr) {
            accept();
        }
        return;
    }
    QDialog::keyPressEvent(event);
}

void ConfigureDialog::resizeEvent(QResizeEvent* event) {
    QDialog::resizeEvent(event);
    UpdateSearchPopup();
}

void ConfigureDialog::UpdateSearchColors() {
    if (search) {
        search->SetPalette(palette());
    }
}

void ConfigureDialog::UpdateSearchPopup() {
    if (!search || !search_results) {
        return;
    }
    if (!search->resultsVisible()) {
        search_results->hide();
        return;
    }
    constexpr int popup_width = 380;
    const int count = search->resultCount();
    const int rows = std::min(count, 6);
    const int popup_height = count == 0 ? 64 : 12 + rows * 46;
    int x = width() - popup_width - 16;
    int y = 48;
    if (const QRect field = frame->SearchFieldRect(); field.isValid()) {
        x = field.right() + 1 - popup_width;
        y = field.bottom() + 5;
    }
    x = std::clamp(x, 8, std::max(8, width() - popup_width - 8));
    y = std::clamp(y, 8, std::max(8, height() - popup_height - 8));
    search_results->setGeometry(x, y, popup_width, popup_height);
    search_results->show();
    search_results->raise();
}

void ConfigureDialog::ActivateSearchResult(int category, int tab, QObject* target,
                                           const QString& anchor) {
    frame->Select(category, tab);
    QPointer<QObject> target_guard = target;
    QTimer::singleShot(0, this, [target_guard, anchor] {
        QObject* target_object = target_guard.data();
        if (target_object == nullptr) {
            return;
        }
        if (auto* row = qobject_cast<ConfigurationShared::SettingRow*>(target_object)) {
            auto* view = qobject_cast<QQuickWidget*>(row->parent());
            if (view == nullptr) {
                for (QObject* ancestor = row->parent(); ancestor != nullptr;
                     ancestor = ancestor->parent()) {
                    view = qobject_cast<QQuickWidget*>(ancestor);
                    if (view != nullptr) {
                        break;
                    }
                }
            }
            row->highlight();
            if (view != nullptr) {
                view->setFocus(Qt::OtherFocusReason);
                if (QQuickItem* root = view->rootObject()) {
                    QMetaObject::invokeMethod(
                        root, "revealSetting",
                        Q_ARG(QVariant, QVariant::fromValue(static_cast<QObject*>(row))));
                }
            }
        } else if (auto* qml_tab = qobject_cast<ConfigurationShared::QmlTab*>(target_object)) {
            QQuickWidget* view = qml_tab->QuickView();
            if (view != nullptr) {
                view->setFocus(Qt::OtherFocusReason);
                if (QQuickItem* root = view->rootObject(); root != nullptr && !anchor.isEmpty()) {
                    QMetaObject::invokeMethod(root, "revealAnchor", Q_ARG(QVariant, anchor));
                }
            }
        }
    });
}

void ConfigureDialog::RetranslateUI() {
    if (frame == nullptr) {
        return;
    }
    setWindowTitle(tr("Eglantine Configuration"));
    frame->SetFooterNote(tr("Some settings are only available when a game is not running."));
    frame->Retranslate();
    PopulateSelectionList();
}

void ConfigureDialog::HandleApplyButtonClicked() {
    UISettings::values.configuration_applied = true;
    ApplyConfiguration();
}

void ConfigureDialog::PopulateSelectionList() {
    const auto pages_of = [this](SettingsPage page) -> QList<QWidget*> {
        switch (page) {
        case SettingsPage::General:
            return {general_tab.get()};
        case SettingsPage::Updates:
            if (QWidget* const updates_page = general_tab->UpdatesPage()) {
                return {updates_page};
            }
            return {};
        case SettingsPage::Hotkeys:
            return {hotkeys_tab.get()};
        case SettingsPage::Ui:
            return {ui_tab.get()};
        case SettingsPage::Web:
            return {web_tab.get()};
        case SettingsPage::Debug:
            return {debug_tab_tab.get()};
        case SettingsPage::Mcp:
            if (QWidget* const mcp_page = debug_tab_tab->McpPage()) {
                return {mcp_page};
            }
            return {};
        case SettingsPage::System:
            return {system_tab.get()};
        case SettingsPage::Profiles:
            return {profile_tab.get()};
        case SettingsPage::Network:
            return {network_tab.get()};
        case SettingsPage::Filesystem:
            return {filesystem_tab.get()};
        case SettingsPage::Applets:
            return {applets_tab.get()};
        case SettingsPage::Cpu:
            return {cpu_tab.get()};
        case SettingsPage::Graphics:
            return {graphics_tab.get()};
        case SettingsPage::GraphicsAdvanced:
            return {graphics_advanced_tab.get()};
        case SettingsPage::GraphicsExtensions:
            return {graphics_extensions_tab.get()};
        case SettingsPage::FrameGeneration:
            return {frame_gen_tab.get()};
        case SettingsPage::Gpu:
            return {performance_gpu_tab.get()};
        case SettingsPage::Shaders:
            return {performance_shaders_tab.get()};
        case SettingsPage::Audio:
            return {audio_tab.get()};
        case SettingsPage::Controls:
            return input_tab->GetSubTabs();
        case SettingsPage::Addons:
        case SettingsPage::Tweaks:
        case SettingsPage::GameInfo:
        case SettingsPage::InputProfiles:
        case SettingsPage::GalaxyMouse:
            break;
        }
        return {};
    };

    std::vector<ConfigurationShared::SettingsFrame::Category> categories;
    std::vector<SettingsSearch::Page> search_pages;
    for (const SettingsCategoryInfo& info : settings_categories) {
        const int row = static_cast<int>(categories.size());
        ConfigurationShared::SettingsFrame::Category category{
            tr(info.label), {}, QString::fromUtf8(info.icon), info.separator};
        for (const SettingsPage page_id : info.pages) {
            for (QWidget* page : pages_of(page_id)) {
                const int index = static_cast<int>(category.tabs.size());
                if (page == profile_tab.get()) {
                    profiles_category = row;
                    profiles_index = index;
                }
                category.tabs.push_back({page->accessibleName(), page});
                search_pages.push_back({row, index, category.name, page->accessibleName(), page});
            }
        }
        categories.push_back(std::move(category));
    }
    frame->SetCategories(std::move(categories));
    if (search) {
        search->SetPages(std::move(search_pages));
    }
}

void ConfigureDialog::SelectProfilesTab() {
    frame->Select(profiles_category, profiles_index);
}

void ConfigureDialog::OnLanguageChanged(const QString& locale) {
    emit LanguageChanged(locale);
    UISettings::values.is_game_list_reload_pending = true;
    ApplyConfiguration();
    RetranslateUI();
    SetConfiguration();
}
