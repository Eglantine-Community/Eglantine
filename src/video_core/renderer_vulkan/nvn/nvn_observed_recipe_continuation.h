// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <chrono>
#include <cstddef>
#include <stop_token>

namespace Vulkan::Nvn {

/// Admission for one serial background loader. Only a complete observed recipe can enter.
class ObservedRecipeContinuation {
public:
    using Clock = std::chrono::steady_clock;
    enum class Decision { Admit, Yield, Stop };

    explicit ObservedRecipeContinuation(Clock::time_point now) : deadline{now + WALL_BUDGET} {}

    [[nodiscard]] Decision Check(Clock::time_point now, bool busy, std::stop_token stop) const {
        if (stop.stop_requested() || now >= deadline || visits >= MAX_VISITS ||
            work >= WORK_BUDGET) {
            return Decision::Stop;
        }
        return busy || now < next_admission ? Decision::Yield : Decision::Admit;
    }

    void Complete(Clock::time_point start, Clock::time_point end, bool visited, bool attempted) {
        visits += visited;
        work += end - start;
        if (attempted) {
            next_admission = end + PAUSE_BETWEEN_RECIPES;
        }
    }

    static constexpr size_t MAX_VISITS = 1024;
    static constexpr auto WALL_BUDGET = std::chrono::seconds{240};
    static constexpr auto WORK_BUDGET = std::chrono::seconds{40};
    static constexpr auto PAUSE_BETWEEN_RECIPES = std::chrono::milliseconds{150};
    static constexpr auto PRESSURE_POLL = std::chrono::milliseconds{50};

private:
    Clock::time_point deadline;
    Clock::time_point next_admission = Clock::time_point::min();
    Clock::duration work{};
    size_t visits{};
};

} // namespace Vulkan::Nvn
