// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include "common/common_types.h"
#include "common/fs/path_util.h"
#include "common/logging.h"
#include "common/uuid.h"
#include "configuration/system/profile_avatar_dialog.h"
#include "core/cloud/avatar.h"
#include "core/cloud/host_factory.h"
#include "yuzu/configuration/cloud_provider_form.h"
#include "core/cloud/manager.h"
#include "core/constants.h"
#include "core/file_sys/content_archive.h"
#include "core/file_sys/nca_metadata.h"
#include "core/file_sys/romfs.h"
#include "core/hle/service/acc/profile_manager.h"
#include "core/hle/service/filesystem/filesystem.h"
#include "new_user_dialog.h"
#include "qt_common/icons.h"
#include "qt_common/qt_common.h"
#include "ui_new_user_dialog.h"

#include <QFileDialog>
#include <QMessageBox>
#include <cstring>

#include <QBuffer>
#include <QImage>
#include <QSignalBlocker>
#include <QTabBar>
#include <QStyle>
#include <fmt/format.h>
#include <qnamespace.h>
#include <qregularexpression.h>
#include <qvalidator.h>

namespace fs = std::filesystem;

QPixmap NewUserDialog::DefaultAvatar() {
    QPixmap icon;

    icon.fill(Qt::black);
    icon.loadFromData(Core::Constants::ACCOUNT_BACKUP_JPEG.data(),
                      static_cast<u32>(Core::Constants::ACCOUNT_BACKUP_JPEG.size()));

    return icon.scaled(64, 64, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
}

QString NewUserDialog::GetImagePath(const Common::UUID& uuid) {
    const auto path =
        Common::FS::GetEdenPath(Common::FS::EdenPath::NANDDir) /
        fmt::format("system/save/8000000000000010/su/avators/{}.jpg", uuid.FormattedString());
    return QString::fromStdString(Common::FS::PathToUTF8String(path));
}

QPixmap NewUserDialog::GetIcon(const Common::UUID& uuid) {
    QPixmap icon{GetImagePath(uuid)};

    if (!icon) {
        return DefaultAvatar();
    }

    return icon;
}

NewUserDialog::NewUserDialog(Common::UUID uuid, const std::string& username, const QString& title,
                             QWidget* parent)
    : QDialog(parent) {
    m_editing = true;
    setup(uuid, username, title);
}

NewUserDialog::NewUserDialog(QWidget* parent) : QDialog(parent) {
    setup(Common::UUID::MakeRandom(), "Eglantine", tr("New User"));
}

NewUserDialog::NewUserDialog(Core::Cloud::Manager& cloud_, QWidget* parent)
    : QDialog(parent), cloud{&cloud_} {
    setup(Common::UUID::MakeRandom(), "Eglantine", tr("New User"));
}

void NewUserDialog::setup(Common::UUID uuid, const std::string& username, const QString& title) {
    ui = new Ui::NewUserDialog;
    ui->setupUi(this);

    setWindowTitle(title);

    ui->modeTabs->addTab(tr("Local profile"));
    ui->modeTabs->addTab(tr("Cloud shared profile"));
    ui->modeTabs->setExpanding(false);

    // Editing an existing account never changes where it lives.
    if (m_editing) {
        ui->modeTabs->hide();
        ui->cloudSection->hide();
    }

    m_scene = new QGraphicsScene;
    ui->image->setScene(m_scene);

    // setup

    // Byte reversing here is incredibly wack, but basically the way I've implemented it
    // is such that when you view it, it will match the folder name always.
    // TODO: Add UUID changing
    if (!m_editing) {
        ui->uuid->setText(QString::fromStdString(uuid.RawString()).toUpper());
    } else {
        QByteArray bytes = QByteArray::fromHex(QString::fromStdString(uuid.RawString()).toLatin1());
        std::reverse(bytes.begin(), bytes.end());
        QString txt = QString::fromLatin1(bytes.toHex().toUpper());

        ui->uuid->setText(txt);
        ui->uuid->setReadOnly(true);
    }

    ui->generate->setDisabled(m_editing);

    ui->username->setText(QString::fromStdString(username));

    setImage(GetIcon(uuid));
    updateRevertButton();

    // 20 characters to match the lobby nickname limit; verifyUser() also holds the name to the
    // 32 byte profile field, because a character can take more than one byte
    QRegularExpressionValidator* username_validator =
        new QRegularExpressionValidator(QRegularExpression(QStringLiteral(".{1,20}")), this);
    ui->username->setValidator(username_validator);

    QRegularExpressionValidator* uuid_validator = new QRegularExpressionValidator(
        QRegularExpression(QStringLiteral("[0-9a-fA-F]{32}")), this);
    ui->uuid->setValidator(uuid_validator);

    verifyUser();

    // Connections
    connect(ui->uuid, &QLineEdit::textEdited, this, &::NewUserDialog::verifyUser);
    connect(ui->username, &QLineEdit::textEdited, this, &::NewUserDialog::verifyUser);

    connect(ui->revert, &QAbstractButton::clicked, this, &NewUserDialog::revertImage);
    connect(ui->selectImage, &QAbstractButton::clicked, this, &NewUserDialog::selectImage);
    connect(ui->setAvatar, &QAbstractButton::clicked, this, &NewUserDialog::setAvatar);
    connect(ui->generate, &QAbstractButton::clicked, this, &NewUserDialog::generateUUID);

    connect(this, &NewUserDialog::isDefaultAvatarChanged, this, &NewUserDialog::updateRevertButton);
    connect(this, &QDialog::accepted, this, &NewUserDialog::dispatchUser);

    provider = new CloudProviderForm(this);
    ui->cloudLayout->addWidget(provider);
    connect(provider, &CloudProviderForm::Changed, this, [this] { UpdateCloudState(); });
    connect(ui->username, &QLineEdit::textEdited, this, [this] { UpdateCloudState(); });
    connect(ui->modeTabs, &QTabBar::currentChanged, this, [this] {
        UpdateCloudState();
        ScheduleAdjustSize();
    });
    UpdateCloudState();
    ScheduleAdjustSize();

    // dialog
    avatar_dialog = new ProfileAvatarDialog(this);
}

NewUserDialog::~NewUserDialog() {
    delete ui;
}

bool NewUserDialog::isDefaultAvatar() const {
    return m_isDefaultAvatar;
}

void NewUserDialog::setIsDefaultAvatar(bool newIsDefaultAvatar) {
    if (m_isDefaultAvatar == newIsDefaultAvatar)
        return;
    m_isDefaultAvatar = newIsDefaultAvatar;
    emit isDefaultAvatarChanged(m_isDefaultAvatar);
}

void NewUserDialog::selectImage() {
    const auto file = QFileDialog::getOpenFileName(this, tr("Select User Image"), QString(),
                                                   tr("Image Formats (*.jpg *.jpeg *.png *.bmp)"));
    if (file.isEmpty()) {
        return;
    }

    // Profile image must be 256x256
    QPixmap image(file);
    if (image.width() != 256 || image.height() != 256) {
        image = image.scaled(256, 256, Qt::KeepAspectRatioByExpanding, Qt::SmoothTransformation);
    }

    setImage(image.scaled(256, 256, Qt::KeepAspectRatioByExpanding, Qt::SmoothTransformation));
    setIsDefaultAvatar(false);
}

void NewUserDialog::setAvatar() {
    if (!avatar_dialog->AreImagesLoaded()) {
        if (!LoadAvatarData()) {
            return;
        }
    }
    if (avatar_dialog->exec() == QDialog::Accepted) {
        setImage(avatar_dialog->GetSelectedAvatar());
        setIsDefaultAvatar(false);
    }
}

bool NewUserDialog::LoadAvatarData() {
    constexpr u64 AvatarImageDataId = 0x010000000000080AULL;

    // Attempt to load avatar data archive from installed firmware
    auto* bis_system = QtCommon::system->GetFileSystemController().GetSystemNANDContents();
    if (!bis_system) {
        QMessageBox::warning(this, tr("No firmware available"),
                             tr("Please install the firmware to use firmware avatars."));
        return false;
    }
    const auto nca = bis_system->GetEntry(AvatarImageDataId, FileSys::ContentRecordType::Data);
    if (!nca) {
        QMessageBox::warning(this, tr("Error loading archive"),
                             tr("Archive is not available. Please install/reinstall firmware."));
        return false;
    }
    const auto romfs = nca->GetRomFS();
    if (!romfs) {
        QMessageBox::warning(
            this, tr("Error loading archive"),
            tr("Could not locate RomFS. Your file or decryption keys may be corrupted."));
        return false;
    }
    const auto extracted = FileSys::ExtractRomFS(romfs);
    if (!extracted) {
        QMessageBox::warning(
            this, tr("Error extracting archive"),
            tr("Could not extract RomFS. Your file or decryption keys may be corrupted."));
        return false;
    }
    const auto chara_dir = extracted->GetSubdirectory("chara");
    if (!chara_dir) {
        QMessageBox::warning(this, tr("Error finding image directory"),
                             tr("Failed to find image directory in the archive."));
        return false;
    }

    QVector<QPixmap> images;
    for (const auto& item : chara_dir->GetFiles()) {
        if (item->GetExtension() != "szs") {
            continue;
        }

        auto image_data = DecompressYaz0(item);
        if (image_data.empty()) {
            continue;
        }
        QImage image(reinterpret_cast<const uchar*>(image_data.data()), 256, 256,
                     QImage::Format_RGBA8888);
        images.append(QPixmap::fromImage(image));
    }

    if (images.isEmpty()) {
        QMessageBox::warning(this, tr("No images found"),
                             tr("No avatar images were found in the archive."));
        return false;
    }

    // Load the image data into the dialog
    avatar_dialog->LoadImages(images);
    return true;
}

std::vector<uint8_t> NewUserDialog::DecompressYaz0(const FileSys::VirtualFile& file) {
    if (!file) {
        throw std::invalid_argument("Null file pointer passed to DecompressYaz0");
    }

    uint32_t magic{};
    file->ReadObject(&magic, 0);
    if (magic != Common::MakeMagic('Y', 'a', 'z', '0')) {
        return std::vector<uint8_t>();
    }

    uint32_t decoded_length{};
    file->ReadObject(&decoded_length, 4);
    decoded_length = Common::swap32(decoded_length);

    std::size_t input_size = file->GetSize() - 16;
    std::vector<uint8_t> input(input_size);
    file->ReadBytes(input.data(), input_size, 16);

    uint32_t input_offset{};
    uint32_t output_offset{};
    std::vector<uint8_t> output(decoded_length);

    uint16_t mask{};
    uint8_t header{};

    while (output_offset < decoded_length) {
        if ((mask >>= 1) == 0) {
            header = input[input_offset++];
            mask = 0x80;
        }

        if ((header & mask) != 0) {
            if (output_offset == output.size()) {
                break;
            }
            output[output_offset++] = input[input_offset++];
        } else {
            uint8_t byte1 = input[input_offset++];
            uint8_t byte2 = input[input_offset++];

            uint32_t dist = ((byte1 & 0xF) << 8) | byte2;
            uint32_t position = output_offset - (dist + 1);

            uint32_t length = byte1 >> 4;
            if (length == 0) {
                length = static_cast<uint32_t>(input[input_offset++]) + 0x12;
            } else {
                length += 2;
            }

            uint32_t gap = output_offset - position;
            uint32_t non_overlapping_length = length;

            if (non_overlapping_length > gap) {
                non_overlapping_length = gap;
            }

            std::memcpy(&output[output_offset], &output[position], non_overlapping_length);
            output_offset += non_overlapping_length;
            position += non_overlapping_length;
            length -= non_overlapping_length;

            while (length-- > 0) {
                output[output_offset++] = output[position++];
            }
        }
    }

    return output;
}

void NewUserDialog::setImage(const QPixmap& pixmap) {
    // Keep the picture at its own size; only the preview is small.
    m_pixmap = pixmap;
    m_scene->clear();
    m_scene->addPixmap(pixmap.scaled(64, 64, Qt::IgnoreAspectRatio, Qt::SmoothTransformation));
}

void NewUserDialog::revertImage() {
    setImage(DefaultAvatar());
    setIsDefaultAvatar(true);
}

void NewUserDialog::updateRevertButton() {
    if (isDefaultAvatar()) {
        ui->revert->setIcon(QIcon{});
    } else {
        QStyle* style = parentWidget()->style();
        QIcon icon(style->standardIcon(QStyle::SP_LineEditClearButton));
        ui->revert->setIcon(icon);
    }
}

void NewUserDialog::generateUUID() {
    Common::UUID uuid = Common::UUID::MakeRandom();
    ui->uuid->setText(QString::fromStdString(uuid.RawString()).toUpper());
}

void NewUserDialog::verifyUser() {
    auto* ok_button = ui->buttonBox->button(QDialogButtonBox::Ok);
    if (IsCloudMode()) {
        ok_button->setEnabled(cloud_ready);
        // The local checks do not apply here; a green tick next to an empty field lies.
        ui->uuidVerified->clear();
        ui->usernameVerified->clear();
        return;
    }

    const QPixmap checked = QtCommon::Icons::Pixmap(QStringLiteral("checked"), 16);
    const QPixmap failed = QtCommon::Icons::Pixmap(QStringLiteral("failed"), 16);

    const bool uuid_good = ui->uuid->hasAcceptableInput();
    const bool username_shape_good = ui->username->hasAcceptableInput();
    // The name is stored in a fixed 32 byte field, and one character is not always one byte
    const bool username_fits = static_cast<std::size_t>(ui->username->text().toUtf8().size()) <=
                               Service::Account::profile_username_size;
    const bool username_good = username_shape_good && username_fits;

    ok_button->setEnabled(username_good && uuid_good);

    if (uuid_good) {
        ui->uuidVerified->setPixmap(checked);
        ui->uuidVerified->setToolTip(tr("All Good", "Tooltip"));
    } else {
        ui->uuidVerified->setPixmap(failed);
        ui->uuidVerified->setToolTip(tr("Must be 32 hex characters (0-9, a-f)", "Tooltip"));
    }

    if (username_good) {
        ui->usernameVerified->setPixmap(checked);
        ui->usernameVerified->setToolTip(tr("All Good", "Tooltip"));
    } else {
        ui->usernameVerified->setPixmap(failed);
        ui->usernameVerified->setToolTip(
            username_shape_good
                ? tr("Too long: the profile field holds 32 bytes, use fewer or shorter characters",
                     "Tooltip")
                : tr("Must be between 1 and 20 characters", "Tooltip"));
    }
}

// TODO: Move UUID
void NewUserDialog::dispatchUser() {
    User user{};
    if (forced_uuid) {
        user.username = forced_name;
        user.uuid = *forced_uuid;
        user.pixmap = m_pixmap;
        emit userAdded(user);
        return;
    }

    QByteArray bytes = QByteArray::fromHex(ui->uuid->text().toLatin1());

    // convert to 16 u8's
    std::array<u8, 16> uuid_arr;
    std::copy_n(reinterpret_cast<const u8*>(bytes.constData()), 16, uuid_arr.begin());

    if (!m_editing) {
        std::ranges::reverse(uuid_arr);
    }

    user.username = ui->username->text();
    user.uuid = Common::UUID(uuid_arr);
    user.pixmap = m_pixmap;

    emit userAdded(user);
}

namespace {
/// The dialog shows UUIDs byte-reversed so the text matches the save folder name on disk.
QString ReversedUuidText(std::string_view raw) {
    QByteArray bytes = QByteArray::fromHex(QByteArray::fromStdString(std::string{raw}).toLower());
    std::reverse(bytes.begin(), bytes.end());
    return QString::fromLatin1(bytes.toHex().toUpper());
}
} // Anonymous namespace

bool NewUserDialog::IsCloudMode() const {
    return !m_editing && cloud != nullptr && ui->modeTabs->currentIndex() == 1;
}


void NewUserDialog::UpdateCloudState() {
    if (m_editing || cloud == nullptr) {
        verifyUser();
        return;
    }

    ui->cloudSection->setVisible(IsCloudMode());

    if (provider != nullptr && static_cast<int>(provider->Kind()) != last_provider) {
        last_provider = static_cast<int>(provider->Kind());
        ScheduleAdjustSize();
    }

    if (!IsCloudMode()) {
        // A plain profile on this PC.
        SetImageControlsEnabled(true);
        pending_account_uuid.reset();
        forced_uuid.reset();
        cloud_ready = true;
        ui->username->setReadOnly(false);
        // A UUID taken from a folder belongs to that folder, never to a local profile.
        if (ui->uuid->isReadOnly()) {
            generateUUID();
        }
        ui->uuid->setReadOnly(false);
        ui->generate->setEnabled(true);
        ui->label_3->setText(tr("UUID must be 32 hex characters (0-9, A-F)"));
        verifyUser();
        return;
    }

    QString reason;
    const QString folder = provider->FolderPath();
    if (!provider->IsReady(&reason)) {
        pending_account_uuid.reset();
        forced_uuid.reset();
        cloud_ready = false;
        SetImageControlsEnabled(true);
        ui->uuid->setReadOnly(true);
        ui->generate->setEnabled(false);
        {
            const QSignalBlocker blocker{ui->uuid};
            ui->uuid->clear();
        }
        ui->label_3->setText(tr("Shared profile: the ID belongs to the profile, not to this device."));
        provider->SetStatus(reason);
        verifyUser();
        return;
    }

    if (!provider->IsLocalFolder()) {
        forced_uuid.reset();
        ui->uuid->setReadOnly(true);
        ui->generate->setEnabled(false);
        ui->label_3->setText(tr("Shared profile: this ID belongs to the profile in the provider."));
        SetImageControlsEnabled(true);

        if (!pending_account_uuid) {
            pending_account_uuid = Core::Cloud::NewId();
        }
        {
            const QSignalBlocker blocker{ui->uuid};
            ui->uuid->setText(ReversedUuidText(*pending_account_uuid));
        }

        const QString name = ui->username->text().trimmed();
        cloud_ready = !name.isEmpty() && name.toUtf8().size() <= 32;
        if (!Core::Cloud::ProviderIsAvailable(provider->Kind())) {
            provider->SetStatus(
                tr("%1 is not wired to the sync engine yet. Pressing OK keeps the connection "
                   "details, but the profile cannot sync.")
                    .arg(QString::fromUtf8(Core::Cloud::ProviderDisplayName(provider->Kind()))));
        } else {
            provider->SetStatus(
                tr("OK connects to %1 and creates the profile there, or joins it if the folder "
                   "already holds one.")
                    .arg(QString::fromStdString(provider->Config().url)));
        }
        verifyUser();
        return;
    }

    const fs::path root = Core::Cloud::PathFromUtf8(folder.toStdString());
    std::error_code ec;
    if (!fs::is_directory(root, ec)) {
        provider->SetStatus(tr("That folder does not exist."));
        ui->username->setReadOnly(false);
        cloud_ready = false;
        verifyUser();
        return;
    }

    Core::Cloud::Profile profile{};
    const Core::Cloud::Status status = cloud->ReadProfileAt(root, profile);

    // The account id must be the same on every PC, so it is never typed here.
    ui->uuid->setReadOnly(true);
    ui->generate->setEnabled(false);

    if (status) {
        ui->username->setText(QString::fromStdString(profile.name));
        ui->username->setReadOnly(true);
        ui->uuid->setText(ReversedUuidText(profile.account_uuid));
        ui->label_3->setText(
            tr("Shared profile: the ID comes from the folder so every PC uses the same saves."));
        provider->SetStatus(
            tr("This folder already holds the shared profile \"%1\". You will join it.")
                .arg(QString::fromStdString(profile.name)));
        // The picture belongs to the profile, not to this PC.
        if (const auto avatar = Core::Cloud::LoadProfileAvatar(root); avatar) {
            const QImage image = QImage::fromData(avatar->data(), static_cast<int>(avatar->size()));
            if (!image.isNull()) {
                setImage(QPixmap::fromImage(image).scaled(64, 64, Qt::IgnoreAspectRatio,
                                                          Qt::SmoothTransformation));
            }
        }
        pending_account_uuid.reset();
        cloud_ready = true;
        // The picture belongs to the profile; only its creator replaces it.
        SetImageControlsEnabled(false);
    } else if (status.error == Core::Cloud::Error::NotFound) {
        SetImageControlsEnabled(true);
        if (!pending_account_uuid) {
            pending_account_uuid = Core::Cloud::NewId();
        }
        ui->username->setReadOnly(false);
        ui->uuid->setText(ReversedUuidText(*pending_account_uuid));
        ui->label_3->setText(
            tr("Shared profile: this ID will be stored in the folder for every PC to use."));
        provider->SetStatus(tr("A new shared profile will be created in this folder. Friends join "
                               "it by picking the same folder."));
        const QString name = ui->username->text().trimmed();
        cloud_ready = !name.isEmpty() && name.toUtf8().size() <= 32;
    } else {
        provider->SetStatus(QString::fromStdString(status.message));
        cloud_ready = false;
        SetImageControlsEnabled(true);
    }

    verifyUser();
}

void NewUserDialog::ScheduleAdjustSize() {
    // The layout is only final after this signal returns, so size on the next loop turn. The
    // minimum follows the visible provider page, so a page can never be squeezed out of view.
    QMetaObject::invokeMethod(
        this,
        [this] {
            setMinimumSize(QSize{0, 0});
            layout()->activate();
            setMinimumSize(layout()->minimumSize());
            adjustSize();
        },
        Qt::QueuedConnection);
}

void NewUserDialog::SetImageControlsEnabled(bool enabled) {
    ui->selectImage->setEnabled(enabled);
    ui->setAvatar->setEnabled(enabled);
    ui->revert->setEnabled(enabled);
}

bool NewUserDialog::ApplyRemoteProfile(const Core::Cloud::ProviderConfig& config) {
    std::error_code ec;
    const fs::path known_hosts =
        Common::FS::GetEdenPath(Common::FS::EdenPath::ConfigDir) / "cloud" / "known_hosts";
    fs::create_directories(known_hosts.parent_path(), ec);

    std::string error;
    Core::Cloud::OpenedHost opened;
    const Core::Cloud::Status connected =
        Core::Cloud::OpenHost(config, known_hosts, opened, error);
    if (!connected) {
        QMessageBox::warning(this, tr("Cloud shared profile"),
                             tr("Cannot connect to %1.\n\n%2")
                                 .arg(QString::fromStdString(config.url))
                                 .arg(QString::fromStdString(connected.message)));
        return false;
    }

    Core::Cloud::Profile profile{};
    const Core::Cloud::Status read = cloud->ReadProfileAt(*opened.host, opened.base, profile);

    bool create = false;
    std::string name;
    if (read) {
        const auto answer = QMessageBox::question(
            this, tr("Join shared profile"),
            tr("This place already holds the shared profile \"%1\". Join it?")
                .arg(QString::fromStdString(profile.name)));
        if (answer != QMessageBox::Yes) {
            return false;
        }
        name = profile.name;
    } else if (read.error == Core::Cloud::Error::NotFound) {
        create = true;
        name = ui->username->text().trimmed().toStdString();
        if (name.empty()) {
            QMessageBox::warning(this, tr("Cloud shared profile"),
                                 tr("Give the profile a name first."));
            return false;
        }
    } else {
        QMessageBox::warning(this, tr("Cloud shared profile"),
                             QString::fromStdString(read.message));
        return false;
    }

    Core::Cloud::CloudProfileLink link{};
    const Core::Cloud::Status added = cloud->AddProfile(
        *opened.host, opened.base, create, name, link,
        pending_account_uuid ? *pending_account_uuid : std::string{}, config);
    if (!added) {
        QMessageBox::warning(this, tr("Cloud shared profile"),
                             QString::fromStdString(added.message));
        return false;
    }

    // The picture travels with the profile.
    if (create && !isDefaultAvatar()) {
        QByteArray encoded;
        QBuffer buffer{&encoded};
        buffer.open(QIODevice::WriteOnly);
        if (m_pixmap.save(&buffer, "JPEG", 100)) {
            const auto* bytes = reinterpret_cast<const u8*>(encoded.constData());
            const std::span<const u8> avatar_bytes{bytes, static_cast<size_t>(encoded.size())};
            if (const Core::Cloud::Status uploaded =
                    opened.host->Upload(Core::Cloud::JoinPath(opened.base, "avatar.jpg"),
                                        avatar_bytes);
                !uploaded) {
                LOG_WARNING(Frontend, "cloud: cannot upload the profile picture: {}",
                            uploaded.message);
            }
        }
    } else if (!create) {
        std::vector<u8> picture;
        if (opened.host->Download(Core::Cloud::JoinPath(opened.base, "avatar.jpg"), picture)) {
            const QImage image = QImage::fromData(picture.data(),
                                                  static_cast<int>(picture.size()));
            if (!image.isNull()) {
                setImage(QPixmap::fromImage(image).scaled(64, 64, Qt::IgnoreAspectRatio,
                                                          Qt::SmoothTransformation));
            }
        }
    }

    forced_uuid = Common::UUID{link.account_uuid};
    forced_name = QString::fromStdString(link.name);
    return true;
}

bool NewUserDialog::ApplyCloudProfile() {
    if (cloud == nullptr) {
        return false;
    }

    const Core::Cloud::ProviderConfig config = provider->Config();

    if (!Core::Cloud::ProviderIsAvailable(config.kind)) {
        const QString name = ui->username->text().trimmed();
        if (name.isEmpty()) {
            QMessageBox::warning(this, tr("Cloud shared profile"),
                                 tr("Give the profile a name first."));
            return false;
        }

        const auto answer = QMessageBox::question(
            this, tr("Cloud shared profile"),
            tr("%1 is not wired to the sync engine yet, so this profile's saves stay on this device "
               "for now. Create it anyway?")
                .arg(QString::fromUtf8(Core::Cloud::ProviderDisplayName(config.kind))));
        if (answer != QMessageBox::Yes) {
            return false;
        }

        Core::Cloud::CloudProfileLink link{};
        const Core::Cloud::Status added = cloud->AddProviderLink(
            config, name.toStdString(), link,
            pending_account_uuid ? *pending_account_uuid : std::string{});
        if (!added) {
            QMessageBox::warning(this, tr("Cloud shared profile"),
                                 QString::fromStdString(added.message));
            return false;
        }

        forced_uuid = Common::UUID{link.account_uuid};
        forced_name = QString::fromStdString(link.name);
        return true;
    }

    if (!config.IsLocal()) {
        return ApplyRemoteProfile(config);
    }

    const fs::path root = Core::Cloud::PathFromUtf8(config.path);

    Core::Cloud::Profile profile{};
    const Core::Cloud::Status existing = cloud->ReadProfileAt(root, profile);

    bool create = false;
    std::string name;
    if (existing) {
        name = profile.name;
    } else if (existing.error == Core::Cloud::Error::NotFound) {
        create = true;
        name = ui->username->text().trimmed().toStdString();
    } else {
        QMessageBox::warning(this, tr("Cloud shared profile"),
                             QString::fromStdString(existing.message));
        return false;
    }

    Core::Cloud::CloudProfileLink link{};
    const Core::Cloud::Status added = cloud->AddProfile(
        root, create, name, link, create && pending_account_uuid ? *pending_account_uuid
                                                                : std::string{},
        config);
    if (!added) {
        QMessageBox::warning(this, tr("Cloud shared profile"),
                             QString::fromStdString(added.message));
        return false;
    }

    // Only the profile's creator writes its picture; joining never replaces it.
    if (create && !isDefaultAvatar()) {
        QByteArray encoded;
        QBuffer buffer{&encoded};
        buffer.open(QIODevice::WriteOnly);
        if (m_pixmap.save(&buffer, "JPEG", 100)) {
            std::vector<u8> bytes(static_cast<size_t>(encoded.size()));
            std::memcpy(bytes.data(), encoded.constData(), bytes.size());
            if (!Core::Cloud::SaveProfileAvatar(root, bytes)) {
                LOG_WARNING(Frontend, "cloud: cannot write the profile picture to {}",
                            Core::Cloud::PathToUtf8(root));
            }
        }
    }

    if (link.account_uuid.size() != 32) {
        QMessageBox::warning(this, tr("Cloud shared profile"),
                             tr("The profile has no usable account id."));
        return false;
    }

    const Common::UUID uuid{link.account_uuid};
    if (uuid.IsInvalid()) {
        QMessageBox::warning(this, tr("Cloud shared profile"),
                             tr("The profile has no usable account id."));
        return false;
    }

    forced_uuid = uuid;
    forced_name = QString::fromStdString(link.name);
    return true;
}

void NewUserDialog::accept() {
    if (IsCloudMode() && !ApplyCloudProfile()) {
        return;
    }
    QDialog::accept();
}
