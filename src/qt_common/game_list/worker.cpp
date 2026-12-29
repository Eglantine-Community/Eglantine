// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <algorithm>
#include <chrono>
#include <filesystem>
#include <limits>
#include <memory>
#include <optional>
#include <set>
#include <string>
#include <utility>
#include <vector>

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSettings>
#include <QSet>

#include "common/fs/file.h"
#include "common/fs/fs.h"
#include "common/fs/fs_util.h"
#include "common/fs/path_util.h"
#include "common/settings.h"
#include "core/core.h"
#include "core/crypto/key_manager.h"
#include "core/file_sys/card_image.h"
#include "core/file_sys/common_funcs.h"
#include "core/file_sys/content_archive.h"
#include "core/file_sys/control_metadata.h"
#include "core/file_sys/fs_filesystem.h"
#include "core/file_sys/nca_metadata.h"
#include "core/file_sys/patch_manager.h"
#include "core/file_sys/registered_cache.h"
#include "core/file_sys/submission_package.h"
#include "core/file_sys/vfs/vfs_offset.h"
#include "core/loader/loader.h"
#include "core/loader/nx.h"

#include "qt_common/config/uisettings.h"
#include "qt_common/qt_common.h"
#include "qt_common/util/game.h"

#include "qt_common/game_list/game_list_p.h"

#include "qt_common/game_list/discovery.h"
#include "qt_common/game_list/model.h"
#include "qt_common/game_list/scan_fingerprint.h"
#include "qt_common/game_list/worker.h"

namespace {

namespace Scan = GameListScanCache;
namespace fs = std::filesystem;

struct PendingRow {
    explicit PendingRow(QList<QStandardItem*> row) : items{std::move(row)} {}
    PendingRow(const PendingRow&) = delete;
    QList<QStandardItem*> items;
    ~PendingRow() {
        qDeleteAll(items);
    }
    QList<QStandardItem*> Release() {
        return std::exchange(items, {});
    }
};

QString GetGameListCachedObject(const std::string& filename, const std::string& ext,
                                const std::function<QString()>& generator) {
    if (!UISettings::values.cache_game_list || filename == "0000000000000000") {
        return generator();
    }

    const auto path =
        Common::FS::PathToUTF8String(Common::FS::GetEdenPath(Common::FS::EdenPath::CacheDir) /
                                     "game_list" / fmt::format("{}.{}", filename, ext));

    void(Common::FS::CreateParentDirs(path));

    if (!Common::FS::Exists(path)) {
        const auto str = generator();

        QFile file{QString::fromStdString(path)};
        if (file.open(QFile::WriteOnly)) {
            file.write(str.toUtf8());
        }

        return str;
    }

    QFile file{QString::fromStdString(path)};
    if (file.open(QFile::ReadOnly)) {
        return QString::fromUtf8(file.readAll());
    }

    return generator();
}

void StoreGameListCachedText(const std::string& filename, const std::string& ext,
                             const QString& value) {
    if (!UISettings::values.cache_game_list || filename == "0000000000000000") {
        return;
    }
    const auto path =
        Common::FS::PathToUTF8String(Common::FS::GetEdenPath(Common::FS::EdenPath::CacheDir) /
                                     "game_list" / fmt::format("{}.{}", filename, ext));
    void(Common::FS::CreateParentDirs(path));
    QFile file{QString::fromStdString(path)};
    if (file.open(QFile::WriteOnly)) {
        file.write(value.toUtf8());
    }
}

void StoreGameListCachedRow(const Scan::Row& row) {
    if (!UISettings::values.cache_game_list || row.program_id == 0) {
        return;
    }
    const auto id = fmt::format("{:016X}", row.program_id);
    StoreGameListCachedText(id, "pv.txt", row.patches);
    StoreGameListCachedText(id, "switch2.txt",
                            row.switch2 ? QStringLiteral("1") : QStringLiteral("0"));
    const auto game_list_dir =
        Common::FS::GetEdenPath(Common::FS::EdenPath::CacheDir) / "game_list";
    const auto jpeg_path =
        Common::FS::PathToUTF8String(game_list_dir / fmt::format("{}.jpeg", id));
    void(Common::FS::CreateParentDirs(jpeg_path));
    QFile icon_file{QString::fromStdString(jpeg_path)};
    if (icon_file.open(QFile::WriteOnly)) {
        icon_file.write(row.icon);
    }
    const auto app_path =
        Common::FS::PathToUTF8String(game_list_dir / fmt::format("{}.appname.txt", id));
    QFile app_file{QString::fromStdString(app_path)};
    if (app_file.open(QFile::WriteOnly)) {
        app_file.write(row.name.toUtf8());
    }
}

bool HasSupportedFileExtension(const std::string& file_name) {
    const QFileInfo file = QFileInfo(QString::fromStdString(file_name));
    return QtCommon::supported_file_extensions.contains(file.suffix(), Qt::CaseInsensitive);
}

bool IsExtractedNCAMain(const std::string& file_name) {
    return QFileInfo(QString::fromStdString(file_name)).fileName() == QStringLiteral("main");
}

QString FormatGameName(const std::string& physical_name) {
    const QString physical_name_as_qstring = QString::fromStdString(physical_name);
    const QFileInfo file_info(physical_name_as_qstring);

    if (IsExtractedNCAMain(physical_name)) {
        return file_info.dir().path();
    }

    return physical_name_as_qstring;
}

QString LooseExeFSName(const std::string& physical_name) {
    QDir dir = QFileInfo(QString::fromStdString(physical_name)).dir();
    if (dir.dirName().compare(QStringLiteral("exefs"), Qt::CaseInsensitive) != 0 || !dir.cdUp()) {
        return {};
    }

    const auto is_storage_level = [](const QString& name) {
        if (name.compare(QStringLiteral("base"), Qt::CaseInsensitive) == 0 ||
            name.compare(QStringLiteral("update"), Qt::CaseInsensitive) == 0 ||
            name.compare(QStringLiteral("updates"), Qt::CaseInsensitive) == 0 ||
            name.compare(QStringLiteral("program"), Qt::CaseInsensitive) == 0) {
            return true;
        }
        return !name.isEmpty() &&
               std::all_of(name.cbegin(), name.cend(), [](QChar c) {
                   return c.isDigit() || (c >= QLatin1Char('a') && c <= QLatin1Char('f')) ||
                          (c >= QLatin1Char('A') && c <= QLatin1Char('F'));
               });
    };

    bool is_update = false;
    while (is_storage_level(dir.dirName())) {
        if (dir.dirName().compare(QStringLiteral("update"), Qt::CaseInsensitive) == 0 ||
            dir.dirName().compare(QStringLiteral("updates"), Qt::CaseInsensitive) == 0) {
            is_update = true;
        }
        if (!dir.cdUp()) {
            return {};
        }
    }

    const QString name = dir.dirName();
    if (name.isEmpty()) {
        return {};
    }
    if (is_update && !name.contains(QStringLiteral("update"), Qt::CaseInsensitive)) {
        return QObject::tr("%1 (update)").arg(name);
    }
    return name;
}

QString FormatPatchNameVersions(const FileSys::PatchManager& patch_manager,
                                Loader::AppLoader& loader, bool updatable = true) {
    QString out;
    FileSys::VirtualFile update_raw;
    loader.ReadUpdateRaw(update_raw);
    for (const auto& patch : patch_manager.GetPatches(update_raw)) {
        const bool is_update = patch.name == "Update";
        if (!updatable && is_update) {
            continue;
        }

        const QString type =
            QString::fromStdString(patch.enabled ? patch.name : "[D] " + patch.name);

        if (patch.version.empty()) {
            out.append(QStringLiteral("%1\n").arg(type));
        } else {
            auto ver = patch.version;

            if (is_update && ver == "PACKED") {
                ver = Loader::GetFileTypeString(loader.GetFileType());
            }

            out.append(QStringLiteral("%1 (%2)\n").arg(type, QString::fromStdString(ver)));
        }
    }

    out.chop(1);
    return out;
}

GameListPatchInfo FinishPatchInfo(Loader::AppLoader& loader, const FileSys::PatchManager& patch,
                                  const FileSys::NACP* nacp, QString patch_versions) {
    const auto file_type = loader.GetFileType();
    if ((file_type == Loader::FileType::NUP ||
         (file_type == Loader::FileType::NX && !loader.IsRomFSUpdatable())) && nacp) {
        const std::string version_string = nacp->GetVersionString();
        if (!version_string.empty()) {
            if (!patch_versions.isEmpty()) {
                patch_versions += QLatin1Char('\n');
            }
            patch_versions += QStringLiteral("Update (%1)").arg(
                QString::fromStdString(version_string));
        }
    }

    QString version = nacp ? QString::fromStdString(nacp->GetVersionString()) : QString{};
    static const QRegularExpression update_regex{QStringLiteral(R"(^Update \(([^)]+)\))")};
    for (const QString& line : patch_versions.split(QLatin1Char('\n'))) {
        if (const auto match = update_regex.match(line); match.hasMatch()) {
            version = match.captured(1);
            break;
        }
    }
    return {std::move(patch_versions), std::move(version)};
}

GameListPatchInfo ReadPatchInfo(Loader::AppLoader& loader, const FileSys::PatchManager& patch,
                                const FileSys::NACP* nacp) {
    QString patch_versions = GetGameListCachedObject(
        fmt::format("{:016X}", patch.GetTitleID()), "pv.txt", [&patch, &loader] {
            return FormatPatchNameVersions(patch, loader, loader.IsRomFSUpdatable());
        });
    return FinishPatchInfo(loader, patch, nacp, std::move(patch_versions));
}

GameListPatchInfo ReadFreshPatchInfo(Loader::AppLoader& loader, const FileSys::PatchManager& patch,
                                     const FileSys::NACP* nacp) {
    auto patch_versions = FormatPatchNameVersions(patch, loader, loader.IsRomFSUpdatable());
    auto info = FinishPatchInfo(loader, patch, nacp, std::move(patch_versions));
    StoreGameListCachedText(fmt::format("{:016X}", patch.GetTitleID()), "pv.txt", info.add_ons);
    return info;
}

QString AbsoluteScanPath(const QString& path) {
    return QDir::cleanPath(QFileInfo{path}.absoluteFilePath());
}

std::optional<GameListItemType> InstalledType(const QString& path) {
    if (path == QStringLiteral("SDMC")) {
        return GameListItemType::SdmcDir;
    }
    if (path == QStringLiteral("UserNAND")) {
        return GameListItemType::UserNandDir;
    }
    if (path == QStringLiteral("SysNAND")) {
        return GameListItemType::SysNandDir;
    }
    return std::nullopt;
}

QByteArray ScanContext() {
    using Common::FS::EdenPath;
    const auto& settings = Settings::values;
    GameListScanVerify::ContextInputs inputs{
        .language = static_cast<u32>(settings.language_index.GetValue(true)),
        .region = static_cast<u32>(settings.region_index.GetValue(true)),
        .locale = UISettings::values.language.GetValue(),
        .use_dev_keys = settings.use_dev_keys.GetValue(),
        .external_content_from_folders = settings.ext_content_from_game_dirs.GetValue(),
        .nand_dir = Scan::ToString(Common::FS::GetEdenPath(EdenPath::NANDDir)),
        .sdmc_dir = Scan::ToString(Common::FS::GetEdenPath(EdenPath::SDMCDir)),
        .load_dir = Scan::ToString(Common::FS::GetEdenPath(EdenPath::LoadDir)),
        .external_content_dirs = {},
        .keys = {},
    };
    for (const auto& directory : settings.external_content_dirs) {
        inputs.external_content_dirs.append(QString::fromStdString(directory));
    }
    const auto keys = Common::FS::GetEdenPath(EdenPath::KeysDir);
    for (const auto* name : {"prod.keys", "prod.keys_autogenerated", "dev.keys",
                             "dev.keys_autogenerated", "title.keys", "title.keys_autogenerated",
                             "console.keys", "console.keys_autogenerated", "key_retail.bin"}) {
        const auto key_path = Scan::ToString(keys / name);
        inputs.keys.append({key_path, Scan::ReadStamp(key_path)});
    }
    return GameListScanVerify::FingerprintContext(inputs);
}

void ReadStorageDependencies(Scan::Cache& cache, const std::atomic_bool& stop_requested) {
    using Common::FS::EdenPath;
    const auto stopped = [&] { return stop_requested.load(); };
    const auto& nand = Common::FS::GetEdenPath(EdenPath::NANDDir);
    cache.firmware = GameListScanVerify::FingerprintTree(
        Scan::ToString(nand / "system/Contents/registered"), 3, stopped);
    QByteArray data;
    QDataStream out{&data, QIODevice::WriteOnly};
    out << GameListScanVerify::FingerprintTree(
        Scan::ToString(nand / "user/Contents/registered"), 3, stopped);
    out << GameListScanVerify::FingerprintTree(
        Scan::ToString(Common::FS::GetEdenPath(EdenPath::SDMCDir) /
                       "Nintendo/Contents/registered"),
        3, stopped);
    for (const auto& directory : Settings::values.external_content_dirs) {
        out << GameListScanVerify::FingerprintTree(
            AbsoluteScanPath(QString::fromStdString(directory)), 1, stopped);
    }
    cache.dependencies = QCryptographicHash::hash(data, QCryptographicHash::Sha256);
}

QMap<quint64, QByteArray> InstalledDependencies(const FileSys::ContentProviderUnion& content,
                                                const QByteArray& fallback,
                                                const std::atomic_bool& stop_requested) {
    using namespace FileSys;
    QMap<quint64, QByteArray> data;
    const auto append_file = [&](QDataStream& out, VirtualFile file) {
        out << bool(file);
        if (!file) {
            return;
        }
        out << QString::fromStdString(file->GetName()) << quint64(file->GetSize());
        while (const auto slice = file->GetBackingFileSlice()) {
            out << quint64(slice->second);
            file = slice->first;
        }
        const auto path = QString::fromStdString(file->GetFullPath());
        const auto stamp = QFileInfo{path}.isAbsolute() ? Scan::ReadStamp(path) : std::nullopt;
        if (stamp) {
            out << path << *stamp;
        } else {
            out << fallback;
        }
    };
    for (const auto slot : {ContentProviderUnionSlot::UserNAND, ContentProviderUnionSlot::SDMC,
                            ContentProviderUnionSlot::External}) {
        const auto* provider = content.GetSlotProvider(slot);
        if (!provider || stop_requested) {
            continue;
        }
        for (const auto title_type : {TitleType::Update, TitleType::AOC}) {
            auto entries = provider->ListEntriesFilter(title_type, {}, {});
            std::ranges::sort(entries, [](const auto& left, const auto& right) {
                return left < right;
            });
            entries.erase(std::unique(entries.begin(), entries.end()), entries.end());
            u64 previous_update = 0;
            for (const auto& entry : entries) {
                if (stop_requested) {
                    return {};
                }
                QDataStream out{&data[GetBaseTitleID(entry.title_id)], QIODevice::Append};
                out << quint8(slot) << quint8(title_type) << quint64(entry.title_id)
                    << quint8(entry.type) << provider->GetEntryVersion(entry.title_id).value_or(0);
                append_file(out, provider->GetEntryUnparsed(entry));
                if (title_type == TitleType::Update && slot == ContentProviderUnionSlot::External &&
                    previous_update != entry.title_id) {
                    previous_update = entry.title_id;
                    const auto versions = content.GetExternalProvider()->ListUpdateVersions(
                        entry.title_id);
                    for (const auto& version : versions) {
                        out << version.version << QString::fromStdString(version.version_string);
                        for (const auto& file : version.files) {
                            append_file(out, file);
                        }
                    }
                }
            }
        }
    }
    for (auto& value : data) {
        value = QCryptographicHash::hash(value, QCryptographicHash::Sha256);
    }
    return data;
}

bool VerifyStorage(const QStringList& changed_paths) {
    using Common::FS::EdenPath;
    QStringList roots;
    roots.append(Scan::ToString(Common::FS::GetEdenPath(EdenPath::NANDDir)));
    roots.append(Scan::ToString(Common::FS::GetEdenPath(EdenPath::SDMCDir)));
    for (const auto& directory : Settings::values.external_content_dirs) {
        roots.append(AbsoluteScanPath(QString::fromStdString(directory)));
    }
    return GameListScanVerify::VerifyStorageChanged(changed_paths, roots);
}

GameListDiscovery::DirectoryEntries UnpackDirectory(const Scan::Directory& cached) {
    GameListDiscovery::DirectoryEntries result{.present = cached.present};
    for (const auto& child : cached.directories) {
        result.directories.emplace_back(child.toStdU16String());
    }
    for (const auto& file : cached.files) {
        result.files.emplace_back(file.toStdU16String());
    }
    return result;
}

std::optional<Scan::Slice> FileSlice(const FileSys::VirtualFile& source,
                                     FileSys::VirtualFile file) {
    if (!file) {
        return std::nullopt;
    }
    Scan::Slice slice{
        .size = file->GetSize(),
        .name = QString::fromStdString(file->GetName()),
    };
    while (file != source) {
        const auto backing = file->GetBackingFileSlice();
        if (!backing || backing->second > std::numeric_limits<quint64>::max() - slice.offset) {
            return std::nullopt;
        }
        slice.offset += backing->second;
        file = backing->first;
    }
    return slice;
}

FileSys::VirtualFile OpenSlice(const FileSys::VirtualFile& source, const Scan::Slice& slice) {
    if (slice.offset > source->GetSize() || slice.size > source->GetSize() - slice.offset) {
        return nullptr;
    }
    if (!slice.offset && slice.size == source->GetSize() &&
        slice.name.toStdString() == source->GetName()) {
        return source;
    }
    return std::make_shared<FileSys::OffsetVfsFile>(source, slice.size, slice.offset,
                                                    slice.name.toStdString());
}

struct ManualDependencies {
    using Inputs = QList<QPair<QString, Scan::Stamp>>;
    QMap<quint64, Inputs> titles;
    Inputs opaque;
};

ManualDependencies GetManualDependencies(const Scan::Cache& cache) {
    ManualDependencies result;
    for (const auto& source : cache.sources) {
        for (auto it = source.files.cbegin(); it != source.files.cend(); ++it) {
            if (it->rebuild_manual && it->manual_titles.isEmpty()) {
                result.opaque.append({it.key(), it->stamp});
            }
            for (const auto base : it->manual_titles) {
                auto& inputs = result.titles[base];
                const auto input = qMakePair(it.key(), it->stamp);
                if (inputs.isEmpty() || inputs.back() != input) {
                    inputs.append(input);
                }
            }
        }
    }
    return result;
}

QStringList WatchPaths(const Scan::Cache& cache) {
    QStringList paths;
    for (const auto& source : cache.sources) {
        paths.append(source.watch_paths);
    }
    for (const auto& source : cache.sources) {
        paths.append(source.watch_files);
    }
    paths.removeDuplicates();
    return paths;
}

Scan::Row MakeRow(const QString& path, const std::string& name, u64 size,
                  const std::vector<u8>& icon, Loader::AppLoader& loader, u64 program_id,
                  const FileSys::PatchManager& patch, const QByteArray& configuration,
                  bool is_switch2, bool loose) {
    const auto file_type = loader.GetFileType();
    const auto file_type_string = QString::fromStdString(Loader::GetFileTypeString(file_type));
    FileSys::NACP nacp{};
    const bool has_nacp = loader.ReadControlData(nacp) == Loader::ResultStatus::Success;
    auto [patch_versions, version] = ReadFreshPatchInfo(loader, patch, has_nacp ? &nacp : nullptr);
    Scan::Row row{
        .path = path,
        .name = QString::fromStdString(name),
        .file_type = file_type_string,
        .patches = std::move(patch_versions),
        .version = std::move(version),
        .developer = has_nacp ? QString::fromStdString(nacp.GetDeveloperName()) : QString{},
        .icon = icon.empty() ? QByteArray{}
                             : QByteArray{reinterpret_cast<const char*>(icon.data()),
                                          qsizetype(icon.size())},
        .configuration = configuration,
        .program_id = program_id,
        .size = size,
        .switch2 = is_switch2,
        .loose = loose,
    };
    StoreGameListCachedRow(row);
    return row;
}

QList<QStandardItem*> MakeGameListEntry(const Scan::Row& row,
                                        const PlayTime::PlayTimeManager& play_time_manager) {
    std::vector<u8> icon;
    if (!row.icon.isEmpty()) {
        const auto* begin = reinterpret_cast<const u8*>(row.icon.constData());
        icon.assign(begin, begin + row.icon.size());
    }
    const u64 play_time = play_time_manager.GetPlayTime(row.program_id);
    auto* path_item = new GameListItemPath(
        FormatGameName(row.path.toStdString()), icon, row.name, row.file_type, row.program_id,
        play_time, row.patches, row.switch2);
    if (!row.developer.isEmpty()) {
        path_item->setData(row.developer, GameListItemPath::DeveloperRole);
    }
    path_item->setData(row.version, GameListItemPath::VersionRole);
    auto* size_item = new GameListItemSize(row.size);
    if (row.loose) {
        size_item->setText(QObject::tr("Not scanned"));
        size_item->setToolTip(QObject::tr("Folder size is not calculated during game discovery."));
    }
    const QString native_path = QDir::toNativeSeparators(row.path);
    auto* path_column_item = new GameListItem(native_path);
    path_column_item->setToolTip(native_path);
    return QList<QStandardItem*>{
        path_item,
        new GameListItem(row.file_type),
        size_item,
        new GameListItemPlayTime(play_time),
        new GameListItem(row.patches),
        path_column_item,
    };
}

}

GameListPatchInfo ReadGameListPatchInfo(Loader::AppLoader& loader,
                                        const FileSys::PatchManager& patch) {
    FileSys::NACP nacp{};
    const bool has_nacp = loader.ReadControlData(nacp) == Loader::ResultStatus::Success;
    return ReadPatchInfo(loader, patch, has_nacp ? &nacp : nullptr);
}

GameListWorker::GameListWorker(FileSys::VirtualFilesystem vfs_,
                               FileSys::ManualContentProvider* provider_,
                               QVector<UISettings::GameDir>& game_dirs_,
                               const PlayTime::PlayTimeManager& play_time_manager_,
                               Core::System& system_, QStringList changed_paths_,
                               bool publish_snapshot_)
    : vfs{std::move(vfs_)}, provider{provider_}, game_dirs{game_dirs_},
      play_time_manager{play_time_manager_}, changed_paths{std::move(changed_paths_)},
      publish_snapshot{publish_snapshot_}, system{system_} {
    setAutoDelete(false);
}

GameListWorker::~GameListWorker() {
    this->disconnect();
    Stop();
}

void GameListWorker::Stop() {
    if (!stop_requested.exchange(true)) {
        processing_completed.Wait();
    }
}

void GameListWorker::ProcessEvents(GameListModel* model) {
    while (model->current_worker.get() == this) {
        std::function<void(GameListModel*)> func;
        {
            std::scoped_lock lk(lock);

            if (queued_events.empty()) {
                return;
            }

            func = std::move(queued_events.back());
            queued_events.pop_back();
        }

        func(model);
    }
}

template <typename F>
void GameListWorker::RecordEvent(F&& func) {
    bool notify;
    {
        std::scoped_lock lk(lock);

        notify = queued_events.empty();
        queued_events.emplace_front(std::move(func));
    }

    if (notify) {
        emit DataAvailable();
    }
}

QList<Scan::Row> GameListWorker::ScanInstalledTitles(GameListItemType type) {
    using namespace FileSys;
    const auto slot = type == GameListItemType::SdmcDir        ? ContentProviderUnionSlot::SDMC
                      : type == GameListItemType::UserNandDir ? ContentProviderUnionSlot::UserNAND
                                                             : ContentProviderUnionSlot::SysNAND;
    const auto& content = system.GetContentProviderUnion();
    const auto* installed = content.GetSlotProvider(slot);
    if (!installed) {
        return {};
    }

    QList<Scan::Row> rows;
    for (const auto& game :
         installed->ListEntriesFilter(TitleType::Application, ContentRecordType::Program, {})) {
        if (stop_requested) {
            break;
        }
        const auto file = installed->GetEntryUnparsed(game.title_id, game.type);
        if (!file) {
            continue;
        }
        auto loader = Loader::GetLoader(system, file);
        u64 id{};
        if (!loader || loader->ReadProgramId(id) != Loader::ResultStatus::Success) {
            continue;
        }

        std::vector<u8> icon;
        std::string name;
        const PatchManager patch{id, system.GetFileSystemController(), content};
        if (const auto control = installed->GetEntry(game.title_id, ContentRecordType::Control)) {
            const auto [nacp, icon_file] = patch.ParseControlNCA(*control);
            if (nacp) {
                name = nacp->GetApplicationName();
            }
            if (icon_file) {
                icon = icon_file->ReadAllBytes();
            }
        }
        auto row = MakeRow(QString::fromStdString(file->GetFullPath()), name, file->GetSize(),
                           icon, *loader, id, patch, TitleConfiguration(id),
                           Loader::IsSwitch2Program(file, id), false);
        rows.append(std::move(row));
    }
    return rows;
}

void GameListWorker::ScanManualContent(const QString& path, Scan::File& cached) {
    using namespace FileSys;
    cached.rebuild_manual = false;
    cached.manual_entries.clear();
    cached.tickets.clear();
    cached.manual_titles.clear();
    const auto physical_name = path.toStdString();
    if (IsExtractedNCAMain(physical_name)) {
        return;
    }
    const auto file = vfs->OpenFile(physical_name, OpenMode::Read);
    if (!file) {
        cached.rebuild_manual = true;
        return;
    }
    const auto loader = Loader::GetLoader(system, file);
    if (!loader) {
        return;
    }
    const auto capture = [&](TitleType title_type, ContentRecordType content_type, u64 id,
                             u32 version, const std::string& version_string,
                             const VirtualFile& entry) {
        if (title_type == TitleType::Update || title_type == TitleType::AOC) {
            const auto base_id = GetBaseTitleID(id);
            if (!cached.manual_titles.contains(base_id)) {
                cached.manual_titles.append(base_id);
            }
        }
        if (auto slice = FileSlice(file, entry)) {
            cached.manual_entries.append(Scan::ManualEntry{
                .slice = std::move(*slice),
                .title_id = id,
                .version = version,
                .version_string = QString::fromStdString(version_string),
                .title_type = static_cast<quint8>(title_type),
                .content_type = static_cast<quint8>(content_type),
            });
        } else {
            cached.rebuild_manual = true;
        }
    };

    using Loader::FileType;
    const auto type = loader->GetFileType();
    if (type == FileType::NCA) {
        u64 id{};
        if (loader->ReadProgramId(id) == Loader::ResultStatus::Success) {
            const auto record_type = GetCRTypeFromNCAType(NCA{file}.GetType());
            provider->AddEntry(TitleType::Application, record_type, id, file);
            capture(TitleType::Application, record_type, id, 0, {}, file);
        }
    } else if (Settings::values.ext_content_from_game_dirs.GetValue() &&
               (type == FileType::XCI || type == FileType::XCZ || type == FileType::NSP ||
                type == FileType::NSZ)) {
        const ManualContentProvider::ScanObserver observer{
            .ticket = [&](const VirtualFile& ticket) {
                if (auto slice = FileSlice(file, ticket)) {
                    cached.tickets.append(std::move(*slice));
                } else {
                    cached.rebuild_manual = true;
                }
            },
            .entry = capture,
        };
        void(provider->AddEntriesFromContainer(file, false, std::nullopt, &observer));
    }
}

bool GameListWorker::RestoreManualContent(const QString& path, const Scan::File& cached) {
    using namespace FileSys;
    if (cached.rebuild_manual) {
        return false;
    }
    if (cached.manual_entries.isEmpty() && cached.tickets.isEmpty()) {
        return true;
    }
    const auto file = vfs->OpenFile(path.toStdString(), OpenMode::Read);
    if (!file) {
        return false;
    }

    std::vector<VirtualFile> entries;
    entries.reserve(cached.manual_entries.size());
    for (const auto& entry : cached.manual_entries) {
        auto slice = OpenSlice(file, entry.slice);
        if (!slice || entry.content_type >= static_cast<quint8>(ContentRecordType::Count)) {
            return false;
        }
        entries.push_back(std::move(slice));
    }

    std::vector<VirtualFile> tickets;
    tickets.reserve(cached.tickets.size());
    for (const auto& ticket : cached.tickets) {
        auto slice = OpenSlice(file, ticket);
        if (!slice) {
            return false;
        }
        tickets.push_back(std::move(slice));
    }

    auto& keys = Core::Crypto::KeyManager::Instance();
    for (const auto& ticket : tickets) {
        keys.AddTicket(Core::Crypto::Ticket::Read(ticket));
    }
    for (qsizetype i = 0; i < cached.manual_entries.size(); ++i) {
        const auto& entry = cached.manual_entries[i];
        const auto title_type = static_cast<TitleType>(entry.title_type);
        const auto record_type = static_cast<ContentRecordType>(entry.content_type);
        if (title_type == TitleType::Update) {
            provider->AddEntryWithVersion(title_type, record_type, entry.title_id, entry.version,
                                          entry.version_string.toStdString(), entries[i]);
        } else {
            provider->AddEntry(title_type, record_type, entry.title_id, entries[i]);
        }
    }
    return true;
}

std::optional<QList<Scan::Row>> GameListWorker::ScanFile(const QString& path) {
    const auto physical_name = path.toStdString();
    const auto file = vfs->OpenFile(physical_name, FileSys::OpenMode::Read);
    if (!file) {
        return std::nullopt;
    }
    auto loader = Loader::GetLoader(system, file);
    if (!loader) {
        return QList<Scan::Row>{};
    }

    using Loader::FileType;
    using Loader::ResultStatus;
    const auto file_type = loader->GetFileType();
    if (file_type == FileType::Unknown || file_type == FileType::Error) {
        return QList<Scan::Row>{};
    }

    if ((file_type == FileType::XCI || file_type == FileType::XCZ ||
         file_type == FileType::NSP || file_type == FileType::NSZ ||
         file_type == FileType::NUP || file_type == FileType::NX) &&
        !Loader::IsBootableGameContainer(file, file_type)) {
        return QList<Scan::Row>{};
    }

    u64 program_id{};
    const auto res2 = loader->ReadProgramId(program_id);
    std::vector<u64> program_ids;
    loader->ReadProgramIds(program_ids);
    const bool title_container = file_type == FileType::XCI || file_type == FileType::XCZ ||
                                 file_type == FileType::NSP || file_type == FileType::NSZ;
    const bool loose = IsExtractedNCAMain(physical_name);
    QList<Scan::Row> rows;
    const auto add_entry = [&](Loader::AppLoader& app_loader, u64 id) {
        std::vector<u8> icon;
        [[maybe_unused]] const auto res1 = app_loader.ReadIcon(icon);

        std::string name = " ";
        const auto res3 = app_loader.ReadTitle(name);
        if ((res3 != ResultStatus::Success || name.empty() || name == " ") && loose) {
            if (const QString loose_name = LooseExeFSName(physical_name); !loose_name.isEmpty()) {
                name = loose_name.toStdString();
            }
        }
        if ((res3 != ResultStatus::Success || name.empty() || name == " ") &&
            (app_loader.GetFileType() == FileType::NX ||
             app_loader.GetFileType() == FileType::NUP)) {
            name = QFileInfo{path}.completeBaseName().toStdString();
        }

        const auto content = Loader::AppLoader_NX::ContentForGame(
            system.GetContentProviderUnion(), &app_loader);
        const FileSys::PatchManager patch{id, system.GetFileSystemController(), content};
        const u64 size = loose ? 0 : file->GetSize();
        rows.append(MakeRow(path, name, size, icon, app_loader, id, patch, TitleConfiguration(id),
                            Loader::IsSwitch2Program(file, id), loose));
    };

    if (res2 == ResultStatus::Success && program_ids.size() > 1 && title_container) {
        for (const auto id : program_ids) {
            if ((id & 0xFFF) != 0) {
                continue;
            }
            auto per_id_loader = Loader::GetLoader(system, file, id);
            if (!per_id_loader) {
                continue;
            }
            add_entry(*per_id_loader, id);
        }
    } else {
        add_entry(*loader, program_id);
    }
    return rows;
}

const QByteArray& GameListWorker::TitleConfiguration(u64 program_id) {
    if (const auto it = title_configurations.constFind(program_id);
        it != title_configurations.cend()) {
        return it.value();
    }
    using Common::FS::EdenPath;
    QByteArray data;
    QDataStream out{&data, QIODevice::WriteOnly};
    if (program_id != 0) {
        const auto append_disabled = [&](u64 id) {
            QStringList disabled;
            if (const auto it = Settings::values.disabled_addons.find(id);
                it != Settings::values.disabled_addons.end()) {
                for (const auto& name : it->second) {
                    disabled.append(QString::fromStdString(name));
                }
                disabled.sort();
            }
            out << disabled;
        };
        append_disabled(program_id);
        const auto base = FileSys::GetBaseTitleID(program_id);
        if (base != program_id) {
            append_disabled(base);
        }
        const auto switch1 = FileSys::GetSwitch1ApplicationID(base);
        if (switch1 != base && switch1 != program_id) {
            append_disabled(switch1);
        }
        const auto append_mods = [&](const fs::path& path, unsigned depth) {
            out << GameListScanVerify::FingerprintTree(Scan::ToString(path), depth);
        };
        const auto append_title_mods = [&](u64 id) {
            const auto name = fmt::format("{:016X}", id);
            append_mods(Common::FS::GetEdenPath(EdenPath::LoadDir) / name, 1);
            append_mods(Common::FS::GetEdenPath(EdenPath::SDMCDir) / "atmosphere/contents" / name,
                        0);
        };
        append_title_mods(program_id);
        if (base != program_id) {
            append_title_mods(base);
        }
        if (switch1 != base && switch1 != program_id) {
            append_title_mods(switch1);
        }
    }
    return title_configurations
        .insert(program_id,
                QCryptographicHash::hash(data, QCryptographicHash::Sha256))
        .value();
}

void GameListWorker::PublishRows(const Scan::Cache& cache, bool reset) {
    struct FolderRows {
        std::unique_ptr<GameListDir> dir;
        std::vector<std::unique_ptr<PendingRow>> rows;
    };
    auto staged = std::make_shared<std::vector<FolderRows>>();
    for (qsizetype i = 0; i < cache.sources.size() && !stop_requested; ++i) {
        if (i >= game_dirs.size()) {
            break;
        }
        const auto& game_dir = game_dirs.at(i);
        const auto& source = cache.sources.at(i);
        auto& folder = staged->emplace_back();
        const bool folder_exists = source.directories.value(source.path).present;
        folder.dir = std::make_unique<GameListDir>(
            game_dir, i, folder_exists,
            InstalledType(source.path).value_or(GameListItemType::CustomDir));
        const auto publish = [&](const Scan::Row& row) {
            folder.rows.push_back(
                std::make_unique<PendingRow>(MakeGameListEntry(row, play_time_manager)));
        };
        for (const auto& row : source.installed_rows) {
            if (stop_requested) {
                break;
            }
            publish(row);
        }
        for (const auto& file : source.files) {
            for (const auto& row : file.rows) {
                if (stop_requested) {
                    break;
                }
                publish(row);
            }
        }
    }
    if (stop_requested) {
        return;
    }
    RecordEvent([this, staged, reset](GameListModel* model) {
        if (reset) {
            model->ResetForVerifiedScan();
        }
        for (auto& folder : *staged) {
            if (model->current_worker.get() != this) {
                return;
            }
            auto* parent = folder.dir.release();
            model->AddDirEntry(parent);
            for (auto& row : folder.rows) {
                if (model->current_worker.get() != this) {
                    return;
                }
                model->AddEntry(row->Release(), parent);
            }
        }
    });
}

void GameListWorker::run() {
    const auto started = std::chrono::steady_clock::now();
    const auto elapsed_ms = [&] {
        return std::chrono::duration_cast<std::chrono::milliseconds>(
                   std::chrono::steady_clock::now() - started)
            .count();
    };
    const auto stopped = [this] { return stop_requested.load(); };
    const auto cache_path = Scan::ToString(
        Common::FS::GetEdenPath(Common::FS::EdenPath::CacheDir) / "game_list/scan.v1");
    const bool cache_enabled = UISettings::values.cache_game_list.GetValue();
    Scan::Cache current;
    current.context = ScanContext();
    const auto previous = cache_enabled ? Scan::Cache::Load(cache_path) : Scan::Cache{};
    const bool compatible = current.context == previous.context;
    for (const auto& game_dir : game_dirs) {
        auto path = QString::fromStdString(game_dir.path);
        if (!InstalledType(path)) {
            path = AbsoluteScanPath(path);
        }
        current.sources.append(
            Scan::Source{.path = std::move(path), .deep_scan = game_dir.deep_scan});
    }

    bool snapshot_shown = publish_snapshot &&
                          GameListScanVerify::SnapshotReplayable(previous, current.context,
                                                                 current.sources);
    if (snapshot_shown && !stopped()) {
        PublishRows(previous, false);
        auto watch = WatchPaths(previous);
        RecordEvent([watch = std::move(watch)](GameListModel* model) {
            model->ShowCachedScan(watch);
        });
        LOG_INFO(Frontend, "Game discovery snapshot: elapsed_ms={} watched={}", elapsed_ms(),
                 WatchPaths(previous).size());
    }
    for (auto& path : changed_paths) {
        path = AbsoluteScanPath(path);
    }
    if (!compatible || VerifyStorage(changed_paths)) {
        ReadStorageDependencies(current, stop_requested);
    } else {
        current.dependencies = previous.dependencies;
        current.firmware = previous.firmware;
    }
    const bool storage_changed = current.dependencies != previous.dependencies;
    current.storage_titles =
        storage_changed || !compatible
            ? InstalledDependencies(system.GetContentProviderUnion(), current.dependencies,
                                    stop_requested)
            : previous.storage_titles;
    bool stable = true;
    std::size_t listed{};
    std::size_t parsed{};
    std::size_t reused{};
    std::size_t manual_parsed{};
    provider->ClearAllEntries();
    QList<const Scan::Source*> previous_sources;
    QList<QSet<QString>> dirty_files;
    for (auto& source : current.sources) {
        const auto found = std::ranges::find_if(previous.sources, [&](const auto& old) {
            return old.path == source.path && old.deep_scan == source.deep_scan;
        });
        const auto* old = found == previous.sources.end() ? nullptr : &*found;
        previous_sources.append(old);
        dirty_files.append(QSet<QString>{});
        auto& dirty = dirty_files.last();
        if (stopped() || InstalledType(source.path)) {
            continue;
        }

        const auto read = [&](const fs::path& path) {
            const auto key = Scan::ToString(path);
            const auto known = source.directories.constFind(key);
            if (known != source.directories.cend()) {
                return UnpackDirectory(known.value());
            }

            const Scan::Directory* cached = nullptr;
            if (old) {
                if (const auto it = old->directories.constFind(key);
                    it != old->directories.cend()) {
                    cached = &it.value();
                }
            }
            const bool forced = changed_paths.contains(key) ||
                                (key == source.path && cached && !cached->present &&
                                 std::ranges::any_of(changed_paths, [&](const auto& changed) {
                                     return Scan::InDirectory(key, changed);
                                 }));
            const auto stamp = !cached || changed_paths.isEmpty() || forced
                                   ? Scan::ReadStamp(key)
                                   : (cached->present ? std::optional{cached->stamp} : std::nullopt);
            if (cached && !forced &&
                GameListScanVerify::DirectoryStampMatches(*cached, stamp)) {
                source.directories.insert(key, *cached);
                return UnpackDirectory(*cached);
            }

            auto result = GameListDiscovery::ReadDirectory(path, stopped);
            if (result.present) {
                ++listed;
            }
            Scan::Directory saved{.stamp = stamp.value_or(Scan::Stamp{}),
                                  .present = result.present};
            for (const auto& child : result.directories) {
                saved.directories.append(Scan::ToString(child));
            }
            for (const auto& file : result.files) {
                saved.files.append(Scan::ToString(file));
            }
            source.directories.insert(key, std::move(saved));
            if (result.error || (result.present && Scan::ReadStamp(key) != stamp)) {
                stable = false;
            }
            return result;
        };

        const auto root = fs::path{source.path.toStdU16String()};
        const auto discovery = GameListDiscovery::Discover(
            root, source.deep_scan,
            [](const auto& path) {
                const auto name = Scan::ToString(path).toStdString();
                return HasSupportedFileExtension(name) || IsExtractedNCAMain(name);
            },
            stopped, read);
        for (const auto& dir : discovery.directories) {
            source.watch_paths.append(Scan::ToString(dir));
        }
        if (source.watch_paths.isEmpty() && !stopped()) {
            auto ancestor = root.parent_path();
            for (std::error_code ec; !ancestor.empty();) {
                if (fs::is_directory(ancestor, ec)) {
                    source.watch_paths.append(Scan::ToString(ancestor));
                    break;
                }
                const auto parent = ancestor.parent_path();
                if (parent == ancestor) {
                    break;
                }
                ancestor = parent;
            }
        }
        QStringList candidates;
        candidates.reserve(discovery.files.size());
        for (const auto& path : discovery.files) {
            candidates.append(Scan::ToString(path));
        }
        candidates.sort();
        for (const auto& path : candidates) {
            if (stopped()) {
                break;
            }
            const Scan::File* cached = nullptr;
            if (old) {
                if (const auto it = old->files.constFind(path); it != old->files.cend()) {
                    cached = &it.value();
                }
            }
            const bool stat = !cached || GameListScanVerify::FileAffected(changed_paths, path);
            const auto stamp = stat ? Scan::ReadStamp(path) : std::optional{cached->stamp};
            if (!stamp || stamp->size < 0) {
                continue;
            }
            source.watch_files.append(path);
            QMap<QString, Scan::Stamp> sidecars;
            if (IsExtractedNCAMain(path.toStdString())) {
                const auto sidecar_scan = GameListScanVerify::ReadLooseSidecars(
                    path, read, cached ? &cached->sidecars : nullptr, changed_paths);
                sidecars = sidecar_scan.stamps;
                for (const auto& directory : sidecar_scan.directories) {
                    source.watch_paths.append(directory);
                }
                for (const auto& file : sidecar_scan.files) {
                    source.watch_files.append(file);
                }
            }
            const bool unchanged =
                cached && GameListScanVerify::FileUnchanged(*cached, *stamp, sidecars, compatible);
            Scan::File file = unchanged ? *cached : Scan::File{
                .stamp = *stamp,
                .sidecars = std::move(sidecars),
            };
            if (!unchanged) {
                dirty.insert(path);
            }
            if (!unchanged || !RestoreManualContent(path, file)) {
                ++manual_parsed;
                ScanManualContent(path, file);
            }
            source.files.insert(path, std::move(file));
        }
    }

    const auto old_manual = GetManualDependencies(previous);
    const auto manual = GetManualDependencies(current);
    current.context = ScanContext();
    const bool global_dirty = current.context != previous.context ||
                              current.firmware != previous.firmware ||
                              old_manual.opaque != manual.opaque;
    const auto title_changed = [&](const Scan::Row& row) {
        const auto base = FileSys::GetBaseTitleID(row.program_id);
        const auto switch1 = FileSys::GetSwitch1ApplicationID(base);
        return (changed_paths.isEmpty() && !row.configuration.isEmpty() &&
                row.configuration != TitleConfiguration(row.program_id)) ||
               old_manual.titles.value(base) != manual.titles.value(base) ||
               old_manual.titles.value(switch1) != manual.titles.value(switch1) ||
               previous.storage_titles.value(base) != current.storage_titles.value(base) ||
               previous.storage_titles.value(switch1) != current.storage_titles.value(switch1);
    };
    for (qsizetype i = 0; i < current.sources.size() && !stopped(); ++i) {
        auto& source = current.sources[i];
        const auto* old = previous_sources.value(i);
        if (const auto installed = InstalledType(source.path)) {
            if (!old || global_dirty || storage_changed ||
                std::ranges::any_of(old->installed_rows, title_changed)) {
                source.installed_rows = ScanInstalledTitles(*installed);
            } else {
                source.installed_rows = old->installed_rows;
            }
            continue;
        }
        for (auto it = source.files.begin(); it != source.files.end() && !stopped(); ++it) {
            if (!old || global_dirty || dirty_files[i].contains(it.key()) ||
                std::ranges::any_of(it->rows, title_changed)) {
                ++parsed;
                auto rows = ScanFile(it.key());
                it->rows = rows.value_or(QList<Scan::Row>{});
                if (!rows || Scan::ReadStamp(it.key()) != it->stamp) {
                    stable = false;
                }
            } else {
                ++reused;
            }
        }
    }

    const auto watch_list = WatchPaths(current);
    LOG_INFO(Frontend,
             "Game discovery finished: elapsed_ms={} watched={} parsed={} reused={} listed={} "
             "manual_parsed={} cancelled={}",
             elapsed_ms(), watch_list.size(), parsed, reused, listed, manual_parsed, stopped());
    if (!stopped()) {
        if (!snapshot_shown || !GameListScanVerify::SameVisibleRows(previous, current)) {
            PublishRows(current, true);
        }
        RecordEvent(
            [this, watch = watch_list](GameListModel* model) { model->DonePopulating(watch); });
    }
    if (cache_enabled && stable && !stopped() && previous != current &&
        current.context == ScanContext() && !current.Save(cache_path)) {
        LOG_WARNING(Frontend, "Could not save the game discovery cache");
    }
    processing_completed.Set();
}
