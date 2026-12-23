// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <filesystem>
#include <functional>
#include <memory>
#include <QApplication>
#include <QCheckBox>
#include <QColor>
#include <QComboBox>
#include <QDir>
#include <QFileDialog>
#include <QFile>
#include <QFile>
#include <QLabel>
#include <QLineEdit>
#include <QListWidget>
#include <QProgressBar>
#include <QPushButton>
#include <QPalette>
#include <QStackedWidget>
#include <QTest>
#include <QTemporaryDir>
#include <QTextStream>
#include <QTimer>

#include "common/settings.h"
#include "common/settings_enums.h"
#include "qt_common/config/qt_config.h"
#include "common/fs/path_util.h"
#include "qt_common/config/uisettings.h"
#include "quick_start_ui.h"
#include "yuzu/quick_start_dialog.h"

namespace {

QString EvidenceDir() {
    return qEnvironmentVariable("EGLANTINE_UI_EVIDENCE_DIR");
}

void AppendEvidence(const QString& text) {
    const QString directory = EvidenceDir();
    if (directory.isEmpty()) {
        return;
    }
    QDir{}.mkpath(directory);
    QFile file{directory + QStringLiteral("/quickstart.txt")};
    if (!file.open(QIODevice::WriteOnly | QIODevice::Append | QIODevice::Text)) {
        return;
    }
    QTextStream stream{&file};
    stream << text << Qt::endl;
}

void SaveScreenshot(QWidget* widget, const QString& name) {
    const QString directory = EvidenceDir();
    if (directory.isEmpty() || widget == nullptr) {
        return;
    }
    QCoreApplication::processEvents();
    QDir{}.mkpath(directory);
    widget->grab().save(directory + QStringLiteral("/") + name);
}

void ApplyTheme(const std::string& theme_id) {
    const auto& theme = UISettings::GetTheme(theme_id);
    const QPalette palette = UISettings::MakePalette(theme);
    qApp->setPalette(palette);
    QFile stylesheet(QStringLiteral(":/appearance/widgets.qss"));
    if (!stylesheet.open(QFile::ReadOnly)) {
        return;
    }
    QString rules = QString::fromUtf8(stylesheet.readAll());
    const bool dark_check_ink = qGray(palette.color(QPalette::HighlightedText).rgb()) < 128;
    rules.replace(QStringLiteral("@check-ink@"),
                  dark_check_ink ? QStringLiteral("dark") : QStringLiteral("light"));
    rules.replace(QStringLiteral("@menu-bar-background@"),
                  palette.color(QPalette::Window).name());
    rules.replace(QStringLiteral("@gpu-accurate-background@"), QStringLiteral("transparent"));
    rules.replace(QStringLiteral("@gpu-accurate-border@"), QStringLiteral("none"));
    rules.replace(QStringLiteral("@gpu-accurate-text@"), QStringLiteral("palette(button-text)"));
    rules.replace(QStringLiteral("@gpu-fast-background@"), QStringLiteral("transparent"));
    rules.replace(QStringLiteral("@gpu-fast-border@"), QStringLiteral("none"));
    rules.replace(QStringLiteral("@gpu-fast-text@"), QStringLiteral("palette(button-text)"));
    qApp->setStyleSheet(rules);
}

void ResetSettings() {
    UISettings::values.theme = std::string{UISettings::system_theme};
    UISettings::values.language = std::string{};
    UISettings::values.quickstart_completed.SetValue(true);
    Settings::values.graphics_path.SetValue(Settings::GraphicsPath::Emulated);
    Settings::values.use_docked_mode.SetValue(Settings::ConsoleMode::Docked);
    ApplyTheme("system");
}

struct FakeState {
    int import_calls{};
    int import_index{-1};
    MigrationWorker::MigrationStrategy import_strategy{MigrationWorker::MigrationStrategy::Copy};
    bool import_clear_shaders{};
    std::function<void(bool, const QString&)> pending_import;
    bool synchronous_import{};
    QList<QuickStartFolder> folders;
    QList<QuickStartGame> games;
    bool scanning{};
    QString toggled_deep_scan_path;
    bool toggled_deep_scan{};
    QList<QuickStartController> controllers{
        {QStringLiteral("keyboard_only"), QStringLiteral("Keyboard only")},
        {QStringLiteral("sdl:pro"), QStringLiteral("Pro Controller")}};
    QString active_controller{QStringLiteral("keyboard_only")};
    QString profile_name{QStringLiteral("Eglantine")};
    bool keys_installed{};
    bool firmware_installed{};
    int install_keys_calls{};
    int install_firmware_folder_calls{};
    int install_firmware_zip_calls{};
    QStringList previews;
    int apply_calls{};
    QuickStartResult applied;
};

QuickStartSetup MakeSetup(FakeState& state) {
    QuickStartSetup setup;
    setup.version = QStringLiteral("test-1.0");
    setup.emulators = [] {
        return QList<QuickStartEmulator>{
            {0, QStringLiteral("Eden"), QStringLiteral("/home/test/.local/share/eden")},
            {1, QStringLiteral("Lichii"), QStringLiteral("/home/test/.local/share/lichii")}};
    };
    setup.import_emulator = [&state](int index, MigrationWorker::MigrationStrategy strategy,
                                     bool clear_shaders, std::function<void(bool, const QString&)> done) {
        ++state.import_calls;
        state.import_index = index;
        state.import_strategy = strategy;
        state.import_clear_shaders = clear_shaders;
        if (state.synchronous_import) {
            state.profile_name = QStringLiteral("Imported");
            state.folders.push_back({QStringLiteral("/games/imported"),
                                     QStringLiteral("/games/imported"), false, false});
            state.games.push_back({QStringLiteral("Imported Game"),
                                   QStringLiteral("/games/imported/game.nsp"), QPixmap{}});
            state.games.push_back({QStringLiteral("Second Game"),
                                   QStringLiteral("/games/imported/second.nsp"), QPixmap{}});
            done(true, QStringLiteral("Imported successfully."));
            return;
        }
        state.pending_import = std::move(done);
    };
    setup.game_folders = [&state] { return state.folders; };
    setup.add_game_folder = [&state](const QString& folder) {
        for (const auto& entry : state.folders) {
            if (entry.path == folder) {
                return;
            }
        }
        state.folders.push_back({folder, folder, false, false});
    };
    setup.set_game_folder_deep_scan = [&state](const QString& path, bool deep_scan) {
        state.toggled_deep_scan_path = path;
        state.toggled_deep_scan = deep_scan;
        for (auto& entry : state.folders) {
            if (entry.path == path) {
                entry.deep_scan = deep_scan;
            }
        }
    };
    setup.games = [&state] { return state.games; };
    setup.games_scanning = [&state] { return state.scanning; };
    setup.controllers = [&state] { return state.controllers; };
    setup.active_controller = [&state] { return state.active_controller; };
    setup.profile_name = [&state] { return state.profile_name; };
    setup.keys_present = [&state] { return state.keys_installed; };
    setup.firmware_version = [&state] {
        return state.firmware_installed ? QStringLiteral("23.0.0") : QString{};
    };
    setup.install_keys = [&state](QWidget*) {
        ++state.install_keys_calls;
        state.keys_installed = true;
        state.games.push_back({QStringLiteral("Switch 1 Game"),
                               QStringLiteral("/games/imported/switch1.nsp"), QPixmap{}});
    };
    setup.install_firmware_folder = [&state](QWidget*) {
        ++state.install_firmware_folder_calls;
        state.firmware_installed = true;
    };
    setup.install_firmware_zip = [&state](QWidget*) {
        ++state.install_firmware_zip_calls;
        state.firmware_installed = true;
    };
    setup.preview_theme = [&state](const QString& id) {
        state.previews.push_back(id);
        ApplyTheme(id.toStdString());
    };
    setup.apply = [&state](const QuickStartResult& result) {
        ++state.apply_calls;
        state.applied = result;
    };
    return setup;
}

QPushButton* Button(QWidget* dialog, const char* name) {
    return dialog->findChild<QPushButton*>(QString::fromLatin1(name));
}

QComboBox* Combo(QWidget* dialog, const char* name) {
    return dialog->findChild<QComboBox*>(QString::fromLatin1(name));
}

QListWidget* List(QWidget* dialog, const char* name) {
    return dialog->findChild<QListWidget*>(QString::fromLatin1(name));
}

QLabel* Label(QWidget* dialog, const char* name) {
    return dialog->findChild<QLabel*>(QString::fromLatin1(name));
}

int PageIndex(QWidget* dialog) {
    return dialog->findChild<QStackedWidget*>(QStringLiteral("quickStartPages"))->currentIndex();
}

}

void QuickStartUiTest::wizardAppliesSettingsAndNavigates() {
    ResetSettings();
    FakeState state;
    state.synchronous_import = true;
    state.folders = {{QStringLiteral("SDMC"), QStringLiteral("System SD card (SDMC)"), false,
                      true}};
    state.games = {{QStringLiteral("Existing Game"), QStringLiteral("/games/existing.nsp"),
                    QPixmap{}}};

    QuickStartDialog dialog{nullptr, MakeSetup(state)};
    dialog.show();
    QVERIFY(QTest::qWaitForWindowExposed(&dialog, 1000));

    QCOMPARE(dialog.objectName(), QStringLiteral("quickStartDialog"));
    QCOMPARE(PageIndex(&dialog), 0);
    QVERIFY(Label(&dialog, "welcomeHeading")->text().contains(QStringLiteral("Welcome to Eglantine")));
    QVERIFY(Label(&dialog, "welcomeVersion")->text().contains(QStringLiteral("test-1.0")));
    auto* welcome_theme = Combo(&dialog, "quickWelcomeTheme");
    QVERIFY(welcome_theme != nullptr);
    QCOMPARE(welcome_theme->count(), 5);
    SaveScreenshot(&dialog, QStringLiteral("quickstart-welcome.png"));
    welcome_theme->setCurrentIndex(welcome_theme->findData(QStringLiteral("default_dark")));
    QCOMPARE(state.previews.constLast(), QStringLiteral("default_dark"));
    QCOMPARE(Combo(&dialog, "quickTheme")->currentData().toString(),
             QStringLiteral("default_dark"));
    welcome_theme->setCurrentIndex(welcome_theme->findData(QStringLiteral("system")));
    QCOMPARE(state.previews.constLast(), QStringLiteral("system"));

    auto* next = Button(&dialog, "quickStartNextButton");
    auto* back = Button(&dialog, "quickStartBackButton");
    auto* steps = List(&dialog, "quickStartSteps");
    QVERIFY(next != nullptr);
    QVERIFY(back != nullptr);
    QVERIFY(steps != nullptr);
    QCOMPARE(steps->count(), 7);
    QVERIFY(!back->isEnabled());

    QTest::mouseClick(next, Qt::LeftButton);
    QCOMPARE(PageIndex(&dialog), 1);
    SaveScreenshot(&dialog, QStringLiteral("quickstart-import.png"));

    auto* source = Combo(&dialog, "quickImportEmulator");
    auto* strategy = Combo(&dialog, "quickImportStrategy");
    auto* clear_shaders = dialog.findChild<QCheckBox*>(QStringLiteral("quickImportClearShaders"));
    auto* status = Label(&dialog, "quickImportStatus");
    auto* import_button = Button(&dialog, "quickImportButton");
    QCOMPARE(source->count(), 2);
    source->setCurrentIndex(1);
    strategy->setCurrentIndex(
        strategy->findData(static_cast<int>(MigrationWorker::MigrationStrategy::Link)));
    QVERIFY(!clear_shaders->isEnabled());
    strategy->setCurrentIndex(
        strategy->findData(static_cast<int>(MigrationWorker::MigrationStrategy::Move)));
    QVERIFY(clear_shaders->isEnabled());
    QVERIFY(clear_shaders->isChecked());
    QTest::mouseClick(import_button, Qt::LeftButton);
    QCOMPARE(state.import_calls, 1);
    QCOMPARE(state.import_index, 1);
    QCOMPARE(state.import_strategy, MigrationWorker::MigrationStrategy::Move);
    QCOMPARE(state.import_clear_shaders, true);
    QVERIFY(status->text().contains(QStringLiteral("Imported successfully")));
    QVERIFY(!import_button->isEnabled());
    QCOMPARE(dialog.findChild<QLineEdit*>(QStringLiteral("quickProfileName"))->text(),
             QStringLiteral("Imported"));
    QVERIFY(List(&dialog, "quickGameFolders")
                ->findItems(QStringLiteral("/games/imported"), Qt::MatchExactly)
                .size() == 1);
    SaveScreenshot(&dialog, QStringLiteral("quickstart-import-done.png"));

    QTest::mouseClick(next, Qt::LeftButton);
    QCOMPARE(PageIndex(&dialog), 2);
    auto* theme = Combo(&dialog, "quickTheme");
    theme->setCurrentIndex(theme->findData(QStringLiteral("default_dark")));
    QCOMPARE(state.previews.constLast(), QStringLiteral("default_dark"));
    auto* language = Combo(&dialog, "quickLanguage");
    language->setCurrentIndex(language->findData(QStringLiteral("en")));
    auto* graphics_path = Combo(&dialog, "quickGraphicsPath");
    graphics_path->setCurrentIndex(
        graphics_path->findData(static_cast<int>(Settings::GraphicsPath::Hle)));
    QVERIFY(Label(&dialog, "quickGraphicsHint")->text().contains(QStringLiteral("VTX-HLE")));
    auto* console_mode = Combo(&dialog, "quickConsoleMode");
    console_mode->setCurrentIndex(
        console_mode->findData(static_cast<int>(Settings::ConsoleMode::Handheld)));

    auto* profile = dialog.findChild<QLineEdit*>(QStringLiteral("quickProfileName"));
    auto* profile_error = Label(&dialog, "quickProfileError");
    profile->setText(QString{});
    QVERIFY(profile_error->isVisible());
    QVERIFY(profile_error->text().contains(QStringLiteral("Enter a profile name")));
    QVERIFY(!next->isEnabled());
    profile->setText(QStringLiteral("Tester"));
    QVERIFY(profile_error->text().isEmpty());
    QVERIFY(next->isEnabled());
    SaveScreenshot(&dialog, QStringLiteral("quickstart-settings.png"));

    QTest::mouseClick(next, Qt::LeftButton);
    QCOMPARE(PageIndex(&dialog), 3);
    auto* games = List(&dialog, "quickGames");
    QCOMPARE(games->count(), 3);
    QVERIFY(Label(&dialog, "quickGamesSummary")->text().contains(QStringLiteral("3")));
    SaveScreenshot(&dialog, QStringLiteral("quickstart-games.png"));

    QTest::mouseClick(next, Qt::LeftButton);
    QCOMPARE(PageIndex(&dialog), 4);
    auto* controller = Combo(&dialog, "quickController");
    QCOMPARE(controller->count(), 2);
    controller->setCurrentIndex(controller->findData(QStringLiteral("sdl:pro")));
    SaveScreenshot(&dialog, QStringLiteral("quickstart-controllers.png"));

    QTest::mouseClick(next, Qt::LeftButton);
    QCOMPARE(PageIndex(&dialog), 5);
    QCOMPARE(Label(&dialog, "quickKeysStatus")->text(), QStringLiteral("Not installed"));
    QCOMPARE(Label(&dialog, "quickFirmwareStatus")->text(), QStringLiteral("Not installed"));
    SaveScreenshot(&dialog, QStringLiteral("quickstart-content.png"));
    QTest::mouseClick(Button(&dialog, "quickInstallKeys"), Qt::LeftButton);
    QCOMPARE(state.install_keys_calls, 1);
    QCOMPARE(Label(&dialog, "quickKeysStatus")->text(), QStringLiteral("Installed"));
    QVERIFY(List(&dialog, "quickGames")->count() == 4);
    QTest::mouseClick(Button(&dialog, "quickInstallFirmwareFolder"), Qt::LeftButton);
    QCOMPARE(state.install_firmware_folder_calls, 1);
    QCOMPARE(Label(&dialog, "quickFirmwareStatus")->text(), QStringLiteral("23.0.0"));
    SaveScreenshot(&dialog, QStringLiteral("quickstart-content-installed.png"));

    QTest::mouseClick(next, Qt::LeftButton);
    QCOMPARE(PageIndex(&dialog), 6);
    QCOMPARE(next->text(), QStringLiteral("Finish"));
    auto* summary = Label(&dialog, "quickSummary");
    QVERIFY(summary->text().contains(QStringLiteral("Tester")));
    QVERIFY(summary->text().contains(QStringLiteral("Pro Controller")));
    QVERIFY(summary->text().contains(QStringLiteral("NVN (VTX-HLE)")));
    QVERIFY(summary->text().contains(QStringLiteral("Decryption keys: Installed")));
    QVERIFY(summary->text().contains(QStringLiteral("Firmware: 23.0.0")));
    SaveScreenshot(&dialog, QStringLiteral("quickstart-finish.png"));

    QTest::mouseClick(next, Qt::LeftButton);
    QCOMPARE(state.apply_calls, 1);
    QCOMPARE(dialog.result(), static_cast<int>(QDialog::Accepted));
    QCOMPARE(state.applied.theme, std::string("default_dark"));
    QCOMPARE(state.applied.language, std::string("en"));
    QCOMPARE(state.applied.graphics_path, Settings::GraphicsPath::Hle);
    QCOMPARE(state.applied.console_mode, Settings::ConsoleMode::Handheld);
    QCOMPARE(state.applied.profile_name, QStringLiteral("Tester"));
    QCOMPARE(state.applied.controller_id, QStringLiteral("sdl:pro"));
    AppendEvidence(QStringLiteral("wizard result: theme=%1 language=%2 graphics_path=%3 "
                                  "console_mode=%4 profile=%5 controller=%6")
                       .arg(QString::fromStdString(state.applied.theme),
                            QString::fromStdString(state.applied.language))
                       .arg(static_cast<int>(state.applied.graphics_path))
                       .arg(static_cast<int>(state.applied.console_mode))
                       .arg(state.applied.profile_name, state.applied.controller_id));
    ResetSettings();
}

void QuickStartUiTest::importShowsBusyAndErrorStates() {
    ResetSettings();
    FakeState state;
    state.pending_import = nullptr;
    QuickStartDialog dialog{nullptr, MakeSetup(state)};
    dialog.show();
    QVERIFY(QTest::qWaitForWindowExposed(&dialog, 1000));

    auto* next = Button(&dialog, "quickStartNextButton");
    auto* back = Button(&dialog, "quickStartBackButton");
    auto* skip = Button(&dialog, "quickStartSkipButton");
    auto* steps = List(&dialog, "quickStartSteps");
    auto* import_button = Button(&dialog, "quickImportButton");
    auto* progress =
        dialog.findChild<QProgressBar*>(QStringLiteral("quickImportProgress"));
    auto* status = Label(&dialog, "quickImportStatus");
    QTest::mouseClick(next, Qt::LeftButton);
    QCOMPARE(PageIndex(&dialog), 1);
    QTest::mouseClick(import_button, Qt::LeftButton);
    QCOMPARE(state.import_calls, 1);
    QVERIFY(state.pending_import != nullptr);
    QVERIFY(progress->isVisible());
    QVERIFY(!import_button->isEnabled());
    QVERIFY(!next->isEnabled());
    QVERIFY(!back->isEnabled());
    QVERIFY(!skip->isEnabled());
    QVERIFY(!steps->isEnabled());

    dialog.reject();
    QCOMPARE(dialog.result(), 0);

    state.pending_import(false, QStringLiteral("Import failed badly"));
    QVERIFY(!progress->isVisible());
    QVERIFY(status->text().contains(QStringLiteral("Import failed badly")));
    QVERIFY(import_button->isEnabled());
    QVERIFY(next->isEnabled());
    QVERIFY(back->isEnabled());
    QVERIFY(steps->isEnabled());
    ResetSettings();
}

void QuickStartUiTest::cancelRestoresThemePreview() {
    ResetSettings();
    FakeState state;
    QuickStartDialog dialog{nullptr, MakeSetup(state)};
    dialog.show();
    QVERIFY(QTest::qWaitForWindowExposed(&dialog, 1000));
    auto* next = Button(&dialog, "quickStartNextButton");
    auto* skip = Button(&dialog, "quickStartSkipButton");
    QTest::mouseClick(next, Qt::LeftButton);
    QTest::mouseClick(next, Qt::LeftButton);
    QCOMPARE(PageIndex(&dialog), 2);
    auto* theme = Combo(&dialog, "quickTheme");
    theme->setCurrentIndex(theme->findData(QStringLiteral("eglantine_dark")));
    QCOMPARE(state.previews.constLast(), QStringLiteral("eglantine_dark"));
    QTest::mouseClick(skip, Qt::LeftButton);
    QCOMPARE(dialog.result(), static_cast<int>(QDialog::Rejected));
    QCOMPARE(state.previews.constLast(), QStringLiteral("system"));
    QCOMPARE(state.apply_calls, 0);
    ResetSettings();
}

void QuickStartUiTest::gamesRefreshShowsScanningAndResults() {
    ResetSettings();
    FakeState state;
    state.scanning = true;
    state.folders = {{QStringLiteral("SDMC"), QStringLiteral("System SD card (SDMC)"), false,
                      true}};
    QuickStartDialog dialog{nullptr, MakeSetup(state)};
    dialog.show();
    QVERIFY(QTest::qWaitForWindowExposed(&dialog, 1000));
    auto* steps = List(&dialog, "quickStartSteps");
    steps->setCurrentRow(3);
    QCOMPARE(PageIndex(&dialog), 3);
    QVERIFY(dialog.findChild<QProgressBar*>(QStringLiteral("quickGamesProgress"))->isVisible());
    QVERIFY(Label(&dialog, "quickGamesSummary")
                ->text()
                .contains(QStringLiteral("Scanning")));
    QCOMPARE(List(&dialog, "quickGames")->count(), 0);

    state.scanning = false;
    state.games = {{QStringLiteral("First"), QStringLiteral("/games/first.nsp"), QPixmap{}},
                   {QStringLiteral("Second"), QStringLiteral("/games/second.nsp"), QPixmap{}}};
    dialog.RefreshGames();
    QVERIFY(!dialog.findChild<QProgressBar*>(QStringLiteral("quickGamesProgress"))
                 ->isVisible());
    QCOMPARE(List(&dialog, "quickGames")->count(), 2);
    QVERIFY(Label(&dialog, "quickGamesSummary")->text().contains(QStringLiteral("2")));

    QVERIFY(dialog.findChild<QCheckBox*>(QStringLiteral("quickDeepScan")) == nullptr);
    state.folders.push_back({QStringLiteral("/games/sub"),
                             QStringLiteral("/games/sub"), false, false});
    state.folders.push_back({QStringLiteral("/games/other"),
                             QStringLiteral("/games/other"), true, false});
    dialog.RefreshGames();
    auto* folder_list = List(&dialog, "quickGameFolders");
    QCOMPARE(folder_list->count(), 3);
    auto* built_in_item = folder_list->item(0);
    QVERIFY(!(built_in_item->flags() & Qt::ItemIsUserCheckable));
    auto* custom_item = folder_list->item(1);
    QVERIFY(custom_item->flags() & Qt::ItemIsUserCheckable);
    QCOMPARE(custom_item->checkState(), Qt::Unchecked);
    QCOMPARE(folder_list->item(2)->checkState(), Qt::Checked);
    custom_item->setCheckState(Qt::Checked);
    QCOMPARE(state.toggled_deep_scan_path, QStringLiteral("/games/sub"));
    QCOMPARE(state.toggled_deep_scan, true);
    QVERIFY(state.folders[1].deep_scan);
    QVERIFY(state.folders[2].deep_scan);

    bool file_dialog_found = false;
    QTimer::singleShot(0, [&file_dialog_found] {
        for (QWidget* widget : QApplication::topLevelWidgets()) {
            auto* file_dialog = qobject_cast<QFileDialog*>(widget);
            if (file_dialog != nullptr && file_dialog->isVisible()) {
                file_dialog_found = true;
                file_dialog->reject();
                return;
            }
        }
    });
    QTest::mouseClick(Button(&dialog, "quickAddGameFolder"), Qt::LeftButton);
    QVERIFY(file_dialog_found);
    QCOMPARE(state.folders.size(), 3);
    ResetSettings();
}

void QuickStartUiTest::configReloadReplacesListValues() {
    ResetSettings();
    auto config = std::make_unique<QtConfig>(std::string("quickstart-ui-test"));
    UISettings::values.quickstart_completed.SetValue(false);
    UISettings::values.game_dirs = {UISettings::GameDir{"/tmp/game-a", false, true},
                                    UISettings::GameDir{"/tmp/game-b", true, true}};
    UISettings::values.favorited_ids = {1, 2};
    UISettings::values.skipped_recommended_settings = {3, 4};
    UISettings::values.shortcuts.clear();
    Settings::values.external_content_dirs = {"/tmp/external"};
    config->SaveAllValues();

    QFile file{QString::fromStdString(config->GetConfigFilePath())};
    QVERIFY(file.open(QIODevice::ReadOnly | QIODevice::Text));
    const QByteArray contents = file.readAll();
    QVERIFY(contents.contains("quickstart_completed"));
    QVERIFY(contents.contains("false"));

    UISettings::values.game_dirs.append(UISettings::GameDir{"/tmp/game-c", false, true});
    UISettings::values.favorited_ids.append(5);
    UISettings::values.skipped_recommended_settings.insert(6);
    Settings::values.external_content_dirs.push_back("/tmp/other-external");
    UISettings::values.shortcuts.clear();
    config->ReloadAllValues();

    QCOMPARE(UISettings::values.game_dirs.size(), 2);
    QCOMPARE(UISettings::values.favorited_ids.size(), 2);
    QCOMPARE(UISettings::values.skipped_recommended_settings.size(), 2);
    QCOMPARE(Settings::values.external_content_dirs.size(), 1);
    QCOMPARE(UISettings::values.shortcuts.size(), UISettings::default_hotkeys.size());
    QCOMPARE(UISettings::values.quickstart_completed.GetValue(), false);
    config.reset();

    UISettings::values.game_dirs.clear();
    UISettings::values.favorited_ids.clear();
    UISettings::values.skipped_recommended_settings.clear();
    Settings::values.external_content_dirs.clear();
    ResetSettings();
}

void QuickStartUiTest::themePreviewsApplyAcrossThemes() {
    ResetSettings();
    FakeState state;
    QuickStartDialog dialog{nullptr, MakeSetup(state)};
    dialog.show();
    QVERIFY(QTest::qWaitForWindowExposed(&dialog, 1000));
    auto* next = Button(&dialog, "quickStartNextButton");
    QTest::mouseClick(next, Qt::LeftButton);
    QTest::mouseClick(next, Qt::LeftButton);
    QCOMPARE(PageIndex(&dialog), 2);
    auto* theme = Combo(&dialog, "quickTheme");
    for (const std::string id :
         {"system", "default_light", "default_dark", "eglantine_light", "eglantine_dark"}) {
        const QString qid = QString::fromStdString(id);
        theme->setCurrentIndex(theme->findData(qid));
        const QPalette expected = UISettings::MakePalette(UISettings::GetTheme(id));
        QCOMPARE(qApp->palette().color(QPalette::Window), expected.color(QPalette::Window));
        QCOMPARE(qApp->palette().color(QPalette::Highlight),
                 expected.color(QPalette::Highlight));
        SaveScreenshot(&dialog, QStringLiteral("quickstart-theme-%1.png").arg(qid));
        AppendEvidence(QStringLiteral("theme=%1 window=%2 highlight=%3")
                           .arg(qid, qApp->palette().color(QPalette::Window).name(),
                                qApp->palette().color(QPalette::Highlight).name()));
    }
    dialog.reject();
    QCOMPARE(dialog.result(), static_cast<int>(QDialog::Rejected));
    QCOMPARE(qApp->palette().color(QPalette::Window),
             UISettings::MakePalette(UISettings::GetTheme("system")).color(QPalette::Window));
    ResetSettings();
}

int main(int argc, char** argv) {
    QTemporaryDir scratch;
    if (!scratch.isValid()) {
        return 1;
    }
    qputenv("XDG_CONFIG_HOME", (scratch.path() + QStringLiteral("/config")).toUtf8());
    qputenv("XDG_DATA_HOME", (scratch.path() + QStringLiteral("/data")).toUtf8());
    qputenv("XDG_CACHE_HOME", (scratch.path() + QStringLiteral("/cache")).toUtf8());
    qputenv("HOME", scratch.path().toUtf8());
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM")) {
        qputenv("QT_QPA_PLATFORM", "offscreen");
    }
    std::error_code error;
    std::filesystem::current_path(scratch.path().toStdString(), error);
    Common::FS::CreateEdenPaths();

    QApplication app{argc, argv};
    QApplication::setStyle(QStringLiteral("Fusion"));
    ApplyTheme("system");
    QuickStartUiTest test;
    return QTest::qExec(&test, argc, argv);
}
