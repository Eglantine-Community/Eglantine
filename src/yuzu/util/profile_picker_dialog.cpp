// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/util/profile_picker_dialog.h"

#include <algorithm>
#include <functional>
#include <utility>

#include <QDesktopServices>
#include <QEvent>
#include <QFileInfo>
#include <QHBoxLayout>
#include <QKeyEvent>
#include <QLabel>
#include <QMessageBox>
#include <QMouseEvent>
#include <QPainter>
#include <QPushButton>
#include <QScrollArea>
#include <QUrl>
#include <QVBoxLayout>

#include "common/fs/path_util.h"
#include "common/string_util.h"
#include "configuration/system/new_user_dialog.h"
#include "core/cloud/manager.h"
#include "core/core.h"
#include "core/file_sys/savedata_factory.h"
#include "core/hle/service/acc/profile_manager.h"
#include "yuzu/configuration/profile_images.h"

namespace {
constexpr int ImageSize = 96;
constexpr int TileWidth = ImageSize + 24;
constexpr int TileHeight = ImageSize + 44;

/// One card: the picture with the name under it, highlighted while selected.
class ProfileTile final : public QFrame {
public:
    ProfileTile(const QPixmap& picture, const QString& name, QWidget* parent)
        : QFrame(parent) {
        setObjectName(QStringLiteral("profileTile"));
        setFixedSize(TileWidth, TileHeight);
        setCursor(Qt::PointingHandCursor);

        auto* layout = new QVBoxLayout(this);
        layout->setContentsMargins(12, 8, 12, 8);
        layout->setSpacing(6);

        auto* image = new QLabel(this);
        image->setFixedSize(ImageSize, ImageSize);
        image->setAlignment(Qt::AlignCenter);
        image->setPixmap(picture.scaled(ImageSize, ImageSize, Qt::IgnoreAspectRatio,
                                        Qt::SmoothTransformation));
        image->setAttribute(Qt::WA_TransparentForMouseEvents);

        auto* label = new QLabel(name, this);
        label->setAlignment(Qt::AlignHCenter | Qt::AlignTop);
        label->setTextFormat(Qt::PlainText);
        label->setAttribute(Qt::WA_TransparentForMouseEvents);
        label->setMinimumWidth(ImageSize);

        layout->addWidget(image, 0, Qt::AlignHCenter);
        layout->addWidget(label, 0, Qt::AlignHCenter);
        layout->addStretch();
    }

    std::function<void()> on_click;
    std::function<void()> on_double_click;

protected:
    void mousePressEvent(QMouseEvent* event) override {
        if (on_click != nullptr) {
            on_click();
        }
        QFrame::mousePressEvent(event);
    }

    void mouseDoubleClickEvent(QMouseEvent* event) override {
        if (on_double_click != nullptr) {
            on_double_click();
        }
        QFrame::mouseDoubleClickEvent(event);
    }
};

/// The empty card at the end that opens the profile dialog.
QPixmap PlusIcon(const QWidget& widget) {
    QPixmap icon{ImageSize, ImageSize};
    icon.fill(Qt::transparent);

    QPainter painter{&icon};
    painter.setRenderHint(QPainter::Antialiasing);
    painter.setBrush(widget.palette().color(QPalette::Window).lighter(140));
    painter.setPen(Qt::NoPen);
    painter.drawRoundedRect(QRectF{0.5, 0.5, ImageSize - 1.0, ImageSize - 1.0}, 8.0, 8.0);

    QColor plus = widget.palette().color(QPalette::WindowText);
    plus.setAlpha(160);
    QPen pen{plus, 2.5};
    pen.setCapStyle(Qt::RoundCap);
    painter.setPen(pen);
    const qreal middle = ImageSize / 2.0;
    painter.drawLine(QPointF{middle - 13, middle}, QPointF{middle + 13, middle});
    painter.drawLine(QPointF{middle, middle - 13}, QPointF{middle, middle + 13});
    return icon;
}

QString AccountName(Service::Account::ProfileManager& manager, const Common::UUID& uuid) {
    Service::Account::ProfileBase profile{};
    if (!manager.GetProfileBase(uuid, profile)) {
        return {};
    }
    return QString::fromStdString(Common::StringFromFixedZeroTerminatedBuffer(
        reinterpret_cast<const char*>(profile.username.data()), profile.username.size()));
}
} // Anonymous namespace

ProfilePickerDialog::ProfilePickerDialog(Core::System& system_, QWidget* parent)
    : QDialog(parent), system{system_} {
    setWindowTitle(tr("User Profiles"));
    setMinimumWidth(700);

    cloud = std::make_unique<Core::Cloud::Manager>(
        Common::FS::GetEdenPath(Common::FS::EdenPath::ConfigDir) / "cloud" / "profiles.json");
    cloud->Load();

    tiles_widget = new QWidget;
    tiles_layout = new QHBoxLayout(tiles_widget);
    tiles_layout->setContentsMargins(4, 4, 4, 4);
    tiles_layout->setSpacing(8);
    tiles_layout->addStretch();

    scroll = new QScrollArea(this);
    scroll->setWidget(tiles_widget);
    scroll->setWidgetResizable(true);
    scroll->setFrameShape(QFrame::StyledPanel);
    scroll->setVerticalScrollBarPolicy(Qt::ScrollBarAlwaysOff);
    scroll->setHorizontalScrollBarPolicy(Qt::ScrollBarAsNeeded);

    manage_button = new QPushButton(this);
    close_button = new QPushButton(this);

    auto* buttons = new QHBoxLayout;
    buttons->addWidget(manage_button);
    buttons->addStretch();
    buttons->addWidget(close_button);

    auto* layout = new QVBoxLayout(this);
    layout->addWidget(scroll, 1);
    layout->addLayout(buttons);

    connect(manage_button, &QPushButton::clicked, this, &ProfilePickerDialog::ManageSaves);
    connect(close_button, &QPushButton::clicked, this, &QDialog::reject);

    RetranslateUI();
    Rebuild();
}

ProfilePickerDialog::~ProfilePickerDialog() = default;

void ProfilePickerDialog::changeEvent(QEvent* event) {
    if (event->type() == QEvent::LanguageChange) {
        RetranslateUI();
    }
    QDialog::changeEvent(event);
}

void ProfilePickerDialog::keyPressEvent(QKeyEvent* event) {
    if (event->key() == Qt::Key_Return || event->key() == Qt::Key_Enter) {
        Activate(selected);
        return;
    }
    QDialog::keyPressEvent(event);
}

void ProfilePickerDialog::RetranslateUI() {
    manage_button->setText(tr("Manage Saves"));
    close_button->setText(tr("Close"));
}

void ProfilePickerDialog::Rebuild() {
    const std::optional<Common::UUID> previous = SelectedProfile();

    while (QLayoutItem* item = tiles_layout->takeAt(0)) {
        if (QWidget* widget = item->widget(); widget != nullptr) {
            widget->deleteLater();
        }
        delete item;
    }

    profiles.clear();
    tiles.clear();
    selected = -1;

    auto& manager = system.GetProfileManager();
    for (std::size_t index = 0; index < manager.GetUserCount(); ++index) {
        const auto uuid = manager.GetUser(index);
        if (!uuid) {
            continue;
        }

        const int position = static_cast<int>(profiles.size());
        profiles.push_back(*uuid);

        auto* tile = new ProfileTile(NewUserDialog::GetIcon(*uuid), AccountName(manager, *uuid),
                                     tiles_widget);
        tile->on_click = [this, position] { Select(position); };
        tile->on_double_click = [this, position] { Activate(position); };
        tiles_layout->addWidget(tile);
        tiles.push_back(tile);
    }

    auto* add = new ProfileTile(PlusIcon(*this), tr("Add"), tiles_widget);
    add->on_click = [this, position = static_cast<int>(profiles.size())] { Select(position); };
    add->on_double_click = [this] { AddProfile(); };
    tiles_layout->addWidget(add);
    tiles.push_back(add);

    if (previous) {
        const auto it = std::ranges::find(profiles, *previous);
        if (it != profiles.end()) {
            Select(static_cast<int>(std::distance(profiles.begin(), it)));
            return;
        }
    }
    if (!profiles.empty()) {
        Select(0);
    }
    UpdateControls();
}

void ProfilePickerDialog::Select(int index) {
    selected = index;
    if (index >= 0 && index < static_cast<int>(profiles.size())) {
        manage_button->setEnabled(true);
    } else {
        manage_button->setEnabled(false);
    }

    for (size_t row = 0; row < tiles.size(); ++row) {
        tiles[row]->setStyleSheet(
            static_cast<int>(row) == index
                ? QStringLiteral("QFrame#profileTile { background: palette(highlight); "
                                 "border-radius: 8px; }")
                : QStringLiteral("QFrame#profileTile { background: transparent; "
                                 "border-radius: 8px; }"));
    }
}

void ProfilePickerDialog::Activate(int index) {
    if (index < 0 || index >= static_cast<int>(profiles.size())) {
        AddProfile();
        return;
    }
    Select(index);
    accept();
}

std::optional<Common::UUID> ProfilePickerDialog::SelectedProfile() const {
    if (selected < 0 || selected >= static_cast<int>(profiles.size())) {
        return std::nullopt;
    }
    return profiles[static_cast<size_t>(selected)];
}

void ProfilePickerDialog::AddProfile() {
    NewUserDialog dialog{*cloud, this};

    connect(&dialog, &NewUserDialog::userAdded, this, [this](User user) {
        auto& manager = system.GetProfileManager();

        if (!manager.UserExists(user.uuid)) {
            if (manager.CreateNewUser(user.uuid, user.username.toStdString()).IsError()) {
                QMessageBox::warning(this, tr("New profile"),
                                     tr("The profile could not be created."));
                return;
            }
            manager.WriteUserSaveFile();
            manager.ResetUserSaveFile();
        }

        QString error;
        if (!ProfileImages::Save(user.uuid, user.pixmap, &error)) {
            QMessageBox::warning(this, tr("Profile image"), error);
        }

        Rebuild();
    });

    dialog.exec();
}

void ProfilePickerDialog::ManageSaves() {
    const auto uuid = SelectedProfile();
    const auto save_dir = Common::FS::GetEdenPath(Common::FS::EdenPath::SaveDir);

    QString path = QString::fromStdString(Common::FS::PathToUTF8String(save_dir));
    if (uuid) {
        const std::string user_root =
            FileSys::SaveDataFactory::GetUserGameSaveDataRoot(uuid->AsU128(), false);
        path += QString::fromStdString(user_root);
    }

    if (!QFileInfo::exists(path)) {
        path = QString::fromStdString(Common::FS::PathToUTF8String(save_dir));
    }
    QDesktopServices::openUrl(QUrl::fromLocalFile(path));
}

void ProfilePickerDialog::UpdateControls() {
    manage_button->setEnabled(SelectedProfile().has_value());
}
