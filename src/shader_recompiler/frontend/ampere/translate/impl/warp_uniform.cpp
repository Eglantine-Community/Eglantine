// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "shader_recompiler/frontend/ampere/translate/impl/impl.h"

namespace Shader::Ampere {

void TranslatorVisitor::VOTE(const Instruction& insn) {
    const bool is_uniform = Sm86::InfoOf(insn).is_uniform;
    const u32 dest = Sm86::Rd(insn);
    const u32 pred_target = Sm86::PredD(insn);
    const u32 mode = insn.Bits(72, 2);
    const IR::U1 pred = P(Sm86::PredS(insn));

    const IR::U1 vote_res = mode == 0U   ? ir.VoteAll(pred)
                            : mode == 1U ? ir.VoteAny(pred)
                                         : ir.VoteEqual(pred);
    const IR::U32 ballot = ir.SubgroupBallot(pred);
    SetPred(is_uniform, pred_target, vote_res);
    SetReg(is_uniform, dest, ballot);
}

void TranslatorVisitor::R2UR(const Instruction& insn) {
    const u32 dest = Sm86::Rd(insn);
    const u32 guard = Sm86::GuardPred(insn);
    const u32 pred_dest = Sm86::PredD(insn);
    if (guard == 15U || (dest == 63U && pred_dest == 7U)) {
        return;
    }
    const IR::U1 pred = P(guard);
    const IR::U32 ballot = ir.SubgroupBallot(pred);
    const IR::U32 lowest_bit = ir.BitwiseAnd(ballot, ir.INeg(ballot));
    const IR::U32 first_lane = ir.FindUMsb(lowest_bit);
    if (pred_dest != 7U) {
        SetP(pred_dest, ir.LogicalAnd(pred, ir.INotEqual(ir.LaneId(), first_lane)));
    }
    if (dest == 63U) {
        return;
    }
    const IR::U32 broadcast =
        ir.ShuffleIndex(R(Sm86::Ra(insn)), first_lane, ir.Imm32(31U), ir.Imm32(0U));
    if (guard == 7U) {
        UR(dest, broadcast);
    } else {
        UR(dest, IR::U32{ir.Select(ir.VoteAny(pred), broadcast, UR(dest))});
    }
}

void TranslatorVisitor::REDUX(const Instruction& insn) {
    const u32 dest = Sm86::Rd(insn);
    if (dest == 63U) {
        return;
    }
    const IR::U32 src = R(Sm86::Ra(insn));
    const u32 mode = insn.words[2] & ~0x200U;
    const bool is_max = mode == 0x14000U;
    const bool is_min = mode == 0x10000U;
    const bool is_signed = insn.Bits(73, 1) != 0U;
    const bool is_or = insn.words[2] == 0x4000U;
    const bool is_xor = insn.words[2] == 0x8000U;

    const IR::U32 ballot = ir.SubgroupBallot(ir.Imm1(true));
    const IR::U32 identity =
        is_min ? ir.Imm32(is_signed ? 0x7fffffffU : 0xffffffffU)
        : is_max ? ir.Imm32(is_signed ? 0x80000000U : 0U)
                 : ir.Imm32(0U);

    IR::U32 acc = identity;
    for (u32 lane = 0; lane < 32U; ++lane) {
        const IR::U32 shuffled =
            ir.ShuffleIndex(src, ir.Imm32(lane), ir.Imm32(31U), ir.Imm32(0U));
        const IR::U1 active = ir.INotEqual(ir.BitwiseAnd(ballot, ir.Imm32(1U << lane)), ir.Imm32(0U));
        const IR::U32 contrib{ir.Select(active, shuffled, identity)};
        if (is_min) {
            acc = is_signed ? ir.SMin(acc, contrib) : ir.UMin(acc, contrib);
        } else if (is_max) {
            acc = is_signed ? ir.SMax(acc, contrib) : ir.UMax(acc, contrib);
        } else if (is_or) {
            acc = ir.BitwiseOr(acc, contrib);
        } else if (is_xor) {
            acc = ir.BitwiseXor(acc, contrib);
        } else {
            acc = ir.IAdd(acc, contrib);
        }
    }
    UR(dest, acc);
}

}
