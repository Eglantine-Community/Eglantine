// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#ifdef ENABLE_SW2_NATIVE_CONTROLLERS

#include <array>
#include <cmath>
#include <cstdint>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "common/joycon2_mouse.h"
#include "sw2_input_bridge.h"

namespace {

Sw2ControllerRegistration MakeTestReg(uint64_t key, uint32_t kind, uint16_t pid,
                                      uint32_t transport, float ci_ms = 15.0f) {
    Sw2ControllerRegistration reg{};
    reg.device_key = key;
    reg.vendor_id = SW2_NINTENDO_VID;
    reg.product_id = pid;
    reg.kind = kind;
    reg.transport = transport;
    reg.ci_ms = ci_ms;
    reg.conn_latency = 0;
    reg.has_rumble_handle = 1;
    reg.primary_cal = {2048, 2048, 1400, 1400, 1400, 1400, 1, {0, 0, 0}};
    reg.secondary_cal = {2048, 2048, 1400, 1400, 1400, 1400, 1, {0, 0, 0}};
    return reg;
}

}

TEST_CASE("Switch2Native: BLE vs USB Pro 2 button parity (including C, GL, GR)",
          "[input_common][switch2]") {
    CHECK(sw2_bridge_abi_version() == SW2_BRIDGE_ABI_VERSION);
    CHECK(sw2_bridge_pro2_report09_buttons(0x02, 0x20, 0x1C) ==
          (SW2_BTN_A | SW2_BTN_ZL | SW2_BTN_C | SW2_BTN_GL | SW2_BTN_GR));
}

TEST_CASE("Switch2Native: 40-bit HD Rumble 2 encoder frequency clamp & noise floor",
          "[input_common][switch2]") {
    std::array<uint8_t, 5> f_silent{};
    sw2_bridge_encode_hd_rumble2_frame(0.0005f, 160.0f, 0.0008f, 320.0f, 2, 1.0f, f_silent.data());
    const uint64_t w_silent =
        static_cast<uint64_t>(f_silent[0]) | (static_cast<uint64_t>(f_silent[1]) << 8) |
        (static_cast<uint64_t>(f_silent[2]) << 16) | (static_cast<uint64_t>(f_silent[3]) << 24) |
        (static_cast<uint64_t>(f_silent[4]) << 32);
    CHECK(((w_silent >> 10) & 0x3FFu) == 0u);
    CHECK(((w_silent >> 30) & 0x3FFu) == 0u);

    std::array<uint8_t, 5> f_clamp{};
    sw2_bridge_encode_hd_rumble2_frame(0.8f, 160.0f, 0.8f, 7048.0f, 2, 1.0f, f_clamp.data());
    const uint64_t w_clamp =
        static_cast<uint64_t>(f_clamp[0]) | (static_cast<uint64_t>(f_clamp[1]) << 8) |
        (static_cast<uint64_t>(f_clamp[2]) << 16) | (static_cast<uint64_t>(f_clamp[3]) << 24) |
        (static_cast<uint64_t>(f_clamp[4]) << 32);
    CHECK((w_clamp & 0x3FFu) == 385u);
    CHECK(((w_clamp >> 20) & 0x3FFu) == 812u);
    const uint32_t lf_amp = static_cast<uint32_t>((w_clamp >> 10) & 0x3FFu);
    const uint32_t hf_amp = static_cast<uint32_t>((w_clamp >> 30) & 0x3FFu);
    CHECK(lf_amp + hf_amp <= 1002u);

    std::array<uint8_t, 5> f_boost{};
    sw2_bridge_encode_hd_rumble2_frame(0.05f, 160.0f, 0.0f, 320.0f, 2, 1.0f, f_boost.data());
    const uint64_t w_boost =
        static_cast<uint64_t>(f_boost[0]) | (static_cast<uint64_t>(f_boost[1]) << 8) |
        (static_cast<uint64_t>(f_boost[2]) << 16) | (static_cast<uint64_t>(f_boost[3]) << 24) |
        (static_cast<uint64_t>(f_boost[4]) << 32);
    const uint32_t subtle_lf = static_cast<uint32_t>((w_boost >> 10) & 0x3FFu);
    CHECK(subtle_lf >= 300u);
    CHECK(subtle_lf <= 450u);
}

TEST_CASE("Switch2Native: 30s dual Joy-Con 2 steady 0x70 3-slot delivery & rolling Hz",
          "[input_common][switch2]") {
    const auto reg_l = MakeTestReg(0x990000000001ULL, SW2_KIND_JOYCON2_LEFT, SW2_PID_JOYCON2_LEFT,
                                   SW2_TRANSPORT_BLE, 15.0f);
    const auto reg_r = MakeTestReg(0x990000000002ULL, SW2_KIND_JOYCON2_RIGHT, SW2_PID_JOYCON2_RIGHT,
                                   SW2_TRANSPORT_BLE, 15.0f);
    const int32_t slot_l_i = sw2_bridge_register_device(&reg_l);
    const int32_t slot_r_i = sw2_bridge_register_device(&reg_r);
    REQUIRE(slot_l_i >= 0);
    REQUIRE(slot_r_i >= 0);
    const uint32_t slot_l = static_cast<uint32_t>(slot_l_i);
    const uint32_t slot_r = static_cast<uint32_t>(slot_r_i);
    sw2_bridge_reset_rumble_diagnostics(slot_l);
    sw2_bridge_reset_rumble_diagnostics(slot_r);

    sw2_bridge_set_test_mode(true);
    std::array<uint8_t, 63> rx_rpt{};
    std::array<uint8_t, SW2_USB_PRO2_RUMBLE_SIZE> pkt_l{};
    std::array<uint8_t, SW2_USB_PRO2_RUMBLE_SIZE> pkt_r{};
    uint8_t exp_seq_l = 0;
    uint8_t exp_seq_r = 0;

    for (uint64_t tick = 0; tick < 2000; ++tick) {
        const uint64_t t_us = (tick + 1) * 15'000ULL;
        REQUIRE(sw2_bridge_ingest_report(slot_l, 0x05, rx_rpt.data(), rx_rpt.size(), t_us));
        REQUIRE(sw2_bridge_ingest_report(slot_r, 0x05, rx_rpt.data(), rx_rpt.size(), t_us));

        const float amp = 0.45f + 0.35f * std::sin(static_cast<float>(tick) * 0.05f);
        const float freq = 100.0f + 200.0f * (static_cast<float>(tick) / 2000.0f);
        REQUIRE(sw2_bridge_submit_test_vibration(slot_l, SW2_RUMBLE_SIDE_LEFT, amp, freq,
                                                 amp * 0.5f, freq * 2.0f, 2, 1.0f, t_us));
        REQUIRE(sw2_bridge_submit_test_vibration(slot_r, SW2_RUMBLE_SIDE_RIGHT, amp, freq,
                                                 amp * 0.5f, freq * 2.0f, 2, 1.0f, t_us));
        REQUIRE(sw2_bridge_submit_vibration(slot_l, SW2_RUMBLE_SIDE_LEFT, 0.0f, 160.0f, 0.0f,
                                            320.0f, 0, 1.0f, t_us + 100));

        bool act_l = false, neu_l = false, act_r = false, neu_r = false;
        const size_t len_l = sw2_bridge_build_rumble_packet(slot_l, t_us + 200, pkt_l.data(),
                                                            pkt_l.size(), &act_l, &neu_l);
        const size_t len_r = sw2_bridge_build_rumble_packet(slot_r, t_us + 200, pkt_r.data(),
                                                            pkt_r.size(), &act_r, &neu_r);
        REQUIRE(len_l == SW2_BLE_JC2_RUMBLE_SIZE);
        REQUIRE(len_r == SW2_BLE_JC2_RUMBLE_SIZE);
        REQUIRE(act_l);
        REQUIRE(!neu_l);
        REQUIRE(act_r);
        REQUIRE(!neu_r);
        REQUIRE(pkt_l[0] == 0x00u);
        REQUIRE(pkt_l[1] == (0x70u | exp_seq_l));
        REQUIRE(pkt_r[1] == (0x70u | exp_seq_r));
        exp_seq_l = static_cast<uint8_t>((exp_seq_l + 1u) & 0x0Fu);
        exp_seq_r = static_cast<uint8_t>((exp_seq_r + 1u) & 0x0Fu);
        sw2_bridge_record_rumble_tx(slot_l, true, 30, pkt_l.data(), len_l, neu_l);
        sw2_bridge_record_rumble_tx(slot_r, true, 30, pkt_r.data(), len_r, neu_r);
    }
    sw2_bridge_set_test_mode(false);

    const uint64_t burst_t = 2000ULL * 15'000ULL + 95'000ULL;
    for (uint64_t b = 0; b < 6; ++b) {
        REQUIRE(sw2_bridge_ingest_report(slot_l, 0x05, rx_rpt.data(), rx_rpt.size(),
                                         burst_t + b * 200ULL));
    }
    CHECK(sw2_bridge_recommended_ble_pace_us(slot_l, burst_t + 2'000ULL) == 15'000u);

    Sw2RumbleDiagnostics diag_l{};
    Sw2RumbleDiagnostics diag_r{};
    REQUIRE(sw2_bridge_get_rumble_diagnostics(slot_l, &diag_l));
    REQUIRE(sw2_bridge_get_rumble_diagnostics(slot_r, &diag_r));
    CHECK(diag_l.packets_sent == 2000u);
    CHECK(diag_r.packets_sent == 2000u);
    CHECK(diag_l.packets_dedup_skipped == 0u);
    CHECK(diag_l.packets_rx_paused == 0u);
    CHECK(diag_l.neutral_interleaved == 0u);
    CHECK(diag_r.neutral_interleaved == 0u);
    CHECK(diag_l.packets_dropped == 0u);
    CHECK(diag_r.packets_dropped == 0u);
    CHECK(diag_l.polling_hz < 120.0f);
    CHECK(diag_l.burst_count == 1u);
    CHECK(diag_r.burst_count == 0u);

    sw2_bridge_unregister_device(slot_l);
    sw2_bridge_unregister_device(slot_r);
}

TEST_CASE("Switch2Native: NSO GameCube 057E:2073 power-off guard & 1s idle watchdog",
          "[input_common][switch2]") {
    const auto reg_gc = MakeTestReg(0x990000002073ULL, SW2_KIND_NSO_GAMECUBE,
                                    SW2_PID_NSO_GAMECUBE, SW2_TRANSPORT_BLE, 15.0f);
    const int32_t slot_gc_i = sw2_bridge_register_device(&reg_gc);
    REQUIRE(slot_gc_i >= 0);
    const uint32_t slot_gc = static_cast<uint32_t>(slot_gc_i);
    REQUIRE(sw2_bridge_submit_vibration(slot_gc, SW2_RUMBLE_SIDE_BOTH, 0.8f, 160.0f, 0.8f, 320.0f,
                                        2, 1.0f, 100'000ULL));
    bool prio = true;
    CHECK(!sw2_bridge_has_rumble_work(slot_gc, &prio));
    std::array<uint8_t, SW2_USB_PRO2_RUMBLE_SIZE> pkt{};
    bool act = true, neu = false;
    CHECK(sw2_bridge_build_rumble_packet(slot_gc, 115'000ULL, pkt.data(), pkt.size(), &act, &neu) ==
          0u);
    sw2_bridge_unregister_device(slot_gc);

    const auto reg_l = MakeTestReg(0x990000002067ULL, SW2_KIND_JOYCON2_LEFT,
                                   SW2_PID_JOYCON2_LEFT, SW2_TRANSPORT_BLE, 15.0f);
    const int32_t slot_l_i = sw2_bridge_register_device(&reg_l);
    REQUIRE(slot_l_i >= 0);
    const uint32_t slot_l = static_cast<uint32_t>(slot_l_i);
    REQUIRE(sw2_bridge_submit_vibration(slot_l, SW2_RUMBLE_SIDE_LEFT, 0.6f, 160.0f, 0.4f, 320.0f,
                                        2, 1.0f, 100'000ULL));
    REQUIRE(sw2_bridge_build_rumble_packet(slot_l, 115'000ULL, pkt.data(), pkt.size(), &act,
                                           &neu) == SW2_BLE_JC2_RUMBLE_SIZE);
    CHECK(act);
    CHECK(!neu);

    for (uint64_t i = 0; i < 3; ++i) {
        CHECK(sw2_bridge_build_rumble_packet(slot_l, 1'200'000ULL + i * 15'000ULL, pkt.data(),
                                             pkt.size(), &act, &neu) == SW2_BLE_JC2_RUMBLE_SIZE);
        CHECK(!act);
        CHECK(neu);
    }
    CHECK(sw2_bridge_build_rumble_packet(slot_l, 1'260'000ULL, pkt.data(), pkt.size(), &act,
                                         &neu) == 0u);
    sw2_bridge_unregister_device(slot_l);
}

TEST_CASE("Switch2Native: JoyCon2MouseHub dual-side delta accumulation, lift-off & sensitivity",
          "[hid_core][switch2][mouse]") {
    auto& hub = Common::Input::JoyCon2MouseHub::Instance();
    hub.SetConnected(0, 0, false);
    hub.SetConnected(0, 1, false);
    hub.SetSensorEnabled(true);
    hub.SetSensitivityPercent(100);
    CHECK(!hub.HasAnyConnectedSensor(0));
    CHECK(hub.IsSensorEnabled());
    CHECK(hub.GetSensitivityPercent() == 100);

    hub.SetSensitivityPercent(5);
    CHECK(hub.GetSensitivityPercent() == 10);
    hub.SetSensitivityPercent(999);
    CHECK(hub.GetSensitivityPercent() == 400);
    hub.SetSensitivityPercent(100);

    hub.ReportSample(0, 0, 12, -8, 120, 40, true, 0x01u);
    hub.ReportSample(0, 0, 4, 2, 125, 42, true, 0x01u);
    hub.ReportSample(0, 0, 99, 99, 10, 5, false, 0x00u);
    hub.ReportSample(0, 1, -20, 15, 130, 50, true, 0x02u);

    CHECK(hub.HasAnyConnectedSensor(0));
    CHECK(hub.GetLastActiveSide(0) == 1);

    const auto left = hub.Consume(0, 0);
    CHECK(left.connected);
    CHECK(!left.on_surface);
    CHECK(left.delta_x == 16);
    CHECK(left.delta_y == -6);
    CHECK(left.sample_seq >= 3u);

    const auto left_after = hub.Consume(0, 0);
    CHECK(left_after.delta_x == 0);
    CHECK(left_after.delta_y == 0);

    const auto right = hub.Consume(0, 1);
    CHECK(right.connected);
    CHECK(right.on_surface);
    CHECK(right.delta_x == -20);
    CHECK(right.delta_y == 15);
    CHECK(right.buttons == 0x02u);

    hub.SetConnected(0, 0, false);
    hub.SetConnected(0, 1, false);
    CHECK(!hub.HasAnyConnectedSensor(0));
    const auto cleared = hub.Consume(0, 1);
    CHECK(!cleared.connected);
    CHECK(!cleared.on_surface);
}

#endif
