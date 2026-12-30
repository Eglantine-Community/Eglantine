// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#ifdef _WIN32
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#else
#include <ctime>
#endif

#ifdef __linux__
#include <cstdio>
#include <dirent.h>
#include <fcntl.h>
#include <unistd.h>
#endif

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstdlib>
#include <deque>
#include <filesystem>
#include <fstream>
#include <map>
#include <mutex>
#include <optional>
#include <string>
#include <thread>
#include <unordered_map>
#include <vector>

#include <fmt/format.h>

#include "common/fs/path_util.h"
#include "common/log_ring.h"
#include "common/logging.h"
#include "common/settings.h"
#include "common/switches.h"
#include "common/thread.h"
#include "core/hle/nvn/hle_running.h"
#include "video_core/memory_manager.h"
#include "video_core/nx2_debug_control.h"
#include "video_core/nx2_fast_draw.h"
#include "video_core/nx2_knobs.h"
#include "video_core/nx2_perf.h"
#include "video_core/nx2_profile.h"
#include "video_core/nx2_resource_trace.h"
#include "video_core/nx2_spikes.h"
#include "video_core/nx2_timeline.h"
#include "video_core/texture_cache/image_base.h"

namespace VideoCore::Nx2Debug {
namespace {

struct State {
    std::mutex mutex;
    std::condition_variable changed;
    u64 next_ticket{1};
    std::deque<CaptureRequest> captures;
    std::unordered_map<u64, Consumer> active_captures;
    std::unordered_map<u64, CaptureResult> finished;
    std::deque<GpuReadRequest> gpu_reads;
    std::unordered_map<u64, Consumer> active_reads;
    std::unordered_map<u64, GpuReadResult> gpu_read_results;
    std::deque<AstcFusionRequest> astc_fusion;
    std::array<u32, 2> registered{};
    ConsumerResolver resolver{};
    std::vector<u64> rejected;
    u64 reject_generation{};
    u64 applied_generation{};
    bool reject_pending{};
    bool unrejected{};
    bool open{};
    u32 sessions{};
};

State state;
std::atomic<bool> pending{};
std::atomic<bool> any_rejected{};
std::atomic<u64> unreject_epoch{};

size_t Index(Consumer consumer) {
    return consumer == Consumer::Nvn ? 1 : 0;
}

const char* ConsumerName(Consumer consumer) {
    return consumer == Consumer::Nvn ? "NVN (VTX-HLE)" : "emulated GPU";
}

void UpdatePending() {
    pending.store(!state.captures.empty() || !state.gpu_reads.empty() || state.reject_pending ||
                      !state.astc_fusion.empty(),
                  std::memory_order_relaxed);
}

std::optional<Consumer> RouteLocked() {
    const Consumer preferred =
        state.resolver ? state.resolver()
                       : Core::NvnHle::HleRunning() ? Consumer::Nvn : Consumer::EmulatedGpu;
    if (state.registered[Index(preferred)] != 0) {
        return preferred;
    }
    const Consumer other =
        preferred == Consumer::Nvn ? Consumer::EmulatedGpu : Consumer::Nvn;
    if (state.registered[Index(other)] != 0) {
        return other;
    }
    return std::nullopt;
}

std::string SubmitErrorLocked() {
    if (!state.open) {
        return "the debug session is closed";
    }
    if (!RouteLocked()) {
        return "no Vulkan renderer is running to service the request";
    }
    return {};
}

void ClearRequestsLocked() {
    state.captures.clear();
    state.active_captures.clear();
    state.finished.clear();
    state.gpu_reads.clear();
    state.active_reads.clear();
    state.gpu_read_results.clear();
    state.astc_fusion.clear();
    state.reject_pending = false;
    state.unrejected = false;
}

}

void BeginSession() {
    std::scoped_lock lock{state.mutex};
    if (state.sessions++ == 0) {
        ClearRequestsLocked();
        state.rejected.clear();
        state.applied_generation = state.reject_generation;
    }
    state.open = true;
    any_rejected.store(!state.rejected.empty(), std::memory_order_relaxed);
    UpdatePending();
}

void EndSession() {
    {
        std::scoped_lock lock{state.mutex};
        if (state.sessions == 0) {
            return;
        }
        if (--state.sessions != 0) {
            return;
        }
        state.open = false;
        ClearRequestsLocked();
        UpdatePending();
    }
    state.changed.notify_all();
}

void SetConsumerResolver(ConsumerResolver resolver) {
    std::scoped_lock lock{state.mutex};
    state.resolver = resolver;
}

void RegisterConsumer(Consumer consumer) {
    std::scoped_lock lock{state.mutex};
    ++state.registered[Index(consumer)];
}

void UnregisterConsumer(Consumer consumer) {
    {
        std::scoped_lock lock{state.mutex};
        u32& count = state.registered[Index(consumer)];
        if (count != 0) {
            --count;
        }
        if (count != 0) {
            return;
        }
        const std::string error = std::string{"the "} + ConsumerName(consumer) +
                                  " renderer stopped before the request finished";
        for (auto it = state.active_captures.begin(); it != state.active_captures.end();) {
            if (it->second == consumer) {
                state.finished.insert_or_assign(it->first,
                                                CaptureResult{.error = error, .consumer = consumer});
                it = state.active_captures.erase(it);
            } else {
                ++it;
            }
        }
        for (auto it = state.active_reads.begin(); it != state.active_reads.end();) {
            if (it->second == consumer) {
                GpuReadResult result{};
                result.error = error;
                result.consumer = consumer;
                state.gpu_read_results.insert_or_assign(it->first, std::move(result));
                it = state.active_reads.erase(it);
            } else {
                ++it;
            }
        }
    }
    state.changed.notify_all();
}

std::optional<Consumer> RoutedConsumer() {
    std::scoped_lock lock{state.mutex};
    return RouteLocked();
}

bool ConsumerRegistered(Consumer consumer) {
    std::scoped_lock lock{state.mutex};
    return state.registered[Index(consumer)] != 0;
}

bool HasRequests() noexcept {
    return pending.load(std::memory_order_relaxed);
}

std::future<AstcFusionResult> RequestAstcFusion(std::optional<bool> enable) {
    std::scoped_lock lock{state.mutex};
    AstcFusionRequest request{enable, {}};
    auto result = request.result.get_future();
    if (state.open) {
        state.astc_fusion.push_back(std::move(request));
        UpdatePending();
    }
    return result;
}

std::optional<AstcFusionRequest> TakeAstcFusion() {
    std::scoped_lock lock{state.mutex};
    if (state.astc_fusion.empty()) {
        return std::nullopt;
    }
    auto request = std::move(state.astc_fusion.front());
    state.astc_fusion.pop_front();
    UpdatePending();
    return request;
}

Submission RequestCapture(CaptureRequest request) {
    std::scoped_lock lock{state.mutex};
    if (std::string error = SubmitErrorLocked(); !error.empty()) {
        return {.error = std::move(error)};
    }
    if (!state.captures.empty() || !state.active_captures.empty()) {
        return {.error = "another capture is in progress"};
    }
    request.ticket = state.next_ticket++;
    const u64 ticket = request.ticket;
    state.captures.push_back(std::move(request));
    UpdatePending();
    return {.ticket = ticket};
}

void CancelCapture(u64 ticket) {
    std::scoped_lock lock{state.mutex};
    std::erase_if(state.captures,
                  [ticket](const CaptureRequest& request) { return request.ticket == ticket; });
    state.active_captures.erase(ticket);
    state.finished.erase(ticket);
    UpdatePending();
}

std::optional<CaptureResult> WaitCapture(u64 ticket, std::chrono::milliseconds timeout) {
    std::unique_lock lock{state.mutex};
    state.changed.wait_for(lock, timeout,
                           [ticket] { return !state.open || state.finished.contains(ticket); });
    const auto it = state.finished.find(ticket);
    if (!state.open || it == state.finished.end()) {
        return std::nullopt;
    }
    CaptureResult result = std::move(it->second);
    state.finished.erase(it);
    return result;
}

std::optional<CaptureRequest> TakeCapture(Consumer consumer) {
    std::scoped_lock lock{state.mutex};
    if (!state.open || state.captures.empty() || RouteLocked() != consumer) {
        return std::nullopt;
    }
    CaptureRequest request = std::move(state.captures.front());
    state.captures.pop_front();
    state.active_captures.insert_or_assign(request.ticket, consumer);
    UpdatePending();
    return request;
}

bool CaptureLive(u64 ticket) {
    std::scoped_lock lock{state.mutex};
    return state.open && state.active_captures.contains(ticket);
}

void FinishCapture(u64 ticket, CaptureResult result) {
    {
        std::scoped_lock lock{state.mutex};
        const auto it = state.active_captures.find(ticket);
        if (!state.open || it == state.active_captures.end()) {
            return;
        }
        result.consumer = it->second;
        state.active_captures.erase(it);
        state.finished.insert_or_assign(ticket, std::move(result));
    }
    state.changed.notify_all();
}

Submission RequestGpuRead(GpuReadRequest request) {
    std::scoped_lock lock{state.mutex};
    if (std::string error = SubmitErrorLocked(); !error.empty()) {
        return {.error = std::move(error)};
    }
    request.ticket = state.next_ticket++;
    state.gpu_reads.push_back(request);
    UpdatePending();
    return {.ticket = request.ticket};
}

void CancelGpuRead(u64 ticket) {
    std::scoped_lock lock{state.mutex};
    std::erase_if(state.gpu_reads,
                  [ticket](const GpuReadRequest& request) { return request.ticket == ticket; });
    state.active_reads.erase(ticket);
    state.gpu_read_results.erase(ticket);
    UpdatePending();
}

std::optional<GpuReadResult> WaitGpuRead(u64 ticket, std::chrono::milliseconds timeout) {
    std::unique_lock lock{state.mutex};
    state.changed.wait_for(lock, timeout, [ticket] {
        return !state.open || state.gpu_read_results.contains(ticket);
    });
    const auto it = state.gpu_read_results.find(ticket);
    if (!state.open || it == state.gpu_read_results.end()) {
        return std::nullopt;
    }
    GpuReadResult result = std::move(it->second);
    state.gpu_read_results.erase(it);
    return result;
}

std::optional<GpuReadRequest> TakeGpuRead(Consumer consumer) {
    std::scoped_lock lock{state.mutex};
    if (!state.open || state.gpu_reads.empty() || RouteLocked() != consumer) {
        return std::nullopt;
    }
    const GpuReadRequest request = state.gpu_reads.front();
    state.gpu_reads.pop_front();
    state.active_reads.insert_or_assign(request.ticket, consumer);
    UpdatePending();
    return request;
}

void FinishGpuRead(u64 ticket, GpuReadResult result) {
    {
        std::scoped_lock lock{state.mutex};
        const auto it = state.active_reads.find(ticket);
        if (!state.open || it == state.active_reads.end()) {
            return;
        }
        result.consumer = it->second;
        state.active_reads.erase(it);
        state.gpu_read_results.insert_or_assign(ticket, std::move(result));
    }
    state.changed.notify_all();
}

u64 SetRejected(std::span<const u64> hashes, bool rejected) {
    std::scoped_lock lock{state.mutex};
    bool changed = false;
    for (const u64 hash : hashes) {
        const auto it = std::ranges::find(state.rejected, hash);
        if (rejected && it == state.rejected.end()) {
            state.rejected.push_back(hash);
            changed = true;
        } else if (!rejected && it != state.rejected.end()) {
            state.rejected.erase(it);
            state.unrejected = true;
            changed = true;
        }
    }
    any_rejected.store(!state.rejected.empty(), std::memory_order_relaxed);
    if (changed) {
        ++state.reject_generation;
        state.reject_pending = true;
        UpdatePending();
    }
    return state.reject_generation;
}

std::vector<u64> RejectedHashes() {
    std::scoped_lock lock{state.mutex};
    return state.rejected;
}

bool IsRejected(u64 hash) {
    if (!any_rejected.load(std::memory_order_relaxed)) {
        return false;
    }
    std::scoped_lock lock{state.mutex};
    return std::ranges::find(state.rejected, hash) != state.rejected.end();
}

bool AnyRejected() noexcept {
    return any_rejected.load(std::memory_order_relaxed);
}

std::optional<RejectChange> TakeRejectChange() {
    std::scoped_lock lock{state.mutex};
    if (!state.reject_pending) {
        return std::nullopt;
    }
    const RejectChange change{.generation = state.reject_generation,
                              .unrejected = state.unrejected};
    state.reject_pending = false;
    state.unrejected = false;
    UpdatePending();
    return change;
}

void NoteRejectApplied(u64 generation) {
    {
        std::scoped_lock lock{state.mutex};
        state.applied_generation = (std::max)(state.applied_generation, generation);
    }
    state.changed.notify_all();
}

void NoteUnrejectApplied() {
    unreject_epoch.fetch_add(1, std::memory_order_release);
}

u64 UnrejectEpoch() noexcept {
    return unreject_epoch.load(std::memory_order_acquire);
}

bool WaitRejectApplied(u64 generation, std::chrono::milliseconds timeout) {
    std::unique_lock lock{state.mutex};
    return state.changed.wait_for(lock, timeout, [generation] {
        return !state.open || state.applied_generation >= generation;
    }) && state.applied_generation >= generation;
}

}

namespace VideoCommon::Nx2FastDraw {

void DeviceSpans::Update(const Tegra::MemoryManager& memory_, GPUVAddr address_, u64 size_) {
    const u64 serial = memory_.GetMapSerial();
    if (memory == &memory_ && address == address_ && size == size_ && map_serial == serial) {
        return;
    }
    memory = &memory_;
    address = address_;
    size = size_;
    map_serial = serial;
    spans.clear();
    for (const auto& [device, bytes] : memory_.GetSubmappedDeviceRange(address_, size_)) {
        spans.emplace_back(device, device + bytes);
    }
    std::ranges::sort(spans);
    size_t merged = 0;
    for (const auto& span : spans) {
        if (merged != 0 && span.first <= spans[merged - 1].second) {
            spans[merged - 1].second = (std::max)(spans[merged - 1].second, span.second);
        } else {
            spans[merged++] = span;
        }
    }
    spans.resize(merged);
}

bool DeviceSpans::Intersects(DAddr begin, DAddr end) const {
    const auto span = std::ranges::upper_bound(spans, begin, {}, &std::pair<DAddr, DAddr>::second);
    return span != spans.end() && span->first < end;
}

}

namespace VideoCommon::Nx2Perf {
namespace {

constexpr u64 all_opts = ~u64{0} >> (64 - static_cast<unsigned>(Opt::Count));

}

namespace detail {

u64 InitOffMask() {
    [[maybe_unused]] static const bool initialized = [] {
        const char* on_list = Common::Switch::Get("EDEN_NX2_PERF_ON");
        const char* off_list = Common::Switch::Get("EDEN_NX2_PERF_OFF");
        const u64 mask = ParseOffMask(Common::Switch::Get("EDEN_NX2_PERF_SAFE") != nullptr,
                                      on_list ? on_list : "", off_list ? off_list : "");
        std::string state;
        for (size_t i = 0; i < opt_names.size(); ++i) {
            state += fmt::format(" {}={}", opt_names[i], Enabled() && !IsOff(mask, i) ? "on" : "off");
        }
        LOG_INFO(HW_GPU, "Nx2Perf:{}", state);
        live_off_mask.store(Enabled() ? mask : all_opts, std::memory_order_relaxed);
        return true;
    }();
    return live_off_mask.load(std::memory_order_relaxed);
}

}

}

namespace VideoCommon::ResourceTrace {
std::atomic<bool> enabled{};
std::atomic<bool> sampling{};

namespace {
std::mutex mutex;
Journal journal;
Journal critical_journal{2U << 20, 4096};
std::unordered_map<u64, std::array<u64, 3>> repeat_epochs;
u64 suppressed_repeats{};
std::map<std::pair<u64, u64>, u64> producer_epochs;
std::atomic<u64> identity{};
std::atomic<u64> frame{};
u64 sequence{};
u64 session{};
u32 draws{};
bool baseline_pending{};
bool baseline_saved{};
std::filesystem::path directory;
std::vector<std::pair<DAddr, u64>> buffers;

void Append(std::string_view kind, const std::string& fields, bool critical = false) {
    auto event =
        fmt::format(R"({{"seq":{},"frame":{},"kind":"{}"{}{}}})", ++sequence,
                    frame.load(std::memory_order_relaxed), kind, fields.empty() ? "" : ",", fields);
    if (critical)
        critical_journal.Push(event);
    journal.Push(std::move(event));
}

void Save(const char* name, const Journal* source = nullptr) {
    const auto& history = source ? *source : journal;
    std::ofstream out{directory / name, std::ios::trunc};
    out << fmt::format(
               R"({{"kind":"trace","version":1,"session":{},"frame":{},"dropped":{},"events":{},"bytes":{},"suppressed_repeats":{}}})",
               session, frame.load(), history.Dropped(), history.Size(), history.Bytes(),
               suppressed_repeats)
        << '\n';
    history.Write(out);
    out.close();
    if (out.fail()) {
        LOG_ERROR(Render_Vulkan, "Terrain trace: cannot write {}", (directory / name).string());
    } else {
        LOG_INFO(Render_Vulkan, "Terrain trace: saved {} ({} events, {} dropped)",
                 (directory / name).string(), history.Size(), history.Dropped());
    }
}

void SaveHistory() {
    std::error_code error;
    const auto previous = directory / "previous-history.jsonl";
    std::filesystem::remove(previous, error);
    error.clear();
    if (std::filesystem::exists(directory / "history.jsonl", error)) {
        std::filesystem::rename(directory / "history.jsonl", previous, error);
    }
    Save("history.jsonl");
    Save("critical-events.jsonl", &critical_journal);
}
}

u64 NewIdentity() {
    return identity.fetch_add(1, std::memory_order_relaxed) + 1;
}

void TickFrame() {
    static const char* const env = Common::Switch::Get("EDEN_NX2_TERRAIN_TRACE");
    const bool requested =
        (env && env[0] != '\0') || Settings::GetDebugKnobAt(Nx2Knob::TerrainTrace);
    std::scoped_lock lock{mutex};
    if (!requested) {
        if (enabled.exchange(false)) {
            sampling = false;
            Append("disabled", "");
            SaveHistory();
        }
        return;
    }
    if (!enabled.load()) {
        directory = env && env[0] != '\0'
                        ? std::filesystem::path{env}
                        : Common::FS::GetEdenPath(Common::FS::EdenPath::LogDir) / "terrain-trace";
        std::error_code error;
        std::filesystem::create_directories(directory, error);
        if (error) {
            LOG_ERROR(Render_Vulkan, "Terrain trace: cannot create {}: {}", directory.string(),
                      error.message());
            return;
        }
        journal = Journal{};
        critical_journal = Journal{2U << 20, 4096};
        repeat_epochs.clear();
        producer_epochs.clear();
        suppressed_repeats = 0;
        sequence = 0;
        frame = 0;
        session = std::chrono::system_clock::now().time_since_epoch().count();
        draws = 0;
        buffers.clear();
        baseline_saved = baseline_pending = false;
        enabled = true;
        Append("enabled", R"("path":"emulated-gpu","sample_every_frames":60,"draw_limit":128)");
        LOG_INFO(Render_Vulkan, "Terrain resource trace enabled in {}", directory.string());
    }
    if (baseline_pending && !baseline_saved) {
        Save("baseline.jsonl");
        baseline_saved = true;
        baseline_pending = false;
    }
    std::error_code error;
    const auto clean = directory / "clean.trigger";
    if (std::filesystem::exists(clean, error)) {
        Append("checkpoint", R"("state":"clean")");
        Save("clean.jsonl");
        std::filesystem::remove(clean, error);
    }
    const auto trigger = directory / "dump.trigger";
    if (std::filesystem::exists(trigger, error)) {
        Append("checkpoint", "");
        SaveHistory();
        std::filesystem::remove(trigger, error);
    }
    ++frame;
    draws = 0;
    sampling = (frame.load() % 60 == 1) || !baseline_saved;
}

void Stop() {
    std::scoped_lock lock{mutex};
    sampling = false;
    if (enabled.exchange(false)) {
        Append("stopped", "");
        SaveHistory();
    }
}

bool BeginDraw(std::span<const u64> native_keys) {
    if (!Sampling() || !HasTerrainProgram(native_keys)) {
        return false;
    }
    if (draws++ >= 128) {
        if (draws == 129)
            Note("draw_limit", R"("limit":128)");
        return false;
    }
    baseline_pending = true;
    return true;
}

void Note(std::string_view kind, std::string fields, bool critical) {
    if (!Enabled())
        return;
    std::scoped_lock lock{mutex};
    if (Enabled())
        Append(kind, fields, critical);
}

void NoteProducer(std::string_view kind, std::string fields, u64 object, u64 program) {
    if (!Enabled())
        return;
    std::scoped_lock lock{mutex};
    if (producer_epochs.size() >= 4096)
        producer_epochs.clear();
    auto& previous = producer_epochs[{object, program}];
    const auto epoch = frame.load(std::memory_order_relaxed) / 60 + 1;
    if (previous == epoch) {
        ++suppressed_repeats;
        return;
    }
    previous = epoch;
    Append(kind, fields, true);
}

void Image(std::string_view event, const ImageBase& image, u32 slot, u64 related) {
    if (!Enabled())
        return;
    const auto& info = image.info;
    if (image.trace_identity == 0 && !((info.size.width == 260 && info.size.height == 260) ||
                                       (info.size.width == 1365 && info.size.height == 1365)))
        return;
    if (!image.trace_identity)
        image.trace_identity = NewIdentity();
    const bool normal = info.format == VideoCore::Surface::PixelFormat::R8G8_UNORM;
    const bool critical =
        normal && (event == "register" || event == "delete" || event == "upload-begin" ||
                   event == "device-unmap" || event == "gpu-unmap" || event == "gc-download" ||
                   event == "download" || event == "download-complete" || event == "read-trap-arm" ||
                   (event == "cpu-write" && True(image.flags & ImageFlagBits::GpuModified) &&
                    False(image.flags & ImageFlagBits::CpuModified)) ||
                   (event == "gpu-write" && image.first_written_frame == 0));
    const int repeat = event == "gpu-write"      ? 0
                       : event == "alias-source" ? 1
                       : event == "alias-copy"   ? 2
                                                 : -1;
    if (repeat >= 0) {
        std::scoped_lock lock{mutex};
        if (repeat_epochs.size() >= 4096)
            repeat_epochs.clear();
        auto& previous = repeat_epochs[image.trace_identity][repeat];
        const auto epoch = frame.load(std::memory_order_relaxed) / 60 + 1;
        if (previous == epoch) {
            ++suppressed_repeats;
            return;
        }
        previous = epoch;
    }
    Note(
        "image",
        fmt::format(
            R"("event":"{}","id":{},"slot":{},"related":{},"channel":{},"gpu":"{:#x}","device":"{:#x}","size":{},"format":{},"width":{},"height":{},"levels":{},"layers":{},"flags":{},"modified":{},"cpu_modified":{},"aliases":{},"overlaps":{})",
            event, image.trace_identity, slot, related, image.channel, image.gpu_addr,
            image.cpu_addr, image.guest_size_bytes, static_cast<u32>(info.format), info.size.width,
            info.size.height, info.resources.levels, info.resources.layers,
            static_cast<u32>(image.flags), image.modification_tick, image.cpu_modification_tick,
            image.aliased_images.size(), image.overlapping_images.size()),
        critical);
}

void WatchBuffer(DAddr address, u64 size) {
    std::scoped_lock lock{mutex};
    const auto range = std::pair{address, size};
    if (std::ranges::find(buffers, range) == buffers.end()) {
        if (buffers.size() == 256)
            buffers.erase(buffers.begin());
        buffers.push_back(range);
    }
}

bool WatchesBuffer(DAddr address, u64 size) {
    if (!Enabled())
        return false;
    std::scoped_lock lock{mutex};
    return std::ranges::any_of(buffers, [&](auto range) {
        return address < range.first + range.second && range.first < address + size;
    });
}
}

namespace VideoCommon::Nx2Spikes {

namespace Detail {
std::atomic<int> g_counting{};
}

namespace {

namespace Profile = Nx2Profile;

constexpr size_t MedianFrames = 120;
constexpr size_t MinFramesForMedian = 30;
constexpr size_t RecentSpikes = 32;
constexpr size_t WorstSpikes = 8;
constexpr size_t LogLinesPerSpike = 30;
constexpr size_t ZonesPerThread = 8;
constexpr size_t HostThreadsPerSpike = 16;
constexpr size_t RingLines = 20000;

constexpr size_t NumZones = static_cast<size_t>(Profile::Zone::Count);
constexpr size_t NumCounters = std::tuple_size_v<decltype(Profile::Totals::counters)>;
constexpr size_t NumEvents = static_cast<size_t>(Event::Count);

constexpr std::array<const char*, NumCounters> counter_names{
    "download_bytes",  "download_copies", "mme_dma_read_bytes", "download_bytes_on_dma_pages",
    "method_writes",   "same_value_writes", "acquire_checks",   "acquire_waits",
    "dma_reads_drained", "dma_reads_skipped"};
constexpr std::array<const char*, NumEvents> event_names{
    "driver pipeline builds",
    "driver compiles (over 10 ms)",
    "pipelines built on the GPU thread",
    "draws skipped for translation",
    "CPU writes to GPU-cached pages",
    "CPU writes reaching the GPU caches",
    "CPU write waits for a GPU cache lock",
    "page protection changes",
    "read traps hit",
    "SVCs",
    "SVC sleep/yield",
    "SVC WaitSynchronization",
    "SVC mutex/condvar",
    "SVC address arbiter",
    "SVC IPC"};
constexpr std::array<const char*, NumEvents> event_units{
    nullptr, nullptr, nullptr, nullptr, "bytes", "bytes", nullptr, "pages", nullptr, nullptr,
    nullptr, nullptr, nullptr, nullptr, nullptr};
constexpr size_t GuestThreadsPerSpike = 8;

double Ms(Clock::duration d) {
    return std::chrono::duration<double, std::milli>(d).count();
}

std::atomic<bool> g_enabled{};

struct alignas(64) Shard {
    std::array<std::atomic<u64>, NumEvents> count{};
    std::array<std::atomic<u64>, NumEvents> ns{};
    std::array<std::atomic<u64>, NumEvents> amount{};
};
constexpr size_t NumShards = 16;
std::array<Shard, NumShards> g_shards{};

Shard& ThisThreadShard() {
    static std::atomic<u32> next{};
    thread_local const u32 index = next.fetch_add(1, std::memory_order_relaxed) % NumShards;
    return g_shards[index];
}

struct Polled {
    std::atomic<u64 (*)()> count{};
    std::atomic<u64 (*)()> ns{};
};
std::array<Polled, NumEvents> g_polled{};

struct EventTotals {
    std::array<u64, NumEvents> count{};
    std::array<u64, NumEvents> ns{};
    std::array<u64, NumEvents> amount{};
};

EventTotals ReadEvents() {
    EventTotals totals;
    for (const Shard& shard : g_shards) {
        for (size_t i = 0; i < NumEvents; ++i) {
            totals.count[i] += shard.count[i].load(std::memory_order_relaxed);
            totals.ns[i] += shard.ns[i].load(std::memory_order_relaxed);
            totals.amount[i] += shard.amount[i].load(std::memory_order_relaxed);
        }
    }
    for (size_t i = 0; i < NumEvents; ++i) {
        if (const auto count = g_polled[i].count.load(std::memory_order_relaxed)) {
            totals.count[i] += count();
        }
        if (const auto ns = g_polled[i].ns.load(std::memory_order_relaxed)) {
            totals.ns[i] += ns();
        }
    }
    return totals;
}

std::vector<EventTimes> EventDifference(const EventTotals& before, const EventTotals& after) {
    std::vector<EventTimes> result;
    for (size_t i = 0; i < NumEvents; ++i) {
        const u64 count = after.count[i] - before.count[i];
        if (count != 0) {
            result.push_back({event_names[i], count,
                              static_cast<double>(after.ns[i] - before.ns[i]) / 1e6,
                              after.amount[i] - before.amount[i], event_units[i]});
        }
    }
    return result;
}

std::mutex g_guest_mutex;
GuestThreadSource g_guest_source{};

struct GuestSnapshot {
    bool valid{};
    Clock::time_point when;
    u64 clock{};
    std::vector<GuestThreadTicks> threads;
};

GuestSnapshot TakeGuestSnapshot() {
    GuestSnapshot snap;
    std::scoped_lock lock{g_guest_mutex};
    if (g_guest_source.read == nullptr) {
        return snap;
    }
    snap.when = Clock::now();
    snap.valid = g_guest_source.read(g_guest_source.user, snap.threads, snap.clock);
    return snap;
}

std::vector<GuestThreadTimes> GuestDifference(const GuestSnapshot& before,
                                              const GuestSnapshot& after, size_t limit) {
    std::vector<GuestThreadTimes> result;
    if (!before.valid || !after.valid || after.clock <= before.clock || after.when <= before.when) {
        return result;
    }
    const double ms_per_tick =
        Ms(after.when - before.when) / static_cast<double>(after.clock - before.clock);
    std::vector<std::pair<u64, const GuestThreadTicks*>> busy;
    for (const GuestThreadTicks& now : after.threads) {
        const auto it = std::find_if(before.threads.begin(), before.threads.end(),
                                     [&](const GuestThreadTicks& t) { return t.id == now.id; });
        const u64 old = it != before.threads.end() ? it->ticks : 0;
        if (now.ticks > old) {
            busy.emplace_back(now.ticks - old, &now);
        }
    }
    std::sort(busy.begin(), busy.end(), [](const auto& a, const auto& b) { return a.first > b.first; });
    if (busy.size() > limit) {
        busy.resize(limit);
    }
    std::scoped_lock lock{g_guest_mutex};
    for (const auto& [ticks, thread] : busy) {
        const double ms = static_cast<double>(ticks) * ms_per_tick;
        if (ms < 0.05) {
            continue;
        }
        std::string name = g_guest_source.name != nullptr
                               ? g_guest_source.name(g_guest_source.user, thread->id)
                               : std::string{};
        result.push_back({thread->id, std::move(name), thread->core, ms});
    }
    return result;
}

struct GpuSnapshot {
    std::string thread;
    std::array<u64, NumZones> ns{};
    std::array<u64, NumZones> count{};
    std::array<u64, NumCounters> counters{};
};

std::vector<GpuSnapshot> TakeGpuSnapshot() {
    std::vector<GpuSnapshot> result;
    std::scoped_lock lock{Profile::PublishedMutex()};
    for (const auto& published : Profile::PublishedThreads()) {
        GpuSnapshot& snap = result.emplace_back();
        snap.thread = published.thread;
        for (size_t i = 0; i < NumZones; ++i) {
            snap.ns[i] = published.exclusive_ns[i].load(std::memory_order_relaxed);
            snap.count[i] = published.count[i].load(std::memory_order_relaxed);
        }
        for (size_t i = 0; i < NumCounters; ++i) {
            snap.counters[i] = published.counters[i].load(std::memory_order_relaxed);
        }
    }
    return result;
}

std::vector<GpuThreadTimes> GpuDifference(const std::vector<GpuSnapshot>& before,
                                          const std::vector<GpuSnapshot>& after,
                                          Clock::duration frame) {
    std::vector<GpuThreadTimes> result;
    for (const GpuSnapshot& now : after) {
        const auto it = std::find_if(before.begin(), before.end(),
                                     [&](const GpuSnapshot& s) { return s.thread == now.thread; });
        if (it == before.end()) {
            continue;
        }
        GpuThreadTimes& times = result.emplace_back();
        times.thread = now.thread;
        u64 zoned{};
        for (size_t i = 1; i < NumZones; ++i) {
            const u64 ns = now.ns[i] - it->ns[i];
            const u64 calls = now.count[i] - it->count[i];
            zoned += ns;
            if (ns >= 100'000 || (calls != 0 && ns != 0)) {
                times.zones.push_back({Profile::zone_names[i], static_cast<double>(ns) / 1e6, calls});
            }
        }
        const u64 frame_ns = static_cast<u64>(std::chrono::nanoseconds{frame}.count());
        if (frame_ns > zoned) {
            times.zones.push_back({"other (no zone)", static_cast<double>(frame_ns - zoned) / 1e6, 0});
        }
        std::sort(times.zones.begin(), times.zones.end(),
                  [](const ZoneTime& a, const ZoneTime& b) { return a.ms > b.ms; });
        if (times.zones.size() > ZonesPerThread) {
            times.zones.resize(ZonesPerThread);
        }
        for (size_t i = 0; i < NumCounters; ++i) {
            if (const u64 value = now.counters[i] - it->counters[i]; value != 0) {
                times.counters.emplace_back(counter_names[i], value);
            }
        }
    }
    return result;
}

struct TaskTimes {
    int tid{};
    u64 run_ns{};
    u64 wait_ns{};
};

struct HostSample {
    Clock::time_point when;
    std::vector<TaskTimes> tasks;
    u64 minor_faults{};
    u64 major_faults{};
    u64 read_bytes{};
};

#ifdef __linux__
std::optional<std::string> ReadSmallFile(const char* path) {
    const int fd = ::open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) {
        return std::nullopt;
    }
    std::array<char, 1024> buffer;
    const ssize_t size = ::read(fd, buffer.data(), buffer.size() - 1);
    ::close(fd);
    if (size <= 0) {
        return std::nullopt;
    }
    return std::string(buffer.data(), static_cast<size_t>(size));
}

HostSample TakeHostSample() {
    HostSample sample;
    sample.when = Clock::now();
    if (DIR* const dir = ::opendir("/proc/self/task")) {
        while (const dirent* const entry = ::readdir(dir)) {
            const int tid = std::atoi(entry->d_name);
            if (tid <= 0) {
                continue;
            }
            char path[64];
            std::snprintf(path, sizeof(path), "/proc/self/task/%d/schedstat", tid);
            const auto text = ReadSmallFile(path);
            unsigned long long run = 0;
            unsigned long long wait = 0;
            if (text && std::sscanf(text->c_str(), "%llu %llu", &run, &wait) == 2) {
                sample.tasks.push_back({tid, run, wait});
            }
        }
        ::closedir(dir);
    }
    if (const auto stat = ReadSmallFile("/proc/self/stat")) {
        if (const size_t close = stat->rfind(')'); close != std::string::npos) {
            unsigned long long minflt = 0;
            unsigned long long majflt = 0;
            if (std::sscanf(stat->c_str() + close + 2, "%*c %*d %*d %*d %*d %*d %*u %llu %*u %llu",
                            &minflt, &majflt) == 2) {
                sample.minor_faults = minflt;
                sample.major_faults = majflt;
            }
        }
    }
    if (const auto io = ReadSmallFile("/proc/self/io")) {
        if (const size_t at = io->find("read_bytes:"); at != std::string::npos) {
            sample.read_bytes = std::strtoull(io->c_str() + at + 11, nullptr, 10);
        }
    }
    return sample;
}

std::string ThreadName(int tid) {
    char path[64];
    std::snprintf(path, sizeof(path), "/proc/self/task/%d/comm", tid);
    std::string name = ReadSmallFile(path).value_or("?");
    while (!name.empty() && (name.back() == '\n' || name.back() == '\r')) {
        name.pop_back();
    }
    return name;
}
#endif

struct PendingSpike {
    Spike spike;
    Clock::time_point start;
    Clock::time_point end;
};

struct State {
    std::mutex mutex;
    double min_ms{50.0};
    double ratio{2.0};
    Clock::time_point started;
    bool has_last{};
    Clock::time_point last_entered;
    Clock::time_point last_paced;
    Clock::duration last_fence{};
    Clock::duration last_composite{};
    Clock::duration last_pace{};
    std::deque<double> frames;
    double median_ms{};
    u64 presents{};
    std::vector<GpuSnapshot> last_gpu;
    EventTotals last_events;
    GuestSnapshot last_guest;
    u64 last_log_sequence{};
    std::vector<PendingSpike> pending;
    std::deque<Spike> recent;
    std::vector<Spike> worst;
    u64 spikes{};
    Clock::time_point log_window;
    u32 logged_in_window{};
    bool turned_profiler_on{};
    bool turned_ring_on{};
};

State& GetState() {
    static State state;
    return state;
}

struct Sampler {
    std::mutex mutex;
    std::deque<HostSample> samples;
    std::unordered_map<int, std::string> names;
    std::jthread thread;
};

Sampler& GetSampler() {
    static Sampler sampler;
    return sampler;
}

#ifdef __linux__
std::vector<HostThreadTimes> HostDifference(const HostSample& before, const HostSample& after,
                                            std::unordered_map<int, std::string>& names,
                                            size_t limit) {
    std::vector<HostThreadTimes> host;
    for (const TaskTimes& task : after.tasks) {
        const auto it = std::find_if(before.tasks.begin(), before.tasks.end(),
                                     [&](const TaskTimes& t) { return t.tid == task.tid; });
        const u64 run = task.run_ns - (it != before.tasks.end() ? it->run_ns : 0);
        const u64 wait = task.wait_ns - (it != before.tasks.end() ? it->wait_ns : 0);
        if (run < 500'000 && wait < 500'000) {
            continue;
        }
        auto [name, inserted] = names.try_emplace(task.tid);
        if (inserted) {
            name->second = ThreadName(task.tid);
        }
        host.push_back({name->second, task.tid, static_cast<double>(run) / 1e6,
                        static_cast<double>(wait) / 1e6});
    }
    std::sort(host.begin(), host.end(),
              [](const HostThreadTimes& a, const HostThreadTimes& b) { return a.cpu_ms > b.cpu_ms; });
    if (host.size() > limit) {
        const double long_wait = 5.0 * (std::max)(1.0, Ms(after.when - before.when) / 100.0);
        std::stable_partition(host.begin() + limit, host.end(),
                              [&](const HostThreadTimes& t) { return t.run_queue_ms >= long_wait; });
        const auto waited_end =
            std::find_if(host.begin() + limit, host.end(),
                         [&](const HostThreadTimes& t) { return t.run_queue_ms < long_wait; });
        host.erase(waited_end, host.end());
    }
    return host;
}
#endif

void FillHost(Spike& spike, Clock::time_point start, Clock::time_point end) {
#ifdef __linux__
    auto& sampler = GetSampler();
    std::scoped_lock lock{sampler.mutex};
    const HostSample* before = nullptr;
    const HostSample* after = nullptr;
    for (const HostSample& sample : sampler.samples) {
        if (sample.when <= start) {
            before = &sample;
        } else if (sample.when >= end && after == nullptr) {
            after = &sample;
        }
    }
    if (before == nullptr || after == nullptr) {
        return;
    }
    spike.host_sampled = true;
    spike.host_span_ms = Ms(after->when - before->when);
    spike.minor_faults = after->minor_faults - before->minor_faults;
    spike.major_faults = after->major_faults - before->major_faults;
    spike.read_kib = (after->read_bytes - before->read_bytes) / 1024;
    spike.host = HostDifference(*before, *after, sampler.names, HostThreadsPerSpike);
#else
    static_cast<void>(spike);
    static_cast<void>(start);
    static_cast<void>(end);
#endif
}

void Finish(State& state, Spike spike) {
    const auto now = Clock::now();
    if (now - state.log_window > std::chrono::seconds{1}) {
        state.log_window = now;
        state.logged_in_window = 0;
    }
    if (++state.logged_in_window <= 4) {
        LOG_INFO(HW_GPU, "{}", Summary(spike));
    }
    state.recent.push_front(spike);
    if (state.recent.size() > RecentSpikes) {
        state.recent.pop_back();
    }
    state.worst.push_back(std::move(spike));
    std::sort(state.worst.begin(), state.worst.end(),
              [](const Spike& a, const Spike& b) { return a.frame_ms > b.frame_ms; });
    if (state.worst.size() > WorstSpikes) {
        state.worst.resize(WorstSpikes);
    }
}

void FinishPending(State& state, std::optional<Clock::time_point> covered, bool all) {
    auto& pending = state.pending;
    for (auto it = pending.begin(); it != pending.end();) {
        const bool ready = covered && *covered >= it->end;
        if (!ready && !all) {
            ++it;
            continue;
        }
        if (ready) {
            FillHost(it->spike, it->start, it->end);
        }
        Finish(state, std::move(it->spike));
        it = pending.erase(it);
    }
}

#ifdef __linux__
void SamplerLoop(std::stop_token stop) {
    Common::SetCurrentThreadName("Nx2SpikeSampler");
    auto& sampler = GetSampler();
    while (!stop.stop_requested()) {
        HostSample sample = TakeHostSample();
        const auto when = sample.when;
        {
            std::scoped_lock lock{sampler.mutex};
            sampler.samples.push_back(std::move(sample));
            while (!sampler.samples.empty() &&
                   when - sampler.samples.front().when > std::chrono::seconds{6}) {
                sampler.samples.pop_front();
            }
        }
        {
            auto& state = GetState();
            std::scoped_lock lock{state.mutex};
            FinishPending(state, when, false);
        }
        std::this_thread::sleep_for(std::chrono::milliseconds{20});
    }
}
#endif

void StartFromEnvironment() {
    static std::once_flag once;
    std::call_once(once, [] {
        const char* const value = Common::Switch::Get("EDEN_NX2_SPIKES");
        if (value == nullptr || value[0] == '\0' || value[0] == '0') {
            return;
        }
        const double ms = std::atof(value);
        if (ms > 1.0) {
            auto& state = GetState();
            std::scoped_lock lock{state.mutex};
            state.min_ms = ms;
        }
        if (const char* const ratio = Common::Switch::Get("EDEN_NX2_SPIKES_RATIO"); ratio != nullptr) {
            const double value_ratio = std::atof(ratio);
            if (value_ratio > 0.0) {
                auto& state = GetState();
                std::scoped_lock lock{state.mutex};
                state.ratio = value_ratio;
            }
        }
        SetEnabled(true);
    });
}

}

bool Enabled() {
    return g_enabled.load(std::memory_order_relaxed);
}

void SetEnabled(bool enabled) {
    auto& state = GetState();
    std::unique_lock lock{state.mutex};
    if (enabled == g_enabled.load(std::memory_order_relaxed)) {
        return;
    }
    if (enabled) {
        state.started = Clock::now();
        state.has_last = false;
        state.frames.clear();
        state.turned_profiler_on = !Profile::Enabled();
        if (state.turned_profiler_on) {
            Profile::SetEnabled(true);
        }
        Profile::g_publish.store(true, std::memory_order_relaxed);
        Detail::g_counting.fetch_add(1, std::memory_order_relaxed);
        state.turned_ring_on = Common::Log::RingCapacity() == 0;
        if (state.turned_ring_on) {
            Common::Log::SetRingCapacity(RingLines);
        }
        g_enabled.store(true, std::memory_order_relaxed);
#ifdef __linux__
        GetSampler().thread = std::jthread(SamplerLoop);
#endif
        LOG_INFO(HW_GPU, "Frame spike recorder on: frames over {:.0f} ms and {:.1f}x the median",
                 state.min_ms, state.ratio);
        return;
    }
    g_enabled.store(false, std::memory_order_relaxed);
    Detail::g_counting.fetch_sub(1, std::memory_order_relaxed);
    FinishPending(state, std::nullopt, true);
    lock.unlock();
    GetSampler().thread = {};
    lock.lock();
    Profile::g_publish.store(false, std::memory_order_relaxed);
    if (state.turned_profiler_on) {
        Profile::SetEnabled(false);
    }
    if (state.turned_ring_on) {
        Common::Log::SetRingCapacity(0);
    }
    LOG_INFO(HW_GPU, "Frame spike recorder off: {} spikes in {} presents", state.spikes,
             state.presents);
}

void Configure(double min_ms, double ratio) {
    auto& state = GetState();
    std::scoped_lock lock{state.mutex};
    state.min_ms = min_ms;
    state.ratio = ratio;
}

void Note(Event event, Clock::duration time, u64 amount) {
    if (!Counting()) {
        return;
    }
    const auto index = static_cast<size_t>(event);
    Shard& shard = ThisThreadShard();
    shard.count[index].fetch_add(1, std::memory_order_relaxed);
    if (time != Clock::duration{}) {
        shard.ns[index].fetch_add(static_cast<u64>(std::chrono::nanoseconds{time}.count()),
                                  std::memory_order_relaxed);
    }
    if (amount != 0) {
        shard.amount[index].fetch_add(amount, std::memory_order_relaxed);
    }
}

void SetPolled(Event event, u64 (*count)(), u64 (*ns)()) {
    const auto index = static_cast<size_t>(event);
    g_polled[index].count.store(count, std::memory_order_relaxed);
    g_polled[index].ns.store(ns, std::memory_order_relaxed);
}

void SetGuestThreadSource(GuestThreadSource source) {
    std::scoped_lock lock{g_guest_mutex};
    g_guest_source = source;
}

void OnPresent(Clock::time_point entered, Clock::time_point waited, Clock::time_point composited,
               Clock::time_point paced) {
    StartFromEnvironment();
    if (!Enabled()) {
        return;
    }
    auto gpu = TakeGpuSnapshot();
    const EventTotals events = ReadEvents();
    GuestSnapshot guest = TakeGuestSnapshot();
    const u64 log_sequence = Common::Log::RingNewestSequence();

    auto& state = GetState();
    std::scoped_lock lock{state.mutex};
    ++state.presents;
    if (state.has_last) {
        const auto frame = entered - state.last_entered;
        const double frame_ms = Ms(frame);
        const bool spike = state.frames.size() >= MinFramesForMedian &&
                           frame_ms >= state.min_ms && frame_ms >= state.ratio * state.median_ms;
        if (spike) {
            PendingSpike pending;
            Spike& s = pending.spike;
            s.number = ++state.spikes;
            s.present = state.presents;
            s.at_s = std::chrono::duration<double>(entered - state.started).count();
            s.frame_ms = frame_ms;
            s.median_ms = state.median_ms;
            s.game_ms = Ms(entered - state.last_paced);
            s.fence_ms = Ms(state.last_fence);
            s.composite_ms = Ms(state.last_composite);
            s.pace_ms = Ms(state.last_pace);
            s.gpu = GpuDifference(state.last_gpu, gpu, frame);
            s.events = EventDifference(state.last_events, events);
            s.guest = GuestDifference(state.last_guest, guest, GuestThreadsPerSpike);
            if (log_sequence > state.last_log_sequence) {
                const auto lines = Common::Log::ReadRing(state.last_log_sequence);
                const size_t first = lines.size() > LogLinesPerSpike ? lines.size() - LogLinesPerSpike : 0;
                for (size_t i = first; i < lines.size() && lines[i].sequence <= log_sequence; ++i) {
                    s.log.push_back(lines[i].text);
                }
            }
            pending.start = state.last_entered;
            pending.end = entered;
            state.pending.push_back(std::move(pending));
        }
        state.frames.push_back(frame_ms);
        if (state.frames.size() > MedianFrames) {
            state.frames.pop_front();
        }
        std::vector<double> sorted(state.frames.begin(), state.frames.end());
        std::nth_element(sorted.begin(), sorted.begin() + sorted.size() / 2, sorted.end());
        state.median_ms = sorted[sorted.size() / 2];
    }
#ifndef __linux__
    FinishPending(state, std::nullopt, true);
#else
    for (const auto& pending : state.pending) {
        if (entered - pending.end > std::chrono::seconds{1}) {
            FinishPending(state, std::nullopt, true);
            break;
        }
    }
#endif
    state.has_last = true;
    state.last_entered = entered;
    state.last_paced = paced;
    state.last_fence = waited - entered;
    state.last_composite = composited - waited;
    state.last_pace = paced - composited;
    state.last_gpu = std::move(gpu);
    state.last_events = events;
    state.last_guest = std::move(guest);
    state.last_log_sequence = log_sequence;
}

Report Read(size_t limit) {
    auto& state = GetState();
    std::scoped_lock lock{state.mutex};
    Report report{
        .enabled = Enabled(),
        .min_ms = state.min_ms,
        .ratio = state.ratio,
        .presents = state.presents,
        .median_ms = state.median_ms,
        .spikes = state.spikes,
    };
    for (size_t i = 0; i < state.recent.size() && i < limit; ++i) {
        report.recent.push_back(state.recent[i]);
    }
    report.worst = state.worst;
    return report;
}

void Clear() {
    auto& state = GetState();
    std::scoped_lock lock{state.mutex};
    state.recent.clear();
    state.worst.clear();
    state.spikes = 0;
}

std::string Summary(const Spike& s) {
    std::string line = fmt::format(
        "Frame spike #{} at present {} ({:.1f} s): {:.1f} ms (median {:.1f}): game {:.1f}, GPU "
        "fence wait {:.1f}, composite {:.1f}, vblank pacing {:.1f}",
        s.number, s.present, s.at_s, s.frame_ms, s.median_ms, s.game_ms, s.fence_ms,
        s.composite_ms, s.pace_ms);
    for (const GpuThreadTimes& thread : s.gpu) {
        line += fmt::format(" | {}:", thread.thread);
        for (size_t i = 0; i < thread.zones.size() && i < 4; ++i) {
            line += fmt::format(" {} {:.1f}", thread.zones[i].zone, thread.zones[i].ms);
        }
    }
    if (s.host_sampled) {
        line += fmt::format(" | host CPU over {:.0f} ms:", s.host_span_ms);
        for (size_t i = 0; i < s.host.size() && i < 6; ++i) {
            line += fmt::format(" {} {:.1f}", s.host[i].name, s.host[i].cpu_ms);
            if (s.host[i].run_queue_ms >= 1.0) {
                line += fmt::format(" (waited for a CPU {:.1f})", s.host[i].run_queue_ms);
            }
        }
        line += fmt::format(" | page faults {} minor {} major, read {} KiB", s.minor_faults,
                            s.major_faults, s.read_kib);
    }
    if (!s.guest.empty()) {
        line += " | guest threads:";
        for (size_t i = 0; i < s.guest.size() && i < 4; ++i) {
            line += fmt::format(" {} ({}) {:.1f}", s.guest[i].name, s.guest[i].id, s.guest[i].cpu_ms);
        }
    }
    for (const EventTimes& event : s.events) {
        line += fmt::format(" | {} {} ({:.1f} ms", event.count, event.event, event.ms);
        if (event.unit != nullptr) {
            line += fmt::format(", {} {}", event.amount, event.unit);
        }
        line += ")";
    }
    return line;
}

struct Window::Impl {
    Clock::time_point started;
    EventTotals events;
    GuestSnapshot guest;
    bool finished{};
#ifdef __linux__
    HostSample host;
#endif
};

Window::Window() : impl{std::make_unique<Impl>()} {
    Detail::g_counting.fetch_add(1, std::memory_order_relaxed);
    impl->started = Clock::now();
    impl->events = ReadEvents();
    impl->guest = TakeGuestSnapshot();
#ifdef __linux__
    impl->host = TakeHostSample();
#endif
}

Window::~Window() {
    if (!impl->finished) {
        Detail::g_counting.fetch_sub(1, std::memory_order_relaxed);
    }
}

WindowReport Window::Finish(size_t max_threads) {
    WindowReport report;
    const EventTotals events = ReadEvents();
    const GuestSnapshot guest = TakeGuestSnapshot();
    report.seconds = std::chrono::duration<double>(Clock::now() - impl->started).count();
    report.events = EventDifference(impl->events, events);
    report.guest = GuestDifference(impl->guest, guest, max_threads);
#ifdef __linux__
    const HostSample host = TakeHostSample();
    std::unordered_map<int, std::string> names;
    report.host_sampled = true;
    report.host = HostDifference(impl->host, host, names, max_threads);
    report.minor_faults = host.minor_faults - impl->host.minor_faults;
    report.major_faults = host.major_faults - impl->host.major_faults;
    report.read_kib = (host.read_bytes - impl->host.read_bytes) / 1024;
#endif
    if (!impl->finished) {
        impl->finished = true;
        Detail::g_counting.fetch_sub(1, std::memory_order_relaxed);
    }
    return report;
}

}

namespace VideoCommon::Nx2Timeline {

u64 ThreadCpuNow() {
#ifdef _WIN32
    FILETIME creation, exit, kernel, user;
    if (!GetThreadTimes(GetCurrentThread(), &creation, &exit, &kernel, &user)) {
        return 0;
    }
    const auto ticks = [](const FILETIME& time) {
        return (u64{time.dwHighDateTime} << 32) | time.dwLowDateTime;
    };
    return (ticks(kernel) + ticks(user)) * 100;
#else
    timespec ts{};
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &ts);
    return static_cast<u64>(ts.tv_sec) * 1'000'000'000ULL + static_cast<u64>(ts.tv_nsec);
#endif
}

}
