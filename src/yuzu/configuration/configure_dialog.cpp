// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: 2016 Citra Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <functional>
#include <memory>
#include <utility>
#include <QCoreApplication>
#include <QFrame>
#include <QLayout>
#include <QListWidgetItem>
#include <QScreen>
#include <QScrollArea>
#include <QScrollBar>
#include <QSignalBlocker>
#include <QTabWidget>
#include "common/logging.h"
#include "common/settings.h"
#include "common/settings_enums.h"
#include "core/core.h"
#include "qt_common/config/uisettings.h"
#include "qt_common/util/vk.h"
#include "ui_configure.h"
#include "yuzu/configuration/configure_applets.h"
#include "yuzu/configuration/configure_audio.h"
#include "yuzu/configuration/configure_cpu.h"
#include "yuzu/configuration/configure_debug.h"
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
#include "yuzu/configuration/configure_system.h"
#include "yuzu/configuration/configure_ui.h"
#include "yuzu/configuration/configure_web.h"
#include "yuzu/hotkeys.h"

namespace {

std::function<QString()> Translated(const char* context, const char* text) {
    return [context, text] { return QCoreApplication::translate(context, text); };
}

}

ConfigureDialog::ConfigureDialog(QWidget* parent, HotkeyRegistry& registry_,
                                 InputCommon::InputSubsystem* input_subsystem,
                                 std::vector<VkDeviceInfo::Record>& vk_device_records_,
                                 Core::System& system_, bool enable_web_config_)
    : QDialog(parent), ui{std::make_unique<Ui::ConfigureDialog>()}, registry(registry_),
      system{system_},
      input_subsystem{input_subsystem},
      vk_device_records{vk_device_records_},
      enable_web_config{enable_web_config_},
      builder{std::make_unique<ConfigurationShared::Builder>(this, !system_.IsPoweredOn())},
      performance_state{std::make_unique<Performance::State>()},
      general_tab{std::make_unique<ConfigureGeneral>(system_, nullptr, *builder, this)},
      ui_tab{std::make_unique<ConfigureUi>(system_, this)},
      applets_tab{[this] {
          return std::make_unique<ConfigureApplets>(system, nullptr, *builder, this);
      }},
      audio_tab{[this] {
          return std::make_unique<ConfigureAudio>(system, nullptr, *builder, this);
      }},
      cpu_tab{[this] {
          return std::make_unique<ConfigureCpu>(system, nullptr, *builder, this);
      }},
      debug_tab_tab{[this] { return std::make_unique<ConfigureDebugTab>(system, this); }},
      filesystem_tab{[this] { return std::make_unique<ConfigureFilesystem>(this); }},
      graphics_advanced_tab{[this] {
          auto tab = std::make_unique<ConfigureGraphicsAdvanced>(system, nullptr, *builder, this);
          if (expose_compute_option) {
              tab->ExposeComputeOption();
          }
          return tab;
      }},
      graphics_extensions_tab{[this] {
          return std::make_unique<ConfigureGraphicsExtensions>(system, nullptr, *builder, this);
      }},
      frame_gen_tab{[this] {
          return std::make_unique<ConfigureFrameGeneration>(system, nullptr, *builder, this);
      }},
      graphics_tab{[this] {
          return std::make_unique<ConfigureGraphics>(
              system, vk_device_records,
              [this] {
                  expose_compute_option = true;
                  if (auto* tab = graphics_advanced_tab.Built()) {
                      tab->ExposeComputeOption();
                  }
              },
              [this](Settings::AspectRatio ratio, Settings::ResolutionSetup setup) {
                  ui_tab->UpdateScreenshotInfo(ratio, setup);
              },
              nullptr, *builder, this);
      }},
      hotkeys_tab{[this] {
          auto tab = std::make_unique<ConfigureHotkeys>(system.HIDCore(), this);
          tab->Populate(registry);
          return tab;
      }},
      input_tab{[this] {
          auto tab = std::make_unique<ConfigureInput>(system, this);
          tab->Initialize(this->input_subsystem);
          tab->hide();
          return tab;
      }},
      network_tab{[this] { return std::make_unique<ConfigureNetwork>(system, this); }},
      performance_gpu_tab{[this] {
          return std::make_unique<ConfigureGpu>(*performance_state, vk_device_records, this);
      }},
      performance_shaders_tab{[this] {
          return std::make_unique<ConfigureShaders>(system, *builder, vk_device_records, this);
      }},
      performance_ram_tab{[this] {
          return std::make_unique<ConfigureRam>(system, *builder, this);
      }},
      profile_tab{[this] { return std::make_unique<ConfigureProfileManager>(system, this); }},
      system_tab{[this] {
          return std::make_unique<ConfigureSystem>(system, nullptr, *builder, this);
      }},
      web_tab{[this] {
          auto tab = std::make_unique<ConfigureWeb>(this);
          tab->SetWebServiceConfigEnabled(enable_web_config);
          return tab;
      }} {
    Settings::SetConfiguringGlobal(true);

    ui->setupUi(this);
    ui->buttonBox->button(QDialogButtonBox::Ok)
        ->setObjectName(QStringLiteral("configureAcceptButton"));

    ui_tab->hide();
    general_tab->SetResetCallback([&] { this->close(); });

    SetConfiguration();
    PopulateSelectionList();
    applied_settings = CaptureState();

    connect(ui_tab.get(), &ConfigureUi::LanguageChanged, this, &ConfigureDialog::OnLanguageChanged);
    connect(general_tab.get(), &ConfigureGeneral::ExternalContentDirsChanged, this,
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
    connect(ui->selectorList, &QListWidget::currentRowChanged, this, [this](int row) {
        if (row < 0) {
            return;
        }
        EnsureCategoryBuilt(row);
        if (auto* tabs = qobject_cast<QTabWidget*>(ui->categoryStack->widget(row))) {
            EnsureTabBuilt(row, tabs->currentIndex());
        }
        ui->categoryStack->setCurrentIndex(row);
    });

    if (system.IsPoweredOn()) {
        QPushButton* apply_button = ui->buttonBox->addButton(QDialogButtonBox::Apply);
        connect(apply_button, &QAbstractButton::clicked, this,
                &ConfigureDialog::HandleApplyButtonClicked);
    }

    for (auto* button : ui->buttonBox->buttons()) {
        button->setIcon({});
    }

    ui->selectorList->setCurrentRow(0);
    const QSize available = screen()->availableGeometry().size() - QSize{48, 64};
    resize(sizeHint().expandedTo(QSize{1150, 780}).boundedTo(available));

    ui->buttonBox->setFocus();
}

ConfigureDialog::~ConfigureDialog() = default;

void ConfigureDialog::SetConfiguration() {}

void ConfigureDialog::ApplyConfiguration() {
    general_tab->ApplyConfiguration();
    ui_tab->ApplyConfiguration();
    if (auto* tab = system_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = profile_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = filesystem_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = input_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = hotkeys_tab.Built()) {
        tab->ApplyConfiguration(registry);
    }
    if (auto* tab = cpu_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = graphics_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = graphics_advanced_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = graphics_extensions_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = frame_gen_tab.Built()) {
        tab->ApplyConfiguration();
    }
    performance_state->Apply();
    if (auto* tab = performance_shaders_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = performance_ram_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = audio_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = debug_tab_tab.Built()) {
        tab->ApplyConfiguration();
    } else {
        ConfigureDebug::ApplyRuntimeState();
    }
    if (auto* tab = web_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = network_tab.Built()) {
        tab->ApplyConfiguration();
    }
    if (auto* tab = applets_tab.Built()) {
        tab->ApplyConfiguration();
    }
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
    }

    QDialog::changeEvent(event);
}

void ConfigureDialog::RetranslateUI() {
    ui->retranslateUi(this);
    PopulateSelectionList();
}

void ConfigureDialog::HandleApplyButtonClicked() {
    UISettings::values.configuration_applied = true;
    ApplyConfiguration();
}

void ConfigureDialog::PrepareCategories() {
    categories.resize(7);
    categories[0].label = [] { return QCoreApplication::translate("ConfigureDialog", "General"); };
    categories[0].pages.push_back(LazyPage{
        .label = [this] { return general_tab->accessibleName(); },
        .make = [this] { return general_tab.get(); },
    });
    if (QWidget* const updates_page = general_tab->UpdatesPage()) {
        categories[0].pages.push_back(LazyPage{
            .label = [updates_page] { return updates_page->accessibleName(); },
            .make = [updates_page] { return updates_page; },
        });
    }
    categories[0].pages.push_back(LazyPage{
        .label = Translated("ConfigureHotkeys", "Hotkeys"),
        .make = [this] { return hotkeys_tab.get(); },
    });
    categories[0].pages.push_back(LazyPage{
        .label = [this] { return ui_tab->accessibleName(); },
        .make = [this] { return ui_tab.get(); },
    });
    categories[0].pages.push_back(LazyPage{
        .label = Translated("ConfigureWeb", "Web"),
        .make = [this] { return web_tab.get(); },
    });
    categories[0].pages.push_back(LazyPage{
        .label = Translated("ConfigureDebugTab", "Debug"),
        .make = [this] { return debug_tab_tab.get(); },
    });

    categories[1].label = [] { return QCoreApplication::translate("ConfigureDialog", "System"); };
    categories[1].pages.push_back(LazyPage{
        .label = Translated("ConfigureSystem", "System"),
        .make = [this] { return system_tab.get(); },
    });
    categories[1].pages.push_back(LazyPage{
        .label = Translated("ConfigureProfileManager", "Profiles"),
        .make = [this] { return profile_tab.get(); },
    });
    profiles_category = 1;
    profiles_index = 1;
    categories[1].pages.push_back(LazyPage{
        .label = Translated("ConfigureNetwork", "Network"),
        .make = [this] { return network_tab.get(); },
    });
    categories[1].pages.push_back(LazyPage{
        .label = Translated("ConfigureFilesystem", "Filesystem"),
        .make = [this] { return filesystem_tab.get(); },
    });
    categories[1].pages.push_back(LazyPage{
        .label = Translated("ConfigureApplets", "Applets"),
        .make = [this] { return applets_tab.get(); },
    });

    categories[2].label = [] { return QCoreApplication::translate("ConfigureDialog", "CPU"); };
    categories[2].pages.push_back(LazyPage{
        .label = Translated("ConfigureCpu", "CPU"),
        .make = [this] { return cpu_tab.get(); },
    });

    categories[3].label = [] { return QCoreApplication::translate("ConfigureDialog", "Graphics"); };
    categories[3].pages.push_back(LazyPage{
        .label = Translated("ConfigureGraphics", "Graphics"),
        .make = [this] { return graphics_tab.get(); },
    });
    categories[3].pages.push_back(LazyPage{
        .label = Translated("ConfigureGraphicsAdvanced", "Advanced"),
        .make = [this] { return graphics_advanced_tab.get(); },
    });
    categories[3].pages.push_back(LazyPage{
        .label = Translated("ConfigureGraphicsExtensions", "Extras"),
        .make = [this] { return graphics_extensions_tab.get(); },
    });
    categories[3].pages.push_back(LazyPage{
        .label = Translated("ConfigureFrameGeneration", "Frame Generation"),
        .make = [this] { return frame_gen_tab.get(); },
    });

    categories[4].label = [] { return QCoreApplication::translate("ConfigureDialog", "Performance"); };
    categories[4].pages.push_back(LazyPage{
        .label = Translated("ConfigureGpu", "GPU"),
        .make = [this] { return performance_gpu_tab.get(); },
    });
    categories[4].pages.push_back(LazyPage{
        .label = Translated("ConfigureShaders", "Shaders"),
        .make = [this] { return performance_shaders_tab.get(); },
    });
    categories[4].pages.push_back(LazyPage{
        .label = Translated("ConfigureRam", "RAM"),
        .make = [this] { return performance_ram_tab.get(); },
    });

    categories[5].label = [] { return QCoreApplication::translate("ConfigureDialog", "Audio"); };
    categories[5].pages.push_back(LazyPage{
        .label = Translated("ConfigureAudio", "Audio"),
        .make = [this] { return audio_tab.get(); },
    });

    categories[6].label = [] { return QCoreApplication::translate("ConfigureDialog", "Controls"); };
    categories[6].controls = true;
}

void ConfigureDialog::PopulateSelectionList() {
    if (categories.empty()) {
        PrepareCategories();
    }

    for (int row = 0; row < static_cast<int>(categories.size()); ++row) {
        auto& category = categories[static_cast<size_t>(row)];
        const QString name = category.label();
        if (auto* item = ui->selectorList->item(row)) {
            item->setText(name);
            continue;
        }

        auto* item = new QListWidgetItem(name, ui->selectorList);
        item->setSizeHint(QSize{0, 32});
        auto* tabs = new QTabWidget(ui->categoryStack);
        ui->categoryStack->addWidget(tabs);
        category.tabs = tabs;
        connect(tabs, &QTabWidget::currentChanged, this,
                [this, row](int index) { EnsureTabBuilt(row, index); });
    }

    for (int row = 0; row < static_cast<int>(categories.size()); ++row) {
        auto& category = categories[static_cast<size_t>(row)];
        if (!category.prepared || category.tabs == nullptr) {
            continue;
        }
        for (int i = 0; i < static_cast<int>(category.pages.size()); ++i) {
            auto& page = category.pages[static_cast<size_t>(i)];
            category.tabs->setTabText(i, page.page != nullptr ? page.page->accessibleName()
                                                               : page.label());
        }
    }
}

void ConfigureDialog::EnsureCategoryBuilt(int category_index) {
    if (category_index < 0 || category_index >= static_cast<int>(categories.size())) {
        return;
    }
    auto& category = categories[static_cast<size_t>(category_index)];
    if (category.prepared) {
        return;
    }
    if (category.controls) {
        auto* const input = input_tab.get();
        for (QWidget* const page : input->GetSubTabs()) {
            category.pages.push_back(LazyPage{
                .label = [page] { return page->accessibleName(); },
                .make = [page] { return page; },
            });
        }
    }
    category.prepared = true;
    if (category.tabs == nullptr) {
        return;
    }
    const QSignalBlocker blocker{category.tabs};
    for (auto& page : category.pages) {
        auto* const scroll = new QScrollArea(category.tabs);
        scroll->setFrameShape(QFrame::NoFrame);
        scroll->setWidgetResizable(true);
        scroll->viewport()->setBackgroundRole(QPalette::Window);
        page.view = scroll;
        category.tabs->addTab(scroll, page.label());
    }
}

void ConfigureDialog::EnsureTabBuilt(int category_index, int index) {
    if (category_index < 0 || category_index >= static_cast<int>(categories.size())) {
        return;
    }
    auto& category = categories[static_cast<size_t>(category_index)];
    if (index < 0 || index >= static_cast<int>(category.pages.size())) {
        return;
    }
    auto& lazy = category.pages[static_cast<size_t>(index)];
    if (lazy.page != nullptr) {
        return;
    }
    QWidget* const page = lazy.make();
    page->hide();
    lazy.page = page;
    if (lazy.view == nullptr) {
        return;
    }
    if (auto* layout = page->layout();
        layout && layout->sizeConstraint() == QLayout::SetDefaultConstraint) {
        layout->setSizeConstraint(QLayout::SetMinimumSize);
    }
    lazy.view->setWidget(page);
    lazy.view->horizontalScrollBar()->setValue(0);
    lazy.view->verticalScrollBar()->setValue(0);
    page->show();
    if (category.tabs != nullptr && index < category.tabs->count()) {
        category.tabs->setTabText(index, page->accessibleName());
    }
}

void ConfigureDialog::SelectProfilesTab() {
    EnsureCategoryBuilt(profiles_category);
    if (auto* tabs = qobject_cast<QTabWidget*>(ui->categoryStack->widget(profiles_category))) {
        tabs->setCurrentIndex(profiles_index);
        EnsureTabBuilt(profiles_category, profiles_index);
    }
    ui->selectorList->setCurrentRow(profiles_category);
}

void ConfigureDialog::OnLanguageChanged(const QString& locale) {
    emit LanguageChanged(locale);
    UISettings::values.is_game_list_reload_pending = true;
    ApplyConfiguration();
    RetranslateUI();
    SetConfiguration();
}
