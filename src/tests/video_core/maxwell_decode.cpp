// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <optional>
#include <string_view>

#include <catch2/catch_test_macros.hpp>

#include "shader_recompiler/frontend/maxwell/decode.h"

namespace {

using Shader::Maxwell::Opcode;

struct ReferenceEncoding {
    u64 mask{};
    u64 value{};
    Opcode opcode;
};

constexpr ReferenceEncoding MakeReferenceEncoding(std::string_view text, Opcode opcode) {
    ReferenceEncoding result{.opcode = opcode};
    u64 bit = 1ULL << 63;
    for (const char ch : text) {
        if (ch == ' ') {
            continue;
        }
        if (ch != '-') {
            result.mask |= bit;
        }
        if (ch == '1') {
            result.value |= bit;
        }
        bit >>= 1;
    }
    return result;
}

constexpr ReferenceEncoding ReferenceEncodings[] = {
#define INST(name, cute, encode) MakeReferenceEncoding(encode, Opcode::name),
#include "shader_recompiler/frontend/maxwell/maxwell.inc"
#undef INST
};

} // namespace

TEST_CASE("Maxwell decoding preserves first-match priority for every encoded prefix",
          "[shader_recompiler][maxwell_decode]") {
    constexpr u64 OperandMask = (1ULL << 48) - 1;
    for (u64 prefix = 0; prefix < (1ULL << 16); ++prefix) {
        const u64 insn = prefix << 48;
        std::optional<Opcode> reference;
        for (const auto& encoding : ReferenceEncodings) {
            if ((insn & encoding.mask) == encoding.value) {
                reference = encoding.opcode;
                break;
            }
        }
        // Invalid instructions trigger the project's soft assert; don't spam the test log.
        if (!reference) {
            continue;
        }
        CAPTURE(prefix);
        REQUIRE(Shader::Maxwell::Decode(insn) == *reference);
        REQUIRE(Shader::Maxwell::Decode(insn | OperandMask) == *reference);
        const u64 operands = (prefix * 0x9e3779b97f4a7c15ULL) & OperandMask;
        REQUIRE(Shader::Maxwell::Decode(insn | operands) == *reference);
    }
}
