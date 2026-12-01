// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/configuration/configure_cloud.h"

#include <filesystem>
#include <system_error>

#include <QEvent>
#include <QFileDialog>
#include <QHBoxLayout>
#include <QInputDialog>
#include <QLabel>
#include <QListWidget>
#include <QMessageBox>
#include <QPushButton>
#include <QVBoxLayout>

#include "common/fs/path_util.h"
#include "common/logging.h"
#include "common/uuid.h"
#include "core/cloud/manager.h"
#include "core/core.h"
#include "core/hle/service/acc/profile_manager.h"

namespace fs = std::filesystem;

namespace {
std::string PathToUtf8(const QString& path) {
    const QByteArray encoded = path.toUtf8();
    return std::string{encoded.constData(), static_cast<size_t>(encoded.size())};
}

QString Utf8ToPath(const fs::path& path) {
    const std::string text = Core::Cloud::PathToUtf8(path);
    return QString::fromUtf8(text.data(), static_cast<int>(text.size()));
}
} // Anonymous namespace

ConfigureCloud::ConfigureCloud(Core::System& system_, QWidget* parent)
    : QWidget(parent), system{system_} {
    const fs::path config_path =
        Common::FS::GetEdenPath(Common::FS::EdenPath::ConfigDir) / "cloud" / "profiles.json";
    manager = std::make_unique<Core::Cloud::Manager>(config_path);
    if (const Core::Cloud::Status loaded = manager->Load(); !loaded) {
        LOG_WARNING(Frontend, "cloud: cannot load links: {}", loaded.message);
    }

    list = new QListWidget(this);
    list->setSelectionMode(QAbstractItemView::SingleSelection);
    add_button = new QPushButton(this);
    remove_button = new QPushButton(this);
    hint = new QLabel(this);
    hint->setWordWrap(true);

    auto* buttons = new QVBoxLayout;
    buttons->addWidget(add_button);
    buttons->addWidget(remove_button);
    buttons->addStretch();

    auto* top = new QHBoxLayout;
    top->addWidget(list, 1);
    top->addLayout(buttons);

    auto* layout = new QVBoxLayout(this);
    layout->addLayout(top, 1);
    layout->addWidget(hint);

    connect(add_button, &QPushButton::clicked, this, &ConfigureCloud::AddFolder);
    connect(remove_button, &QPushButton::clicked, this, &ConfigureCloud::RemoveSelected);
    connect(list, &QListWidget::itemSelectionChanged, this, &ConfigureCloud::UpdateControls);

    RetranslateUI();
    Refresh();
}

ConfigureCloud::~ConfigureCloud() = default;

void ConfigureCloud::changeEvent(QEvent* event) {
    if (event->type() == QEvent::LanguageChange) {
        RetranslateUI();
    }
    QWidget::changeEvent(event);
}

void ConfigureCloud::RetranslateUI() {
    setAccessibleName(tr("Cloud"));
    add_button->setText(tr("Add cloud folder…"));
    remove_button->setText(tr("Remove"));
    hint->setText(
        tr("Cloud folders stay linked on this PC, and nothing secret is written into them. "
           "Removing an account here only forgets the folder; it never deletes saves."));
    Refresh();
}

void ConfigureCloud::Refresh() {
    list->clear();
    for (const Core::Cloud::CloudProfileLink& link : manager->Config().profiles) {
        QString text = QString::fromStdString(link.name);
        if (link.shared) {
            text += QString::fromUtf8(" ⇄");
        }
        text += QStringLiteral("  —  ") + Utf8ToPath(link.root);

        auto* item = new QListWidgetItem(text, list);
        item->setData(Qt::UserRole, QString::fromStdString(link.profile_id));
        item->setToolTip(Utf8ToPath(link.root));
    }
    UpdateControls();
}

void ConfigureCloud::UpdateControls() {
    const bool powered_on = system.IsPoweredOn();
    add_button->setEnabled(!powered_on);
    remove_button->setEnabled(!powered_on && list->currentItem() != nullptr);
}

void ConfigureCloud::AddFolder() {
    const QString chosen =
        QFileDialog::getExistingDirectory(this, tr("Choose cloud folder"), QString(),
                                          QFileDialog::ShowDirsOnly |
                                              QFileDialog::DontResolveSymlinks);
    if (chosen.isEmpty()) {
        return;
    }

    const fs::path root = Core::Cloud::PathFromUtf8(PathToUtf8(chosen));

    Core::Cloud::Profile profile{};
    const Core::Cloud::Status existing = manager->ReadProfileAt(root, profile);

    bool create = false;
    std::string name;
    if (existing) {
        const auto answer = QMessageBox::question(
            this, tr("Join shared account"),
            tr("Join the shared account \"%1\"? Its saves become this account's saves.")
                .arg(QString::fromStdString(profile.name)));
        if (answer != QMessageBox::Yes) {
            return;
        }
    } else if (existing.error == Core::Cloud::Error::NotFound) {
        const auto answer = QMessageBox::question(
            this, tr("New cloud account"),
            tr("This folder has no cloud account yet. Create a shared account in it?"));
        if (answer != QMessageBox::Yes) {
            return;
        }

        bool accepted = false;
        const QString typed =
            QInputDialog::getText(this, tr("New cloud account"), tr("Name:"), QLineEdit::Normal,
                                  QString(), &accepted);
        if (!accepted || typed.trimmed().isEmpty()) {
            return;
        }
        create = true;
        name = typed.trimmed().toStdString();
    } else {
        QMessageBox::warning(this, tr("Cloud"), QString::fromStdString(existing.message));
        return;
    }

    Core::Cloud::CloudProfileLink link{};
    const Core::Cloud::Status added = manager->AddProfile(root, create, name, link);
    if (!added) {
        QMessageBox::warning(this, tr("Cloud"), QString::fromStdString(added.message));
        return;
    }

    EnsureLocalAccount(link);
    Refresh();
}

void ConfigureCloud::RemoveSelected() {
    QListWidgetItem* item = list->currentItem();
    if (item == nullptr) {
        return;
    }

    const QString name = item->text().section(QStringLiteral("  —  "), 0, 0);
    if (QMessageBox::question(this, tr("Remove cloud account"),
                              tr("Forget \"%1\" on this PC?").arg(name)) != QMessageBox::Yes) {
        return;
    }

    const std::string profile_id = item->data(Qt::UserRole).toString().toStdString();
    if (const Core::Cloud::Status removed = manager->RemoveProfile(profile_id); !removed) {
        QMessageBox::warning(this, tr("Cloud"), QString::fromStdString(removed.message));
    }
    Refresh();
}

void ConfigureCloud::EnsureLocalAccount(const Core::Cloud::CloudProfileLink& link) {
    if (link.account_uuid.size() != 32) {
        return;
    }

    const Common::UUID uuid{link.account_uuid};
    if (uuid.IsInvalid()) {
        return;
    }

    auto& profile_manager = system.GetProfileManager();
    if (profile_manager.UserExists(uuid)) {
        return;
    }

    const auto result = profile_manager.CreateNewUser(uuid, link.name);
    if (result.IsError()) {
        LOG_WARNING(Frontend, "cloud: cannot create the shared account: {:#x}", result.raw);
        return;
    }
    profile_manager.WriteUserSaveFile();
}
