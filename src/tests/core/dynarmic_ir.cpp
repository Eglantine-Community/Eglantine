// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <catch2/catch_test_macros.hpp>

#include "dynarmic/ir/basic_block.h"
#include "dynarmic/ir/ir_emitter.h"
#include "dynarmic/ir/opcodes.h"

using namespace Dynarmic;

TEST_CASE("Dynarmic IR opcode metadata is available at compile time", "[dynarmic]") {
    constexpr auto add_type = IR::GetTypeOf(IR::Opcode::Add32);
    constexpr auto add_args = IR::GetNumArgsOf(IR::Opcode::Add32);
    constexpr auto add_arg0 = IR::GetArgTypeOf(IR::Opcode::Add32, 0);
    static_assert(add_type == IR::Type::U32);
    static_assert(add_args == 3);
    static_assert(add_arg0 == IR::Type::U32);
    CHECK(IR::GetTypeOf(IR::Opcode::A64DataCacheOperationRaised) == IR::Type::Void);
    CHECK(IR::GetNumArgsOf(IR::Opcode::A64DataCacheOperationRaised) == 3);
    CHECK(IR::GetArgTypeOf(IR::Opcode::VectorMultiplySignedWiden8, 1) == IR::Type::U128);
}

TEST_CASE("Dynarmic IR block flags track data cache and polyfill opcodes", "[dynarmic]") {
    IR::Block block{IR::LocationDescriptor{u64{0x1000}}};
    CHECK_FALSE(block.HasDcOp());
    CHECK_FALSE(block.HasPolyfill());
    block.AppendNewInst(IR::Opcode::A64DataCacheOperationRaised,
                        {IR::Value{u64{0}}, IR::Value{u64{0}}, IR::Value{u64{0}}});
    CHECK(block.HasDcOp());
    CHECK_FALSE(block.HasPolyfill());
    block.Reset(IR::LocationDescriptor{u64{0x2000}});
    CHECK_FALSE(block.HasDcOp());
    CHECK_FALSE(block.HasPolyfill());
    IR::IREmitter ir{block};
    const IR::U128 zero = ir.ZeroVector();
    ir.VectorMultiplySignedWiden(8, zero, zero);
    CHECK(block.HasPolyfill());
    CHECK_FALSE(block.HasDcOp());
    block.Reset(IR::LocationDescriptor{u64{0x3000}});
    CHECK_FALSE(block.HasPolyfill());
}

TEST_CASE("Dynarmic IR block retains and reuses instruction slabs across Reset", "[dynarmic]") {
    IR::Block block{IR::LocationDescriptor{u64{0x1000}}};
    const auto fill = [&] {
        for (int i = 0; i < 100; ++i) {
            block.AppendNewInst(IR::Opcode::ZeroVector, {});
        }
    };
    fill();
    REQUIRE(block.Instructions().size() == 100);
    REQUIRE(block.pooled_inst.size() >= 1);
    REQUIRE(block.pooled_inst.size() <= 16);
    const size_t slabs = block.pooled_inst.size();
    REQUIRE(block.pooled_inst[0].capacity() >= 32);
    block.Reset(IR::LocationDescriptor{u64{0x2000}});
    CHECK(block.Instructions().size() == 0);
    CHECK(block.inlined_inst.empty());
    for (size_t i = 0; i < slabs; ++i) {
        CHECK(block.pooled_inst[i].empty());
    }
    fill();
    CHECK(block.Instructions().size() == 100);
    CHECK(block.pooled_inst.size() == slabs);
}

TEST_CASE("Dynarmic IR block bounds retained slabs after Reset", "[dynarmic]") {
    IR::Block block{IR::LocationDescriptor{u64{0x1000}}};
    for (int i = 0; i < 600; ++i) {
        block.AppendNewInst(IR::Opcode::ZeroVector, {});
    }
    REQUIRE(block.pooled_inst.size() > 16);
    block.Reset(IR::LocationDescriptor{u64{0x2000}});
    CHECK(block.pooled_inst.size() == 16);
    for (const auto& slab : block.pooled_inst) {
        CHECK(slab.empty());
    }
}
