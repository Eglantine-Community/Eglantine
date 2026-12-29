// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <cstring>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <utility>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "common/scope_exit.h"
#include "core/core.h"
#include "core/core_timing.h"
#include "core/file_sys/fssystem/fssystem_nca_header.h"
#include "core/file_sys/ips_layer.h"
#include "core/file_sys/nca_metadata.h"
#include "core/file_sys/registered_cache.h"
#include "core/file_sys/vfs/vfs_offset.h"
#include "core/file_sys/vfs/vfs_vector.h"
#include "core/hle/kernel/k_process.h"
#include "core/hle/kernel/k_thread.h"
#include "core/hle/kernel/kernel.h"
#include "core/hle/service/ns/read_only_application_control_data_interface.h"
#include "core/loader/nca.h"
#include "core/loader/nsp.h"
#include "tests/core/system_test_context.h"

namespace {

using namespace FileSys;

constexpr u64 TitleId = 0x0100ABCD00010000ULL;
constexpr u32 Empty = 0xFFFFFFFF;

template <typename T>
void Put(std::vector<u8>& out, size_t offset, const T& value) {
    if (out.size() < offset + sizeof(T)) {
        out.resize(offset + sizeof(T));
    }
    std::memcpy(out.data() + offset, &value, sizeof(T));
}

struct Entry {
    std::string name;
    std::vector<u8> data;
    u64 claimed_size = 0;
};

std::vector<u8> MakePfs0(const std::vector<Entry>& entries) {
    std::string strtab;
    for (const auto& entry : entries) {
        strtab += entry.name;
        strtab += '\0';
    }
    const auto count = static_cast<u32>(entries.size());
    std::vector<u8> out;
    Put(out, 0, Common::MakeMagic('P', 'F', 'S', '0'));
    Put(out, 4, count);
    Put(out, 8, static_cast<u32>(strtab.size()));
    out.resize(0x10 + count * 0x18);
    u64 offset = 0;
    u32 name_offset = 0;
    for (u32 i = 0; i < count; ++i) {
        const auto& entry = entries[i];
        const u64 size = entry.claimed_size != 0 ? entry.claimed_size : entry.data.size();
        Put(out, 0x10 + i * 0x18, offset);
        Put(out, 0x10 + i * 0x18 + 8, size);
        Put(out, 0x10 + i * 0x18 + 0x10, name_offset);
        offset += entry.data.size();
        name_offset += static_cast<u32>(entry.name.size() + 1);
    }
    out.insert(out.end(), strtab.begin(), strtab.end());
    for (const auto& entry : entries) {
        out.insert(out.end(), entry.data.begin(), entry.data.end());
    }
    return out;
}

std::vector<u8> MakeRomFS(const std::vector<Entry>& files) {
    std::vector<u8> dirs;
    const u32 root[] = {0, Empty, Empty, files.empty() ? Empty : 0U, 0, 0};
    for (size_t i = 0; i < std::size(root); ++i) {
        Put(dirs, i * 4, root[i]);
    }
    std::vector<u8> metas;
    std::vector<u8> data;
    for (size_t i = 0; i < files.size(); ++i) {
        const auto& file = files[i];
        const auto offset = static_cast<u32>(metas.size());
        const size_t entry_size = (0x20 + file.name.size() + 3) & ~size_t{3};
        const u32 sibling = i + 1 < files.size() ? static_cast<u32>(offset + entry_size) : Empty;
        Put(metas, offset, u32{0});
        Put(metas, offset + 4, sibling);
        Put(metas, offset + 8, static_cast<u64>(data.size()));
        Put(metas, offset + 0x10,
            file.claimed_size != 0 ? file.claimed_size : static_cast<u64>(file.data.size()));
        Put(metas, offset + 0x18, u32{0});
        Put(metas, offset + 0x1C, static_cast<u32>(file.name.size()));
        metas.insert(metas.end(), file.name.begin(), file.name.end());
        metas.resize(offset + entry_size);
        data.insert(data.end(), file.data.begin(), file.data.end());
    }
    const u64 dirs_offset = 0x50;
    const u64 files_offset = dirs_offset + dirs.size();
    const u64 data_offset = files_offset + metas.size();
    std::vector<u8> out;
    Put(out, 0x00, u64{0x50});
    Put(out, 0x18, dirs_offset);
    Put(out, 0x20, static_cast<u64>(dirs.size()));
    Put(out, 0x38, files_offset);
    Put(out, 0x40, static_cast<u64>(metas.size()));
    Put(out, 0x48, data_offset);
    out.insert(out.end(), dirs.begin(), dirs.end());
    out.insert(out.end(), metas.begin(), metas.end());
    out.insert(out.end(), data.begin(), data.end());
    return out;
}

std::vector<u8> MakeNca(NcaHeader::ContentType type, NcaFsHeader::FsType fs_type,
                        const std::vector<u8>& section, u32 claimed_sectors = 0) {
    NcaHeader header{};
    header.magic = NcaHeader::MagicDecrypted;
    header.content_type = type;
    header.program_id = TitleId;
    header.sdk_addon_version = 0x000C0000;
    header.fs_info[0].start_sector = 6;
    const auto sectors = static_cast<u32>((section.size() + 0x1FF) / 0x200);
    header.fs_info[0].end_sector = 6 + (claimed_sectors != 0 ? claimed_sectors : sectors);
    NcaFsHeader fs{};
    fs.version = 2;
    fs.fs_type = fs_type;
    fs.hash_type = NcaFsHeader::HashType::None;
    fs.encryption_type = NcaFsHeader::EncryptionType::None;
    std::vector<u8> bytes(0xC00);
    Put(bytes, 0, header);
    Put(bytes, sizeof(header), fs);
    bytes.insert(bytes.end(), section.begin(), section.end());
    bytes.resize(0xC00 + size_t{sectors} * 0x200);
    return bytes;
}

std::vector<u8> MakeMetaNca() {
    CNMTHeader header{};
    header.title_id = TitleId;
    header.type = TitleType::Application;
    header.table_offset = sizeof(OptionalHeader);
    header.number_content_entries = 2;
    ContentRecord program{};
    program.nca_id.fill(0x11);
    program.type = ContentRecordType::Program;
    ContentRecord control{};
    control.nca_id.fill(0x33);
    control.type = ContentRecordType::Control;
    const CNMT cnmt{header, {}, {program, control}, {}};
    return MakeNca(NcaHeader::ContentType::Meta, NcaFsHeader::FsType::PartitionFs,
                   MakePfs0({{"title.cnmt", cnmt.Serialize()}}));
}

std::vector<u8> Icon(size_t size = 0x3000) {
    std::vector<u8> icon(size);
    for (size_t i = 0; i < icon.size(); ++i) {
        icon[i] = static_cast<u8>(i * 7 + 1);
    }
    return icon;
}

std::vector<u8> Nacp() {
    std::vector<u8> nacp(0x4000);
    for (size_t i = 0; i < nacp.size(); ++i) {
        nacp[i] = static_cast<u8>(i * 3 + 5);
    }
    return nacp;
}

VirtualFile MakeControlNca(bool claimed) {
    std::vector<u8> bytes =
        MakeNca(NcaHeader::ContentType::Control, NcaFsHeader::FsType::RomFs,
                MakeRomFS({{"control.nacp", Nacp()},
                           {"icon_AmericanEnglish.dat", Icon(), claimed ? u64{1} << 39 : 0}}),
                claimed ? u32{1} << 31 : 0);
    VirtualFile file = std::make_shared<VectorVfsFile>(std::move(bytes), "control.nca");
    if (claimed) {
        file = std::make_shared<OffsetVfsFile>(std::move(file), size_t{1} << 41, 0);
    }
    return file;
}

VirtualFile MakeNsp(bool claimed, size_t icon_size = 0x3000) {
    const std::vector<u8> romfs =
        MakeRomFS({{"control.nacp", std::vector<u8>(0x4000)},
                   {"icon_AmericanEnglish.dat", Icon(icon_size), claimed ? u64{1} << 39 : 0}});
    const std::vector<u8> control =
        MakeNca(NcaHeader::ContentType::Control, NcaFsHeader::FsType::RomFs, romfs,
                claimed ? u32{1} << 31 : 0);
    const std::vector<u8> program =
        MakeNca(NcaHeader::ContentType::Program, NcaFsHeader::FsType::PartitionFs,
                MakePfs0({{"main", std::vector<u8>(0x100)}, {"main.npdm", std::vector<u8>(0x80)}}));
    return std::make_shared<VectorVfsFile>(
        MakePfs0({{"meta.cnmt.nca", MakeMetaNca()},
                  {std::string(32, '1') + ".nca", program},
                  {std::string(32, '3') + ".nca", control, claimed ? u64{1} << 41 : 0}}),
        "test.nsp");
}

VirtualFile MakeProgramNca(u64 heap_size, bool claimed, size_t npdm_size = 0x80) {
    std::vector<u8> npdm(npdm_size);
    if (npdm_size >= 0x30) {
        Put(npdm, 0x28, heap_size);
    }
    std::vector<u8> bytes =
        MakeNca(NcaHeader::ContentType::Program, NcaFsHeader::FsType::PartitionFs,
                MakePfs0({{"main", std::vector<u8>(0x100)},
                          {"main.npdm", npdm, claimed ? u64{1} << 39 : 0}}),
                claimed ? u32{1} << 31 : 0);
    VirtualFile file = std::make_shared<VectorVfsFile>(std::move(bytes), "program.nca");
    if (claimed) {
        file = std::make_shared<OffsetVfsFile>(std::move(file), size_t{1} << 41, 0);
    }
    return file;
}

class ClaimingVfsFile final : public VfsFile {
public:
    ClaimingVfsFile(std::vector<u8> bytes_, std::size_t claimed_size_)
        : bytes(std::move(bytes_)), claimed_size(claimed_size_) {}

    std::string GetName() const override {
        return "claiming";
    }
    std::size_t GetSize() const override {
        return claimed_size;
    }
    bool Resize(std::size_t) override {
        return false;
    }
    VirtualDir GetContainingDirectory() const override {
        return nullptr;
    }
    bool IsWritable() const override {
        return false;
    }
    bool IsReadable() const override {
        return true;
    }
    std::size_t Read(u8* data, std::size_t length, std::size_t offset) const override {
        max_request = (std::max)(max_request, length);
        if (offset >= bytes.size()) {
            return 0;
        }
        const auto read = (std::min)(length, bytes.size() - offset);
        std::memcpy(data, bytes.data() + offset, read);
        return read;
    }
    std::size_t Write(const u8*, std::size_t, std::size_t) override {
        return 0;
    }
    bool Rename(std::string_view) override {
        return false;
    }

    std::vector<u8> bytes;
    std::size_t claimed_size;
    mutable std::size_t max_request{};
};

}

TEST_CASE("ReadDeliveredBytes stops at the delivered bytes without claiming sizes",
          "[core][vfs][delivered_reads]") {
    std::vector<u8> small(0x30);
    for (size_t i = 0; i < small.size(); ++i) {
        small[i] = static_cast<u8>(i + 1);
    }
    ClaimingVfsFile prefix{small, size_t{1} << 40};
    const auto first = ReadDeliveredBytes(prefix, 0x30);
    CHECK(first == small);
    CHECK(prefix.max_request == 0x30);

    std::vector<u8> large(0x10000 + 123);
    for (size_t i = 0; i < large.size(); ++i) {
        large[i] = static_cast<u8>(i * 11 + 3);
    }
    ClaimingVfsFile claimed{large, size_t{1} << 40};
    const auto delivered = ReadDeliveredBytes(claimed, size_t{1} << 40);
    CHECK(delivered == large);
    CHECK(claimed.max_request <= 0x20000);

    const auto sliced = ReadDeliveredBytes(claimed, 16, 4);
    REQUIRE(sliced.size() == 16);
    CHECK(std::equal(sliced.begin(), sliced.end(), large.begin() + 4));
    CHECK(ReadDeliveredBytes(claimed, 16, size_t{1} << 40).empty());
    CHECK(ReadDeliveredBytes(claimed, 0).empty());
}

TEST_CASE("The NCA loader reads main.npdm's heap size, also from an entry that claims more than "
          "its NCA holds",
          "[core][loader][delivered_reads]") {
    constexpr u64 heap_size = 0x50000000;
    for (const bool claimed : {false, true}) {
        INFO("claimed " << claimed);
        ScopedSystemTestContext environment;
        Core::System system;
        system.Initialize();
        Kernel::KProcess process{system.Kernel()};
        Loader::AppLoader_NCA loader{MakeProgramNca(heap_size, claimed)};
        (void)loader.Load(process, system);
        CHECK(process.GetPointerBufferSize() == 0x10000);
    }
    ScopedSystemTestContext environment;
    Core::System system;
    system.Initialize();
    Kernel::KProcess process{system.Kernel()};
    Loader::AppLoader_NCA loader{MakeProgramNca(heap_size, false, 0x20)};
    (void)loader.Load(process, system);
    CHECK(process.GetPointerBufferSize() == 0x8000);
}

TEST_CASE("A package's icon reads back exactly, also past the first steps of a read",
          "[core][loader][delivered_reads]") {
    for (const size_t size : {size_t{0x3000}, size_t{0x18000}}) {
        INFO("icon size " << size);
        ScopedSystemTestContext environment;
        Core::System system;
        system.SetContentProvider(std::make_unique<ContentProviderUnion>());
        Loader::AppLoader_NSP loader{MakeNsp(false, size), system.GetFileSystemController(),
                                     system.GetContentProvider(), TitleId, 0};
        std::vector<u8> icon;
        REQUIRE(loader.ReadIcon(icon) == Loader::ResultStatus::Success);
        CHECK(icon == Icon(size));
        std::vector<u8> original;
        REQUIRE(loader.ReadOriginalIcon(original) == Loader::ResultStatus::Success);
        CHECK(original == Icon(size));
    }
}

TEST_CASE("A package's icon entry that claims more than its NCA holds is read as far as the "
          "bytes arrive",
          "[core][loader][delivered_reads]") {
    ScopedSystemTestContext environment;
    Core::System system;
    system.SetContentProvider(std::make_unique<ContentProviderUnion>());
    Loader::AppLoader_NSP loader{MakeNsp(true), system.GetFileSystemController(),
                                 system.GetContentProvider(), TitleId, 0};
    std::vector<u8> icon;
    REQUIRE(loader.ReadIcon(icon) == Loader::ResultStatus::Success);
    const std::vector<u8> expected = Icon();
    REQUIRE(icon.size() < 0x10000);
    REQUIRE(icon.size() >= expected.size());
    CHECK(std::equal(expected.begin(), expected.end(), icon.begin()));
    std::vector<u8> original;
    REQUIRE(loader.ReadOriginalIcon(original) == Loader::ResultStatus::Success);
    CHECK(original == icon);
}

TEST_CASE("PatchIPS reads a base entry that claims more than it delivers",
          "[core][file_sys][delivered_reads]") {
    const std::vector<u8> base{0x10, 0x20, 0x30, 0x40};
    const std::vector<u8> patch{'P', 'A', 'T', 'C', 'H',
                                0x00, 0x00, 0x02,
                                0x00, 0x01,
                                0x99,
                                'E', 'O', 'F'};
    VirtualFile in = std::make_shared<VectorVfsFile>(base, "base.bin");
    in = std::make_shared<OffsetVfsFile>(std::move(in), size_t{1} << 40, 0);
    const auto ips = std::make_shared<VectorVfsFile>(patch, "patch.ips");
    const auto patched = PatchIPS(in, ips);
    REQUIRE(patched != nullptr);
    const auto out = patched->ReadAllBytes();
    CHECK(out == std::vector<u8>{0x10, 0x20, 0x99, 0x40});
}

TEST_CASE("NS hands a guest a package's control data, and only what a claimed icon holds",
          "[core][ns][delivered_reads]") {
    ScopedSystemTestContext environment;
    Core::System system;
    system.Initialize();
    auto& kernel = system.Kernel();
    Kernel::KThread thread{kernel};
    REQUIRE(Kernel::KThread::InitializeDummyThread(system, &thread, nullptr).IsSuccess());
    kernel.SetCurrentEmuThread(&thread);
    kernel.Initialize();
    SCOPE_EXIT {
        system.CoreTiming().ClearPendingEvents();
        kernel.Shutdown();
        kernel.SetCurrentEmuThread(nullptr);
        kernel.UnregisterKernelObject(&thread);
    };

    const std::vector<u8> nacp = Nacp();
    const std::vector<u8> icon = Icon();
    for (const bool claimed : {false, true}) {
        INFO("claimed " << claimed);
        FileSys::ManualContentProvider provider;
        provider.AddEntry(TitleType::Application, ContentRecordType::Control, TitleId,
                          MakeControlNca(claimed));
        system.SetContentProvider(std::make_unique<ContentProviderUnion>());
        system.RegisterContentProvider(ContentProviderUnionSlot::FrontendManual, &provider);
        Service::NS::IReadOnlyApplicationControlDataInterface ns{system};

        const auto check = [&](const std::vector<u8>& buffer, u64 total) {
            REQUIRE(total >= nacp.size() + icon.size());
            const size_t delivered = total - nacp.size();
            if (claimed) {
                CHECK(delivered < icon.size() + 0x200);
            } else {
                CHECK(delivered == icon.size());
            }
            CHECK(std::equal(nacp.begin(), nacp.end(), buffer.begin()));
            CHECK(std::equal(icon.begin(), icon.end(), buffer.begin() + nacp.size()));
            CHECK(std::all_of(buffer.begin() + total, buffer.end(), [](u8 b) { return b == 0; }));
        };
        {
            std::vector<u8> buffer(0x4000 + 0x20000, 0xEE);
            u64 total{};
            REQUIRE(ns.GetApplicationControlData2(std::span<u8>{buffer}, &total,
                                                  Service::NS::ApplicationControlSource::Storage, 0,
                                                  0, TitleId)
                        .IsSuccess());
            CHECK((total & 0xFFFFFFFF) == 0);
            check(buffer, total >> 32);
        }
        {
            std::vector<u8> buffer(0x4000 + 0x20000, 0xEE);
            u32 flags_a{};
            u32 flags_b{};
            u32 actual{};
            REQUIRE(ns.GetApplicationControlData3(
                          std::span<u8>{buffer}, &flags_a, &flags_b, &actual,
                          Service::NS::ApplicationControlSource::Storage, 0, 0, TitleId)
                        .IsSuccess());
            check(buffer, actual);
        }
        system.RegisterContentProvider(ContentProviderUnionSlot::FrontendManual, nullptr);
    }
}
