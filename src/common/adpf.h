// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <chrono>
#include <optional>

namespace Common::ADPF {

enum class Session {
    Render,
    Background,
};

class PacedFrameIntervals {
public:
    static constexpr int StaleTargets = 4;

    [[nodiscard]] std::optional<std::chrono::nanoseconds> Next(
        std::chrono::steady_clock::time_point presented, std::chrono::nanoseconds target) {
        const auto elapsed = presented - last_presented;
        const bool comparable = target.count() > 0 && target == last_target;
        last_presented = presented;
        last_target = target;
        if (!comparable || elapsed.count() <= 0 || elapsed > target * StaleTargets) {
            return std::nullopt;
        }
        return elapsed;
    }

private:
    std::chrono::steady_clock::time_point last_presented{};
    std::chrono::nanoseconds last_target{};
};

bool IsSessionSupported(Session session);

bool AddCurrentThread(Session session);
void RemoveCurrentThread();

void SetTargetWorkDuration(std::chrono::nanoseconds target);

void ReportFrameInterval();

void ReportPacedFrame(std::chrono::steady_clock::time_point presented,
                      std::chrono::nanoseconds target);

void Shutdown();

}
