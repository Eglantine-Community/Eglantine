// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <chrono>
#include <optional>
#include <string>
#include <vector>

#include "core/cloud/host.h"

namespace Core::Cloud {

/// One device's claim on a shared profile.
struct Claim {
    std::string device_id;
    /// Human-readable name of the machine, so a denied launch can say which device is playing.
    std::string device_name;
    std::string nickname;
    std::string profile_id;
    /// Ordering between claims. A new claim gets one more than the highest seen, so an incumbent
    /// keeps the profile; equality is broken by device id.
    u64 seq{};
    /// Counts up while the holder is alive. The lock never compares PC clocks; staleness is judged
    /// by watching this counter stop moving.
    u64 heartbeat{};
};

/// Who is playing a shared profile.
///
/// Each device writes only its own `claims/<device_id>.json`, so no two devices ever edit the same
/// file. A claim is stale when its heartbeat has not moved for the stale window, as observed with
/// this process's monotonic clock — not by comparing wall clocks between machines.
class Lock {
public:
    enum class State {
        Granted,
        Denied,
        Failed,
    };

    struct Result {
        State state{State::Failed};
        Claim holder{};
        std::string message;
    };

    Lock(Host& host, std::string profile_id, std::string device_id, std::string nickname,
         std::string device_name);

    /// Wins the profile, or explains who holds it.
    ///
    /// Settles for `settle` twice so a claim written at the same moment is seen, then waits up to
    /// `stale` for an incumbent's heartbeat to move. With nobody else around this returns after
    /// the two settle rounds.
    [[nodiscard]] Result Acquire(std::chrono::milliseconds settle = std::chrono::seconds{3},
                                 std::chrono::milliseconds stale = std::chrono::seconds{60});

    /// Bumps the heartbeat. Loses the lock if the claim vanished or was taken over.
    [[nodiscard]] Result Heartbeat();

    /// Removes the claim, but only while it is still ours.
    void Release();

    [[nodiscard]] bool Held() const {
        return held;
    }
    [[nodiscard]] const Claim& Own() const {
        return own;
    }

    [[nodiscard]] static std::string ClaimPath(std::string_view device_id);

private:
    [[nodiscard]] static std::optional<Claim> ReadClaim(Host& host, const Entry& entry);
    [[nodiscard]] Result DeniedBy(const std::vector<Claim>& claims) const;
    [[nodiscard]] bool IsMineAhead(const Claim& other) const;
    [[nodiscard]] Status WriteClaim(u64 seq, u64 heartbeat) const;

    Host& host;
    std::string profile_id;
    std::string device_id;
    std::string nickname;
    std::string device_name;
    Claim own{};
    bool held{};
};

} // namespace Core::Cloud
