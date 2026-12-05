// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstring>
#include <deque>
#include <fstream>
#include <iterator>
#include <map>
#include <memory>
#include <mutex>
#include <thread>
#include <unordered_map>
#include <unordered_set>
#include <utility>

#include <fmt/format.h>

#include "common/cityhash.h"
#include "common/fs/fs_util.h"
#include "common/fs/path_util.h"
#include "common/logging.h"
#include "common/settings.h"
#include "common/thread.h"
#include "core/core.h"
#include "core/file_sys/nup_container.h"
#include "core/file_sys/romfs.h"
#include "core/file_sys/vfs/vfs.h"
#include "core/file_sys/vfs/vfs_real.h"
#include "core/loader/loader.h"
#include "core/loader/nso.h"
#include "video_core/nvn/shader/nvn_program_map.h"
#include "video_core/renderer_vulkan/nvn/nvn_pipeline_discovery.h"
#include "video_core/shader_warm/shader_archives.h"
#include "video_core/shader_warm/shader_warm_builder.h"
#include "video_core/shader_warm/warm_records.h"

namespace VideoCommon::ShaderWarm {
namespace {

namespace fs = std::filesystem;

constexpr std::string_view StageReading = "Reading game files";
constexpr std::string_view StageExtracting = "Extracting shaders";
constexpr std::string_view StageConverting = "Converting";
constexpr std::string_view StageWriting = "Writing";
/// Conversions in flight (each holds a copy of its program).
constexpr size_t MaxPendingJobs = 2048;
/// Share of the progress bar for reading and extracting the archives; conversions run alongside
/// and only their tail after the last archive shows in the rest.
constexpr double ExtractionShare = 0.95;

fs::path TitleDir(u64 title_id) {
    return Common::FS::GetEdenPath(Common::FS::EdenPath::ShaderDir) /
           fmt::format("{:016x}", title_id);
}

struct ArchiveFile {
    std::string path; ///< Inside the RomFS, '/' separated (the archive identity)
    FileSys::VirtualFile file;
};

/// Appends every file under `dir` to `out`, recursively, with its '/' separated path.
void ListFiles(const FileSys::VirtualDir& dir, const std::string& prefix,
               std::vector<ArchiveFile>& out) {
    for (const auto& file : dir->GetFiles()) {
        out.push_back({prefix + file->GetName(), file});
    }
    for (const auto& sub : dir->GetSubdirectories()) {
        ListFiles(sub, prefix + sub->GetName() + "/", out);
    }
}

/// The game's RomFS trees in the order the offline pipeline read them: a .nup gives its base
/// and newest update package (both are read, like the exported packages 0 and 1); other
/// formats give the loader's RomFS.
struct GameFiles {
    std::unique_ptr<FileSys::NupContainer> nup;
    std::unique_ptr<Loader::AppLoader> loader;
    std::vector<FileSys::VirtualDir> romfs;
};

struct ArchiveBuildIdentity {
    u64 title;
    const std::array<u8, 32>& build;
};

bool MatchesMainBuild(const FileSys::VirtualDir& exefs, const std::array<u8, 32>& build) {
    const auto main = exefs ? exefs->GetFile("main") : FileSys::VirtualFile{};
    Loader::NSOHeader header{};
    constexpr u32 nso_magic = 0x304f534e;
    return main && main->ReadObject(&header) == sizeof(header) && header.magic == nso_magic &&
           header.build_id == build;
}

/// Opens the game file and collects its RomFS trees into `game`. Returns the error text when the
/// file cannot be opened or has no RomFS.
std::optional<std::string> OpenGame(Core::System& system, const fs::path& game_path,
                                    GameFiles& game, std::stop_token stop,
                                    const ArchiveBuildIdentity* identity = nullptr) {
    FileSys::VirtualFilesystem filesystem = system.GetFilesystem();
    if (filesystem == nullptr) {
        filesystem = std::make_shared<FileSys::RealVfsFilesystem>();
    }
    auto path = game_path;
    if (std::error_code ec; identity && fs::is_directory(path, ec)) {
        path /= "main";
    }
    const auto file =
        filesystem->OpenFile(Common::FS::PathToUTF8String(path), FileSys::OpenMode::Read);
    if (file == nullptr) {
        return "Cannot open the game file";
    }
    if (FileSys::NupContainer::IsNupFile(file)) {
        // Small memory cache: every member is read once.
        game.nup = std::make_unique<FileSys::NupContainer>(file, 128 * 1024 * 1024);
        if (game.nup->GetStatus() != Loader::ResultStatus::Success) {
            return "The game file is not a valid package";
        }
        if (identity) {
            const auto programs = game.nup->GetProgramIds();
            if (std::ranges::find(programs, identity->title) == programs.end()) {
                return "The NUP does not contain the requested title";
            }
            const auto base = game.nup->FindBasePackage(identity->title);
            const auto update = game.nup->FindBestUpdatePackage(identity->title);
            auto exefs = update ? game.nup->GetExeFSDir(*update) : FileSys::VirtualDir{};
            if (!exefs && base) {
                exefs = game.nup->GetExeFSDir(*base);
            }
            if (!MatchesMainBuild(exefs, identity->build)) {
                return "The NUP main executable does not match the requested build ID";
            }
            if (auto merged = game.nup->GetProgramRomFSDir(identity->title)) {
                game.romfs.push_back(std::move(merged));
            }
            if (game.romfs.empty()) {
                return "The NUP program has no RomFS";
            }
            return std::nullopt;
        }
        std::vector<size_t> packages;
        if (const auto base = game.nup->FindBasePackage()) {
            packages.push_back(*base);
        }
        if (const auto update = game.nup->FindBestUpdatePackage()) {
            packages.push_back(*update);
        }
        std::sort(packages.begin(), packages.end());
        for (const size_t package : packages) {
            if (stop.stop_requested()) {
                return "Stopped";
            }
            if (auto dir = game.nup->GetRomFSDir(package)) {
                game.romfs.push_back(std::move(dir));
            }
        }
    } else {
        game.loader = Loader::GetLoader(system, file);
        if (game.loader == nullptr) {
            return "Unsupported game file format";
        }
        if (identity) {
            if (game.loader->GetFileType() != Loader::FileType::DeconstructedRomDirectory) {
                return "Archive candidates require a NUP or loose ExeFS and RomFS dump";
            }
            u64 title{};
            if (game.loader->ReadProgramId(title) != Loader::ResultStatus::Success ||
                title != identity->title) {
                return "The loose program title ID does not match the requested title";
            }
            if (!MatchesMainBuild(file->GetContainingDirectory(), identity->build)) {
                return "The loose main executable does not match the requested build ID";
            }
        }
        FileSys::VirtualFile romfs;
        if (game.loader->ReadRomFS(romfs) != Loader::ResultStatus::Success || romfs == nullptr) {
            return "Cannot read the game's RomFS (are the keys installed?)";
        }
        if (stop.stop_requested()) {
            return "Stopped";
        }
        if (auto dir = FileSys::ExtractRomFS(romfs)) {
            game.romfs.push_back(std::move(dir));
        }
    }
    if (game.romfs.empty()) {
        return "The game has no RomFS";
    }
    return std::nullopt;
}

std::vector<ArchiveFile> ListArchives(const GameFiles& game, ZstdDictionaries& dictionaries) {
    std::vector<ArchiveFile> archives;
    std::vector<ArchiveFile> effects;
    FileSys::VirtualFile dictionary_pack;
    for (const auto& romfs : game.romfs) {
        std::vector<ArchiveFile> files;
        ListFiles(romfs, "", files);
        std::sort(files.begin(), files.end(),
                  [](const ArchiveFile& a, const ArchiveFile& b) { return a.path < b.path; });
        for (auto& file : files) {
            switch (ClassifyGameFile(file.path)) {
            case GameFileKind::ShaderArchive:
                archives.push_back(std::move(file));
                break;
            case GameFileKind::Effect:
                effects.push_back(std::move(file));
                break;
            case GameFileKind::ZstdDictionaries:
                dictionary_pack = file.file;
                break;
            case GameFileKind::Other:
                break;
            }
        }
    }
    archives.insert(archives.end(), std::make_move_iterator(effects.begin()),
                    std::make_move_iterator(effects.end()));
    if (dictionary_pack) {
        try {
            dictionaries.Load(dictionary_pack->ReadAllBytes());
        } catch (const ArchiveError& e) {
            LOG_WARNING(Render_Vulkan, "Shader precache: zstd dictionary pack: {}", e.what());
        }
    }
    return archives;
}

struct PairHash {
    u128 a{};
    u128 b{};
    bool operator==(const PairHash&) const = default;
};
struct PairHasher {
    size_t operator()(const PairHash& h) const noexcept {
        return static_cast<size_t>(h.a[0] ^ (h.b[0] * 0x9E3779B97F4A7C15ULL));
    }
};

u128 Hash128(std::span<const u8> bytes) {
    return Common::CityHash128(reinterpret_cast<const char*>(bytes.data()), bytes.size());
}

struct Job {
    size_t seq{};
    std::vector<u8> program;
    ComputeControl control{};
};

struct JobResult {
    bool ok{};
    std::vector<u8> bytes; ///< The full compute entry
    ComputeKey compute_key{};
};

class Converter {
public:
    /// Starts `threads` workers that convert pushed jobs until `stop` is requested.
    Converter(size_t threads, std::stop_token stop_) : stop{std::move(stop_)} {
        for (size_t i = 0; i < threads; ++i) {
            workers.emplace_back([this] { Work(); });
        }
    }

    /// Lets the workers finish the queued jobs, then joins them.
    ~Converter() {
        {
            std::scoped_lock lock{mutex};
            closing = true;
        }
        jobs_cv.notify_all();
        for (auto& worker : workers) {
            worker.join();
        }
    }

    void Push(Job job) {
        {
            std::scoped_lock lock{mutex};
            jobs.push_back(std::move(job));
            ++pushed;
        }
        jobs_cv.notify_one();
    }

    /// Next result in submission order; waits when `wait` is set, else empty when not ready.
    std::optional<JobResult> Next(bool wait) {
        std::unique_lock lock{mutex};
        for (;;) {
            const auto it = results.find(next);
            if (it != results.end()) {
                JobResult result = std::move(it->second);
                results.erase(it);
                ++next;
                return result;
            }
            if (!wait || next == pushed || stop.stop_requested()) {
                return std::nullopt;
            }
            results_cv.wait_for(lock, std::chrono::milliseconds{100});
        }
    }

    size_t Pending() {
        std::scoped_lock lock{mutex};
        return pushed - next;
    }

private:
    /// Worker loop: takes jobs in order, converts each one (skipped once stopping) and files the
    /// result under its sequence number. Returns once closing with no job left.
    void Work() {
        Common::SetCurrentThreadName("ShaderWarmBuild");
        Common::SetCurrentThreadPriority(Common::ThreadPriority::Low);
        for (;;) {
            Job job;
            {
                std::unique_lock lock{mutex};
                jobs_cv.wait(lock, [this] { return closing || !jobs.empty(); });
                if (jobs.empty()) {
                    return;
                }
                job = std::move(jobs.front());
                jobs.pop_front();
            }
            JobResult result;
            if (!stop.stop_requested()) {
                result = Convert(job);
            }
            {
                std::scoped_lock lock{mutex};
                results.emplace(job.seq, std::move(result));
            }
            results_cv.notify_all();
        }
    }

    /// Lowers one program and makes its compute entry. The result is not ok when lowering or
    /// conversion failed.
    static JobResult Convert(const Job& job) {
        JobResult result;
        try {
            LoweredCode lowered;
            if (const auto error = LowerProgram(job.program, lowered)) {
                LOG_DEBUG(Render_Vulkan, "Shader precache: program not converted: {}", *error);
                return result;
            }
            result.bytes = ComputeEntry(lowered, job.control, result.compute_key);
            result.ok = true;
        } catch (const std::exception& e) {
            LOG_DEBUG(Render_Vulkan, "Shader precache: conversion failed: {}", e.what());
        }
        return result;
    }

    std::stop_token stop;
    std::mutex mutex;
    std::condition_variable jobs_cv;
    std::condition_variable results_cv;
    std::deque<Job> jobs;
    std::map<size_t, JobResult> results;
    size_t pushed{};
    size_t next{};
    bool closing{};
    std::vector<std::thread> workers;
};

template <typename T>
void Write(std::ofstream& out, const T& value) {
    out.write(reinterpret_cast<const char*>(&value), sizeof(T));
}

void WriteHeader(std::ofstream& out) {
    out.write("yuzucach", 8);
    Write(out, WarmCacheVersion);
}

/// Records `entries` for the finished precache file at `warm_file` (see WarmCountPath).
void WriteWarmCount(const fs::path& warm_file, u64 entries) {
    std::error_code ec;
    const auto size = fs::file_size(warm_file, ec);
    if (ec) {
        return;
    }
    std::ofstream out(WarmCountPath(warm_file), std::ios::trunc);
    out << entries << ' ' << size << ' ' << WarmBuilderVersion << '\n';
}

namespace Nvn = Vulkan::Nvn;
namespace Discovery = Nvn::Discovery;
using VideoCommon::Nvn::ShaderStage;
using VideoCommon::Nvn::GraphicsHeaderBytes;
using StageTuple = std::array<u64, Nvn::STAGE_COUNT>;

struct ArchiveStage {
    u64 hash{};
    std::span<const u8> control;
    std::span<const u8> code;
};

struct ArchiveVariation {
    u32 index{};
    StageTuple tuple{};
    std::array<ArchiveStage, Nvn::STAGE_COUNT> stages{};
};

std::optional<u32> NvnSlot(ProgramStage stage) {
    switch (stage) {
    case ProgramStage::Vertex:
        return std::to_underlying(ShaderStage::Vertex);
    case ProgramStage::Fragment:
        return std::to_underlying(ShaderStage::Fragment);
    case ProgramStage::Geometry:
        return std::to_underlying(ShaderStage::Geometry);
    case ProgramStage::TessControl:
        return std::to_underlying(ShaderStage::TessControl);
    case ProgramStage::TessEval:
        return std::to_underlying(ShaderStage::TessEval);
    case ProgramStage::Task:
        return Nvn::STAGE_TASK;
    case ProgramStage::Mesh:
        return Nvn::STAGE_MESH;
    default:
        return std::nullopt;
    }
}

std::optional<ArchiveVariation> ReadVariation(std::span<const ShaderRecord> records) {
    ArchiveVariation variation{.index = records.front().variation};
    for (const auto& record : records) {
        if (record.stage == ProgramStage::Compute) {
            continue;
        }
        const auto slot = NvnSlot(record.stage);
        // HashProgramStage reads the first 0x6c control bytes in the normal live path.
        // Do not synthesize bytes beyond the archive's own declared control extent.
        if (!slot || variation.tuple[*slot] != 0 || record.control.size() < 0x6c) {
            return std::nullopt;
        }
        std::string error;
        const auto control = VideoCommon::Nvn::ParseControl(record.control, error);
        if (!control || control->code_bytes > record.allocation.size() ||
            control->code_bytes > Discovery::MAX_CODE_BYTES ||
            control->inst_bytes <= GraphicsHeaderBytes ||
            (control->inst_bytes - GraphicsHeaderBytes) % sizeof(Shader::Ampere::Instruction) != 0 ||
            (*slot < Nvn::STAGE_COMPUTE ? control->stage_byte >= Nvn::STAGE_COMPUTE
                                        : control->stage_byte != *slot)) {
            return std::nullopt;
        }
        const auto code = record.allocation.first(control->code_bytes);
        const auto captured_control =
            record.control.first(std::min<size_t>(record.control.size(), 0x100));
        const u64 hash = Nvn::HashProgramStage(captured_control, code);
        variation.tuple[*slot] = hash;
        variation.stages[*slot] = {hash, captured_control, code};
    }
    const auto& hashes = variation.tuple;
    const auto has = [&](ShaderStage stage) { return hashes[std::to_underlying(stage)] != 0; };
    const bool vertex = has(ShaderStage::Vertex);
    const bool mesh = has(ShaderStage::Mesh);
    const bool tess_control = has(ShaderStage::TessControl);
    const bool tess_eval = has(ShaderStage::TessEval);
    if (vertex == mesh || (vertex && has(ShaderStage::Task)) ||
        (mesh && (has(ShaderStage::Geometry) || tess_control || tess_eval)) ||
        tess_control != tess_eval) {
        return std::nullopt;
    }
    return variation;
}

class ArchiveCandidateCollector {
public:
    ArchiveCandidateCollector(std::span<const Discovery::Inputs> observed,
                              ArchiveCandidateResult& result_, std::stop_token stop_)
        : result{result_}, stop{std::move(stop_)} {
        for (const auto& input : observed) {
            if (input.programs[Nvn::STAGE_COMPUTE].hash != 0) {
                continue;
            }
            ++result.earlier_graphics;
            StageTuple tuple{};
            std::ranges::transform(input.programs, tuple.begin(), &Discovery::Program::hash);
            const auto [it, inserted] = earlier.try_emplace(tuple, &input);
            if (!inserted) {
                it->second = nullptr;
            }
        }
    }

    void Collect(std::span<const ShaderRecord> records) {
        const auto container = records.front().container;
        const auto member = records.front().member;
        if (container != ShaderContainer::Bnsh && container != ShaderContainer::Shn) {
            return;
        }
        std::vector<ArchiveVariation> variants;
        while (!records.empty() && !stop.stop_requested()) {
            const u32 index = records.front().variation;
            const auto next = std::ranges::find_if(records, [index](const ShaderRecord& record) {
                return record.variation != index;
            });
            const size_t count = static_cast<size_t>(next - records.begin());
            if (const auto variation = ReadVariation(records.first(count))) {
                variants.push_back(*variation);
            }
            records = records.subspan(count);
        }
        if (stop.stop_requested()) {
            return;
        }
        result.eligible_variations += variants.size();
        using AnchorKey = std::pair<u32, StageTuple>;
        struct Anchor {
            const Discovery::Inputs* input{};
            u32 variation{};
        };
        std::map<AnchorKey, Anchor> anchors;
        for (const auto& variant : variants) {
            const auto it = earlier.find(variant.tuple);
            if (it == earlier.end()) {
                continue;
            }
            for (u32 stage = 0; stage < Nvn::STAGE_COUNT; ++stage) {
                if (variant.tuple[stage] == 0) {
                    continue;
                }
                auto remaining = variant.tuple;
                remaining[stage] = 0;
                if (remaining == StageTuple{}) {
                    continue;
                }
                const auto [match, inserted] =
                    anchors.try_emplace({stage, remaining}, Anchor{it->second, variant.index});
                if (!inserted && match->second.input != it->second) {
                    match->second.input = nullptr;
                }
            }
        }
        for (const auto& variant : variants) {
            if (stop.stop_requested()) {
                break;
            }
            if (earlier.contains(variant.tuple)) {
                continue;
            }
            const Discovery::Inputs* selected = nullptr;
            u32 changed_stage{};
            u32 anchor_index{};
            bool ambiguous{};
            for (u32 stage = 0; stage < Nvn::STAGE_COUNT; ++stage) {
                if (variant.tuple[stage] == 0) {
                    continue;
                }
                auto remaining = variant.tuple;
                remaining[stage] = 0;
                const auto it = anchors.find({stage, remaining});
                if (it == anchors.end()) {
                    continue;
                }
                if (selected || !it->second.input) {
                    ambiguous = true;
                    break;
                }
                selected = it->second.input;
                changed_stage = stage;
                anchor_index = it->second.variation;
            }
            if (ambiguous) {
                Exclude(variant.tuple);
            } else if (selected) {
                Propose(variant, *selected, changed_stage, member, anchor_index);
            }
        }
    }

    std::vector<Discovery::Inputs> TakeCandidates() {
        std::vector<Discovery::Inputs> candidates;
        for (auto& entry : pending) {
            auto& candidate = entry.second;
            if (candidate.input) {
                candidates.push_back(std::move(candidate.inputs));
            }
        }
        return candidates;
    }

private:
    struct Candidate {
        const Discovery::Inputs* input{};
        size_t encoded_size{};
        Discovery::Inputs inputs;
    };

    void Exclude(const StageTuple& tuple) {
        const auto it = pending.find(tuple);
        if (it != pending.end()) {
            output_bytes -= it->second.encoded_size;
            it->second = {};
        } else if (pending.size() < Discovery::MAX_RECORDS) {
            pending.try_emplace(tuple);
        } else {
            result.capped = true;
        }
    }

    void Propose(const ArchiveVariation& variant, const Discovery::Inputs& anchor, u32 stage,
                 std::string_view member, u32 anchor_index) {
        if (const auto it = pending.find(variant.tuple); it != pending.end()) {
            if (it->second.input && it->second.input != &anchor) {
                Exclude(variant.tuple);
            }
            return;
        }
        if (pending.size() >= Discovery::MAX_RECORDS) {
            result.capped = true;
            return;
        }
        auto inputs = anchor;
        const auto& replacement = variant.stages[stage];
        auto& program = inputs.programs[stage];
        program.hash = replacement.hash;
        program.code.assign(replacement.code.begin(), replacement.code.end());
        program.control.assign(replacement.control.begin(), replacement.control.end());
        std::erase_if(inputs.queries, [stage](const auto& query) { return query.stage == stage; });
        const size_t size = Discovery::Encode(inputs).size();
        if (size == 0 || size > Discovery::MAX_FILE_BYTES - output_bytes) {
            result.capped = true;
            return;
        }
        LOG_DEBUG(Render_Vulkan,
                  "NVN archive candidate {} variation {} from observed variation {} stage {}",
                  member, variant.index, anchor_index, stage);
        output_bytes += size;
        pending.emplace(variant.tuple, Candidate{&anchor, size, std::move(inputs)});
    }

    ArchiveCandidateResult& result;
    std::stop_token stop;
    std::map<StageTuple, const Discovery::Inputs*> earlier;
    std::map<StageTuple, Candidate> pending;
    size_t output_bytes{4096};
};

} // Anonymous namespace

fs::path ComputeWarmPath(u64 title_id) {
    return TitleDir(title_id) / "warm-compute.bin";
}

fs::path WarmMarkerPath(const fs::path& warm_file) {
    fs::path marker = warm_file;
    marker.replace_extension(".done");
    return marker;
}

fs::path WarmCountPath(const fs::path& warm_file) {
    fs::path count = warm_file;
    count.replace_extension(".count");
    return count;
}

u64 ReadWarmCount(const fs::path& warm_file) {
    std::ifstream in(WarmCountPath(warm_file));
    u64 entries{};
    u64 size{};
    if (!(in >> entries >> size)) {
        return 0;
    }
    std::error_code ec;
    const auto actual = fs::file_size(warm_file, ec);
    return !ec && actual == size ? entries : 0;
}

std::optional<WarmStamp> CurrentWarmStamp(const fs::path& warm_file, u64 entries, u32 driver,
                                          u32 device_id, u32 cache_version) {
    std::error_code ec;
    const auto size = fs::file_size(warm_file, ec);
    if (ec) {
        return std::nullopt;
    }
    const auto time = fs::last_write_time(warm_file, ec);
    if (ec) {
        return std::nullopt;
    }
    return WarmStamp{size,      static_cast<s64>(time.time_since_epoch().count()),
                     entries,   driver,
                     device_id, cache_version};
}

std::optional<WarmStamp> ReadWarmMarker(const fs::path& warm_file) {
    std::ifstream in(WarmMarkerPath(warm_file));
    WarmStamp stamp;
    if (!(in >> stamp.size >> stamp.write_time >> stamp.entries >> stamp.driver >>
          stamp.device_id >> stamp.cache_version)) {
        return std::nullopt;
    }
    return stamp;
}

bool WriteWarmMarker(const fs::path& warm_file, const WarmStamp& stamp) {
    std::ofstream out(WarmMarkerPath(warm_file), std::ios::trunc);
    out << stamp.size << ' ' << stamp.write_time << ' ' << stamp.entries << ' ' << stamp.driver
        << ' ' << stamp.device_id << ' ' << stamp.cache_version << '\n';
    out.close();
    return static_cast<bool>(out);
}

bool HasWarmFile(u64 title_id) {
    std::error_code ec;
    return fs::exists(ComputeWarmPath(title_id), ec);
}

bool DeleteWarmFiles(u64 title_id, std::string* error) {
    const auto warm = ComputeWarmPath(title_id);
    fs::path tmp = warm;
    tmp += ".tmp";
    bool ok = true;
    for (const auto& path : {warm, WarmMarkerPath(warm), WarmCountPath(warm), tmp}) {
        std::error_code ec;
        fs::remove(path, ec);
        if (ec) {
            ok = false;
            if (error != nullptr) {
                *error = ec.message();
            }
        }
    }
    return ok;
}

std::optional<std::string> WarmFilesStale(const fs::path& warm_file) {
    std::error_code ec;
    if (!fs::exists(warm_file, ec)) {
        return "none built yet";
    }
    {
        std::ifstream in(warm_file, std::ios::binary);
        std::array<char, 8> magic{};
        u32 version{};
        in.read(magic.data(), magic.size()).read(reinterpret_cast<char*>(&version), sizeof(version));
        if (!in || version != WarmCacheVersion) {
            return "built for another cache version";
        }
    }
    std::ifstream in(WarmCountPath(warm_file));
    u64 entries{};
    u64 size{};
    u32 builder{};
    if (!(in >> entries >> size >> builder) || builder != WarmBuilderVersion) {
        return "built by an older version";
    }
    if (fs::file_size(warm_file, ec) != size || ec) {
        return "changed since it was built";
    }
    return std::nullopt;
}

bool RefreshWarmFiles(Core::System& system, u64 title_id, std::stop_token stop) {
    if (title_id == 0 || !Settings::CurrentProgramIsSwitch2()) {
        return false;
    }
    const auto reason = WarmFilesStale(ComputeWarmPath(title_id));
    if (!reason) {
        return false;
    }
    const std::string& file_path = system.GetCurrentApplicationFilePath();
    if (file_path.empty()) {
        return false;
    }
    fs::path game_path = Common::FS::ToU8String(file_path);
    // Loose dumps run from their exefs folder; the loader opens its main.
    if (std::error_code ec; fs::is_directory(game_path, ec)) {
        game_path /= "main";
    }
    LOG_INFO(Render_Vulkan, "Shader precache for {:016x}: {}, building it", title_id, *reason);
    return BuildWarmFiles(system, game_path, title_id, {}, std::move(stop)).ok;
}

Result BuildWarmFiles(Core::System& system, const fs::path& game_path, u64 title_id,
                      const std::function<void(const Progress&)>& progress,
                      std::stop_token stop) {
    return BuildWarmFilesWith(system, game_path, title_id, BuildOptions{}, progress,
                              std::move(stop));
}

Result BuildWarmFilesWith(Core::System& system, const fs::path& game_path, u64 title_id,
                          const BuildOptions& options,
                          const std::function<void(const Progress&)>& progress,
                          std::stop_token stop) {
    Result result;
    u64 total_bytes = 0;
    u64 bytes_done = 0;
    size_t seq = 0;
    size_t consumed = 0;
    double reported_fraction = 0.0;
    auto last_report = std::chrono::steady_clock::time_point{};
    const auto report = [&](std::string_view stage, size_t done, size_t total) {
        if (!progress) {
            return;
        }
        const auto now = std::chrono::steady_clock::now();
        const bool last = total != 0 && done == total;
        if (!last && now - last_report < std::chrono::milliseconds{50}) {
            return;
        }
        last_report = now;
        const double extracted =
            total_bytes != 0 ? static_cast<double>(bytes_done) / static_cast<double>(total_bytes)
                             : 0.0;
        double fraction = ExtractionShare * extracted;
        if (stage == StageConverting) {
            fraction = ExtractionShare + (1.0 - ExtractionShare) *
                                             (seq != 0 ? static_cast<double>(consumed) /
                                                             static_cast<double>(seq)
                                                       : 1.0);
        } else if (stage == StageWriting) {
            fraction = last ? 1.0 : reported_fraction;
        }
        reported_fraction = std::max(reported_fraction, std::min(fraction, 1.0));
        progress(Progress{std::string(stage), done, total, reported_fraction, seq});
    };
    const auto begin = std::chrono::steady_clock::now();
    report(StageReading, 0, 0);

    const fs::path output_dir = options.output_dir.empty() ? TitleDir(title_id) : options.output_dir;
    std::error_code ec;
    fs::create_directories(output_dir, ec);
    const fs::path compute_path = output_dir / "warm-compute.bin";
    fs::path compute_tmp = compute_path;
    compute_tmp += ".tmp";
    std::ofstream compute_out;
    const auto fail = [&](std::string error) {
        compute_out.close();
        std::error_code ignored;
        fs::remove(compute_tmp, ignored);
        result.ok = false;
        result.error = std::move(error);
        LOG_WARNING(Render_Vulkan, "Shader precache build for {:016x} failed: {}", title_id,
                    result.error);
        return result;
    };

    GameFiles game;
    if (const auto error = OpenGame(system, game_path, game, stop)) {
        return fail(*error);
    }
    if (stop.stop_requested()) {
        return fail("Stopped");
    }

    // Archive list, in the offline pipeline's order: every shader archive of each package, then
    // each package's effects, sorted by path inside a package (see ClassifyGameFile).
    ZstdDictionaries dictionaries;
    const auto archives = ListArchives(game, dictionaries);
    for (const auto& archive : archives) {
        total_bytes += archive.file->GetSize();
    }
    if (stop.stop_requested()) {
        return fail("Stopped");
    }
    // Without archives the file is written empty: the precache then has only the pipeline cache
    // of earlier sessions to build.
    result.archives = archives.size();
    LOG_INFO(Render_Vulkan, "Shader precache build: {} archives, {} zstd dictionaries",
             archives.size(), dictionaries.Count());

    compute_out.open(compute_tmp, std::ios::binary | std::ios::trunc);
    if (!compute_out) {
        return fail("Cannot write to " + Common::FS::PathToUTF8String(output_dir));
    }
    WriteHeader(compute_out);

    std::unordered_set<PairHash, PairHasher> compute_identities;
    std::unordered_set<std::string> compute_keys;
    size_t archive_errors = 0;
    size_t member_errors = 0;

    const size_t threads =
        options.threads != 0
            ? options.threads
            : std::clamp<size_t>(std::thread::hardware_concurrency() / 4, 2, 6);
    auto converter = std::make_unique<Converter>(threads, stop);

    // Consumes finished conversions in submission order (first program wins on equal keys).
    const auto consume = [&](JobResult&& r) {
        ++consumed;
        if (!r.ok) {
            ++result.skipped;
            return;
        }
        const std::string key(reinterpret_cast<const char*>(r.compute_key.data()),
                              r.compute_key.size());
        if (compute_keys.insert(key).second) {
            compute_out.write(reinterpret_cast<const char*>(r.bytes.data()),
                              static_cast<std::streamsize>(r.bytes.size()));
            ++result.compute_programs;
        }
    };
    const auto drain = [&] {
        while (auto r = converter->Next(false)) {
            consume(std::move(*r));
        }
    };

    for (size_t archive_index = 0; archive_index < archives.size(); ++archive_index) {
        if (stop.stop_requested()) {
            converter.reset();
            return fail("Stopped");
        }
        report(StageExtracting, archive_index, archives.size());
        const auto& archive = archives[archive_index];
        const auto data = archive.file->ReadAllBytes();
        // Half of an archive's share when read, the rest when walked.
        const u64 archive_bytes = archive.file->GetSize();
        bytes_done += archive_bytes / 2;
        report(StageExtracting, archive_index, archives.size());
        const auto name = archive.path.substr(archive.path.rfind('/') + 1);
        const auto on_record = [&](const ShaderRecord& record) {
            if (record.stage != ProgramStage::Compute) {
                return;
            }
            if (!compute_identities.insert(PairHash{Hash128(record.code), Hash128(record.control)})
                     .second) {
                return;
            }
            const auto values = ReadComputeControl(record.control);
            if (!values || !values->workgroup[0] || !values->workgroup[1] ||
                !values->workgroup[2]) {
                ++result.skipped;
                return;
            }
            Job job;
            job.control = *values;
            job.seq = seq++;
            job.program.assign(record.code.begin(), record.code.end());
            converter->Push(std::move(job));
            while (converter->Pending() > MaxPendingJobs && !stop.stop_requested()) {
                if (auto r = converter->Next(true)) {
                    consume(std::move(*r));
                }
            }
        };
        const auto on_member_error = [&](const std::string& error) {
            ++member_errors;
            LOG_DEBUG(Render_Vulkan, "Shader precache: {}: {}", archive.path, error);
        };
        try {
            WalkArchive(data, name, &dictionaries, on_record, on_member_error, stop);
        } catch (const ArchiveError& e) {
            ++archive_errors;
            LOG_WARNING(Render_Vulkan, "Shader precache: {}: {}", archive.path, e.what());
        }
        bytes_done += archive_bytes - archive_bytes / 2;
        drain();
    }
    report(StageExtracting, archives.size(), archives.size());

    const size_t total_jobs = seq;
    while (consumed < total_jobs) {
        if (stop.stop_requested()) {
            converter.reset();
            return fail("Stopped");
        }
        report(StageConverting, consumed, total_jobs);
        if (auto r = converter->Next(true)) {
            consume(std::move(*r));
        }
    }
    report(StageConverting, total_jobs, total_jobs);
    converter.reset();

    report(StageWriting, 0, 1);
    compute_out.close();
    if (!compute_out) {
        return fail("Writing the precache file failed");
    }
    // A new file: the marker and count of the old one no longer apply.
    std::error_code ignored;
    fs::remove(WarmMarkerPath(compute_path), ignored);
    fs::remove(WarmCountPath(compute_path), ignored);
    fs::rename(compute_tmp, compute_path, ec);
    if (ec) {
        return fail("Cannot replace " + Common::FS::PathToUTF8String(compute_path));
    }
    WriteWarmCount(compute_path, result.compute_programs);
    report(StageWriting, 1, 1);
    result.ok = true;
    LOG_INFO(Render_Vulkan,
             "Shader precache build for {:016x}: {} compute entries, {} programs skipped, {} "
             "archive and {} member errors, {:.1f} s",
             title_id, result.compute_programs, result.skipped, archive_errors, member_errors,
             std::chrono::duration<double>(std::chrono::steady_clock::now() - begin).count());
    return result;
}

ArchiveCandidateResult BuildArchiveCandidates(
    Core::System& system, const fs::path& game_path, u64 title_id,
    const std::array<u8, 32>& build_id, const fs::path& observations,
    const fs::path& output, std::stop_token stop) {
    ArchiveCandidateResult result;
    if (!Discovery::HasIdentity(title_id, build_id)) {
        result.error = "A title and main executable build ID are required";
        return result;
    }
    fs::path temporary = output;
    temporary += ".tmp";
    for (const auto& path : {output, temporary}) {
        std::error_code ec;
        if (fs::symlink_status(path, ec).type() != fs::file_type::not_found) {
            result.error = "Choose a new output file with an unused .tmp path";
            return result;
        }
    }
    std::vector<Discovery::Inputs> earlier;
    const auto load = Discovery::Load(observations, title_id, build_id, earlier);
    if (load.status != Nvn::Disk::LoadStatus::Loaded || load.HasBadTail()) {
        result.error = "Cannot read the complete earlier discovery file for this title and build";
        return result;
    }

    GameFiles game;
    const ArchiveBuildIdentity identity{title_id, build_id};
    if (const auto error = OpenGame(system, game_path, game, stop, &identity)) {
        result.error = *error;
        return result;
    }
    ZstdDictionaries dictionaries;
    const auto archives = ListArchives(game, dictionaries);
    ArchiveCandidateCollector collector{earlier, result, stop};
    for (const auto& archive : archives) {
        if (stop.stop_requested()) {
            break;
        }
        ++result.archives;
        const auto on_error = [&](const std::string& error) {
            ++result.archive_errors;
            LOG_DEBUG(Render_Vulkan, "NVN archive candidates: {}: {}", archive.path, error);
        };
        try {
            WalkArchive(archive.file->ReadAllBytes(), archive.path, &dictionaries, {}, on_error,
                        stop, [&](std::span<const ShaderRecord> records) {
                            collector.Collect(records);
                        });
        } catch (const ArchiveError& error) {
            on_error(error.what());
        }
    }
    if (stop.stop_requested()) {
        result.error = "Stopped";
        return result;
    }
    const auto candidates = collector.TakeCandidates();
    if (!Discovery::Save(output, title_id, build_id, candidates,
                         Discovery::Source::ArchiveCandidate)) {
        result.error = "Could not write the candidate discovery file";
        return result;
    }
    result.candidates = candidates.size();
    return result;
}

} // namespace VideoCommon::ShaderWarm
