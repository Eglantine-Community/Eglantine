// SPDX-FileCopyrightText: Copyright (c) 2026 seedds (nxnative)
// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later AND MIT

// Disk cache of the NVN pipeline cache: record posting, the driver VkPipelineCache blob and the
// background loader that rebuilds the cached pipelines.

#include <charconv>
#include <bit>
#include <exception>
#include <fstream>
#include <iterator>
#include <sstream>
#include <variant>

#include <fmt/format.h>

#include "common/game_presets.h"
#include "common/logging.h"
#include "common/scope_exit.h"
#include "common/thread.h"
#include "shader_recompiler/backend/spirv/emit_spirv.h"
#include "video_core/load_progress.h"
#include "video_core/renderer_vulkan/nvn/nvn_debug.h"
#include "video_core/renderer_vulkan/nvn/nvn_format.h"
#include "video_core/renderer_vulkan/nvn/nvn_observed_recipe_continuation.h"
#include "video_core/renderer_vulkan/nvn/nvn_pipeline_impl.h"

namespace Vulkan::Nvn {

// ================================================================================================
// disk cache
// ================================================================================================

void PipelineCache::Impl::PostBytes(std::vector<u8> bytes) {
    writer.Post([this, bytes = std::move(bytes)] {
        if (appender.Append(bytes)) {
            ++stat_disk_written;
        } else {
            LOG_ERROR(Render_Vulkan, "[nvn] pipeline cache: appending to {} failed",
                      disk_path.string());
        }
    });
}

void PipelineCache::Impl::PostShader(const StageArtifact& artifact) {
    {
        std::scoped_lock lock{written_mutex};
        if (!written_shaders.insert(artifact.record->id).second) {
            return;
        }
    }
    writer.Post([this, artifact] {
        const auto& record = *artifact.record;
        std::optional<Disk::ShaderRecord> with_constants;
        if (record.program_constants.empty() && artifact.constants && !artifact.constants->empty()) {
            with_constants = record;
            with_constants->program_constants = *artifact.constants;
        }
        if (appender.Append(Disk::EncodeShader(with_constants ? *with_constants : record))) {
            ++stat_disk_written;
        } else {
            LOG_ERROR(Render_Vulkan, "[nvn] pipeline cache: appending to {} failed",
                      disk_path.string());
        }
    });
}

namespace {
constexpr size_t MAX_LEARNED_RECIPES = 128;

Disk::ContentId SignatureOf(const std::vector<u8>& encoded) {
    const u128 hash =
        Common::CityHash128(reinterpret_cast<const char*>(encoded.data()), encoded.size());
    return {hash[0], hash[1]};
}

std::string FormatRecipeId(Disk::ContentId id) {
    return fmt::format("{:016x}{:016x}", id.lo, id.hi);
}

std::optional<Disk::ContentId> ReadRecipeId(std::string_view hex) {
    if (hex.size() != 32) {
        return std::nullopt;
    }
    Disk::ContentId id;
    const auto half = hex.data() + 16;
    const auto end = hex.data() + hex.size();
    const auto lo = std::from_chars(hex.data(), half, id.lo, 16);
    const auto hi = std::from_chars(half, end, id.hi, 16);
    if (lo.ec != std::errc{} || hi.ec != std::errc{} || lo.ptr != half || hi.ptr != end) {
        return std::nullopt;
    }
    return id;
}

std::string BuildIdString(const std::array<u8, 32>& build) {
    std::string hex;
    for (u8 byte : build) {
        fmt::format_to(std::back_inserter(hex), "{:02x}", byte);
    }
    return hex;
}

void LogRecipeId(std::string_view source, std::string_view type, Disk::ContentId id) {
    LOG_INFO(Render_Vulkan, "[nvn] course recipe index: {} {} {}", source, type, FormatRecipeId(id));
}
} // Anonymous namespace

bool PipelineCache::Impl::ObservedRecipeDemandBusy() {
    using Clock = ObservedRecipeContinuation::Clock;
    if (observed_live_compiles.load(std::memory_order_acquire) != 0) {
        return true;
    }
    const auto last_end = observed_last_compile_end.load(std::memory_order_relaxed);
    if (last_end != 0 &&
        Clock::now() - Clock::time_point{Clock::duration{last_end}} <
            ObservedRecipeContinuation::PRESSURE_POLL) {
        return true;
    }
    {
        std::scoped_lock lock{async_mutex};
        if (async_outstanding != 0 || async_preflight != 0) {
            return true;
        }
    }
    {
        std::scoped_lock lock{gpl_mutex};
        if (gpl_outstanding != 0) {
            return true;
        }
    }
    return options.observed_recipe_replay_busy && options.observed_recipe_replay_busy();
}

void PipelineCache::Impl::PostGraphicsRecord(const Disk::GraphicsPipelineRecord& record) {
    std::vector<u8> bytes = Disk::EncodeGraphicsPipeline(record);
    const auto id = SignatureOf(bytes);
    {
        std::scoped_lock lock{written_mutex};
        if (!written_pipelines.insert(id).second) {
            return;
        }
    }
    if (options.log_course_recipe_index) {
        LogRecipeId("observed", "graphics", id);
    }
    PostBytes(std::move(bytes));
}

void PipelineCache::Impl::PostComputeRecord(const Disk::ComputePipelineRecord& record) {
    std::vector<u8> bytes = Disk::EncodeComputePipeline(record);
    const auto id = SignatureOf(bytes);
    {
        std::scoped_lock lock{written_mutex};
        if (!written_pipelines.insert(id).second) {
            return;
        }
    }
    if (options.log_course_recipe_index) {
        LogRecipeId("observed", "compute", id);
    }
    PostBytes(std::move(bytes));
}

namespace {

std::optional<RenderPassKey> ResolvePass(const Device& device, const GuestRenderPassKey& guest) {
    RenderPassKey pass;
    pass.samples = guest.samples;
    const auto resolve = [&](s32 format, bool depth, s32& out) {
        if (format == 0) {
            return true;
        }
        const auto host = ResolveHostFormat(device, format);
        if (!host || !host->attachable || (host->depth || host->stencil) != depth) {
            return false;
        }
        const auto& limits = device.GetPhysical().GetProperties().limits;
        const auto samples = depth ? limits.framebufferDepthSampleCounts
                                   : limits.framebufferColorSampleCounts;
        if ((samples & guest.samples) == 0) {
            return false;
        }
        out = static_cast<s32>(host->format);
        return true;
    };
    for (u32 slot = 0; slot < MAX_COLOR_TARGETS; ++slot) {
        if (!resolve(guest.color[slot], false, pass.color[slot])) {
            return std::nullopt;
        }
    }
    return resolve(guest.depth, true, pass.depth) ? std::optional{pass} : std::nullopt;
}

bool CopyObservation(Discovery::Inputs& inputs, u32 stage, const StageProgram& source,
                     const StageArtifact& artifact) {
    if (source.hash == 0) {
        return true;
    }
    if (!source.control || source.control->size() > Discovery::MAX_CONTROL_BYTES ||
        !source.code || source.code->size() > Discovery::MAX_CODE_BYTES || !artifact.record ||
        artifact.record->queries.size() > Discovery::MAX_QUERIES - inputs.queries.size()) {
        return false;
    }
    inputs.programs[stage] = {source.hash, *source.control, *source.code};
    inputs.queries.insert(inputs.queries.end(), artifact.record->queries.begin(),
                          artifact.record->queries.end());
    return true;
}

class DiscoveryOracle final : public TextureOracle {
public:
    explicit DiscoveryOracle(std::span<const TextureQuery> queries_) : queries(queries_) {}

    TextureInfo Query(u32 stage, const VC::NvnHandleRecord& record) const override {
        std::optional<TextureInfo> found;
        for (const auto& query : queries) {
            const auto& saved = query.record;
            if (query.stage != stage || saved.bank != record.bank ||
                saved.offset != record.offset || saved.storage_image != record.storage_image) {
                continue;
            }
            if (found && (found->type != query.info.type || found->format != query.info.format ||
                          found->is_integer != query.info.is_integer)) {
                throw UncapturedTextureQuery{};
            }
            found = query.info;
        }
        if (!found) {
            throw UncapturedTextureQuery{};
        }
        return *found;
    }

private:
    std::span<const TextureQuery> queries;
};

Disk::ContentId ProgramInputId(u32 stage, u64 hash, std::span<const TextureQuery> queries) {
    return Disk::MakeContentId(stage, hash, 0, Disk::HashQueries(queries));
}

bool HasObservedVariant(const auto& variants, std::span<const TextureQuery> queries) {
    const auto identity = [](const TextureQuery& query) {
        return std::tie(query.stage, query.record.bank, query.record.offset,
                        query.record.storage_image, query.info.type, query.info.format,
                        query.info.is_integer);
    };
    return std::ranges::any_of(variants, [&](const auto& pipeline) {
        return std::ranges::equal(pipeline->queries, queries, {}, identity, identity);
    });
}

Disk::ContentId InputSignature(Disk::GraphicsPipelineRecord record) {
    record.push_constant_size = {};
    record.viewport_count = 1;
    return SignatureOf(Disk::EncodeGraphicsPipeline(record));
}

Disk::ContentId InputSignature(Disk::ComputePipelineRecord record) {
    record.push_constant_size = {};
    record.compute_layout = {};
    return SignatureOf(Disk::EncodeComputePipeline(record));
}

} // Anonymous namespace

void PipelineCache::Impl::ObserveGraphics(const GraphicsRequest& request,
                                           const GraphicsFixedState& guest_state,
                                           const TranslateOutput& translation) try {
    const auto pass = ResolvePass(device, *request.guest_targets);
    if (!pass || *pass != request.targets) {
        return;
    }
    Discovery::Inputs inputs;
    inputs.state = guest_state;
    inputs.targets = *request.guest_targets;
    for (u32 stage = 0; stage < GRAPHICS_STAGE_COUNT; ++stage) {
        if (!CopyObservation(inputs, stage, request.stages[stage], translation.stages[stage])) {
            return;
        }
    }
    PostDiscovery(std::move(inputs));
} catch (const std::exception& e) {
    discovery_recording = false;
    LOG_WARNING(Render_Vulkan, "[nvn] portable discovery observation failed: {}", e.what());
}

void PipelineCache::Impl::ObserveCompute(const ComputeRequest& request,
                                          const TranslateOutput& translation) try {
    Discovery::Inputs inputs;
    inputs.compute_local_memory_size = request.environment.compute_local_memory_size;
    inputs.compute_shared_memory_size = request.environment.compute_shared_memory_size;
    if (CopyObservation(inputs, STAGE_COMPUTE, request.program, translation.stages[STAGE_COMPUTE])) {
        PostDiscovery(std::move(inputs));
    }
} catch (const std::exception& e) {
    discovery_recording = false;
    LOG_WARNING(Render_Vulkan, "[nvn] portable discovery observation failed: {}", e.what());
}

void PipelineCache::Impl::PostDiscovery(Discovery::Inputs inputs) {
    auto bytes = Discovery::Encode(inputs);
    if (bytes.empty()) {
        return;
    }
    const size_t size = bytes.size();
    constexpr size_t MAX_QUEUED_BYTES = 8 * 1024 * 1024;
    if (discovery_queued_bytes.fetch_add(size) + size > MAX_QUEUED_BYTES) {
        discovery_queued_bytes.fetch_sub(size);
        const u64 dropped = discovery_queue_dropped.fetch_add(1) + 1;
        if (std::has_single_bit(dropped)) {
            LOG_WARNING(Render_Vulkan,
                        "[nvn] portable discovery writer queue full: {} observations skipped",
                        dropped);
        }
        return;
    }
    writer.Post([this, encoded = std::move(bytes), size] {
        discovery_queued_bytes.fetch_sub(size);
        if (!discovery_recording.load()) {
            return;
        }
        std::scoped_lock file_lock{discovery_file_mutex};
        using Result = Discovery::RotatingWriter::Result;
        const auto drain = [&] {
            if (!discovery_overflow_ready) return;
            size_t rejected = 0;
            if (!discovery_retry.Drain(discovery_appender, rejected) &&
                std::has_single_bit(++discovery_retry_failures)) {
                LOG_WARNING(Render_Vulkan,
                            "[nvn] portable discovery overflow retry failed {} times; "
                            "{} observations remain queued",
                            discovery_retry_failures, discovery_retry.Size());
            }
            if (rejected != 0) LOG_WARNING(Render_Vulkan,
                                          "[nvn] portable discovery: {} observations exceed overflow limit",
                                          rejected);
        };
        const auto defer = [&](std::vector<u8> value) {
            if (!discovery_retry.Push(std::move(value))) {
                if (std::has_single_bit(++discovery_write_dropped)) {
                    LOG_WARNING(Render_Vulkan, "[nvn] portable discovery retry queue full: {} observations skipped",
                                discovery_write_dropped);
                }
            }
        };
        drain();
        if (discovery_retry.Contains(encoded)) return;
        if (discovery_overflow_ready) {
            bool found = false;
            if (!discovery_appender.Contains(encoded, found)) {
                defer(std::move(encoded));
                drain();
                return;
            } else if (found) {
                return;
            }
        }
        if (discovery_primary_ready) {
            const auto primary = discovery_primary.Append(encoded, false);
            if (primary == Result::Written || primary == Result::Duplicate) return;
            if (primary == Result::IoError) {
                discovery_primary_ready = false;
                LOG_WARNING(Render_Vulkan, "[nvn] portable discovery primary changed or cannot be written; using overflow");
            }
        }
        if (!discovery_overflow_ready) {
            if (std::has_single_bit(++discovery_write_dropped)) {
                LOG_WARNING(Render_Vulkan,
                            "[nvn] portable discovery: {} observations could not be recorded",
                            discovery_write_dropped);
            }
            return;
        }
        defer(std::move(encoded));
        drain();
    });
}

void PipelineCache::Impl::LoadDiscovery(Disk::Contents& contents, bool can_record,
                                        std::stop_token stop, DiscoveryPreload& observed,
                                        bool background) try {
    const auto& build = options.game_build_id;
    if (!options.read_portable_discovery && !options.record_portable_discovery &&
        options.archive_candidates.empty()) {
        return;
    }
    if (!Discovery::HasIdentity(options.title_id, build)) {
        LOG_WARNING(Render_Vulkan,
                    "[nvn] portable discovery skipped: missing title or main NSO build ID");
        return;
    }
    struct ShaderInputs {
        size_t index;
        Disk::ContentId program;
    };
    std::unordered_map<Disk::ContentId, ShaderInputs, Disk::ContentIdHash> shaders;
    struct CoveredRecipe {
        Disk::ContentId id;
        Disk::RecordType type;
    };
    std::unordered_map<Disk::ContentId, CoveredRecipe, Disk::ContentIdHash> covered;
    std::unordered_set<Disk::ContentId, Disk::ContentIdHash> recipe_ids;
    std::unordered_set<Disk::ContentId, Disk::ContentIdHash> learned;
    std::unordered_set<Disk::ContentId, Disk::ContentIdHash> background_attempted;
    size_t learned_limit = MAX_LEARNED_RECIPES;
    const auto select_learned = [&](const CoveredRecipe& recipe) {
        if (course_entries.size() < learned_limit && learned.insert(recipe.id).second) {
            course_entries.push_back({recipe.id, recipe.type, "observed", true});
        }
    };
    const bool derive = options.preload && workers &&
                        (options.read_portable_discovery || !options.archive_candidates.empty());
    if (derive) {
        for (size_t i = 0; i < contents.shaders.size(); ++i) {
            const auto& shader = contents.shaders[i];
            shaders.insert_or_assign(shader.id, ShaderInputs{
                i, ProgramInputId(shader.stage, shader.program_hash, shader.queries)});
        }
        for (auto record : contents.graphics) {
            if (stop.stop_requested()) {
                return;
            }
            const auto recipe_id = SignatureOf(Disk::EncodeGraphicsPipeline(record));
            recipe_ids.insert(recipe_id);
            bool complete = true;
            for (size_t stage = 0; stage < record.shaders.size(); ++stage) {
                auto& shader = record.shaders[stage];
                if (shader.IsZero()) {
                    continue;
                }
                const auto found = shaders.find(shader);
                if (found == shaders.end() || contents.shaders[found->second.index].stage != stage) {
                    complete = false;
                    break;
                }
                shader = found->second.program;
            }
            if (complete) {
                covered.try_emplace(InputSignature(record),
                                    CoveredRecipe{recipe_id, Disk::RecordType::GraphicsPipeline});
            }
        }
        for (auto record : contents.compute) {
            if (stop.stop_requested()) {
                return;
            }
            const auto recipe_id = SignatureOf(Disk::EncodeComputePipeline(record));
            recipe_ids.insert(recipe_id);
            const auto found = shaders.find(record.shader);
            if (found != shaders.end() &&
                contents.shaders[found->second.index].stage == STAGE_COMPUTE) {
                record.shader = found->second.program;
                covered.try_emplace(InputSignature(record),
                                    CoveredRecipe{recipe_id, Disk::RecordType::ComputePipeline});
            }
        }
    }

    size_t attempts = 0;
    size_t derived = 0;
    size_t unknown_queries = 0;
    size_t covered_count = 0;
    size_t rejected = 0;
    size_t unattempted = 0;
    constexpr size_t STARTUP_ATTEMPTS = 128;
    constexpr size_t BACKGROUND_ATTEMPTS = 512;
    std::chrono::steady_clock::duration preparation{};
    constexpr auto PREPARATION_BUDGET = std::chrono::milliseconds{250};
    const auto background_deadline = std::chrono::steady_clock::now() + std::chrono::seconds{8};
    const auto continuation_stop = observed_continuation_stop.get_token();
    bool continuing = false;
    bool deferred_for_demand = false;
    bool attempted_recipe = false;
    bool split_startup_budget = false;
    const auto already_ready = [this](const auto& key, const auto& live, const auto& pending,
                                      const TextureOracle& oracle) {
        using Variants = typename std::remove_reference_t<decltype(live)>::mapped_type;
        Variants candidates;
        {
            std::scoped_lock lock{pipeline_mutex};
            if (pending.contains(key)) {
                return true;
            }
            if (const auto it = live.find(key); it != live.end()) {
                candidates = it->second;
            }
        }
        for (const auto& candidate : candidates) {
            try {
                if (candidate->QueriesMatch(oracle)) {
                    return true;
                }
            } catch (const UncapturedTextureQuery&) {
                // This ready pipeline needs different inputs from the observation.
            }
        }
        return false;
    };
    const auto derive_record = [&](const Discovery::Inputs& observation, bool select,
                                   bool allow_translation) {
        std::array<StageProgram, STAGE_COUNT> programs;
        std::array<std::vector<TextureQuery>, STAGE_COUNT> stage_queries;
        for (const auto& query : observation.queries) {
            stage_queries[query.stage].push_back(query);
        }
        TranslateInput input;
        input.speculative = true;
        DiscoveryOracle oracle{observation.queries};
        input.oracle = &oracle;
        for (u32 stage = 0; stage < STAGE_COUNT; ++stage) {
            const auto& source = observation.programs[stage];
            if (source.hash != 0) {
                programs[stage] = {source.hash, &source.control, &source.code};
                input.programs[stage] = &programs[stage];
            }
        }
        const bool is_compute = input.programs[STAGE_COMPUTE] != nullptr;
        VC::NvnEnvironmentOptions environment;
        TranslationState translation;
        Disk::GraphicsPipelineRecord graphics_record;
        Disk::ComputePipelineRecord compute_record;
        Disk::ContentId signature;
        if (is_compute) {
            environment.compute_local_memory_size = observation.compute_local_memory_size;
            environment.compute_shared_memory_size = observation.compute_shared_memory_size;
            input.environment = &environment;
            compute_record.environment_flags =
                u32{environment.compute_local_memory_size.has_value()} |
                (u32{environment.compute_shared_memory_size.has_value()} << 1);
            compute_record.local_memory_size = environment.compute_local_memory_size.value_or(0);
            compute_record.shared_memory_size = environment.compute_shared_memory_size.value_or(0);
            input.extra_key = compute_record.environment_flags |
                              (u64{compute_record.local_memory_size} << 8) |
                              (u64{compute_record.shared_memory_size} << 40);
            compute_record.shader = ProgramInputId(STAGE_COMPUTE, programs[STAGE_COMPUTE].hash,
                                                   stage_queries[STAGE_COMPUTE]);
            signature = InputSignature(compute_record);
            if (background &&
                already_ready(ComputeKey{.hash = programs[STAGE_COMPUTE].hash,
                                         .environment_flags = compute_record.environment_flags,
                                         .local_memory_size = compute_record.local_memory_size,
                                         .shared_memory_size = compute_record.shared_memory_size},
                              compute, pending_compute, oracle)) {
                ++covered_count;
                return;
            }
        } else {
            const auto pass = ResolvePass(device, observation.targets);
            if (!pass) {
                ++rejected;
                return;
            }
            GraphicsRequest request;
            request.stages = programs;
            request.state = observation.state;
            request.targets = *pass;
            SetGraphicsKeyState(request, false);
            graphics_record.state = request.state;
            graphics_record.targets = request.targets;
            for (u32 stage = 0; stage < GRAPHICS_STAGE_COUNT; ++stage) {
                if (programs[stage].hash != 0) {
                    graphics_record.shaders[stage] =
                        ProgramInputId(stage, programs[stage].hash, stage_queries[stage]);
                }
            }
            signature = InputSignature(graphics_record);
            if (background) {
                GraphicsKey key;
                key.state = request.state;
                key.targets = request.targets;
                for (u32 stage = 0; stage < GRAPHICS_STAGE_COUNT; ++stage) {
                    key.hashes[stage] = programs[stage].hash;
                }
                key.Finalize();
                if (already_ready(key, graphics, pending_graphics, oracle)) {
                    ++covered_count;
                    return;
                }
            }
            translation = MakeTranslationState(request.state, request.targets, vertex_input_mode,
                                               must_emulate_scaled_formats);
            input.translation = &translation;
        }
        if (const auto found = covered.find(signature); found != covered.end()) {
            if (select) select_learned(found->second);
            ++covered_count;
            return;
        }
        if (!allow_translation) {
            ++unattempted;
            return;
        }
        if (background && !background_attempted.insert(signature).second) {
            ++covered_count;
            return;
        }
        ++attempts;
        attempted_recipe = true;
        TranslateOutput translated;
        if (!Translate(input, translated) || !DiskEnabled()) {
            ++rejected;
            return;
        }
        if (continuing && (continuation_stop.stop_requested() || ObservedRecipeDemandBusy())) {
            background_attempted.erase(signature);
            deferred_for_demand = true;
            return;
        }
        u32 flags = 0;
        bool uses_push_constants = false;
        DiskShaders background_shaders;
        for (const auto& artifact : translated.stages) {
            if (!artifact.record) {
                continue;
            }
            const auto& record = *artifact.record;
            flags |= record.flags;
            uses_push_constants |= record.layout.UsesPushConstants();
            if (const auto found = shaders.find(record.id); found != shaders.end() &&
                Disk::EncodeShader(contents.shaders[found->second.index]) !=
                    Disk::EncodeShader(record)) {
                ++rejected;
                return;
            }
        }
        for (const auto& artifact : translated.stages) {
            if (!artifact.record) {
                continue;
            }
            const auto& record = *artifact.record;
            if (background) {
                background_shaders.emplace(record.id, artifact);
            } else if (!shaders.contains(record.id)) {
                shaders.emplace(record.id, ShaderInputs{
                    contents.shaders.size(), ProgramInputId(record.stage, record.program_hash,
                                                           record.queries)});
                contents.shaders.push_back(record);
            }
            if (is_compute) {
                compute_record.shader = record.id;
            } else {
                graphics_record.shaders[record.stage] = record.id;
            }
        }
        using Shader::Backend::SPIRV::RenderAreaLayout;
        using Shader::Backend::SPIRV::RescalingLayout;
        constexpr u32 GRAPHICS_PUSH_BYTES = sizeof(RescalingLayout) + sizeof(RenderAreaLayout);
        constexpr u32 COMPUTE_PUSH_BYTES = GRAPHICS_PUSH_BYTES - sizeof(RescalingLayout::down_factor);
        CoveredRecipe recipe;
        if (is_compute) {
            compute_record.compute_layout = translated.compute_layout;
            compute_record.push_constant_size = uses_push_constants ? COMPUTE_PUSH_BYTES : 0;
            if (background) {
                const u64 loaded = stat_loaded.load(std::memory_order_relaxed);
                PreloadCompute(compute_record, background_shaders, nullptr, true, true);
                derived += stat_loaded.load(std::memory_order_relaxed) != loaded;
                return;
            }
            recipe = {SignatureOf(Disk::EncodeComputePipeline(compute_record)),
                      Disk::RecordType::ComputePipeline};
            if (recipe_ids.insert(recipe.id).second) {
                contents.compute.push_back(compute_record);
                ++derived;
            } else {
                ++covered_count;
            }
        } else {
            graphics_record.push_constant_size = uses_push_constants ? GRAPHICS_PUSH_BYTES : 0;
            if ((flags & Disk::SHADER_STORES_VIEWPORT_INDEX) != 0 && device.SupportsMultiViewport()) {
                graphics_record.viewport_count =
                    std::min<u32>(MAX_VIEWPORTS, device.GetMaxViewports());
            }
            if (background) {
                const u64 loaded = stat_loaded.load(std::memory_order_relaxed);
                PreloadGraphics(graphics_record, background_shaders, nullptr, true, true);
                derived += stat_loaded.load(std::memory_order_relaxed) != loaded;
                return;
            }
            recipe = {SignatureOf(Disk::EncodeGraphicsPipeline(graphics_record)),
                      Disk::RecordType::GraphicsPipeline};
            if (recipe_ids.insert(recipe.id).second) {
                contents.graphics.push_back(graphics_record);
                ++derived;
            } else {
                ++covered_count;
            }
        }
        covered.try_emplace(signature, recipe);
        if (select) select_learned(recipe);
    };
    const auto load = [&](const std::filesystem::path& path, Discovery::Source source, bool read,
                          bool write, size_t observed_index) {
        auto& observed_file = observed[observed_index];
        auto& target_writer = observed_index == 0 ? discovery_primary : discovery_appender;
        if (write && !target_writer.Lock(path)) {
            LOG_WARNING(Render_Vulkan, "[nvn] portable discovery overflow is locked; reading only");
            write = false;
        }
        std::vector<Discovery::Inputs> records;
        Discovery::ReadSnapshot snapshot = observed_file.snapshot;
        Disk::LoadResult result;
        {
            std::scoped_lock file_lock{discovery_file_mutex};
            result = Discovery::Load(path, options.title_id, build, records, source,
                                     source == Discovery::Source::Observed ? &snapshot : nullptr);
        }
        if (source == Discovery::Source::Observed) {
            snapshot.limit = result.valid_bytes;
            if (background &&
                (snapshot.limit != observed_file.snapshot.limit ||
                 snapshot.fingerprint != observed_file.snapshot.fingerprint ||
                 records.size() != observed_file.records)) {
                return;
            }
            observed_file.snapshot = snapshot;
            observed_file.records = records.size();
        }
        if (result.status == Disk::LoadStatus::Rejected || result.HasBadTail()) {
            LOG_WARNING(Render_Vulkan, "[nvn] portable discovery {}: {}",
                        path.string(), result.reason);
        } else if (result.status == Disk::LoadStatus::Missing && !write &&
                   source == Discovery::Source::ArchiveCandidate) {
            LOG_WARNING(Render_Vulkan, "[nvn] archive candidate file {} could not be opened",
                        path.string());
        }
        if (write && !stop.stop_requested()) {
            const bool prepared = result.status == Disk::LoadStatus::Missing
                                      ? Discovery::Save(path, options.title_id, build, {}, source)
                                      : result.status == Disk::LoadStatus::Loaded &&
                                            (observed_index != 0 || !result.HasBadTail());
            if (prepared && target_writer.Open(options.title_id, build, records,
                                               observed_index != 0 && result.HasBadTail())) {
                (observed_index == 0 ? discovery_primary_ready : discovery_overflow_ready) = true;
            }
        }
        if (!read || !derive) {
            return;
        }
        size_t previous_attempts = attempts;
        size_t previous_derived = derived;
        size_t previous_covered = covered_count;
        size_t previous_unknown = unknown_queries;
        size_t previous_rejected = rejected;
        size_t previous_unattempted = unattempted;
        auto previous_preparation = preparation;
        const auto report = [&](std::string_view label) {
            LOG_INFO(Render_Vulkan,
                     "[nvn] portable discovery source={}: records={} derived={} covered={} "
                     "unknown_query={} rejected={} unattempted={} attempts={} preparation_ms={}",
                     label, records.size(), derived - previous_derived, covered_count - previous_covered,
                     unknown_queries - previous_unknown, rejected - previous_rejected,
                     unattempted - previous_unattempted, attempts - previous_attempts,
                     std::chrono::duration_cast<std::chrono::milliseconds>(
                         preparation - previous_preparation).count());
        };
        size_t oldest = background ? observed_file.startup_prefix : 0;
        size_t newest = records.size();
        const size_t count = newest - oldest;
        const auto pressure_update = [&](bool was_high) {
            const u64 budget = device.GetDeviceMemoryBudget();
            return budget != 0 && device.GetDeviceMemoryUsage() >=
                                      budget - (was_high ? budget / 20 * 3 : budget / 8);
        };
        using Continuation = ObservedRecipeContinuation;
        using Clock = Continuation::Clock;
        std::optional<Continuation> continuation;
        std::mutex pause_mutex;
        std::condition_variable_any pause;
        size_t continuation_visited = 0;
        size_t demand_pauses = 0;
        size_t memory_pauses = 0;
        size_t deferred = 0;
        bool memory_high = false;
        auto next_memory_check = Clock::time_point::min();
        size_t i = 0;
        for (; i < count;) {
            if (stop.stop_requested() || !DiskEnabled()) {
                break;
            }
            if (background) {
                const auto now = Clock::now();
                if (!continuing &&
                    (attempts >= BACKGROUND_ATTEMPTS || now >= background_deadline ||
                     (i % 32 == 0 && pressure_update(false)))) {
                    unattempted += count - i;
                    report("observed-background");
                    unattempted -= count - i;
                    previous_attempts = attempts;
                    previous_derived = derived;
                    previous_covered = covered_count;
                    previous_unknown = unknown_queries;
                    previous_rejected = rejected;
                    previous_unattempted = unattempted;
                    previous_preparation = preparation;
                    continuation.emplace(now);
                    continuing = true;
                    FinishLoader();
                }
                if (continuation) {
                    if (now >= next_memory_check) {
                        memory_high = pressure_update(memory_high);
                        next_memory_check = now + std::chrono::milliseconds{250};
                    }
                    const bool busy = ObservedRecipeDemandBusy();
                    const auto decision = continuation->Check(now, busy || memory_high,
                                                              continuation_stop);
                    if (decision == Continuation::Decision::Stop) {
                        break;
                    }
                    if (decision == Continuation::Decision::Yield) {
                        demand_pauses += busy;
                        memory_pauses += memory_high;
                        std::unique_lock lock{pause_mutex};
                        pause.wait_for(lock, continuation_stop, Continuation::PRESSURE_POLL,
                                       [] { return false; });
                        continue;
                    }
                }
            } else if (preparation - previous_preparation >=
                       (split_startup_budget ? PREPARATION_BUDGET / 2 : PREPARATION_BUDGET)) {
                ++unattempted;
                ++i;
                continue;
            }
            // Both launch passes follow first-observation order. Once the bounded
            // startup work ends, let recent observations compete for idle time.
            const bool from_oldest = !continuation || continuation_visited % 4 == 3;
            const auto& observation = records[from_oldest ? oldest : newest - 1];
            const size_t startup_attempts = split_startup_budget ? STARTUP_ATTEMPTS / 2
                                                                 : STARTUP_ATTEMPTS;
            const bool allow_translation = background ||
                                           attempts - previous_attempts < startup_attempts;
            if (!background && allow_translation && source == Discovery::Source::Observed) {
                observed_file.startup_prefix = oldest + 1;
            }
            std::unique_lock active_lock{observed_continuation_mutex, std::defer_lock};
            if (continuing) {
                active_lock.lock();
                if (continuation_stop.stop_requested() || stop.stop_requested() || !DiskEnabled()) {
                    break;
                }
                if (ObservedRecipeDemandBusy()) {
                    continue;
                }
            }
            const auto start = Clock::now();
            deferred_for_demand = false;
            attempted_recipe = false;
            try {
                derive_record(observation,
                              !background && options.automatic_course &&
                                  source == Discovery::Source::Observed,
                              allow_translation);
            } catch (const UncapturedTextureQuery&) {
                ++unknown_queries;
            } catch (const std::exception&) {
                ++rejected;
            }
            const auto end = Clock::now();
            preparation += end - start;
            if (continuation) {
                continuation->Complete(start, end, !deferred_for_demand, attempted_recipe);
                deferred += deferred_for_demand;
                continuation_visited += !deferred_for_demand;
            }
            if (!deferred_for_demand) {
                oldest += from_oldest;
                newest -= !from_oldest;
                ++i;
            }
        }
        if (background) {
            unattempted += count - i;
        }
        report(continuing ? "observed-continuation"
                          : background ? "observed-background"
                          : source == Discovery::Source::Observed ? "observed" : "archive");
        if (continuing) {
            LOG_INFO(Render_Vulkan,
                     "[nvn] observed continuation: visited={} demand_pause_polls={} "
                     "memory_pause_polls={} deferred={}",
                     continuation_visited, demand_pauses, memory_pauses, deferred);
        }
    };
    if ((options.read_portable_discovery || options.record_portable_discovery) &&
        !stop.stop_requested()) {
        const auto primary = options.directory / Discovery::FileName(options.title_id, build);
        auto overflow = primary;
        overflow += ".overflow";
        std::error_code exists_error;
        const auto overflow_bytes = std::filesystem::file_size(overflow, exists_error);
        split_startup_budget = options.read_portable_discovery && !exists_error &&
                               overflow_bytes > 60;
        if (split_startup_budget) {
            learned_limit = MAX_LEARNED_RECIPES / 2;
        }
        if (background) {
            load(overflow, Discovery::Source::Observed, options.read_portable_discovery, false, 1);
            load(primary, Discovery::Source::Observed, options.read_portable_discovery, false, 0);
        } else {
            load(primary, Discovery::Source::Observed, options.read_portable_discovery,
                 can_record && options.record_portable_discovery, 0);
            learned_limit = MAX_LEARNED_RECIPES;
            load(overflow, Discovery::Source::Observed, options.read_portable_discovery,
                 can_record && options.record_portable_discovery, 1);
            discovery_recording = discovery_primary_ready || discovery_overflow_ready;
        }
    }
    if (!background && !options.archive_candidates.empty() && !stop.stop_requested()) {
        load(options.archive_candidates, Discovery::Source::ArchiveCandidate, true, false, 0);
    }
} catch (const std::exception& e) {
    LOG_WARNING(Render_Vulkan, "[nvn] portable discovery preparation failed: {}", e.what());
}

std::vector<u8> PipelineCache::Impl::ReadVkCacheBlob() const {
    std::ifstream file(vk_cache_path, std::ios::binary | std::ios::ate);
    if (!file.is_open()) {
        return {};
    }
    const auto end = file.tellg();
    constexpr size_t HEADER = VK_CACHE_MAGIC.size() + sizeof(u32) + sizeof(u64) + sizeof(u32);
    if (end < 0 || static_cast<size_t>(end) < HEADER) {
        return {};
    }
    file.seekg(0);
    std::array<char, 8> magic{};
    u32 version{};
    u64 size{};
    u32 crc{};
    file.read(magic.data(), magic.size());
    file.read(reinterpret_cast<char*>(&version), sizeof(version));
    file.read(reinterpret_cast<char*>(&size), sizeof(size));
    file.read(reinterpret_cast<char*>(&crc), sizeof(crc));
    if (!file || magic != VK_CACHE_MAGIC || version != VK_CACHE_VERSION ||
        size != static_cast<u64>(end) - HEADER) {
        LOG_WARNING(Render_Vulkan, "[nvn] driver pipeline cache {} discarded (header)",
                    vk_cache_path.string());
        return {};
    }
    std::vector<u8> data(static_cast<size_t>(size));
    file.read(reinterpret_cast<char*>(data.data()), static_cast<std::streamsize>(data.size()));
    if (!file || Disk::Crc32(data) != crc) {
        LOG_WARNING(Render_Vulkan, "[nvn] driver pipeline cache {} discarded (checksum)",
                    vk_cache_path.string());
        return {};
    }
    return data;
}

void PipelineCache::Impl::WriteVkCache() {
    if (vk_cache_path.empty()) {
        return; // use_vulkan_driver_pipeline_cache is off: nothing is saved
    }
    // Pipelines created from here on may be missing from the blob: they stay counted.
    const u64 claimed = new_since_vk_write.load();
    size_t size = 0;
    if (vk_cache.Read(&size, nullptr) != VK_SUCCESS || size == 0) {
        return;
    }
    std::vector<u8> data(size);
    const VkResult result = vk_cache.Read(&size, data.data());
    if (result != VK_SUCCESS && result != VK_INCOMPLETE) {
        return;
    }
    data.resize(size);
    std::vector<u8> file;
    file.reserve(VK_CACHE_MAGIC.size() + 16 + data.size());
    const auto put = [&file](const void* bytes, size_t count) {
        const auto* const first = static_cast<const u8*>(bytes);
        file.insert(file.end(), first, first + count);
    };
    const u32 version = VK_CACHE_VERSION;
    const u64 payload_size = data.size();
    const u32 crc = Disk::Crc32(data);
    put(VK_CACHE_MAGIC.data(), VK_CACHE_MAGIC.size());
    put(&version, sizeof(version));
    put(&payload_size, sizeof(payload_size));
    put(&crc, sizeof(crc));
    put(data.data(), data.size());
    if (Disk::WriteFileAtomic(vk_cache_path, file)) {
        new_since_vk_write.fetch_sub(claimed);
        LOG_INFO(Render_Vulkan, "[nvn] driver pipeline cache written: {} bytes", data.size());
    } else {
        LOG_ERROR(Render_Vulkan, "[nvn] driver pipeline cache {} could not be written",
                  vk_cache_path.string());
    }
}

void PipelineCache::Impl::MaybeWriteVkCache() {
    if (vk_cache_path.empty()) {
        return;
    }
    const auto now = std::chrono::steady_clock::now();
    const std::chrono::steady_clock::time_point last{
        std::chrono::steady_clock::duration{last_vk_write_ticks.load()}};
    if (now - last < VK_CACHE_WRITE_INTERVAL) {
        return;
    }
    last_vk_write_ticks = now.time_since_epoch().count();
    writer.Post([this] { WriteVkCache(); });
}

void PipelineCache::Impl::NotePreloadStep() {
    const size_t done = ++preload_done;
    if (!preload_reporting) {
        return;
    }
    const size_t total = preload_total.load();
    constexpr u64 MIN_INTERVAL_NS = 33'000'000; // the loading screen redraws at ~30 Hz at best
    const u64 now = static_cast<u64>(std::chrono::duration_cast<std::chrono::nanoseconds>(
                                         std::chrono::steady_clock::now().time_since_epoch())
                                         .count());
    u64 last = preload_report_ticks.load();
    if (done < total) {
        if (now - last < MIN_INTERVAL_NS ||
            !preload_report_ticks.compare_exchange_strong(last, now)) {
            return;
        }
    }
    options.load_progress->Report(VideoCore::LoadCallbackStage::Build, done, total);
}

template <typename Map, typename Key>
void PipelineCache::Impl::QueueSavedRecipe(Map& pending, const Key& key,
                                           std::shared_ptr<PendingKey::SavedRecipe> saved) {
    std::scoped_lock lock{pipeline_mutex};
    const auto it = pending.find(key);
    const auto group = it == pending.end() ? std::make_shared<PendingKey>() : it->second;
    group->saved_recipes.push_back(saved);
    if (it == pending.end()) {
        pending.emplace(key, group);
    }
    ++group->outstanding;
    try {
        workers->QueueWork([this, group, saved] { RunSavedRecipe(*saved, group); });
    } catch (...) {
        group->saved_recipes.pop_back();
        if (--group->outstanding == 0) {
            pending.erase(key);
        }
        throw;
    }
}

bool PipelineCache::Impl::RunSavedRecipe(PendingKey::SavedRecipe& saved,
                                         const std::shared_ptr<PendingKey>& pending) {
    bool built_here = false;
    std::exception_ptr failure;
    std::call_once(saved.once, [&] {
        built_here = true;
        const auto work = std::move(saved.build);
        try {
            work(pending);
        } catch (...) {
            failure = std::current_exception();
        }
    });
    if (failure) {
        try {
            std::rethrow_exception(failure);
        } catch (const std::exception& error) {
            LOG_WARNING(Render_Vulkan, "[nvn] saved pipeline recipe failed: {}", error.what());
        } catch (...) {
            LOG_WARNING(Render_Vulkan, "[nvn] saved pipeline recipe failed");
        }
    }
    return built_here;
}

void PipelineCache::Impl::PreloadGraphics(
    const Disk::GraphicsPipelineRecord& record, const DiskShaders& shaders,
    CoursePipeline* selected, bool persist_derived, bool background) {
    GraphicsKey key;
    std::array<StageArtifact, GRAPHICS_STAGE_COUNT> artifacts;
    for (u32 stage = 0; stage < GRAPHICS_STAGE_COUNT; ++stage) {
        if (record.shaders[stage].IsZero()) {
            continue;
        }
        const auto it = shaders.find(record.shaders[stage]);
        if (it == shaders.end() || it->second.record->stage != stage) {
            NoteRow("disk cache: pipeline record refers to a missing shader record");
            if (selected) {
                std::scoped_lock lock{loader_mutex};
                FinishCoursePipeline(*selected, CourseStatus::Failed);
            } else {
                NotePreloadStep();
            }
            return;
        }
        artifacts[stage] = it->second;
        key.hashes[stage] = it->second.record->program_hash;
    }
    key.state = record.state;
    key.targets = record.targets;
    key.Finalize();

    std::shared_ptr<PendingKey> pk;
    std::shared_ptr<PendingKey::SavedRecipe> saved;
    if (!selected) {
        std::vector<TextureQuery> queries;
        for (u32 stage : PIPELINE_ORDER) {
            const auto& artifact = artifacts[stage];
            if (artifact.record) {
                queries.insert(queries.end(), artifact.record->queries.begin(),
                               artifact.record->queries.end());
            }
        }
        if (background) {
            pk = std::make_shared<PendingKey>();
            pk->observed_queries =
                std::make_unique<const std::vector<TextureQuery>>(std::move(queries));
        } else {
            saved = std::make_shared<PendingKey::SavedRecipe>();
            saved->queries = std::move(queries);
        }
    }
    if (background) {
        std::scoped_lock lock{pipeline_mutex};
        if (pending_graphics.contains(key) || failed_graphics.contains(key)) {
            return;
        }
        const auto existing = graphics.find(key);
        if (existing != graphics.end() &&
            HasObservedVariant(existing->second, *pk->observed_queries)) {
            return;
        }
        pk->outstanding = 1;
        pending_graphics.emplace(key, pk);
    }
    auto build_pipeline = [this, key, artifacts = std::move(artifacts), record, selected,
                           persist_derived, background](const std::shared_ptr<PendingKey>& pk) {
        SCOPE_EXIT {
            if (pk) {
                ReleasePending(pending_graphics, key, pk);
            }
        };
        std::shared_ptr<GraphicsPipeline> pipeline;
        std::array<const StageArtifact*, GRAPHICS_STAGE_COUNT> stages{};
        bool build = !stopping.load() && (!background || DiskEnabled());
        if (selected) {
            std::scoped_lock lock{loader_mutex};
            build = CanBuildCoursePipeline();
        }
        if (build) {
            for (u32 stage = 0; stage < GRAPHICS_STAGE_COUNT; ++stage) {
                if (artifacts[stage].record) {
                    stages[stage] = &artifacts[stage];
                }
            }
            pipeline = AssembleGraphics(record.state, record.targets, stages);
        }
        std::unique_lock course_lock{loader_mutex, std::defer_lock};
        std::unique_lock pipeline_lock{pipeline_mutex, std::defer_lock};
        if (selected) {
            std::lock(course_lock, pipeline_lock);
            if (!CanBuildCoursePipeline()) {
                FinishCoursePipeline(*selected, CourseStatus::Expired);
                return;
            }
        } else {
            pipeline_lock.lock();
        }
        bool ready = pipeline && pipeline->Handle() != VK_NULL_HANDLE &&
                     (!background || DiskEnabled());
        if (ready) {
            auto& variants = graphics[key];
            ready = !background || !HasObservedVariant(variants, *pk->observed_queries);
            if (ready) {
                if (pipeline->log) {
                    pipeline->log->from_disk = true;
                    pipeline->log->variant = static_cast<u32>(variants.size());
                }
                if (options.prepare_graphics_batches || options.prefetch_graphics) {
                    RememberGraphicsQueryHints(stages);
                }
                variants.push_back(pipeline);
            }
        }
        pipeline_lock.unlock();
        if (ready) {
            ++stat_loaded;
            if (Debug::PipelineTraceEnabled()) {
                Debug::TimelineEvent("pipeline_saved_ready", key.hash,
                                     persist_derived ? "portable" : "native");
            }
        }
        if (selected) {
            FinishCoursePipeline(*selected, ready ? CourseStatus::Ready : CourseStatus::Failed);
            course_lock.unlock();
        } else if (!background) {
            NotePreloadStep();
        }
        if (ready && persist_derived && DiskEnabled()) {
            for (const auto* stage : stages) {
                if (stage) {
                    PostShader(*stage);
                }
            }
            PostGraphicsRecord(record);
        }
    };
    if (background) {
        // Never publish a queue of speculative keys. Demand can join this one active build.
        build_pipeline(pk);
    } else if (selected) {
        workers->QueueWork([build = std::move(build_pipeline)] { build(nullptr); });
    } else {
        saved->build = std::move(build_pipeline);
        QueueSavedRecipe(pending_graphics, key, std::move(saved));
    }
}

void PipelineCache::Impl::PreloadCompute(
    const Disk::ComputePipelineRecord& record, const DiskShaders& shaders,
    CoursePipeline* selected, bool persist_derived, bool background) {
    const auto it = shaders.find(record.shader);
    if (it == shaders.end() || it->second.record->stage != STAGE_COMPUTE) {
        NoteRow("disk cache: compute pipeline record refers to a missing shader record");
        if (selected) {
            std::scoped_lock lock{loader_mutex};
            FinishCoursePipeline(*selected, CourseStatus::Failed);
        } else {
            NotePreloadStep();
        }
        return;
    }
    ComputeKey key;
    key.hash = it->second.record->program_hash;
    key.environment_flags = record.environment_flags;
    key.local_memory_size = record.local_memory_size;
    key.shared_memory_size = record.shared_memory_size;
    std::shared_ptr<PendingKey> pk;
    std::shared_ptr<PendingKey::SavedRecipe> saved;
    if (background) {
        pk = std::make_shared<PendingKey>();
        pk->observed_queries =
            std::make_unique<const std::vector<TextureQuery>>(it->second.record->queries);
    } else if (!selected) {
        saved = std::make_shared<PendingKey::SavedRecipe>();
        saved->queries = it->second.record->queries;
    }
    if (background) {
        std::scoped_lock lock{pipeline_mutex};
        if (pending_compute.contains(key) || failed_compute.contains(key)) {
            return;
        }
        const auto existing = compute.find(key);
        if (existing != compute.end() &&
            HasObservedVariant(existing->second, *pk->observed_queries)) {
            return;
        }
        pk->outstanding = 1;
        pending_compute.emplace(key, pk);
    }
    auto build_pipeline = [this, key, artifact = it->second, record, selected,
                           persist_derived, background](const std::shared_ptr<PendingKey>& pk) {
        SCOPE_EXIT {
            if (pk) {
                ReleasePending(pending_compute, key, pk);
            }
        };
        std::shared_ptr<ComputePipeline> pipeline;
        bool build = !stopping.load() && (!background || DiskEnabled());
        if (selected) {
            std::scoped_lock lock{loader_mutex};
            build = CanBuildCoursePipeline();
        }
        if (build) {
            pipeline = AssembleCompute(artifact, record.compute_layout);
        }
        std::unique_lock course_lock{loader_mutex, std::defer_lock};
        std::unique_lock pipeline_lock{pipeline_mutex, std::defer_lock};
        if (selected) {
            std::lock(course_lock, pipeline_lock);
            if (!CanBuildCoursePipeline()) {
                FinishCoursePipeline(*selected, CourseStatus::Expired);
                return;
            }
        } else {
            pipeline_lock.lock();
        }
        bool ready = pipeline && pipeline->pipeline && (!background || DiskEnabled());
        if (ready) {
            auto& variants = compute[key];
            ready = !background || !HasObservedVariant(variants, *pk->observed_queries);
            if (ready) {
                if (pipeline->log) {
                    pipeline->log->from_disk = true;
                    pipeline->log->variant = static_cast<u32>(variants.size());
                }
                variants.push_back(pipeline);
            }
        }
        pipeline_lock.unlock();
        if (ready) {
            ++stat_loaded;
        }
        if (selected) {
            FinishCoursePipeline(*selected, ready ? CourseStatus::Ready : CourseStatus::Failed);
            course_lock.unlock();
        } else if (!background) {
            NotePreloadStep();
        }
        if (ready && persist_derived && DiskEnabled()) {
            PostShader(artifact);
            PostComputeRecord(record);
        }
    };
    if (background) {
        build_pipeline(pk);
    } else if (selected) {
        workers->QueueWork([build = std::move(build_pipeline)] { build(nullptr); });
    } else {
        saved->build = std::move(build_pipeline);
        QueueSavedRecipe(pending_compute, key, std::move(saved));
    }
}

bool PipelineCache::Impl::CanBuildCoursePipeline() const {
    return !course_gate_closed && course_required_pending != 0 && !stopping.load() &&
           std::chrono::steady_clock::now() < course_deadline;
}

void PipelineCache::Impl::FinishCoursePipeline(CoursePipeline& entry, CourseStatus status) {
    if (course_gate_closed) {
        return;
    }
    entry.status = status;
    if (entry.required && --course_required_pending == 0) {
        loader_cv.notify_all();
    }
}

void PipelineCache::Impl::RunCourseManifest(const Disk::Contents& contents,
                                            const DiskShaders& shaders, size_t saved_graphics_count,
                                            size_t saved_compute_count, std::stop_token stop) {
    constexpr size_t MAX_ENTRIES = 4096;
    constexpr auto MAX_BYTES = std::streamoff{512 * 1024};
    const auto reject = [this] {
        LOG_WARNING(Render_Vulkan,
                    "[nvn] course manifest {} is unreadable or invalid for this title and build; "
                    "using demand compilation",
                    options.course_manifest.string());
    };
    std::string course = "observed";
    size_t resident_limit = MAX_LEARNED_RECIPES;
    std::unordered_map<Disk::ContentId, size_t, Disk::ContentIdHash> selection;
    if (options.automatic_course) {
        for (size_t i = 0; i < course_entries.size(); ++i) {
            selection.emplace(course_entries[i].id, i);
        }
    } else {
        std::error_code error;
        if (!std::filesystem::is_regular_file(options.course_manifest, error)) {
            reject();
            return;
        }
        std::ifstream file(options.course_manifest, std::ios::binary | std::ios::ate);
        const auto size = file.tellg();
        if (size <= 0 || size > MAX_BYTES) {
            reject();
            return;
        }
        std::string source(static_cast<size_t>(size), '\0');
        file.seekg(0);
        if (!file.read(source.data(), static_cast<std::streamsize>(source.size()))) {
            reject();
            return;
        }

        std::istringstream lines{std::move(source)};
        std::string line;
        std::getline(lines, line);
        std::istringstream header{line};
        std::string magic, version, title, build, extra;
        if (!(header >> magic >> version >> title >> build >> course >> resident_limit) ||
            header >> extra || magic != "NVNCOURSE" || version != "1" ||
            title != fmt::format("{:016x}", options.title_id) ||
            build != BuildIdString(options.game_build_id) || course.size() > 80 ||
            course.find_first_not_of("abcdefghijklmnopqrstuvwxyz0123456789-_") != std::string::npos ||
            resident_limit == 0 || resident_limit > MAX_ENTRIES) {
            reject();
            return;
        }

        for (; std::getline(lines, line);) {
            std::istringstream row{line};
            std::string priority, group, type, raw_id;
            if (!(row >> priority) || priority.starts_with('#')) {
                continue;
            }
            row >> group >> type >> raw_id;
            const auto id = ReadRecipeId(raw_id);
            const bool graphics_record = type == "graphics";
            const bool known_group = group == "common-ui" || group == "race-start" ||
                                     group == "course" || group == "racer" || group == "item" ||
                                     group == "effect";
            if (row >> extra || !id || (priority != "required" && priority != "optional") ||
                !known_group || (!graphics_record && type != "compute") ||
                course_entries.size() == MAX_ENTRIES ||
                !selection.emplace(*id, course_entries.size()).second) {
                reject();
                return;
            }
            course_entries.push_back({*id, graphics_record ? Disk::RecordType::GraphicsPipeline
                                                            : Disk::RecordType::ComputePipeline,
                                      std::move(group), priority == "required"});
        }
    }

    using CourseRecord = std::variant<std::monostate, const Disk::GraphicsPipelineRecord*,
                                      const Disk::ComputePipelineRecord*>;
    std::vector<CourseRecord> records(course_entries.size());
    const auto select = [&](Disk::ContentId id, Disk::RecordType type, auto& record) {
        const auto where = selection.find(id);
        if (where != selection.end() && course_entries[where->second].type == type &&
            records[where->second].index() == 0) {
            records[where->second] = &record;
        }
    };
    for (const auto& record : contents.graphics) {
        select(SignatureOf(Disk::EncodeGraphicsPipeline(record)), Disk::RecordType::GraphicsPipeline,
               record);
    }
    for (const auto& record : contents.compute) {
        select(SignatureOf(Disk::EncodeComputePipeline(record)), Disk::RecordType::ComputePipeline,
               record);
    }

    const u64 device_budget = device.GetDeviceMemoryBudget();
    if (device_budget && device.GetDeviceMemoryUsage() >= device_budget) {
        resident_limit = 0;
    }
    std::vector<size_t> admitted;
    size_t required_total = 0;
    for (bool required : {true, false}) {
        for (size_t i = 0; i < records.size(); ++i) {
            CoursePipeline& entry = course_entries[i];
            if (entry.required != required) {
                continue;
            }
            required_total += required;
            if (records[i].index() == 0) {
                continue;
            }
            if (admitted.size() == resident_limit) {
                entry.status = CourseStatus::Limited;
                continue;
            }
            entry.status = CourseStatus::Queued;
            admitted.push_back(i);
            course_required_pending += required;
        }
    }

    const bool report = options.load_progress && std::chrono::steady_clock::now() < course_deadline;
    if (report && required_total != 0) {
        options.load_progress->Report(VideoCore::LoadCallbackStage::Prepare, 0, 0);
        options.load_progress->Report(VideoCore::LoadCallbackStage::Build, 0, required_total);
    }
    for (size_t i : admitted) {
        if (stop.stop_requested() || std::chrono::steady_clock::now() >= course_deadline) {
            break;
        }
        if (!course_entries[i].required) {
            std::scoped_lock lock{loader_mutex};
            if (course_required_pending == 0) {
                break;
            }
        }
        if (const auto* record = std::get_if<const Disk::GraphicsPipelineRecord*>(&records[i])) {
            const bool derived = static_cast<size_t>(*record - contents.graphics.data()) >=
                                 saved_graphics_count;
            PreloadGraphics(**record, shaders, &course_entries[i], derived);
        } else {
            const auto* const compute_record =
                std::get<const Disk::ComputePipelineRecord*>(records[i]);
            const bool derived = static_cast<size_t>(compute_record - contents.compute.data()) >=
                                 saved_compute_count;
            PreloadCompute(*compute_record, shaders, &course_entries[i], derived);
        }
    }

    const std::stop_callback stop_wait{stop, [this] {
                                           std::scoped_lock lock{loader_mutex};
                                           loader_cv.notify_all();
                                       }};
    {
        std::unique_lock lock{loader_mutex};
        loader_cv.wait_until(lock, course_deadline,
                             [&] { return course_required_pending == 0 || stop.stop_requested(); });
        course_gate_closed = true;
    }
    loader_cv.notify_all();

    size_t required_ready = 0;
    size_t optional_ready = 0;
    for (const CoursePipeline& entry : course_entries) {
        if (entry.status == CourseStatus::Ready) {
            if (entry.required) {
                ++required_ready;
            } else {
                ++optional_ready;
            }
        } else if (entry.required) {
            const char* reason = "deadline";
            switch (entry.status) {
            case CourseStatus::Missing: reason = "record unavailable"; break;
            case CourseStatus::Limited: reason = "residency budget"; break;
            case CourseStatus::Failed: reason = "assembly failed"; break;
            default: break;
            }
            LOG_INFO(Render_Vulkan, "[nvn] course manifest {} missing {} {} {} ({})", course,
                     entry.group, entry.type == Disk::RecordType::GraphicsPipeline ? "graphics" :
                                                                                  "compute",
                     FormatRecipeId(entry.id), reason);
        }
    }
    LOG_INFO(Render_Vulkan, "[nvn] course manifest {} ready: {}/{} required, {}/{} optional", course,
             required_ready, required_total, optional_ready, course_entries.size() - required_total);
    if (report && required_total != 0) {
        options.load_progress->Report(VideoCore::LoadCallbackStage::Build, required_ready,
                                      required_total);
        options.load_progress->Report(VideoCore::LoadCallbackStage::Complete, 0, 0);
    }
    workers->WaitForRequests(stop);
}

void PipelineCache::Impl::FinishLoader() {
    {
        std::scoped_lock lock{loader_mutex};
        loader_queued = true;
        loader_done = true;
    }
    loader_cv.notify_all();
}

void PipelineCache::Impl::RunLoader(std::stop_token stop) {
    Common::SetCurrentThreadName("NvnPipelineLoad");
    const auto mark_queued = [this] {
        {
            std::scoped_lock lock{loader_mutex};
            loader_queued = true;
        }
        loader_cv.notify_all();
    };
    bool complete_reported = false;
    try {
        Disk::Contents contents;
        const Disk::LoadResult result = Disk::LoadFile(disk_path, disk_header, contents);
        switch (result.status) {
        case Disk::LoadStatus::Missing:
            break;
        case Disk::LoadStatus::Rejected:
            ++stat_disk_rejected;
            contents = {};
            LOG_WARNING(Render_Vulkan, "[nvn] pipeline cache {} rejected ({}); starting fresh",
                        disk_path.string(), result.reason);
            break;
        case Disk::LoadStatus::Loaded:
            if (result.HasBadTail()) {
                LOG_WARNING(Render_Vulkan,
                            "[nvn] pipeline cache {}: {} after {} valid records; the rest is "
                            "dropped",
                            disk_path.string(), result.reason, result.records);
            }
            break;
        }
        const bool prepared = Disk::PrepareFile(disk_path, disk_header, result) &&
                              appender.Open(disk_path);
        if (!prepared) {
            LOG_ERROR(Render_Vulkan, "[nvn] pipeline cache {} cannot be written; disk cache off",
                      disk_path.string());
            writer.SetState(DiskWriter::State::Disabled);
        } else {
            Disk::PruneCacheFiles(options.directory, disk_path, MAX_CACHE_FILES);
            writer.SetState(DiskWriter::State::Ready);
        }

        // Records written before the state was canonical (or by another writer) differ only in
        // bits the pipeline ignores: fold them so they dedupe and match the keys of the draws.
        for (Disk::GraphicsPipelineRecord& record : contents.graphics) {
            Disk::CanonicalizeState(record.state, vertex_input_mode);
        }
        const size_t saved_graphics_count = contents.graphics.size();
        const size_t saved_compute_count = contents.compute.size();
        const size_t saved_shader_count = contents.shaders.size();
        DiscoveryPreload observed;
        LoadDiscovery(contents, prepared, stop, observed);
        if (options.automatic_course && course_entries.empty()) {
            {
                std::scoped_lock lock{loader_mutex};
                course_gate_closed = true;
            }
            loader_cv.notify_all();
        }
        {
            std::scoped_lock lock{written_mutex};
            for (size_t i = 0; i < saved_shader_count; ++i) {
                written_shaders.insert(contents.shaders[i].id);
            }
        }
        std::unordered_map<Disk::ContentId, StageArtifact, Disk::ContentIdHash> shaders;
        shaders.reserve(contents.shaders.size());
        for (Disk::ShaderRecord& record : contents.shaders) {
            StageArtifact artifact;
            if (record.has_program_constants) {
                artifact.constants =
                    std::make_shared<const std::vector<u32>>(std::move(record.program_constants));
                record.program_constants.clear();
            }
            const Disk::ContentId id = record.id;
            artifact.record = std::make_shared<const Disk::ShaderRecord>(std::move(record));
            shaders[id] = std::move(artifact);
        }
        const auto preload_start = std::chrono::steady_clock::now();
        const auto remember_saved_recipes = [&] {
            const auto remember = [this](Disk::ContentId id) {
                std::scoped_lock lock{written_mutex};
                written_pipelines.insert(id);
            };
            for (const auto& record : std::span{contents.graphics}.first(saved_graphics_count)) {
                remember(SignatureOf(Disk::EncodeGraphicsPipeline(record)));
            }
            for (const auto& record : std::span{contents.compute}.first(saved_compute_count)) {
                remember(SignatureOf(Disk::EncodeComputePipeline(record)));
            }
        };
        if (options.log_course_recipe_index) {
            LOG_INFO(Render_Vulkan, "[nvn] course recipe index header: NVNCOURSE 1 {:016x} {}",
                     options.title_id, BuildIdString(options.game_build_id));
            for (const auto& record : contents.graphics) {
                LogRecipeId("cache", "graphics", SignatureOf(Disk::EncodeGraphicsPipeline(record)));
            }
            for (const auto& record : contents.compute) {
                LogRecipeId("cache", "compute", SignatureOf(Disk::EncodeComputePipeline(record)));
            }
        }
        if (options.preload && workers && !stop.stop_requested() &&
            (!options.course_manifest.empty() || (options.automatic_course && !course_entries.empty()))) {
            if (!options.automatic_course) {
                remember_saved_recipes();
            }
            RunCourseManifest(contents, shaders, saved_graphics_count, saved_compute_count, stop);
        }
        if (options.course_manifest.empty() && options.preload && workers && !stop.stop_requested()) {
            const size_t total = contents.graphics.size() + contents.compute.size();
            if (!options.automatic_course && options.load_progress != nullptr && total != 0) {
                preload_total = total;
                preload_reporting = true;
                options.load_progress->Report(VideoCore::LoadCallbackStage::Prepare, 0, 0);
                options.load_progress->Report(VideoCore::LoadCallbackStage::Build, 0, total);
            }
            std::unordered_set<Disk::ContentId, Disk::ContentIdHash> planned;
            if (options.automatic_course) {
                // The startup gate already handled these recipes. A draw can compile any
                // that missed its deadline without waiting on a second preload attempt.
                for (const auto& entry : course_entries) {
                    planned.insert(entry.id);
                }
            }
            const auto claim = [&](Disk::ContentId id, bool saved) {
                if (saved) {
                    std::scoped_lock lock{written_mutex};
                    written_pipelines.insert(id);
                }
                return planned.insert(id).second;
            };
            const auto queue_compute = [&](const Disk::ComputePipelineRecord& record) {
                const bool derived = static_cast<size_t>(&record - contents.compute.data()) >=
                                     saved_compute_count;
                if (!claim(SignatureOf(Disk::EncodeComputePipeline(record)), !derived)) {
                    NotePreloadStep();
                    return;
                }
                PreloadCompute(record, shaders, nullptr, derived);
            };
            // MKW needs compute during startup, while the graphics cache can still be draining.
            // Interleave the two ordered lists so both kinds get into the first worker batch.
            const bool interleave = options.title_id == Settings::MarioKartWorldProgramId;
            auto compute_record = contents.compute.begin();
            for (const Disk::GraphicsPipelineRecord& record : contents.graphics) {
                if (stop.stop_requested()) {
                    break;
                }
                if (interleave && compute_record != contents.compute.end()) {
                    queue_compute(*compute_record++);
                }
                const bool derived = static_cast<size_t>(&record - contents.graphics.data()) >=
                                     saved_graphics_count;
                if (!claim(SignatureOf(Disk::EncodeGraphicsPipeline(record)), !derived)) {
                    NotePreloadStep();
                    continue;
                }
                PreloadGraphics(record, shaders, nullptr, derived);
            }
            for (; compute_record != contents.compute.end(); ++compute_record) {
                if (stop.stop_requested()) {
                    break;
                }
                queue_compute(*compute_record);
            }
            // Every cached key is now pending: draws that missed so far may look again.
            mark_queued();
            workers->WaitForRequests(stop);
            if (GplEnabled() && !stop.stop_requested()) {
                // Background: the loading screen and the loader's completion do not wait for it.
                QueueWarmShaderParts(contents.graphics, shaders);
            }
        } else {
            remember_saved_recipes();
            mark_queued();
        }
        if (preload_reporting) {
            // Whatever ended the preload (finished, stopped), the screen moves on.
            options.load_progress->Report(VideoCore::LoadCallbackStage::Complete, 0, 0);
            complete_reported = true;
        }
        if (!stop.stop_requested()) {
            if (result.status == Disk::LoadStatus::Loaded) {
                LOG_INFO(Render_Vulkan,
                         "[nvn] pipeline cache preload: {} shader, {} graphics, {} compute "
                         "records read, {} ms",
                         contents.shaders.size(), contents.graphics.size(), contents.compute.size(),
                         std::chrono::duration_cast<std::chrono::milliseconds>(
                             std::chrono::steady_clock::now() - preload_start)
                             .count());
            }
            LogCounts();
        }
        if (options.course_manifest.empty() && options.automatic_course &&
            options.read_portable_discovery && options.preload && workers &&
            std::ranges::any_of(observed, [](const auto& file) {
                return file.startup_prefix < file.records;
            }) && !stop.stop_requested()) {
            // The initial recipes and parts have priority over later observations.
            workers->WaitForRequests(stop);
            if (!stop.stop_requested()) {
                shaders.clear();
                contents = {};
                Common::SetCurrentThreadPriority(Common::ThreadPriority::Low);
                Common::SetCurrentThreadToBackgroundWork();
                Disk::Contents background_contents;
                LoadDiscovery(background_contents, false, stop, observed, true);
                LogCountsIfChanged();
            }
        }
    } catch (const std::exception& e) {
        LOG_ERROR(Render_Vulkan, "[nvn] pipeline cache load failed: {}", e.what());
        writer.SetState(DiskWriter::State::Disabled);
        if (preload_reporting && !complete_reported) {
            options.load_progress->Report(VideoCore::LoadCallbackStage::Complete, 0, 0);
        }
    }
    FinishLoader();
}

} // namespace Vulkan::Nvn
