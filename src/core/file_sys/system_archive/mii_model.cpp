// SPDX-FileCopyrightText: Copyright 2019 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <array>

#include "core/file_sys/system_archive/mii_model.h"
#include "core/file_sys/vfs/vfs_offset.h"
#include "core/file_sys/vfs/vfs_vector.h"

namespace FileSys::SystemArchive {

namespace MiiModelData {

constexpr std::array<u8, 0x10> NFTR_STANDARD{'N',  'F',  'T',  'R',  0x01, 0x00, 0x00, 0x00,
                                             0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00};
constexpr std::array<u8, 0x10> NFSR_STANDARD{'N',  'F',  'S',  'R',  0x01, 0x00, 0x00, 0x00,
                                             0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00};

constexpr auto TEXTURE_LOW_LINEAR = NFTR_STANDARD;
constexpr auto TEXTURE_LOW_SRGB = NFTR_STANDARD;
constexpr auto TEXTURE_MID_LINEAR = NFTR_STANDARD;
constexpr auto TEXTURE_MID_SRGB = NFTR_STANDARD;
constexpr auto SHAPE_HIGH = NFSR_STANDARD;
constexpr auto SHAPE_MID = NFSR_STANDARD;

}

VirtualDir MiiModel() {
    auto out = std::make_shared<VectorVfsDirectory>(std::vector<VirtualFile>{},
                                                    std::vector<VirtualDir>{}, "data");

    out->AddFile(MakeArrayFile(MiiModelData::TEXTURE_LOW_LINEAR, "NXTextureLowLinear.dat"));
    out->AddFile(MakeArrayFile(MiiModelData::TEXTURE_LOW_SRGB, "NXTextureLowSRGB.dat"));
    out->AddFile(MakeArrayFile(MiiModelData::TEXTURE_MID_LINEAR, "NXTextureMidLinear.dat"));
    out->AddFile(MakeArrayFile(MiiModelData::TEXTURE_MID_SRGB, "NXTextureMidSRGB.dat"));
    out->AddFile(MakeArrayFile(MiiModelData::TEXTURE_LOW_LINEAR, "OunceTextureLowLinear.dat"));
    out->AddFile(MakeArrayFile(MiiModelData::TEXTURE_LOW_SRGB, "OunceTextureLowSRGB.dat"));
    out->AddFile(MakeArrayFile(MiiModelData::TEXTURE_MID_LINEAR, "OunceTextureMidLinear.dat"));
    out->AddFile(MakeArrayFile(MiiModelData::TEXTURE_MID_SRGB, "OunceTextureMidSRGB.dat"));
    out->AddFile(MakeArrayFile(MiiModelData::TEXTURE_MID_LINEAR, "OunceTextureHighLinear.dat"));
    out->AddFile(MakeArrayFile(MiiModelData::TEXTURE_MID_SRGB, "OunceTextureHighSRGB.dat"));
    out->AddFile(MakeArrayFile(MiiModelData::SHAPE_HIGH, "ShapeHigh.dat"));
    out->AddFile(MakeArrayFile(MiiModelData::SHAPE_MID, "ShapeMid.dat"));

    return out;
}

VirtualDir AdaptSwitch1MiiModelForSwitch2(const VirtualDir& sw1_root) {
    if (!sw1_root) {
        return nullptr;
    }
    auto out = std::make_shared<VectorVfsDirectory>(sw1_root->GetFiles(),
                                                    sw1_root->GetSubdirectories(),
                                                    sw1_root->GetName());
    struct Alias {
        const char* ounce_name;
        const char* primary_nx;
        const char* fallback_nx;
    };
    constexpr std::array<Alias, 6> Aliases{{
        {"OunceTextureLowLinear.dat", "NXTextureLowLinear.dat", nullptr},
        {"OunceTextureLowSRGB.dat", "NXTextureLowSRGB.dat", nullptr},
        {"OunceTextureMidLinear.dat", "NXTextureMidLinear.dat", nullptr},
        {"OunceTextureMidSRGB.dat", "NXTextureMidSRGB.dat", nullptr},
        {"OunceTextureHighLinear.dat", "NXTextureHighLinear.dat", "NXTextureMidLinear.dat"},
        {"OunceTextureHighSRGB.dat", "NXTextureHighSRGB.dat", "NXTextureMidSRGB.dat"},
    }};
    for (const auto& alias : Aliases) {
        if (sw1_root->GetFile(alias.ounce_name) != nullptr) {
            continue;
        }
        auto src = sw1_root->GetFile(alias.primary_nx);
        if (!src && alias.fallback_nx != nullptr) {
            src = sw1_root->GetFile(alias.fallback_nx);
        }
        if (src) {
            out->AddFile(std::make_shared<OffsetVfsFile>(src, src->GetSize(), 0, alias.ounce_name));
        }
    }
    return out;
}

}
