// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <cstdint>
#include <memory>
#include <mutex>
#include <span>
#include <string>
#include <vector>

#include "common/input.h"

struct SDL_Gamepad;
struct SDL_Joystick;

namespace InputCommon {

bool IsRenHDrumBuilt();

bool IsRenHDrumLoaded();

enum class RenHDrumLoadStatus {
    Loaded,
    Missing,
    Incompatible,
};

struct RenHDrumLoadInfo {
    RenHDrumLoadStatus status{RenHDrumLoadStatus::Missing};
    std::uint32_t found_version{};
    std::uint32_t required_version{};
};

struct RenHDrumCandidateOutcome {
    bool opened{};
    bool has_version_symbol{};
    std::uint32_t version{};
    bool has_required_symbols{};
    bool has_matching_layout{};
};

bool IsRenHDrumAbiCompatible(std::uint32_t found_version, std::uint32_t required_version);

RenHDrumLoadInfo ResolveRenHDrumLoadInfo(std::span<const RenHDrumCandidateOutcome> candidates,
                                         std::uint32_t required_version);

RenHDrumLoadInfo GetRenHDrumLoadInfo();

inline constexpr std::int64_t XboxDirectHoldUs = 2'000'000;

std::array<std::uint16_t, 2> ExpireXboxDirectTriggers(std::array<std::uint16_t, 2> levels,
                                                      std::int64_t last_sample_us,
                                                      std::int64_t now_us);

int GetRenHDrumConnectedTransport();

int GetRenHDrumConnectedKind();

int GetRenHDrumXboxTriggers();

bool GetRenHDrumXboxNeedsRawInput();

struct RenHDrumOption {
    std::string key;
    std::string label;
    std::string help;
    std::vector<std::string> choices;
    int kind{};
    int min{};
    int max{};
    int step{};
    int def{};
    unsigned devices{};
    int tier{};
    int link{};
    std::string requires_key;
};

struct RenHDrumRawOption {
    const char* key{};
    const char* label{};
    const char* help{};
    const char* choices{};
    int kind{};
    int min{};
    int max{};
    int step{};
    int def{};
    unsigned devices{};
    int tier{};
    int link{};
    int requires_row{-1};
    std::uint32_t flags{};
};

inline constexpr std::uint32_t RenHDrumOptionFlagNeedsGameLayer = 1u;
inline constexpr std::uint32_t RenHDrumOptionFlagNeedsGameAudio = 2u;
inline constexpr std::uint32_t RenHDrumOptionFlagLegacy = 4u;

std::vector<RenHDrumOption> FilterRenHDrumOptions(std::span<const RenHDrumRawOption> raw_options);

std::vector<RenHDrumOption> GetRenHDrumOptions();

class RenHDrumPad {
public:
    static std::shared_ptr<RenHDrumPad> Create(SDL_Joystick* joystick, SDL_Gamepad* gamepad);

    ~RenHDrumPad();

    RenHDrumPad(const RenHDrumPad&) = delete;
    RenHDrumPad& operator=(const RenHDrumPad&) = delete;

    void Shutdown();

    bool IsActive() const;

    bool Vibrate(std::int64_t now_us, bool is_right, const Common::Input::VibrationStatus& status);

    void Tick(std::int64_t now_us);

private:
    struct Impl;
    explicit RenHDrumPad(std::unique_ptr<Impl> impl_);

    std::unique_ptr<Impl> impl;
};

struct RenHDrumDevice {
    std::uint16_t vendor_id;
    std::uint16_t product_id;
    const char* official_name;
    const char* features;
    enum class Kind { Switch, DualSense } kind;
};

const std::vector<RenHDrumDevice>& RenHDrumDeviceList();

}
