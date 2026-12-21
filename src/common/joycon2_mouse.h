// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <array>
#include <atomic>
#include <cstddef>
#include <mutex>

#include "common/common_types.h"

namespace Common::Input {

class JoyCon2MouseHub {
public:
    static constexpr std::size_t MaxPorts = 8;
    static constexpr std::size_t Sides = 2;

    struct SensorSnapshot {
        bool connected{false};
        bool on_surface{false};
        s32 delta_x{0};
        s32 delta_y{0};
        u16 quality_mq{0};
        u16 surface_ms{0};
        u32 buttons{0};
        u64 sample_seq{0};
    };

    static JoyCon2MouseHub& Instance() noexcept {
        static JoyCon2MouseHub hub;
        return hub;
    }

    void SetConnected(std::size_t port, int side, bool connected) {
        if (port >= MaxPorts || (side != 0 && side != 1)) {
            return;
        }
        std::scoped_lock lk{mutex};
        auto& st = state[port][static_cast<std::size_t>(side)];
        st.connected = connected;
        if (!connected) {
            st.on_surface = false;
            st.pending_dx = 0;
            st.pending_dy = 0;
            st.quality_mq = 0;
            st.surface_ms = 0;
            st.buttons = 0;
        }
    }

    void ReportSample(std::size_t port, int side, s32 dx, s32 dy, u16 quality_mq, u16 surface_ms,
                      bool on_surface, u32 buttons) {
        if (port >= MaxPorts || (side != 0 && side != 1)) {
            return;
        }
        std::scoped_lock lk{mutex};
        auto& st = state[port][static_cast<std::size_t>(side)];
        st.connected = true;
        st.on_surface = on_surface;
        st.quality_mq = quality_mq;
        st.surface_ms = surface_ms;
        if (on_surface) {
            st.pending_dx += dx;
            st.pending_dy += dy;
            last_active_side[port] = side;
        }
        st.buttons = buttons;
        ++st.sample_seq;
    }

    SensorSnapshot Consume(std::size_t port, int side) {
        if (port >= MaxPorts || (side != 0 && side != 1)) {
            return {};
        }
        std::scoped_lock lk{mutex};
        auto& st = state[port][static_cast<std::size_t>(side)];
        SensorSnapshot snap{
            .connected = st.connected,
            .on_surface = st.on_surface,
            .delta_x = st.pending_dx,
            .delta_y = st.pending_dy,
            .quality_mq = st.quality_mq,
            .surface_ms = st.surface_ms,
            .buttons = st.buttons,
            .sample_seq = st.sample_seq,
        };
        st.pending_dx = 0;
        st.pending_dy = 0;
        return snap;
    }

    int GetLastActiveSide(std::size_t port) const {
        if (port >= MaxPorts) {
            return 1;
        }
        std::scoped_lock lk{mutex};
        return last_active_side[port];
    }

    bool HasAnyConnectedSensor(std::size_t port) const {
        if (port >= MaxPorts) {
            return false;
        }
        std::scoped_lock lk{mutex};
        return state[port][0].connected || state[port][1].connected;
    }

    void SetGameWantsMouse(bool wants) noexcept {
        game_wants_mouse.store(wants, std::memory_order_release);
    }

    bool GameWantsMouse() const noexcept {
        return game_wants_mouse.load(std::memory_order_acquire);
    }

    void SetSensorEnabled(bool enabled) noexcept {
        sensor_enabled.store(enabled, std::memory_order_release);
    }

    bool IsSensorEnabled() const noexcept {
        return sensor_enabled.load(std::memory_order_acquire);
    }

    void SetSensitivityPercent(int percent) noexcept {
        sensitivity_percent.store(std::clamp(percent, 10, 400), std::memory_order_release);
    }

    int GetSensitivityPercent() const noexcept {
        return sensitivity_percent.load(std::memory_order_acquire);
    }

private:
    struct InternalState {
        bool connected{false};
        bool on_surface{false};
        s32 pending_dx{0};
        s32 pending_dy{0};
        u16 quality_mq{0};
        u16 surface_ms{0};
        u32 buttons{0};
        u64 sample_seq{0};
    };

    mutable std::mutex mutex;
    std::array<std::array<InternalState, Sides>, MaxPorts> state{};
    std::array<int, MaxPorts> last_active_side{1, 1, 1, 1, 1, 1, 1, 1};
    std::atomic<bool> game_wants_mouse{false};
    std::atomic<bool> sensor_enabled{true};
    std::atomic<int> sensitivity_percent{100};
};

}
