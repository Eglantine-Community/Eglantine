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

enum class MouseHandOverride : int {
    Auto = 0,
    ForceRight = 1,
    ForceLeft = 2,
    SwapLR = 3,
    RightHybrid = 4,
    Off = 5,
};

enum class MouseSource : int {
    AutoPhysicalThenPc = 0,
    PhysicalOnly = 1,
    PcMouseOnly = 2,
    Off = 3,
};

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

    void SetHandOverride(MouseHandOverride mode) noexcept {
        const int clamped = std::clamp(static_cast<int>(mode), 0, 5);
        hand_override.store(clamped, std::memory_order_release);
    }

    MouseHandOverride GetHandOverride() const noexcept {
        return static_cast<MouseHandOverride>(
            std::clamp(hand_override.load(std::memory_order_acquire), 0, 5));
    }

    void SetMouseSource(MouseSource src) noexcept {
        const int clamped = std::clamp(static_cast<int>(src), 0, 3);
        mouse_source.store(clamped, std::memory_order_release);
    }

    MouseSource GetMouseSource() const noexcept {
        return static_cast<MouseSource>(
            std::clamp(mouse_source.load(std::memory_order_acquire), 0, 3));
    }

    void SetPcClickMappingEnabled(bool enabled) noexcept {
        pc_click_mapping.store(enabled, std::memory_order_release);
    }

    bool IsPcClickMappingEnabled() const noexcept {
        return pc_click_mapping.load(std::memory_order_acquire);
    }

    void SetPcCaptureEnabled(bool enabled) noexcept {
        pc_capture_enabled.store(enabled, std::memory_order_release);
    }

    bool IsPcCaptureEnabled() const noexcept {
        return pc_capture_enabled.load(std::memory_order_acquire);
    }

    void SetPcWindowActive(bool active) noexcept {
        pc_window_active.store(active, std::memory_order_release);
        if (!active) {
            std::scoped_lock lk{mutex};
            pc_buttons = 0;
        }
    }

    bool IsPcWindowActive() const noexcept {
        return pc_window_active.load(std::memory_order_acquire);
    }

    bool HasAnyOnSurfaceSensor(std::size_t port) const {
        if (port >= MaxPorts) {
            return false;
        }
        std::scoped_lock lk{mutex};
        return (state[port][0].connected && state[port][0].on_surface) ||
               (state[port][1].connected && state[port][1].on_surface);
    }

    bool ShouldUsePcMouse(std::size_t port) const noexcept {
        const auto src = GetMouseSource();
        if (src == MouseSource::Off || src == MouseSource::PhysicalOnly) {
            return false;
        }
        if (GetHandOverride() == MouseHandOverride::Off) {
            return false;
        }
        if (!IsPcCaptureEnabled()) {
            return false;
        }
        if (src == MouseSource::PcMouseOnly) {
            return true;
        }
        return !HasAnyOnSurfaceSensor(port);
    }

    bool ShouldAcceptPcInput() const noexcept {
        if (!GameWantsMouse()) {
            return false;
        }
        return ShouldUsePcMouse(0);
    }

    void ReportPcDelta(s32 dx, s32 dy, u32 buttons, bool window_active = true) {
        pc_window_active.store(window_active, std::memory_order_release);
        std::scoped_lock lk{mutex};
        pc_pending_dx += dx;
        pc_pending_dy += dy;
        pc_buttons = buttons;
        if (dx != 0 || dy != 0 || buttons != 0) {
            pc_has_activity = true;
        }
        ++pc_sample_seq;
    }

    SensorSnapshot ConsumePcSnapshot() {
        std::scoped_lock lk{mutex};
        const bool active = pc_window_active.load(std::memory_order_acquire) && pc_has_activity;
        SensorSnapshot snap{
            .connected = true,
            .on_surface = active,
            .delta_x = pc_pending_dx,
            .delta_y = pc_pending_dy,
            .quality_mq = active ? static_cast<u16>(128u) : static_cast<u16>(0u),
            .surface_ms = active ? static_cast<u16>(120u) : static_cast<u16>(0u),
            .buttons = pc_buttons,
            .sample_seq = pc_sample_seq,
        };
        pc_pending_dx = 0;
        pc_pending_dy = 0;
        return snap;
    }

    u32 GetPcButtons() const {
        std::scoped_lock lk{mutex};
        return pc_window_active.load(std::memory_order_acquire) ? pc_buttons : 0u;
    }

    static bool ResolvePcRoutedSnaps(const SensorSnapshot& pc_snap, MouseHandOverride mode,
                                     std::array<SensorSnapshot, 2>& out_slots,
                                     std::size_t& out_merged_side) noexcept {
        out_slots = {};
        out_merged_side = 1;
        switch (mode) {
        case MouseHandOverride::Off:
            return false;
        case MouseHandOverride::ForceLeft:
            out_slots[0] = pc_snap;
            out_slots[1] = pc_snap;
            out_merged_side = 0;
            return true;
        case MouseHandOverride::SwapLR:
            out_slots[0] = pc_snap;
            out_slots[1] = {};
            out_merged_side = 0;
            return true;
        case MouseHandOverride::ForceRight:
        case MouseHandOverride::RightHybrid:
        case MouseHandOverride::Auto:
        default:
            out_slots[0] = pc_snap;
            out_slots[1] = pc_snap;
            out_merged_side = 1;
            return true;
        }
    }

    static bool ResolveRoutedSnaps(const std::array<SensorSnapshot, 2>& raw,
                                   MouseHandOverride mode, int last_active_side,
                                   std::array<SensorSnapshot, 2>& out_slots,
                                   std::size_t& out_merged_side) noexcept {
        out_slots = {};
        out_merged_side = 1;
        switch (mode) {
        case MouseHandOverride::Off:
            return false;
        case MouseHandOverride::ForceRight:
            if (!raw[1].connected) {
                return false;
            }
            out_slots[0] = raw[1];
            out_slots[1] = raw[1];
            out_merged_side = 1;
            return true;
        case MouseHandOverride::ForceLeft:
            if (!raw[0].connected) {
                return false;
            }
            out_slots[0] = raw[0];
            out_slots[1] = raw[0];
            out_merged_side = 0;
            return true;
        case MouseHandOverride::SwapLR:
            out_slots[0] = raw[1];
            out_slots[1] = raw[0];
            if (!out_slots[0].connected && !out_slots[1].connected) {
                return false;
            }
            out_merged_side = (last_active_side == 1 && out_slots[0].connected)
                                  ? 0
                                  : (out_slots[1].connected ? 1 : 0);
            return true;
        case MouseHandOverride::RightHybrid:
            if (!raw[1].connected) {
                return false;
            }
            out_slots[0] = {};
            out_slots[1] = raw[1];
            out_merged_side = 1;
            return true;
        case MouseHandOverride::Auto:
        default:
            out_slots = raw;
            if (!out_slots[0].connected && !out_slots[1].connected) {
                return false;
            }
            out_merged_side = (last_active_side == 0 && out_slots[0].connected)
                                  ? 0
                                  : (out_slots[1].connected ? 1 : 0);
            return true;
        }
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
    s32 pc_pending_dx{0};
    s32 pc_pending_dy{0};
    u32 pc_buttons{0};
    u64 pc_sample_seq{0};
    bool pc_has_activity{false};
    std::atomic<bool> game_wants_mouse{false};
    std::atomic<bool> sensor_enabled{true};
    std::atomic<int> sensitivity_percent{100};
    std::atomic<int> hand_override{static_cast<int>(MouseHandOverride::Auto)};
    std::atomic<int> mouse_source{static_cast<int>(MouseSource::AutoPhysicalThenPc)};
    std::atomic<bool> pc_click_mapping{true};
    std::atomic<bool> pc_capture_enabled{true};
    std::atomic<bool> pc_window_active{false};
};

}
