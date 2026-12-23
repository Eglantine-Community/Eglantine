// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <functional>
#include <string>
#include <QPixmap>
#include <QDialog>
#include <QString>
#include <QStringList>
#include "common/settings.h"
#include "common/settings_enums.h"
#include "yuzu/migration_worker.h"

class QCheckBox;
class QCloseEvent;
class QComboBox;
class QLabel;
class QLineEdit;
class QListWidget;
class QProgressBar;
class QPushButton;
class QStackedWidget;
class QWidget;

struct QuickStartEmulator {
    int index{};
    QString name;
    QString path;
};

struct QuickStartGame {
    QString title;
    QString path;
    QPixmap icon;
};

struct QuickStartFolder {
    QString path;
    QString label;
    bool deep_scan{};
    bool built_in{};
};

struct QuickStartController {
    QString id;
    QString name;
};

struct QuickStartResult {
    std::string theme;
    std::string language;
    Settings::GraphicsPath graphics_path{Settings::GraphicsPath::Emulated};
    Settings::ConsoleMode console_mode{Settings::ConsoleMode::Docked};
    QString profile_name;
    QString controller_id;
};

struct QuickStartSetup {
    QString version;
    std::function<QList<QuickStartEmulator>()> emulators;
    std::function<void(int, MigrationWorker::MigrationStrategy, bool,
                       std::function<void(bool, const QString&)>)>
        import_emulator;
    std::function<QList<QuickStartFolder>()> game_folders;
    std::function<void(const QString&)> add_game_folder;
    std::function<void(const QString&, bool)> set_game_folder_deep_scan;
    std::function<QList<QuickStartGame>()> games;
    std::function<bool()> games_scanning;
    std::function<QList<QuickStartController>()> controllers;
    std::function<QString()> active_controller;
    std::function<QString()> profile_name;
    std::function<bool()> keys_present;
    std::function<QString()> firmware_version;
    std::function<void(QWidget*)> install_keys;
    std::function<void(QWidget*)> install_firmware_folder;
    std::function<void(QWidget*)> install_firmware_zip;
    std::function<void(const QString&)> preview_theme;
    std::function<void(const QuickStartResult&)> apply;
};

class QuickStartDialog final : public QDialog {
    Q_OBJECT
public:
    explicit QuickStartDialog(QWidget* parent, QuickStartSetup setup);
    ~QuickStartDialog() override;

    void RefreshGames();
    void RefreshFromSettings();
    QuickStartResult chosenResult() const;

public slots:
    void reject() override;

protected:
    void closeEvent(QCloseEvent* event) override;

private:
    QWidget* BuildWelcomePage();
    QWidget* BuildImportPage();
    QWidget* BuildSettingsPage();
    QWidget* BuildGamesPage();
    QWidget* BuildControllersPage();
    QWidget* BuildContentPage();
    QWidget* BuildFinishPage();

    void SetPage(int index);
    void UpdateFooter();
    void UpdateImportControls();
    void UpdateImportHint();
    void UpdateThemePreview();
    void UpdateGraphicsHint();
    void ValidateProfile();
    void RefreshEmulators();
    void RefreshControllers();
    void RefreshContentStatus();
    void RefreshSummary();
    void SetImportBusy(bool busy);
    void StartImport();
    void Finish();
    void AddGameFolder();

    QuickStartSetup setup;
    QList<QuickStartEmulator> emulators;
    QList<QuickStartController> controller_options;
    QString preview_base_theme;
    QString initial_controller_id;
    bool updating{};
    bool importing{};
    bool import_done{};
    bool profile_valid{true};

    QListWidget* steps{};
    QStackedWidget* stack{};
    QPushButton* skip_button{};
    QPushButton* back_button{};
    QPushButton* next_button{};

    QComboBox* import_source{};
    QComboBox* import_strategy{};
    QCheckBox* import_clear_shaders{};
    QLabel* import_hint{};
    QLabel* import_empty{};
    QLabel* import_status{};
    QProgressBar* import_progress{};
    QPushButton* import_button{};
    QWidget* import_form{};

    QComboBox* welcome_theme_combo{};
    QComboBox* theme_combo{};
    QComboBox* language_combo{};
    QComboBox* graphics_path_combo{};
    QComboBox* console_mode_combo{};
    QLineEdit* profile_name_edit{};
    QLabel* profile_error{};
    QLabel* graphics_hint{};

    QListWidget* game_folders{};
    QListWidget* games{};
    QLabel* keys_hint{};
    QLabel* games_summary{};
    QProgressBar* games_progress{};
    QPushButton* add_folder_button{};

    QComboBox* controller_combo{};
    QPushButton* refresh_controllers_button{};
    QLabel* controller_hint{};

    QLabel* keys_status{};
    QLabel* firmware_status{};
    QPushButton* install_keys_button{};
    QPushButton* install_firmware_folder_button{};
    QPushButton* install_firmware_zip_button{};

    QLabel* summary{};
};
