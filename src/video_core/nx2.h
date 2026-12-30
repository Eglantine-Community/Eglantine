// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <deque>
#include <filesystem>
#include <functional>
#include <future>
#include <map>
#include <memory>
#include <mutex>
#include <optional>
#include <ostream>
#include <set>
#include <span>
#include <string>
#include <string_view>
#include <tuple>
#include <unordered_set>
#include <utility>
#include <vector>

#ifdef _MSC_VER
#include <intrin.h>
#endif

#include "common/common_types.h"
#include "common/container/unordered_map.h"
#include "common/cpu_features.h"
#include "common/settings.h"
#include "common/thread.h"

#if defined(_MSC_VER)
#define NX2_FRONT_INLINE __forceinline
#else
#define NX2_FRONT_INLINE inline __attribute__((always_inline))
#endif

#if defined(__clang__) || defined(__GNUC__)
#define NX2_FRONT_LAMBDA_INLINE __attribute__((always_inline))
#elif defined(_MSC_VER)
#define NX2_FRONT_LAMBDA_INLINE [[msvc::forceinline]]
#else
#define NX2_FRONT_LAMBDA_INLINE
#endif

namespace Core {
extern std::atomic<u64> g_nx2_present_count;
}

namespace Shader {
struct Info;
}

namespace Tegra {
class MemoryManager;
}

namespace VideoCommon {

struct ImageBase;

constexpr bool FrontLeanEnabled() {
    return true;
}

enum class DrainSite : u32 {
    Other,
    FetchDrain,
    Acquire,
    AcquireTrigger,
    AcquirePoll,
    SemaphoreFlush,
    FenceRelease,
    ListWriters,
    ListSync,
    ListFlush,
    MacroDmaRead,
    MacroDmaWrites,
    MacroDmaFlush,
    GpSyncFence,
    Map,
    FrontStart,
    FrontVerify,
    Count,
};

inline constexpr std::array<const char*, static_cast<size_t>(DrainSite::Count)> drain_site_names{
    "other",           "fetch drain",    "acquire",        "acquire trigger", "acquire poll",
    "semaphore flush", "fence release",  "list writers",   "list sync",       "list flush",
    "macro dma read",  "macro dma writes", "macro dma flush", "gp sync fence", "map",
    "front start",     "front verify",
};

namespace Nx2GpuSide {

enum class Opt { CopyBatch, DrawState, QueryReadback, AsyncImport };

constexpr bool On(Opt) {
    return true;
}

}

namespace Nx2Knob {

enum : u8 {
    InlineDefer = 3,
    FlushDraws32 = 5,
    FlushDraws512 = 6,
    BackWait = 9,
    HostImport = 10,
    NanSafeMinMax = 11,
    FreshBuffers = 12,
    TerrainTrace = 13,
    SkipMkwMovieUpload = 14,
    StrictFpContraction = 15,
};

[[nodiscard]] inline bool Live(bool start_value, u8 knob) {
    return start_value !=
           ((Settings::values.debug_knobs.GetValue() & (1U << (knob & 0xF))) != 0);
}

extern bool g_nan_safe_min_max_start;

[[nodiscard]] inline bool NanSafeMinMaxOn() {
    return Live(g_nan_safe_min_max_start, NanSafeMinMax);
}

[[nodiscard]] inline bool FreshBuffersOn() {
    return Live(false, FreshBuffers);
}

[[nodiscard]] inline bool StrictFpContractionOn() {
    return Live(false, StrictFpContraction);
}

}

namespace Nx2Perf {

enum class Opt : unsigned {
    Bounds,
    Method,
    CbBatch,
    CleanWords,
    IndexRebind,
    UsageTracker,
    FrontSleep,
    SubmitBudget,
    FragmentBarrier,
    FenceFlush,
    PipelineRetention,
    SortedPageBatches,
    QmdScratch,
    QueryDiagnostics,
    QueryUploadScratch,
    MacroReadEarly,
    MacroReadCbOverlay,
    MacroReadWriterSet,
    PreflushAging,
    EagerPublish,
    FrontSameFirst,
    FrontClassTable,
    FrontRun,
    MacroBatch,
    MacroBorrow,
    MacroState,
    DownloadBatch,
    PipelineFastCache,
    DrawPreamble,
    BindMemo,
    SubmitWhileWaited,
    PipelineKeepPreloaded,
    BankOncePerFrame,
    DirtyGatherFast,
    HandlePageCache,
    DmaForward,
    DrawBeginCoalesce,
    PendingWake,
    DiagDrawLite,
    ShaderBuildBudget,
    ComputeRebuildAsync,
    ComputePreloadVariants,
    StaleTargetSkip,
    GeometryConsistency,
    BuildOrderPriority,
    ReplayDiskRecordings,
    QueueDeferredTranslation,
    StageInFlight,
    SharedPipelineLayouts,
    TranslationPriority,
    SavedPipelineLayouts,
    HelpWhileInFlight,
    Count,
};

inline constexpr std::array<std::string_view, static_cast<size_t>(Opt::Count)> opt_names{
    "bounds", "method", "cb_batch", "clean_words", "index_rebind", "usage_tracker", "front_sleep",
    "submit_budget", "fragment_barrier", "fence_flush", "pipeline_retention", "sorted_page_batches",
    "qmd_scratch", "query_diagnostics", "query_upload_scratch", "macro_read_early",
    "macro_read_cb_overlay", "macro_read_writer_set", "preflush_aging", "eager_publish",
    "front_same_first", "front_class_table", "front_run", "macro_batch", "macro_borrow",
    "macro_state", "download_batch", "pipeline_fast_cache", "draw_preamble", "bind_memo",
    "submit_while_waited", "pipeline_keep_preloaded", "bank_once_per_frame", "dirty_gather_fast",
    "handle_page_cache", "dma_forward", "draw_begin_coalesce", "pending_wake", "diag_draw_lite",
    "shader_build_budget", "compute_rebuild_async", "compute_preload_variants", "stale_target_skip",
    "geometry_consistency", "build_order_priority", "replay_disk_recordings",
    "queue_deferred_translation", "stage_in_flight", "shared_pipeline_layouts",
    "translation_priority", "saved_pipeline_layouts",
    "help_while_in_flight",
};

static_assert(static_cast<size_t>(Opt::Count) <= 64, "the off-mask is 64 bits");
static_assert(
    [] {
        for (const std::string_view name : opt_names) {
            if (name.empty()) {
                return false;
            }
        }
        return true;
    }(),
    "every switch needs a name in opt_names");

constexpr u64 Bit(Opt opt) {
    return u64{1} << static_cast<unsigned>(opt);
}

constexpr bool IsOff(u64 mask, size_t index) {
    return ((mask >> index) & 1) != 0;
}

inline constexpr u64 DefaultOffMask() {
    u64 mask = 0;
    for (const Opt opt : {Opt::MacroReadCbOverlay, Opt::MacroReadWriterSet, Opt::PreflushAging,
                          Opt::EagerPublish, Opt::FrontSameFirst, Opt::FrontClassTable,
                          Opt::FrontRun, Opt::MacroBatch, Opt::MacroBorrow, Opt::MacroState,
                          Opt::DownloadBatch, Opt::PipelineFastCache, Opt::DrawPreamble,
                          Opt::BindMemo, Opt::SubmitWhileWaited, Opt::DmaForward,
                          Opt::BankOncePerFrame, Opt::DrawBeginCoalesce, Opt::PendingWake,
                          Opt::DiagDrawLite}) {
        mask |= Bit(opt);
    }
    return mask;
}

[[nodiscard]] u64 ParseOffMask(bool safe, std::string_view on, std::string_view off);

extern bool g_perf_enabled;

inline bool Enabled() {
    return g_perf_enabled;
}

namespace detail {
extern std::atomic<u64> live_off_mask;
u64 InitOffMask();
}

inline bool On(Opt opt) {
    u64 off = detail::live_off_mask.load(std::memory_order_relaxed);
    if (off == ~u64{0}) {
        off = detail::InitOffMask();
    }
    return !IsOff(off, static_cast<size_t>(opt));
}

extern bool g_perf_verify;

inline bool Verify() {
    return g_perf_verify;
}

}

namespace Nx2GpuLatency {

extern std::atomic<u64> g_guest_waits;

inline void NoteGuestWait() {
    g_guest_waits.fetch_add(1, std::memory_order_release);
}

[[nodiscard]] inline u64 GuestWaits() {
    return g_guest_waits.load(std::memory_order_acquire);
}

[[nodiscard]] std::chrono::microseconds Latency();

extern std::atomic<bool> g_steady;

[[nodiscard]] inline bool Steady() {
    return g_steady.load(std::memory_order_relaxed);
}

void Reset();
void NotePresent();

}

namespace Nx2JobStats {

enum class Kind : size_t {
    Register,
    Map,
    Unmap,
    SignalWait,
    FrontDrain,
    Count,
};

inline constexpr std::array<const char*, static_cast<size_t>(Kind::Count)> names{
    "register 101", "map 211", "unmap 213/destroy 102 handler", "unmap/destroy event wait",
    "front drain on map/unmap"};

[[nodiscard]] bool Enabled();

struct Slot {
    std::atomic<u64> count{};
    std::atomic<u64> total_ns{};
    std::atomic<u64> max_ns{};
};

extern std::array<Slot, static_cast<size_t>(Kind::Count)> entries;

void Note(Kind kind, std::chrono::nanoseconds elapsed);

class Timer {
public:
    explicit Timer(Kind kind_) : kind{kind_}, enabled{Enabled()} {
        if (enabled) {
            start = std::chrono::steady_clock::now();
        }
    }
    ~Timer() {
        if (enabled) {
            Note(kind, std::chrono::steady_clock::now() - start);
        }
    }
    Timer(const Timer&) = delete;
    Timer& operator=(const Timer&) = delete;

private:
    Kind kind;
    bool enabled;
    std::chrono::steady_clock::time_point start{};
};

enum class CondReason : size_t {
    Override,
    TrueFalse,
    NoExtension,
    FoundQuery,
    FoundBuffer,
    NoneTracked,
    NotDirty,
    Accepted,
    Count,
};

inline constexpr std::array<const char*, static_cast<size_t>(CondReason::Count)> cond_names{
    "override", "true/false", "no extension", "query found", "buffer found", "none tracked",
    "not dirty", "accepted"};

extern std::array<std::atomic<u64>, static_cast<size_t>(CondReason::Count)> cond_reasons;

[[nodiscard]] bool CondStatsEnabled();

inline void CondNote(CondReason reason) {
    if (CondStatsEnabled()) {
        cond_reasons[static_cast<size_t>(reason)].fetch_add(1, std::memory_order_relaxed);
    }
}

}

namespace Nx2Hazard {

enum class Site : u32 {
    UniformFast,
    UniformCompute,
    UniformReuse,
    ImmediateUpload,
    MappedUpload,
    ClaimGpuModified,
    WriteGpuModified,
    TextureUpload,
    Count,
};

inline constexpr const char* SiteNames[] = {
    "uniform (fast bind)", "uniform (compute)", "uniform (stream reuse)",
    "buffer immediate upload", "buffer mapped upload", "claim of GPU-modified range",
    "write over GPU-modified range", "texture upload"};

extern bool g_hazard_enabled;
extern bool g_hazard_verbose;

[[nodiscard]] inline bool Enabled() {
    return g_hazard_enabled;
}

[[nodiscard]] inline bool Verbose() {
    return g_hazard_verbose;
}

extern std::atomic<u64> g_back_epoch;

[[nodiscard]] inline u64 CurrentEpoch() {
    return Core::g_nx2_present_count.load(std::memory_order_relaxed);
}

inline void SetListEpoch(u64 epoch) {
    g_back_epoch.store(epoch, std::memory_order_relaxed);
}

namespace Detail {
void NoteGuestWriteImpl(DAddr addr, u64 size);
void CheckReadImpl(Site site, DAddr addr, u64 size);
void CountReadImpl(Site site, u64 size);
void NoteGpuModifiedWriteImpl(Site site, DAddr addr, u64 size);
void LogSummaryImpl();
}

inline void NoteGuestWrite(DAddr addr, u64 size) {
    if (Enabled()) {
        Detail::NoteGuestWriteImpl(addr, size);
    }
}

inline void CheckRead(Site site, DAddr addr, u64 size) {
    if (Enabled()) {
        Detail::CheckReadImpl(site, addr, size);
    }
}

inline void CountRead(Site site, u64 size) {
    if (Enabled()) {
        Detail::CountReadImpl(site, size);
    }
}

inline void NoteGpuModifiedWrite(Site site, DAddr addr, u64 size) {
    if (Enabled()) {
        Detail::NoteGpuModifiedWriteImpl(site, addr, size);
    }
}

inline void LogSummary() {
    if (Enabled()) {
        Detail::LogSummaryImpl();
    }
}

}

namespace Nx2Sampler {

class Sampler {
public:
    static void MaybeStart();
};

}

namespace Nx2ComputeWrites {

static constexpr size_t MaxWrittenSsbos = 8;
static constexpr size_t MaxWrittenImages = 4;
static constexpr size_t TableSets = 2048;
static constexpr size_t TableWays = 2;

struct WrittenSsboSlot {
    u32 cbuf_index{};
    u32 cbuf_offset{};
    u32 indirect_offset{~0U};
};

struct WrittenImageSlot {
    u32 cbuf_index{};
    u32 cbuf_offset{};
    u32 size_shift{};
};

struct Schema {
    u64 address_space{};
    u64 code_addr{};
    u64 map_serial{};
    u64 generation{};
    u8 image_count{};
    u8 count{};
    bool placeable{};
    std::array<WrittenSsboSlot, MaxWrittenSsbos> ssbos{};
    std::array<WrittenImageSlot, MaxWrittenImages> images{};
};

[[nodiscard]] u64 Generation() noexcept;
void InvalidateAll() noexcept;
void Publish(u64 address_space, u64 code_addr, u64 map_serial, const Shader::Info& info,
             bool null_slots_empty, bool mapping_sized) noexcept;
[[nodiscard]] bool Lookup(u64 address_space, u64 code_addr, u64 map_serial, Schema& out) noexcept;

}

namespace Nx2DrawStats {

enum class Site : u32 {
    FindBufferIndex,
    FindBufferVertex,
    FindBufferUniform,
    FindBufferStorage,
    FindBufferTexture,
    FindBufferOther,
    HandleRead,
    SamplerLookup,
    ImageViewLookup,
    UniformSmall,
    UniformSmallBinds,
    UniformTickMiss,
    UniformMedium,
    UniformBank,
    StageBindUniform,
    StageBindStorage,
    StageBindTexture,
    LockPrepareDraw,
    LockInlineMemory,
    LockInvalidation,
    LockCpuWrite,
    Count,
};

inline constexpr std::array<const char*, static_cast<size_t>(Site::Count)> SiteNames{
    "FindBuffer (index)",     "FindBuffer (vertex)",  "FindBuffer (uniform)",
    "FindBuffer (storage)",   "FindBuffer (texture)", "FindBuffer (other)",
    "texture handle read",    "GetSamplerId",         "VisitImageView",
    "uniform bind <= 4 KiB",  "small binds: reused (tick)", "equal bytes, other tick",
    "uniform bind 4-64 KiB",  "uniform bind 64 KiB bank",
    "stage bind: uniform",    "stage bind: storage",  "stage bind: texture",
    "lock: PrepareDraw",      "lock: inline memory",  "lock: invalidation",
    "lock: CPU write fault"};

extern bool g_bind_stats_enabled;
extern bool g_bind_stats_hash;

[[nodiscard]] inline bool Enabled() {
    return g_bind_stats_enabled;
}

[[nodiscard]] inline bool HashContents() {
    return g_bind_stats_hash;
}

struct Probe {
    std::atomic<u64> calls{0};
    std::atomic<u64> hits{0};
    std::atomic<u64> ticks{0};
};

extern std::array<Probe, static_cast<size_t>(Site::Count)> g_probes;
extern std::atomic<u64> g_draws;

[[nodiscard]] inline u64 Ticks() {
#if defined(_MSC_VER) && (defined(_M_X64) || defined(_M_IX86))
    return __rdtsc();
#elif defined(__x86_64__) || defined(__i386__)
    return __builtin_ia32_rdtsc();
#else
    return static_cast<u64>(std::chrono::steady_clock::now().time_since_epoch().count());
#endif
}

#if defined(_M_X64) || defined(_M_IX86) || defined(__x86_64__) || defined(__i386__)
inline constexpr u64 UncontendedLockTicks = 1500;
#else
inline constexpr u64 UncontendedLockTicks = static_cast<u64>(
    std::chrono::duration_cast<std::chrono::steady_clock::duration>(std::chrono::nanoseconds{500})
        .count());
#endif

inline thread_local Site t_find_site = Site::FindBufferOther;

class FindCaller {
public:
    explicit FindCaller(Site site) : previous{t_find_site}, enabled{Enabled()} {
        if (enabled) {
            t_find_site = site;
        }
    }
    ~FindCaller() {
        if (enabled) {
            t_find_site = previous;
        }
    }
    FindCaller(const FindCaller&) = delete;
    FindCaller& operator=(const FindCaller&) = delete;

private:
    Site previous;
    bool enabled;
};

class Timer {
public:
    explicit Timer(Site site_) : site{site_}, enabled{Enabled()} {
        if (enabled) {
            start = Ticks();
        }
    }
    ~Timer() {
        if (!enabled) {
            return;
        }
        Probe& probe = g_probes[static_cast<size_t>(site)];
        probe.calls.fetch_add(1, std::memory_order_relaxed);
        probe.ticks.fetch_add(Ticks() - start, std::memory_order_relaxed);
        if (hit) {
            probe.hits.fetch_add(1, std::memory_order_relaxed);
        }
    }
    Timer(const Timer&) = delete;
    Timer& operator=(const Timer&) = delete;

    bool hit{};

private:
    Site site;
    bool enabled;
    u64 start{};
};

class LockTimer {
public:
    explicit LockTimer(Site site_) : site{site_}, enabled{Enabled()} {
        if (enabled) {
            start = Ticks();
        }
    }
    void Acquired() {
        if (!enabled) {
            return;
        }
        const u64 waited = Ticks() - start;
        Probe& probe = g_probes[static_cast<size_t>(site)];
        probe.calls.fetch_add(1, std::memory_order_relaxed);
        probe.ticks.fetch_add(waited, std::memory_order_relaxed);
        if (waited < UncontendedLockTicks) {
            probe.hits.fetch_add(1, std::memory_order_relaxed);
        }
    }

private:
    Site site;
    bool enabled;
    u64 start{};
};

inline void Note(Site site, bool hit) {
    if (!Enabled()) {
        return;
    }
    Probe& probe = g_probes[static_cast<size_t>(site)];
    probe.calls.fetch_add(1, std::memory_order_relaxed);
    if (hit) {
        probe.hits.fetch_add(1, std::memory_order_relaxed);
    }
}

[[nodiscard]] bool SameAsLast(u64 key, u64 value);

[[nodiscard]] inline u64 HashBytes(const u8* data, size_t size) {
    u64 hash = 0xcbf29ce484222325ULL;
    size_t i = 0;
    for (; i + 8 <= size; i += 8) {
        u64 word;
        std::memcpy(&word, data + i, 8);
        hash = (hash ^ word) * 0x100000001b3ULL;
    }
    for (; i < size; ++i) {
        hash = (hash ^ data[i]) * 0x100000001b3ULL;
    }
    return hash;
}

namespace Detail {
void OnDrawImpl();
}

inline void OnDraw() {
    if (Enabled()) {
        Detail::OnDrawImpl();
    }
}

}

namespace Nx2FastDraw {

enum class Reason : u8 {
    Register,
    Method,
    ConstantData,
    InlineData,
    OtherEngine,
    Call,
    TickWork,
    Invalidation,
    Fence,
    IndirectReset,
    Frame,
    TextureHeaders,
    DeltaOverflow,
    Map,
    Count,
};

inline constexpr std::array<const char*, static_cast<size_t>(Reason::Count)> reason_names{
    "register",      "method",        "constant buffer data", "inline data",
    "other engine",  "deferred call", "tick work",            "invalidation",
    "fence release", "indirect reset", "frame",               "texture header data",
    "delta overflow", "memory map",
};

extern std::atomic<bool> g_enabled;
extern bool g_env_enabled;

[[nodiscard]] inline bool Enabled() {
    return g_env_enabled && g_enabled.load(std::memory_order_relaxed);
}

inline void SetEnabledForTest(bool on) {
    g_enabled.store(on, std::memory_order_relaxed);
}

extern std::atomic<bool> g_dynamic_vertex_input;

[[nodiscard]] inline bool DynamicVertexInput() {
    return g_dynamic_vertex_input.load(std::memory_order_relaxed);
}

enum class DynamicStateFeature : u32 {
    Extended,
    Extended2,
    Extended2LogicOp,
    Extended3Blend,
    Extended3Enables,
    DynamicVertexInput,
    DepthClampEnable,
    LogicOpEnable,
    LineStippleEnable,
    ColorWriteEnable,
    DepthClampRange,
};

extern std::atomic<u32> g_dynamic_state_features;

inline void SetDynamicStateFeatures(u32 features) {
    g_dynamic_state_features.store(features, std::memory_order_relaxed);
}

inline void SetDynamicStateFeaturesForTest(u32 features) {
    g_dynamic_state_features.store(features, std::memory_order_relaxed);
}

inline void SetDynamicVertexInputForTest(bool on) {
    g_dynamic_vertex_input.store(on, std::memory_order_relaxed);
    constexpr u32 bit = u32{1} << static_cast<u32>(DynamicStateFeature::DynamicVertexInput);
    if (on) {
        g_dynamic_state_features.fetch_or(bit, std::memory_order_relaxed);
    } else {
        g_dynamic_state_features.fetch_and(~bit, std::memory_order_relaxed);
    }
}

[[nodiscard]] inline bool DynamicStateEnabled(DynamicStateFeature feature) {
    return (g_dynamic_state_features.load(std::memory_order_relaxed) &
            (u32{1} << static_cast<u32>(feature))) != 0;
}

[[nodiscard]] inline bool DynamicBlendState() {
    return DynamicStateEnabled(DynamicStateFeature::Extended3Blend) &&
           DynamicStateEnabled(DynamicStateFeature::DynamicVertexInput);
}

extern bool g_verify_enabled;

[[nodiscard]] inline bool VerifyEnabled() {
    return g_verify_enabled;
}

extern std::atomic<u64> g_serial;
extern std::atomic<u32> g_last_break;

inline void Break(Reason reason, u32 method = 0) {
    if (Enabled()) {
        g_serial.fetch_add(1, std::memory_order_relaxed);
        g_last_break.store(static_cast<u32>(reason) | (method << 8), std::memory_order_relaxed);
    }
}

inline u64 Serial() {
    return g_serial.load(std::memory_order_relaxed);
}

class DeviceSpans {
public:
    void Update(const Tegra::MemoryManager& memory, GPUVAddr address, u64 size);

    [[nodiscard]] bool Intersects(DAddr begin, DAddr end) const;

private:
    const Tegra::MemoryManager* memory{};
    GPUVAddr address{};
    u64 size{};
    u64 map_serial{};
    std::vector<std::pair<DAddr, DAddr>> spans;
};

struct Delta {
    static constexpr size_t MaxWrites = 64;

    std::array<u32, 5> binds{};
    std::array<GPUVAddr, MaxWrites> write_begin{};
    std::array<GPUVAddr, MaxWrites> write_end{};
    u32 num_writes{};
    std::array<DAddr, MaxWrites> device_begin{};
    std::array<DAddr, MaxWrites> device_end{};
    u32 num_device_writes{};

    void Clear() noexcept {
        binds = {};
        num_writes = 0;
        num_device_writes = 0;
    }

    [[nodiscard]] bool Empty() const {
        return num_writes == 0 && (binds[0] | binds[1] | binds[2] | binds[3] | binds[4]) == 0;
    }

    [[nodiscard]] bool Reaches(GPUVAddr address, u64 size, const DeviceSpans& spans) const {
        for (u32 write = 0; write < num_writes; ++write) {
            if (write_begin[write] < address + size && address < write_end[write]) {
                return true;
            }
        }
        for (u32 write = 0; write < num_device_writes; ++write) {
            if (spans.Intersects(device_begin[write], device_end[write])) {
                return true;
            }
        }
        return false;
    }
};

extern Delta g_delta;

inline bool AppendRange(std::array<u64, Delta::MaxWrites>& begins,
                        std::array<u64, Delta::MaxWrites>& ends, u32& count, u64 begin, u64 end) {
    if (count != 0 && ends[count - 1] == begin) {
        ends[count - 1] = end;
        return true;
    }
    if (count == Delta::MaxWrites) {
        return false;
    }
    begins[count] = begin;
    ends[count] = end;
    ++count;
    return true;
}

inline void NoteBind(size_t stage, u32 slot) {
    if (Enabled()) {
        g_delta.binds[stage] |= 1U << slot;
    }
}

inline void NoteConstantData(GPUVAddr begin, GPUVAddr end) {
    if (!Enabled()) {
        return;
    }
    Delta& delta = g_delta;
    if (!AppendRange(delta.write_begin, delta.write_end, delta.num_writes, begin, end)) {
        Break(Reason::DeltaOverflow);
    }
}

inline void NoteDeviceData(DAddr begin, DAddr end) {
    if (!Enabled()) {
        return;
    }
    Delta& delta = g_delta;
    if (!AppendRange(delta.device_begin, delta.device_end, delta.num_device_writes, begin, end)) {
        Break(Reason::DeltaOverflow);
    }
}

}

namespace ResourceTrace {

class Journal {
public:
    explicit Journal(size_t max_bytes = 8U << 20, size_t max_events = 16384)
        : byte_limit{max_bytes}, event_limit{max_events} {}

    void Push(std::string event) {
        if (event.size() > byte_limit || event_limit == 0) {
            ++dropped;
            return;
        }
        while (!events.empty() &&
               (bytes + event.size() > byte_limit || events.size() >= event_limit)) {
            bytes -= events.front().size();
            events.pop_front();
            ++dropped;
        }
        bytes += event.size();
        events.push_back(std::move(event));
    }

    void Write(std::ostream& out) const {
        for (const auto& event : events) {
            out << event << '\n';
        }
    }

    [[nodiscard]] size_t Dropped() const {
        return dropped;
    }
    [[nodiscard]] size_t Bytes() const {
        return bytes;
    }
    [[nodiscard]] size_t Size() const {
        return events.size();
    }

private:
    size_t byte_limit;
    size_t event_limit;
    size_t bytes{};
    size_t dropped{};
    std::deque<std::string> events;
};

extern std::atomic<bool> enabled;
extern std::atomic<bool> sampling;

[[nodiscard]] inline bool Enabled() {
    return enabled.load(std::memory_order_relaxed);
}
[[nodiscard]] inline bool Sampling() {
    return sampling.load(std::memory_order_relaxed);
}

inline constexpr u64 TERRAIN_PROGRAM_KEY = 0x44c5c4f3fdaaf250ULL;

[[nodiscard]] inline bool HasTerrainProgram(std::span<const u64> native_keys) {
    return std::ranges::find(native_keys, TERRAIN_PROGRAM_KEY) != native_keys.end();
}

void TickFrame();
void Stop();
[[nodiscard]] bool BeginDraw(std::span<const u64> native_keys);
[[nodiscard]] u64 NewIdentity();
void Note(std::string_view kind, std::string fields, bool critical = false);
void NoteProducer(std::string_view kind, std::string fields, u64 object, u64 program);
void Image(std::string_view event, const ImageBase& image, u32 slot, u64 related = 0);
void WatchBuffer(DAddr address, u64 size);
[[nodiscard]] bool WatchesBuffer(DAddr address, u64 size);

}

namespace Nx2Timeline {

[[nodiscard]] bool Enabled();

constexpr size_t Entries = size_t{1} << 15;

struct Stamps {
    std::array<std::atomic<u64>, Entries> submit{};
    std::array<std::atomic<u64>, Entries> front{};
    std::array<std::atomic<u64>, Entries> back{};
    std::array<std::atomic<u32>, Entries> words{};
    std::array<std::atomic<u64>, Entries> front_cpu{};
    std::array<std::atomic<u64>, Entries> back_cpu{};
    std::atomic<u64> submitted{0};
};

extern Stamps g_stamps;

[[nodiscard]] inline u64 Now() {
    return static_cast<u64>(std::chrono::duration_cast<std::chrono::nanoseconds>(
                                std::chrono::steady_clock::now().time_since_epoch())
                                .count());
}

[[nodiscard]] inline u64 OnSubmit(u32 words) {
    if (!Enabled()) {
        return 0;
    }
    const u64 seq = g_stamps.submitted.fetch_add(1, std::memory_order_relaxed) + 1;
    const size_t index = seq % Entries;
    g_stamps.front[index].store(0, std::memory_order_relaxed);
    g_stamps.back[index].store(0, std::memory_order_relaxed);
    g_stamps.words[index].store(words, std::memory_order_relaxed);
    g_stamps.submit[index].store(Now(), std::memory_order_release);
    return seq;
}

[[nodiscard]] u64 ThreadCpuNow();

inline void OnFront(u64 seq) {
    if (seq != 0) {
        g_stamps.front_cpu[seq % Entries].store(ThreadCpuNow(), std::memory_order_relaxed);
        g_stamps.front[seq % Entries].store(Now(), std::memory_order_release);
    }
}

inline void OnBack(u64 seq) {
    if (seq != 0) {
        g_stamps.back_cpu[seq % Entries].store(ThreadCpuNow(), std::memory_order_relaxed);
        g_stamps.back[seq % Entries].store(Now(), std::memory_order_release);
    }
}

class FrameStats {
public:
    template <typename Log>
    void OnPresent(u64 enter, u64 waited, Log&& log) {
        if (!Enabled()) {
            return;
        }
        const u64 last = g_stamps.submitted.load(std::memory_order_acquire);
        if (previous_return != 0 && last > previous_seq && last - previous_seq < Entries / 2) {
            const auto at = [](const auto& array, u64 seq) {
                return array[seq % Entries].load(std::memory_order_acquire);
            };
            const u64 first_submit = at(g_stamps.submit, previous_seq + 1);
            const u64 last_submit = at(g_stamps.submit, last);
            const u64 last_front = at(g_stamps.front, last);
            const u64 last_back = at(g_stamps.back, last);
            u64 front_busy = 0;
            u64 back_busy = 0;
            u64 words = 0;
            u64 previous_front = 0;
            u64 previous_back = 0;
            for (u64 seq = previous_seq + 1; seq <= last; ++seq) {
                const u64 submitted = at(g_stamps.submit, seq);
                const u64 fronted = at(g_stamps.front, seq);
                const u64 backed = at(g_stamps.back, seq);
                words += g_stamps.words[seq % Entries].load(std::memory_order_relaxed);
                if (fronted != 0) {
                    front_busy += fronted - (std::max)(submitted, previous_front);
                    previous_front = fronted;
                }
                if (backed != 0 && fronted != 0) {
                    back_busy += backed - (std::max)(fronted, previous_back);
                    previous_back = backed;
                }
            }
            if (last_front != 0 && last_back != 0) {
                const u64 front_cpu_now = at(g_stamps.front_cpu, last);
                const u64 back_cpu_now = at(g_stamps.back_cpu, last);
                if (previous_front_cpu != 0) {
                    front_cpu_total += front_cpu_now - previous_front_cpu;
                    back_cpu_total += back_cpu_now - previous_back_cpu;
                }
                previous_front_cpu = front_cpu_now;
                previous_back_cpu = back_cpu_now;
                ++frames;
                lists += last - previous_seq;
                Add(guest_before_first, first_submit, previous_return);
                Add(last_submit_before_present, enter, last_submit);
                lag_front += Signed(last_front, enter);
                lag_back += Signed(last_back, enter);
                Add(wake_after_back, waited, last_back);
                total_wait += waited - enter;
                front_ms += front_busy;
                back_ms += back_busy;
                total_words += words;
                frame_time += enter - previous_enter;
            }
        }
        previous_seq = last;
        previous_enter = enter;
        previous_return = Now();
        if (frames >= 300) {
            const double n = static_cast<double>(frames);
            const auto ms = [n](u64 sum) { return static_cast<double>(sum) / 1e6 / n; };
            log(frames, static_cast<double>(lists) / n, static_cast<double>(total_words) / n,
                ms(frame_time), ms(guest_before_first), ms(last_submit_before_present),
                static_cast<double>(lag_front) / 1e6 / n, static_cast<double>(lag_back) / 1e6 / n,
                ms(wake_after_back), ms(total_wait), ms(front_cpu_total), ms(back_cpu_total));
            const u64 keep_front = previous_front_cpu;
            const u64 keep_back = previous_back_cpu;
            const u64 keep_return = previous_return;
            *this = FrameStats{};
            previous_front_cpu = keep_front;
            previous_back_cpu = keep_back;
            previous_seq = last;
            previous_enter = enter;
            previous_return = keep_return;
        }
    }

private:
    static void Add(u64& sum, u64 later, u64 earlier) {
        sum += later > earlier ? later - earlier : 0;
    }
    static s64 Signed(u64 later, u64 earlier) {
        return static_cast<s64>(later) - static_cast<s64>(earlier);
    }

    u64 previous_seq{};
    u64 previous_enter{};
    u64 previous_return{};
    u64 frames{};
    u64 lists{};
    u64 total_words{};
    u64 frame_time{};
    u64 guest_before_first{};
    u64 last_submit_before_present{};
    s64 lag_front{};
    s64 lag_back{};
    u64 wake_after_back{};
    u64 total_wait{};
    u64 front_ms{};
    u64 back_ms{};
    u64 front_cpu_total{};
    u64 back_cpu_total{};
    u64 previous_front_cpu{};
    u64 previous_back_cpu{};
};

}

namespace Nx2Profile {

enum class Zone : u32 {
    Other,
    Idle,
    PendingSleep,
    ResumePending,
    Push,
    Tick,
    Run,
    FlushInvalidate,
    Macro,
    Draw,
    Clear,
    Compute,
    FlushWork,
    PipelineLookup,
    Configure,
    SyncDescriptors,
    ReadHandles,
    FillImageViews,
    TextureBuffers,
    UpdateBuffers,
    DescriptorAcquire,
    BindStageBuffers,
    PushDescriptors,
    RenderTargets,
    ConfigureDraw,
    DynamicState,
    DrawRecord,
    TextureUpload,
    Fence,
    FenceSkipped,
    Method,
    SplitDrain,
    SplitWait,
    SignalOrdering,
    ListCopyWait,
    BindUniformBank,
    BindUniformStream,
    BindUniformCached,
    BindStorage,
    BackReplay,
    BackIdleHook,
    Count,
};

inline constexpr std::array<const char*, static_cast<size_t>(Zone::Count)> zone_names{
    "other",         "idle",          "pending sleep",  "resume pending", "push",
    "tick",          "run",           "flush/inval",    "macro",          "draw",
    "clear",         "compute",       "flush work",     "pipeline lookup", "configure",
    "sync descriptors", "read handles", "fill image views", "texture buffers", "update buffers",
    "descriptor acquire", "bind stage buffers", "push descriptors", "render targets",
    "configure draw", "dynamic state", "draw record", "texture upload", "fence",
    "fence skipped", "method", "split drain", "split wait", "signal ordering",
    "list copy wait",
    "bind uniform bank", "bind uniform stream", "bind uniform cached", "bind storage",
    "back replay", "back idle hook",
};

extern const char* g_profile_env;
extern std::atomic<bool> g_enabled;
extern std::atomic<u64> g_window_ns;

inline bool Enabled() {
    return g_enabled.load(std::memory_order_relaxed);
}

[[nodiscard]] bool FastPathsDisabled();

inline bool LightProfile() {
    return Enabled() && !FastPathsDisabled();
}

extern std::atomic<u32> g_generation;

inline void SetEnabled(bool enabled) {
    g_generation.fetch_add(1, std::memory_order_relaxed);
    g_enabled.store(enabled, std::memory_order_relaxed);
}

struct Snapshot {
    std::string thread;
    u64 when_ns{};
    u64 window_ns{};
    struct ZoneStat {
        const char* name;
        double ms;
        double calls;
    };
    std::vector<ZoneStat> zones;
    std::vector<std::pair<const char*, double>> counters;
};

std::mutex& SnapshotMutex();
std::map<std::string, Snapshot>& Snapshots();

inline u64 Now() {
    return static_cast<u64>(Common::g_wall_clock.GetTimeNS().count());
}

struct MacroCounts {
    u64 calls;
    u64 writes;
    u64 same_value;
    u64 ring_words;
    u64 dma_reads;
};

enum class FlushOrigin : u32 {
    Other,
    Waited,
    GpuIdle,
    Budget,
    Fence,
    ListCopy,
    IdleHook,
    Count,
};

inline constexpr std::array<const char*, static_cast<size_t>(FlushOrigin::Count)>
    flush_origin_names{"other", "waited", "gpu idle", "budget", "fence", "list copy", "idle hook"};

struct ThreadData {
    std::array<u64, static_cast<size_t>(Zone::Count)> exclusive_ns{};
    std::array<u64, static_cast<size_t>(Zone::Count)> count{};
    std::array<u64, 80> counters{};
    std::array<u64, static_cast<size_t>(FlushOrigin::Count)> flushes{};
    u64 list_copy_done_ns{};
    u64 list_copy_done_count{};
    std::array<std::pair<u32, u64>, 16> same_executable{};
    std::array<u64, static_cast<size_t>(DrainSite::Count)> drain_ns{};
    std::array<u64, static_cast<size_t>(DrainSite::Count)> drain_count{};
    std::array<MacroCounts, 128> macros{};
    u64 child_ns{};
    u64 window_start{};
    u32 generation{};
};

inline thread_local ThreadData t_data;

struct Totals {
    std::array<u64, static_cast<size_t>(Zone::Count)> exclusive_ns{};
    std::array<u64, static_cast<size_t>(Zone::Count)> count{};
    std::array<u64, 10> counters{};
};

inline thread_local Totals t_totals;

struct PublishedTotals {
    explicit PublishedTotals(std::string thread_) : thread{std::move(thread_)} {}
    std::string thread;
    std::array<std::atomic<u64>, static_cast<size_t>(Zone::Count)> exclusive_ns{};
    std::array<std::atomic<u64>, static_cast<size_t>(Zone::Count)> count{};
    std::array<std::atomic<u64>, 10> counters{};
};

extern std::atomic<bool> g_publish;

std::mutex& PublishedMutex();
std::deque<PublishedTotals>& PublishedThreads();

inline thread_local const char* t_publish_name{};

void Publish(const char* thread_name, u64 now);

class Scope {
public:
    explicit Scope(Zone zone_) : zone{zone_}, enabled{Enabled()} {
        if (!enabled) {
            return;
        }
        parent_child_ns = t_data.child_ns;
        t_data.child_ns = 0;
        start = Now();
    }

    ~Scope() {
        if (!enabled) {
            return;
        }
        const u64 now = Now();
        const u64 elapsed = now - start;
        auto& data = t_data;
        const auto index = static_cast<size_t>(zone);
        data.exclusive_ns[index] += elapsed - data.child_ns;
        ++data.count[index];
        t_totals.exclusive_ns[index] += elapsed - data.child_ns;
        ++t_totals.count[index];
        data.child_ns = parent_child_ns + elapsed;
        if (t_publish_name != nullptr && g_publish.load(std::memory_order_relaxed)) {
            Publish(t_publish_name, now);
        }
    }

    Scope(const Scope&) = delete;
    Scope& operator=(const Scope&) = delete;

private:
    Zone zone;
    bool enabled;
    u64 start{};
    u64 parent_child_ns{};
};

enum class Counter : u32 {
    DownloadBytes,
    DownloadCopies,
    DmaReadBytes,
    DownloadBytesOnDmaPages,
    MethodWrites,
    SameValueWrites,
    AcquireChecks,
    AcquireWaits,
    DmaReadsEarly,
    DmaReadsWaitUnknown,
    DmaReadsWaitGpu,
    DmaReadsWaitWrite,
    AcquirePolls,
    AcquirePollsMet,
    DirectWrites,
    MacroWrites,
    SameExecutableWrites,
    DownloadAge60,
    DownloadAge120,
    DownloadAge600,
    DownloadAge3600,
    DownloadAgeOlder,
    DownloadAgeNone,
    BindMemoHits,
    BindMemoMisses,
    DmaReadsWriterSet,
    DmaReadsWriterSetFallback,
    DmaReadsOverlayNoWait,
    DmaReadsOverlayWaited,
    DmaReadsWaitWriteOther,
    DmaReadsWaitWriteCbLost,
    DmaReadsWaitWriteCbOlder,
    DmaReadsOverlayFallback,
    BankRechecksSkippedByFrame,
    BankLateChanges,
    DrawBeginCoalesced,
    PendingWaits,
    PendingWakePush,
    PendingWakeLatch,
    PendingWakeTimeout,
    CbWords,
    DroppedSameFirst,
    IndirectRecords,
    IndirectRecordsUnordered,
    SampledMemoHits,
    SampledMemoMisses,
    SampledFailNotRemembered,
    SampledFailMeta,
    SampledFailCbuf,
    SampledFailHandle,
    SampledFailTic,
    SampledFailTsc,
    SampledFailImage,
    SampledFailTable,
    SampledFailInvalidated,
    SampledFailView,
    Count,
};

static_assert(static_cast<size_t>(Counter::Count) <= std::tuple_size_v<decltype(ThreadData::counters)>);

extern std::atomic<u64> g_fencing_lock_ns;
extern std::atomic<u64> g_fencing_written_bytes;
extern std::atomic<u64> g_fencing_pops;

std::unordered_set<u64>& DmaReadPages();

inline void Add(Counter counter, u64 amount) {
    if (Enabled()) {
        const size_t index = static_cast<size_t>(counter);
        t_data.counters[index] += amount;
        if (index < t_totals.counters.size()) {
            t_totals.counters[index] += amount;
        }
    }
}

void AddSameExecutable(u32 method);

inline u64 CounterValue(Counter counter) {
    return t_data.counters[static_cast<size_t>(counter)];
}

inline void AddMacro(u32 id, u64 writes, u64 same_value, u64 ring_words, u64 dma_reads) {
    MacroCounts& counts = t_data.macros[id % t_data.macros.size()];
    ++counts.calls;
    counts.writes += writes;
    counts.same_value += same_value;
    counts.ring_words += ring_words;
    counts.dma_reads += dma_reads;
}

inline void AddDrain(DrainSite site, u64 start) {
    if (Enabled()) {
        const auto index = static_cast<size_t>(site);
        t_data.drain_ns[index] += Now() - start;
        ++t_data.drain_count[index];
    }
}

inline thread_local FlushOrigin t_flush_origin{FlushOrigin::Other};

class FlushOriginTag {
public:
    explicit FlushOriginTag(FlushOrigin origin) : enabled{Enabled()} {
        if (enabled) {
            previous = t_flush_origin;
            t_flush_origin = origin;
        }
    }
    ~FlushOriginTag() {
        if (enabled) {
            t_flush_origin = previous;
        }
    }

    FlushOriginTag(const FlushOriginTag&) = delete;
    FlushOriginTag& operator=(const FlushOriginTag&) = delete;

private:
    bool enabled;
    FlushOrigin previous{};
};

inline void AddFlush() {
    if (Enabled()) {
        ++t_data.flushes[static_cast<size_t>(t_flush_origin)];
    }
}

inline void AddListCopyDone(u64 recorded) {
    if (Enabled() && recorded != 0) {
        t_data.list_copy_done_ns += Now() - recorded;
        ++t_data.list_copy_done_count;
    }
}

namespace Detail {
void ReportImpl(const char* thread_name);
}

inline void Report(const char* thread_name = "GPU thread") {
    if (Enabled()) {
        Detail::ReportImpl(thread_name);
    }
}

}

namespace Nx2Spikes {

using Clock = std::chrono::steady_clock;

[[nodiscard]] bool Enabled();

void SetEnabled(bool enabled);

void Configure(double min_ms, double ratio);

void OnPresent(Clock::time_point entered, Clock::time_point waited, Clock::time_point composited,
               Clock::time_point paced);

enum class Event : u32 {
    DriverBuild,
    DriverCompile,
    RuntimePipeline,
    DrawSkipped,
    CpuWriteSlowPath,
    CpuWriteInvalidate,
    CpuWriteLockWait,
    ProtectChange,
    ReadTrapHit,
    Svc,
    SvcSleep,
    SvcWaitSync,
    SvcMutexCondvar,
    SvcAddressArbiter,
    SvcIpc,
    Count,
};

namespace Detail {
extern std::atomic<int> g_counting;
}

[[nodiscard]] inline bool Counting() noexcept {
    return Detail::g_counting.load(std::memory_order_relaxed) > 0;
}

void Note(Event event, Clock::duration time = {}, u64 amount = 0);

void SetPolled(Event event, u64 (*count)(), u64 (*ns)());

struct GuestThreadTicks {
    u64 id{};
    u64 ticks{};
    s32 core{};
};

struct GuestThreadSource {
    bool (*read)(void* user, std::vector<GuestThreadTicks>& threads, u64& clock){};
    std::string (*name)(void* user, u64 id){};
    void* user{};
};

void SetGuestThreadSource(GuestThreadSource source);

struct ZoneTime {
    std::string zone;
    double ms{};
    u64 calls{};
};

struct GpuThreadTimes {
    std::string thread;
    std::vector<ZoneTime> zones;
    std::vector<std::pair<std::string, u64>> counters;
};

struct HostThreadTimes {
    std::string name;
    int tid{};
    double cpu_ms{};
    double run_queue_ms{};
};

struct EventTimes {
    std::string event;
    u64 count{};
    double ms{};
    u64 amount{};
    const char* unit{};
};

struct GuestThreadTimes {
    u64 id{};
    std::string name;
    s32 core{};
    double cpu_ms{};
};

struct Spike {
    u64 number{};
    u64 present{};
    double at_s{};
    double frame_ms{};
    double median_ms{};
    double game_ms{};
    double fence_ms{};
    double composite_ms{};
    double pace_ms{};
    std::vector<GpuThreadTimes> gpu;
    bool host_sampled{};
    double host_span_ms{};
    std::vector<HostThreadTimes> host;
    u64 minor_faults{};
    u64 major_faults{};
    u64 read_kib{};
    std::vector<EventTimes> events;
    std::vector<GuestThreadTimes> guest;
    std::vector<std::string> log;
};

struct Report {
    bool enabled{};
    double min_ms{};
    double ratio{};
    u64 presents{};
    double median_ms{};
    u64 spikes{};
    std::vector<Spike> recent;
    std::vector<Spike> worst;
};

[[nodiscard]] Report Read(size_t limit);

struct WindowReport {
    double seconds{};
    std::vector<EventTimes> events;
    std::vector<GuestThreadTimes> guest;
    bool host_sampled{};
    std::vector<HostThreadTimes> host;
    u64 minor_faults{};
    u64 major_faults{};
    u64 read_kib{};
};

class Window {
public:
    Window();
    ~Window();
    Window(const Window&) = delete;
    Window& operator=(const Window&) = delete;

    [[nodiscard]] WindowReport Finish(size_t max_threads = 12);

private:
    struct Impl;
    std::unique_ptr<Impl> impl;
};

void Clear();

[[nodiscard]] std::string Summary(const Spike& spike);

}

namespace Nx2Diag {

const char* Env(const char* name);
[[nodiscard]] bool CountersEnabled();
[[nodiscard]] const std::filesystem::path& DrawListDir();
[[nodiscard]] const std::filesystem::path& AblateFile();
[[nodiscard]] bool SamplesEnabled();
[[nodiscard]] bool DrawIntakeEnabled();

inline constexpr u32 MaxProbeQueries = 8192;

[[nodiscard]] std::string Hex16(u64 value);
std::string& LabStatus();
bool StartLab();

struct LiteAnswer {
    u64 vs{};
    u64 ps{};
    u64 generation{};
    u64 vkey{};
    u64 pkey{};
    bool ablated_v{};
    bool ablated_p{};
    bool inspect_v{};
    bool inspect_p{};
};

struct LitePending {
    u64 vs{};
    u64 ps{};
    const char* outcome{};
    u64 vkey{};
    u64 pkey{};
    u64 n{};
    u64 instances{};
    u64 vertices{};
    u64 last_seq{};
    u64 last_frame{};
    u32 width{};
    u32 height{};
};

struct LiteTable {
    static constexpr u32 Size = 1024;
    static constexpr u32 FoldAt = Size * 3 / 4;
    std::array<LiteAnswer, Size> answers{};
    std::array<LitePending, Size> pending{};
    std::array<u16, Size> used_index{};
    u32 used{};
    u32 adds_since_check{};
    u64 generation{};
    u64 seq{};
    std::chrono::steady_clock::time_point last_fold{};
};

inline u32 LiteHash(u64 vs, u64 ps, const void* outcome) {
    u64 h = vs * 0x9E3779B97F4A7C15ULL;
    h ^= (ps + 0x632BE59BD9B4E019ULL) * 0xC2B2AE3D27D4EB4FULL;
    h ^= static_cast<u64>(reinterpret_cast<std::uintptr_t>(outcome)) * 0x165667B19E3779F9ULL;
    return static_cast<u32>(h ^ (h >> 32));
}

inline std::unique_ptr<LiteTable>& ThreadLite() {
    thread_local std::unique_ptr<LiteTable> table;
    return table;
}

class Diagnostics {
public:
    struct Quiet {};

    static Diagnostics& Get();
    static Diagnostics& Shadow();

    explicit Diagnostics(Quiet, bool counters = false) : quiet{true}, force_counters{counters} {}

    void Note(bool dispatch, u64 vs, u64 ps, std::string_view outcome, u64 instances, u64 vertices,
              std::string_view detail = {});
    void Touch(char kind, u64 address, std::string_view outcome, u64 instances, u64 vertices,
               u32 width, u32 height);
    void RegisterProgram(u64 address, u64 key, u64 hash = 0);
    void SetTitle(u64 program_id);

    u64 Generation() const {
        return generation.load(std::memory_order_relaxed);
    }

    u64 CurrentFrame() const {
        return frame_now.load(std::memory_order_relaxed);
    }

    LiteAnswer Resolve(u64 vs, u64 ps, bool poll);

    const LiteAnswer& LiteLookup(LiteTable& table, u64 vs, u64 ps) {
        LiteAnswer& entry = table.answers[LiteHash(vs, ps, nullptr) & (LiteTable::Size - 1)];
        if (entry.generation == Generation() && entry.vs == vs && entry.ps == ps) {
            return entry;
        }
        return LiteLookupMiss(table, entry, vs, ps);
    }

    void LiteAdd(LiteTable& table, const LiteAnswer& answer, const char* outcome, u64 instances,
                 u64 vertices, u32 width, u32 height);
    void FoldLite(LiteTable& table);

    void EnableLite() {
        lite_used.store(true, std::memory_order_relaxed);
    }

    void ShadowDraw(u64 frame_value, const LiteAnswer& answer, const char* outcome, u64 instances,
                    u64 vertices, u32 width, u32 height, bool counters);
    u64 DrawDifferences(Diagnostics& other, u32& lines);
    u64 ProgramKey(u64 address);

    bool Capturing() const {
        return capturing.load(std::memory_order_relaxed);
    }

    void DrawIntake(std::string row);
    void Row(const std::string& row, int query = -1, u64 vs = 0, u64 ps = 0);
    int NextQuery();
    u32 QueryCount();
    void SetSamples(std::vector<u64> values);
    void TickFrame();
    std::optional<u32> TakeScreenshotRequest();
    u32 NextSeq();
    bool Ablated(char kind, u64 address);
    bool Inspecting(u64 key);
    void Observe(u64 key, u32 slot, const std::vector<u32>& words);

private:
    Diagnostics();

    struct Count {
        u64 n{};
        u64 instances{};
        u64 vertices{};
        std::string detail;
    };

    struct Program {
        u64 address{};
        u64 key{};
        u64 draws{};
        u64 instances{};
        u64 vertices{};
        u64 last_frame{};
        u32 width{};
        u32 height{};
        u64 exported_draws{};
        u64 lite_seq{};
        double draws_per_second{};
        std::map<std::string, u64> outcomes;
        struct Probe {
            u64 draws{};
            u64 zero{};
            u64 samples{};
        } probe;
    };

    struct RowEntry {
        std::string text;
        int query;
        u64 vs;
        u64 ps;
    };

    struct Watch {
        std::vector<u32> first;
        u64 last_frame{~u64{}};
        u64 frames_compared{};
        std::map<u32, u64> changes;
        std::set<u32> per_draw;
    };

    const LiteAnswer& LiteLookupMiss(LiteTable& table, LiteAnswer& entry, u64 vs, u64 ps);
    u64 KeyOf(u64 address) const;
    u64 HashOf(u64 address) const;
    static bool Changed(const std::filesystem::path& path, std::filesystem::file_time_type& stamp);
    void Poll();
    void NoteLocked(bool dispatch, u64 vs, u64 ps, std::string_view outcome, u64 n, u64 instances,
                    u64 vertices, std::string_view detail);
    void SummaryLocked();
    void TouchLocked(char kind, u64 address, u64 key, std::string_view outcome, u64 n, u64 instances,
                     u64 vertices, u32 width, u32 height, u64 last_frame, const u64* lite_seq);
    void FoldLocked(LiteTable& table, bool counters);
    void FoldOwnLocked();
    void Export(const std::filesystem::path& dir, double seconds);

    std::mutex mutex;
    std::map<std::tuple<bool, u64, u64, std::string>, Count> counts;
    std::map<std::pair<bool, std::string>, u64> window;
    std::map<std::pair<char, u64>, Program> programs;
    std::map<u64, u64> program_keys;
    std::map<u64, u64> program_hashes;
    u64 title{};
    std::map<std::pair<u64, u32>, Watch> watches;
    std::chrono::steady_clock::time_point last_summary{std::chrono::steady_clock::now()};
    std::chrono::steady_clock::time_point last_export{std::chrono::steady_clock::now()};
    std::chrono::steady_clock::time_point last_poll{};
    std::set<std::pair<char, u64>> ablated;
    std::set<u64> ablated_keys;
    std::set<u64> inspected;
    std::filesystem::file_time_type ablate_stamp{};
    std::filesystem::file_time_type inspect_stamp{};
    std::vector<RowEntry> rows;
    std::vector<std::string> intake_rows;
    u32 intake_dropped{};
    std::vector<u64> samples;
    u32 query_count{};
    std::atomic<bool> capturing{};
    u32 seq{};
    u32 next_capture{};
    std::optional<u32> screenshot_request;
    u64 frame{};
    std::atomic<u64> frame_now{};
    std::atomic<u64> generation{1};
    std::atomic<bool> lite_used{};
    bool quiet{};
    bool force_counters{};
};

[[nodiscard]] bool Active();
[[nodiscard]] bool Ablates();

}

}

namespace VideoCore::Nx2Debug {

enum class Consumer { EmulatedGpu, Nvn };

using ConsumerResolver = Consumer (*)();

struct Submission {
    u64 ticket{};
    std::string error;
};

struct CaptureRequest {
    u64 ticket{};
    std::filesystem::path directory;
    bool sampled{};
    bool buffers{};
    bool previews_only{};
    u32 preview_max{};
    u64 sampled_max_bytes{};
    std::vector<u32> sampled_tics;
};

struct CaptureResult {
    std::string error;
    Consumer consumer{Consumer::EmulatedGpu};
};

struct GpuReadRequest {
    u64 ticket{};
    u64 gpu_address{};
    u64 size{};
};

struct GpuReadResult {
    std::vector<u8> bytes;
    u64 address_space{};
    std::string error;
    std::string source;
    Consumer consumer{Consumer::EmulatedGpu};
};

struct RejectChange {
    u64 generation;
    bool unrejected;
};

struct AstcFusionResult {
    bool supported;
    bool enabled;
    size_t marked_for_refresh;
};

struct AstcFusionRequest {
    std::optional<bool> enable;
    std::promise<AstcFusionResult> result;
};

void BeginSession();
void EndSession();

void SetConsumerResolver(ConsumerResolver resolver);
void RegisterConsumer(Consumer consumer);
void UnregisterConsumer(Consumer consumer);
[[nodiscard]] std::optional<Consumer> RoutedConsumer();
[[nodiscard]] bool ConsumerRegistered(Consumer consumer);

class ConsumerScope {
public:
    explicit ConsumerScope(Consumer consumer_) : consumer{consumer_} {
        RegisterConsumer(consumer);
    }
    ~ConsumerScope() {
        UnregisterConsumer(consumer);
    }
    ConsumerScope(const ConsumerScope&) = delete;
    ConsumerScope& operator=(const ConsumerScope&) = delete;

private:
    Consumer consumer;
};

[[nodiscard]] bool HasRequests() noexcept;

[[nodiscard]] std::future<AstcFusionResult> RequestAstcFusion(std::optional<bool> enable);
[[nodiscard]] std::optional<AstcFusionRequest> TakeAstcFusion();

[[nodiscard]] Submission RequestCapture(CaptureRequest request);
void CancelCapture(u64 ticket);
[[nodiscard]] std::optional<CaptureResult> WaitCapture(u64 ticket,
                                                       std::chrono::milliseconds timeout);
[[nodiscard]] std::optional<CaptureRequest> TakeCapture(Consumer consumer);
[[nodiscard]] bool CaptureLive(u64 ticket);
void FinishCapture(u64 ticket, CaptureResult result);

[[nodiscard]] Submission RequestGpuRead(GpuReadRequest request);
void CancelGpuRead(u64 ticket);
[[nodiscard]] std::optional<GpuReadResult> WaitGpuRead(u64 ticket,
                                                       std::chrono::milliseconds timeout);
[[nodiscard]] std::optional<GpuReadRequest> TakeGpuRead(Consumer consumer);
void FinishGpuRead(u64 ticket, GpuReadResult result);

u64 SetRejected(std::span<const u64> hashes, bool rejected);
[[nodiscard]] std::vector<u64> RejectedHashes();
[[nodiscard]] bool IsRejected(u64 hash);
[[nodiscard]] bool AnyRejected() noexcept;
[[nodiscard]] std::optional<RejectChange> TakeRejectChange();
void NoteRejectApplied(u64 generation);
void NoteUnrejectApplied();
[[nodiscard]] u64 UnrejectEpoch() noexcept;
[[nodiscard]] bool WaitRejectApplied(u64 generation, std::chrono::milliseconds timeout);

}

namespace Tegra {

extern std::atomic<bool> g_nx2_ampere;
extern std::atomic<bool> g_nx2_compute_mapping_sized;

inline constexpr u64 Nx2WrittenPageBits = 12;
extern std::array<std::atomic<u64>, (u64{1} << (36 - Nx2WrittenPageBits)) / 64> g_nx2_gpu_written_pages;
extern std::atomic<u64> g_nx2_gpu_written_generation;

[[nodiscard]] inline u64 Nx2GpuWrittenGeneration() noexcept {
    return g_nx2_gpu_written_generation.load(std::memory_order_acquire);
}

inline constexpr u64 Nx2WrittenRegionBits = 20;
extern std::array<std::atomic<u64>, (u64{1} << (36 - Nx2WrittenRegionBits)) / 64>
    g_nx2_gpu_written_regions;

void Nx2MarkGpuWritten(u64 device_address, u64 size);

extern std::array<std::atomic<u64>, (u64{1} << (36 - Nx2WrittenPageBits)) / 64> g_nx2_command_list_pages;
extern std::atomic<bool> g_nx2_has_command_list_pages;

inline constexpr size_t Nx2WriterShaderBits = 65536;
extern std::array<std::atomic<u64>, Nx2WriterShaderBits / 64> g_nx2_graphics_writer_shaders;
extern std::atomic<bool> g_nx2_has_graphics_writer_shaders;

inline void Nx2MarkGraphicsWriterShader(u32 addr_low) {
    if (addr_low == 0) {
        return;
    }
    const u32 hash = (addr_low >> 6) * 0x9e3779b9u;
    const u32 bit_index = hash & (Nx2WriterShaderBits - 1);
    auto& word = g_nx2_graphics_writer_shaders[bit_index / 64];
    const u64 bit = u64{1} << (bit_index % 64);
    if ((word.load(std::memory_order_relaxed) & bit) == 0) {
        word.fetch_or(bit, std::memory_order_release);
        g_nx2_has_graphics_writer_shaders.store(true, std::memory_order_release);
    }
}

[[nodiscard]] inline bool Nx2IsGraphicsWriterShader(u32 addr_low) {
    if (addr_low == 0 || !g_nx2_has_graphics_writer_shaders.load(std::memory_order_acquire)) {
        return false;
    }
    const u32 hash = (addr_low >> 6) * 0x9e3779b9u;
    const u32 bit_index = hash & (Nx2WriterShaderBits - 1);
    const u64 word = g_nx2_graphics_writer_shaders[bit_index / 64].load(std::memory_order_relaxed);
    return (word & (u64{1} << (bit_index % 64))) != 0;
}

inline void Nx2MarkCommandListPage(u64 device_address) {
    const u64 page = device_address >> Nx2WrittenPageBits;
    if (page >= g_nx2_command_list_pages.size() * 64) {
        return;
    }
    auto& word = g_nx2_command_list_pages[page / 64];
    const u64 bit = u64{1} << (page % 64);
    if ((word.load(std::memory_order_relaxed) & bit) == 0) {
        word.fetch_or(bit, std::memory_order_relaxed);
        g_nx2_has_command_list_pages.store(true, std::memory_order_relaxed);
    }
}

[[nodiscard]] inline bool Nx2IsCommandListPage(u64 device_address) {
    const u64 page = device_address >> Nx2WrittenPageBits;
    if (page >= g_nx2_command_list_pages.size() * 64) {
        return false;
    }
    return (g_nx2_command_list_pages[page / 64].load(std::memory_order_relaxed) >> (page % 64)) & 1;
}

extern std::atomic<u64> g_nx2_code_epoch;

inline void Nx2BumpCodeEpoch() {
    g_nx2_code_epoch.fetch_add(1, std::memory_order_acq_rel);
}

extern std::array<std::atomic<u64>, (u64{1} << (36 - Nx2WrittenPageBits)) / 64> g_nx2_proven_code_pages;
extern std::atomic<bool> g_nx2_has_proven_code;

void Nx2MarkProvenCode(u64 device_address, u64 size);

[[nodiscard]] inline bool Nx2IsProvenCode(u64 device_address, u64 size) {
    if (size == 0 || !g_nx2_has_proven_code.load(std::memory_order_acquire)) {
        return false;
    }
    const u64 last = std::min<u64>((device_address + size - 1) >> Nx2WrittenPageBits,
                                   g_nx2_proven_code_pages.size() * 64 - 1);
    for (u64 page = device_address >> Nx2WrittenPageBits; page <= last; ++page) {
        if ((g_nx2_proven_code_pages[page / 64].load(std::memory_order_acquire) >> (page % 64)) & 1) {
            return true;
        }
    }
    return false;
}

inline void Nx2NoteDeferredCodeWrite(u64 device_address, u64 size) {
    if (Nx2IsProvenCode(device_address, size)) {
        Nx2BumpCodeEpoch();
    }
}

struct Nx2DrawPrograms {
    std::array<u64, 6> addresses{};
    u64 memory_id{};
    u64 map_serial{};
    bool native{};

    bool operator==(const Nx2DrawPrograms&) const = default;
};

struct Nx2NonWriterSet {
    struct Hash {
        size_t operator()(const Nx2DrawPrograms& key) const noexcept {
            u64 hash = key.memory_id * 0x9e3779b97f4a7c15ULL ^ key.map_serial ^ (key.native ? 1 : 0);
            for (const u64 address : key.addresses) {
                hash = (hash ^ address) * 0xff51afd7ed558ccdULL;
                hash ^= hash >> 32;
            }
            return static_cast<size_t>(hash);
        }
    };
    std::mutex mutex;
    Common::unordered_map<Nx2DrawPrograms, u64, Hash> proofs;
    std::atomic<u64> version{1};
};

Nx2NonWriterSet& Nx2NonWriters();
[[nodiscard]] bool Nx2IsNonWriterDraw(const Nx2DrawPrograms& programs, u64 epoch);
void Nx2InsertNonWriterDraw(const Nx2DrawPrograms& programs, u64 epoch);
void Nx2ClearGpuWrittenPages();

inline constexpr u64 Nx2AsyncReportSlots = u64{1} << 16;
extern std::array<std::atomic<u32>, Nx2AsyncReportSlots> g_nx2_async_reports_issued;
extern std::array<std::atomic<u32>, Nx2AsyncReportSlots> g_nx2_async_reports_completed;

void Nx2ClearAsyncReports();

[[nodiscard]] inline u64 Nx2AsyncReportSlot(u64 device_address) {
    return (device_address >> 4) % Nx2AsyncReportSlots;
}

[[nodiscard]] inline bool Nx2AsyncReportsSettled(u64 device_address, u64 size) {
    for (u64 slot = device_address >> 4; slot <= (device_address + size - 1) >> 4; ++slot) {
        const u64 index = slot % Nx2AsyncReportSlots;
        if (g_nx2_async_reports_completed[index].load(std::memory_order_acquire) !=
            g_nx2_async_reports_issued[index].load(std::memory_order_acquire)) {
            return false;
        }
    }
    return true;
}

[[nodiscard]] inline bool Nx2IsGpuWrittenRegion(u64 device_address) {
    const u64 region = device_address >> Nx2WrittenRegionBits;
    if (region >= g_nx2_gpu_written_regions.size() * 64) {
        return false;
    }
    return (g_nx2_gpu_written_regions[region / 64].load(std::memory_order_relaxed) >>
            (region % 64)) &
           1;
}

[[nodiscard]] inline bool Nx2IsGpuWritten(u64 device_address) {
    const u64 page = device_address >> Nx2WrittenPageBits;
    if (page >= g_nx2_gpu_written_pages.size() * 64) {
        return false;
    }
    return (g_nx2_gpu_written_pages[page / 64].load(std::memory_order_relaxed) >> (page % 64)) & 1;
}

[[nodiscard]] inline bool Nx2MayBeGpuWritten(u64 device_address, u64 size) {
    if (size == 0) {
        return false;
    }
    const u64 first = device_address >> Nx2WrittenPageBits;
    const u64 last = (device_address + size - 1) >> Nx2WrittenPageBits;
    if (last < first || last >= g_nx2_gpu_written_pages.size() * 64) {
        return true;
    }
    const u64 first_word = first >> 6;
    const u64 last_word = last >> 6;
    const u64 first_mask = ~u64{0} << (first & 63);
    const u64 last_mask = ~u64{0} >> (63 - (last & 63));
    if (first_word == last_word) {
        return (g_nx2_gpu_written_pages[first_word].load(std::memory_order_relaxed) &
                (first_mask & last_mask)) != 0;
    }
    if ((g_nx2_gpu_written_pages[first_word].load(std::memory_order_relaxed) & first_mask) != 0) {
        return true;
    }
    for (u64 w = first_word + 1; w < last_word; ++w) {
        if (g_nx2_gpu_written_pages[w].load(std::memory_order_relaxed) != 0) {
            return true;
        }
    }
    return (g_nx2_gpu_written_pages[last_word].load(std::memory_order_relaxed) & last_mask) != 0;
}

inline constexpr size_t Nx2MaxSemaphoreRegions = 32;
extern std::array<std::atomic<u64>, Nx2MaxSemaphoreRegions> g_nx2_semaphore_regions;
extern std::array<std::array<std::atomic<u64>, 0x1000 / 4 / 64>, Nx2MaxSemaphoreRegions>
    g_nx2_semaphore_direct;

void Nx2ClearSemaphoreDirect(size_t region);
void Nx2AddSemaphoreRegion(u64 start);
void Nx2SnapshotSemaphores(std::vector<u64>& starts, std::vector<u64>& direct);
bool Nx2RestoreSemaphores(const std::vector<u64>& starts, const std::vector<u64>& direct);
void Nx2RemoveSemaphoreRegion(u64 start);
void Nx2ClearSemaphoreRegions();

inline thread_local bool g_nx2_writing_mirror = false;

bool Nx2NoteSemaphoreRelease(u64 address, u64 size);

using Nx2SparseBackingHandler = std::function<void(u64 gpu_address, u64 size, const u8* data)>;
extern std::recursive_mutex g_nx2_sparse_backing_mutex;
extern Nx2SparseBackingHandler g_nx2_sparse_backing;
extern std::atomic<u64> g_nx2_sparse_low;
extern std::atomic<u64> g_nx2_sparse_high;

void Nx2SetSparseBacking(Nx2SparseBackingHandler handler);
void Nx2AddSparseSpan(u64 gpu_address, u64 size);

inline void Nx2BackSparseWrite(u64 gpu_address, u64 size, const void* data) {
    if (gpu_address + size <= g_nx2_sparse_low.load(std::memory_order_relaxed) ||
        gpu_address >= g_nx2_sparse_high.load(std::memory_order_relaxed)) {
        return;
    }
    std::scoped_lock lk{g_nx2_sparse_backing_mutex};
    if (g_nx2_sparse_backing) {
        g_nx2_sparse_backing(gpu_address, size, static_cast<const u8*>(data));
    }
}

struct Nx2SparseRegionState {
    u64 size;
    u64 block_size;
    std::vector<bool> written;
    std::vector<bool> mapped;
};

inline constexpr u64 Nx2SparseTileSize = 64ULL << 10;
extern std::mutex g_nx2_sparse_state_mutex;
extern std::map<u64, Nx2SparseRegionState> g_nx2_sparse_state;

void Nx2SparseRegionCreated(u64 gpu_address, u64 size, u64 block_size);
void Nx2SparseRegionTiled(u64 gpu_address, u64 size, u64 block_size);
void Nx2SparseRegionDestroyed(u64 gpu_address);

struct Nx2SparseSnapshot {
    u64 low;
    u64 high;
    std::map<u64, Nx2SparseRegionState> regions;
};

Nx2SparseSnapshot Nx2SnapshotSparse();
void Nx2RestoreSparse(Nx2SparseSnapshot snapshot);
void Nx2ClearSparseRegions();
void Nx2SparseBlockWritten(u64 region_address, u64 block);
bool Nx2SparseBlockIsWritten(u64 region_address, u64 block);
void Nx2SparseTilesMapped(u64 region_address, u64 offset, u64 size, bool mapped);
std::vector<std::pair<u64, u64>> Nx2SparseDataRanges(u64 gpu_address, u64 size);
bool Nx2InSparseRegionUnion(u64 gpu_address, u64 size);
bool Nx2InSparseRegion(u64 gpu_address, u64 size);
void Nx2SparseMarkWritten(u64 gpu_address, u64 size);
bool Nx2SparseUnwritten(u64 gpu_address, u64 size);
u64 Nx2SemaphoreMirror(u64 address, u64 size);

namespace Nx2PendingWake {
enum Reason : u32 { ByPush = 1, ByLatch = 2 };

[[nodiscard]] bool On();

extern Common::Event wake_event;
extern std::atomic<bool> front_sleeping;
extern std::atomic<u32> wake_reasons;
extern std::atomic<u64> push_seq;
extern std::atomic<u64> latch_seq;
extern std::atomic<s64> last_latch_ns;
extern std::atomic<u64> verify_unmet;
extern bool verify_resume;

inline s64 NowNs() {
    return std::chrono::duration_cast<std::chrono::nanoseconds>(
               std::chrono::steady_clock::now().time_since_epoch())
        .count();
}

inline void Wake(std::atomic<u64>& seq, u32 reason) {
    seq.fetch_add(1, std::memory_order_seq_cst);
    if (front_sleeping.load(std::memory_order_seq_cst)) {
        wake_reasons.fetch_or(reason, std::memory_order_relaxed);
        wake_event.Set();
    }
}
}

class Nx2SemaphoreWaiters {
public:
    static constexpr u32 AcquireEqual = 0x1;
    static constexpr u32 AcquireGequal = 0x4;
    static constexpr u32 AcquireMask = 0x8;
    static constexpr size_t MaxWaiters = 64;

    static Nx2SemaphoreWaiters& Get();

    bool Add(const void* owner, u64 device_address, u32 value, u32 operation,
             bool latched = false);
    void Remove(const void* owner);

    [[nodiscard]] bool Latched(const void* owner) const {
        if (count.load(std::memory_order_acquire) == 0) {
            return false;
        }
        for (const Slot& slot : waiters) {
            if (slot.owner.load(std::memory_order_acquire) == owner) {
                return slot.latched.load(std::memory_order_acquire);
            }
        }
        return false;
    }

    enum class Event : u32 { Queued, Written, Dropped };

    void Note(u64 device_address, u32 value, Event event) {
        const u64 index = history_head.fetch_add(1, std::memory_order_relaxed) % history.size();
        auto& slot = history[index];
        slot.address.store(device_address, std::memory_order_relaxed);
        slot.value.store(value, std::memory_order_relaxed);
        slot.event.store(static_cast<u32>(event), std::memory_order_relaxed);
        slot.ns.store(static_cast<u64>(std::chrono::duration_cast<std::chrono::nanoseconds>(
                                           std::chrono::steady_clock::now().time_since_epoch())
                                           .count()),
                      std::memory_order_relaxed);
    }

    [[nodiscard]] std::string Describe(u64 device_address) const;
    void OnWrite(u64 device_address, u32 value);

private:
    struct Slot {
        std::atomic<const void*> owner{};
        u64 address{};
        u32 value{};
        u32 operation{};
        std::atomic<bool> latched{};
    };

    static bool Matches(const Slot& slot, u32 current) {
        switch (slot.operation) {
        case AcquireEqual:
            return current == slot.value;
        case AcquireGequal:
            return current >= slot.value;
        case AcquireMask:
            return (current & slot.value) != 0;
        default:
            return false;
        }
    }

    std::mutex mutex;
    std::array<Slot, MaxWaiters> waiters{};
    std::atomic<size_t> count{};

    struct HistorySlot {
        std::atomic<u64> address{};
        std::atomic<u64> ns{};
        std::atomic<u32> value{};
        std::atomic<u32> event{};
    };
    std::array<HistorySlot, 512> history{};
    std::atomic<u64> history_head{};
};

}
