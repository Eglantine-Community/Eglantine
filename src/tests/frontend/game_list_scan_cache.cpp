// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <chrono>
#include <filesystem>
#include <fstream>
#include <optional>
#include <string>

#include <QByteArray>
#include <QFile>
#include <QMap>
#include <QString>
#include <QStringList>
#include <QTemporaryDir>

#include <catch2/catch_test_macros.hpp>

#include "core/loader/loose_metadata.h"
#include "qt_common/game_list/scan_cache.h"
#include "qt_common/game_list/scan_fingerprint.h"
#include "qt_common/game_list/scan_gate.h"
#include "qt_common/game_list/scan_settings.h"

namespace {

using namespace GameListScanCache;
using namespace GameListScanVerify;

QString QPath(const std::filesystem::path& path) {
    return ToString(path);
}

void WriteFile(const std::filesystem::path& path, const std::string& contents) {
    std::filesystem::create_directories(path.parent_path());
    std::ofstream file{path, std::ios::binary | std::ios::trunc};
    file.write(contents.data(), static_cast<std::streamsize>(contents.size()));
}

LooseSidecarScan ScanLoose(const QString& main_path) {
    return ReadLooseSidecars(main_path, [](const std::filesystem::path& path) {
        return GameListDiscovery::ReadDirectory(path, [] { return false; });
    });
}

Row MakeRow(QString path, u64 id, QString patches) {
    return Row{
        .path = std::move(path),
        .name = QStringLiteral("Fixture"),
        .file_type = QStringLiteral("NSP"),
        .patches = std::move(patches),
        .version = QStringLiteral("1.1.0"),
        .developer = QStringLiteral("Developer"),
        .icon = QByteArray{"icon"},
        .configuration = QByteArray{"configuration"},
        .program_id = id,
        .size = 1824,
        .switch2 = true,
        .loose = false,
    };
}

}

TEST_CASE("Game-list scan snapshot persists and rejects damaged caches",
          "[frontend][scan_cache]") {
    QTemporaryDir temp;
    REQUIRE(temp.isValid());
    const auto root = std::filesystem::path{temp.path().toStdU16String()};

    const auto path = root / "fixture-\u00e9.nsp";
    const auto key = QPath(path);
    CHECK(!ReadStamp(key));
    WriteFile(path, "first");
    const auto initial = ReadStamp(key);
    REQUIRE(initial);
    CHECK(initial->size == 5);
    CHECK(ReadStamp(key) == initial);

    using namespace std::chrono_literals;
    const auto native = std::filesystem::path{key.toStdU16String()};
    const auto modified = std::filesystem::last_write_time(native) - 4s;
    std::filesystem::last_write_time(native, modified);
    const auto same_size = ReadStamp(key);
    REQUIRE(same_size);
    CHECK(same_size->size == initial->size);
    CHECK(same_size->mtime != initial->mtime);

    const auto previous_mtime = std::filesystem::last_write_time(native);
    {
        std::ofstream file{native, std::ios::binary | std::ios::app};
        file.write("!", 1);
    }
    std::filesystem::last_write_time(native, previous_mtime);
    const auto same_mtime = ReadStamp(key);
    REQUIRE(same_mtime);
    CHECK(same_mtime->size == 6);
    CHECK(same_mtime->mtime == same_size->mtime);

    const auto directory = ReadStamp(QPath(root));
    REQUIRE(directory);
    CHECK(directory->size == -1);

    const auto game_dir = root / "games";
    const auto other_dir = root / "games-archive";
    const auto game = game_dir / "folder/Fixture.nup";
    CHECK(InDirectory(QPath(game), QPath(game_dir)));
    CHECK(InDirectory(QPath(game_dir), QPath(game_dir)));
    CHECK(InDirectory(QPath(game), QPath(game_dir) + u'/'));
    CHECK(!InDirectory(QPath(other_dir / "Fixture.nup"), QPath(game_dir)));

    const auto loose = game_dir / "game/updates/0100000000000800/exefs";
    const auto dirs = LooseMetadataDirectories(QPath(loose / "main"));
    CHECK(dirs == QStringList{QPath(loose), QPath(loose.parent_path()),
                              QPath(loose.parent_path().parent_path()),
                              QPath(loose.parent_path().parent_path().parent_path())});
    CHECK(Loader::LooseMetadata::IsSidecar("main.npdm"));
    CHECK(Loader::LooseMetadata::IsSidecar("control.nacp"));
    CHECK(Loader::LooseMetadata::IsSidecar("icon_AmericanEnglish.dat"));
    CHECK(Loader::LooseMetadata::IsSidecar("art.png"));
    CHECK(!Loader::LooseMetadata::IsSidecar("main"));

    const auto row = MakeRow(QPath(game), 0x0400000000001000ULL, QStringLiteral("Update (1.1.0)"));
    const File cached_game{
        .stamp = {1824, 5},
        .sidecars = {{QPath(loose / "main.npdm"), {64, 4}},
                     {QPath(game_dir / "game/control.nacp"), {1024, 5}}},
        .rebuild_manual = false,
        .tickets = {{20, 16, QStringLiteral("Fixture.tik")}},
        .manual_entries = {{{200, 600, QStringLiteral("Fixture.nca")},
                            row.program_id, 1, QStringLiteral("1.1.0"), 0x81, 0x01}},
        .manual_titles = {row.program_id},
        .rows = {row},
    };
    const File cached_hidden{
        .stamp = {64, 9},
        .sidecars = {},
        .rebuild_manual = true,
        .tickets = {},
        .manual_entries = {},
        .manual_titles = {},
        .rows = {},
    };
    const Cache initial_cache{
        .context = "metadata context",
        .dependencies = "content dependencies",
        .firmware = "firmware context",
        .storage_titles = {{row.program_id, "installed update"}},
        .sources = {
            {
                .path = QPath(game_dir),
                .deep_scan = true,
                .directories = {
                    {QPath(game_dir), {{-1, 16}, true, {QPath(game_dir / "folder")}, {}}},
                    {QPath(game_dir / "folder"),
                     {{-1, 32}, true, {}, {QPath(game), QPath(game_dir / "folder/Update.nsp")}}},
                },
                .files = {{QPath(game), cached_game},
                          {QPath(game_dir / "folder/Update.nsp"), cached_hidden}},
                .installed_rows = {},
                .watch_paths = {QPath(game_dir), QPath(game_dir / "folder")},
                .watch_files = {QPath(game), QPath(game_dir / "folder/Update.nsp")},
            },
            {
                .path = QStringLiteral("UserNAND"),
                .deep_scan = false,
                .directories = {},
                .files = {},
                .installed_rows = {row},
                .watch_paths = {},
                .watch_files = {},
            },
        },
    };

    const auto cache_path = QPath(root / "cache/library.bin");
    CHECK(Cache::Load(cache_path) == Cache{});
    CHECK(initial_cache.Save(cache_path));
    CHECK(Cache::Load(cache_path) == initial_cache);

    auto changed = initial_cache;
    changed.sources[0].files.remove(QPath(game));
    changed.sources[0].directories[QPath(game_dir / "folder")].files.removeOne(QPath(game));
    changed.sources[0].watch_files.removeOne(QPath(game));
    CHECK(changed.Save(cache_path));
    CHECK(Cache::Load(cache_path) == changed);

    {
        QFile file{cache_path};
        REQUIRE(file.open(QIODevice::ReadWrite));
        REQUIRE(file.resize(file.size() - 1));
    }
    CHECK(Cache::Load(cache_path) == Cache{});

    CHECK(initial_cache.Save(cache_path));
    {
        QFile file{cache_path};
        REQUIRE(file.open(QIODevice::ReadWrite));
        REQUIRE(file.seek(0));
        REQUIRE(file.write("bad!") == 4);
    }
    CHECK(Cache::Load(cache_path) == Cache{});
}

TEST_CASE("Game-list fingerprints detect keys, content, firmware and loose sidecars",
          "[frontend][scan_cache]") {
    QTemporaryDir temp;
    REQUIRE(temp.isValid());
    const auto root = std::filesystem::path{temp.path().toStdU16String()};

    const auto keys_dir = root / "keys";
    const auto key_file = keys_dir / "prod.keys";
    WriteFile(key_file, "master_key_00 = 00");
    const auto key_stamp = ReadStamp(QPath(key_file));
    REQUIRE(key_stamp);

    ContextInputs context{
        .language = 1,
        .region = 1,
        .locale = "en",
        .use_dev_keys = false,
        .external_content_from_folders = true,
        .nand_dir = QPath(root / "nand"),
        .sdmc_dir = QPath(root / "sdcard"),
        .load_dir = QPath(root / "mods"),
        .external_content_dirs = {QPath(root / "content")},
        .keys = {{QPath(key_file), key_stamp}},
    };
    const auto base_context = FingerprintContext(context);
    CHECK(FingerprintContext(context) == base_context);

    auto changed_context = context;
    changed_context.locale = "nl";
    CHECK(FingerprintContext(changed_context) != base_context);
    changed_context = context;
    changed_context.external_content_dirs.clear();
    CHECK(FingerprintContext(changed_context) != base_context);
    changed_context = context;
    changed_context.use_dev_keys = true;
    CHECK(FingerprintContext(changed_context) != base_context);
    changed_context = context;
    changed_context.keys[0].second = Stamp{key_stamp->size + 1, key_stamp->mtime};
    CHECK(FingerprintContext(changed_context) != base_context);
    changed_context = context;
    changed_context.keys[0].second = Stamp{key_stamp->size, key_stamp->mtime + 1};
    CHECK(FingerprintContext(changed_context) != base_context);

    const auto firmware_root = root / "nand/system/Contents/registered";
    const auto content_root = root / "content";
    WriteFile(firmware_root / "00000000/a.nca", "firmware");
    WriteFile(content_root / "game.nsp", "content");
    const auto firmware_hash = FingerprintTree(QPath(firmware_root), 3);
    const auto content_hash = FingerprintTree(QPath(content_root), 3);
    CHECK(firmware_hash != content_hash);
    CHECK(FingerprintTree(QPath(firmware_root), 3) == firmware_hash);

    using namespace std::chrono_literals;
    const auto content_native = content_root / "game.nsp";
    std::filesystem::last_write_time(content_native,
                                     std::filesystem::last_write_time(content_native) - 2s);
    const auto changed_content_hash = FingerprintTree(QPath(content_root), 3);
    CHECK(changed_content_hash != content_hash);
    WriteFile(content_root / "extra.nsp", "extra");
    const auto added_content_hash = FingerprintTree(QPath(content_root), 3);
    CHECK(added_content_hash != changed_content_hash);
    std::filesystem::remove(content_root / "extra.nsp");
    CHECK(FingerprintTree(QPath(content_root), 3) != added_content_hash);
    CHECK(FingerprintTree(QPath(root / "absent"), 3) != FingerprintTree(QPath(content_root), 3));

    const auto loose_root = root / "games/game/updates/0100000000000800";
    const auto exefs = loose_root / "exefs";
    const auto main_path = exefs / "main";
    WriteFile(main_path, "main");
    WriteFile(exefs / "main.npdm", "npdm");
    WriteFile(exefs / "icon_en.dat", "icon");
    WriteFile(exefs / "art.png", "image");
    WriteFile(loose_root / "control/control.nacp", "nacp");
    const auto sidecars = ScanLoose(QPath(main_path));
    CHECK(sidecars.stamps.contains(QPath(exefs / "main.npdm")));
    CHECK(sidecars.stamps.contains(QPath(exefs / "icon_en.dat")));
    CHECK(sidecars.stamps.contains(QPath(exefs / "art.png")));
    CHECK(sidecars.stamps.contains(QPath(loose_root / "control/control.nacp")));
    CHECK(!sidecars.stamps.contains(QPath(main_path)));
    CHECK(sidecars.directories.contains(QPath(exefs)));
    CHECK(sidecars.directories.contains(QPath(loose_root / "control")));
    CHECK(sidecars.files.contains(QPath(loose_root / "control/control.nacp")));

    File cached_file{
        .stamp = ReadStamp(QPath(main_path)).value_or(Stamp{}),
        .sidecars = sidecars.stamps,
        .rebuild_manual = false,
        .tickets = {},
        .manual_entries = {},
        .manual_titles = {},
        .rows = {MakeRow(QPath(main_path), 0x0100000000001000ULL, QStringLiteral("Update (1.0.0)"))},
    };
    REQUIRE(cached_file.stamp.size == 4);
    CHECK(FileUnchanged(cached_file, *ReadStamp(QPath(main_path)), sidecars.stamps, true));
    CHECK(!FileUnchanged(cached_file, *ReadStamp(QPath(main_path)), sidecars.stamps, false));
    CHECK(!FileUnchanged(cached_file, Stamp{cached_file.stamp.size + 1, cached_file.stamp.mtime},
                         sidecars.stamps, true));

    std::filesystem::last_write_time(loose_root / "control/control.nacp",
                                     std::filesystem::last_write_time(
                                         loose_root / "control/control.nacp") - 3s);
    const auto changed_sidecars = ScanLoose(QPath(main_path));
    CHECK(changed_sidecars.stamps != sidecars.stamps);
    CHECK(!FileUnchanged(cached_file, *ReadStamp(QPath(main_path)), changed_sidecars.stamps, true));
    WriteFile(loose_root / "control/extra.nacp", "extra");
    const auto added_sidecars = ScanLoose(QPath(main_path));
    CHECK(added_sidecars.stamps.contains(QPath(loose_root / "control/extra.nacp")));
    CHECK(added_sidecars.stamps != changed_sidecars.stamps);

    const auto nand_root = QPath(root / "nand");
    const auto sdmc_root = QPath(root / "sdcard");
    const auto external_root = QPath(root / "content");
    CHECK(VerifyStorageChanged({QPath(root / "nand/system/Contents/registered/a.nca")},
                               {nand_root, sdmc_root, external_root}));
    CHECK(VerifyStorageChanged({QPath(root / "sdcard/game.nsp")},
                               {nand_root, sdmc_root, external_root}));
    CHECK(VerifyStorageChanged({external_root}, {nand_root, sdmc_root, external_root}));
    CHECK(!VerifyStorageChanged({QPath(root / "games/other.nsp")},
                                {nand_root, sdmc_root, external_root}));
    CHECK(VerifyStorageChanged({}, {nand_root, sdmc_root, external_root}));

    CHECK(FileAffected({}, QPath(main_path)));
    CHECK(FileAffected({QPath(main_path)}, QPath(main_path)));
    CHECK(FileAffected({QPath(exefs)}, QPath(main_path)));
    CHECK(FileAffected({QPath(root / "games")}, QPath(main_path)));
    CHECK(!FileAffected({QPath(root / "other")}, QPath(main_path)));

    const GameListScanSettings initial{
        .folders = {{"games", false}, {"homebrew", true}},
        .external_content_dirs = {"updates"},
        .nand_dir = "nand",
        .sdmc_dir = "sdcard",
        .load_dir = "mods",
        .keys = {},
        .firmware_mtime = {},
        .locale = "en",
        .language = 1,
        .region = 1,
        .use_dev_keys = false,
        .cache_enabled = true,
        .external_content_from_folders = true,
    };
    CHECK(GameListScanSettings{initial}.ChangesSince(initial) ==
          GameListScanSettings::Refresh::None);
    const auto change_result = [&](auto change) {
        auto settings = initial;
        change(settings);
        return settings.ChangesSince(initial);
    };
    const auto verify = [&](auto change) {
        return change_result(change) == GameListScanSettings::Refresh::Verify;
    };
    const auto reload = [&](auto change) {
        return change_result(change) == GameListScanSettings::Refresh::ReloadContent;
    };
    CHECK(verify([](auto& settings) { settings.folders[0].path = "new-games"; }));
    CHECK(verify([](auto& settings) { settings.folders[0].deep_scan = true; }));
    CHECK(verify([](auto& settings) { settings.folders.pop_back(); }));
    CHECK(verify([](auto& settings) { settings.locale = "nl"; }));
    CHECK(verify([](auto& settings) { ++settings.language; }));
    CHECK(verify([](auto& settings) { ++settings.region; }));
    CHECK(verify([](auto& settings) { settings.cache_enabled = false; }));
    CHECK(verify([](auto& settings) {
        settings.external_content_from_folders = !settings.external_content_from_folders;
    }));
    CHECK(reload([](auto& settings) { settings.external_content_dirs.clear(); }));
    CHECK(reload([](auto& settings) { settings.nand_dir = "new-nand"; }));
    CHECK(reload([](auto& settings) { settings.sdmc_dir = "new-sdcard"; }));
    CHECK(reload([](auto& settings) { settings.load_dir = "new-mods"; }));
    CHECK(reload([](auto& settings) { settings.use_dev_keys = true; }));
    CHECK(reload([](auto& settings) {
        settings.firmware_mtime = std::filesystem::file_time_type{};
    }));
    auto keyed = initial;
    keyed.keys.push_back({"prod.keys", 10, {}});
    CHECK(keyed.ChangesSince(initial) == GameListScanSettings::Refresh::ReloadContent);
    auto changed_key = keyed;
    ++changed_key.keys[0].size;
    CHECK(changed_key.ChangesSince(keyed) == GameListScanSettings::Refresh::ReloadContent);
    changed_key = keyed;
    changed_key.keys[0].mtime += std::filesystem::file_time_type::duration{1};
    CHECK(changed_key.ChangesSince(keyed) == GameListScanSettings::Refresh::ReloadContent);
}

TEST_CASE("Game-list background verification reuses unchanged candidates and gates stale launches",
          "[frontend][scan_cache]") {
    const auto context = QByteArray{"context"};
    Cache previous;
    previous.context = context;
    previous.sources = {
        Source{
            .path = QStringLiteral("/games"),
            .deep_scan = false,
            .directories = {{QStringLiteral("/games"),
                             {{-1, 10}, true, {}, {QStringLiteral("/games/a.nsp"),
                                                    QStringLiteral("/games/b.nsp")}}}},
            .files = {
                {QStringLiteral("/games/a.nsp"),
                 File{.stamp = {100, 1},
                      .sidecars = {},
                      .rebuild_manual = false,
                      .tickets = {},
                      .manual_entries = {},
                      .manual_titles = {},
                      .rows = {MakeRow(QStringLiteral("/games/a.nsp"), 0x0100000000001000ULL,
                                       QStringLiteral("Update (1.0.0)"))}}},
                {QStringLiteral("/games/b.nsp"),
                 File{.stamp = {200, 2},
                      .sidecars = {},
                      .rebuild_manual = false,
                      .tickets = {},
                      .manual_entries = {},
                      .manual_titles = {},
                      .rows = {MakeRow(QStringLiteral("/games/b.nsp"), 0x0100000000002000ULL,
                                       QStringLiteral("Update (1.0.0)"))}}},
            },
            .installed_rows = {},
            .watch_paths = {QStringLiteral("/games")},
            .watch_files = {QStringLiteral("/games/a.nsp"), QStringLiteral("/games/b.nsp")},
        },
    };

    QList<Source> current_sources{Source{.path = QStringLiteral("/games"), .deep_scan = false}};
    CHECK(SnapshotReplayable(previous, context, current_sources));
    CHECK(!SnapshotReplayable(previous, QByteArray{"other"}, current_sources));
    auto changed_sources = current_sources;
    changed_sources[0].deep_scan = true;
    CHECK(!SnapshotReplayable(previous, context, changed_sources));
    changed_sources = current_sources;
    changed_sources[0].path = QStringLiteral("/other");
    CHECK(!SnapshotReplayable(previous, context, changed_sources));
    CHECK(!SnapshotReplayable(previous, context, {}));
    CHECK(!SnapshotReplayable(previous, context,
                              {current_sources[0], current_sources[0]}));

    const auto& cached_a = previous.sources[0].files[QStringLiteral("/games/a.nsp")];
    const auto& cached_b = previous.sources[0].files[QStringLiteral("/games/b.nsp")];
    const auto current_stamp_b = Stamp{200, 3};
    const auto changed_paths = QStringList{QStringLiteral("/games/b.nsp")};
    CHECK(FileAffected(changed_paths, QStringLiteral("/games/a.nsp")) == false);
    CHECK(FileAffected(changed_paths, QStringLiteral("/games/b.nsp")) == true);
    CHECK(FileUnchanged(cached_a, {100, 1}, {}, true));
    CHECK(!FileUnchanged(cached_b, current_stamp_b, {}, true));
    CHECK(DirectoryStampMatches(previous.sources[0].directories[QStringLiteral("/games")],
                                Stamp{-1, 10}));
    CHECK(!DirectoryStampMatches(previous.sources[0].directories[QStringLiteral("/games")],
                                 Stamp{-1, 11}));

    Cache current = previous;
    current.sources[0].files[QStringLiteral("/games/b.nsp")].stamp = current_stamp_b;
    CHECK(SameVisibleRows(previous, current));
    current.sources[0].files[QStringLiteral("/games/b.nsp")].rows[0].patches =
        QStringLiteral("Update (2.0.0)");
    CHECK(!SameVisibleRows(previous, current));

    GameListScanGate::Gate gate;
    CHECK(gate.RequestLaunch() == GameListScanGate::Gate::Launch::Proceed);
    gate.BeginScan();
    CHECK(gate.Verifying());
    CHECK(!gate.ShowingSnapshot());
    CHECK(gate.RequestLaunch() == GameListScanGate::Gate::Launch::Proceed);
    gate.ShowSnapshot();
    CHECK(gate.ShowingSnapshot());
    CHECK(!gate.RowsReady());
    CHECK(!gate.DeferLaunch());
    gate.MarkRowsReady();
    CHECK(gate.RowsReady());
    CHECK(gate.DeferLaunch());
    CHECK(gate.RequestLaunch() == GameListScanGate::Gate::Launch::Wait);
    gate.ResetRows();
    CHECK(!gate.ShowingSnapshot());
    CHECK(!gate.RowsReady());
    CHECK(!gate.DeferLaunch());
    gate.Complete();
    CHECK(!gate.Verifying());
    CHECK(gate.ContentReady());
    CHECK(gate.RequestLaunch() == GameListScanGate::Gate::Launch::Proceed);
    gate.BeginScan();
    gate.ShowSnapshot();
    gate.MarkRowsReady();
    CHECK(gate.RequestLaunch() == GameListScanGate::Gate::Launch::Wait);
    gate.Complete();
    CHECK(gate.RequestLaunch() == GameListScanGate::Gate::Launch::Proceed);
    gate.BeginScan();
    gate.Stop();
    CHECK(!gate.Verifying());
}
