// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "shader_recompiler/frontend/ampere/translate/impl/impl.h"

namespace Shader::Ampere {

void TranslatorVisitor::IMAD(const Instruction& insn) {
    const Sm86::OpcodeInfo& info = Sm86::InfoOf(insn);
    const bool is_uniform = info.is_uniform;
    const u32 zero_reg = is_uniform ? 63U : 255U;
    const u32 dest = Sm86::Rd(insn);
    const u32 a_reg = Sm86::Ra(insn);

    const bool extended = Sm86::XBit(insn) != 0U;
    const bool negate_c = (info.form == Sm86::AluForm::RU && Sm86::Slot1Neg(insn) != 0U) ||
                          (info.form != Sm86::AluForm::RU && Sm86::Slot2Neg(insn) != 0U);

    const IR::U32 a_val = AluSourceU32(insn, 0U);
    const IR::U32 b_val = AluSourceU32(insn, 1U);
    const IR::U32 c_val = AluSourceU32(insn, 2U);

    if (extended) {
        const u32 cin_bits = Sm86::PredS(insn);
        const IR::U32 cin =
            cin_bits == 7U
                ? ir.Imm32(1U)
                : (cin_bits == 15U
                       ? ir.Imm32(0U)
                       : IR::U32{ir.Select(Pred(is_uniform, cin_bits), ir.Imm32(1U), ir.Imm32(0U))});
        const IR::U32 adjusted_c = negate_c ? IR::U32{ir.BitwiseNot(c_val)} : c_val;
        const bool has_a = a_reg != zero_reg;
        const IR::U32 sum = has_a ? IR::U32{ir.IAdd(a_val, adjusted_c)} : adjusted_c;
        SetReg(is_uniform, dest, ir.IAdd(sum, cin));
        return;
    }

    const Sm86::AluForm form = info.form;
    const bool b_is_zero_reg =
        (form == Sm86::AluForm::RR && Sm86::Rb(insn) == zero_reg) ||
        (Sm86::IsWideCForm(form) && Sm86::Rc(insn) == zero_reg) ||
        (form == Sm86::AluForm::IR && Sm86::Imm32(insn) == 0U) ||
        (form == Sm86::AluForm::UR && Sm86::Rb(insn) == 63U);
    if (a_reg == zero_reg || b_is_zero_reg) {
        SetReg(is_uniform, dest, negate_c ? IR::U32{ir.INeg(c_val)} : c_val);
        return;
    }

    const bool c_is_zero_reg =
        ((form == Sm86::AluForm::RR || Sm86::IsWideBForm(form)) && Sm86::Rc(insn) == zero_reg) ||
        (form == Sm86::AluForm::RI && Sm86::Imm32(insn) == 0U) ||
        (form == Sm86::AluForm::RU && Sm86::Rb(insn) == 63U);

    const IR::U32 product = ir.IMul(a_val, b_val);
    if (c_is_zero_reg) {
        SetReg(is_uniform, dest, product);
    } else {
        SetReg(is_uniform, dest, negate_c ? ir.ISub(product, c_val) : ir.IAdd(product, c_val));
    }
}

void TranslatorVisitor::IMAD_WIDE(const Instruction& insn) {
    const Sm86::OpcodeInfo& info = Sm86::InfoOf(insn);
    const bool is_uniform = info.is_uniform;
    const bool wide = info.opcode != Sm86::Opcode::IMAD_HI_RR &&
                      info.opcode != Sm86::Opcode::IMAD_HI_IR &&
                      info.opcode != Sm86::Opcode::IMAD_HI_CR;
    const bool signed_product = !is_uniform && insn.Bits(73, 1) != 0U;
    const u32 zero_reg = is_uniform ? 63U : 255U;
    const u32 dest = Sm86::Rd(insn);
    const u32 carry_out = is_uniform ? 7U : Sm86::PredD(insn);

    const IR::U32 a = AluSourceU32(insn, 0U);
    const IR::U32 b = AluSourceU32(insn, 1U);

    const IR::U32 mask16 = ir.Imm32(0xffffU);
    const IR::U32 shift16 = ir.Imm32(16U);
    const IR::U32 a_lo = ir.BitwiseAnd(a, mask16);
    const IR::U32 a_hi = ir.ShiftRightLogical(a, shift16);
    const IR::U32 b_lo = ir.BitwiseAnd(b, mask16);
    const IR::U32 b_hi = ir.ShiftRightLogical(b, shift16);

    const IR::U32 ll = ir.IMul(a_lo, b_lo);
    const IR::U32 lh = ir.IMul(a_lo, b_hi);
    const IR::U32 hl = ir.IMul(a_hi, b_lo);
    const IR::U32 hh = ir.IMul(a_hi, b_hi);

    const IR::U32 mid = ir.IAdd(ir.ShiftRightLogical(ll, shift16),
                                ir.IAdd(ir.BitwiseAnd(lh, mask16), ir.BitwiseAnd(hl, mask16)));
    const IR::U32 prod_lo = ir.IMul(a, b);
    IR::U32 prod_hi =
        ir.IAdd(hh, ir.IAdd(ir.ShiftRightLogical(lh, shift16),
                            ir.IAdd(ir.ShiftRightLogical(hl, shift16),
                                    ir.ShiftRightLogical(mid, shift16))));
    if (signed_product) {
        const IR::U32 sign_a = ir.ShiftRightArithmetic(a, ir.Imm32(31U));
        const IR::U32 sign_b = ir.ShiftRightArithmetic(b, ir.Imm32(31U));
        const IR::U32 adj = ir.IAdd(ir.BitwiseAnd(sign_a, b), ir.BitwiseAnd(sign_b, a));
        prod_hi = ir.ISub(prod_hi, adj);
    }

    const bool rc_cbuf = info.form == Sm86::AluForm::RC;
    const u32 c_reg = rc_cbuf ? zero_reg : Sm86::Rc(insn);
    if (!wide && !rc_cbuf && c_reg == zero_reg && carry_out == 7U) {
        SetReg(is_uniform, dest, prod_hi);
        return;
    }

    IR::U32 c_lo;
    IR::U32 c_hi;
    if (rc_cbuf) {
        const IR::U32 bank = ir.Imm32(CbufBank(insn));
        const u32 off = ConstantOffset(insn);
        c_lo = ir.GetCbuf(bank, ir.Imm32(off));
        c_hi = ir.GetCbuf(bank, ir.Imm32(off + 4U));
    } else if (c_reg == zero_reg) {
        c_lo = ir.Imm32(0U);
        c_hi = ir.Imm32(0U);
    } else {
        c_lo = Reg(is_uniform, c_reg);
        c_hi = Reg(is_uniform, c_reg + 1U);
    }

    IR::U32 res_lo = prod_lo;
    IR::U32 res_hi = prod_hi;
    if (rc_cbuf || c_reg != zero_reg) {
        res_lo = ir.IAdd(prod_lo, c_lo);
        const IR::U1 lo_carry = ir.GetCarryFromOp(res_lo);
        const IR::U32 sum_hi = ir.IAdd(prod_hi, c_hi);
        const IR::U1 hi_carry_1 = ir.GetCarryFromOp(sum_hi);
        res_hi = ir.IAdd(sum_hi, IR::U32{ir.Select(lo_carry, ir.Imm32(1U), ir.Imm32(0U))});
        if (carry_out != 7U) {
            const IR::U1 hi_carry_2 = ir.GetCarryFromOp(res_hi);
            SetP(carry_out, ir.LogicalOr(hi_carry_1, hi_carry_2));
        }
    } else if (carry_out != 7U) {
        SetP(carry_out, ir.Imm1(false));
    }

    if (wide) {
        SetReg(is_uniform, dest, res_lo);
        SetReg(is_uniform, dest + 1U, res_hi);
    } else {
        SetReg(is_uniform, dest, res_hi);
    }
}

void TranslatorVisitor::IDP2A(const Instruction& insn) {
    const IR::U32 a = R(Sm86::Ra(insn));
    const IR::U32 b = R(Sm86::Rb(insn));
    const IR::U32 c = R(Sm86::Rc(insn));
    const IR::U32 a0 = ir.BitFieldExtract(a, ir.Imm32(0U), ir.Imm32(16U), false);
    const IR::U32 a1 = ir.BitFieldExtract(a, ir.Imm32(16U), ir.Imm32(16U), false);
    const IR::U32 b0 = ir.BitFieldExtract(b, ir.Imm32(0U), ir.Imm32(8U), false);
    const IR::U32 b1 = ir.BitFieldExtract(b, ir.Imm32(8U), ir.Imm32(8U), false);
    const IR::U32 dot = ir.IAdd(ir.IMul(a0, b0), ir.IMul(a1, b1));
    R(Sm86::Rd(insn), ir.IAdd(dot, c));
}

}
