// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <vector>

#include "shader_recompiler/backend/bindings.h"
#include "shader_recompiler/backend/spirv/emit_spirv.h"
#include "shader_recompiler/frontend/ir/program.h"
#include "shader_recompiler/profile.h"
#include "shader_recompiler/runtime_info.h"

namespace Vulkan {

inline Shader::Profile PipelineShaderProfile(const Shader::Profile& profile, Shader::Stage stage,
                                             u64 shader_hash) {
    const bool hangs_on_routes{shader_hash == 0xf98012dc9a4465ffULL ||
                               shader_hash == 0xe78efceda31f97a8ULL};
    if (profile.select_global_memory_buffer && stage == Shader::Stage::Compute &&
        !hangs_on_routes) {
        Shader::Profile routed_profile{profile};
        routed_profile.route_single_candidates = true;
        return routed_profile;
    }
    return profile;
}

inline std::vector<u32> EmitPipelineShader(const Shader::Profile& profile,
                                           const Shader::RuntimeInfo& runtime_info,
                                           Shader::IR::Program& program,
                                           Shader::Backend::Bindings& binding, u64 shader_hash) {
    const Shader::Profile used{PipelineShaderProfile(profile, program.stage, shader_hash)};
    return Shader::Backend::SPIRV::EmitSPIRV(used, runtime_info, program, binding);
}

inline std::vector<u32> EmitComputeShader(const Shader::Profile& profile,
                                          Shader::IR::Program& program, u64 shader_hash) {
    Shader::Backend::Bindings binding;
    return EmitPipelineShader(profile, {}, program, binding, shader_hash);
}

}
