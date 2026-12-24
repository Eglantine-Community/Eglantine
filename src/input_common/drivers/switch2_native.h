// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <atomic>
#include <cstdint>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

#include "common/polyfill_thread.h"
#include "input_common/input_engine.h"

namespace Sw2Bridge {
class Runtime;
}

namespace InputCommon {

enum class Sw2RumbleTestKind : int {
    LeftSweep = 0,
    RightSweep = 1,
    Pro2Sweep = 2,
    BothSyncSweep = 3,
    Chime1Up = 4,
    ChimeCoin = 5,
    Checkup5Part = 6,
};

bool IsSwitch2NativeConnected();
std::string GetSwitch2NativeStatusSummary();
void TriggerSwitch2ActiveScan(std::uint32_t duration_ms = 6000);
bool RunSwitch2RumbleTest(Sw2RumbleTestKind kind);
void StopSwitch2RumbleAll();

class Switch2Native final : public InputEngine {
public:
    explicit Switch2Native(std::string input_engine_);
    ~Switch2Native() override;

    Common::Input::DriverResult SetVibration(
        const PadIdentifier& identifier,
        const Common::Input::VibrationStatus& vibration) override;

    bool IsVibrationEnabled(const PadIdentifier& identifier) override;
    bool IsVibrationStreamed(const PadIdentifier& identifier) override;
    bool HoldsVibration(const PadIdentifier& identifier,
                        Common::Input::VibrationSide side) override;

    std::vector<Common::ParamPackage> GetInputDevices() const override;
    ButtonMapping GetButtonMappingForDevice(const Common::ParamPackage& params) override;
    AnalogMapping GetAnalogMappingForDevice(const Common::ParamPackage& params) override;
    MotionMapping GetMotionMappingForDevice(const Common::ParamPackage& params) override;
    Common::Input::ButtonNames GetUIName(const Common::ParamPackage& params) const override;

    void TriggerActiveScan(std::uint32_t duration_ms = 6000);
    bool StartRumbleTest(Sw2RumbleTestKind kind);
    void StopAllRumble();
    bool HasConnectedController() const;
    std::string GetStatusSummary() const;

private:
    enum class PadType : std::size_t {
        None = 0,
        Left = 1,
        Right = 2,
        Pro2 = 3,
        GameCube = 4,
        ThirdParty = 5,
        Dual = 6,
    };

    struct SlotBinding {
        bool occupied{false};
        std::uint32_t bridge_slot{0};
        std::uint64_t device_key{0};
        std::uint32_t kind{0};
        std::uint32_t transport{0};
        PadType pad_type{PadType::None};
        std::size_t port{0};
        std::uint64_t last_seq{0};
        std::uint8_t has_rumble{0};
        float ci_ms{15.0f};
        float polling_hz{0.0f};
        std::string name;
    };

    static constexpr std::size_t MaxPorts = 8;

    PadIdentifier MakeIdentifier(std::size_t port, PadType type) const;
    Common::ParamPackage MakeParamPackage(std::size_t port, PadType type) const;
    void PollThread(std::stop_token st);
    int FindBridgeSlotForIdentifier(const PadIdentifier& identifier) const;

    std::unique_ptr<Sw2Bridge::Runtime> runtime;
    mutable std::mutex bindings_mutex;
    std::array<SlotBinding, 16> bindings{};
    std::jthread poll_thread;
    std::jthread test_thread;
    std::atomic<std::uint32_t> test_generation{0};
};

}
