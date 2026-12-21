// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "sw2_bridge_runtime.h"

#ifdef _WIN32
#include "platform/win/sw2_win_ble.h"
#include "platform/win/sw2_win_usb.h"
#endif

namespace Sw2Bridge {

struct Runtime::Impl {
    bool started{false};
#ifdef _WIN32
    Win::WinBleTransport ble;
    Win::WinUsbTransport usb;
#endif
};

Runtime::Runtime() : impl_(std::make_unique<Impl>()) {}
Runtime::~Runtime() {
    Stop();
}

void Runtime::Start(const std::string& storage_dir_utf8) {
    if (impl_->started) {
        return;
    }
    if (!storage_dir_utf8.empty()) {
        sw2_bridge_set_storage_dir(storage_dir_utf8.c_str());
    }
    impl_->started = true;
#ifdef _WIN32
    impl_->ble.Start();
    impl_->usb.Start();
#endif
}

void Runtime::Stop() {
    if (!impl_->started) {
        return;
    }
    impl_->started = false;
#ifdef _WIN32
    impl_->usb.Stop();
    impl_->ble.Stop();
#endif
}

void Runtime::TriggerActiveScan(uint32_t duration_ms) {
    if (!impl_->started) {
        return;
    }
#ifdef _WIN32
    impl_->ble.TriggerActiveScan(duration_ms);
#else
    (void)duration_ms;
#endif
}

void Runtime::WakeRumbleSlot(uint32_t slot_index) {
    if (!impl_->started) {
        return;
    }
#ifdef _WIN32
    impl_->ble.WakeRumbleSlot(slot_index);
    impl_->usb.WakeRumbleSlot(slot_index);
#else
    (void)slot_index;
#endif
}

void Runtime::WakeAllRumble() {
    if (!impl_->started) {
        return;
    }
#ifdef _WIN32
    impl_->ble.WakeAllRumble();
    impl_->usb.WakeAllRumble();
#endif
}

} // namespace Sw2Bridge
