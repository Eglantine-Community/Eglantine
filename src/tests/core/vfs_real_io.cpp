// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <filesystem>
#include <string>
#include <thread>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "common/fs/file.h"
#include "core/file_sys/vfs/vfs_real.h"

namespace {

namespace fs = std::filesystem;

struct TempDir {
    fs::path path = fs::temp_directory_path() /
                    ("vfs-read-at-" +
                     std::to_string(std::chrono::steady_clock::now().time_since_epoch().count()));
    TempDir() {
        fs::create_directories(path);
    }
    ~TempDir() {
        std::error_code ec;
        fs::remove_all(path, ec);
    }
};

std::vector<u8> Pattern(std::size_t size) {
    std::vector<u8> bytes(size);
    for (std::size_t i = 0; i < size; ++i) {
        bytes[i] = static_cast<u8>((i * 37 + (i >> 8) * 11) & 0xff);
    }
    return bytes;
}

void WriteFile(const fs::path& path, const std::vector<u8>& bytes) {
    Common::FS::IOFile file{path, Common::FS::FileAccessMode::Write, Common::FS::FileType::BinaryFile};
    REQUIRE(file.IsOpen());
    REQUIRE(file.WriteSpan<u8>(bytes) == bytes.size());
    REQUIRE(file.Close());
}

}

TEST_CASE("IOFile::ReadAt reads concurrently at independent offsets", "[vfs][io]") {
    TempDir dir;
    const auto path = dir.path / "data.bin";
    const auto bytes = Pattern(256 * 1024);
    WriteFile(path, bytes);

    Common::FS::IOFile file{path, Common::FS::FileAccessMode::Read, Common::FS::FileType::BinaryFile};
    REQUIRE(file.IsOpen());
    CHECK(file.Tell() == 0);

    std::array<u8, 37> first{};
    REQUIRE(file.ReadAt(1234, first) == first.size());
    CHECK(std::equal(first.begin(), first.end(), bytes.begin() + 1234));
    CHECK(file.Tell() == 0);

    std::array<u8, 16> tail{};
    REQUIRE(file.ReadAt(bytes.size() - 5, tail) == 5);
    CHECK(std::equal(tail.begin(), tail.begin() + 5, bytes.end() - 5));
    CHECK(file.ReadAt(bytes.size() + 100, tail) == 0);

    std::atomic<bool> ok{true};
    std::vector<std::thread> readers;
    for (u32 t = 0; t < 8; ++t) {
        readers.emplace_back([&, t] {
            std::array<u8, 96> chunk{};
            for (u32 i = 0; i < 4000; ++i) {
                const std::size_t offset = (t * 4099 + i * 131) % (bytes.size() - chunk.size());
                if (file.ReadAt(offset, chunk) != chunk.size() ||
                    !std::equal(chunk.begin(), chunk.end(), bytes.begin() + offset)) {
                    ok = false;
                    return;
                }
            }
        });
    }
    for (auto& reader : readers) {
        reader.join();
    }
    CHECK(ok);

    REQUIRE(file.Seek(0));
    std::array<u8, 32> prefix{};
    REQUIRE(file.ReadSpan<u8>(prefix) == prefix.size());
    CHECK(std::equal(prefix.begin(), prefix.end(), bytes.begin()));
}

TEST_CASE("RealVfsFile reads concurrently and survives concurrent delete", "[vfs]") {
    TempDir dir;
    const auto path = dir.path / "concurrent.bin";
    const auto bytes = Pattern(128 * 1024);
    WriteFile(path, bytes);

    FileSys::RealVfsFilesystem vfs;
    auto file = vfs.OpenFile(path.string(), FileSys::OpenMode::Read);
    REQUIRE(file != nullptr);
    CHECK(file->GetSize() == bytes.size());

    std::atomic<bool> ok{true};
    std::atomic<u32> ready{};
    std::atomic<bool> go{};
    std::vector<std::thread> readers;
    for (u32 t = 0; t < 6; ++t) {
        readers.emplace_back([&, t] {
            ready.fetch_add(1);
            while (!go.load()) {
                std::this_thread::yield();
            }
            std::array<u8, 64> chunk{};
            for (u32 i = 0; i < 3000; ++i) {
                const std::size_t offset = (t * 7919 + i * 257) % (bytes.size() - chunk.size());
                if (file->Read(chunk.data(), chunk.size(), offset) != chunk.size() ||
                    !std::equal(chunk.begin(), chunk.end(), bytes.begin() + offset)) {
                    ok = false;
                    return;
                }
            }
        });
    }
    while (ready.load() != readers.size()) {
        std::this_thread::yield();
    }
    go.store(true);
    CHECK(vfs.DeleteFile(path.string()));
    for (auto& reader : readers) {
        reader.join();
    }
    CHECK(ok);
    CHECK(file->Read(nullptr, 0, 0) == 0);
}

TEST_CASE("Concurrent real VFS rename and delete do not deadlock with readers", "[vfs]") {
    TempDir dir;
    FileSys::RealVfsFilesystem vfs;
    const auto source = dir.path / "source.bin";
    const auto destination = dir.path / "destination.bin";
    const auto bytes = Pattern(64 * 1024);

    for (u32 round = 0; round < 40; ++round) {
        WriteFile(source, bytes);
        auto file = vfs.OpenFile(source.string(), FileSys::OpenMode::Read);
        REQUIRE(file != nullptr);
        std::atomic<bool> stop{};
        std::atomic<bool> ok{true};
        std::thread reader{[&] {
            std::array<u8, 128> chunk{};
            while (!stop.load()) {
                const std::size_t offset = (round * 97 + chunk[0]) % (bytes.size() - chunk.size());
                const auto read = file->Read(chunk.data(), chunk.size(), offset);
                if (read != 0 && (read != chunk.size() ||
                                  !std::equal(chunk.begin(), chunk.end(), bytes.begin() + offset))) {
                    ok = false;
                    return;
                }
            }
        }};
        if (round % 2 == 0) {
            auto moved = vfs.MoveFile(source.string(), destination.string());
            REQUIRE(moved != nullptr);
            stop.store(true);
            reader.join();
            CHECK(vfs.DeleteFile(destination.string()));
        } else {
            CHECK(vfs.DeleteFile(source.string()));
            stop.store(true);
            reader.join();
        }
        file.reset();
        CHECK(ok);
    }
}
