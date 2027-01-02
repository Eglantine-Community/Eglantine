// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// Adapted from https://github.com/zortos293/Lichii/commit/115ab2b87bc4968441a007b85f96fbac5af467a0

#include <optional>

#include <catch2/catch_test_macros.hpp>

#include "dynarmic/backend/arm64/fastmem.h"

using namespace Dynarmic::Backend;
using namespace Dynarmic::Backend::Arm64;

namespace {

const DoNotFastmemMarker marker{Dynarmic::IR::LocationDescriptor{0x1234}, 7};

}

TEST_CASE("A64: JITs of one fastmem arena share the accesses that faulted", "[a64]") {
    ExceptionHandler exception_handler;
    FastmemManager first{exception_handler, 0x10000};
    FastmemManager second{exception_handler, 0x10000};
    FastmemManager other{exception_handler, 0x20000};
    FastmemManager no_arena{exception_handler, std::nullopt};
    FastmemManager also_no_arena{exception_handler, std::nullopt};

    first.MarkDoNotFastmem(marker);
    REQUIRE(!first.ShouldFastmem(marker));
    REQUIRE(!second.ShouldFastmem(marker));
    REQUIRE(other.ShouldFastmem(marker));

    no_arena.MarkDoNotFastmem(marker);
    REQUIRE(also_no_arena.ShouldFastmem(marker));
}

TEST_CASE("A64: a fastmem arena's records end with its last JIT", "[a64]") {
    ExceptionHandler exception_handler;
    {
        FastmemManager first{exception_handler, 0x30000};
        first.MarkDoNotFastmem(marker);
    }
    REQUIRE(FastmemManager{exception_handler, 0x30000}.ShouldFastmem(marker));
}
