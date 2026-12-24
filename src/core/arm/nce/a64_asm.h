// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <bit>
#include <cstddef>
#include <vector>

#include "common/assert.h"
#include "common/common_types.h"

namespace Core::NCE::A64 {

struct XReg {
    int code;
    constexpr int index() const {
        return code;
    }
};

struct WReg {
    int code;
};

struct QReg {
    int code;
};

struct SpReg {};

struct XRegSp {
    constexpr XRegSp(XReg reg) : code{reg.code} {}
    constexpr XRegSp(SpReg) : code{31} {}
    int code;
};

struct PreIndexed {};
struct PostIndexed {};

enum class SystemReg : u32 {
    NZCV = 0x5A10,
    FPCR = 0x5A20,
    FPSR = 0x5A21,
    TPIDR_EL0 = 0x5E82,
    TPIDRRO_EL0 = 0x5E83,
    CNTVCT_EL0 = 0x5F02,
};

struct Label {
    static constexpr std::ptrdiff_t Unbound = -1;
    struct Use {
        std::size_t word;
        u32 low_bit;
        u32 width;
    };
    std::ptrdiff_t position{Unbound};
    std::vector<Use> uses{};
};

template <typename Derived>
class Assembler {
public:
    void B(s64 offset) {
        Emit(0x14000000 | Field(offset, 4, 26));
    }
    void BL(Label& label) {
        Branch(0x94000000, label, 0, 26);
    }
    void CBZ(WReg rt, Label& label) {
        Branch(0x34000000 | R(rt.code), label, 5, 19);
    }
    void CBNZ(WReg rt, Label& label) {
        Branch(0x35000000 | R(rt.code), label, 5, 19);
    }
    void RET() {
        Emit(0xD65F03C0);
    }
    void CLREX() {
        Emit(0xD5033F5F);
    }

    void MRS(XReg rt, SystemReg reg) {
        Emit(0xD5300000 | (static_cast<u32>(reg) << 5) | R(rt.code));
    }
    void MSR(SystemReg reg, XReg rt) {
        Emit(0xD5100000 | (static_cast<u32>(reg) << 5) | R(rt.code));
    }

    void LDR(XReg rt, XRegSp rn, s64 offset) {
        Emit(0xF9400000 | Field(offset, 8, 12) << 10 | Rn(rn.code) | R(rt.code));
    }
    void STR(XReg rt, XRegSp rn, s64 offset) {
        Emit(0xF9000000 | Field(offset, 8, 12) << 10 | Rn(rn.code) | R(rt.code));
    }
    void LDR(WReg rt, XRegSp rn, s64 offset) {
        Emit(0xB9400000 | Field(offset, 4, 12) << 10 | Rn(rn.code) | R(rt.code));
    }
    void STR(WReg rt, XRegSp rn, s64 offset) {
        Emit(0xB9000000 | Field(offset, 4, 12) << 10 | Rn(rn.code) | R(rt.code));
    }
    void STR(XReg rt, XRegSp rn, PreIndexed, s64 offset) {
        Emit(0xF8000C00 | Field(offset, 1, 9) << 12 | Rn(rn.code) | R(rt.code));
    }
    void LDR(XReg rt, XRegSp rn, PostIndexed, s64 offset) {
        Emit(0xF8400400 | Field(offset, 1, 9) << 12 | Rn(rn.code) | R(rt.code));
    }
    void LDR(XReg rt, Label& label) {
        Branch(0x58000000 | R(rt.code), label, 5, 19);
    }

    void LDP(XReg a, XReg b, XRegSp rn, s64 offset) {
        Pair(0xA9400000, a.code, b.code, rn, offset, 8);
    }
    void STP(XReg a, XReg b, XRegSp rn, s64 offset) {
        Pair(0xA9000000, a.code, b.code, rn, offset, 8);
    }
    void STP(XReg a, XReg b, XRegSp rn, PreIndexed, s64 offset) {
        Pair(0xA9800000, a.code, b.code, rn, offset, 8);
    }
    void LDP(XReg a, XReg b, XRegSp rn, PostIndexed, s64 offset) {
        Pair(0xA8C00000, a.code, b.code, rn, offset, 8);
    }
    void LDP(QReg a, QReg b, XRegSp rn, s64 offset) {
        Pair(0xAD400000, a.code, b.code, rn, offset, 16);
    }
    void STP(QReg a, QReg b, XRegSp rn, s64 offset) {
        Pair(0xAD000000, a.code, b.code, rn, offset, 16);
    }

    void LDAXR(XReg rt, XReg rn) {
        Emit(0xC85FFC00 | Rn(rn.code) | R(rt.code));
    }
    void LDAXR(WReg rt, XReg rn) {
        Emit(0x885FFC00 | Rn(rn.code) | R(rt.code));
    }
    void STLXR(WReg status, XReg rt, XReg rn) {
        Emit(0xC800FC00 | R(status.code) << 16 | Rn(rn.code) | R(rt.code));
    }
    void STXR(WReg status, WReg rt, XReg rn) {
        Emit(0x88007C00 | R(status.code) << 16 | Rn(rn.code) | R(rt.code));
    }
    void STLR(WReg rt, XReg rn) {
        Emit(0x889FFC00 | Rn(rn.code) | R(rt.code));
    }

    void ADD(XReg rd, XRegSp rn, u64 imm) {
        AddImmediate(rd.code, rn.code, imm);
    }
    void MOV(SpReg, XReg rn) {
        AddImmediate(31, rn.code, 0);
    }
    void MOV(XReg rd, u64 imm) {
        MoveImmediate(0xD2800000, rd.code, imm);
    }
    void MOV(WReg rd, u32 imm) {
        MoveImmediate(0x52800000, rd.code, imm);
    }
    void ORR(XReg rd, XReg rn, u64 imm) {
        ASSERT(std::has_single_bit(imm));
        const u32 rotation = (64 - static_cast<u32>(std::countr_zero(imm))) & 63;
        Emit(0xB2400000 | rotation << 16 | Rn(rn.code) | R(rd.code));
    }
    void UMULH(XReg rd, XReg rn, XReg rm) {
        Emit(0x9BC07C00 | R(rm.code) << 16 | Rn(rn.code) | R(rd.code));
    }
    void MADD(XReg rd, XReg rn, XReg rm, XReg ra) {
        Emit(0x9B000000 | R(rm.code) << 16 | R(ra.code) << 10 | Rn(rn.code) | R(rd.code));
    }

    void dw(u32 value) {
        Emit(value);
    }
    void dx(u64 value) {
        Emit(static_cast<u32>(value));
        Emit(static_cast<u32>(value >> 32));
    }

    void l(Label& label) {
        ASSERT(label.position == Label::Unbound);
        label.position = Self().offset();
        for (const auto& use : label.uses) {
            const s64 distance = label.position - static_cast<std::ptrdiff_t>(use.word * 4);
            Self().Patch(use.word, Field(distance, 4, use.width) << use.low_bit);
        }
        label.uses.clear();
    }

private:
    static constexpr u32 R(int code) {
        return static_cast<u32>(code) & 31;
    }
    static constexpr u32 Rn(int code) {
        return R(code) << 5;
    }
    static u32 Field(s64 value, s64 scale, u32 width) {
        ASSERT(value % scale == 0);
        return static_cast<u32>(value / scale) & static_cast<u32>((u64{1} << width) - 1);
    }

    Derived& Self() {
        return static_cast<Derived&>(*this);
    }
    void Emit(u32 word) {
        Self().Append(word);
    }
    void Branch(u32 opcode, Label& label, u32 low_bit, u32 width) {
        const std::ptrdiff_t here = Self().offset();
        if (label.position == Label::Unbound) {
            label.uses.push_back({static_cast<std::size_t>(here / 4), low_bit, width});
            Emit(opcode);
        } else {
            Emit(opcode | Field(label.position - here, 4, width) << low_bit);
        }
    }
    void Pair(u32 opcode, int a, int b, XRegSp rn, s64 offset, s64 scale) {
        Emit(opcode | Field(offset, scale, 7) << 15 | R(b) << 10 | Rn(rn.code) | R(a));
    }
    void AddImmediate(int rd, int rn, u64 imm) {
        const bool shifted = imm >= 0x1000;
        ASSERT(!shifted || ((imm & 0xfff) == 0 && imm < 0x1000000));
        const u32 value = static_cast<u32>(shifted ? imm >> 12 : imm);
        Emit(0x91000000 | u32{shifted} << 22 | value << 10 | Rn(rn) | R(rd));
    }
    void MoveImmediate(u32 movz, int rd, u64 imm) {
        const u32 movk = movz | 0x20000000;
        bool first = true;
        for (u32 halfword = 0; halfword < 4; ++halfword) {
            const u32 part = static_cast<u32>(imm >> (16 * halfword)) & 0xffff;
            if (part == 0 && !(first && halfword == 3)) {
                continue;
            }
            Emit((first ? movz : movk) | halfword << 21 | part << 5 | R(rd));
            first = false;
        }
        if (first) {
            Emit(movz | R(rd));
        }
    }
};

class VectorCodeGenerator final : public Assembler<VectorCodeGenerator> {
public:
    explicit VectorCodeGenerator(std::vector<u32>& words_) : words{words_} {}

    std::ptrdiff_t offset() const {
        return static_cast<std::ptrdiff_t>(words.size() * 4);
    }
    void Append(u32 word) {
        words.push_back(word);
    }
    void Patch(std::size_t index, u32 bits) {
        words[index] |= bits;
    }

private:
    std::vector<u32>& words;
};

class CodeGenerator final : public Assembler<CodeGenerator> {
public:
    explicit CodeGenerator(u32* target) : base{target} {}

    std::ptrdiff_t offset() const {
        return static_cast<std::ptrdiff_t>(count * 4);
    }
    void Append(u32 word) {
        base[count++] = word;
    }
    void Patch(std::size_t index, u32 bits) {
        base[index] |= bits;
    }

private:
    u32* base;
    std::size_t count{};
};

namespace Registers {

#define A64_REG(n) inline constexpr XReg X##n{n}; inline constexpr WReg W##n{n};
A64_REG(0) A64_REG(1) A64_REG(2) A64_REG(3) A64_REG(8) A64_REG(19) A64_REG(20) A64_REG(21)
A64_REG(22) A64_REG(23) A64_REG(24) A64_REG(25) A64_REG(26) A64_REG(27) A64_REG(28) A64_REG(29)
A64_REG(30)
#undef A64_REG

inline constexpr QReg Q8{8}, Q9{9}, Q10{10}, Q11{11}, Q12{12}, Q13{13}, Q14{14}, Q15{15};
inline constexpr XReg XZR{31};
inline constexpr WReg WZR{31};
inline constexpr SpReg SP{};
inline constexpr PreIndexed PRE_INDEXED{};
inline constexpr PostIndexed POST_INDEXED{};

}

}
