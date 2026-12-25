// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "shader_recompiler/frontend/ampere/translate/impl/impl.h"
#include "shader_recompiler/frontend/maxwell/translate/impl/common_funcs.h"

namespace Shader::Ampere {
namespace {

[[nodiscard]] IR::U32 SafeShiftLeft32(IR::IREmitter& ir, const IR::U32& base, const IR::U32& shift,
                                      bool wrap) {
    if (shift.IsImmediate()) {
        const u32 amount = wrap ? shift.U32() & 31U : shift.U32();
        return amount < 32U ? IR::U32{ir.ShiftLeftLogical(base, ir.Imm32(amount))} : ir.Imm32(0U);
    }
    if (wrap) {
        return ir.ShiftLeftLogical(base, ir.BitwiseAnd(shift, ir.Imm32(31U)));
    }
    const IR::U1 is_safe = ir.ILessThan(shift, ir.Imm32(32U), false);
    return IR::U32{ir.Select(is_safe, ir.ShiftLeftLogical(base, shift), ir.Imm32(0U))};
}

[[nodiscard]] IR::U32 SafeShiftRight32(IR::IREmitter& ir, const IR::U32& base, const IR::U32& shift,
                                       bool is_signed, bool wrap) {
    if (shift.IsImmediate() && (wrap || shift.U32() < 32U)) {
        const IR::U32 amount = ir.Imm32(wrap ? shift.U32() & 31U : shift.U32());
        return is_signed ? IR::U32{ir.ShiftRightArithmetic(base, amount)}
                         : IR::U32{ir.ShiftRightLogical(base, amount)};
    }
    const IR::U32 safe_shift = wrap ? ir.BitwiseAnd(shift, ir.Imm32(31U)) : shift;
    const IR::U32 shifted = is_signed ? IR::U32{ir.ShiftRightArithmetic(base, safe_shift)}
                                      : IR::U32{ir.ShiftRightLogical(base, safe_shift)};
    if (wrap) {
        return shifted;
    }
    const IR::U1 is_safe = ir.ILessThan(shift, ir.Imm32(32U), false);
    const IR::U32 clamped =
        is_signed ? IR::U32{ir.ShiftRightArithmetic(base, ir.Imm32(31U))} : ir.Imm32(0U);
    return IR::U32{ir.Select(is_safe, shifted, clamped)};
}

}

void TranslatorVisitor::LOP3(const Instruction& insn) {
    const Sm86::OpcodeInfo& info = Sm86::InfoOf(insn);
    const bool is_uniform = info.is_uniform;
    const u32 dest = Sm86::Rd(insn);
    const u32 lut = insn.Bits(72, 8);
    const u32 pred_target = Sm86::PredD(insn);

    const IR::U32 a = AluSourceU32(insn, 0U);
    const IR::U32 c = AluSourceU32(insn, 2U);
    const IR::U32 b = AluSourceU32(insn, 1U);

    const IR::U32 res = Maxwell::ApplyLUT(ir, a, b, c, lut);
    SetReg(is_uniform, dest, res);
    SetPred(is_uniform, pred_target, ir.INotEqual(res, ir.Imm32(0U)));
}

void TranslatorVisitor::SHF(const Instruction& insn) {
    const Sm86::OpcodeInfo& info = Sm86::InfoOf(insn);
    const bool is_uniform = info.is_uniform;
    const u32 zero_reg = is_uniform ? 63U : 255U;
    const u32 dest = Sm86::Rd(insn);

    const bool wrap = insn.Bits(75, 1) != 0U;
    if (info.form == Sm86::AluForm::RI) {
        const IR::U32 shift = Reg(is_uniform, Sm86::Rc(insn));
        SetReg(is_uniform, dest, SafeShiftLeft32(ir, ir.Imm32(Sm86::Imm32(insn)), shift, wrap));
        return;
    }

    const u32 low_reg = Sm86::Ra(insn);
    const u32 high_reg = Sm86::Rc(insn);
    const bool right = insn.Bits(76, 1) != 0U;
    const bool high_result = insn.Bits(80, 1) != 0U;
    const u32 data_type = insn.Bits(73, 2);
    const bool is_signed = data_type == 2U;

    const IR::U32 low_val = Reg(is_uniform, low_reg);
    const IR::U32 high_val = Reg(is_uniform, high_reg);
    const IR::U32 shift = AluSourceU32(insn, 1U);

    if (data_type == 3U && !high_result && high_reg == zero_reg) {
        SetReg(is_uniform, dest,
               right ? SafeShiftRight32(ir, low_val, shift, false, wrap)
                     : SafeShiftLeft32(ir, low_val, shift, wrap));
        return;
    }
    if ((data_type == 3U || is_signed) && high_result && right && low_reg == zero_reg) {
        SetReg(is_uniform, dest, SafeShiftRight32(ir, high_val, shift, is_signed, wrap));
        return;
    }
    if (!high_result && right && high_reg == zero_reg) {
        SetReg(is_uniform, dest, SafeShiftRight32(ir, low_val, shift, false, wrap));
        return;
    }

    const IR::U64 packed = ir.PackUint2x32(ir.CompositeConstruct(low_val, high_val));
    const IR::U32 max_shift = data_type == 3U ? ir.Imm32(32U) : ir.Imm32(63U);
    const IR::U32 safe_shift =
        wrap ? ir.BitwiseAnd(shift, ir.ISub(max_shift, ir.Imm32(1U))) : ir.UMin(shift, max_shift);
    const IR::U64 shifted = !right      ? ir.ShiftLeftLogical(packed, safe_shift)
                            : is_signed ? ir.ShiftRightArithmetic(packed, safe_shift)
                                        : ir.ShiftRightLogical(packed, safe_shift);
    const IR::Value unpacked = ir.UnpackUint2x32(shifted);
    SetReg(is_uniform, dest, IR::U32{ir.CompositeExtract(unpacked, high_result ? 1U : 0U)});
}

void TranslatorVisitor::SGXT(const Instruction& insn) {
    const Sm86::OpcodeInfo& info = Sm86::InfoOf(insn);
    const u32 dest = Sm86::Rd(insn);
    const u32 count = Sm86::Imm32(insn);
    const bool is_signed = insn.Bits(73, 1) != 0U;
    const IR::U32 src = R(Sm86::Ra(insn));
    if (info.form == Sm86::AluForm::RR) {
        const IR::U32 bits = ir.UMin(R(Sm86::Rb(insn)), ir.Imm32(32U));
        R(dest, ir.BitFieldExtract(src, ir.Imm32(0U), bits, is_signed));
        return;
    }
    if (count == 0U) {
        R(dest, ir.Imm32(0U));
    } else if (count >= 32U) {
        R(dest, src);
    } else {
        R(dest, ir.BitFieldExtract(src, ir.Imm32(0U), ir.Imm32(count), is_signed));
    }
}

void TranslatorVisitor::BMSK(const Instruction& insn) {
    const IR::U32 start = R(Sm86::Ra(insn));
    const IR::U32 width = R(Sm86::Rb(insn));
    const IR::U32 low_bits{ir.Select(
        ir.IGreaterThanEqual(width, ir.Imm32(32U), false), ir.Imm32(0xffffffffU),
        ir.ISub(ir.ShiftLeftLogical(ir.Imm32(1U), width), ir.Imm32(1U)))};
    R(Sm86::Rd(insn), IR::U32{ir.Select(ir.IGreaterThanEqual(start, ir.Imm32(32U), false),
                                        ir.Imm32(0U), ir.ShiftLeftLogical(low_bits, start))});
}

void TranslatorVisitor::PRMT(const Instruction& insn) {
    const bool is_uniform = Sm86::InfoOf(insn).is_uniform;
    const u32 dest = Sm86::Rd(insn);
    const IR::U32 a = Reg(is_uniform, Sm86::Ra(insn));
    const IR::U32 c = Reg(is_uniform, Sm86::Rc(insn));
    const u32 sel = Sm86::Imm32(insn) & 0xffffU;

    if (sel == 0x5410U) {
        SetReg(is_uniform, dest, ir.BitFieldInsert(a, c, ir.Imm32(16U), ir.Imm32(16U)));
        return;
    }
    if (sel == 0x5432U) {
        SetReg(is_uniform, dest,
               ir.BitFieldInsert(ir.ShiftRightLogical(a, ir.Imm32(16U)), c, ir.Imm32(16U),
                                 ir.Imm32(16U)));
        return;
    }
    if (sel == 0x7610U) {
        SetReg(is_uniform, dest, ir.BitFieldInsert(c, a, ir.Imm32(0U), ir.Imm32(16U)));
        return;
    }
    if (sel == 0x7632U) {
        SetReg(is_uniform, dest,
               ir.BitFieldInsert(c, ir.ShiftRightLogical(a, ir.Imm32(16U)), ir.Imm32(0U),
                                 ir.Imm32(16U)));
        return;
    }

    IR::U32 result = ir.Imm32(0U);
    for (u32 i = 0; i < 4U; ++i) {
        const u32 nib = (sel >> (i * 4U)) & 0xfU;
        const IR::U32 source = (nib & 4U) != 0 ? c : a;
        const u32 pos = (nib & 3U) * 8U;
        const IR::U32 byte_val =
            (nib & 8U) != 0
                ? ir.BitFieldExtract(source, ir.Imm32(pos + 7U), ir.Imm32(1U), true)
                : ir.BitFieldExtract(source, ir.Imm32(pos), ir.Imm32(8U), false);
        result = ir.BitFieldInsert(result, byte_val, ir.Imm32(i * 8U), ir.Imm32(8U));
    }
    SetReg(is_uniform, dest, result);
}

void TranslatorVisitor::FLO(const Instruction& insn) {
    const bool is_uniform = Sm86::InfoOf(insn).is_uniform;
    const u32 dest = Sm86::Rd(insn);
    IR::U32 src = AluSourceU32(insn, 1U);
    if (!is_uniform && Sm86::Slot1Neg(insn) != 0U) {
        src = ir.BitwiseNot(src);
    }
    const bool is_signed = !is_uniform && insn.Bits(73, 1) != 0U;
    IR::U32 res = is_signed ? ir.FindSMsb(src) : ir.FindUMsb(src);
    if (insn.Bits(74, 1) != 0U) {
        const IR::U1 not_found = ir.IEqual(res, ir.Imm32(-1));
        res = IR::U32{ir.Select(not_found, res, ir.BitwiseXor(res, ir.Imm32(31U)))};
    }
    SetReg(is_uniform, dest, res);
}

void TranslatorVisitor::POPC(const Instruction& insn) {
    const bool is_uniform = Sm86::InfoOf(insn).is_uniform;
    const u32 dest = Sm86::Rd(insn);
    IR::U32 src = AluSourceU32(insn, 1U);
    if (Sm86::Slot1Neg(insn) != 0U) {
        src = ir.BitwiseNot(src);
    }
    SetReg(is_uniform, dest, ir.BitCount(src));
}

void TranslatorVisitor::BREV(const Instruction& insn) {
    const bool is_uniform = Sm86::InfoOf(insn).is_uniform;
    SetReg(is_uniform, Sm86::Rd(insn), ir.BitReverse(AluSourceU32(insn, 1U)));
}

}
