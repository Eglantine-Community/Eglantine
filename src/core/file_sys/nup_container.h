// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

// Ported from https://github.com/zortos293/Lichii/commit/b49273aba88e9d12b6a73f1b6f9b41afd3c5af1b

#include <array>
#include <filesystem>
#include <functional>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <vector>

#include "common/common_types.h"
#include "core/file_sys/vfs/vfs_types.h"
#include "core/file_sys/vfs/vfs_vector.h"
#include "core/loader/loader.h"

struct ZSTD_DCtx_s;

namespace FileSys {

struct NupDecompressCache;

constexpr int NupZstdWindowLogMax = 27;

[[nodiscard]] ZSTD_DCtx_s* CreateNupZstdDecoder();

class NupContainer {
public:
    static constexpr std::array<u8, 4> HeaderMagic{'N', 'U', 'P', 0x01};
    static constexpr std::size_t DefaultCacheCap = 128 * 1024 * 1024;

    enum class PackageKind : u8 {
        Base = 0,
        Update = 1,
        Addon = 2,
    };


    struct PackageInfo {
        u64 title_id{};
        u32 version{};
        PackageKind kind{};
        bool standalone_update{};
        bool launch_program{};
        u32 root_dir{};
        u32 exefs_dir{};
        u32 romfs_dir{};
        u64 meta_offset{};
        u32 meta_size{};

        std::vector<u8> npdm;
        std::vector<u8> nacp;
        std::string title_name;
        std::string publisher;
        std::string source_dump;
        std::vector<std::pair<std::string, std::string>> localized_titles;
        std::vector<u8> icon;
        std::vector<std::pair<std::string, std::vector<u8>>> localized_icons;
        std::string display_version;
    };

    static bool IsNupFile(const VirtualFile& file);

    static void RemoveLeftoverSpills(const std::filesystem::path& dir);
    static u64 CurrentProcessIdForSpills();

    static VirtualDir MergeShadowDirs(const VirtualDir& base, const VirtualDir& overlay);

    static constexpr u64 SpillBudgetRatio = 16;
    static constexpr u64 SpillBudgetFloor = u64{2} << 30;
    [[nodiscard]] static constexpr u64 SpillBudget(u64 container_size) {
        constexpr u64 max = ~u64{0};
        const u64 scaled = container_size > (max - SpillBudgetFloor) / SpillBudgetRatio
                               ? max - SpillBudgetFloor
                               : container_size * SpillBudgetRatio;
        return scaled + SpillBudgetFloor;
    }

    static constexpr u64 SpillFreeSpaceMargin = u64{1} << 30;

    using FreeSpaceProvider = std::optional<u64> (*)(const std::filesystem::path& dir);
    static void SetFreeSpaceProviderForTest(FreeSpaceProvider provider);

    explicit NupContainer(VirtualFile file_,
                          std::size_t memory_cache_cap = DefaultCacheCap,
                          std::filesystem::path spill_dir_ = {});
    ~NupContainer();

    Loader::ResultStatus GetStatus() const {
        return status;
    }

    const std::vector<PackageInfo>& GetPackages() const {
        return packages;
    }

    std::optional<std::size_t> FindPackage(PackageKind kind,
                                           std::optional<u64> title_id = std::nullopt) const;
    std::vector<u64> GetProgramIds() const;
    std::optional<u64> FindLaunchProgram(std::size_t program_index = 0) const;
    std::optional<std::size_t> FindBasePackage(std::optional<u64> program_id = std::nullopt) const;
    std::optional<std::size_t> FindBestUpdatePackage(
        std::optional<u64> program_id = std::nullopt) const;
    VirtualDir GetProgramRomFSDir(u64 program_id);

    VirtualFile OpenFile(std::size_t file_index);

    VirtualDir GetExeFSDir(std::size_t package_index);
    VirtualDir GetRomFSDir(std::size_t package_index);
    VirtualDir GetPackageDir(std::size_t package_index);

    struct AddonPackage {
        u64 title_id{};
        u32 version{};
    };

    [[nodiscard]] std::vector<AddonPackage> GetAddonPackages(u64 program_id,
                                                           u64 alternate_id = 0) const;

    std::vector<std::pair<u64, VirtualFile>> GetAddonRomFS(u64 program_id, u64 alternate_id = 0);

    Loader::ResultStatus VerifyIntegrity(
        std::function<bool(std::size_t, std::size_t)> progress_callback) const;

    std::size_t GetFileCount() const {
        return files.size();
    }

    using TreeVisitor = std::function<bool(std::span<const std::string> path,
                                           std::optional<std::size_t> file_index)>;
    bool WalkPackageTree(std::size_t package_index, const TreeVisitor& visit) const;

    const std::array<u8, 0x20>& GetFileSha256(std::size_t file_index) const {
        return files[file_index].sha256;
    }

private:
    struct DirNode {
        std::string name;
        u32 first_child{};
        u32 child_count{};
    };

    struct FileNode {
        std::string name;
        u64 size{};
        std::array<u8, 0x20> sha256{};
        u64 extent_offset{};
        u64 extent_size{};
        u8 codec{};
    };

    bool Parse();
    bool ParseMeta(PackageInfo& package);
    bool ValidateDirTree() const;
    void ResolveSiblingRomFS();
    [[nodiscard]] std::map<u64, std::size_t> SelectAddonPackages(u64 program_id,
                                                                u64 alternate_id) const;
    struct ZstdProbeScratch;
    void BuildDirTree(u32 dir_index, VectorVfsDirectory& out, bool serve_stand_ins,
                      ZstdProbeScratch& scratch);
    VirtualFile OpenFileAs(std::size_t file_index, const std::string& name);
    std::optional<bool> HasZstdMagic(std::size_t file_index, ZstdProbeScratch& scratch) const;
    std::optional<std::size_t> FindStandIn(std::size_t file_index,
                                           std::span<const std::size_t> siblings,
                                           ZstdProbeScratch& scratch) const;
    VirtualDir BuildPackageDir(u32 dir_index, bool serve_stand_ins);
    bool WalkDir(u32 dir_index, std::vector<std::string>& path, const TreeVisitor& visit) const;
    std::vector<u8> ReadExtentRaw(const FileNode& node) const;

    VirtualFile file;
    Loader::ResultStatus status{Loader::ResultStatus::ErrorNullFile};

    u64 toc_offset{};
    u64 toc_size{};
    u64 blob_offset{};
    u64 file_size{};

    std::vector<DirNode> dirs;
    std::vector<FileNode> files;
    std::vector<u32> children;
    std::vector<PackageInfo> packages;

    std::vector<VirtualDir> exefs_dir_cache;
    std::vector<VirtualDir> romfs_dir_cache;

    std::shared_ptr<NupDecompressCache> cache;
};

}
