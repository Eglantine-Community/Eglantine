// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <cstring>
#include <memory>
#include <string_view>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "common/common_funcs.h"
#include "core/file_sys/kernel_executable.h"
#include "core/file_sys/vfs/vfs_vector.h"
#include "core/loader/loader.h"

namespace {

using namespace FileSys;

void Put32(std::vector<u8>& out, std::size_t offset, u32 value) {
    std::memcpy(out.data() + offset, &value, sizeof(value));
}

}

TEST_CASE("KIP does not allocate backing for empty non-code sections", "[core][file_sys][kip]") {
    constexpr std::string_view text = "text";
    constexpr u32 bss_size = 0x10000000;
    std::vector<u8> bytes(0x100);
    Put32(bytes, 0, Common::MakeMagic('K', 'I', 'P', '1'));
    Put32(bytes, 0x24, static_cast<u32>(text.size()));
    Put32(bytes, 0x28, static_cast<u32>(text.size()));
    Put32(bytes, 0x50, 0x1000);
    Put32(bytes, 0x54, bss_size);
    Put32(bytes, 0x64, 0x00100000);
    Put32(bytes, 0x74, 0x00100000);
    bytes.insert(bytes.end(), text.begin(), text.end());

    const KIP kip{std::make_shared<VectorVfsFile>(std::move(bytes), "test.kip")};
    REQUIRE(kip.GetStatus() == Loader::ResultStatus::Success);
    CHECK(std::ranges::equal(kip.GetTextSection(), text));
    CHECK(kip.GetBSSOffset() == 0x1000);
    CHECK(kip.GetBSSSize() == bss_size);
    CHECK(kip.GetSectionDecompressed(3).empty());
    CHECK(kip.GetSectionDecompressed(4).empty());
    CHECK(kip.GetSectionDecompressed(5).empty());
}

TEST_CASE("KIP keeps zero-filled backing for empty code and data sections",
          "[core][file_sys][kip]") {
    std::vector<u8> bytes(0x100);
    Put32(bytes, 0, Common::MakeMagic('K', 'I', 'P', '1'));
    Put32(bytes, 0x34, 0x80);
    Put32(bytes, 0x44, 0x40);

    const KIP kip{std::make_shared<VectorVfsFile>(std::move(bytes), "test.kip")};
    REQUIRE(kip.GetStatus() == Loader::ResultStatus::Success);
    CHECK(kip.GetRODataSection().size() == 0x80);
    CHECK(kip.GetDataSection().size() == 0x40);
    CHECK(std::ranges::all_of(kip.GetRODataSection(), [](u8 byte) { return byte == 0; }));
    CHECK(std::ranges::all_of(kip.GetDataSection(), [](u8 byte) { return byte == 0; }));
}
