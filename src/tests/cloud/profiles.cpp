// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <catch2/catch_test_macros.hpp>

#include <cstdio>
#include <filesystem>
#include <string>

#include "core/cloud/config.h"
#include "core/cloud/manager.h"
#include "core/cloud/manifest.h"

namespace {
namespace fs = std::filesystem;
using namespace Core::Cloud;

class TempDirectory {
public:
    TempDirectory() {
        static u64 counter = 0;
        path = fs::temp_directory_path() / ("eglantine-profile-test-" + std::to_string(++counter) +
                                            "-" + std::to_string(reinterpret_cast<uintptr_t>(this)));
        fs::create_directories(path);
    }

    ~TempDirectory() {
        std::error_code ignored;
        fs::remove_all(path, ignored);
    }

    TempDirectory(const TempDirectory&) = delete;
    TempDirectory& operator=(const TempDirectory&) = delete;

    fs::path path;
};

fs::path ConfigPath(const TempDirectory& directory) {
    return directory.path / "cloud" / "profiles.json";
}
} // Anonymous namespace

TEST_CASE("The first run makes a device id and keeps it", "[cloud][profiles]") {
    const TempDirectory directory;
    const fs::path config_path = ConfigPath(directory);

    Manager manager{config_path};
    REQUIRE(manager.Load());
    CHECK(manager.DeviceId().size() == 32);
    CHECK(fs::exists(config_path));

    const std::string device_id = manager.DeviceId();
    Manager reloaded{config_path};
    REQUIRE(reloaded.Load());
    CHECK(reloaded.DeviceId() == device_id);
}

TEST_CASE("Creating a cloud folder writes its profile", "[cloud][profiles]") {
    const TempDirectory directory;
    const fs::path root = directory.path / "shared";
    fs::create_directories(root);

    Manager manager{ConfigPath(directory)};
    REQUIRE(manager.Load());

    CloudProfileLink link{};
    const Status added = manager.AddProfile(root, true, "Chaos", link);
    INFO(added.message);
    REQUIRE(added);

    CHECK(link.shared);
    CHECK(link.name == "Chaos");
    CHECK(link.account_uuid.size() == 32);
    CHECK(fs::exists(root / "profile.json"));

    Profile profile{};
    REQUIRE(manager.ReadProfileAt(root, profile));
    CHECK(profile.profile_id == link.profile_id);
    CHECK(profile.name == "Chaos");
    CHECK(profile.shared);
    CHECK(profile.account_uuid == link.account_uuid);
    CHECK(profile.creator_device_id == manager.DeviceId());

    // The link survives a restart.
    Manager reloaded{ConfigPath(directory)};
    REQUIRE(reloaded.Load());
    REQUIRE(reloaded.Config().profiles.size() == 1);
    CHECK(reloaded.Config().profiles[0].profile_id == link.profile_id);
    CHECK(reloaded.Config().profiles[0].root == root);
}

TEST_CASE("Joining a friend's cloud folder uses their account id", "[cloud][profiles]") {
    const TempDirectory directory;
    const fs::path root = directory.path / "friend";
    fs::create_directories(root);

    // Written by the friend's PC.
    Profile theirs{};
    theirs.profile_id = "0123456789abcdef0123456789abcdef";
    theirs.name = "Zelda";
    theirs.shared = true;
    theirs.account_uuid = "fedcba9876543210fedcba9876543210";
    theirs.creator_device_id = "their-device";

    const std::string text = SerializeProfile(theirs);
    {
        FILE* file = std::fopen((root / "profile.json").string().c_str(), "wb");
        REQUIRE(file != nullptr);
        std::fwrite(text.data(), 1, text.size(), file);
        std::fclose(file);
    }

    Manager manager{ConfigPath(directory)};
    REQUIRE(manager.Load());

    CloudProfileLink link{};
    REQUIRE(manager.AddProfile(root, false, {}, link));
    CHECK(link.profile_id == theirs.profile_id);
    CHECK(link.account_uuid == theirs.account_uuid);
    CHECK(link.name == "Zelda");

    // Joining twice is refused.
    CloudProfileLink again{};
    CHECK(manager.AddProfile(root, false, {}, again).error == Error::PreconditionFailed);

    // So is the same folder under another path spelling.
    const fs::path alias = root / ".";
    CloudProfileLink third{};
    CHECK(manager.AddProfile(alias, false, {}, third).error == Error::PreconditionFailed);
}

TEST_CASE("A plain folder is not a cloud account", "[cloud][profiles]") {
    const TempDirectory directory;
    const fs::path root = directory.path / "just a folder";
    fs::create_directories(root);

    Manager manager{ConfigPath(directory)};
    REQUIRE(manager.Load());

    CloudProfileLink link{};
    CHECK(manager.AddProfile(root, false, {}, link).error == Error::NotFound);
    CHECK(manager.AddProfile(directory.path / "missing", true, "Chaos", link).error ==
          Error::NotFound);
    CHECK(manager.AddProfile(root, true, "", link).error == Error::Protocol);
}

TEST_CASE("Removing a cloud account leaves the folder alone", "[cloud][profiles]") {
    const TempDirectory directory;
    const fs::path root = directory.path / "shared";
    fs::create_directories(root);

    Manager manager{ConfigPath(directory)};
    REQUIRE(manager.Load());

    CloudProfileLink link{};
    REQUIRE(manager.AddProfile(root, true, "Chaos", link));
    REQUIRE(manager.RemoveProfile(link.profile_id));

    CHECK(manager.Config().profiles.empty());
    CHECK(fs::exists(root / "profile.json"));

    Manager reloaded{ConfigPath(directory)};
    REQUIRE(reloaded.Load());
    CHECK(reloaded.Config().profiles.empty());
    CHECK(manager.RemoveProfile(link.profile_id).error == Error::NotFound);
}
