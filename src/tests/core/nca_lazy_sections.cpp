// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <cstring>
#include <memory>
#include <string>
#include <utility>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "common/common_funcs.h"
#include "core/file_sys/content_archive.h"
#include "core/file_sys/fssystem/fssystem_nca_file_system_driver.h"
#include "core/file_sys/fssystem/fssystem_nca_header.h"
#include "core/file_sys/vfs/vfs_vector.h"
#include "core/loader/loader.h"

namespace {

using namespace FileSys;

template <typename T>
void Put(std::vector<u8>& out, std::size_t offset, const T& value) {
    if (out.size() < offset + sizeof(T)) {
        out.resize(offset + sizeof(T));
    }
    std::memcpy(out.data() + offset, &value, sizeof(T));
}

std::vector<u8> MakePfs0(const std::vector<std::string>& names) {
    std::string strtab;
    std::vector<u32> name_offsets;
    for (const auto& name : names) {
        name_offsets.push_back(static_cast<u32>(strtab.size()));
        strtab += name;
        strtab += '\0';
    }

    const u32 num_entries = static_cast<u32>(names.size());
    std::vector<u8> out;
    Put(out, 0, Common::MakeMagic('P', 'F', 'S', '0'));
    Put(out, 4, num_entries);
    Put(out, 8, static_cast<u32>(strtab.size()));
    out.resize(0x10 + num_entries * 0x18);
    for (u32 i = 0; i < num_entries; ++i) {
        Put(out, 0x10 + i * 0x18 + 0x10, name_offsets[i]);
    }
    out.insert(out.end(), strtab.begin(), strtab.end());
    return out;
}

std::vector<u8> MakePfs0WithFiles(
    const std::vector<std::pair<std::string, std::vector<u8>>>& files) {
    std::vector<std::string> names;
    for (const auto& file : files) {
        names.push_back(file.first);
    }
    auto out = MakePfs0(names);
    u64 offset = 0;
    for (std::size_t i = 0; i < files.size(); ++i) {
        const u64 size = files[i].second.size();
        Put(out, 0x10 + i * 0x18, offset);
        Put(out, 0x10 + i * 0x18 + 8, size);
        offset += size;
    }
    for (const auto& file : files) {
        out.insert(out.end(), file.second.begin(), file.second.end());
    }
    return out;
}

class FarthestRead final : public VectorVfsFile {
public:
    explicit FarthestRead(std::vector<u8> data) : VectorVfsFile(std::move(data), "test.nca") {}

    std::size_t Read(u8* out, std::size_t size, std::size_t offset) const override {
        farthest = std::max(farthest, offset + size);
        return VectorVfsFile::Read(out, size, offset);
    }

    mutable std::size_t farthest{};
};

}

TEST_CASE("NCA opens a section only when it is used", "[core][file_sys]") {
    constexpr u32 LogoSector = 0x1006;
    std::vector<u8> bytes(0xC00);
    NcaHeader header{};
    header.magic = NcaHeader::MagicDecrypted;
    header.content_type = NcaHeader::ContentType::Program;
    header.sdk_addon_version = 0x000C0000;
    header.fs_info[0].start_sector = 6;
    header.fs_info[0].end_sector = 0x26;
    header.fs_info[1].start_sector = LogoSector;
    header.fs_info[1].end_sector = LogoSector + 0x20;
    std::memcpy(bytes.data(), &header, sizeof(header));
    NcaFsHeader fs{};
    fs.version = 2;
    fs.fs_type = NcaFsHeader::FsType::PartitionFs;
    fs.hash_type = NcaFsHeader::HashType::None;
    fs.encryption_type = NcaFsHeader::EncryptionType::None;
    std::memcpy(bytes.data() + sizeof(header), &fs, sizeof(fs));
    std::memcpy(bytes.data() + sizeof(header) + sizeof(fs), &fs, sizeof(fs));

    const auto exefs = MakePfs0WithFiles({{"main", std::vector<u8>(0x10)}, {"main.npdm", {}}});
    const auto logo =
        MakePfs0WithFiles({{"NintendoLogo.png", std::vector<u8>(0x10)}, {"StartupMovie.gif", {}}});
    bytes.resize(std::size_t{LogoSector + 0x20} * 0x200);
    std::copy(exefs.begin(), exefs.end(), bytes.begin() + 0xC00);
    std::copy(logo.begin(), logo.end(), bytes.begin() + std::size_t{LogoSector} * 0x200);

    const auto file = std::make_shared<FarthestRead>(std::move(bytes));
    const NCA nca{file};
    REQUIRE(nca.GetStatus() == Loader::ResultStatus::Success);
    REQUIRE(nca.GetExeFS() != nullptr);
    CHECK(file->farthest <= std::size_t{LogoSector} * 0x200);

    REQUIRE(nca.GetLogoPartition() != nullptr);
    CHECK(file->farthest > std::size_t{LogoSector} * 0x200);
    CHECK(nca.GetSubdirectories().size() == 2);
}
