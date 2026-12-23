// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "quick_start_dialog.h"

#include <algorithm>
#include <array>
#include <utility>
#include <QAbstractButton>
#include <QCheckBox>
#include <QCloseEvent>
#include <QComboBox>
#include <QCoreApplication>
#include <QDir>
#include <QDirIterator>
#include <QFileDialog>
#include <QFileInfo>
#include <QFontMetrics>
#include <QFormLayout>
#include <QFrame>
#include <QGroupBox>
#include <QGuiApplication>
#include <QHBoxLayout>
#include <QIcon>
#include <QLabel>
#include <QLineEdit>
#include <QListWidget>
#include <QLocale>
#include <QPointer>
#include <QProgressBar>
#include <QPushButton>
#include <QScreen>
#include <QSet>
#include <QSignalBlocker>
#include <QSizePolicy>
#include <QStackedWidget>
#include <QStyle>
#include <QToolButton>
#include <QVBoxLayout>

#include "common/fs/path_util.h"
#include "qt_common/config/uisettings.h"
#include "qt_common/icons.h"

namespace {

QLabel* MakeHeading(const QString& text, QWidget* parent) {
    auto* label = new QLabel(text, parent);
    label->setTextFormat(Qt::PlainText);
    label->setWordWrap(true);
    QFont font = label->font();
    font.setBold(true);
    if (font.pointSizeF() > 0) {
        font.setPointSizeF(font.pointSizeF() * 1.4);
    } else if (font.pixelSize() > 0) {
        font.setPixelSize(std::max(1, static_cast<int>(font.pixelSize() * 1.4)));
    }
    label->setFont(font);
    return label;
}

QLabel* MakeBody(const QString& text, QWidget* parent, bool wrap = true) {
    auto* label = new QLabel(text, parent);
    label->setTextFormat(Qt::PlainText);
    label->setWordWrap(wrap);
    return label;
}

QLabel* MakeSubtitle(const QString& text, QWidget* parent) {
    auto* label = MakeBody(text, parent);
    label->setObjectName(QStringLiteral("quickStartSubtitle"));
    return label;
}

QLabel* MakeSection(const QString& text, QWidget* parent) {
    auto* label = MakeBody(text, parent, false);
    QFont font = label->font();
    font.setBold(true);
    label->setFont(font);
    return label;
}

QToolButton* MakeIconGlyph(const char* name, int size, QWidget* parent) {
    auto* button = new QToolButton(parent);
    button->setIcon(QtCommon::Icons::Get(QString::fromLatin1(name)));
    button->setIconSize(QSize(size, size));
    button->setToolButtonStyle(Qt::ToolButtonIconOnly);
    button->setAutoRaise(true);
    button->setFocusPolicy(Qt::NoFocus);
    button->setAttribute(Qt::WA_TransparentForMouseEvents);
    return button;
}

QFrame* MakeCard(QWidget* parent, const char* name) {
    auto* frame = new QFrame(parent);
    frame->setObjectName(QString::fromLatin1(name));
    frame->setFrameShape(QFrame::NoFrame);
    return frame;
}

void FillThemeCombo(QComboBox* combo) {
    for (const auto& theme : UISettings::themes) {
        combo->addItem(QCoreApplication::translate("ConfigureUi", theme.name),
                       QString::fromUtf8(theme.id));
    }
    const int index = combo->findData(QString::fromStdString(UISettings::values.theme));
    combo->setCurrentIndex(index >= 0 ? index : 0);
}

QStringList LanguageSearchDirectories() {
    const QString user_lang_dir =
        QString::fromStdString(Common::FS::GetEdenPathString(Common::FS::EdenPath::ConfigDir)) +
        QStringLiteral("/languages");
    const QString exe_lang_dir =
        QCoreApplication::applicationDirPath() + QStringLiteral("/languages");
    return {user_lang_dir, exe_lang_dir, QStringLiteral(":/languages")};
}

const char* StrategyHint(MigrationWorker::MigrationStrategy strategy) {
    switch (strategy) {
    case MigrationWorker::MigrationStrategy::Move:
        return QT_TRANSLATE_NOOP("QuickStartDialog",
                                 "Moves the data and keeps a backup of both profiles beside the "
                                 "new one.");
    case MigrationWorker::MigrationStrategy::Link:
        return QT_TRANSLATE_NOOP("QuickStartDialog",
                                 "Shares the other emulator's folder with Eglantine. Changes in "
                                 "one app appear in the other. Shader cache is not cleared.");
    case MigrationWorker::MigrationStrategy::Copy:
    default:
        return QT_TRANSLATE_NOOP("QuickStartDialog",
                                 "Copies the other emulator's data. Its folder stays untouched and "
                                 "this uses the most space.");
    }
}

}

QuickStartDialog::QuickStartDialog(QWidget* parent, QuickStartSetup setup_)
    : QDialog(parent), setup(std::move(setup_)) {
    setObjectName(QStringLiteral("quickStartDialog"));
    setWindowTitle(tr("Quick Start"));
    setModal(true);
    if (parent != nullptr) {
        setWindowIcon(parent->windowIcon());
    }
    setMinimumSize(720, 520);

    auto* outer = new QVBoxLayout(this);
    outer->setContentsMargins(16, 16, 16, 16);
    outer->setSpacing(14);

    auto* body = new QHBoxLayout;
    body->setSpacing(16);

    steps = new QListWidget(this);
    steps->setObjectName(QStringLiteral("quickStartSteps"));
    steps->setHorizontalScrollBarPolicy(Qt::ScrollBarAlwaysOff);
    steps->setSelectionMode(QAbstractItemView::SingleSelection);
    steps->setUniformItemSizes(true);
    const int icon_size = fontMetrics().height();
    steps->setIconSize(QSize(icon_size, icon_size));
    steps->setSpacing(2);
    steps->setMinimumWidth(190);
    steps->setMaximumWidth(240);

    struct StepLabel {
        const char* text;
        const char* icon;
    };
    constexpr std::array<StepLabel, 7> step_labels{{
        {QT_TR_NOOP("Welcome"), "sparkles"},
        {QT_TR_NOOP("Import data"), "upload"},
        {QT_TR_NOOP("Quick settings"), "settings"},
        {QT_TR_NOOP("Games"), "layout-grid"},
        {QT_TR_NOOP("Controllers"), "gamepad-2"},
        {QT_TR_NOOP("Firmware & keys"), "key-round"},
        {QT_TR_NOOP("All set"), "checked"},
    }};
    for (const auto& step : step_labels) {
        auto* item = new QListWidgetItem(QtCommon::Icons::Get(QString::fromLatin1(step.icon)),
                                         tr(step.text), steps);
        item->setSizeHint(QSize{0, fontMetrics().height() + 16});
    }
    body->addWidget(steps);

    stack = new QStackedWidget(this);
    stack->setObjectName(QStringLiteral("quickStartPages"));
    stack->addWidget(BuildWelcomePage());
    stack->addWidget(BuildImportPage());
    stack->addWidget(BuildSettingsPage());
    stack->addWidget(BuildGamesPage());
    stack->addWidget(BuildControllersPage());
    stack->addWidget(BuildContentPage());
    stack->addWidget(BuildFinishPage());
    body->addWidget(stack, 1);
    outer->addLayout(body, 1);

    auto* footer_frame = MakeCard(this, "quickStartFooter");
    auto* footer = new QHBoxLayout(footer_frame);
    footer->setContentsMargins(10, 8, 8, 8);
    footer->setSpacing(8);
    skip_button = new QPushButton(tr("Skip setup"), footer_frame);
    skip_button->setObjectName(QStringLiteral("quickStartSkipButton"));
    skip_button->setAutoDefault(false);
    back_button = new QPushButton(tr("Back"), footer_frame);
    back_button->setObjectName(QStringLiteral("quickStartBackButton"));
    back_button->setAutoDefault(false);
    next_button = new QPushButton(tr("Next"), footer_frame);
    next_button->setObjectName(QStringLiteral("quickStartNextButton"));
    next_button->setDefault(true);
    footer->addWidget(skip_button);
    footer->addStretch(1);
    footer->addWidget(back_button);
    footer->addWidget(next_button);
    outer->addWidget(footer_frame);

    connect(steps, &QListWidget::currentRowChanged, this, [this](int row) {
        if (!updating) {
            SetPage(row);
        }
    });
    connect(skip_button, &QPushButton::clicked, this, &QuickStartDialog::reject);
    connect(back_button, &QPushButton::clicked, this, [this] {
        SetPage(stack->currentIndex() - 1);
    });
    connect(next_button, &QPushButton::clicked, this, [this] {
        if (stack->currentIndex() == stack->count() - 1) {
            Finish();
        } else {
            SetPage(stack->currentIndex() + 1);
        }
    });

    connect(welcome_theme_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            &QuickStartDialog::UpdateThemePreview);

    RefreshEmulators();
    UpdateImportHint();
    UpdateGraphicsHint();
    RefreshFromSettings();

    const QScreen* screen = this->screen() ? this->screen() : QGuiApplication::primaryScreen();
    const QSize wanted{880, 640};
    if (screen != nullptr) {
        const QSize available = screen->availableGeometry().size() - QSize{48, 64};
        resize(wanted.expandedTo(minimumSize()).boundedTo(available));
    } else {
        resize(wanted);
    }
}

QuickStartDialog::~QuickStartDialog() = default;

QWidget* QuickStartDialog::BuildWelcomePage() {
    auto* page = new QWidget(this);
    page->setObjectName(QStringLiteral("quickStartWelcomePage"));
    auto* layout = new QVBoxLayout(page);
    layout->setContentsMargins(0, 0, 0, 0);
    layout->setSpacing(14);

    auto* hero = MakeCard(page, "quickStartHero");
    auto* hero_layout = new QHBoxLayout(hero);
    hero_layout->setContentsMargins(20, 18, 20, 18);
    hero_layout->setSpacing(16);
    auto* hero_icon = MakeIconGlyph("sparkles", 42, hero);
    hero_icon->setObjectName(QStringLiteral("quickStartHeroIcon"));
    hero_layout->addWidget(hero_icon, 0, Qt::AlignVCenter);
    auto* hero_text = new QVBoxLayout;
    hero_text->setSpacing(8);
    auto* heading = MakeHeading(tr("Welcome to Eglantine"), hero);
    heading->setObjectName(QStringLiteral("welcomeHeading"));
    hero_text->addWidget(heading);
    auto* version = MakeBody(tr("Version %1").arg(setup.version), hero, false);
    version->setObjectName(QStringLiteral("welcomeVersion"));
    version->setSizePolicy(QSizePolicy::Fixed, QSizePolicy::Fixed);
    version->setTextInteractionFlags(Qt::TextSelectableByMouse);
    hero_text->addWidget(version, 0, Qt::AlignLeft);
    auto* theme_row = new QHBoxLayout;
    theme_row->setSpacing(10);
    auto* theme_label = MakeBody(tr("Theme"), hero, false);
    welcome_theme_combo = new QComboBox(hero);
    welcome_theme_combo->setObjectName(QStringLiteral("quickWelcomeTheme"));
    welcome_theme_combo->setAccessibleName(tr("Theme"));
    welcome_theme_combo->setSizeAdjustPolicy(QComboBox::AdjustToContents);
    FillThemeCombo(welcome_theme_combo);
    theme_row->addWidget(theme_label);
    theme_row->addWidget(welcome_theme_combo);
    theme_row->addStretch(1);
    hero_text->addLayout(theme_row);
    hero_layout->addLayout(hero_text, 1);
    layout->addWidget(hero);

    auto* about = MakeBody(
        tr("Eglantine is an open-source emulator for Nintendo Switch and Nintendo Switch 2 games "
           "on Windows, Linux and macOS."),
        page);
    about->setObjectName(QStringLiteral("welcomeAbout"));
    layout->addWidget(about);

    auto* features = MakeCard(page, "quickStartCard");
    auto* feature_layout = new QVBoxLayout(features);
    feature_layout->setContentsMargins(16, 14, 16, 14);
    feature_layout->setSpacing(12);
    constexpr std::array<std::pair<const char*, const char*>, 4> feature_rows{{
        {"upload",
         QT_TRANSLATE_NOOP("QuickStartDialog", "Import saves and settings from another emulator")},
        {"settings",
         QT_TRANSLATE_NOOP("QuickStartDialog", "Choose a theme, language and graphics path")},
        {"layout-grid", QT_TRANSLATE_NOOP("QuickStartDialog", "Add your game folders")},
        {"gamepad-2", QT_TRANSLATE_NOOP("QuickStartDialog", "Set up Player 1's controller")},
    }};
    for (const auto& [icon, text] : feature_rows) {
        auto* row = new QHBoxLayout;
        row->setSpacing(12);
        row->addWidget(MakeIconGlyph(icon, 18, features), 0, Qt::AlignVCenter);
        row->addWidget(MakeBody(tr(text), features), 1);
        feature_layout->addLayout(row);
    }
    layout->addWidget(features);

    auto* note = MakeBody(
        tr("Everything can be changed later in Emulation > Configure. You can reopen this guide "
           "from Help > Quick Start."),
        page);
    note->setObjectName(QStringLiteral("quickStartHint"));
    layout->addWidget(note);
    layout->addStretch(1);
    return page;
}

QWidget* QuickStartDialog::BuildImportPage() {
    auto* page = new QWidget(this);
    page->setObjectName(QStringLiteral("quickStartImportPage"));
    auto* layout = new QVBoxLayout(page);
    layout->setContentsMargins(0, 0, 0, 0);
    layout->setSpacing(12);

    layout->addWidget(MakeHeading(tr("Import from another emulator"), page));
    layout->addWidget(MakeSubtitle(
        tr("Bring over saves, installed content, game folders and settings from an emulator you "
           "already use. Eglantine backs up any existing data before replacing it."),
        page));

    import_empty = MakeBody(
        tr("No other emulator data was found on this computer. You can continue and import later "
           "from Help > Quick Start."),
        page);
    import_empty->setObjectName(QStringLiteral("quickImportEmpty"));
    layout->addWidget(import_empty);

    import_form = new QGroupBox(tr("Source"), page);
    import_form->setObjectName(QStringLiteral("quickImportForm"));
    auto* form_layout = new QVBoxLayout(import_form);
    form_layout->setSpacing(10);

    auto* form = new QFormLayout;
    form->setFieldGrowthPolicy(QFormLayout::AllNonFixedFieldsGrow);
    import_source = new QComboBox(import_form);
    import_source->setObjectName(QStringLiteral("quickImportEmulator"));
    import_source->setAccessibleName(tr("Emulator"));
    form->addRow(tr("Emulator"), import_source);

    import_strategy = new QComboBox(import_form);
    import_strategy->setObjectName(QStringLiteral("quickImportStrategy"));
    import_strategy->setAccessibleName(tr("Import method"));
    import_strategy->addItem(tr("Copy"),
                             static_cast<int>(MigrationWorker::MigrationStrategy::Copy));
    import_strategy->addItem(tr("Move"),
                             static_cast<int>(MigrationWorker::MigrationStrategy::Move));
    import_strategy->addItem(tr("Share folder"),
                             static_cast<int>(MigrationWorker::MigrationStrategy::Link));
    form->addRow(tr("Method"), import_strategy);
    form_layout->addLayout(form);

    import_hint = MakeBody(QString{}, import_form);
    import_hint->setObjectName(QStringLiteral("quickImportHint"));
    form_layout->addWidget(import_hint);

    import_clear_shaders = new QCheckBox(tr("Clear shader cache"), import_form);
    import_clear_shaders->setObjectName(QStringLiteral("quickImportClearShaders"));
    import_clear_shaders->setChecked(true);
    import_clear_shaders->setToolTip(
        tr("Recommended when importing from another emulator or an older build."));
    form_layout->addWidget(import_clear_shaders);

    auto* action_row = new QHBoxLayout;
    import_button = new QPushButton(tr("Import data"), import_form);
    import_button->setObjectName(QStringLiteral("quickImportButton"));
    import_button->setAutoDefault(false);
    import_progress = new QProgressBar(import_form);
    import_progress->setObjectName(QStringLiteral("quickImportProgress"));
    import_progress->setRange(0, 0);
    import_progress->setTextVisible(false);
    import_progress->setVisible(false);
    action_row->addWidget(import_button);
    action_row->addWidget(import_progress, 1);
    form_layout->addLayout(action_row);

    import_status = MakeBody(QString{}, import_form);
    import_status->setObjectName(QStringLiteral("quickImportStatus"));
    import_status->setTextInteractionFlags(Qt::TextSelectableByMouse);
    form_layout->addWidget(import_status);
    layout->addWidget(import_form);
    layout->addStretch(1);

    connect(import_strategy, qOverload<int>(&QComboBox::currentIndexChanged), this, [this] {
        UpdateImportHint();
        UpdateImportControls();
    });
    connect(import_button, &QPushButton::clicked, this, &QuickStartDialog::StartImport);
    return page;
}

QWidget* QuickStartDialog::BuildSettingsPage() {
    auto* page = new QWidget(this);
    page->setObjectName(QStringLiteral("quickStartSettingsPage"));
    auto* layout = new QVBoxLayout(page);
    layout->setContentsMargins(0, 0, 0, 0);
    layout->setSpacing(12);

    layout->addWidget(MakeHeading(tr("Quick settings"), page));
    layout->addWidget(MakeSubtitle(
        tr("Choose the basics. These are saved when you finish and can be changed later in "
           "Emulation > Configure."),
        page));

    auto* appearance = new QGroupBox(tr("Appearance"), page);
    auto* appearance_form = new QFormLayout(appearance);
    appearance_form->setFieldGrowthPolicy(QFormLayout::AllNonFixedFieldsGrow);
    theme_combo = new QComboBox(appearance);
    theme_combo->setObjectName(QStringLiteral("quickTheme"));
    theme_combo->setAccessibleName(tr("Theme"));
    FillThemeCombo(theme_combo);
    appearance_form->addRow(tr("Theme"), theme_combo);

    language_combo = new QComboBox(appearance);
    language_combo->setObjectName(QStringLiteral("quickLanguage"));
    language_combo->setAccessibleName(tr("Language"));
    language_combo->addItem(tr("<System>"), QString{});
    language_combo->addItem(tr("English"), QStringLiteral("en"));
    QSet<QString> seen_locales;
    seen_locales.insert(QStringLiteral("en"));
    for (const QString& dir_path : LanguageSearchDirectories()) {
        if (!dir_path.startsWith(QLatin1Char{':'}) && !QDir(dir_path).exists()) {
            continue;
        }
        QDirIterator it(dir_path, {QStringLiteral("*.qm")}, QDir::Files);
        while (it.hasNext()) {
            it.next();
            const QString locale = it.fileInfo().completeBaseName();
            if (seen_locales.contains(locale)) {
                continue;
            }
            const QLocale loc(locale);
            if (loc.language() == QLocale::C) {
                continue;
            }
            seen_locales.insert(locale);
            const QString lang = QLocale::languageToString(loc.language());
            const QString country = QLocale::territoryToString(loc.territory());
            language_combo->addItem(QStringLiteral("%1 (%2)").arg(lang, country), locale);
        }
    }
    const int language_index = language_combo->findData(
        QString::fromStdString(UISettings::values.language.GetValue()));
    language_combo->setCurrentIndex(language_index >= 0 ? language_index : 0);
    appearance_form->addRow(tr("Language"), language_combo);

    auto* graphics = new QGroupBox(tr("Graphics"), page);
    auto* graphics_form = new QFormLayout(graphics);
    graphics_form->setFieldGrowthPolicy(QFormLayout::AllNonFixedFieldsGrow);
    graphics_path_combo = new QComboBox(graphics);
    graphics_path_combo->setObjectName(QStringLiteral("quickGraphicsPath"));
    graphics_path_combo->setAccessibleName(tr("Graphics path"));
    graphics_path_combo->addItem(tr("Emulated GPU"),
                                 static_cast<int>(Settings::GraphicsPath::Emulated));
    graphics_path_combo->addItem(tr("NVN (VTX-HLE)"), static_cast<int>(Settings::GraphicsPath::Hle));
    const int path_index = graphics_path_combo->findData(
        static_cast<int>(Settings::values.graphics_path.GetValue()));
    graphics_path_combo->setCurrentIndex(path_index >= 0 ? path_index : 0);
    graphics_form->addRow(tr("Graphics path"), graphics_path_combo);

    console_mode_combo = new QComboBox(graphics);
    console_mode_combo->setObjectName(QStringLiteral("quickConsoleMode"));
    console_mode_combo->setAccessibleName(tr("Console mode"));
    console_mode_combo->addItem(tr("Docked"), static_cast<int>(Settings::ConsoleMode::Docked));
    console_mode_combo->addItem(tr("Handheld"), static_cast<int>(Settings::ConsoleMode::Handheld));
    const int mode_index = console_mode_combo->findData(
        static_cast<int>(Settings::values.use_docked_mode.GetValue()));
    console_mode_combo->setCurrentIndex(mode_index >= 0 ? mode_index : 0);
    graphics_form->addRow(tr("Console mode"), console_mode_combo);

    graphics_hint = MakeBody(QString{}, page);
    graphics_hint->setObjectName(QStringLiteral("quickGraphicsHint"));

    auto* profile = new QGroupBox(tr("Profile"), page);
    auto* profile_form = new QFormLayout(profile);
    profile_form->setFieldGrowthPolicy(QFormLayout::AllNonFixedFieldsGrow);
    profile_name_edit = new QLineEdit(profile);
    profile_name_edit->setObjectName(QStringLiteral("quickProfileName"));
    profile_name_edit->setAccessibleName(tr("Profile name"));
    profile_name_edit->setMaxLength(64);
    profile_form->addRow(tr("Profile name"), profile_name_edit);
    profile_error = MakeBody(QString{}, profile);
    profile_error->setObjectName(QStringLiteral("quickProfileError"));
    profile_error->setVisible(false);
    profile_form->addRow(profile_error);
    auto* profile_note = MakeBody(
        tr("The profile name is shown in the emulator and in games that read the user name."),
        page);
    profile_note->setObjectName(QStringLiteral("quickStartHint"));

    layout->addWidget(appearance);
    layout->addWidget(graphics);
    layout->addWidget(graphics_hint);
    layout->addWidget(profile);
    layout->addWidget(profile_note);
    layout->addStretch(1);

    connect(theme_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            &QuickStartDialog::UpdateThemePreview);
    connect(graphics_path_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            &QuickStartDialog::UpdateGraphicsHint);
    connect(profile_name_edit, &QLineEdit::textChanged, this, &QuickStartDialog::ValidateProfile);
    return page;
}

QWidget* QuickStartDialog::BuildGamesPage() {
    auto* page = new QWidget(this);
    page->setObjectName(QStringLiteral("quickStartGamesPage"));
    auto* layout = new QVBoxLayout(page);
    layout->setContentsMargins(0, 0, 0, 0);
    layout->setSpacing(10);

    layout->addWidget(MakeHeading(tr("Add your games"), page));
    layout->addWidget(MakeSubtitle(
        tr("Add folders containing your games. Supported files include NSP, XCI, NCA, NRO and NX. "
           "Eglantine scans each folder and lists what it finds."),
        page));

    auto* folders_row = new QHBoxLayout;
    folders_row->addWidget(MakeSection(tr("Game folders"), page), 1);
    add_folder_button = new QPushButton(tr("Add Folder..."), page);
    add_folder_button->setObjectName(QStringLiteral("quickAddGameFolder"));
    add_folder_button->setAutoDefault(false);
    add_folder_button->setIcon(QtCommon::Icons::Get(QStringLiteral("plus_folder")));
    folders_row->addWidget(add_folder_button);
    layout->addLayout(folders_row);

    game_folders = new QListWidget(page);
    game_folders->setObjectName(QStringLiteral("quickGameFolders"));
    game_folders->setSelectionMode(QAbstractItemView::NoSelection);
    game_folders->setUniformItemSizes(true);
    const int small_icon = style()->pixelMetric(QStyle::PM_SmallIconSize);
    game_folders->setIconSize(QSize(small_icon, small_icon));
    game_folders->setMaximumHeight(fontMetrics().lineSpacing() * 7);
    layout->addWidget(game_folders);
    auto* folders_hint = MakeBody(tr("Check a folder to scan its subfolders."), page);
    folders_hint->setObjectName(QStringLiteral("quickStartHint"));
    layout->addWidget(folders_hint);
    keys_hint = MakeBody(
        tr("Switch 1 game files need decryption keys. Install them on the Firmware & keys page "
           "if Switch 1 games do not appear."),
        page);
    keys_hint->setObjectName(QStringLiteral("quickStartHint"));
    layout->addWidget(keys_hint);

    auto* summary_row = new QHBoxLayout;
    games_summary = MakeBody(QString{}, page);
    games_summary->setObjectName(QStringLiteral("quickGamesSummary"));
    games_progress = new QProgressBar(page);
    games_progress->setObjectName(QStringLiteral("quickGamesProgress"));
    games_progress->setRange(0, 0);
    games_progress->setTextVisible(false);
    games_progress->setVisible(false);
    summary_row->addWidget(games_summary, 1);
    summary_row->addWidget(games_progress);
    layout->addLayout(summary_row);

    games = new QListWidget(page);
    games->setObjectName(QStringLiteral("quickGames"));
    games->setSelectionMode(QAbstractItemView::SingleSelection);
    games->setUniformItemSizes(true);
    const int icon_size = style()->pixelMetric(QStyle::PM_LargeIconSize);
    games->setIconSize(QSize(icon_size, icon_size));
    layout->addWidget(games, 1);

    connect(add_folder_button, &QPushButton::clicked, this, &QuickStartDialog::AddGameFolder);
    connect(game_folders, &QListWidget::itemChanged, this, [this](QListWidgetItem* item) {
        if (updating || item == nullptr || !setup.set_game_folder_deep_scan) {
            return;
        }
        const QString path = item->data(Qt::UserRole).toString();
        if (!path.isEmpty()) {
            setup.set_game_folder_deep_scan(path, item->checkState() == Qt::Checked);
        }
    });
    return page;
}

QWidget* QuickStartDialog::BuildControllersPage() {
    auto* page = new QWidget(this);
    page->setObjectName(QStringLiteral("quickStartControllersPage"));
    auto* layout = new QVBoxLayout(page);
    layout->setContentsMargins(0, 0, 0, 0);
    layout->setSpacing(12);

    layout->addWidget(MakeHeading(tr("Set up a controller"), page));
    layout->addWidget(MakeSubtitle(
        tr("Choose the device for Player 1. The keyboard works out of the box; connect a "
           "controller before choosing it. You can remap buttons later in Emulation > Configure > "
           "Controls."),
        page));

    auto* group = new QGroupBox(tr("Player 1"), page);
    auto* group_layout = new QVBoxLayout(group);
    group_layout->setSpacing(10);
    auto* form = new QFormLayout;
    form->setFieldGrowthPolicy(QFormLayout::AllNonFixedFieldsGrow);
    controller_combo = new QComboBox(group);
    controller_combo->setObjectName(QStringLiteral("quickController"));
    controller_combo->setAccessibleName(tr("Player 1 device"));
    form->addRow(tr("Device"), controller_combo);
    group_layout->addLayout(form);

    controller_hint = MakeBody(
        tr("Controllers are detected when you open this page. If you connected one while Eglantine "
           "is running, click Refresh devices."),
        group);
    controller_hint->setObjectName(QStringLiteral("quickControllerHint"));
    group_layout->addWidget(controller_hint);

    auto* row = new QHBoxLayout;
    row->addStretch(1);
    refresh_controllers_button = new QPushButton(tr("Refresh devices"), group);
    refresh_controllers_button->setObjectName(QStringLiteral("quickRefreshControllers"));
    refresh_controllers_button->setAutoDefault(false);
    refresh_controllers_button->setIcon(QtCommon::Icons::Get(QStringLiteral("view-refresh")));
    row->addWidget(refresh_controllers_button);
    group_layout->addLayout(row);
    layout->addWidget(group);
    layout->addStretch(1);

    connect(refresh_controllers_button, &QPushButton::clicked, this,
            &QuickStartDialog::RefreshControllers);
    return page;
}

QWidget* QuickStartDialog::BuildContentPage() {
    auto* page = new QWidget(this);
    page->setObjectName(QStringLiteral("quickStartContentPage"));
    auto* layout = new QVBoxLayout(page);
    layout->setContentsMargins(0, 0, 0, 0);
    layout->setSpacing(12);

    layout->addWidget(MakeHeading(tr("Firmware and keys (optional)"), page));
    layout->addWidget(MakeSubtitle(
        tr("Switch 2 games do not need keys or firmware. Install them only if you want to use "
           "Switch 1 games or features that need them."),
        page));

    auto* status_group = new QGroupBox(tr("Status"), page);
    auto* status_form = new QFormLayout(status_group);
    status_form->setFieldGrowthPolicy(QFormLayout::AllNonFixedFieldsGrow);
    keys_status = MakeBody(QString{}, status_group);
    keys_status->setObjectName(QStringLiteral("quickKeysStatus"));
    status_form->addRow(tr("Decryption keys"), keys_status);
    firmware_status = MakeBody(QString{}, status_group);
    firmware_status->setObjectName(QStringLiteral("quickFirmwareStatus"));
    firmware_status->setWordWrap(true);
    status_form->addRow(tr("Firmware"), firmware_status);
    layout->addWidget(status_group);

    auto* actions_group = new QGroupBox(tr("Install"), page);
    auto* actions_layout = new QVBoxLayout(actions_group);
    actions_layout->setSpacing(8);
    install_keys_button = new QPushButton(tr("Install Decryption Keys..."), actions_group);
    install_keys_button->setObjectName(QStringLiteral("quickInstallKeys"));
    install_keys_button->setAutoDefault(false);
    install_keys_button->setIcon(QtCommon::Icons::Get(QStringLiteral("key-round")));
    actions_layout->addWidget(install_keys_button);
    install_firmware_folder_button =
        new QPushButton(tr("Install Firmware from Folder..."), actions_group);
    install_firmware_folder_button->setObjectName(QStringLiteral("quickInstallFirmwareFolder"));
    install_firmware_folder_button->setAutoDefault(false);
    install_firmware_folder_button->setIcon(QtCommon::Icons::Get(QStringLiteral("folder")));
    actions_layout->addWidget(install_firmware_folder_button);
    install_firmware_zip_button =
        new QPushButton(tr("Install Firmware from ZIP..."), actions_group);
    install_firmware_zip_button->setObjectName(QStringLiteral("quickInstallFirmwareZip"));
    install_firmware_zip_button->setAutoDefault(false);
    install_firmware_zip_button->setIcon(QtCommon::Icons::Get(QStringLiteral("file-archive")));
    actions_layout->addWidget(install_firmware_zip_button);
    layout->addWidget(actions_group);

    auto* note = MakeBody(
        tr("You can also install or change these later from the Tools menu."), page);
    note->setObjectName(QStringLiteral("quickStartHint"));
    layout->addWidget(note);
    layout->addStretch(1);

    connect(install_keys_button, &QPushButton::clicked, this, [this] {
        if (setup.install_keys) {
            setup.install_keys(this);
            RefreshContentStatus();
            RefreshGames();
        }
    });
    connect(install_firmware_folder_button, &QPushButton::clicked, this, [this] {
        if (setup.install_firmware_folder) {
            setup.install_firmware_folder(this);
            RefreshContentStatus();
        }
    });
    connect(install_firmware_zip_button, &QPushButton::clicked, this, [this] {
        if (setup.install_firmware_zip) {
            setup.install_firmware_zip(this);
            RefreshContentStatus();
        }
    });
    return page;
}

QWidget* QuickStartDialog::BuildFinishPage() {
    auto* page = new QWidget(this);
    page->setObjectName(QStringLiteral("quickStartFinishPage"));
    auto* layout = new QVBoxLayout(page);
    layout->setContentsMargins(0, 0, 0, 0);
    layout->setSpacing(12);

    auto* heading_row = new QHBoxLayout;
    heading_row->setSpacing(12);
    heading_row->addWidget(MakeIconGlyph("checked", 30, page), 0, Qt::AlignVCenter);
    heading_row->addWidget(MakeHeading(tr("You're all set"), page), 1);
    layout->addLayout(heading_row);
    layout->addWidget(MakeSubtitle(
        tr("Click Finish to save your choices and open Eglantine. You can change these settings "
           "at any time."),
        page));

    auto* choices = new QGroupBox(tr("Your choices"), page);
    auto* choices_layout = new QVBoxLayout(choices);
    summary = MakeBody(QString{}, choices, false);
    summary->setObjectName(QStringLiteral("quickSummary"));
    summary->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Minimum);
    summary->setTextInteractionFlags(Qt::TextSelectableByMouse);
    choices_layout->addWidget(summary);
    layout->addWidget(choices);

    auto* note = MakeBody(tr("You can reopen this guide from Help > Quick Start."), page);
    note->setObjectName(QStringLiteral("quickStartHint"));
    layout->addWidget(note);
    layout->addStretch(1);
    return page;
}

void QuickStartDialog::RefreshEmulators() {
    emulators = setup.emulators ? setup.emulators() : QList<QuickStartEmulator>{};
    const QSignalBlocker blocker(import_source);
    import_source->clear();
    for (const auto& emulator : emulators) {
        import_source->addItem(QStringLiteral("%1 — %2").arg(emulator.name, emulator.path));
        import_source->setItemData(import_source->count() - 1, emulator.path, Qt::ToolTipRole);
        import_source->setItemData(import_source->count() - 1, emulator.index, Qt::UserRole);
    }
    const bool has_emulators = !emulators.isEmpty();
    import_empty->setVisible(!has_emulators);
    import_form->setVisible(has_emulators);
    UpdateImportControls();
}

void QuickStartDialog::UpdateImportHint() {
    if (!import_hint || !import_strategy) {
        return;
    }
    const auto strategy =
        static_cast<MigrationWorker::MigrationStrategy>(import_strategy->currentData().toInt());
    import_hint->setText(tr(StrategyHint(strategy)));
}

void QuickStartDialog::UpdateImportControls() {
    if (!import_source || !import_button) {
        return;
    }
    const bool has_emulators = !emulators.isEmpty() && !import_done;
    const bool editable = has_emulators && !importing;
    import_source->setEnabled(editable);
    import_strategy->setEnabled(editable);
    import_button->setEnabled(editable);
    const auto strategy =
        static_cast<MigrationWorker::MigrationStrategy>(import_strategy->currentData().toInt());
    const bool is_link = strategy == MigrationWorker::MigrationStrategy::Link;
    import_clear_shaders->setEnabled(editable && !is_link);
}

void QuickStartDialog::SetImportBusy(bool busy) {
    importing = busy;
    import_progress->setVisible(busy);
    import_button->setText(busy ? tr("Importing...") : tr("Import data"));
    steps->setEnabled(!busy);
    UpdateImportControls();
    UpdateFooter();
}

void QuickStartDialog::StartImport() {
    if (importing || import_done || emulators.isEmpty() || !setup.import_emulator) {
        return;
    }
    const int index = import_source->currentData(Qt::UserRole).toInt();
    const auto strategy =
        static_cast<MigrationWorker::MigrationStrategy>(import_strategy->currentData().toInt());
    const bool clear_shaders =
        import_clear_shaders->isEnabled() && import_clear_shaders->isChecked();
    SetImportBusy(true);
    import_status->setText(tr("Importing data, this may take a while..."));
    QPointer<QuickStartDialog> self(this);
    setup.import_emulator(
        index, strategy, clear_shaders, [self](bool ok, const QString& message) {
            if (!self) {
                return;
            }
            if (!ok) {
                self->SetImportBusy(false);
                self->import_status->setText(message);
                return;
            }
            self->importing = false;
            self->import_done = true;
            self->import_progress->setVisible(false);
            self->import_button->setText(tr("Import data"));
            self->steps->setEnabled(true);
            self->RefreshFromSettings();
            self->import_status->setText(message);
            self->UpdateImportControls();
            self->UpdateFooter();
        });
}

void QuickStartDialog::SetPage(int index) {
    if (importing) {
        return;
    }
    index = std::clamp(index, 0, stack->count() - 1);
    stack->setCurrentIndex(index);
    {
        const QSignalBlocker blocker(steps);
        steps->setCurrentRow(index);
    }
    if (index == 3) {
        RefreshGames();
    } else if (index == 4) {
        RefreshControllers();
    } else if (index == 5) {
        RefreshContentStatus();
    } else if (index == 6) {
        RefreshSummary();
    }
    UpdateFooter();
}

void QuickStartDialog::UpdateFooter() {
    if (!back_button || !next_button || !stack) {
        return;
    }
    const int index = stack->currentIndex();
    const bool last = index == stack->count() - 1;
    back_button->setEnabled(!importing && index > 0);
    next_button->setText(last ? tr("Finish") : tr("Next"));
    next_button->setEnabled(!importing && (index != 2 || profile_valid));
    skip_button->setVisible(!last);
    skip_button->setEnabled(!importing);
    steps->setEnabled(!importing);
}

void QuickStartDialog::UpdateThemePreview() {
    if (updating) {
        return;
    }
    auto* source = qobject_cast<QComboBox*>(sender());
    if (source == nullptr) {
        source = theme_combo;
    }
    if (source == nullptr) {
        return;
    }
    const QString theme_id = source->currentData().toString();
    updating = true;
    for (QComboBox* combo : {welcome_theme_combo, theme_combo}) {
        if (combo == nullptr || combo == source) {
            continue;
        }
        const int index = combo->findData(theme_id);
        if (index >= 0) {
            combo->setCurrentIndex(index);
        }
    }
    updating = false;
    if (setup.preview_theme) {
        setup.preview_theme(theme_id);
    }
}

void QuickStartDialog::UpdateGraphicsHint() {
    if (!graphics_hint || !graphics_path_combo) {
        return;
    }
    const auto path =
        static_cast<Settings::GraphicsPath>(graphics_path_combo->currentData().toInt());
    if (path == Settings::GraphicsPath::Hle) {
        graphics_hint->setText(
            tr("Runs Switch 2 NVN games through VTX-HLE. This high-level graphics path shares GPU "
               "work with the host for better performance.\nTakes effect the next time a game "
               "starts."));
    } else {
        graphics_hint->setText(
            tr("Runs games through the emulated GPU. Switch 1 games always use this path; use it "
               "if an NVN game has graphical issues.\nTakes effect the next time a game starts."));
    }
}

void QuickStartDialog::ValidateProfile() {
    if (!profile_name_edit || !profile_error) {
        return;
    }
    const QString name = profile_name_edit->text().trimmed();
    QString error;
    if (name.isEmpty()) {
        error = tr("Enter a profile name.");
    } else if (name.toUtf8().size() > 32) {
        error = tr("Use a shorter profile name (at most 32 bytes).");
    }
    profile_valid = error.isEmpty();
    profile_error->setText(error);
    profile_error->setVisible(!profile_valid);
    UpdateFooter();
}

void QuickStartDialog::RefreshGames() {
    if (!games || !game_folders || !games_summary) {
        return;
    }
    const QList<QuickStartFolder> folders =
        setup.game_folders ? setup.game_folders() : QList<QuickStartFolder>{};
    {
        const QSignalBlocker blocker(game_folders);
        game_folders->clear();
        const QIcon folder_icon = QtCommon::Icons::Get(QStringLiteral("folder"));
        for (const auto& folder : folders) {
            auto* item = new QListWidgetItem(folder_icon, folder.label, game_folders);
            item->setData(Qt::UserRole, folder.path);
            item->setToolTip(folder.path);
            if (folder.built_in) {
                item->setFlags(item->flags() & ~Qt::ItemIsUserCheckable);
            } else {
                item->setFlags(item->flags() | Qt::ItemIsUserCheckable);
                item->setCheckState(folder.deep_scan ? Qt::Checked : Qt::Unchecked);
                item->setToolTip(tr("Scan subfolders: %1\n%2")
                                     .arg(folder.deep_scan ? tr("On") : tr("Off"), folder.path));
            }
        }
    }

    const bool scanning = setup.games_scanning && setup.games_scanning();
    const QList<QuickStartGame> found = setup.games ? setup.games() : QList<QuickStartGame>{};
    games_progress->setVisible(scanning);
    games->clear();
    for (const auto& game : found) {
        auto* item = new QListWidgetItem(games);
        QString title = game.title;
        if (title.isEmpty()) {
            title = QFileInfo(game.path).fileName();
        }
        item->setText(title);
        item->setToolTip(QDir::toNativeSeparators(game.path));
        if (!game.icon.isNull()) {
            item->setIcon(QIcon(game.icon));
        }
    }
    if (keys_hint) {
        keys_hint->setVisible(!(setup.keys_present && setup.keys_present()));
    }
    if (scanning) {
        games_summary->setText(tr("Scanning for games..."));
    } else if (found.isEmpty()) {
        games_summary->setText(tr("No games discovered yet. Add a folder that contains your games."));
    } else {
        games_summary->setText(found.size() == 1
                                   ? tr("1 game discovered")
                                   : tr("%1 games discovered").arg(found.size()));
    }
}

void QuickStartDialog::RefreshControllers() {
    if (!controller_combo) {
        return;
    }
    const QString previous = controller_combo->currentData().toString();
    controller_options = setup.controllers ? setup.controllers() : QList<QuickStartController>{};
    if (controller_options.isEmpty()) {
        controller_options.push_back({QStringLiteral("keyboard_only"), tr("Keyboard only")});
    }
    {
        const QSignalBlocker blocker(controller_combo);
        controller_combo->clear();
        for (const auto& controller : controller_options) {
            const bool keyboard = controller.id == QStringLiteral("keyboard_only") ||
                                  controller.id == QStringLiteral("keyboard_mouse");
            const QIcon icon = QtCommon::Icons::Get(
                QString::fromLatin1(keyboard ? "keyboard" : "gamepad-2"));
            controller_combo->addItem(icon, controller.name, controller.id);
            controller_combo->setItemData(controller_combo->count() - 1, controller.name,
                                          Qt::ToolTipRole);
        }
        int index = previous.isEmpty() ? -1 : controller_combo->findData(previous);
        if (index < 0 && setup.active_controller) {
            index = controller_combo->findData(setup.active_controller());
        }
        controller_combo->setCurrentIndex(index >= 0 ? index : 0);
    }
}

void QuickStartDialog::RefreshContentStatus() {
    if (!keys_status || !firmware_status) {
        return;
    }
    const bool keys = setup.keys_present && setup.keys_present();
    keys_status->setText(keys ? tr("Installed") : tr("Not installed"));
    const QString firmware = setup.firmware_version ? setup.firmware_version() : QString{};
    firmware_status->setText(firmware.isEmpty() ? tr("Not installed") : firmware);
}

void QuickStartDialog::RefreshSummary() {
    if (!summary || !theme_combo) {
        return;
    }
    const QList<QuickStartFolder> folders =
        setup.game_folders ? setup.game_folders() : QList<QuickStartFolder>{};
    const QList<QuickStartGame> found = setup.games ? setup.games() : QList<QuickStartGame>{};
    const bool keys = setup.keys_present && setup.keys_present();
    const QString firmware = setup.firmware_version ? setup.firmware_version() : QString{};
    QStringList lines;
    lines << tr("Theme: %1").arg(theme_combo->currentText());
    lines << tr("Language: %1").arg(language_combo->currentText());
    lines << tr("Graphics path: %1").arg(graphics_path_combo->currentText());
    lines << tr("Console mode: %1").arg(console_mode_combo->currentText());
    lines << tr("Profile: %1").arg(profile_name_edit->text().trimmed());
    lines << tr("Game folders: %1").arg(folders.size());
    lines << tr("Games discovered: %1").arg(found.size());
    lines << tr("Player 1 controller: %1").arg(controller_combo->currentText());
    lines << tr("Decryption keys: %1").arg(keys ? tr("Installed") : tr("Not installed"));
    lines << tr("Firmware: %1").arg(firmware.isEmpty() ? tr("Not installed") : firmware);
    summary->setText(lines.join(QLatin1Char('\n')));
}

void QuickStartDialog::RefreshFromSettings() {
    if (!theme_combo) {
        return;
    }
    updating = true;
    preview_base_theme = QString::fromStdString(UISettings::values.theme);
    const QString theme_id = QString::fromStdString(UISettings::values.theme);
    for (QComboBox* combo : {welcome_theme_combo, theme_combo}) {
        if (combo == nullptr) {
            continue;
        }
        const int index = combo->findData(theme_id);
        combo->setCurrentIndex(index >= 0 ? index : 0);
    }
    {
        const int index = language_combo->findData(
            QString::fromStdString(UISettings::values.language.GetValue()));
        language_combo->setCurrentIndex(index >= 0 ? index : 0);
    }
    {
        const int index =
            graphics_path_combo->findData(static_cast<int>(Settings::values.graphics_path.GetValue()));
        graphics_path_combo->setCurrentIndex(index >= 0 ? index : 0);
    }
    {
        const int index = console_mode_combo->findData(
            static_cast<int>(Settings::values.use_docked_mode.GetValue()));
        console_mode_combo->setCurrentIndex(index >= 0 ? index : 0);
    }
    profile_name_edit->setText(setup.profile_name ? setup.profile_name() : QString{});
    initial_controller_id = setup.active_controller ? setup.active_controller() : QString{};
    updating = false;
    UpdateGraphicsHint();
    ValidateProfile();
    RefreshControllers();
    RefreshContentStatus();
    RefreshGames();
    UpdateFooter();
}

QuickStartResult QuickStartDialog::chosenResult() const {
    QuickStartResult value;
    value.theme = theme_combo->currentData().toString().toStdString();
    value.language = language_combo->currentData().toString().toStdString();
    value.graphics_path =
        static_cast<Settings::GraphicsPath>(graphics_path_combo->currentData().toUInt());
    value.console_mode =
        static_cast<Settings::ConsoleMode>(console_mode_combo->currentData().toUInt());
    value.profile_name = profile_name_edit->text().trimmed();
    const QString selected_controller = controller_combo->currentData().toString();
    value.controller_id =
        selected_controller == initial_controller_id ? QString{} : selected_controller;
    return value;
}

void QuickStartDialog::AddGameFolder() {
    const QString folder = QFileDialog::getExistingDirectory(this, tr("Select Game Folder"));
    if (folder.isEmpty() || !setup.add_game_folder) {
        return;
    }
    setup.add_game_folder(folder);
    RefreshGames();
}

void QuickStartDialog::Finish() {
    ValidateProfile();
    if (!profile_valid || importing) {
        return;
    }
    const QuickStartResult value = chosenResult();
    if (setup.apply) {
        setup.apply(value);
    }
    accept();
}

void QuickStartDialog::reject() {
    if (importing) {
        return;
    }
    if (setup.preview_theme && !preview_base_theme.isEmpty()) {
        setup.preview_theme(preview_base_theme);
    }
    QDialog::reject();
}

void QuickStartDialog::closeEvent(QCloseEvent* event) {
    if (importing) {
        event->ignore();
        return;
    }
    QDialog::closeEvent(event);
}
