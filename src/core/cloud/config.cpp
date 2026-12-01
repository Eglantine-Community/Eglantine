// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "core/cloud/config.h"

#include <algorithm>
#include <span>
#include <string>
#include <system_error>

#include <nlohmann/json.hpp>

#include "common/uuid.h"
#include "core/cloud/local_files.h"

namespace Core::Cloud {

namespace fs = std::filesystem;
using Json = nlohmann::json;

namespace {
constexpr s64 FormatVersion = 1;

bool IsSafeId(std::string_view id) {
    if (id.empty() || id.size() > 64) {
        return false;
    }
    return std::ranges::all_of(id, [](char c) {
        return (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
               c == '-' || c == '_';
    });
}
} // Anonymous namespace

std::string NewId() {
    return Common::UUID::MakeRandom().RawString();
}

std::string PathToUtf8(const fs::path& path) {
    const std::u8string text = path.generic_u8string();
    return std::string{text.begin(), text.end()};
}

fs::path PathFromUtf8(std::string_view text) {
    return fs::path{std::u8string{text.begin(), text.end()}};
}

CloudConfig LoadCloudConfig(const fs::path& path) {
    CloudConfig config{};

    const auto data = ReadLocalFile(path);
    if (!data) {
        return config;
    }

    const Json parsed = Json::parse(
        std::string_view{reinterpret_cast<const char*>(data->data()), data->size()}, nullptr,
        false);
    if (parsed.is_discarded() || !parsed.is_object() ||
        parsed.value("format_version", s64{0}) != FormatVersion) {
        return config;
    }

    config.device_id = parsed.value("device_id", std::string{});
    if (!IsSafeId(config.device_id)) {
        config.device_id.clear();
    }

    const auto profiles = parsed.find("profiles");
    if (profiles == parsed.end() || !profiles->is_array()) {
        return config;
    }

    for (const Json& item : *profiles) {
        if (!item.is_object()) {
            continue;
        }
        CloudProfileLink link{};
        link.profile_id = item.value("profile_id", std::string{});
        link.name = item.value("name", std::string{});
        link.root = PathFromUtf8(item.value("root", std::string{}));
        link.account_uuid = item.value("account_uuid", std::string{});
        link.shared = item.value("shared", false);

        const auto provider = item.find("provider");
        if (provider != item.end() && provider->is_object()) {
            link.provider.kind = ParseProviderKind(provider->value("kind", std::string{"folder"}))
                                     .value_or(ProviderKind::Folder);
            link.provider.name = provider->value("name", std::string{});
            link.provider.url = provider->value("url", std::string{});
            link.provider.port = static_cast<u16>(provider->value("port", 0U));
            link.provider.path = provider->value("path", std::string{});
            link.provider.auth =
                ParseProviderAuth(provider->value("auth", std::string{"password"}))
                    .value_or(ProviderAuth::Password);
            link.provider.username = provider->value("username", std::string{});
            link.provider.password = provider->value("password", std::string{});
            link.provider.domain = provider->value("domain", std::string{});
            link.provider.private_key = provider->value("private_key", std::string{});
            link.provider.key_passphrase = provider->value("key_passphrase", std::string{});
            link.provider.allow_insecure = provider->value("allow_insecure", false);
        } else {
            // Older links only kept a folder.
            link.provider.kind = ProviderKind::Folder;
            link.provider.path = PathToUtf8(link.root);
        }
        if (link.provider.path.empty()) {
            link.provider.path = PathToUtf8(link.root);
        }
        // Network providers have no local folder, but they always have a host or a path.
        if (!IsSafeId(link.profile_id) ||
            (link.root.empty() && link.provider.path.empty() && link.provider.url.empty())) {
            continue;
        }
        config.profiles.push_back(std::move(link));
    }
    return config;
}

bool SaveCloudConfig(const fs::path& path, const CloudConfig& config) {
    Json profiles = Json::array();
    for (const CloudProfileLink& link : config.profiles) {
        const Json provider{
            {"kind", ToString(link.provider.kind)},
            {"name", link.provider.name},
            {"url", link.provider.url},
            {"port", link.provider.port},
            {"path", link.provider.path},
            {"auth", ToString(link.provider.auth)},
            {"username", link.provider.username},
            {"password", link.provider.password},
            {"domain", link.provider.domain},
            {"private_key", link.provider.private_key},
            {"key_passphrase", link.provider.key_passphrase},
            {"allow_insecure", link.provider.allow_insecure},
        };
        profiles.push_back(Json{
            {"profile_id", link.profile_id},
            {"name", link.name},
            {"root", PathToUtf8(link.root)},
            {"account_uuid", link.account_uuid},
            {"shared", link.shared},
            {"provider", provider},
        });
    }

    const Json json{
        {"format_version", FormatVersion},
        {"device_id", config.device_id},
        {"profiles", profiles},
    };
    const std::string text = json.dump(2);
    return WriteLocalFileAtomically(
        path, std::span<const u8>{reinterpret_cast<const u8*>(text.data()), text.size()});
}

} // namespace Core::Cloud
