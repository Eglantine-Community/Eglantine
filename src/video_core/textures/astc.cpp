// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: 2016 The University of North Carolina at Chapel Hill
// SPDX-License-Identifier: Apache-2.0

// Please send all BUG REPORTS to <pavel@cs.unc.edu>.
// <http://gamma.cs.unc.edu/FasTC/>

#include <algorithm>
#include <array>
#include <bit>
#include <cassert>
#include <cstring>
#include <limits>
#include <span>
#include <vector>

#include "common/alignment.h"
#include "common/common_types.h"
#include "common/swap.h"
#include <ranges>
#include "video_core/textures/astc.h"
#include "video_core/textures/decoders.h"
#include "video_core/textures/workers.h"

class InputBitStream {
public:
    explicit InputBitStream(std::span<const u8, 16> data) {
        std::memcpy(&low, data.data(), sizeof(low));
        std::memcpy(&high, data.data() + sizeof(low), sizeof(high));
        if constexpr (std::endian::native == std::endian::big) {
            low = Common::swap64(low);
            high = Common::swap64(high);
        }
    }

    size_t GetBitsRead() const {
        return cursor;
    }

    bool ReadBit() {
        return ReadBits(1) != 0;
    }

    u32 ReadBits(size_t count) {
        assert(count <= 32);
        return static_cast<u32>(ReadWideBits(count));
    }

    u64 ReadWideBits(size_t count) {
        assert(count < 64);
        const size_t width = (std::min)(count, limit - cursor);
        if (width == 0) {
            return 0;
        }
        u64 value;
        if (cursor >= 64) {
            value = high >> (cursor - 64);
        } else {
            value = low >> cursor;
            if (cursor + width > 64) {
                value |= high << (64 - cursor);
            }
        }
        cursor += width;
        return value & ((u64{1} << width) - 1);
    }

    template <size_t Count>
    u32 ReadBits() {
        return ReadBits(Count);
    }

    /// Carve out the endpoint payload. Reads past its end see zero, as in a padded copy.
    InputBitStream TakeBits(size_t count) {
        InputBitStream field = *this;
        cursor += (std::min)(count, limit - cursor);
        field.limit = cursor;
        return field;
    }

    InputBitStream ReversedPrefix(size_t count) const {
        const auto reverse = [](u64 word) {
            constexpr u64 one = 0x5555555555555555ULL;
            constexpr u64 two = 0x3333333333333333ULL;
            constexpr u64 four = 0x0f0f0f0f0f0f0f0fULL;
            word = ((word & one) << 1) | ((word >> 1) & one);
            word = ((word & two) << 2) | ((word >> 2) & two);
            word = ((word & four) << 4) | ((word >> 4) & four);
            return Common::swap64(word);
        };
        InputBitStream reversed = *this;
        reversed.low = reverse(high);
        reversed.high = reverse(low);
        reversed.cursor = 0;
        reversed.limit = count;
        return reversed;
    }

private:
    u64 low{};
    u64 high{};
    size_t cursor{};
    size_t limit{128};
};

template <typename IntType>
class Bits {
public:
    explicit constexpr Bits(const IntType& v) : m_Bits(v) {}

    Bits(const Bits&) = delete;
    Bits& operator=(const Bits&) = delete;

    constexpr u8 operator[](u32 bitPos) const {
        return static_cast<u8>((m_Bits >> bitPos) & 1);
    }

    constexpr IntType operator()(u32 start, u32 end) const {
        if (start == end) {
            return (*this)[start];
        } else if (start > end) {
            u32 t = start;
            start = end;
            end = t;
        }

        u64 mask = (1 << (end - start + 1)) - 1;
        return (m_Bits >> start) & static_cast<IntType>(mask);
    }

private:
    const IntType& m_Bits;
};

enum class IntegerEncoding { JustBits, Quint, Trit };

struct IntegerEncodedValue {
    constexpr IntegerEncodedValue() = default;

    constexpr IntegerEncodedValue(IntegerEncoding encoding_, u32 num_bits_)
        : encoding{encoding_}, num_bits{num_bits_} {}

    constexpr bool MatchesEncoding(const IntegerEncodedValue& other) const {
        return encoding == other.encoding && num_bits == other.num_bits;
    }

    // Returns the number of bits required to encode num_vals values.
    constexpr u32 GetBitLength(u32 num_vals) const {
        u32 total_bits = num_bits * num_vals;
        if (encoding == IntegerEncoding::Trit) {
            total_bits += (num_vals * 8 + 4) / 5;
        } else if (encoding == IntegerEncoding::Quint) {
            total_bits += (num_vals * 7 + 2) / 3;
        }
        return total_bits;
    }

    IntegerEncoding encoding{};
    u32 num_bits = 0;
    u32 bit_value = 0;
    union {
        u32 quint_value = 0;
        u32 trit_value;
    };
};

// Returns a new instance of this struct that corresponds to the
// can take no more than mav_value values
static constexpr IntegerEncodedValue CreateEncoding(u32 mav_value) {
    while (mav_value > 0) {
        u32 check = mav_value + 1;

        // Is mav_value a power of two?
        if (!(check & (check - 1))) {
            return IntegerEncodedValue(IntegerEncoding::JustBits, std::popcount(mav_value));
        }

        // Is mav_value of the type 3*2^n - 1?
        if ((check % 3 == 0) && !((check / 3) & ((check / 3) - 1))) {
            return IntegerEncodedValue(IntegerEncoding::Trit, std::popcount(check / 3 - 1));
        }

        // Is mav_value of the type 5*2^n - 1?
        if ((check % 5 == 0) && !((check / 5) & ((check / 5) - 1))) {
            return IntegerEncodedValue(IntegerEncoding::Quint, std::popcount(check / 5 - 1));
        }

        // Apparently it can't be represented with a bounded integer sequence...
        // just iterate.
        mav_value--;
    }
    return IntegerEncodedValue(IntegerEncoding::JustBits, 0);
}

static constexpr std::array<IntegerEncodedValue, 256> MakeEncodedValues() {
    std::array<IntegerEncodedValue, 256> encodings{};
    for (std::size_t i = 0; i < encodings.size(); ++i) {
        encodings[i] = CreateEncoding(static_cast<u32>(i));
    }
    return encodings;
}

static constexpr std::array<IntegerEncodedValue, 256> ASTC_ENCODINGS_VALUES = MakeEncodedValues();

static constexpr auto MakeEndpointRanges() {
    // Up to four partitions, eight endpoint values per partition, and 128 bits per block.
    std::array<std::array<u8, 129>, 33> ranges{};
    for (size_t count = 1; count < ranges.size(); ++count) {
        auto& budgets = ranges[count];
        for (size_t range = 1; range < ASTC_ENCODINGS_VALUES.size(); ++range) {
            const auto& encoding = ASTC_ENCODINGS_VALUES[range];
            if (!encoding.MatchesEncoding(ASTC_ENCODINGS_VALUES[range - 1])) {
                const u32 bits = encoding.GetBitLength(static_cast<u32>(count));
                if (bits < budgets.size()) {
                    budgets[bits] = static_cast<u8>(range);
                }
            }
        }
        for (size_t bits = 1; bits < budgets.size(); ++bits) {
            budgets[bits] = (std::max)(budgets[bits], budgets[bits - 1]);
        }
    }
    return ranges;
}

static constexpr auto ENDPOINT_RANGES = MakeEndpointRanges();

namespace Tegra::Texture::ASTC {
static constexpr std::array<u32, 5> DecodeTritDigits(u32 T) {
    std::array<u32, 5> t{};
    u32 C = 0;

    Bits<u32> Tb(T);
    if (Tb(2, 4) == 7) {
        C = (Tb(5, 7) << 2) | Tb(0, 1);
        t[4] = t[3] = 2;
    } else {
        C = Tb(0, 4);
        if (Tb(5, 6) == 3) {
            t[4] = 2;
            t[3] = Tb[7];
        } else {
            t[4] = Tb[7];
            t[3] = Tb(5, 6);
        }
    }

    Bits<u32> Cb(C);
    if (Cb(0, 1) == 3) {
        t[2] = 2;
        t[1] = Cb[4];
        t[0] = (Cb[3] << 1) | (Cb[2] & ~Cb[3]);
    } else if (Cb(2, 3) == 3) {
        t[2] = 2;
        t[1] = 2;
        t[0] = Cb(0, 1);
    } else {
        t[2] = Cb[4];
        t[1] = Cb(2, 3);
        t[0] = (Cb[1] << 1) | (Cb[0] & ~Cb[1]);
    }

    return t;
}

static constexpr std::array<u32, 3> DecodeQuintDigits(u32 Q) {
    std::array<u32, 3> q{};
    Bits<u32> Qb(Q);
    if (Qb(1, 2) == 3 && Qb(5, 6) == 0) {
        q[0] = q[1] = 4;
        q[2] = (Qb[0] << 2) | ((Qb[4] & ~Qb[0]) << 1) | (Qb[3] & ~Qb[0]);
    } else {
        u32 C = 0;
        if (Qb(1, 2) == 3) {
            q[2] = 4;
            C = (Qb(3, 4) << 3) | ((~Qb(5, 6) & 3) << 1) | Qb[0];
        } else {
            q[2] = Qb(5, 6);
            C = Qb(0, 4);
        }

        Bits<u32> Cb(C);
        if (Cb(0, 2) == 5) {
            q[1] = 4;
            q[0] = Cb(3, 4);
        } else {
            q[1] = Cb(3, 4);
            q[0] = Cb(0, 2);
        }
    }

    return q;
}

template <size_t CodeCount, typename Decode>
static constexpr auto MakeDigitTable(Decode decode) {
    std::array<decltype(decode(0)), CodeCount> table{};
    for (u32 code = 0; code < table.size(); ++code) {
        table[code] = decode(code);
    }
    return table;
}

static constexpr auto TRIT_DIGITS = MakeDigitTable<256>(DecodeTritDigits);
static constexpr auto QUINT_DIGITS = MakeDigitTable<128>(DecodeQuintDigits);

// The integer sequence interleaves the low bits of each symbol with a shared trit or quint code.
// Read the group at once, then put each decoded digit above its own low bits.
static std::array<u32, 5> ReadTritSymbols(InputBitStream& bits, u32 width, u32 mask) {
    const u64 group = bits.ReadWideBits(5 * width + 8);
    const std::array<u32, 5> starts{0, width + 2, 2 * width + 4, 3 * width + 5, 4 * width + 7};
    const u64 code = ((group >> width) & 3) | (((group >> (starts[1] + width)) & 3) << 2) |
                     (((group >> (starts[2] + width)) & 1) << 4) |
                     (((group >> (starts[3] + width)) & 3) << 5) |
                     (((group >> (starts[4] + width)) & 1) << 7);
    const auto& digits = TRIT_DIGITS[code];
    std::array<u32, 5> symbols;
    for (size_t i = 0; i < symbols.size(); ++i) {
        symbols[i] = (static_cast<u32>(group >> starts[i]) & mask) | (digits[i] << width);
    }
    return symbols;
}

static std::array<u32, 3> ReadQuintSymbols(InputBitStream& bits, u32 width, u32 mask) {
    const u64 group = bits.ReadWideBits(3 * width + 7);
    const std::array<u32, 3> starts{0, width + 3, 2 * width + 5};
    const u64 code = ((group >> width) & 7) | (((group >> (starts[1] + width)) & 3) << 3) |
                     (((group >> (starts[2] + width)) & 3) << 5);
    const auto& digits = QUINT_DIGITS[code];
    std::array<u32, 3> symbols;
    for (size_t i = 0; i < symbols.size(); ++i) {
        symbols[i] = (static_cast<u32>(group >> starts[i]) & mask) | (digits[i] << width);
    }
    return symbols;
}

template <auto ReadGroup, typename Store>
static void DecodeSymbolGroups(InputBitStream& bits, u32 width, u32 count, Store store) {
    const u32 mask = (1u << width) - 1;
    u32 index = 0;
    while (index < count) {
        const auto symbols = ReadGroup(bits, width, mask);
        const u32 used = (std::min)(count - index, static_cast<u32>(symbols.size()));
        for (u32 i = 0; i < used; ++i) {
            store(index++, symbols[i]);
        }
    }
}

template <typename Store>
static void DecodeSymbols(InputBitStream& bits, const IntegerEncodedValue& encoding, u32 count,
                          Store store) {
    switch (encoding.encoding) {
    case IntegerEncoding::Trit:
        DecodeSymbolGroups<ReadTritSymbols>(bits, encoding.num_bits, count, store);
        break;
    case IntegerEncoding::Quint:
        DecodeSymbolGroups<ReadQuintSymbols>(bits, encoding.num_bits, count, store);
        break;
    case IntegerEncoding::JustBits:
        for (u32 i = 0; i < count; ++i) {
            store(i, bits.ReadBits(encoding.num_bits));
        }
        break;
    }
}

static constexpr IntegerEncodedValue UnpackSymbol(IntegerEncodedValue encoding, u32 symbol) {
    encoding.bit_value = symbol & ((1u << encoding.num_bits) - 1);
    if (encoding.encoding == IntegerEncoding::Trit) {
        encoding.trit_value = symbol >> encoding.num_bits;
    } else if (encoding.encoding == IntegerEncoding::Quint) {
        encoding.quint_value = symbol >> encoding.num_bits;
    }
    return encoding;
}

static constexpr u32 SymbolCount(const IntegerEncodedValue& encoding) {
    switch (encoding.encoding) {
    case IntegerEncoding::Trit:
        return 3u << encoding.num_bits;
    case IntegerEncoding::Quint:
        return 5u << encoding.num_bits;
    case IntegerEncoding::JustBits:
        return 1u << encoding.num_bits;
    }
    return 0;
}

struct TexelWeightParams {
    u32 m_Width = 0;
    u32 m_Height = 0;
    bool m_bDualPlane = false;
    u32 m_MaxWeight = 0;
    bool m_bError = false;
    bool m_bVoidExtentLDR = false;
    bool m_bVoidExtentHDR = false;

    constexpr u32 GetPackedBitSize() const {
        // How many indices do we have?
        u32 nIdxs = m_Height * m_Width;
        if (m_bDualPlane) {
            nIdxs *= 2;
        }

        return ASTC_ENCODINGS_VALUES[m_MaxWeight].GetBitLength(nIdxs);
    }

    constexpr u32 GetNumWeightValues() const {
        u32 ret = m_Width * m_Height;
        if (m_bDualPlane) {
            ret *= 2;
        }
        return ret;
    }
};

static constexpr TexelWeightParams DecodeBlockMode(u16 modeBits) {
    TexelWeightParams params;

    // Does this match the void extent block mode?
    if ((modeBits & 0x01FF) == 0x1FC) {
        if (modeBits & 0x200) {
            params.m_bVoidExtentHDR = true;
        } else {
            params.m_bVoidExtentLDR = true;
        }

        // The decoder checks the two reserved bits against the original stream.

        return params;
    }

    // First check if the last four bits are zero
    if ((modeBits & 0xF) == 0) {
        params.m_bError = true;
        return params;
    }

    // If the last two bits are zero, then if bits
    // [6-8] are all ones, this is also reserved.
    if ((modeBits & 0x3) == 0 && (modeBits & 0x1C0) == 0x1C0) {
        params.m_bError = true;
        return params;
    }

    // Otherwise, there is no error... Figure out the layout
    // of the block mode. Layout is determined by a number
    // between 0 and 9 corresponding to table C.2.8 of the
    // ASTC spec.
    u32 layout = 0;

    if ((modeBits & 0x1) || (modeBits & 0x2)) {
        // layout is in [0-4]
        if (modeBits & 0x8) {
            // layout is in [2-4]
            if (modeBits & 0x4) {
                // layout is in [3-4]
                if (modeBits & 0x100) {
                    layout = 4;
                } else {
                    layout = 3;
                }
            } else {
                layout = 2;
            }
        } else {
            // layout is in [0-1]
            if (modeBits & 0x4) {
                layout = 1;
            } else {
                layout = 0;
            }
        }
    } else {
        // layout is in [5-9]
        if (modeBits & 0x100) {
            // layout is in [7-9]
            if (modeBits & 0x80) {
                // layout is in [7-8]
                assert((modeBits & 0x40) == 0U);
                if (modeBits & 0x20) {
                    layout = 8;
                } else {
                    layout = 7;
                }
            } else {
                layout = 9;
            }
        } else {
            // layout is in [5-6]
            if (modeBits & 0x80) {
                layout = 6;
            } else {
                layout = 5;
            }
        }
    }

    assert(layout < 10);

    // Determine R
    u32 R = !!(modeBits & 0x10);
    if (layout < 5) {
        R |= (modeBits & 0x3) << 1;
    } else {
        R |= (modeBits & 0xC) >> 1;
    }
    assert(2 <= R && R <= 7);

    // Determine width & height
    switch (layout) {
    case 0: {
        u32 A = (modeBits >> 5) & 0x3;
        u32 B = (modeBits >> 7) & 0x3;
        params.m_Width = B + 4;
        params.m_Height = A + 2;
        break;
    }

    case 1: {
        u32 A = (modeBits >> 5) & 0x3;
        u32 B = (modeBits >> 7) & 0x3;
        params.m_Width = B + 8;
        params.m_Height = A + 2;
        break;
    }

    case 2: {
        u32 A = (modeBits >> 5) & 0x3;
        u32 B = (modeBits >> 7) & 0x3;
        params.m_Width = A + 2;
        params.m_Height = B + 8;
        break;
    }

    case 3: {
        u32 A = (modeBits >> 5) & 0x3;
        u32 B = (modeBits >> 7) & 0x1;
        params.m_Width = A + 2;
        params.m_Height = B + 6;
        break;
    }

    case 4: {
        u32 A = (modeBits >> 5) & 0x3;
        u32 B = (modeBits >> 7) & 0x1;
        params.m_Width = B + 2;
        params.m_Height = A + 2;
        break;
    }

    case 5: {
        u32 A = (modeBits >> 5) & 0x3;
        params.m_Width = 12;
        params.m_Height = A + 2;
        break;
    }

    case 6: {
        u32 A = (modeBits >> 5) & 0x3;
        params.m_Width = A + 2;
        params.m_Height = 12;
        break;
    }

    case 7: {
        params.m_Width = 6;
        params.m_Height = 10;
        break;
    }

    case 8: {
        params.m_Width = 10;
        params.m_Height = 6;
        break;
    }

    case 9: {
        u32 A = (modeBits >> 5) & 0x3;
        u32 B = (modeBits >> 9) & 0x3;
        params.m_Width = A + 6;
        params.m_Height = B + 6;
        break;
    }

    default:
        assert(false && "Don't know this layout...");
        params.m_bError = true;
        break;
    }

    // Determine whether or not we're using dual planes
    // and/or high precision layouts.
    bool D = (layout != 9) && (modeBits & 0x400);
    bool H = (layout != 9) && (modeBits & 0x200);

    if (H) {
        const u32 maxWeights[6] = {9, 11, 15, 19, 23, 31};
        params.m_MaxWeight = maxWeights[R - 2];
    } else {
        const u32 maxWeights[6] = {1, 2, 3, 4, 5, 7};
        params.m_MaxWeight = maxWeights[R - 2];
    }

    params.m_bDualPlane = D;

    return params;
}

// Replicates low num_bits such that [(to_bit - 1):(to_bit - 1 - from_bit)]
// is the same as [(num_bits - 1):0] and repeats all the way down.
template <typename IntType>
static constexpr IntType Replicate(IntType val, u32 num_bits, u32 to_bit) {
    if (num_bits == 0 || to_bit == 0) {
        return 0;
    }
    const IntType v = val & static_cast<IntType>((1 << num_bits) - 1);
    IntType res = v;
    u32 reslen = num_bits;
    while (reslen < to_bit) {
        u32 comp = 0;
        if (num_bits > to_bit - reslen) {
            u32 newshift = to_bit - reslen;
            comp = num_bits - newshift;
            num_bits = newshift;
        }
        res = static_cast<IntType>(res << num_bits);
        res = static_cast<IntType>(res | (v >> comp));
        reslen += num_bits;
    }
    return res;
}

static constexpr std::size_t NumReplicateEntries(u32 num_bits) {
    return std::size_t(1) << num_bits;
}

template <typename IntType, u32 num_bits, u32 to_bit>
static constexpr auto MakeReplicateTable() {
    std::array<IntType, NumReplicateEntries(num_bits)> table{};
    for (IntType value = 0; value < static_cast<IntType>(std::size(table)); ++value) {
        table[value] = Replicate(value, num_bits, to_bit);
    }
    return table;
}

static constexpr auto REPLICATE_BYTE_TO_16_TABLE = MakeReplicateTable<u32, 8, 16>();
static constexpr u32 ReplicateByteTo16(std::size_t value) {
    return REPLICATE_BYTE_TO_16_TABLE[value];
}

static constexpr auto REPLICATE_BIT_TO_7_TABLE = MakeReplicateTable<u32, 1, 7>();
static constexpr u32 ReplicateBitTo7(std::size_t value) {
    return REPLICATE_BIT_TO_7_TABLE[value];
}

static constexpr auto REPLICATE_BIT_TO_9_TABLE = MakeReplicateTable<u32, 1, 9>();
static constexpr u32 ReplicateBitTo9(std::size_t value) {
    return REPLICATE_BIT_TO_9_TABLE[value];
}

static constexpr auto REPLICATE_1_BIT_TO_8_TABLE = MakeReplicateTable<u32, 1, 8>();
static constexpr auto REPLICATE_2_BIT_TO_8_TABLE = MakeReplicateTable<u32, 2, 8>();
static constexpr auto REPLICATE_3_BIT_TO_8_TABLE = MakeReplicateTable<u32, 3, 8>();
static constexpr auto REPLICATE_4_BIT_TO_8_TABLE = MakeReplicateTable<u32, 4, 8>();
static constexpr auto REPLICATE_5_BIT_TO_8_TABLE = MakeReplicateTable<u32, 5, 8>();
static constexpr auto REPLICATE_6_BIT_TO_8_TABLE = MakeReplicateTable<u32, 6, 8>();
static constexpr auto REPLICATE_7_BIT_TO_8_TABLE = MakeReplicateTable<u32, 7, 8>();
static constexpr auto REPLICATE_8_BIT_TO_8_TABLE = MakeReplicateTable<u32, 8, 8>();
/// Use a precompiled table with the most common usages, if it's not in the expected range, fallback
/// to the runtime implementation
static constexpr u32 FastReplicateTo8(u32 value, u32 num_bits) {
    switch (num_bits) {
    case 1:
        return REPLICATE_1_BIT_TO_8_TABLE[value];
    case 2:
        return REPLICATE_2_BIT_TO_8_TABLE[value];
    case 3:
        return REPLICATE_3_BIT_TO_8_TABLE[value];
    case 4:
        return REPLICATE_4_BIT_TO_8_TABLE[value];
    case 5:
        return REPLICATE_5_BIT_TO_8_TABLE[value];
    case 6:
        return REPLICATE_6_BIT_TO_8_TABLE[value];
    case 7:
        return REPLICATE_7_BIT_TO_8_TABLE[value];
    case 8:
        return REPLICATE_8_BIT_TO_8_TABLE[value];
    default:
        return Replicate(value, num_bits, 8);
    }
}

static constexpr auto REPLICATE_1_BIT_TO_6_TABLE = MakeReplicateTable<u32, 1, 6>();
static constexpr auto REPLICATE_2_BIT_TO_6_TABLE = MakeReplicateTable<u32, 2, 6>();
static constexpr auto REPLICATE_3_BIT_TO_6_TABLE = MakeReplicateTable<u32, 3, 6>();
static constexpr auto REPLICATE_4_BIT_TO_6_TABLE = MakeReplicateTable<u32, 4, 6>();
static constexpr auto REPLICATE_5_BIT_TO_6_TABLE = MakeReplicateTable<u32, 5, 6>();
static constexpr u32 FastReplicateTo6(u32 value, u32 num_bits) {
    switch (num_bits) {
    case 1:
        return REPLICATE_1_BIT_TO_6_TABLE[value];
    case 2:
        return REPLICATE_2_BIT_TO_6_TABLE[value];
    case 3:
        return REPLICATE_3_BIT_TO_6_TABLE[value];
    case 4:
        return REPLICATE_4_BIT_TO_6_TABLE[value];
    case 5:
        return REPLICATE_5_BIT_TO_6_TABLE[value];
    default:
        return Replicate(value, num_bits, 6);
    }
}

class Pixel {
protected:
    using ChannelType = s16;
    u8 m_BitDepth[4] = {8, 8, 8, 8};
    s16 color[4] = {};

public:
    Pixel() = default;
    Pixel(u32 a, u32 r, u32 g, u32 b, u32 bitDepth = 8)
        : m_BitDepth{u8(bitDepth), u8(bitDepth), u8(bitDepth), u8(bitDepth)},
          color{static_cast<ChannelType>(a), static_cast<ChannelType>(r),
                static_cast<ChannelType>(g), static_cast<ChannelType>(b)} {}

    // Changes the depth of each pixel. This scales the values to
    // the appropriate bit depth by either truncating the least
    // significant bits when going from larger to smaller bit depth
    // or by repeating the most significant bits when going from
    // smaller to larger bit depths.
    void ChangeBitDepth() {
        for (u32 i = 0; i < 4; i++) {
            Component(i) = ChangeBitDepth(Component(i), m_BitDepth[i]);
            m_BitDepth[i] = 8;
        }
    }

    template <typename IntType>
    static float ConvertChannelToFloat(IntType channel, u8 bitDepth) {
        float denominator = static_cast<float>((1 << bitDepth) - 1);
        return static_cast<float>(channel) / denominator;
    }

    // Changes the bit depth of a single component. See the comment
    // above for how we do this.
    static ChannelType ChangeBitDepth(Pixel::ChannelType val, u8 oldDepth) {
        assert(oldDepth <= 8);

        if (oldDepth == 8) {
            // Do nothing
            return val;
        } else if (oldDepth == 0) {
            return static_cast<ChannelType>((1 << 8) - 1);
        } else if (8 > oldDepth) {
            return static_cast<ChannelType>(FastReplicateTo8(static_cast<u32>(val), oldDepth));
        } else {
            // oldDepth > newDepth
            const u8 bitsWasted = static_cast<u8>(oldDepth - 8);
            u16 v = static_cast<u16>(val);
            v = static_cast<u16>((v + (1 << (bitsWasted - 1))) >> bitsWasted);
            v = ::std::min<u16>(::std::max<u16>(0, v), static_cast<u16>((1 << 8) - 1));
            return static_cast<u8>(v);
        }

        assert(false && "We shouldn't get here.");
        return 0;
    }

    const ChannelType& A() const {
        return color[0];
    }
    ChannelType& A() {
        return color[0];
    }
    const ChannelType& R() const {
        return color[1];
    }
    ChannelType& R() {
        return color[1];
    }
    const ChannelType& G() const {
        return color[2];
    }
    ChannelType& G() {
        return color[2];
    }
    const ChannelType& B() const {
        return color[3];
    }
    ChannelType& B() {
        return color[3];
    }
    const ChannelType& Component(u32 idx) const {
        return color[idx];
    }
    ChannelType& Component(u32 idx) {
        return color[idx];
    }

    void GetBitDepth(u8 (&outDepth)[4]) const {
        for (s32 i = 0; i < 4; i++) {
            outDepth[i] = m_BitDepth[i];
        }
    }

    // Take all of the components, transform them to their 8-bit variants,
    // and then pack each channel into an R8G8B8A8 32-bit integer. We assume
    // that the architecture is little-endian, so the alpha channel will end
    // up in the most-significant byte.
    u32 Pack() const {
        Pixel eightBit(*this);
        eightBit.ChangeBitDepth();

        u32 r = 0;
        r |= eightBit.A();
        r <<= 8;
        r |= eightBit.B();
        r <<= 8;
        r |= eightBit.G();
        r <<= 8;
        r |= eightBit.R();
        return r;
    }

    // Clamps the pixel to the range [0,255]
    void ClampByte() {
        for (u32 i = 0; i < 4; i++) {
            color[i] = (color[i] < 0) ? 0 : ((color[i] > 255) ? 255 : color[i]);
        }
    }

    void MakeOpaque() {
        A() = 255;
    }
};

static constexpr u32 UnquantizeEndpoint(const IntegerEncodedValue& val) {
    u32 bitlen = val.num_bits;
    u32 bitval = val.bit_value;

    assert(bitlen >= 1);

    u32 A = 0, B = 0, C = 0, D = 0;
    // A is just the lsb replicated 9 times.
    A = ReplicateBitTo9(bitval & 1);

    switch (val.encoding) {
    // Replicate bits
    case IntegerEncoding::JustBits:
        return FastReplicateTo8(bitval, bitlen);

    // Use algorithm in C.2.13
    case IntegerEncoding::Trit: {

        D = val.trit_value;

        switch (bitlen) {
        case 1: {
            C = 204;
        } break;

        case 2: {
            C = 93;
            // B = b000b0bb0
            u32 b = (bitval >> 1) & 1;
            B = (b << 8) | (b << 4) | (b << 2) | (b << 1);
        } break;

        case 3: {
            C = 44;
            // B = cb000cbcb
            u32 cb = (bitval >> 1) & 3;
            B = (cb << 7) | (cb << 2) | cb;
        } break;

        case 4: {
            C = 22;
            // B = dcb000dcb
            u32 dcb = (bitval >> 1) & 7;
            B = (dcb << 6) | dcb;
        } break;

        case 5: {
            C = 11;
            // B = edcb000ed
            u32 edcb = (bitval >> 1) & 0xF;
            B = (edcb << 5) | (edcb >> 2);
        } break;

        case 6: {
            C = 5;
            // B = fedcb000f
            u32 fedcb = (bitval >> 1) & 0x1F;
            B = (fedcb << 4) | (fedcb >> 4);
        } break;

        default:
            assert(false && "Unsupported trit encoding for color values!");
            break;
        } // switch(bitlen)
    }     // case IntegerEncoding::Trit
    break;

    case IntegerEncoding::Quint: {

        D = val.quint_value;

        switch (bitlen) {
        case 1: {
            C = 113;
        } break;

        case 2: {
            C = 54;
            // B = b0000bb00
            u32 b = (bitval >> 1) & 1;
            B = (b << 8) | (b << 3) | (b << 2);
        } break;

        case 3: {
            C = 26;
            // B = cb0000cbc
            u32 cb = (bitval >> 1) & 3;
            B = (cb << 7) | (cb << 1) | (cb >> 1);
        } break;

        case 4: {
            C = 13;
            // B = dcb0000dc
            u32 dcb = (bitval >> 1) & 7;
            B = (dcb << 6) | (dcb >> 1);
        } break;

        case 5: {
            C = 6;
            // B = edcb0000e
            u32 edcb = (bitval >> 1) & 0xF;
            B = (edcb << 5) | (edcb >> 3);
        } break;

        default:
            assert(false && "Unsupported quint encoding for color values!");
            break;
        } // switch(bitlen)
    }     // case IntegerEncoding::Quint
    break;
    } // switch(val.encoding)

    const u32 value = (D * C + B) ^ A;
    return (A & 0x80) | (value >> 2);
}

static constexpr size_t QuantizationRow(const IntegerEncodedValue& encoding) {
    return encoding.num_bits * 3 + static_cast<size_t>(encoding.encoding);
}

static constexpr auto MakeEndpointUnquantization() {
    // An encoding and bit width identify a row. Several requested endpoint ranges use the
    // same row, since bounded integer sequences have only a finite set of exact ranges.
    std::array<std::array<u8, 256>, 27> table{};
    IntegerEncodedValue previous;
    for (const auto& encoding : ASTC_ENCODINGS_VALUES) {
        if (encoding.num_bits == 0 || encoding.MatchesEncoding(previous)) {
            continue;
        }
        previous = encoding;
        auto& row = table[QuantizationRow(encoding)];
        for (u32 symbol = 0; symbol < SymbolCount(encoding); ++symbol) {
            const u32 value = UnquantizeEndpoint(UnpackSymbol(encoding, symbol));
            assert(value <= 255);
            row[symbol] = static_cast<u8>(value);
        }
    }
    return table;
}

static constexpr auto ENDPOINT_UNQUANTIZATION = MakeEndpointUnquantization();

static void DecodeColorValues(u32* out, InputBitStream color_stream, const u32* modes,
                              u32 nPartitions, u32 nBitsForColorData) {
    u32 count = 0;
    for (u32 i = 0; i < nPartitions; ++i) {
        count += ((modes[i] >> 2) + 1) << 1;
    }
    const auto& budgets = ENDPOINT_RANGES[count];
    const u32 range = nBitsForColorData < budgets.size() ? budgets[nBitsForColorData] : 255;
    const auto& encoding = ASTC_ENCODINGS_VALUES[range];
    assert(encoding.num_bits >= 1);
    const auto& row = ENDPOINT_UNQUANTIZATION[QuantizationRow(encoding)];
    DecodeSymbols(color_stream, encoding, count,
                  [&](u32 index, u32 symbol) { out[index] = row[symbol]; });
}

static constexpr u32 UnquantizeTexelWeight(const IntegerEncodedValue& val) {
    u32 bitval = val.bit_value;
    u32 bitlen = val.num_bits;

    u32 A = ReplicateBitTo7(bitval & 1);
    u32 B = 0, C = 0, D = 0;

    u32 result = 0;
    switch (val.encoding) {
    case IntegerEncoding::JustBits:
        result = FastReplicateTo6(bitval, bitlen);
        break;

    case IntegerEncoding::Trit: {
        D = val.trit_value;
        assert(D < 3);

        switch (bitlen) {
        case 0: {
            u32 results[3] = {0, 32, 63};
            result = results[D];
        } break;

        case 1: {
            C = 50;
        } break;

        case 2: {
            C = 23;
            u32 b = (bitval >> 1) & 1;
            B = (b << 6) | (b << 2) | b;
        } break;

        case 3: {
            C = 11;
            u32 cb = (bitval >> 1) & 3;
            B = (cb << 5) | cb;
        } break;

        default:
            assert(false && "Invalid trit encoding for texel weight");
            break;
        }
    } break;

    case IntegerEncoding::Quint: {
        D = val.quint_value;
        assert(D < 5);

        switch (bitlen) {
        case 0: {
            u32 results[5] = {0, 16, 32, 47, 63};
            result = results[D];
        } break;

        case 1: {
            C = 28;
        } break;

        case 2: {
            C = 13;
            u32 b = (bitval >> 1) & 1;
            B = (b << 6) | (b << 1);
        } break;

        default:
            assert(false && "Invalid quint encoding for texel weight");
            break;
        }
    } break;
    }

    if (val.encoding != IntegerEncoding::JustBits && bitlen > 0) {
        // Decode the value...
        result = D * C + B;
        result ^= A;
        result = (A & 0x20) | (result >> 2);
    }

    assert(result < 64);

    // Change from [0,63] to [0,64]
    if (result > 32) {
        result += 1;
    }

    return result;
}

static constexpr auto MakeWeightUnquantization() {
    // The block-mode table uses only quantized weight ranges up to 31.
    std::array<std::array<u8, 32>, 32> table{};
    for (u32 range = 0; range < table.size(); ++range) {
        const auto encoding = ASTC_ENCODINGS_VALUES[range];
        for (u32 symbol = 0; symbol < SymbolCount(encoding); ++symbol) {
            table[range][symbol] =
                static_cast<u8>(UnquantizeTexelWeight(UnpackSymbol(encoding, symbol)));
        }
    }
    return table;
}

static constexpr auto WEIGHT_UNQUANTIZATION = MakeWeightUnquantization();

// One extra zero sample supplies out-of-grid corners in the four-tap interpolation.
constexpr u32 ZERO_WEIGHT_INDEX = 64;

struct WeightGridPoint {
    std::array<u8, 4> indices;
    std::array<u8, 4> factors;

    u32 Infill(const u32* grid) const {
        const u32 sum = grid[indices[0]] * factors[0] + grid[indices[1]] * factors[1] +
                        grid[indices[2]] * factors[2] + grid[indices[3]] * factors[3];
        // The four factors sum to 16. Each 16-bit plane is at most 1032 before shifting.
        return ((sum + 0x00080008u) >> 4) & 0x007f007fu;
    }
};

constexpr u32 WeightGridScale(u32 block, u32 grid) {
    return ((1024 + block / 2) / (block - 1)) * (grid - 1);
}

constexpr WeightGridPoint MakeWeightGridPoint(u32 gs, u32 gt, u32 width, u32 area) {
    const u32 fs = gs & 15;
    const u32 ft = gt & 15;
    const u32 w11 = (fs * ft + 8) >> 4;
    const u32 base = (gs >> 4) + (gt >> 4) * width;
    const auto bounded_index = [area](u32 index) {
        return static_cast<u8>(index < area ? index : ZERO_WEIGHT_INDEX);
    };
    return {{bounded_index(base), bounded_index(base + 1), bounded_index(base + width),
             bounded_index(base + width + 1)},
            {static_cast<u8>(16 - fs - ft + w11), static_cast<u8>(fs - w11),
             static_cast<u8>(ft - w11), static_cast<u8>(w11)}};
}

template <u32 Size>
constexpr auto MakeSquareWeightGrids() {
    constexpr u32 pixels = Size * Size;
    std::array<WeightGridPoint, pixels * pixels> points{};
    for (u32 height = 1; height <= Size; ++height) {
        for (u32 width = 1; width <= Size; ++width) {
            const u32 start = ((height - 1) * Size + width - 1) * pixels;
            const u32 scale_x = WeightGridScale(Size, width);
            const u32 scale_y = WeightGridScale(Size, height);
            for (u32 y = 0; y < Size; ++y) {
                const u32 gt = (scale_y * y + 32) >> 6;
                for (u32 x = 0; x < Size; ++x) {
                    points[start + y * Size + x] =
                        MakeWeightGridPoint((scale_x * x + 32) >> 6, gt, width, width * height);
                }
            }
        }
    }
    return points;
}

static void DecodeTexelWeights(u32 out[144], InputBitStream& bits, const TexelWeightParams& params,
                               u32 block_width, u32 block_height) {
    const u32 width = params.m_Width;
    const u32 height = params.m_Height;
    const u32 area = width * height;
    const auto& table = WEIGHT_UNQUANTIZATION[params.m_MaxWeight];
    const auto& encoding = ASTC_ENCODINGS_VALUES[params.m_MaxWeight];
    u32 grid[ZERO_WEIGHT_INDEX + 1];
    grid[ZERO_WEIGHT_INDEX] = 0;
    if (params.m_bDualPlane) {
        DecodeSymbols(bits, encoding, area * 2, [&](u32 index, u32 symbol) {
            if ((index & 1) == 0) {
                grid[index / 2] = table[symbol];
            } else {
                grid[index / 2] |= static_cast<u32>(table[symbol]) << 16;
            }
        });
    } else {
        DecodeSymbols(bits, encoding, area,
                      [&](u32 index, u32 symbol) { grid[index] = table[symbol]; });
    }

    // The corner indices and factors only depend on the block and weight-grid geometry.
    static constexpr auto grids4 = MakeSquareWeightGrids<4>();
    static constexpr auto grids8 = MakeSquareWeightGrids<8>();
    const u32 pixels = block_width * block_height;
    if ((block_width == 4 && block_height == 4) || (block_width == 8 && block_height == 8)) {
        const u32 start = ((height - 1) * block_width + width - 1) * pixels;
        const WeightGridPoint* points = (block_width == 4 ? grids4.data() : grids8.data()) + start;
        for (u32 i = 0; i < pixels; ++i) {
            out[i] = points[i].Infill(grid);
        }
        return;
    }

    const u32 scale_x = WeightGridScale(block_width, width);
    const u32 scale_y = WeightGridScale(block_height, height);
    for (u32 y = 0; y < block_height; ++y) {
        const u32 gt = (scale_y * y + 32) >> 6;
        for (u32 x = 0; x < block_width; ++x) {
            const u32 index = y * block_width + x;
            const auto point = MakeWeightGridPoint((scale_x * x + 32) >> 6, gt, width, area);
            out[index] = point.Infill(grid);
        }
    }
}

// Transfers a bit as described in C.2.14
static inline void BitTransferSigned(int& a, int& b) {
    b >>= 1;
    b |= a & 0x80;
    a >>= 1;
    a &= 0x3F;
    if (a & 0x20)
        a -= 0x40;
}

// Adds more precision to the blue channel as described
// in C.2.14
static inline Pixel BlueContract(s32 a, s32 r, s32 g, s32 b) {
    return Pixel(static_cast<s16>(a), static_cast<s16>((r + b) >> 1),
                 static_cast<s16>((g + b) >> 1), static_cast<s16>(b));
}

// Partition selection functions as specified in
// C.2.21
static inline u32 hash52(u32 p) {
    p ^= p >> 15;
    p -= p << 17;
    p += p << 7;
    p += p << 4;
    p ^= p >> 5;
    p += p << 16;
    p ^= p >> 7;
    p ^= p >> 3;
    p ^= p << 6;
    p ^= p >> 17;
    return p;
}

struct PartitionSelector {
    PartitionSelector(u32 seed, u32 partitions, bool small_block) : count{partitions} {
        if (partitions == 1) {
            return;
        }
        seed += (partitions - 1) * 1024;
        const u32 hash = hash52(seed);
        const u32 primary_shift = (seed & 2) != 0 ? 4 : 5;
        const u32 partition_shift = partitions == 3 ? 6 : 5;
        const u32 x_shift = (seed & 1) != 0 ? primary_shift : partition_shift;
        const u32 y_shift = (seed & 1) != 0 ? partition_shift : primary_shift;
        for (u32 i = 0; i < partitions; ++i) {
            const u32 x_seed = (hash >> (i * 8)) & 15;
            const u32 y_seed = (hash >> (i * 8 + 4)) & 15;
            x_coefficient[i] = ((x_seed * x_seed) >> x_shift) << small_block;
            y_coefficient[i] = ((y_seed * y_seed) >> y_shift) << small_block;
            bias[i] = hash >> (14 - i * 4);
        }
    }

    u32 Select(u32 x, u32 y) const {
        if (count == 1) {
            return 0;
        }
        const auto score = [&](u32 i) {
            return (x_coefficient[i] * x + y_coefficient[i] * y + bias[i]) & 63;
        };
        const u32 a = score(0);
        const u32 b = score(1);
        const u32 c = score(2);
        const u32 d = score(3);
        if (a >= b && a >= c && a >= d) {
            return 0;
        }
        if (b >= c && b >= d) {
            return 1;
        }
        return c >= d ? 2 : 3;
    }

    u32 count;
    std::array<u32, 4> x_coefficient{};
    std::array<u32, 4> y_coefficient{};
    std::array<u32, 4> bias{};
};

static constexpr bool IsHDRColorEndpointMode(u32 cem) {
    switch (cem) {
    case 2:
    case 3:
    case 7:
    case 11:
    case 14:
    case 15:
        return true;
    default:
        return false;
    }
}

static constexpr s32 SignExtend(s32 value, u32 nbits) {
    const s32 sign_bit = 1 << (nbits - 1);
    return (value ^ sign_bit) - sign_bit;
}

struct HDREndpointRGB {
    s32 r0, g0, b0;
    s32 r1, g1, b1;
};

static void DecodeHDREndpointMode7(u32 v0, u32 v1, u32 v2, u32 v3, s32& r0, s32& g0, s32& b0,
                                    s32& r1, s32& g1, s32& b1) {
    const u32 modeval = ((v0 & 0xC0) >> 6) | ((v1 & 0x80) >> 5) | ((v2 & 0x80) >> 4);

    u32 majcomp;
    u32 mode;
    if ((modeval & 0xC) != 0xC) {
        majcomp = modeval >> 2;
        mode = modeval & 3;
    } else if (modeval != 0xF) {
        majcomp = modeval & 3;
        mode = 4;
    } else {
        majcomp = 0;
        mode = 5;
    }

    s32 red = static_cast<s32>(v0 & 0x3f);
    s32 green = static_cast<s32>(v1 & 0x1f);
    s32 blue = static_cast<s32>(v2 & 0x1f);
    s32 scale = static_cast<s32>(v3 & 0x1f);

    const u32 x0 = (v1 >> 6) & 1;
    const u32 x1 = (v1 >> 5) & 1;
    const u32 x2 = (v2 >> 6) & 1;
    const u32 x3 = (v2 >> 5) & 1;
    const u32 x4 = (v3 >> 7) & 1;
    const u32 x5 = (v3 >> 6) & 1;
    const u32 x6 = (v3 >> 5) & 1;

    const u32 ohm = 1u << mode;
    if (ohm & 0x30)
        green |= static_cast<s32>(x0 << 6);
    if (ohm & 0x3A)
        green |= static_cast<s32>(x1 << 5);
    if (ohm & 0x30)
        blue |= static_cast<s32>(x2 << 6);
    if (ohm & 0x3A)
        blue |= static_cast<s32>(x3 << 5);
    if (ohm & 0x3D)
        scale |= static_cast<s32>(x6 << 5);
    if (ohm & 0x2D)
        scale |= static_cast<s32>(x5 << 6);
    if (ohm & 0x04)
        scale |= static_cast<s32>(x4 << 7);
    if (ohm & 0x3B)
        red |= static_cast<s32>(x4 << 6);
    if (ohm & 0x04)
        red |= static_cast<s32>(x3 << 6);
    if (ohm & 0x10)
        red |= static_cast<s32>(x5 << 7);
    if (ohm & 0x0F)
        red |= static_cast<s32>(x2 << 7);
    if (ohm & 0x05)
        red |= static_cast<s32>(x1 << 8);
    if (ohm & 0x0A)
        red |= static_cast<s32>(x0 << 8);
    if (ohm & 0x05)
        red |= static_cast<s32>(x0 << 9);
    if (ohm & 0x02)
        red |= static_cast<s32>(x6 << 9);
    if (ohm & 0x01)
        red |= static_cast<s32>(x3 << 10);
    if (ohm & 0x02)
        red |= static_cast<s32>(x5 << 10);

    static constexpr int shamts[6] = {1, 1, 2, 3, 4, 5};
    const s32 shamt = shamts[mode];
    red <<= shamt;
    green <<= shamt;
    blue <<= shamt;
    scale <<= shamt;

    if (mode != 5) {
        green = red - green;
        blue = red - blue;
    }

    if (majcomp == 1)
        std::swap(red, green);
    if (majcomp == 2)
        std::swap(red, blue);

    r1 = std::clamp(red, 0, 0xFFF);
    g1 = std::clamp(green, 0, 0xFFF);
    b1 = std::clamp(blue, 0, 0xFFF);

    r0 = std::clamp(red - scale, 0, 0xFFF);
    g0 = std::clamp(green - scale, 0, 0xFFF);
    b0 = std::clamp(blue - scale, 0, 0xFFF);
}

static HDREndpointRGB DecodeHDREndpointMode11(u32 v0, u32 v1, u32 v2, u32 v3, u32 v4, u32 v5) {
    const u32 majcomp = ((v4 & 0x80) >> 7) | ((v5 & 0x80) >> 6);
    if (majcomp == 3) {
        HDREndpointRGB result;
        result.r0 = static_cast<s32>(v0 << 4);
        result.g0 = static_cast<s32>(v2 << 4);
        result.b0 = static_cast<s32>((v4 & 0x7f) << 5);
        result.r1 = static_cast<s32>(v1 << 4);
        result.g1 = static_cast<s32>(v3 << 4);
        result.b1 = static_cast<s32>((v5 & 0x7f) << 5);
        return result;
    }

    const u32 mode = ((v1 & 0x80) >> 7) | ((v2 & 0x80) >> 6) | ((v3 & 0x80) >> 5);
    s32 va = static_cast<s32>(v0 | ((v1 & 0x40) << 2));
    s32 vb0 = static_cast<s32>(v2 & 0x3f);
    s32 vb1 = static_cast<s32>(v3 & 0x3f);
    s32 vc = static_cast<s32>(v1 & 0x3f);
    s32 vd0 = static_cast<s32>(v4 & 0x7f);
    s32 vd1 = static_cast<s32>(v5 & 0x7f);

    static constexpr int dbitstab[8] = {7, 6, 7, 6, 5, 6, 5, 6};
    vd0 = SignExtend(vd0, dbitstab[mode]);
    vd1 = SignExtend(vd1, dbitstab[mode]);

    const u32 x0 = (v2 >> 6) & 1;
    const u32 x1 = (v3 >> 6) & 1;
    const u32 x2 = (v4 >> 6) & 1;
    const u32 x3 = (v5 >> 6) & 1;
    const u32 x4 = (v4 >> 5) & 1;
    const u32 x5 = (v5 >> 5) & 1;

    const u32 ohm = 1u << mode;
    if (ohm & 0xA4)
        va |= static_cast<s32>(x0 << 9);
    if (ohm & 0x08)
        va |= static_cast<s32>(x2 << 9);
    if (ohm & 0x50)
        va |= static_cast<s32>(x4 << 9);
    if (ohm & 0x50)
        va |= static_cast<s32>(x5 << 10);
    if (ohm & 0xA0)
        va |= static_cast<s32>(x1 << 10);
    if (ohm & 0xC0)
        va |= static_cast<s32>(x2 << 11);
    if (ohm & 0x04)
        vc |= static_cast<s32>(x1 << 6);
    if (ohm & 0xE8)
        vc |= static_cast<s32>(x3 << 6);
    if (ohm & 0x20)
        vc |= static_cast<s32>(x2 << 7);
    if (ohm & 0x5B)
        vb0 |= static_cast<s32>(x0 << 6);
    if (ohm & 0x5B)
        vb1 |= static_cast<s32>(x1 << 6);
    if (ohm & 0x12)
        vb0 |= static_cast<s32>(x2 << 7);
    if (ohm & 0x12)
        vb1 |= static_cast<s32>(x3 << 7);

    const s32 shamt = (static_cast<s32>(mode) >> 1) ^ 3;
    va <<= shamt;
    vb0 <<= shamt;
    vb1 <<= shamt;
    vc <<= shamt;
    vd0 <<= shamt;
    vd1 <<= shamt;

    HDREndpointRGB result;
    result.r1 = std::clamp(va, 0, 0xFFF);
    result.g1 = std::clamp(va - vb0, 0, 0xFFF);
    result.b1 = std::clamp(va - vb1, 0, 0xFFF);

    result.r0 = std::clamp(va - vc, 0, 0xFFF);
    result.g0 = std::clamp(va - vb0 - vc - vd0, 0, 0xFFF);
    result.b0 = std::clamp(va - vb1 - vc - vd1, 0, 0xFFF);

    if (majcomp == 1) {
        std::swap(result.r0, result.g0);
        std::swap(result.r1, result.g1);
    } else if (majcomp == 2) {
        std::swap(result.r0, result.b0);
        std::swap(result.r1, result.b1);
    }
    return result;
}

// Section C.2.14
static void ComputeEndpoints(Pixel& ep1, Pixel& ep2, const u32*& colorValues,
                             u32 colorEndpointMode) {
#define READ_UINT_VALUES(N)                                                                        \
    u32 v[N];                                                                                      \
    for (u32 i = 0; i < N; i++) {                                                                  \
        v[i] = *(colorValues++);                                                                   \
    }

#define READ_INT_VALUES(N)                                                                         \
    s32 v[N];                                                                                      \
    for (u32 i = 0; i < N; i++) {                                                                  \
        v[i] = static_cast<int>(*(colorValues++));                                                 \
    }

    switch (colorEndpointMode) {
    case 0: {
        READ_UINT_VALUES(2)
        ep1 = Pixel(0xFF, v[0], v[0], v[0]);
        ep2 = Pixel(0xFF, v[1], v[1], v[1]);
    } break;

    case 1: {
        READ_UINT_VALUES(2)
        u32 L0 = (v[0] >> 2) | (v[1] & 0xC0);
        u32 L1 = (std::min)(L0 + (v[1] & 0x3F), 0xFFU);
        ep1 = Pixel(0xFF, L0, L0, L0);
        ep2 = Pixel(0xFF, L1, L1, L1);
    } break;

    case 4: {
        READ_UINT_VALUES(4)
        ep1 = Pixel(v[2], v[0], v[0], v[0]);
        ep2 = Pixel(v[3], v[1], v[1], v[1]);
    } break;

    case 5: {
        READ_INT_VALUES(4)
        BitTransferSigned(v[1], v[0]);
        BitTransferSigned(v[3], v[2]);
        ep1 = Pixel(v[2], v[0], v[0], v[0]);
        ep2 = Pixel(v[2] + v[3], v[0] + v[1], v[0] + v[1], v[0] + v[1]);
        ep1.ClampByte();
        ep2.ClampByte();
    } break;

    case 6: {
        READ_UINT_VALUES(4)
        ep1 = Pixel(0xFF, v[0] * v[3] >> 8, v[1] * v[3] >> 8, v[2] * v[3] >> 8);
        ep2 = Pixel(0xFF, v[0], v[1], v[2]);
    } break;

    case 8: {
        READ_UINT_VALUES(6)
        if (v[1] + v[3] + v[5] >= v[0] + v[2] + v[4]) {
            ep1 = Pixel(0xFF, v[0], v[2], v[4]);
            ep2 = Pixel(0xFF, v[1], v[3], v[5]);
        } else {
            ep1 = BlueContract(0xFF, v[1], v[3], v[5]);
            ep2 = BlueContract(0xFF, v[0], v[2], v[4]);
        }
    } break;

    case 9: {
        READ_INT_VALUES(6)
        BitTransferSigned(v[1], v[0]);
        BitTransferSigned(v[3], v[2]);
        BitTransferSigned(v[5], v[4]);
        if (v[1] + v[3] + v[5] >= 0) {
            ep1 = Pixel(0xFF, v[0], v[2], v[4]);
            ep2 = Pixel(0xFF, v[0] + v[1], v[2] + v[3], v[4] + v[5]);
        } else {
            ep1 = BlueContract(0xFF, v[0] + v[1], v[2] + v[3], v[4] + v[5]);
            ep2 = BlueContract(0xFF, v[0], v[2], v[4]);
        }
        ep1.ClampByte();
        ep2.ClampByte();
    } break;

    case 10: {
        READ_UINT_VALUES(6)
        ep1 = Pixel(v[4], v[0] * v[3] >> 8, v[1] * v[3] >> 8, v[2] * v[3] >> 8);
        ep2 = Pixel(v[5], v[0], v[1], v[2]);
    } break;

    case 12: {
        READ_UINT_VALUES(8)
        if (v[1] + v[3] + v[5] >= v[0] + v[2] + v[4]) {
            ep1 = Pixel(v[6], v[0], v[2], v[4]);
            ep2 = Pixel(v[7], v[1], v[3], v[5]);
        } else {
            ep1 = BlueContract(v[7], v[1], v[3], v[5]);
            ep2 = BlueContract(v[6], v[0], v[2], v[4]);
        }
    } break;

    case 13: {
        READ_INT_VALUES(8)
        BitTransferSigned(v[1], v[0]);
        BitTransferSigned(v[3], v[2]);
        BitTransferSigned(v[5], v[4]);
        BitTransferSigned(v[7], v[6]);
        if (v[1] + v[3] + v[5] >= 0) {
            ep1 = Pixel(v[6], v[0], v[2], v[4]);
            ep2 = Pixel(v[7] + v[6], v[0] + v[1], v[2] + v[3], v[4] + v[5]);
        } else {
            ep1 = BlueContract(v[6] + v[7], v[0] + v[1], v[2] + v[3], v[4] + v[5]);
            ep2 = BlueContract(v[6], v[0], v[2], v[4]);
        }
        ep1.ClampByte();
        ep2.ClampByte();
    } break;

    case 2: {
        READ_UINT_VALUES(2)
        u32 y0, y1;
        if (v[1] >= v[0]) {
            y0 = v[0] << 4;
            y1 = v[1] << 4;
        } else {
            y0 = (v[1] << 4) + 8;
            y1 = (v[0] << 4) - 8;
        }
        ep1 = Pixel(0x780, y0, y0, y0);
        ep2 = Pixel(0x780, y1, y1, y1);
    } break;

    case 3: {
        READ_UINT_VALUES(2)
        u32 y0, d;
        if (v[0] & 0x80) {
            y0 = ((v[1] & 0xE0) << 4) | ((v[0] & 0x7F) << 2);
            d = (v[1] & 0x1F) << 2;
        } else {
            y0 = ((v[1] & 0xF0) << 4) | ((v[0] & 0x7F) << 1);
            d = (v[1] & 0x0F) << 1;
        }
        const u32 y1 = (std::min)(y0 + d, 0xFFFU);
        ep1 = Pixel(0x780, y0, y0, y0);
        ep2 = Pixel(0x780, y1, y1, y1);
    } break;

    case 7: {
        READ_UINT_VALUES(4)
        s32 r0, g0, b0, r1, g1, b1;
        DecodeHDREndpointMode7(v[0], v[1], v[2], v[3], r0, g0, b0, r1, g1, b1);
        ep1 = Pixel(0x780, r0, g0, b0);
        ep2 = Pixel(0x780, r1, g1, b1);
    } break;

    case 11: {
        READ_UINT_VALUES(6)
        const HDREndpointRGB rgb = DecodeHDREndpointMode11(v[0], v[1], v[2], v[3], v[4], v[5]);
        ep1 = Pixel(0x780, rgb.r0, rgb.g0, rgb.b0);
        ep2 = Pixel(0x780, rgb.r1, rgb.g1, rgb.b1);
    } break;

    case 14: {
        READ_UINT_VALUES(8)
        const HDREndpointRGB rgb = DecodeHDREndpointMode11(v[0], v[1], v[2], v[3], v[4], v[5]);
        ep1 = Pixel(v[6], rgb.r0, rgb.g0, rgb.b0);
        ep2 = Pixel(v[7], rgb.r1, rgb.g1, rgb.b1);
    } break;

    case 15: {
        READ_UINT_VALUES(8)
        const HDREndpointRGB rgb = DecodeHDREndpointMode11(v[0], v[1], v[2], v[3], v[4], v[5]);
        const u32 mode = ((v[6] >> 7) & 1) | ((v[7] >> 6) & 2);
        s32 a6 = static_cast<s32>(v[6] & 0x7F);
        s32 a7 = static_cast<s32>(v[7] & 0x7F);
        s32 alpha0, alpha1;
        if (mode == 3) {
            alpha0 = a6 << 5;
            alpha1 = a7 << 5;
        } else {
            a6 |= (a7 << (mode + 1)) & 0x780;
            a7 &= (0x3F >> mode);
            a7 ^= 0x20 >> mode;
            a7 -= 0x20 >> mode;
            a6 <<= (4 - mode);
            a7 <<= (4 - mode);
            a7 += a6;
            alpha0 = a6;
            alpha1 = std::clamp(a7, 0, 0xFFF);
        }
        ep1 = Pixel(alpha0, rgb.r0, rgb.g0, rgb.b0);
        ep2 = Pixel(alpha1, rgb.r1, rgb.g1, rgb.b1);
    } break;

    default:
        assert(false && "Unsupported color endpoint mode");
        break;
    }

#undef READ_UINT_VALUES
#undef READ_INT_VALUES
}

static void FillVoidExtentLDR(InputBitStream& strm, std::span<u32> outBuf, u32 blockWidth,
                              u32 blockHeight) {
    // Don't actually care about the void extent, just read the bits...
    for (s32 i = 0; i < 4; ++i) {
        strm.ReadBits<13>();
    }

    // Decode the RGBA components and renormalize them to the range [0, 255]
    u16 r = static_cast<u16>(strm.ReadBits<16>());
    u16 g = static_cast<u16>(strm.ReadBits<16>());
    u16 b = static_cast<u16>(strm.ReadBits<16>());
    u16 a = static_cast<u16>(strm.ReadBits<16>());

    u32 rgba = (r >> 8) | (g & 0xFF00) | (static_cast<u32>(b) & 0xFF00) << 8 |
               (static_cast<u32>(a) & 0xFF00) << 16;

    for (u32 j = 0; j < blockHeight; j++) {
        for (u32 i = 0; i < blockWidth; i++) {
            outBuf[j * blockWidth + i] = rgba;
        }
    }
}

static float HalfToFloat(u16 h) {
    const u32 sign = static_cast<u32>(h & 0x8000) << 16;
    u32 exp = (h & 0x7C00) >> 10;
    u32 mant = h & 0x3FF;
    u32 bits;
    if (exp == 0) {
        if (mant == 0) {
            bits = sign;
        } else {
            s32 e = 127 - 15 + 1;
            while ((mant & 0x400) == 0) {
                mant <<= 1;
                --e;
            }
            mant &= 0x3FF;
            bits = sign | (static_cast<u32>(e) << 23) | (mant << 13);
        }
    } else if (exp == 0x1F) {
        bits = sign | 0x7F800000 | (mant << 13);
    } else {
        bits = sign | ((exp - 15 + 127) << 23) | (mant << 13);
    }
    float result;
    std::memcpy(&result, &bits, sizeof(result));
    return result;
}

static u16 HalfToClampedByte(u16 half_bits) {
    const float value = HalfToFloat(half_bits);
    const float clamped = std::clamp(value, 0.0f, 1.0f);
    return static_cast<u16>(clamped * 255.0f + 0.5f);
}

static void FillError(std::span<u32> outBuf, u32 blockWidth, u32 blockHeight) {
    for (u32 j = 0; j < blockHeight; j++) {
        for (u32 i = 0; i < blockWidth; i++) {
            outBuf[j * blockWidth + i] = 0x00000000;
        }
    }
}

// Weight geometry and reserved modes are determined by the first 11 bits.
struct BlockModeInfo {
    bool error;
    bool void_extent;
    bool void_extent_hdr;
    bool dual_plane;
    /// More than 64 weights: both decoders fill the block with the error colour.
    bool too_many_weights;
    u16 weight_bits;
    /// The weight grid; one larger than the block's footprint decodes to the error colour.
    u8 grid_width;
    u8 grid_height;
    u8 max_weight;
};

static constexpr std::array<BlockModeInfo, 2048> MakeBlockModeInfos() {
    std::array<BlockModeInfo, 2048> infos{};
    for (u32 mode = 0; mode < infos.size(); ++mode) {
        const TexelWeightParams params = DecodeBlockMode(static_cast<u16>(mode));
        BlockModeInfo& info = infos[mode];
        info.void_extent = params.m_bVoidExtentLDR || params.m_bVoidExtentHDR;
        info.void_extent_hdr = params.m_bVoidExtentHDR;
        info.error = params.m_bError;
        info.dual_plane = params.m_bDualPlane;
        const bool weights = !info.error && !info.void_extent;
        info.too_many_weights = weights && params.GetNumWeightValues() > 64;
        info.weight_bits = weights ? static_cast<u16>(params.GetPackedBitSize()) : u16{0};
        info.grid_width = weights ? static_cast<u8>(params.m_Width) : u8{0};
        info.grid_height = weights ? static_cast<u8>(params.m_Height) : u8{0};
        info.max_weight = static_cast<u8>(params.m_MaxWeight);
    }
    return infos;
}

static constexpr auto BLOCK_MODE_INFOS = MakeBlockModeInfos();

struct EndpointBlend {
    // LDR stores R/B and G/A in pairs of 16-bit lanes. HDR uses all four expanded channels.
    std::array<u32, 4> first;
    std::array<u32, 4> second;
    u32 hdr_mask;

    static std::array<u32, 4> PackLdr(const Pixel& pixel) {
        const u32 r = static_cast<u32>(pixel.R());
        const u32 g = static_cast<u32>(pixel.G());
        const u32 b = static_cast<u32>(pixel.B());
        const u32 a = static_cast<u32>(pixel.A());
        assert((r | g | b | a) <= 0xff);
        return {r | (b << 16), g | (a << 16), 0, 0};
    }

    static u32 BlendLdrPair(u32 first_pair, u32 second_pair, u32 weight) {
        // Unsigned subtraction and multiplication give the same sum as
        // first * (64 - weight) + second * weight, with one fewer multiplication.
        const u32 sum = (first_pair << 6) + (second_pair - first_pair) * weight;
        // Each weighted byte sum is at most 16320. The old 8-to-16-bit expansion and
        // UNORM8 conversion round half ties down from 8224 onward and up before that.
        // Adding 0x5fe0 sets bit 15 precisely at that threshold, without a lane carry.
        const u32 round_down = ((sum + 0x5fe05fe0u) & 0x80008000u) >> 15;
        return ((sum + 0x00200020u - round_down) >> 6) & 0x00ff00ffu;
    }

    u32 Texel(u32 primary, u32 secondary, u32 dual_channel = 4) const {
        if (hdr_mask == 0) {
            const u32 rb = BlendLdrPair(first[0], second[0], primary);
            const u32 ga = BlendLdrPair(first[1], second[1], primary);
            const u32 rgba = rb | (ga << 8);
            if (dual_channel == 4 || secondary == primary) {
                return rgba;
            }
            const u32 channel = (dual_channel + 3) & 3;
            const u32 pair = channel & 1;
            const u32 alternate = BlendLdrPair(first[pair], second[pair], secondary) << (pair * 8);
            const u32 mask = 0xffu << (channel * 8);
            return (rgba & ~mask) | (alternate & mask);
        }

        std::array<u32, 4> channels;
        for (u32 c = 0; c < 4; ++c) {
            const u32 weight = c == dual_channel ? secondary : primary;
            const u32 value = (first[c] * (64 - weight) + second[c] * weight + 32) / 64;
            if ((hdr_mask & (1u << c)) != 0) {
                const u32 exponent = (value & 0xF800) >> 11;
                const u32 mantissa = value & 0x7FF;
                const u32 scaled_mantissa = mantissa < 512    ? 3 * mantissa
                                            : mantissa >= 1536 ? 5 * mantissa - 2048
                                                               : 4 * mantissa - 512;
                const u32 half = (exponent << 10) + (scaled_mantissa >> 3);
                const u16 clamped = static_cast<u16>((std::min)(half, 0x7BFFu));
                channels[c] = HalfToClampedByte(clamped);
            } else {
                channels[c] = (value * 255 + 32768) >> 16;
            }
        }
        return channels[1] | (channels[2] << 8) | (channels[3] << 16) | (channels[0] << 24);
    }
};

static void DecompressBlock(std::span<const u8, 16> inBuf, const u32 blockWidth,
                            const u32 blockHeight, std::span<u32, 12 * 12> outBuf) {
    InputBitStream strm(inBuf);
    const u32 mode = strm.ReadBits<11>();
    const BlockModeInfo& mode_info = BLOCK_MODE_INFOS[mode];

    if (mode_info.error ||
        (mode_info.void_extent && ((mode & 0x400) == 0 || !strm.ReadBit()))) {
        assert(false && "Invalid block mode");
        FillError(outBuf, blockWidth, blockHeight);
        return;
    }

    if (mode_info.void_extent) {
        if (mode_info.void_extent_hdr) {
            assert(false && "HDR void extent blocks are unsupported!");
            FillError(outBuf, blockWidth, blockHeight);
        } else {
            FillVoidExtentLDR(strm, outBuf, blockWidth, blockHeight);
        }
        return;
    }
    const TexelWeightParams weightParams{.m_Width = mode_info.grid_width,
                                         .m_Height = mode_info.grid_height,
                                         .m_bDualPlane = mode_info.dual_plane,
                                         .m_MaxWeight = mode_info.max_weight};

    if (weightParams.m_Width > blockWidth) {
        assert(false && "Texel weight grid width should be smaller than block width");
        FillError(outBuf, blockWidth, blockHeight);
        return;
    }

    if (weightParams.m_Height > blockHeight) {
        assert(false && "Texel weight grid height should be smaller than block height");
        FillError(outBuf, blockWidth, blockHeight);
        return;
    }

    if (mode_info.too_many_weights) {
        assert(false && "Too many weights in the weight grid");
        FillError(outBuf, blockWidth, blockHeight);
        return;
    }

    // Read num partitions
    u32 nPartitions = strm.ReadBits<2>() + 1;
    assert(nPartitions <= 4);

    if (nPartitions == 4 && weightParams.m_bDualPlane) {
        assert(false && "Dual plane mode is incompatible with four partition blocks");
        FillError(outBuf, blockWidth, blockHeight);
        return;
    }

    // Based on the number of partitions, read the color endpoint mode for
    // each partition.

    // Determine partitions, partition index, and color endpoint modes
    u32 planeIdx{UINT32_MAX};
    u32 partitionIndex{};
    u32 colorEndpointMode[4] = {0, 0, 0, 0};

    // Read extra config data...
    u32 baseCEM = 0;
    if (nPartitions == 1) {
        colorEndpointMode[0] = strm.ReadBits<4>();
        partitionIndex = 0;
    } else {
        partitionIndex = strm.ReadBits<10>();
        baseCEM = strm.ReadBits<6>();
    }
    u32 baseMode = (baseCEM & 3);

    // Remaining bits are color endpoint data...
    const u32 nWeightBits = mode_info.weight_bits;
    if (nWeightBits < 24 || nWeightBits > 96) {
        assert(false && "Invalid weight bit count");
        FillError(outBuf, blockWidth, blockHeight);
        return;
    }
    s32 remainingBits = 128 - nWeightBits - static_cast<int>(strm.GetBitsRead());

    // Consider extra bits prior to texel data...
    u32 extraCEMbits = 0;
    if (baseMode) {
        switch (nPartitions) {
        case 2:
            extraCEMbits += 2;
            break;
        case 3:
            extraCEMbits += 5;
            break;
        case 4:
            extraCEMbits += 8;
            break;
        default:
            assert(false);
            break;
        }
    }
    remainingBits -= extraCEMbits;

    // Do we have a dual plane situation?
    u32 planeSelectorBits = 0;
    if (weightParams.m_bDualPlane) {
        planeSelectorBits = 2;
    }
    remainingBits -= planeSelectorBits;

    // Read color data...
    const u32 colorDataBits = remainingBits;
    auto color_stream = strm.TakeBits(static_cast<size_t>((std::max)(remainingBits, 0)));

    // Read the plane selection bits
    planeIdx = strm.ReadBits(planeSelectorBits);

    // Read the rest of the CEM
    if (baseMode) {
        u32 extraCEM = strm.ReadBits(extraCEMbits);
        u32 CEM = (extraCEM << 6) | baseCEM;
        CEM >>= 2;

        bool C[4] = {0};
        for (u32 i = 0; i < nPartitions; i++) {
            C[i] = CEM & 1;
            CEM >>= 1;
        }

        u8 M[4] = {0};
        for (u32 i = 0; i < nPartitions; i++) {
            M[i] = CEM & 3;
            CEM >>= 2;
            assert(M[i] <= 3);
        }

        for (u32 i = 0; i < nPartitions; i++) {
            colorEndpointMode[i] = baseMode;
            if (!(C[i]))
                colorEndpointMode[i] -= 1;
            colorEndpointMode[i] <<= 2;
            colorEndpointMode[i] |= M[i];
        }
    } else if (nPartitions > 1) {
        u32 CEM = baseCEM >> 2;
        for (u32 i = 0; i < nPartitions; i++) {
            colorEndpointMode[i] = CEM;
        }
    }

    // Make sure everything up till here is sane.
    for (u32 i = 0; i < nPartitions; i++) {
        assert(colorEndpointMode[i] < 16);
    }
    assert(strm.GetBitsRead() + nWeightBits == 128);

    // Decode both color data and texel weight data
    u32 colorValues[32]; // Four values, two endpoints, four maximum partitions
    DecodeColorValues(colorValues, color_stream, colorEndpointMode, nPartitions, colorDataBits);

    std::array<EndpointBlend, 4> blends;
    const u32* colorValuesPtr = colorValues;
    for (u32 i = 0; i < nPartitions; ++i) {
        Pixel first;
        Pixel second;
        const u32 endpoint_mode = colorEndpointMode[i];
        ComputeEndpoints(first, second, colorValuesPtr, endpoint_mode);
        auto& blend = blends[i];
        blend.hdr_mask = IsHDRColorEndpointMode(endpoint_mode) ? (endpoint_mode == 14 ? 0xeu : 0xfu)
                                                             : 0u;
        if (blend.hdr_mask == 0) {
            blend.first = EndpointBlend::PackLdr(first);
            blend.second = EndpointBlend::PackLdr(second);
            continue;
        }
        for (u32 c = 0; c < 4; ++c) {
            const bool hdr = (blend.hdr_mask & (1u << c)) != 0;
            blend.first[c] = hdr ? static_cast<u32>(first.Component(c)) << 4
                                 : ReplicateByteTo16(first.Component(c));
            blend.second[c] = hdr ? static_cast<u32>(second.Component(c)) << 4
                                  : ReplicateByteTo16(second.Component(c));
        }
    }

    // Padded trit/quint groups read zeros after the last encoded weight bit.
    auto weightStream = strm.ReversedPrefix(nWeightBits);

    // Up to 144 texels, with both weight planes in one word per texel.
    u32 weights[144];
    DecodeTexelWeights(weights, weightStream, weightParams, blockWidth, blockHeight);

    const u32 pixels = blockWidth * blockHeight;
    if (nPartitions == 1 && !weightParams.m_bDualPlane && pixels >= 64) {
        // Every occurrence of an infilled weight selects the same colour in this block.
        std::array<u32, 65> colours;
        std::array<u64, 2> populated{};
        for (u32 i = 0; i < pixels; ++i) {
            const u32 weight = weights[i];
            const u64 bit = u64{1} << (weight & 63);
            auto& mask = populated[weight >> 6];
            if ((mask & bit) == 0) {
                colours[weight] = blends[0].Texel(weight, weight);
                mask |= bit;
            }
            outBuf[i] = colours[weight];
        }
        return;
    }

    const PartitionSelector partition_selector{partitionIndex, nPartitions,
                                               pixels < 32};
    // Pixel components are A, R, G, B while the ASTC plane selector is R, G, B, A.
    const u32 dual_channel = weightParams.m_bDualPlane ? (planeIdx + 1) & 3 : 4;
    for (u32 j = 0; j < blockHeight; ++j) {
        for (u32 i = 0; i < blockWidth; ++i) {
            const u32 partition = partition_selector.Select(i, j);
            assert(partition < nPartitions);
            const u32 index = j * blockWidth + i;
            const u32 primary = weights[index] & 0xffffu;
            const u32 secondary = weights[index] >> 16;
            outBuf[index] = blends[partition].Texel(primary, secondary, dual_channel);
        }
    }
}

template <typename ReadRow>
static void DecompressRows(std::span<const u8> data, u32 width, u32 height, u32 depth,
                           u32 block_width, u32 block_height, std::span<u8> output,
                           DecodeExecution execution, ReadRow read_row, u32 first_row, u32 end_row) {
    const u32 rows = Common::DivideUp(height, block_height);
    const u32 cols = Common::DivideUp(width, block_width);
    const auto decompress_row = [=](u32 z, u32 y_index) {
        const u32 depth_offset = z * height * width * 4;
        const u32 y = y_index * block_height;
        const u32 decoded_height = (std::min)(block_height, height - y);
        const auto offset = read_row(z, y_index, cols, rows);
        for (u32 x_index = 0; x_index < cols; ++x_index) {
            const u32 x = x_index * block_width;
            const std::span<const u8, 16> block{data.subspan(offset(x_index), 16)};
            std::array<u32, 12 * 12> texels;
            DecompressBlock(block, block_width, block_height, texels);
            const u32 decoded_width = (std::min)(block_width, width - x);
            const std::span<u8> out_row = output.subspan(depth_offset + (y * width + x) * 4);
            for (u32 row = 0; row < decoded_height; ++row) {
                std::memcpy(out_row.data() + row * width * 4,
                            texels.data() + row * block_width, decoded_width * 4);
            }
        }
    };
    if (execution == DecodeExecution::Inline) {
        for (u32 z = 0; z < depth; ++z) {
            for (u32 row = first_row; row < end_row; ++row) {
                decompress_row(z, row);
            }
        }
        return;
    }

    Common::ThreadWorker& workers{GetThreadWorkers()};
    for (u32 z = 0; z < depth; ++z) {
        for (u32 row = first_row; row < end_row; ++row) {
            workers.QueueWork([decompress_row, z, row] { decompress_row(z, row); });
        }
        workers.WaitForRequests();
    }
}

void Decompress(std::span<const u8> data, u32 width, u32 height, u32 depth, u32 block_width,
                u32 block_height, std::span<u8> output, DecodeExecution execution) {
    DecompressRows(data, width, height, depth, block_width, block_height, output, execution,
                   [](u32 z, u32 row, u32 columns, u32 rows) {
                       const size_t offset = (size_t{z} * rows + row) * columns * 16;
                       return [offset](u32 x) { return offset + size_t{x} * 16; };
                   },
                   0, Common::DivideUp(height, block_height));
}

std::optional<NativeTiledLevel> NativeTiledLevel::Prepare(
    std::span<const u8> data, u32 width, u32 height, u32 block_width, u32 block_height,
    u32 tile_height, std::span<u8> output) {
    const u64 pixels = u64{width} * height;
    if (pixels == 0 || pixels > std::numeric_limits<u32>::max() / 4 || pixels > output.size() / 4 ||
        block_width < 4 || block_width > 12 || block_height < 4 || block_height > 12 ||
        tile_height > 5) {
        return std::nullopt;
    }
    constexpr u32 BLOCKS_PER_GOB = GOB_SIZE_X / 16;
    const u32 columns = Common::DivideUp(width, block_width);
    const u32 rows = Common::DivideUp(height, block_height);
    const u32 tile_bytes = GOB_SIZE << tile_height;
    const u64 input_size = u64{tile_bytes} * Common::DivideUp(columns, BLOCKS_PER_GOB) *
                           Common::DivideUp(rows, GOB_SIZE_Y << tile_height);
    if (input_size > std::numeric_limits<u32>::max() || input_size > data.size()) {
        return std::nullopt;
    }
    NativeTiledLevel level;
    level.data = data.first(input_size);
    level.output = output.first(pixels * 4);
    level.width = width;
    level.height = height;
    level.block_width = block_width;
    level.block_height = block_height;
    level.tile_height = tile_height;
    level.columns = columns;
    level.rows = rows;
    return level;
}

void NativeTiledLevel::DecodeRows(u32 first, u32 end) const {
    if (first >= end || end > rows) {
        return;
    }
    constexpr u32 BLOCKS_PER_GOB = GOB_SIZE_X / 16;
    const u32 tile_bytes = GOB_SIZE << tile_height;
    DecompressRows(data, width, height, 1, block_width, block_height, output, DecodeExecution::Inline,
                   [block_height_log2 = tile_height,
                    tile_bytes](u32, u32 row, u32 cols, u32 row_count) {
                       // The native GOB swaps the two middle swizzle bits (5 and 6).
                       const u32 y = ((row & 3u) << 4) | ((row & 4u) << 5);
                       const u64 base =
                           GetGOBOffset(cols, row_count, 0, row, block_height_log2, 16) + y;
                       return [base, tile_bytes](u32 column) {
                           constexpr std::array<u32, BLOCKS_PER_GOB> x{0, 64, 256, 320};
                           return base + u64{column / BLOCKS_PER_GOB} * tile_bytes +
                                  x[column % BLOCKS_PER_GOB];
                       };
                   },
                   first, end);
}

bool DecompressNativeTiled2D(std::span<const u8> data, u32 width, u32 height, u32 block_width,
                             u32 block_height, u32 tile_height, std::span<u8> output,
                             DecodeExecution execution) {
    const auto level = NativeTiledLevel::Prepare(data, width, height, block_width, block_height,
                                                 tile_height, output);
    if (!level) {
        return false;
    }
    if (execution == DecodeExecution::Inline) {
        level->DecodeRows(0, level->Rows());
    } else {
        Common::ThreadWorker& workers = GetThreadWorkers();
        for (u32 row = 0; row < level->Rows(); ++row) {
            workers.QueueWork([tiled = *level, row] { tiled.DecodeRows(row, row + 1); });
        }
        workers.WaitForRequests();
    }
    return true;
}

// The colour endpoint modes of a block's partitions, bit n for mode n. `extra_bits` is set to the
// number of mode bits that sit just below the weights (DecompressBlock); reading them needs a
// `weight_bits` of 24 to 96.
// `endpoint_values` (optional): the colour endpoint integers all partitions need together (a
// mode m endpoint pair takes (m / 4 + 1) * 2 of them).
static u32 PartitionModes(std::span<const u8> block, u32 low, u32 partitions, u32 weight_bits,
                          u32& extra_bits, u32* endpoint_values = nullptr) {
    const auto values_of = [](u32 mode) { return ((mode >> 2) + 1) * 2; };
    extra_bits = 0;
    if (endpoint_values != nullptr) {
        *endpoint_values = 0;
    }
    if (partitions == 1) {
        const u32 mode = (low >> 13) & 0xF;
        if (endpoint_values != nullptr) {
            *endpoint_values = values_of(mode);
        }
        return 1U << mode;
    }
    // Bits 13-22 are the partition index.
    const u32 base_cem = (low >> 23) & 0x3F;
    const u32 base_mode = base_cem & 3;
    if (base_mode == 0) {
        if (endpoint_values != nullptr) {
            *endpoint_values = partitions * values_of(base_cem >> 2);
        }
        return 1U << (base_cem >> 2);
    }
    extra_bits = partitions == 2 ? 2 : partitions == 3 ? 5 : 8;
    const u32 extra_offset = 128 - weight_bits - extra_bits;
    u32 extra = 0;
    for (u32 bit = 0; bit < extra_bits; ++bit) {
        const u32 position = extra_offset + bit;
        extra |= ((block[position / 8] >> (position % 8)) & 1U) << bit;
    }
    u32 cem = ((extra << 6) | base_cem) >> 2;
    const u32 classes = cem;
    cem >>= partitions;
    u32 modes = 0;
    for (u32 i = 0; i < partitions; ++i) {
        const u32 mode = ((base_mode - (((classes >> i) & 1) != 0 ? 0 : 1)) << 2) |
                         ((cem >> (2 * i)) & 3);
        modes |= 1U << mode;
        if (endpoint_values != nullptr) {
            *endpoint_values += values_of(mode);
        }
    }
    return modes;
}

bool IsOpaque(std::span<const uint8_t> data) {
    // Endpoint modes with an alpha channel: LDR luminance+alpha (4, 5), RGB scale + two alpha
    // (10), LDR RGBA (12, 13) and HDR RGBA (14, 15).
    constexpr u32 AlphaModes = (1U << 4) | (1U << 5) | (1U << 10) | (1U << 12) | (1U << 13) |
                               (1U << 14) | (1U << 15);
    const auto& mode_infos = BLOCK_MODE_INFOS;
    for (size_t offset = 0; offset + 16 <= data.size(); offset += 16) {
        const std::span<const u8> block = data.subspan(offset, 16);
        u32 low;
        std::memcpy(&low, block.data(), sizeof(low));
        const BlockModeInfo& info = mode_infos[low & 0x7FF];
        if (info.error) {
            continue; // decodes to the opaque error colour
        }
        if (info.void_extent) {
            if ((low & 0xC00) != 0xC00) {
                continue; // reserved bits clear: the error colour too
            }
            // One RGBA16 colour in bits 64-127: UNORM16, or FP16 for HDR.
            const u32 alpha = block[14] | (u32{block[15]} << 8);
            if (alpha != (info.void_extent_hdr ? 0x3C00U : 0xFFFFU)) {
                return false;
            }
            continue;
        }
        const u32 partitions = ((low >> 11) & 3) + 1;
        if (partitions == 4 && info.dual_plane) {
            continue;
        }
        const u32 weight_bits = info.weight_bits;
        if (partitions > 1 && ((low >> 23) & 3) != 0 && (weight_bits < 24 || weight_bits > 96)) {
            continue;
        }
        u32 extra_bits;
        if ((PartitionModes(block, low, partitions, weight_bits, extra_bits) & AlphaModes) != 0) {
            return false;
        }
    }
    return true;
}

Channels ClassifyChannels(std::span<const uint8_t> data, uint32_t block_width,
                          uint32_t block_height, bool* empty) {
    // Luminance (0, 1) and luminance+alpha (4, 5) endpoints decode to R = G = B; LDR alpha comes
    // from 4, 5, 10, 12 and 13. HDR endpoints (2, 3, 7, 11, 14, 15) count as RGBA.
    constexpr u32 ColourModes = 0xFFC0;
    constexpr u32 AlphaModes = (1U << 4) | (1U << 5) | (1U << 10) | (1U << 12) | (1U << 13);
    constexpr u32 HdrModes =
        (1U << 2) | (1U << 3) | (1U << 7) | (1U << 11) | (1U << 14) | (1U << 15);
    constexpr u32 Colour = static_cast<u32>(Channels::Rgb);
    constexpr u32 Alpha = static_cast<u32>(Channels::LuminanceAlpha);
    constexpr u32 Everything = static_cast<u32>(Channels::Rgba);
    const auto& mode_infos = BLOCK_MODE_INFOS;
    if (empty != nullptr) {
        *empty = false;
    }
    u32 found = 0;
    bool any_block = false;
    for (size_t offset = 0; offset + 16 <= data.size(); offset += 16) {
        const std::span<const u8> block = data.subspan(offset, 16);
        u32 low;
        std::memcpy(&low, block.data(), sizeof(low));
        const BlockModeInfo& info = mode_infos[low & 0x7FF];
        if (info.error) {
            // All zero: the padding of a block-linear layout (rows to whole GOBs, levels and
            // layers to their alignment), which nothing samples. Other blocks a decoder fills with
            // the error colour (0, 0, 0, 0), or that the two decoders may read differently, are
            // RGBA: encoders do not write them.
            u64 high;
            u32 middle;
            std::memcpy(&middle, block.data() + 4, sizeof(middle));
            std::memcpy(&high, block.data() + 8, sizeof(high));
            if ((low | middle | high) == 0) {
                continue;
            }
            return Channels::Rgba;
        }
        any_block = true;
        if (info.void_extent) {
            if ((low & 0xC00) != 0xC00 || info.void_extent_hdr) {
                return Channels::Rgba;
            }
            // One RGBA16 UNORM colour in bits 64-127.
            std::array<u16, 4> rgba;
            std::memcpy(rgba.data(), block.data() + 8, sizeof(rgba));
            if (rgba[0] != rgba[1] || rgba[1] != rgba[2]) {
                found |= Colour;
            }
            if (rgba[3] != 0xFFFF) {
                found |= Alpha;
            }
        } else {
            const u32 partitions = ((low >> 11) & 3) + 1;
            const u32 weight_bits = info.weight_bits;
            if (info.too_many_weights || info.grid_width > block_width ||
                info.grid_height > block_height || (partitions == 4 && info.dual_plane) ||
                weight_bits < 24 || weight_bits > 96) {
                return Channels::Rgba;
            }
            u32 extra_bits;
            u32 endpoint_values;
            const u32 modes =
                PartitionModes(block, low, partitions, weight_bits, extra_bits, &endpoint_values);
            // Mode, partition count and CEM fields, then the colour data below the weights.
            const u32 header_bits = partitions == 1 ? 17 : 29;
            const u32 selector_bits = info.dual_plane ? 2 : 0;
            if ((modes & HdrModes) != 0 || endpoint_values > 18 ||
                header_bits + extra_bits + selector_bits + weight_bits > 128) {
                return Channels::Rgba;
            }
            // Error blocks: the colour bits cannot hold the endpoints even at the smallest
            // endpoint range (6 levels, 13 bits per 5 values).
            const u32 colour_bits = 128 - header_bits - extra_bits - selector_bits - weight_bits;
            if (colour_bits < (13 * endpoint_values + 4) / 5) {
                return Channels::Rgba;
            }
            if ((modes & ColourModes) != 0) {
                found |= Colour;
            }
            if ((modes & AlphaModes) != 0) {
                found |= Alpha;
            }
            if (info.dual_plane && (found & Colour) == 0) {
                // The second weight plane on R, G or B splits luminance endpoints into colours;
                // on alpha (selector 3) the three stay equal.
                const u32 position = 128 - weight_bits - extra_bits - selector_bits;
                u32 selector = 0;
                for (u32 bit = 0; bit < 2; ++bit) {
                    selector |= ((block[(position + bit) / 8] >> ((position + bit) % 8)) & 1U)
                                << bit;
                }
                if (selector != 3) {
                    found |= Colour;
                }
            }
        }
        if (found == Everything) {
            return Channels::Rgba;
        }
    }
    if (empty != nullptr) {
        *empty = !any_block;
    }
    return static_cast<Channels>(found);
}

} // namespace Tegra::Texture::ASTC
