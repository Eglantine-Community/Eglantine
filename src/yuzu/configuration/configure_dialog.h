// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: 2016 Citra Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <functional>
#include <memory>
#include <vector>
#include <QDialog>
#include <QString>
#include "configuration/shared_widget.h"
#include "qt_common/config/shared_translation.h"
#include "qt_common/util/vk.h"
#include "yuzu/configuration/configuration_shared.h"
#include "yuzu/configuration/lazy_tab.h"

namespace Core {
class System;
}

class ConfigureApplets;
class ConfigureAudio;
class ConfigureCpu;
class ConfigureDebugTab;
class ConfigureFilesystem;
class ConfigureFrameGeneration;
class ConfigureGeneral;
class ConfigureGraphics;
class ConfigureGraphicsAdvanced;
class ConfigureGraphicsExtensions;
class ConfigureHotkeys;
class ConfigureInput;
class ConfigureProfileManager;
class ConfigureSystem;
class ConfigureNetwork;
class ConfigureGpu;
class ConfigurePerformance;
class ConfigureShaders;
class ConfigureRam;
class ConfigureUi;
class ConfigureWeb;

class HotkeyRegistry;
class QScrollArea;
class QTabWidget;

namespace Performance {
class State;
}

namespace InputCommon {
class InputSubsystem;
}

namespace Ui {
class ConfigureDialog;
}

class ConfigureDialog : public QDialog {
    Q_OBJECT

public:
    explicit ConfigureDialog(QWidget* parent, HotkeyRegistry& registry_,
                             InputCommon::InputSubsystem* input_subsystem,
                             std::vector<VkDeviceInfo::Record>& vk_device_records_,
                             Core::System& system_, bool enable_web_config_ = true);
    ~ConfigureDialog() override;

    void ApplyConfiguration();

    void SelectProfilesTab();

private slots:
    void OnLanguageChanged(const QString& locale);

signals:
    void LanguageChanged(const QString& locale);
    void ExternalContentDirsChanged();
    void OpenVersionManagerRequested();
    void LaunchExperimentalBuildRequested(const QString& install_dir);
    void RestartEmulatorRequested();
    void RestartGameRequested();

private:
    void changeEvent(QEvent* event) override;
    void RetranslateUI();

    void HandleApplyButtonClicked();

    void SetConfiguration();
    void PopulateSelectionList();
    void PrepareCategories();
    void EnsureCategoryBuilt(int category);
    void EnsureTabBuilt(int category, int index);
    [[nodiscard]] Settings::SettingsSnapshot CaptureState() const;
    void RequestRestart(const Settings::RestartChanges& changes);

    struct LazyPage {
        std::function<QString()> label;
        std::function<QWidget*()> make;
        QScrollArea* view{};
        QWidget* page{};
    };

    struct LazyCategory {
        std::function<QString()> label;
        std::vector<LazyPage> pages;
        QTabWidget* tabs{};
        bool prepared{};
        bool controls{};
    };

    std::unique_ptr<Ui::ConfigureDialog> ui;
    HotkeyRegistry& registry;
    int profiles_category{};
    int profiles_index{};

    Core::System& system;
    InputCommon::InputSubsystem* const input_subsystem;
    std::vector<VkDeviceInfo::Record>& vk_device_records;
    bool enable_web_config;
    Settings::SettingsSnapshot applied_settings;
    std::unique_ptr<ConfigurationShared::Builder> builder;
    std::vector<ConfigurationShared::Tab*> tab_group;
    std::vector<LazyCategory> categories;
    bool expose_compute_option = false;
    std::unique_ptr<Performance::State> performance_state;

    std::unique_ptr<ConfigureGeneral> general_tab;
    std::unique_ptr<ConfigureUi> ui_tab;
    LazyTab<ConfigureApplets> applets_tab;
    LazyTab<ConfigureAudio> audio_tab;
    LazyTab<ConfigureCpu> cpu_tab;
    LazyTab<ConfigureDebugTab> debug_tab_tab;
    LazyTab<ConfigureFilesystem> filesystem_tab;
    LazyTab<ConfigureGraphicsAdvanced> graphics_advanced_tab;
    LazyTab<ConfigureGraphicsExtensions> graphics_extensions_tab;
    LazyTab<ConfigureFrameGeneration> frame_gen_tab;
    LazyTab<ConfigureGraphics> graphics_tab;
    LazyTab<ConfigureHotkeys> hotkeys_tab;
    LazyTab<ConfigureInput> input_tab;
    LazyTab<ConfigureNetwork> network_tab;
    LazyTab<ConfigureGpu> performance_gpu_tab;
    LazyTab<ConfigureShaders> performance_shaders_tab;
    LazyTab<ConfigureRam> performance_ram_tab;
    LazyTab<ConfigureProfileManager> profile_tab;
    LazyTab<ConfigureSystem> system_tab;
    LazyTab<ConfigureWeb> web_tab;
};
