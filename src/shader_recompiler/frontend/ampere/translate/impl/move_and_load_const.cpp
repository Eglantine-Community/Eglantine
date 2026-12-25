// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <bit>

#include "shader_recompiler/exception.h"
#include "shader_recompiler/frontend/ampere/control_flow.h"
#include "shader_recompiler/frontend/ampere/translate/impl/impl.h"

namespace Shader::Ampere {
namespace {

template <typename WriteWordFn>
void EmitConstantLoad(IR::IREmitter& ir, const IR::U32& cbuf_idx, const IR::U32& cbuf_off,
                      u32 width, WriteWordFn&& write_word) {
    switch (width) {
    case 0:
        write_word(0U, IR::U32{ir.GetCbuf(cbuf_idx, cbuf_off, 8, false)});
        break;
    case 1:
        write_word(0U, IR::U32{ir.GetCbuf(cbuf_idx, cbuf_off, 8, true)});
        break;
    case 2:
        write_word(0U, IR::U32{ir.GetCbuf(cbuf_idx, cbuf_off, 16, false)});
        break;
    case 3:
        write_word(0U, IR::U32{ir.GetCbuf(cbuf_idx, cbuf_off, 16, true)});
        break;
    case 4:
        write_word(0U, IR::U32{ir.GetCbuf(cbuf_idx, cbuf_off, 32, false)});
        break;
    case 5: {
        const IR::Value vector{ir.GetCbuf(cbuf_idx, cbuf_off, 64, false)};
        write_word(0U, IR::U32{ir.CompositeExtract(vector, 0)});
        write_word(1U, IR::U32{ir.CompositeExtract(vector, 1)});
        break;
    }
    default:
        throw NotImplementedException("Ampere constant load width {}", width);
    }
}

[[nodiscard]] IR::U32 ReadSpecialRegister(IR::IREmitter& ir, u32 special) {
    switch (special) {
    case 0:
        return ir.LaneId();
    case 17:
        return ir.InvocationId();
    case 18:
        return ir.BitCast<IR::U32>(ir.YDirection());
    case 19:
        return IR::U32{ir.Select(ir.IsHelperInvocation(), ir.Imm32(-1), ir.Imm32(0))};
    case 29:
        return ir.InvocationInfo();
    case 30:
        return ir.SR_WScaleFactorXY();
    case 31:
        return ir.SR_WScaleFactorZ();
    case 32: {
        const IR::Value tid{ir.LocalInvocationId()};
        return ir.BitFieldInsert(
            ir.BitFieldInsert(IR::U32{ir.CompositeExtract(tid, 0)},
                              IR::U32{ir.CompositeExtract(tid, 1)}, ir.Imm32(16), ir.Imm32(8)),
            IR::U32{ir.CompositeExtract(tid, 2)}, ir.Imm32(26), ir.Imm32(6));
    }
    case 33:
        return ir.LocalInvocationIdX();
    case 34:
        return ir.LocalInvocationIdY();
    case 35:
        return ir.LocalInvocationIdZ();
    case 37:
        return ir.WorkgroupIdX();
    case 38:
        return ir.WorkgroupIdY();
    case 39:
        return ir.WorkgroupIdZ();
    case 56:
        return ir.SubgroupEqMask();
    case 57:
        return ir.SubgroupLtMask();
    case 58:
        return ir.SubgroupLeMask();
    case 59:
        return ir.SubgroupGtMask();
    case 60:
        return ir.SubgroupGeMask();
    case 132:
        return ir.Imm32(0x00010100U);
    default:
        throw NotImplementedException("Ampere special register {}", special);
    }
}

}

void TranslatorVisitor::MOV(const Instruction& insn) {
    const Sm86::OpcodeInfo& info = Sm86::InfoOf(insn);
    const u32 dest = Sm86::Rd(insn);
    const u32 lane_mask = insn.Bits(72, 4);
    if (info.opcode == Sm86::Opcode::MOV_RR && std::popcount(lane_mask) == 1 &&
        !insn.Bits(76, 16) && !insn.Bits(40, 24)) {
        const u32 target_lane = static_cast<u32>(std::countr_zero(lane_mask));
        const IR::U1 match{
            ir.IEqual(ir.BitwiseAnd(ir.LaneId(), ir.Imm32(3U)), ir.Imm32(target_lane))};
        const IR::U32 src{R(Sm86::Rb(insn))};
        R(dest, IR::U32{ir.Select(match, src, R(dest))});
        return;
    }
    R(dest, AluSourceU32(insn, 1U));
}

void TranslatorVisitor::UMOV(const Instruction& insn) {
    const Sm86::OpcodeInfo& info = Sm86::InfoOf(insn);
    const u32 dest = Sm86::Rd(insn);
    if (info.has_imm) {
        UR(dest, ir.Imm32(Sm86::Imm32(insn)));
    } else {
        UR(dest, UR(Sm86::Imm32(insn)));
    }
}

void TranslatorVisitor::LDC(const Instruction& insn) {
    const u32 dest = Sm86::Rd(insn);
    const u32 width = insn.Bits(73, 3);
    const u32 mode = insn.Bits(78, 2);
    const u32 bank = CbufBank(insn);
    const IR::U32 imm_bank{ir.Imm32(bank)};
    const IR::U32 address{
        Sm86::Ra(insn) == 255U && mode == 0U
            ? MeshDriverOffset(bank, ConstantOffset(insn))
            : IR::U32{ir.IAdd(R(Sm86::Ra(insn)), ir.Imm32(IndexedConstantOffset(insn)))}};

    IR::U32 index{imm_bank};
    IR::U32 offset{address};
    if (mode == 2U) {
        index = ir.IAdd(imm_bank, ir.BitFieldExtract(address, ir.Imm32(16U), ir.Imm32(16U)));
        offset = ir.BitFieldExtract(address, ir.Imm32(0U), ir.Imm32(16U));
    }
    EmitConstantLoad(ir, index, offset, width, [&](u32 component, const IR::U32& value) {
        R(dest + component, value);
    });
}

void TranslatorVisitor::ULDC(const Instruction& insn) {
    const u32 dest = Sm86::Rd(insn);
    const u32 width = insn.Bits(73, 3);
    const u32 bank = CbufBank(insn);
    const IR::U32 index{ir.Imm32(bank)};
    const IR::U32 offset{
        Sm86::OpcodeOf(insn) == Sm86::Opcode::ULDC_IDX && Sm86::Ra(insn) != 63U
            ? IR::U32{ir.IAdd(UR(Sm86::Ra(insn)), ir.Imm32(IndexedConstantOffset(insn)))}
            : MeshDriverOffset(bank, ConstantOffset(insn))};
    EmitConstantLoad(ir, index, offset, width, [&](u32 component, const IR::U32& value) {
        UR(dest + component, value);
    });
}

void TranslatorVisitor::S2R(const Instruction& insn) {
    R(Sm86::Rd(insn), ReadSpecialRegister(ir, Sm86::SpecialReg(insn)));
}

void TranslatorVisitor::S2UR(const Instruction& insn) {
    UR(Sm86::Rd(insn), ReadSpecialRegister(ir, Sm86::SpecialReg(insn)));
}

void TranslatorVisitor::CS2R(const Instruction& insn) {
    const u32 dest = Sm86::Rd(insn);
    const IR::U32 zero{ir.Imm32(0U)};
    R(dest, zero);
    R(dest + 1U, zero);
}

void TranslatorVisitor::LEPC(const Instruction& insn, u32 index) {
    const u32 dest = Sm86::Rd(insn);
    if (dest == 255U) {
        return;
    }
    const u64 address = options.native_code_address + u64{index} * sizeof(Instruction);
    R(dest, ir.Imm32(static_cast<u32>(address)));
    R(dest + 1U, ir.Imm32(static_cast<u32>(address >> 32)));
}

}
