// SPDX-FileCopyrightText: Copyright 2019 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <cstring>
#include <span>
#include <vector>

#include "core/file_sys/system_archive/shared_font.h"
#include "core/file_sys/system_archive/xspe_plfont.h"
#include "core/file_sys/vfs/vfs_vector.h"
#include "core/hle/service/ns.h"

namespace FileSys::SystemArchive {

namespace {

using Service::NS::SharedFontType;

std::span<const u8> Font(SharedFontType type) {
    const auto index = static_cast<std::size_t>(type);
    return {xspe_pl_font[index], xspe_pl_font_size[index]};
}

VirtualFile PackBFTTF(std::span<const u8> data, const std::string& name) {
    std::vector<u32> vec((data.size() + sizeof(u32) - 1) / sizeof(u32));
    std::memcpy(vec.data(), data.data(), data.size());

    std::vector<u8> bfttf(vec.size() * sizeof(u32) + sizeof(u64));

    size_t offset = 0;
    Service::NS::EncryptSharedFont(vec, bfttf, offset);
    return std::make_shared<VectorVfsFile>(std::move(bfttf), name);
}

std::vector<u8> WithButtons(SharedFontType type) {
    auto merged = Service::NS::MergeGlyphs(
        Font(type), Font(SharedFontType::NintendoExtended), Service::NS::BUTTON_GLYPHS);
    if (merged.empty()) {
        merged.assign(Font(type).begin(), Font(type).end());
    }
    return merged;
}

VirtualFile PackTextFont(SharedFontType type, const std::string& name) {
    return PackBFTTF(WithButtons(type), name);
}

VirtualFile PackStandardFont(const std::string& name) {
    const auto font = WithButtons(SharedFontType::JapanUSEuropeStandard);
    const auto merged = Service::NS::MergeFallbackGlyphs(
        font, {eglantine_fallback_font, eglantine_fallback_font_size});
    return PackBFTTF(merged.empty() ? font : merged, name);
}

}

VirtualDir FontNintendoExtension() {
    return std::make_shared<VectorVfsDirectory>(
        std::vector<VirtualFile>{
            PackBFTTF(Font(SharedFontType::NintendoExtended), "nintendo_ext_003.bfttf"),
            PackBFTTF(Font(SharedFontType::NintendoExtended), "nintendo_ext2_003.bfttf"),
        },
        std::vector<VirtualDir>{});
}

VirtualDir FontStandard() {
    return std::make_shared<VectorVfsDirectory>(
        std::vector<VirtualFile>{
            PackStandardFont("nintendo_udsg-r_std_003.bfttf"),
        },
        std::vector<VirtualDir>{});
}

VirtualDir FontKorean() {
    return std::make_shared<VectorVfsDirectory>(
        std::vector<VirtualFile>{
            PackTextFont(SharedFontType::KoreanHangul, "nintendo_udsg-r_ko_003.bfttf"),
        },
        std::vector<VirtualDir>{});
}

VirtualDir FontChineseTraditional() {
    return std::make_shared<VectorVfsDirectory>(
        std::vector<VirtualFile>{
            PackTextFont(SharedFontType::ChineseTraditional,
                         "nintendo_udjxh-db_zh-tw_003.bfttf"),
        },
        std::vector<VirtualDir>{});
}

VirtualDir FontChineseSimple() {
    return std::make_shared<VectorVfsDirectory>(
        std::vector<VirtualFile>{
            PackTextFont(SharedFontType::ChineseSimplified,
                         "nintendo_udsg-r_org_zh-cn_003.bfttf"),
            PackTextFont(SharedFontType::ExtendedChineseSimplified,
                         "nintendo_udsg-r_ext_zh-cn_003.bfttf"),
        },
        std::vector<VirtualDir>{});
}

}
