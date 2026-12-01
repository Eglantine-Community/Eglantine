// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "core/cloud/manager.h"

#include <algorithm>
#include <span>
#include <string>
#include <system_error>
#include <utility>

#include "core/cloud/local_files.h"

namespace Core::Cloud {

namespace fs = std::filesystem;

namespace {
constexpr std::string_view ProfileFileName = "profile.json";
} // Anonymous namespace

Manager::Manager(fs::path config_path_) : config_path{std::move(config_path_)} {}

Status Manager::Load() {
    config = LoadCloudConfig(config_path);
    if (!config.device_id.empty()) {
        return Status::Ok();
    }

    config.device_id = NewId();
    return Save();
}

Status Manager::Save() {
    return SaveCloudConfig(config_path, config)
               ? Status::Ok()
               : Status::Fail(Error::Io, "cannot write " + config_path.string());
}

Status Manager::ReadProfileAt(const fs::path& root, Profile& out) const {
    if (root.empty()) {
        return Status::Fail(Error::Protocol, "no folder given");
    }

    const auto data = ReadLocalFile(root / ProfileFileName);
    if (!data) {
        return Status::Fail(Error::NotFound, "no profile.json in this folder");
    }

    std::string error;
    const auto profile = ParseProfile(
        std::string_view{reinterpret_cast<const char*>(data->data()), data->size()}, error);
    if (!profile) {
        return Status::Fail(Error::Protocol, error);
    }

    out = *profile;
    return Status::Ok();
}

Status Manager::AddProfile(const fs::path& root, bool create, std::string_view name,
                           CloudProfileLink& out, std::string_view account_uuid,
                           const ProviderConfig& provider) {
    std::error_code ec;
    if (root.empty() || !fs::is_directory(root, ec)) {
        return Status::Fail(Error::NotFound, "that folder does not exist");
    }

    Profile profile{};
    const Status read = ReadProfileAt(root, profile);
    if (!read && read.error != Error::NotFound) {
        return read;
    }

    // The same folder may be picked twice, which is harmless when it holds the same profile.
    for (const CloudProfileLink& link : config.profiles) {
        bool same_folder = link.root == root;
        if (!same_folder) {
            std::error_code same;
            same_folder = fs::equivalent(link.root, root, same) && !same;
        }
        if (!same_folder) {
            continue;
        }
        if (read && link.profile_id == profile.profile_id) {
            out = link;
            return Status::Ok();
        }
        return Status::Fail(Error::PreconditionFailed, "that folder is already added");
    }

    if (read) {
        if (std::ranges::any_of(config.profiles, [&](const CloudProfileLink& link) {
                return link.profile_id == profile.profile_id;
            })) {
            return Status::Fail(Error::PreconditionFailed, "that cloud account is already added");
        }
        if (profile.shared && profile.account_uuid.empty()) {
            return Status::Fail(Error::Protocol, "the shared profile has no account id");
        }
    } else {
        if (!create) {
            return Status::Fail(Error::NotFound, "no profile.json in this folder");
        }
        if (name.empty()) {
            return Status::Fail(Error::Protocol, "the name is empty");
        }

        profile.profile_id = NewId();
        profile.name = std::string{name};
        profile.shared = true;
        profile.account_uuid =
            account_uuid.empty() ? NewId() : std::string{account_uuid};
        profile.creator_device_id = config.device_id;

        const std::string text = SerializeProfile(profile);
        if (!WriteLocalFileAtomically(
                root / ProfileFileName,
                std::span<const u8>{reinterpret_cast<const u8*>(text.data()), text.size()})) {
            return Status::Fail(Error::Io, "cannot write profile.json");
        }
    }

    CloudProfileLink link{};
    link.profile_id = profile.profile_id;
    link.name = profile.name;
    link.root = root;
    link.account_uuid = profile.account_uuid;
    link.shared = profile.shared;
    link.provider = provider;
    if (link.provider.kind == ProviderKind::Folder && link.provider.path.empty()) {
        link.provider.path = PathToUtf8(root);
    }

    config.profiles.push_back(link);
    if (const Status saved = Save(); !saved) {
        config.profiles.pop_back();
        return saved;
    }

    out = std::move(link);
    return Status::Ok();
}

Status Manager::AddProviderLink(const ProviderConfig& provider, std::string_view name,
                                CloudProfileLink& out, std::string_view account_uuid) {
    if (name.empty()) {
        return Status::Fail(Error::Protocol, "the name is empty");
    }
    if (provider.IsLocal()) {
        return Status::Fail(Error::Protocol, "local folders are linked with AddProfile");
    }
    for (const CloudProfileLink& link : config.profiles) {
        if (link.provider.kind == provider.kind && link.provider.url == provider.url &&
            link.provider.path == provider.path) {
            return Status::Fail(Error::PreconditionFailed, "that provider is already added");
        }
    }

    CloudProfileLink link{};
    link.profile_id = NewId();
    link.name = std::string{name};
    link.account_uuid = account_uuid.empty() ? NewId() : std::string{account_uuid};
    link.shared = true;
    link.provider = provider;

    config.profiles.push_back(link);
    if (const Status saved = Save(); !saved) {
        config.profiles.pop_back();
        return saved;
    }

    out = std::move(link);
    return Status::Ok();
}

Status Manager::RemoveProfile(std::string_view profile_id) {
    const auto it = std::ranges::find(config.profiles, profile_id, &CloudProfileLink::profile_id);
    if (it == config.profiles.end()) {
        return Status::Fail(Error::NotFound, "no such cloud account");
    }

    config.profiles.erase(it);
    return Save();
}

std::optional<CloudProfileLink> Manager::Find(std::string_view profile_id) const {
    const auto it = std::ranges::find(config.profiles, profile_id, &CloudProfileLink::profile_id);
    if (it == config.profiles.end()) {
        return std::nullopt;
    }
    return *it;
}

} // namespace Core::Cloud
