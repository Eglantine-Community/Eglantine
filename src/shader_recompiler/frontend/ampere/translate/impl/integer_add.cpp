// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <array>
#include <optional>

#include "shader_recompiler/frontend/ampere/translate/impl/impl.h"

namespace Shader::Ampere {

void TranslatorVisitor::IADD3(const Instruction& insn) {
    const Sm86::OpcodeInfo& info = Sm86::InfoOf(insn);
    const bool is_uniform = info.is_uniform;
    const u32 zero_reg = is_uniform ? 63U : 255U;
    const u32 dest = Sm86::Rd(insn);
    const u32 a_reg = Sm86::Ra(insn);
    const u32 c_reg = Sm86::Rc(insn);

    const bool imm_b = info.has_imm;
    const IR::U32 a_val = Reg(is_uniform, a_reg);
    const IR::U32 b_val = AluSourceU32(insn, 1U);
    const IR::U32 c_val = Reg(is_uniform, c_reg);

    const bool extended = Sm86::XBit(insn) != 0U;
    const bool neg_a = Sm86::ANeg(insn) != 0U;
    const bool neg_b = !imm_b && Sm86::Slot1Neg(insn) != 0U;
    const bool neg_c = Sm86::Slot2Neg(insn) != 0U;
    const u32 out1 = Sm86::PredD(insn);
    const u32 out2 = Sm86::PredDN(insn);
    const u32 in1 = Sm86::Carry1(insn);
    const u32 in2 = Sm86::Carry0(insn);

    const bool b_is_wide = Sm86::IsWideBForm(info.form);

    if (!extended && out1 == 7U && out2 == 7U) {
        std::optional<IR::U32> pos;
        std::optional<IR::U32> neg;
        const auto add_signed = [&](const IR::U32& val, bool present, bool is_neg) {
            if (!present) {
                return;
            }
            if (is_neg) {
                neg = neg ? IR::U32{ir.IAdd(*neg, val)} : val;
            } else {
                pos = pos ? IR::U32{ir.IAdd(*pos, val)} : val;
            }
        };
        add_signed(a_val, a_reg != zero_reg, neg_a);
        add_signed(b_val, b_is_wide || Sm86::Rb(insn) != zero_reg, neg_b);
        add_signed(c_val, c_reg != zero_reg, neg_c);

        IR::U32 res = ir.Imm32(0U);
        if (pos && neg) {
            res = ir.ISub(*pos, *neg);
        } else if (pos) {
            res = *pos;
        } else if (neg) {
            res = ir.INeg(*neg);
        }
        SetReg(is_uniform, dest, res);
        return;
    }

    const bool need_carry = out1 != 7U || out2 != 7U;
    std::optional<IR::U32> sum;
    std::optional<IR::U1> single_carry;
    std::optional<IR::U32> carry_count;
    u32 add_ops = 0;

    const auto accumulate = [&](const IR::U32& term) {
        if (!sum) {
            sum = term;
            return;
        }
        const IR::U32 next_sum = ir.IAdd(*sum, term);
        ++add_ops;
        if (need_carry) {
            const IR::U1 carry = ir.GetCarryFromOp(next_sum);
            if (!single_carry) {
                single_carry = carry;
            } else {
                if (!carry_count) {
                    carry_count = IR::U32{ir.Select(*single_carry, ir.Imm32(1U), ir.Imm32(0U))};
                }
                carry_count =
                    ir.IAdd(*carry_count, IR::U32{ir.Select(carry, ir.Imm32(1U), ir.Imm32(0U))});
            }
        }
        sum = next_sum;
    };

    if (a_reg != zero_reg || neg_a) {
        accumulate(neg_a ? ir.BitwiseNot(a_val) : a_val);
    }
    const bool b_present = b_is_wide || Sm86::Rb(insn) != zero_reg || neg_b;
    if (b_present) {
        accumulate(neg_b ? ir.BitwiseNot(b_val) : b_val);
    }
    if (c_reg != zero_reg || neg_c) {
        accumulate(neg_c ? ir.BitwiseNot(c_val) : c_val);
    }
    if (extended) {
        for (const u32 cin : {in1, in2}) {
            if (cin == 15U) {
                continue;
            }
            const IR::U32 cin_u32 =
                cin == 7U ? ir.Imm32(1U)
                          : IR::U32{ir.Select(Pred(is_uniform, cin), ir.Imm32(1U), ir.Imm32(0U))};
            accumulate(cin_u32);
        }
    } else if (const u32 ones = u32{neg_a} + u32{neg_b} + u32{neg_c}; ones != 0U) {
        accumulate(ir.Imm32(ones));
    }

    const IR::U32 final_sum = sum.value_or(ir.Imm32(0U));
    IR::U1 res_out1 = ir.Imm1(false);
    IR::U1 res_out2 = ir.Imm1(false);
    if (need_carry) {
        if (add_ops == 0U) {
            res_out1 = ir.Imm1(false);
            res_out2 = ir.Imm1(false);
        } else if (add_ops == 1U) {
            res_out1 = *single_carry;
            res_out2 = ir.Imm1(false);
        } else {
            const IR::U32 total =
                carry_count.value_or(IR::U32{ir.Select(*single_carry, ir.Imm32(1U), ir.Imm32(0U))});
            if (out1 != 7U) {
                res_out1 = ir.IGreaterThanEqual(total, ir.Imm32(1U), false);
            }
            if (out2 != 7U) {
                res_out2 = ir.IGreaterThanEqual(total, ir.Imm32(2U), false);
            }
        }
    }

    SetReg(is_uniform, dest, final_sum);
    SetPred(is_uniform, out1, res_out1);
    SetPred(is_uniform, out2, res_out2);
}

void TranslatorVisitor::LEA(const Instruction& insn) {
    const Sm86::OpcodeInfo& info = Sm86::InfoOf(insn);
    const bool is_uniform = info.is_uniform;
    const u32 zero_reg = is_uniform ? 63U : 255U;
    const u32 dest = Sm86::Rd(insn);
    const u32 a_reg = Sm86::Ra(insn);
    const u32 c_reg = Sm86::Rc(insn);
    const u32 shift = insn.Bits(75, 5);
    const bool high_mode = insn.Bits(80, 1) != 0U;
    const bool sx32 = insn.Bits(73, 1) != 0U;
    const bool extended = Sm86::XBit(insn) != 0U;
    const bool imm_b = info.has_imm;
    const bool neg_b = !imm_b && Sm86::Slot1Neg(insn) != 0U;

    const IR::U32 a_val = Reg(is_uniform, a_reg);
    const bool b_is_zero =
        (imm_b && Sm86::Imm32(insn) == 0U) ||
        (info.form == Sm86::AluForm::RR && Sm86::Rb(insn) == zero_reg);
    const IR::U32 b_val = AluSourceU32(insn, 1U);

    if (high_mode) {
        IR::U32 high_word;
        if (shift == 0U) {
            if (c_reg == zero_reg) {
                high_word =
                    sx32 ? IR::U32{ir.ShiftRightArithmetic(a_val, ir.Imm32(31U))} : ir.Imm32(0U);
            } else {
                high_word = Reg(is_uniform, c_reg);
            }
        } else if (c_reg == zero_reg) {
            high_word = sx32 ? IR::U32{ir.ShiftRightArithmetic(a_val, ir.Imm32(32U - shift))}
                             : IR::U32{ir.ShiftRightLogical(a_val, ir.Imm32(32U - shift))};
        } else {
            const IR::U32 lo_part = ir.ShiftRightLogical(a_val, ir.Imm32(32U - shift));
            const IR::U32 hi_part = ir.ShiftLeftLogical(Reg(is_uniform, c_reg), ir.Imm32(shift));
            high_word = ir.BitwiseOr(hi_part, lo_part);
        }

        IR::U32 result =
            b_is_zero ? high_word
                      : (neg_b ? IR::U32{ir.ISub(high_word, b_val)} : IR::U32{ir.IAdd(high_word, b_val)});
        if (extended) {
            const u32 carry_pred = Sm86::PredS(insn);
            if (carry_pred != 15U) {
                const IR::U32 cin =
                    carry_pred == 7U
                        ? ir.Imm32(1U)
                        : IR::U32{ir.Select(Pred(is_uniform, carry_pred), ir.Imm32(1U), ir.Imm32(0U))};
                result = ir.IAdd(result, cin);
            }
        }
        SetReg(is_uniform, dest, result);
        return;
    }

    const IR::U32 scaled_a =
        shift == 0U ? a_val : IR::U32{ir.ShiftLeftLogical(a_val, ir.Imm32(shift))};
    const u32 carry_out = Sm86::PredD(insn);
    if (carry_out != 7U) {
        const IR::U32 result = ir.IAdd(scaled_a, b_val);
        SetPred(is_uniform, carry_out, ir.GetCarryFromOp(result));
        SetReg(is_uniform, dest, result);
        return;
    }
    const IR::U32 result =
        b_is_zero ? scaled_a
                  : (neg_b ? IR::U32{ir.ISub(scaled_a, b_val)} : IR::U32{ir.IAdd(scaled_a, b_val)});
    SetReg(is_uniform, dest, result);
}

void TranslatorVisitor::IABS(const Instruction& insn) {
    R(Sm86::Rd(insn), ir.IAbs(AluSourceU32(insn, 1U)));
}

void TranslatorVisitor::IMNMX(const Instruction& insn) {
    const u32 dest = Sm86::Rd(insn);
    const IR::U32 op_a = AluSourceU32(insn, 0U);
    const IR::U32 op_b = AluSourceU32(insn, 1U);
    const bool is_signed = insn.Bits(73, 1) != 0U;
    const IR::U32 min_v = is_signed ? ir.SMin(op_a, op_b) : ir.UMin(op_a, op_b);
    const IR::U32 max_v = is_signed ? ir.SMax(op_a, op_b) : ir.UMax(op_a, op_b);
    const u32 pred_bits = Sm86::PredS(insn);
    if (pred_bits == 7U) {
        R(dest, min_v);
    } else if (pred_bits == 15U) {
        R(dest, max_v);
    } else {
        R(dest, IR::U32{ir.Select(P(pred_bits), min_v, max_v)});
    }
}

}
