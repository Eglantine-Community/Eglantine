// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: Copyright 2021 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <array>
#include <bit>
#include <iterator>
#include <limits>
#include <string_view>
#include <utility>

#include "common/assert.h"
#include "common/common_types.h"
#include "shader_recompiler/frontend/maxwell/decode.h"

namespace Shader::Maxwell {
namespace {

constexpr unsigned PrefixBits = 16;
constexpr unsigned BlockBits = 8;
constexpr unsigned BlockSize = 1u << BlockBits;
constexpr unsigned NumBlocks = 1u << (PrefixBits - BlockBits);
constexpr u16 Invalid = std::numeric_limits<u16>::max();

struct Encoding {
    unsigned mask{};
    unsigned value{};
    u16 opcode{};
};

consteval Encoding MakeEncoding(std::string_view text, Opcode opcode) {
    if (static_cast<unsigned>(opcode) >= Invalid) {
        throw "Maxwell opcode does not fit in the decode table";
    }
    Encoding encoding{.opcode = static_cast<u16>(opcode)};
    unsigned bits = 0;
    for (const char ch : text) {
        if (ch == ' ') {
            continue;
        }
        if (++bits > PrefixBits || (ch != '0' && ch != '1' && ch != '-')) {
            throw "Maxwell opcode encoding must describe only the high 16 bits";
        }
        encoding.mask = (encoding.mask << 1) | (ch != '-' ? 1u : 0u);
        encoding.value = (encoding.value << 1) | (ch == '1' ? 1u : 0u);
    }
    if (bits != PrefixBits) {
        throw "Maxwell opcode encoding must describe all 16 prefix bits";
    }
    return encoding;
}

constexpr Encoding Encodings[] = {
#define INST(name, cute, encode) MakeEncoding(encode, Opcode::name),
#include "maxwell.inc"
#undef INST
};

using Block = std::array<u16, BlockSize>;

consteval Block MakeBlock(unsigned index) {
    constexpr unsigned LowMask = BlockSize - 1;
    const unsigned high = index << BlockBits;
    Block block;
    block.fill(Invalid);
    // Populate in reverse so overlapping masks keep the original first-match priority.
    for (auto enc = std::rbegin(Encodings); enc != std::rend(Encodings); ++enc) {
        if ((high & enc->mask) != (enc->value & ~LowMask)) {
            continue;
        }
        const unsigned wild = ~enc->mask & LowMask;
        const unsigned base = enc->value & LowMask;
        for (unsigned suffix = wild;; suffix = (suffix - 1) & wild) {
            block[base | suffix] = enc->opcode;
            if (suffix == 0) {
                break;
            }
        }
    }
    return block;
}

template <unsigned Index>
constexpr Block DecodeBlock = MakeBlock(Index);

template <unsigned... Index>
consteval auto MakeTable(std::integer_sequence<unsigned, Index...>) {
    return std::array{DecodeBlock<Index>...};
}

// The encodings have no operand-bit predicates, so one indexed load is enough. Build in
// independent constexpr blocks to bound per-evaluation work, then flatten for the hot path.
constexpr auto DecodeTable = std::bit_cast<std::array<u16, 1u << PrefixBits>>(
    MakeTable(std::make_integer_sequence<unsigned, NumBlocks>{}));

// Keep the logging machinery and its captured argument off the valid-instruction path.
YUZU_NO_INLINE Opcode InvalidInstruction(u64 insn) {
    ASSERT_MSG(false, "Invalid insn {:#016x}", insn);
    return Opcode::NOP;
}

} // namespace

Opcode Decode(u64 insn) {
    const auto prefix = static_cast<unsigned>(insn >> (64 - PrefixBits));
    const u16 opcode = DecodeTable[prefix];
    if (opcode == Invalid) {
        return InvalidInstruction(insn);
    }
    return static_cast<Opcode>(opcode);
}

} // namespace Shader::Maxwell
