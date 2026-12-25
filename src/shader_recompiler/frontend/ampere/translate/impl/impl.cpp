// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <bit>

#include "common/settings.h"
#include "common/switches.h"
#include "shader_recompiler/exception.h"
#include "shader_recompiler/frontend/ampere/control_flow.h"
#include "shader_recompiler/frontend/ampere/translate/impl/impl.h"
#include "shader_recompiler/program_header.h"
#include "video_core/nvn/shader/nvn_driver_layout.h"

namespace Shader::Ampere {

TranslatorVisitor::TranslatorVisitor(Environment& env_, IR::Block& block,
                                     std::span<const Instruction> code_,
                                     const LoweringOptions& options_, bool uses_async_copy_,
                                     u32& required_texture_buffer_,
                                     const std::vector<u8>* branch_targets_,
                                     bool strict_fp_contraction_)
    : ir{block}, env{env_}, code{code_}, options{options_}, uses_async_copy{uses_async_copy_},
      required_texture_buffer{required_texture_buffer_}, branch_targets{branch_targets_},
      strict_fp_contraction{strict_fp_contraction_} {}

IR::U32 TranslatorVisitor::R(u32 reg) {
    return reg == 255U ? ir.Imm32(0U) : ir.GetReg(Gpr(reg));
}

void TranslatorVisitor::R(u32 reg, const IR::U32& value) {
    if (reg == 255U) {
        return;
    }
    if (active_guard) {
        const IR::U32 prev = ir.GetReg(Gpr(reg));
        ir.SetReg(Gpr(reg), IR::U32{ir.Select(*active_guard, value, prev)});
        return;
    }
    ir.SetReg(Gpr(reg), value);
}

IR::U32 TranslatorVisitor::UR(u32 reg) {
    return reg == 63U ? ir.Imm32(0U) : ir.GetReg(UniformReg(reg));
}

void TranslatorVisitor::UR(u32 reg, const IR::U32& value) {
    if (reg == 63U) {
        return;
    }
    if (active_guard) {
        const IR::U32 prev = ir.GetReg(UniformReg(reg));
        ir.SetReg(UniformReg(reg), IR::U32{ir.Select(*active_guard, value, prev)});
        return;
    }
    ir.SetReg(UniformReg(reg), value);
}

IR::F32 TranslatorVisitor::F(u32 reg) {
    return reg == 255U ? ir.Imm32(0.0f) : ir.BitCast<IR::F32>(R(reg));
}

void TranslatorVisitor::F(u32 reg, const IR::F32& value) {
    if (reg != 255U) {
        R(reg, ir.BitCast<IR::U32>(value));
    }
}

IR::U1 TranslatorVisitor::P(u32 pred4) {
    const u32 idx = pred4 & 7U;
    const bool negated = (pred4 & 8U) != 0;
    if (idx == 7U) {
        return ir.Imm1(!negated);
    }
    return ir.GetPred(ThreadPred(idx), negated);
}

IR::U1 TranslatorVisitor::UP(u32 pred4) {
    const u32 idx = pred4 & 7U;
    const bool negated = (pred4 & 8U) != 0;
    if (idx == 7U) {
        return ir.Imm1(!negated);
    }
    return ir.GetPred(UniformPred(idx), negated);
}

void TranslatorVisitor::SetP(u32 idx, const IR::U1& value) {
    if (idx >= 7U) {
        return;
    }
    if (active_guard) {
        const IR::U1 prev = ir.GetPred(ThreadPred(idx));
        ir.SetPred(ThreadPred(idx), IR::U1{ir.Select(*active_guard, value, prev)});
        return;
    }
    ir.SetPred(ThreadPred(idx), value);
}

void TranslatorVisitor::SetUP(u32 idx, const IR::U1& value) {
    if (idx >= 7U) {
        return;
    }
    if (active_guard) {
        const IR::U1 prev = ir.GetPred(UniformPred(idx));
        ir.SetPred(UniformPred(idx), IR::U1{ir.Select(*active_guard, value, prev)});
        return;
    }
    ir.SetPred(UniformPred(idx), value);
}

IR::U1 TranslatorVisitor::EvalGuard(const Instruction& insn) {
    const u32 opcode = Sm86::OpcodeBits(insn);
    const u32 pred_bits = Sm86::GuardPred(insn);
    return Pred(UsesUniformGuardPredicate(opcode), pred_bits);
}

u32 TranslatorVisitor::CbufBank(const Instruction& insn) const noexcept {
    return ConstantBank(insn);
}

IR::U32 TranslatorVisitor::MeshDriverOffset(u32 bank, u32 offset) {
    using namespace VideoCommon::Nvn;
    const auto direct = ir.Imm32(offset);
    if (bank != DriverBank || !env.IsNvnHleProgram() ||
        (env.ShaderStage() != Stage::Task && env.ShaderStage() != Stage::Mesh)) {
        return direct;
    }
    const bool first = offset == DriverMeshFirstOffset;
    if (!first && (offset < DriverMeshDimsOffset || offset >= DriverMeshDimsOffset + 12)) {
        return direct;
    }
    const u32 field = first ? 0 : static_cast<u32>(sizeof(u32)) + offset - DriverMeshDimsOffset;
    const auto mode = ir.GetCbuf(ir.Imm32(DriverBank), ir.Imm32(DriverMeshIndirectOffset));
    const auto indirect = first ? ir.INotEqual(mode, ir.Imm32(0))
                                : ir.IEqual(mode, ir.Imm32(3));
    const auto draw = ir.GetAttributeU32(IR::Attribute::DrawID);
    const auto relative = ir.IAdd(ir.Imm32(DriverMeshIndirectTable + field),
                                 ir.IMul(draw, ir.Imm32(DriverMeshIndirectStride)));
    return IR::U32{ir.Select(indirect, relative, direct)};
}

IR::U32 TranslatorVisitor::ReadCbuf32(const Instruction& insn) {
    const u32 bank = CbufBank(insn);
    const u32 offset = ConstantOffset(insn);
    if (Sm86::CbufCx(insn) || bank >= 18U || (offset % 4U) != 0U) {
        throw RuntimeError("Invalid native constant buffer address");
    }
    return ir.GetCbuf(ir.Imm32(bank), MeshDriverOffset(bank, offset));
}

IR::U32 TranslatorVisitor::AluSourceU32(const Instruction& insn, u32 which) {
    const Sm86::OpcodeInfo& info = Sm86::InfoOf(insn);
    if (which == 0U) {
        return Reg(info.is_uniform, Sm86::Ra(insn));
    }
    const Sm86::AluForm form = info.form != Sm86::AluForm::None
                                   ? info.form
                                   : static_cast<Sm86::AluForm>(Sm86::AluFormBits(insn));
    if (form == Sm86::AluForm::None) {
        throw RuntimeError("Invalid native ALU source form {}", Sm86::AluFormBits(insn));
    }
    const bool wide = which == 1U ? Sm86::IsWideBForm(form) : Sm86::IsWideCForm(form);
    if (wide) {
        if (form == Sm86::AluForm::UR || form == Sm86::AluForm::RU) {
            const u32 reg = Sm86::Rb(insn);
            if (reg > 63U) {
                throw RuntimeError("Invalid native uniform source register UR{}", reg);
            }
            return UR(reg);
        }
        if (form == Sm86::AluForm::IR || form == Sm86::AluForm::RI) {
            return ir.Imm32(Sm86::Imm32(insn));
        }
        return ReadCbuf32(insn);
    }
    const bool upper = which == 1U ? Sm86::IsWideCForm(form) : true;
    return Reg(info.is_uniform, upper ? Sm86::Rc(insn) : Sm86::Rb(insn));
}

IR::F32 TranslatorVisitor::ReadCbufF32(const Instruction& insn) {
    const u32 bank = CbufBank(insn);
    const u32 offset = ConstantOffset(insn);
    if (Sm86::CbufCx(insn) || bank >= 18U || (offset % 4U) != 0U) {
        throw RuntimeError("Invalid native constant buffer address");
    }
    return ir.GetFloatCbuf(ir.Imm32(bank), MeshDriverOffset(bank, offset));
}

IR::F32 TranslatorVisitor::AluSourceF32(const Instruction& insn, u32 which) {
    if (which == 0U) {
        return ir.FPAbsNeg(F(Sm86::Ra(insn)), Sm86::AAbs(insn) != 0U, Sm86::ANeg(insn) != 0U);
    }
    const Sm86::AluForm form = Sm86::InfoOf(insn).form != Sm86::AluForm::None
                                   ? Sm86::InfoOf(insn).form
                                   : static_cast<Sm86::AluForm>(Sm86::AluFormBits(insn));
    if (form == Sm86::AluForm::None) {
        throw RuntimeError("Invalid native ALU source form {}", Sm86::AluFormBits(insn));
    }
    const bool wide = which == 1U ? Sm86::IsWideBForm(form) : Sm86::IsWideCForm(form);
    if (wide) {
        if (form == Sm86::AluForm::UR || form == Sm86::AluForm::RU) {
            const u32 reg = Sm86::Rb(insn);
            if (reg > 63U) {
                throw RuntimeError("Invalid native uniform source register UR{}", reg);
            }
            return ir.FPAbsNeg(ir.BitCast<IR::F32>(UR(reg)), Sm86::Slot1Abs(insn) != 0U,
                               Sm86::Slot1Neg(insn) != 0U);
        }
        if (form == Sm86::AluForm::IR || form == Sm86::AluForm::RI) {
            return ir.Imm32(std::bit_cast<f32>(Sm86::Imm32(insn)));
        }
        return ir.FPAbsNeg(ReadCbufF32(insn), Sm86::Slot1Abs(insn) != 0U,
                           Sm86::Slot1Neg(insn) != 0U);
    }
    const bool upper = which == 1U ? Sm86::IsWideCForm(form) : true;
    const u32 reg = upper ? Sm86::Rc(insn) : Sm86::Rb(insn);
    const bool abs = (upper ? Sm86::Slot2Abs(insn) : Sm86::Slot1Abs(insn)) != 0U;
    const bool neg = (upper ? Sm86::Slot2Neg(insn) : Sm86::Slot1Neg(insn)) != 0U;
    return ir.FPAbsNeg(F(reg), abs, neg);
}

IR::F64 TranslatorVisitor::D(u32 reg) {
    const IR::U32 low = R(reg);
    const IR::U32 high = reg == 255U ? low : R(reg + 1U);
    return IR::F64{ir.PackDouble2x32(ir.CompositeConstruct(low, high))};
}

void TranslatorVisitor::D(u32 reg, const IR::F64& value) {
    if (reg == 255U) {
        return;
    }
    const IR::Value parts = ir.UnpackDouble2x32(value);
    R(reg, IR::U32{ir.CompositeExtract(parts, 0U)});
    R(reg + 1U, IR::U32{ir.CompositeExtract(parts, 1U)});
}

IR::F64 TranslatorVisitor::AluSourceF64(const Instruction& insn, u32 which) {
    if (which == 0U) {
        return IR::F64{
            ir.FPAbsNeg(D(Sm86::Ra(insn)), Sm86::AAbs(insn) != 0U, Sm86::ANeg(insn) != 0U)};
    }
    const Sm86::AluForm form = Sm86::InfoOf(insn).form;
    if (form != Sm86::AluForm::RR && form != Sm86::AluForm::RC && form != Sm86::AluForm::CR) {
        throw RuntimeError("Invalid native double source form {}", Sm86::AluFormBits(insn));
    }
    if (form == (which == 1U ? Sm86::AluForm::CR : Sm86::AluForm::RC)) {
        const u32 bank = CbufBank(insn);
        const u32 offset = ConstantOffset(insn);
        const IR::U32 low = ir.GetCbuf(ir.Imm32(bank), MeshDriverOffset(bank, offset));
        const IR::U32 high = ir.GetCbuf(ir.Imm32(bank), MeshDriverOffset(bank, offset + 4U));
        return IR::F64{ir.FPAbsNeg(ir.PackDouble2x32(ir.CompositeConstruct(low, high)),
                                   Sm86::Slot1Abs(insn) != 0U, Sm86::Slot1Neg(insn) != 0U)};
    }
    const bool upper = which == 2U || form == Sm86::AluForm::RC;
    return IR::F64{ir.FPAbsNeg(D(upper ? Sm86::Rc(insn) : Sm86::Rb(insn)),
                               (upper ? Sm86::Slot2Abs(insn) : Sm86::Slot1Abs(insn)) != 0U,
                               (upper ? Sm86::Slot2Neg(insn) : Sm86::Slot1Neg(insn)) != 0U)};
}

IR::FpControl TranslatorVisitor::MakeFpControl(u32 rnd_bits, bool ftz) const {
    static const bool env_strict = [] {
        const char* value = Common::Switch::Get("EDEN_NX2_STRICT_FP_CONTRACT");
        return value != nullptr && value[0] == '1';
    }();
    IR::FpRounding rounding = IR::FpRounding::RN;
    switch (rnd_bits & 3U) {
    case 0U:
        rounding = IR::FpRounding::RN;
        break;
    case 1U:
        rounding = IR::FpRounding::RM;
        break;
    case 2U:
        rounding = IR::FpRounding::RP;
        break;
    case 3U:
        rounding = IR::FpRounding::RZ;
        break;
    }
    const bool no_contract = strict_fp_contraction || (rnd_bits & 3U) != 0U || env_strict ||
                             Settings::GetDebugKnobAt(15);
    return IR::FpControl{
        .no_contraction = no_contract,
        .rounding = rounding,
        .fmz_mode = ftz ? IR::FmzMode::FTZ : IR::FmzMode::None,
    };
}

IR::Value TranslatorVisitor::TextureDescriptorHandle(u32 binding, u32 word_offset) {
    const u32 byte_offset = word_offset * 4U;
    if (binding == env.TextureBoundBuffer()) {
        return ir.Imm32(byte_offset);
    }
    return ir.GetCbuf(ir.Imm32(binding), ir.Imm32(byte_offset));
}

void TranslatorVisitor::EXIT() {
    if (env.ShaderStage() != Stage::Fragment) {
        return;
    }
    const ProgramHeader sph{env.SPH()};
    u32 src_reg{0U};
    for (u32 render_target = 0; render_target < 8U; ++render_target) {
        if (!sph.ps.HasOutputComponents(render_target)) {
            continue;
        }
        const std::array<bool, 4> mask{sph.ps.EnabledOutputComponents(render_target)};
        for (u32 component = 0; component < 4U; ++component) {
            if (!mask[component]) {
                ++src_reg;
                continue;
            }
            ir.SetFragColor(render_target, component, ir.BitCast<IR::F32>(R(src_reg)));
            ++src_reg;
        }
    }
    if (sph.ps.omap.sample_mask != 0) {
        ir.SetSampleMask(R(src_reg));
    }
    if (sph.ps.omap.depth != 0) {
        ir.SetFragDepth(ir.BitCast<IR::F32>(R(src_reg + 1U)));
    }
}

}
