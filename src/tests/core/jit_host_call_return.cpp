// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// Ported from https://github.com/zortos293/Lichii/commit/aab5393019554b39084a0936c585ad531d3196cb

#include <array>
#include <cstddef>
#include <string>
#include <unordered_map>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "dynarmic/tests/A64/testenv.h"
#include "dynarmic/interface/A64/a64.h"

using namespace Dynarmic;

namespace {

constexpr u32 Movz(u32 rd, u16 imm, u32 shift = 0) {
    return 0xD2800000 | (shift << 21) | (u32(imm) << 5) | rd;
}
constexpr u32 AddImm(u32 rd, u32 rn, u32 imm) {
    return 0x91000000 | ((imm & 0xFFF) << 10) | (rn << 5) | rd;
}
constexpr u32 SubImm(u32 rd, u32 rn, u32 imm) {
    return 0xD1000000 | ((imm & 0xFFF) << 10) | (rn << 5) | rd;
}
constexpr u32 SubsImm(u32 rd, u32 rn, u32 imm) {
    return 0xF1000000 | ((imm & 0xFFF) << 10) | (rn << 5) | rd;
}
constexpr u32 AddReg(u32 rd, u32 rn, u32 rm) {
    return 0x8B000000 | (rm << 16) | (rn << 5) | rd;
}
constexpr u32 AddRegLsr(u32 rd, u32 rn, u32 rm, u32 shift) {
    return 0x8B000000 | (1u << 22) | ((shift & 0x3F) << 10) | (rm << 16) | (rn << 5) | rd;
}
constexpr u32 EorReg(u32 rd, u32 rn, u32 rm) {
    return 0xCA000000 | (rm << 16) | (rn << 5) | rd;
}
constexpr u32 Madd(u32 rd, u32 rn, u32 rm, u32 ra) {
    return 0x9B000000 | (rm << 16) | (ra << 10) | (rn << 5) | rd;
}
constexpr u32 Ret(u32 rn = 30) {
    return 0xD65F0000 | (rn << 5);
}
constexpr u32 Br(u32 rn) {
    return 0xD61F0000 | (rn << 5);
}
constexpr u32 Blr(u32 rn) {
    return 0xD63F0000 | (rn << 5);
}
constexpr u32 MrsFpcr(u32 rt) {
    return 0xD53B4400 | rt;
}
constexpr u32 MsrFpcr(u32 rt) {
    return 0xD51B4400 | rt;
}
constexpr u32 StpFpLrPre = 0xA9BF7BFD;
constexpr u32 LdpFpLrPost = 0xA8C17BFD;
constexpr u32 Svc0 = 0xD4000001;

struct Asm {
    struct Fixup {
        size_t pos;
        std::string label;
        u32 kind;
        u32 rt;
    };

    std::vector<u32> code;
    std::unordered_map<std::string, size_t> labels;
    std::vector<Fixup> fixups;

    Asm& zero(u32 rd) {
        code.push_back(0xAA1F03E0 | rd);
        return *this;
    }
    Asm& movz(u32 rd, u16 imm, u32 shift = 0) {
        code.push_back(Movz(rd, imm, shift));
        return *this;
    }
    Asm& add(u32 rd, u32 rn, u32 rm) {
        code.push_back(AddReg(rd, rn, rm));
        return *this;
    }
    Asm& addImm(u32 rd, u32 rn, u32 imm) {
        code.push_back(AddImm(rd, rn, imm));
        return *this;
    }
    Asm& addLsr(u32 rd, u32 rn, u32 rm, u32 shift) {
        code.push_back(AddRegLsr(rd, rn, rm, shift));
        return *this;
    }
    Asm& subImm(u32 rd, u32 rn, u32 imm) {
        code.push_back(SubImm(rd, rn, imm));
        return *this;
    }
    Asm& subsImm(u32 rd, u32 rn, u32 imm) {
        code.push_back(SubsImm(rd, rn, imm));
        return *this;
    }
    Asm& eor(u32 rd, u32 rn, u32 rm) {
        code.push_back(EorReg(rd, rn, rm));
        return *this;
    }
    Asm& madd(u32 rd, u32 rn, u32 rm, u32 ra) {
        code.push_back(Madd(rd, rn, rm, ra));
        return *this;
    }
    Asm& ret(u32 rn = 30) {
        code.push_back(Ret(rn));
        return *this;
    }
    Asm& br(u32 rn) {
        code.push_back(Br(rn));
        return *this;
    }
    Asm& blr(u32 rn) {
        code.push_back(Blr(rn));
        return *this;
    }
    Asm& mrsFpcr(u32 rt) {
        code.push_back(MrsFpcr(rt));
        return *this;
    }
    Asm& msrFpcr(u32 rt) {
        code.push_back(MsrFpcr(rt));
        return *this;
    }
    Asm& stpFpLr() {
        code.push_back(StpFpLrPre);
        return *this;
    }
    Asm& ldpFpLr() {
        code.push_back(LdpFpLrPost);
        return *this;
    }
    Asm& svc0() {
        code.push_back(Svc0);
        return *this;
    }
    Asm& label(const std::string& name) {
        labels[name] = code.size();
        return *this;
    }
    Asm& b(const std::string& name) {
        fixups.push_back({code.size(), name, 0, 0});
        code.push_back(0x14000000);
        return *this;
    }
    Asm& bne(const std::string& name) {
        fixups.push_back({code.size(), name, 1, 0});
        code.push_back(0x54000001);
        return *this;
    }
    Asm& bl(const std::string& name) {
        fixups.push_back({code.size(), name, 2, 0});
        code.push_back(0x94000000);
        return *this;
    }
    Asm& cbz(u32 rt, const std::string& name) {
        fixups.push_back({code.size(), name, 3, rt});
        code.push_back(0xB4000000 | rt);
        return *this;
    }
    Asm& adr(u32 rd, const std::string& name) {
        fixups.push_back({code.size(), name, 4, rd});
        code.push_back(0x10000000 | rd);
        return *this;
    }

    std::vector<u32> finish() {
        for (const auto& fix : fixups) {
            const s64 target = static_cast<s64>(labels.at(fix.label));
            const s64 pc = static_cast<s64>(fix.pos);
            if (fix.kind == 4) {
                const s64 imm = (target - pc) * 4;
                const u32 immlo = static_cast<u32>(imm) & 3;
                const u32 immhi = (static_cast<u32>(imm) >> 2) & 0x7FFFF;
                code[fix.pos] = 0x10000000 | (immlo << 29) | (immhi << 5) | fix.rt;
                continue;
            }
            const s64 delta = target - pc;
            if (fix.kind == 3) {
                const u32 imm19 = static_cast<u32>(delta) & 0x7FFFF;
                code[fix.pos] = 0xB4000000 | (imm19 << 5) | fix.rt;
                continue;
            }
            if (fix.kind == 1) {
                const u32 imm19 = static_cast<u32>(delta) & 0x7FFFF;
                code[fix.pos] = 0x54000001 | (imm19 << 5);
                continue;
            }
            u32 base = 0x14000000;
            if (fix.kind == 2) {
                base = 0x94000000;
            }
            code[fix.pos] = base | (static_cast<u32>(delta) & 0x03FF'FFFF);
        }
        return code;
    }
};

class HaltOnSvcEnv final : public A64TestEnv {
public:
    A64::Jit* jit = nullptr;
    void CallSVC(std::uint32_t) override { jit->HaltExecution(); }
};

struct Result {
    std::array<u64, 31> regs;
    u64 sp;
    u32 fpcr;
    bool operator==(const Result&) const = default;
};

Result RunProgram(bool host_call_return, std::vector<u32> code) {
    HaltOnSvcEnv env;
    env.code_mem = std::move(code);

    A64::UserConfig config{};
    config.callbacks = &env;
    config.enable_cycle_counting = false;
    config.omit_block_frame = true;
    config.halt_check_on_back_edges = true;
    config.host_call_return = host_call_return;
    A64::Jit jit{config};
    env.jit = &jit;

    jit.SetPC(0);
    jit.SetSP(0x80000);
    for (int i = 0; i < 2; ++i) {
        jit.SetPC(0);
        jit.Run();
    }
    Result r{};
    for (size_t i = 0; i < 31; ++i) {
        r.regs[i] = jit.GetRegister(i);
    }
    r.sp = jit.GetSP();
    r.fpcr = jit.GetFpcr();
    return r;
}

Result RunBoth(std::vector<u32> code) {
    const Result off = RunProgram(false, code);
    const Result on = RunProgram(true, std::move(code));
    REQUIRE(on == off);
    return on;
}

void StopAtSvc(Asm& a) {
    a.svc0();
}

}

TEST_CASE("A64: host_call_return nested calls", "[a64][host_call_return]") {
    Asm a;
    a.zero(0).zero(1).movz(19, 1000);
    a.label("loop").bl("f1").subsImm(19, 19, 1).bne("loop");
    StopAtSvc(a);
    a.label("f1");
    a.stpFpLr().addImm(0, 0, 1).bl("f2").cbz(1, "skip").addImm(0, 0, 1000);
    a.label("skip").ldpFpLr().ret();
    a.label("f2").addImm(0, 0, 2).ret();
    const Result r = RunBoth(a.finish());
    REQUIRE(r.regs[0] == 3000);
    REQUIRE(r.sp == 0x80000);
}

TEST_CASE("A64: host_call_return returns elsewhere", "[a64][host_call_return]") {
    Asm a;
    a.zero(1).zero(2).zero(3).movz(19, 5000);
    a.label("loop");
    a.bl("skip_ret").addImm(1, 1, 100).addImm(2, 2, 1).bl("br_ret").addImm(3, 3, 1).subsImm(19, 19, 1).bne("loop");
    StopAtSvc(a);
    a.label("skip_ret").addImm(30, 30, 4).ret();
    a.label("br_ret").br(30);
    const Result r = RunBoth(a.finish());
    REQUIRE(r.regs[1] == 0);
    REQUIRE(r.regs[2] == 5000);
    REQUIRE(r.regs[3] == 5000);
}

TEST_CASE("A64: host_call_return deep recursion", "[a64][host_call_return]") {
    Asm a;
    a.movz(19, 3).zero(0);
    a.label("loop").movz(1, 2000).bl("rec").subsImm(19, 19, 1).bne("loop");
    StopAtSvc(a);
    a.label("rec").cbz(1, "base").stpFpLr().subImm(1, 1, 1).bl("rec").addImm(0, 0, 1).ldpFpLr();
    a.label("base").ret();
    const Result r = RunBoth(a.finish());
    REQUIRE(r.regs[0] == 6000);
    REQUIRE(r.sp == 0x80000);
}

TEST_CASE("A64: host_call_return indirect calls and FPCR changes", "[a64][host_call_return]") {
    Asm a;
    a.zero(0).zero(7).movz(5, 0x0100, 1).movz(19, 300).adr(9, "a").adr(10, "b");
    a.label("loop");
    a.blr(9).blr(10).mrsFpcr(6).addLsr(7, 7, 6, 24).subsImm(19, 19, 1).bne("loop");
    StopAtSvc(a);
    a.label("a").addImm(0, 0, 3).ret();
    a.label("b").mrsFpcr(6).eor(6, 6, 5).msrFpcr(6).ret();
    const Result r = RunBoth(a.finish());
    REQUIRE(r.regs[0] == 900);
    REQUIRE(r.regs[7] == 150);
}

TEST_CASE("A64: host_call_return spills", "[a64][host_call_return]") {
    Asm a;
    a.bl("outer");
    StopAtSvc(a);
    a.label("outer").stpFpLr().bl("inner").ldpFpLr().ret();
    a.label("inner");
    for (u32 i = 0; i < 28; ++i) {
        a.movz(i, static_cast<u16>(i * 7 + 1));
    }
    for (int round = 0; round < 3; ++round) {
        for (u32 i = 0; i < 28; ++i) {
            a.madd(i, i, (i + 5) % 28, (i + 11) % 28);
        }
    }
    a.ret();
    const Result r = RunBoth(a.finish());
    REQUIRE(r.sp == 0x80000);
}
