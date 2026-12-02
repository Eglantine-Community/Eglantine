// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/configuration/configure_cloud.h"

#include <filesystem>

#include <QEvent>
#include <QHBoxLayout>
#include <QLabel>
#include <QListWidget>
#include <QMessageBox>
#include <QPushButton>
#include <QVBoxLayout>

#include "common/fs/path_util.h"
#include "common/logging.h"
#include "core/cloud/manager.h"
#include "yuzu/configuration/cloud_backup_dialog.h"

namespace fs = std::filesystem;

ConfigureCloud::ConfigureCloud(QWidget* parent) : QWidget(parent) {
    const fs::path config_path =
        Common::FS::GetEdenPath(Common::FS::EdenPath::ConfigDir) / "cloud" / "profiles.json";
    manager = std::make_unique<Core::Cloud::Manager>(config_path);
    if (const Core::Cloud::Status loaded = manager->Load(); !loaded) {
        LOG_WARNING(Frontend, "cloud: cannot load backups: {}", loaded.message);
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

    connect(add_button, &QPushButton::clicked, this, &ConfigureCloud::AddBackup);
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
    add_button->setText(tr("Add location…"));
    remove_button->setText(tr("Remove"));
    hint->setText(
        tr("Backup locations receive this PC's saves whenever a game closes. They are not shared "
           "profiles: nobody else plays from them, and no lock is taken. Every location keeps "
           "only the saves that changed."));
    Refresh();
}

void ConfigureCloud::Refresh() {
    list->clear();
    for (const Core::Cloud::CloudBackup& backup : manager->Backups()) {
        QString text = QString::fromStdString(backup.name);
        text += QStringLiteral("  —  ");
        text += QString::fromUtf8(Core::Cloud::ProviderDisplayName(backup.provider.kind));
        const std::string where =
            backup.provider.path.empty() ? backup.provider.url : backup.provider.path;
        if (!where.empty()) {
            text += QStringLiteral(": ") + QString::fromStdString(where);
        }

        auto* item = new QListWidgetItem(text, list);
        item->setData(Qt::UserRole, QString::fromStdString(backup.id));
    }
    UpdateControls();
}

void ConfigureCloud::UpdateControls() {
    remove_button->setEnabled(list->currentItem() != nullptr);
}

void ConfigureCloud::AddBackup() {
    CloudBackupDialog dialog{this};
    if (dialog.exec() != QDialog::Accepted) {
        return;
    }

    const Core::Cloud::ProviderConfig provider = dialog.Config();
    Core::Cloud::CloudBackup backup{};
    const Core::Cloud::Status added = manager->AddBackup(provider, provider.name, backup);
    if (!added) {
        QMessageBox::warning(this, tr("Cloud"), QString::fromStdString(added.message));
        return;
    }
    Refresh();
}

void ConfigureCloud::RemoveSelected() {
    QListWidgetItem* item = list->currentItem();
    if (item == nullptr) {
        return;
    }

    if (QMessageBox::question(this, tr("Remove backup location"),
                              tr("Remove \"%1\"? Nothing on the location is deleted.")
                                  .arg(item->text())) != QMessageBox::Yes) {
        return;
    }

    const std::string id = item->data(Qt::UserRole).toString().toStdString();
    if (const Core::Cloud::Status removed = manager->RemoveBackup(id); !removed) {
        QMessageBox::warning(this, tr("Cloud"), QString::fromStdString(removed.message));
    }
    Refresh();
}
