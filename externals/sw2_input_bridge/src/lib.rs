// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

//! Cross-platform Switch 2 controller bridge core (flat C ABI).
//!
//! Phase 1 verified protocol sources (in `_refs/`):
//! - Report `0x05` layout & buttons: `_refs/switch2_controller_research/hid_reports.md:32-94`,
//!   `_refs/fritchii_v65/drivers/switch2_driver.cpp:46-71,1406-1600`,
//!   `_refs/Switch2Connect/src/controller.py:1460` (magnetometer at `0x19..0x1E`).
//! - USB Report `0x09` button parity: `_refs/procon2-mac/Sources/procon2/InputReport.swift:6-33`,
//!   `_refs/switch2_controller_research/hid_reports.md:166-191`,
//!   `_refs/fritchii_v65/drivers/switch2_driver.cpp:111-169`.
//! - NSO GameCube Report `0x0A`: `_refs/switch2_controller_research/hid_reports.md:194-219`.
//! - Left/Right Joy-Con 2 stick junk-byte guard:
//!   `_refs/joycon2android/docs/protocol.md:110-124`,
//!   `_refs/joycon2android/feature/connection/data/src/main/kotlin/com/joegec/joycon2android/connection/PacketParser.kt:48,84-89`.
//! - Dynamic stick calibration & smooth 0%..20% radial deadzone:
//!   `_refs/JoyCon2Windows/src-tauri/src/core/calibration.rs:14-100`.

use std::cell::UnsafeCell;
use std::collections::{HashMap, HashSet, VecDeque};
use std::ffi::{c_char, CStr};
use std::fs;
use std::path::PathBuf;
use std::sync::atomic::{fence, AtomicBool, AtomicU16, AtomicU32, AtomicU64, Ordering};
use std::sync::{Mutex, OnceLock};

pub const SW2_BRIDGE_ABI_VERSION: u32 = 2;
pub const SW2_MAX_SLOTS: usize = 16;
pub const SW2_MAX_SERIAL_LEN: usize = 32;
pub const SW2_MAX_NAME_LEN: usize = 64;
pub const SW2_USB_PRO2_RUMBLE_SIZE: usize = 43;
pub const SW2_BLE_PRO2_RUMBLE_SIZE: usize = 33;
pub const SW2_BLE_JC2_RUMBLE_SIZE: usize = 17;
pub const SW2_DIAG_RAW_PKT_COUNT: usize = 3;
pub const SW2_DIAG_UUID_LEN: usize = 48;

pub const SW2_RUMBLE_SIDE_BOTH: u32 = 0;
pub const SW2_RUMBLE_SIDE_LEFT: u32 = 1;
pub const SW2_RUMBLE_SIDE_RIGHT: u32 = 2;

pub const SW2_BLE_HEALTH_NORMAL: u8 = 0;
pub const SW2_BLE_HEALTH_GUARDED: u8 = 1;
pub const SW2_BLE_HEALTH_STARVED: u8 = 2;

pub const SW2_SCAN_MODE_AUTO_STOP: u32 = 0;
pub const SW2_SCAN_MODE_ALWAYS_SCAN: u32 = 1;
pub const SW2_SCAN_MODE_MANUAL: u32 = 2;

pub const SW2_SCAN_REASON_IDLE: u32 = 0;
pub const SW2_SCAN_REASON_STARTUP: u32 = 1;
pub const SW2_SCAN_REASON_MANUAL: u32 = 2;
pub const SW2_SCAN_REASON_RECOVERY: u32 = 3;
pub const SW2_SCAN_REASON_ALWAYS: u32 = 4;

const SW2_SCAN_STARTUP_TIMEOUT_US: u64 = 45_000_000;
const SW2_SCAN_RECOVERY_TIMEOUT_US: u64 = 45_000_000;
const SW2_SCAN_MANUAL_DEFAULT_US: u64 = 45_000_000;
const SW2_SCAN_PAIR_IDLE_TIMEOUT_US: u64 = 45_000_000;

// Verified HD Rumble 2 constants (Clean-Slate 1:1 Transplant from dkb-pc-recomp & mkw-recomp):
// - 40-bit frequency/amplitude law, 0x70 | (seq & 0x0F) 3-sample header, 33B dual-block packet,
//   and 5 ms ring-log 3-slot resampler:
//   _refs/working_recomp/dkb-pc-recomp/runtime/switch2_proto.h:246-344
//   _refs/working_recomp/mkw-recomp/runtime/input/switch2_proto.h:243-341
//   _refs/working_recomp/dkb-pc-recomp/runtime/switch2.c:28-29,382-423
// - Safe Joy-Con 2 LRA amplitude ceiling (<= 450/1023) preventing voice-coil clipping:
//   _refs/libjoy2/crates/joy2-protocol/src/rumble.rs:27,191-197
//   _refs/Switch2Connect/src/controller.py:1555 (NATIVE_RUMBLE_AMP_CAP = 29000 >> 6 = 453)
const HD_RUMBLE2_DEFAULT_LF_FREQ_CODE: u16 = 385; // 160.0 Hz
const HD_RUMBLE2_DEFAULT_HF_FREQ_CODE: u16 = 481; // 320.0 Hz
const HD_RUMBLE2_MAX_AMP_CODE: u16 = 1023;
const HD_RUMBLE2_NOISE_FLOOR: f32 = 0.001;
const HD_RUMBLE2_CONSOLE_CAP: f32 = 0.98;
const HD_RUMBLE2_JC2_MAX_SAFE_AMP: u16 = 450; // <= 450/1023 (libjoy2 rumble.rs:27, Switch2Connect 453)
const HD_RUMBLE2_JC2_HEADROOM: f32 = 450.0 / (1023.0 * HD_RUMBLE2_CONSOLE_CAP); // Exact 450 ceiling at 100% gain
const HD_RUMBLE2_PRO2_HEADROOM: f32 = 1.00; // Full range (<= 1002/1023) for Pro Controller 2
const HD_RUMBLE2_SILENCE_BURST: u8 = 3; // 3x silent packets after stop (dkb-pc-recomp switch2.c:419)
const BLE_TICK_PACE_US: u32 = 15_000; // Exact 15 ms (66.7 Hz) 3x5ms packet tick (dkb-pc-recomp switch2_win.c:656)
const BLE_BURST_GAP_US: u64 = 35_000; // Diagnostic only: RX gap > 35 ms increments burst_count
// 5 ms ring-log 3-slot resampler constants (dkb-pc-recomp switch2_proto.h:313-315, switch2.c:29)
const S2_RUMBLE_SLOT_US: u64 = 5_000;
const S2_RUMBLE_BACKLOG: u64 = 5;
const S2_RUMBLE_LOG_LEN: usize = 64;
const S2_HD_LAG_US: u64 = 10_000; // 10 ms lookback so all 3x5ms slots are ready with low latency
// 1 s idle silence watchdog preventing 2000 ms hanging rumble on loading screens / focus loss
// (_refs/RenHDrum/src/nintendo2/pro2.rs:13, docs/research/11-switch2-hd-rumble.md:171-191)
const HD_RUMBLE2_IDLE_WATCHDOG_US: u64 = 1_000_000;

pub const SW2_NINTENDO_VID: u16 = 0x057E;
pub const SW2_PID_JOYCON2_RIGHT: u16 = 0x2066;
pub const SW2_PID_JOYCON2_LEFT: u16 = 0x2067;
pub const SW2_PID_PRO_CONTROLLER2: u16 = 0x2069;
pub const SW2_PID_NSO_GAMECUBE: u16 = 0x2073;

pub const SW2_KIND_UNKNOWN: u32 = 0;
pub const SW2_KIND_JOYCON2_LEFT: u32 = 1;
pub const SW2_KIND_JOYCON2_RIGHT: u32 = 2;
pub const SW2_KIND_PRO_CONTROLLER2: u32 = 3;
pub const SW2_KIND_NSO_GAMECUBE: u32 = 4;
pub const SW2_KIND_THIRD_PARTY_SW2: u32 = 5;

pub const SW2_TRANSPORT_NONE: u32 = 0;
pub const SW2_TRANSPORT_BLE: u32 = 1;
pub const SW2_TRANSPORT_USB: u32 = 2;
pub const SW2_TRANSPORT_BLE_WINUSB_HCI: u32 = 3;
const BLE_WINUSB_HCI_PACE_US: u32 = 8_000;

// Canonical Report 0x05 button bits (_refs/fritchii_v65/drivers/switch2_driver.cpp:46-71)
pub const SW2_BTN_Y: u32 = 0x0000_0001;
pub const SW2_BTN_X: u32 = 0x0000_0002;
pub const SW2_BTN_B: u32 = 0x0000_0004;
pub const SW2_BTN_A: u32 = 0x0000_0008;
pub const SW2_BTN_SR_R: u32 = 0x0000_0010;
pub const SW2_BTN_SL_R: u32 = 0x0000_0020;
pub const SW2_BTN_R: u32 = 0x0000_0040;
pub const SW2_BTN_ZR: u32 = 0x0000_0080;
pub const SW2_BTN_MINUS: u32 = 0x0000_0100;
pub const SW2_BTN_PLUS: u32 = 0x0000_0200;
pub const SW2_BTN_R_STICK: u32 = 0x0000_0400;
pub const SW2_BTN_L_STICK: u32 = 0x0000_0800;
pub const SW2_BTN_HOME: u32 = 0x0000_1000;
pub const SW2_BTN_CAPTURE: u32 = 0x0000_2000;
pub const SW2_BTN_C: u32 = 0x0000_4000;
pub const SW2_BTN_DOWN: u32 = 0x0001_0000;
pub const SW2_BTN_UP: u32 = 0x0002_0000;
pub const SW2_BTN_RIGHT: u32 = 0x0004_0000;
pub const SW2_BTN_LEFT: u32 = 0x0008_0000;
pub const SW2_BTN_SR_L: u32 = 0x0010_0000;
pub const SW2_BTN_SL_L: u32 = 0x0020_0000;
pub const SW2_BTN_L: u32 = 0x0040_0000;
pub const SW2_BTN_ZL: u32 = 0x0080_0000;
pub const SW2_BTN_GR: u32 = 0x0100_0000;
pub const SW2_BTN_GL: u32 = 0x0200_0000;

// Verified IMU sensitivity constants (_refs/fritchii_v65/drivers/switch2_driver.cpp:40-42)
const ACCEL_LSB_PER_G: f32 = 4096.0;
const GYRO_LSB_PER_DPS_PRO: f32 = 14.285_714;
const GYRO_LSB_PER_DPS_JOYCON: f32 = 16.384;
// Verified optical surface contact threshold (_refs/fritchii_v65/drivers/switch2_driver.cpp:1515)
const SURFACE_MAX_THRESHOLD: u16 = 1000;

#[repr(C)]
#[derive(Clone, Copy, Debug)]
pub struct Sw2StickCal {
    pub center_x: u16,
    pub center_y: u16,
    pub min_x: u16,
    pub max_x: u16,
    pub min_y: u16,
    pub max_y: u16,
    pub valid: u8,
    pub _pad: [u8; 3],
}

impl Default for Sw2StickCal {
    fn default() -> Self {
        Self {
            center_x: 2048,
            center_y: 2048,
            min_x: 1448,
            max_x: 1448,
            min_y: 1448,
            max_y: 1448,
            valid: 0,
            _pad: [0; 3],
        }
    }
}

#[repr(C)]
#[derive(Clone, Copy)]
pub struct Sw2ControllerRegistration {
    pub device_key: u64,
    pub vendor_id: u16,
    pub product_id: u16,
    pub kind: u32,
    pub transport: u32,
    pub ci_ms: f32,
    pub conn_latency: u16,
    pub has_rumble_handle: u8,
    pub _pad: u8,
    pub primary_cal: Sw2StickCal,
    pub secondary_cal: Sw2StickCal,
    pub serial: [c_char; SW2_MAX_SERIAL_LEN],
    pub name: [c_char; SW2_MAX_NAME_LEN],
}

#[repr(C)]
#[derive(Clone, Copy)]
pub struct Sw2ControllerSnapshot {
    pub seq: u64,
    pub timestamp_us: u64,
    pub device_key: u64,
    pub slot_index: u32,
    pub kind: u32,
    pub transport: u32,
    pub buttons: u32,
    pub vendor_id: u16,
    pub product_id: u16,
    pub connected: u8,
    pub battery_percent: u8,
    pub charging: u8,
    pub has_rumble_handle: u8,
    pub battery_mv: u16,
    pub player_hint: u8,
    pub stick_junk_guarded: u8,

    pub left_stick_x: f32,
    pub left_stick_y: f32,
    pub right_stick_x: f32,
    pub right_stick_y: f32,
    pub raw_left_x: u16,
    pub raw_left_y: u16,
    pub raw_right_x: u16,
    pub raw_right_y: u16,

    pub left_trigger: f32,
    pub right_trigger: f32,

    pub accel_x: f32,
    pub accel_y: f32,
    pub accel_z: f32,
    pub gyro_x: f32,
    pub gyro_y: f32,
    pub gyro_z: f32,
    pub imu_delta_us: u64,

    pub mag_raw_x: i16,
    pub mag_raw_y: i16,
    pub mag_raw_z: i16,
    pub mag_valid: u8,
    pub _mag_pad: u8,

    pub mouse_x: i16,
    pub mouse_y: i16,
    pub mouse_dx: i16,
    pub mouse_dy: i16,
    pub mouse_quality: u16,
    pub mouse_surface: u16,
    pub mouse_on_surface: u8,
    pub mouse_present: u8,
    pub _mouse_pad: [u8; 2],

    pub ci_ms: f32,
    pub polling_hz: f32,
    pub conn_latency: u16,
    pub _link_pad: u16,
    pub last_input_gap_us: u64,

    pub serial: [c_char; SW2_MAX_SERIAL_LEN],
    pub name: [c_char; SW2_MAX_NAME_LEN],
}

impl Default for Sw2ControllerSnapshot {
    fn default() -> Self {
        Self {
            seq: 0,
            timestamp_us: 0,
            device_key: 0,
            slot_index: 0,
            kind: SW2_KIND_UNKNOWN,
            transport: SW2_TRANSPORT_NONE,
            buttons: 0,
            vendor_id: 0,
            product_id: 0,
            connected: 0,
            battery_percent: 100,
            charging: 0,
            has_rumble_handle: 0,
            battery_mv: 0,
            player_hint: 0xFF,
            stick_junk_guarded: 0,
            left_stick_x: 0.0,
            left_stick_y: 0.0,
            right_stick_x: 0.0,
            right_stick_y: 0.0,
            raw_left_x: 2048,
            raw_left_y: 2048,
            raw_right_x: 2048,
            raw_right_y: 2048,
            left_trigger: 0.0,
            right_trigger: 0.0,
            accel_x: 0.0,
            accel_y: 0.0,
            accel_z: 0.0,
            gyro_x: 0.0,
            gyro_y: 0.0,
            gyro_z: 0.0,
            imu_delta_us: 0,
            mag_raw_x: 0,
            mag_raw_y: 0,
            mag_raw_z: 0,
            mag_valid: 0,
            _mag_pad: 0,
            mouse_x: 0,
            mouse_y: 0,
            mouse_dx: 0,
            mouse_dy: 0,
            mouse_quality: 0,
            mouse_surface: 0,
            mouse_on_surface: 0,
            mouse_present: 0,
            _mouse_pad: [0; 2],
            ci_ms: 0.0,
            polling_hz: 0.0,
            conn_latency: 0,
            _link_pad: 0,
            last_input_gap_us: 0,
            serial: [0; SW2_MAX_SERIAL_LEN],
            name: [0; SW2_MAX_NAME_LEN],
        }
    }
}

/// Dynamic stick calibration matching `_refs/JoyCon2Windows/src-tauri/src/core/calibration.rs:14-100`
/// layered over SPI factory/user calibration (`_refs/fritchii_v65/drivers/switch2_ble_winrt.cpp:289-312`).
#[derive(Clone, Copy, Debug)]
struct DynamicStickState {
    center_x: f32,
    center_y: f32,
    min_x: f32,
    max_x: f32,
    min_y: f32,
    max_y: f32,
    auto_center_samples: u32,
    auto_sum_x: f32,
    auto_sum_y: f32,
    center_captured: bool,
    last_good_x: u16,
    last_good_y: u16,
    has_last_good: bool,
}

impl DynamicStickState {
    fn from_cal(cal: Sw2StickCal) -> Self {
        let valid = cal.valid != 0
            && (1024..=3072).contains(&cal.center_x)
            && (1024..=3072).contains(&cal.center_y)
            && cal.min_x >= 300
            && cal.max_x >= 300
            && cal.min_y >= 300
            && cal.max_y >= 300;
        if valid {
            let cx = f32::from(cal.center_x);
            let cy = f32::from(cal.center_y);
            Self {
                center_x: cx,
                center_y: cy,
                min_x: (cx - f32::from(cal.min_x)).max(100.0),
                max_x: (cx + f32::from(cal.max_x)).min(4000.0),
                min_y: (cy - f32::from(cal.min_y)).max(100.0),
                max_y: (cy + f32::from(cal.max_y)).min(4000.0),
                auto_center_samples: 0,
                auto_sum_x: 0.0,
                auto_sum_y: 0.0,
                center_captured: true,
                last_good_x: cal.center_x,
                last_good_y: cal.center_y,
                has_last_good: true,
            }
        } else {
            Self {
                center_x: 2048.0,
                center_y: 2048.0,
                min_x: 600.0,
                max_x: 3496.0,
                min_y: 600.0,
                max_y: 3496.0,
                auto_center_samples: 0,
                auto_sum_x: 0.0,
                auto_sum_y: 0.0,
                center_captured: false,
                last_good_x: 2048,
                last_good_y: 2048,
                has_last_good: false,
            }
        }
    }

    fn request_recenter(&mut self) {
        self.auto_center_samples = 0;
        self.auto_sum_x = 0.0;
        self.auto_sum_y = 0.0;
        self.center_captured = false;
    }

    fn normalize(&mut self, raw_x: u16, raw_y: u16, deadzone_percent: f32) -> (f32, f32, bool) {
        // Guard against corrupted all-0x000 / all-0xFFF stick packets
        if (raw_x == 0 && raw_y == 0) || (raw_x == 0x0FFF && raw_y == 0x0FFF) {
            let (gx, gy) = if self.has_last_good {
                (self.last_good_x, self.last_good_y)
            } else {
                (self.center_x as u16, self.center_y as u16)
            };
            let (nx, ny) = self.normalize_clean(gx, gy, deadzone_percent);
            return (nx, ny, true);
        }

        self.last_good_x = raw_x;
        self.last_good_y = raw_y;
        self.has_last_good = true;

        // Auto-capture resting center from first 8 centered samples if no SPI calibration was valid
        if !self.center_captured {
            if (1200..=2900).contains(&raw_x) && (1200..=2900).contains(&raw_y) {
                self.auto_sum_x += f32::from(raw_x);
                self.auto_sum_y += f32::from(raw_y);
                self.auto_center_samples += 1;
                if self.auto_center_samples >= 8 {
                    self.center_x =
                        (self.auto_sum_x / self.auto_center_samples as f32).clamp(1200.0, 2900.0);
                    self.center_y =
                        (self.auto_sum_y / self.auto_center_samples as f32).clamp(1200.0, 2900.0);
                    self.center_captured = true;
                }
            }
        }

        // Dynamic travel bound expansion (_refs/JoyCon2Windows/src-tauri/src/core/calibration.rs:35-48)
        let fx = f32::from(raw_x);
        let fy = f32::from(raw_y);
        if raw_x > 100 && fx < self.min_x {
            self.min_x = fx;
        }
        if raw_x < 4000 && fx > self.max_x {
            self.max_x = fx;
        }
        if raw_y > 100 && fy < self.min_y {
            self.min_y = fy;
        }
        if raw_y < 4000 && fy > self.max_y {
            self.max_y = fy;
        }

        let (nx, ny) = self.normalize_clean(raw_x, raw_y, deadzone_percent);
        (nx, ny, false)
    }

    fn normalize_clean(&self, raw_x: u16, raw_y: u16, deadzone_percent: f32) -> (f32, f32) {
        let nx = normalize_axis(f32::from(raw_x), self.center_x, self.min_x, self.max_x);
        let ny = normalize_axis(f32::from(raw_y), self.center_y, self.min_y, self.max_y);

        let safe_dz = if deadzone_percent.is_finite() {
            deadzone_percent.clamp(0.0, 20.0)
        } else {
            5.0
        };
        let dz = safe_dz / 100.0;
        let mag = (nx * nx + ny * ny).sqrt();
        if mag <= dz || mag == 0.0 {
            return (0.0, 0.0);
        }
        let clamped_mag = mag.min(1.0);
        let scaled_mag = ((clamped_mag - dz) / (1.0 - dz).max(0.01)).clamp(0.0, 1.0);
        let scale = scaled_mag / mag;
        ((nx * scale).clamp(-1.0, 1.0), (ny * scale).clamp(-1.0, 1.0))
    }
}

#[inline]
fn normalize_axis(raw: f32, center: f32, min: f32, max: f32) -> f32 {
    if raw >= center {
        let span = (max - center).max(1.0);
        ((raw - center) / span).clamp(0.0, 1.0)
    } else {
        let span = (center - min).max(1.0);
        -((center - raw) / span).clamp(0.0, 1.0)
    }
}

#[inline]
fn read_u16_le(data: &[u8], off: usize) -> u16 {
    u16::from_le_bytes([data[off], data[off + 1]])
}

#[inline]
fn read_i16_le(data: &[u8], off: usize) -> i16 {
    i16::from_le_bytes([data[off], data[off + 1]])
}

#[inline]
fn read_u32_le(data: &[u8], off: usize) -> u32 {
    u32::from_le_bytes([data[off], data[off + 1], data[off + 2], data[off + 3]])
}

#[inline]
fn unpack_stick_12bit(data: &[u8], off: usize) -> (u16, u16) {
    let v = (data[off] as u32) | ((data[off + 1] as u32) << 8) | ((data[off + 2] as u32) << 16);
    ((v & 0x0FFF) as u16, ((v >> 12) & 0x0FFF) as u16)
}

/// Verified USB Pro Controller 2 Report 0x09 button parity mapper:
/// - `_refs/procon2-mac/Sources/procon2/InputReport.swift:6-33`
/// - `_refs/switch2_controller_research/hid_reports.md:184-191`
/// - `_refs/fritchii_v65/drivers/switch2_driver.cpp:111-137`
#[inline]
pub fn pro2_report09_buttons_to_canonical(b0: u8, b1: u8, b2: u8) -> u32 {
    let mut v = 0u32;
    if (b0 & 0x01) != 0 {
        v |= SW2_BTN_B;
    }
    if (b0 & 0x02) != 0 {
        v |= SW2_BTN_A;
    }
    if (b0 & 0x04) != 0 {
        v |= SW2_BTN_Y;
    }
    if (b0 & 0x08) != 0 {
        v |= SW2_BTN_X;
    }
    if (b0 & 0x10) != 0 {
        v |= SW2_BTN_R;
    }
    if (b0 & 0x20) != 0 {
        v |= SW2_BTN_ZR;
    }
    if (b0 & 0x40) != 0 {
        v |= SW2_BTN_PLUS;
    }
    if (b0 & 0x80) != 0 {
        v |= SW2_BTN_R_STICK;
    }

    if (b1 & 0x01) != 0 {
        v |= SW2_BTN_DOWN;
    }
    if (b1 & 0x02) != 0 {
        v |= SW2_BTN_RIGHT;
    }
    if (b1 & 0x04) != 0 {
        v |= SW2_BTN_LEFT;
    }
    if (b1 & 0x08) != 0 {
        v |= SW2_BTN_UP;
    }
    if (b1 & 0x10) != 0 {
        v |= SW2_BTN_L;
    }
    if (b1 & 0x20) != 0 {
        v |= SW2_BTN_ZL;
    }
    if (b1 & 0x40) != 0 {
        v |= SW2_BTN_MINUS;
    }
    if (b1 & 0x80) != 0 {
        v |= SW2_BTN_L_STICK;
    }

    if (b2 & 0x01) != 0 {
        v |= SW2_BTN_HOME;
    }
    if (b2 & 0x02) != 0 {
        v |= SW2_BTN_CAPTURE;
    }
    if (b2 & 0x04) != 0 {
        v |= SW2_BTN_GR;
    }
    if (b2 & 0x08) != 0 {
        v |= SW2_BTN_GL;
    }
    if (b2 & 0x10) != 0 {
        v |= SW2_BTN_C;
    }
    v
}

/// Verified NSO GameCube Report 0x0A button mapper:
/// - `_refs/switch2_controller_research/hid_reports.md:212-219`
#[inline]
fn gc_report0a_buttons_to_canonical(b0: u8, b1: u8, b2: u8) -> u32 {
    let mut v = 0u32;
    if (b0 & 0x01) != 0 {
        v |= SW2_BTN_B;
    }
    if (b0 & 0x02) != 0 {
        v |= SW2_BTN_A;
    }
    if (b0 & 0x04) != 0 {
        v |= SW2_BTN_Y;
    }
    if (b0 & 0x08) != 0 {
        v |= SW2_BTN_X;
    }
    if (b0 & 0x10) != 0 {
        v |= SW2_BTN_R; // GameCube Z -> R
    }
    if (b0 & 0x20) != 0 {
        v |= SW2_BTN_ZR; // GameCube R click -> ZR
    }
    if (b0 & 0x40) != 0 {
        v |= SW2_BTN_PLUS;
    }
    if (b0 & 0x80) != 0 {
        v |= SW2_BTN_R_STICK;
    }

    if (b1 & 0x01) != 0 {
        v |= SW2_BTN_DOWN;
    }
    if (b1 & 0x02) != 0 {
        v |= SW2_BTN_RIGHT;
    }
    if (b1 & 0x04) != 0 {
        v |= SW2_BTN_LEFT;
    }
    if (b1 & 0x08) != 0 {
        v |= SW2_BTN_UP;
    }
    if (b1 & 0x10) != 0 {
        v |= SW2_BTN_ZL;
    }
    if (b1 & 0x20) != 0 {
        v |= SW2_BTN_L;
    }
    if (b1 & 0x40) != 0 {
        v |= SW2_BTN_MINUS;
    }
    if (b1 & 0x80) != 0 {
        v |= SW2_BTN_L_STICK;
    }

    if (b2 & 0x01) != 0 {
        v |= SW2_BTN_HOME;
    }
    if (b2 & 0x02) != 0 {
        v |= SW2_BTN_CAPTURE;
    }
    if (b2 & 0x10) != 0 {
        v |= SW2_BTN_C;
    }
    v
}

/// Accurate Switch 2 / Joy-Con 2 battery voltage curve
/// (`_refs/Joy2Win-vgamepad/controllers/battery.py:17-41`):
/// Input report `0x05` offset `0x1F` reads ~0.6 V below true Li-ion cell voltage
/// (`2700 mV = 0%`, `3000 mV = 10%`, `3300 mV = 75%`, `3600 mV = 100%`).
#[inline]
fn battery_mv_to_percent(mv: u16) -> u8 {
    if mv == 0 || !(2400..=4200).contains(&mv) {
        return 100;
    }
    const CURVE: [(u32, u32); 4] = [(2700, 0), (3000, 10), (3300, 75), (3600, 100)];
    let v = u32::from(mv);
    if v <= CURVE[0].0 {
        return 0;
    }
    if v >= CURVE[3].0 {
        return 100;
    }
    for w in CURVE.windows(2) {
        let (lo_mv, lo_pct) = w[0];
        let (hi_mv, hi_pct) = w[1];
        if v <= hi_mv {
            let num = (v - lo_mv) * (hi_pct - lo_pct);
            let den = hi_mv - lo_mv;
            return ((lo_pct + (num + den / 2) / den).min(100)) as u8;
        }
    }
    100
}

/// Lock-free SeqLock container per controller slot.
/// Zero cross-slot locks on the hot input ingestion and reader paths.
struct SeqLockSnapshot {
    version: AtomicU64,
    data: UnsafeCell<Sw2ControllerSnapshot>,
}

unsafe impl Sync for SeqLockSnapshot {}

impl SeqLockSnapshot {
    fn new() -> Self {
        Self {
            version: AtomicU64::new(0),
            data: UnsafeCell::new(Sw2ControllerSnapshot::default()),
        }
    }

    fn write(&self, value: Sw2ControllerSnapshot) {
        let v = self.version.load(Ordering::Relaxed);
        self.version.store(v.wrapping_add(1), Ordering::Release);
        fence(Ordering::Release);
        unsafe {
            *self.data.get() = value;
        }
        fence(Ordering::Release);
        self.version.store(v.wrapping_add(2), Ordering::Release);
    }

    fn read(&self) -> Option<Sw2ControllerSnapshot> {
        for _ in 0..8 {
            let v1 = self.version.load(Ordering::Acquire);
            if (v1 & 1) != 0 {
                std::hint::spin_loop();
                continue;
            }
            fence(Ordering::Acquire);
            let snap = unsafe { *self.data.get() };
            fence(Ordering::Acquire);
            let v2 = self.version.load(Ordering::Acquire);
            if v1 == v2 {
                return Some(snap);
            }
        }
        None
    }
}

struct SlotWriterState {
    snapshot: Sw2ControllerSnapshot,
    left_stick: DynamicStickState,
    right_stick: DynamicStickState,
    prev_report_us: u64,
    rx_window_us: VecDeque<u64>, // 1-second rolling window for burst-immune polling Hz
    mouse_seen: bool,
    prev_mouse_x: i16,
    prev_mouse_y: i16,
}

impl Default for SlotWriterState {
    fn default() -> Self {
        Self {
            snapshot: Sw2ControllerSnapshot::default(),
            left_stick: DynamicStickState::from_cal(Sw2StickCal::default()),
            right_stick: DynamicStickState::from_cal(Sw2StickCal::default()),
            prev_report_us: 0,
            rx_window_us: VecDeque::with_capacity(128),
            mouse_seen: false,
            prev_mouse_x: 0,
            prev_mouse_y: 0,
        }
    }
}

#[repr(C)]
#[derive(Clone, Copy, Debug)]
pub struct Sw2RumbleDiagnostics {
    pub packets_sent: u64,
    pub packets_dropped: u64,
    pub packets_dedup_skipped: u64,
    pub packets_rx_paused: u64,
    pub write_errors: u64,
    pub avg_write_us: u64,
    pub max_write_us: u64,
    pub neutral_interleaved: u64,
    pub last_input_gap_us: u64,
    pub max_input_gap_us: u64,
    pub burst_count: u64,
    pub ci_ms: f32,
    pub effective_hz: f32,
    pub polling_hz: f32,
    pub pace_us: u32,
    pub conn_latency: u16,
    pub last_packet_id: u8,
    pub health_state: u8,
    pub first_raw_count: u8,
    pub first_raw_len: u8,
    pub _pad: [u8; 2],
    pub first_raw_pkts: [[u8; SW2_USB_PRO2_RUMBLE_SIZE]; SW2_DIAG_RAW_PKT_COUNT],
    pub rumble_uuid: [c_char; SW2_DIAG_UUID_LEN],
}

impl Default for Sw2RumbleDiagnostics {
    fn default() -> Self {
        Self {
            packets_sent: 0,
            packets_dropped: 0,
            packets_dedup_skipped: 0,
            packets_rx_paused: 0,
            write_errors: 0,
            avg_write_us: 0,
            max_write_us: 0,
            neutral_interleaved: 0,
            last_input_gap_us: 0,
            max_input_gap_us: 0,
            burst_count: 0,
            ci_ms: 0.0,
            effective_hz: 0.0,
            polling_hz: 0.0,
            pace_us: BLE_TICK_PACE_US,
            conn_latency: 0,
            last_packet_id: 0,
            health_state: SW2_BLE_HEALTH_NORMAL,
            first_raw_count: 0,
            first_raw_len: 0,
            _pad: [0; 2],
            first_raw_pkts: [[0; SW2_USB_PRO2_RUMBLE_SIZE]; SW2_DIAG_RAW_PKT_COUNT],
            rumble_uuid: [0; SW2_DIAG_UUID_LEN],
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct HdRumble2Frame {
    lf_freq: u16,
    lf_amp: u16,
    hf_freq: u16,
    hf_amp: u16,
}

impl Default for HdRumble2Frame {
    fn default() -> Self {
        Self {
            lf_freq: HD_RUMBLE2_DEFAULT_LF_FREQ_CODE,
            lf_amp: 0,
            hf_freq: HD_RUMBLE2_DEFAULT_HF_FREQ_CODE,
            hf_amp: 0,
        }
    }
}

impl HdRumble2Frame {
    #[inline]
    fn is_active(self) -> bool {
        self.lf_amp > 0 || self.hf_amp > 0
    }

    /// Packs four 10-bit values into a 5-byte LE HD Rumble 2 sample frame
    /// (`_refs/fritchii_v65/drivers/switch2_rumble.cpp:139-151`).
    #[inline]
    fn pack(self) -> [u8; 5] {
        let word: u64 = ((self.lf_freq & 0x3FF) as u64)
            | (((self.lf_amp & 0x3FF) as u64) << 10)
            | (((self.hf_freq & 0x3FF) as u64) << 20)
            | (((self.hf_amp & 0x3FF) as u64) << 30);
        [
            (word & 0xFF) as u8,
            ((word >> 8) & 0xFF) as u8,
            ((word >> 16) & 0xFF) as u8,
            ((word >> 24) & 0xFF) as u8,
            ((word >> 32) & 0xFF) as u8,
        ]
    }
}

/// Console-verified 10-bit frequency decoding (`_refs/fritchii_v65/drivers/switch2_rumble.cpp:63-65`).
#[inline]
fn decode_freq_10bit(code: u16) -> f32 {
    110.0f32 * ((code as f32 - 333.0f32) / 96.0f32).exp2()
}

/// Console-verified 10-bit frequency encoding clamped to 9.935..3500.0 Hz (code 812),
/// nearest-Hz rounding (`_refs/fritchii_v65/drivers/switch2_rumble.cpp:76-94`).
#[inline]
fn encode_freq_10bit(hz: f32, default_code: u16) -> u16 {
    if !hz.is_finite() || hz <= 0.0 {
        return default_code;
    }
    let clamped = hz.clamp(9.935, 3500.0);
    let mut c = (96.0 * clamped.log2() - 318.010_53) as i32;
    if c > 0x3FE {
        return if c > 0x3FF { 0x3FF } else { c as u16 };
    }
    if c < 0 {
        c = 0;
    }
    let lo = c as u16;
    let hi = (c + 1) as u16;
    if (decode_freq_10bit(hi) - clamped).abs() < (decode_freq_10bit(lo) - clamped).abs() {
        hi
    } else {
        lo
    }
}

/// Console-verified 10-bit linear amplitude encoding (`_refs/fritchii_v65/drivers/switch2_rumble.cpp:97-111`).
#[inline]
fn encode_amp_10bit(a: f32) -> u16 {
    if !a.is_finite() || a <= 0.0 {
        return 0;
    }
    if a >= 1.0 {
        return HD_RUMBLE2_MAX_AMP_CODE;
    }
    let c = (a * 1023.0) as i32;
    if c > 0x3FE {
        return HD_RUMBLE2_MAX_AMP_CODE;
    }
    let err_hi = (((c + 1) as f32) / 1023.0 - a).abs();
    let err_lo = ((c as f32) / 1023.0 - a).abs();
    if err_hi < err_lo {
        (c + 1) as u16
    } else {
        c as u16
    }
}

/// Verified Switch 2 HD Rumble 2 encoder combining:
/// - `_refs/working_recomp/dkb-pc-recomp/runtime/switch2_proto.h:260-281` (40-bit log-freq law & 0.98 cap)
/// - `_refs/RenHDrum/src/nintendo2/pro2.rs:212-222` (`mode2_amp`: `min(1, 3.5 * a^0.75)` for Switch 2 Mode 2,
///   linear `a` for Switch 1 Mode 0)
/// - `_refs/libjoy2/crates/joy2-protocol/src/rumble.rs:27` & `_refs/Switch2Connect/src/controller.py:831,1555`
///   (hard `<= 450/1023` combined LF+HF safe Joy-Con 2 ceiling enforced LAST even at 150% Strength + 100% Weak Boost).
fn encode_hd_rumble2_frame_internal(
    low_amp: f32,
    low_freq: f32,
    high_amp: f32,
    high_freq: f32,
    nx2_mode: i32,
    headroom: f32,
    user_gain: f32,
    weak_boost: f32,
) -> HdRumble2Frame {
    let mut la = if low_amp.is_finite() { low_amp.max(0.0) } else { 0.0 };
    let mut ha = if high_amp.is_finite() { high_amp.max(0.0) } else { 0.0 };
    if la <= HD_RUMBLE2_NOISE_FLOOR {
        la = 0.0;
    }
    if ha <= HD_RUMBLE2_NOISE_FLOOR {
        ha = 0.0;
    }

    let gain = if user_gain.is_finite() {
        user_gain.clamp(0.0, 1.5)
    } else {
        1.0
    };
    let wb = if weak_boost.is_finite() {
        weak_boost.clamp(0.0, 1.0)
    } else {
        0.0
    };

    let shape = |a: f32| -> f32 {
        if a <= HD_RUMBLE2_NOISE_FLOOR {
            return 0.0;
        }
        let base = if nx2_mode == 2 {
            (3.5 * a.powf(0.75)).min(1.0)
        } else {
            a.min(1.0)
        };
        let boosted = if wb > 0.0 && base < 0.35 {
            let t = ((0.35 - base) / 0.35).clamp(0.0, 1.0);
            let knee = t * t * (3.0 - 2.0 * t);
            let lifted = 0.35 * (base / 0.35).powf(0.55);
            base + (lifted - base) * wb * knee
        } else {
            base
        };
        let scaled = boosted * gain;
        if gain > 1.0 && scaled > 0.85 {
            0.85 + 0.15 * ((scaled - 0.85) / 0.15).tanh()
        } else {
            scaled.clamp(0.0, 1.0)
        }
    };

    la = shape(la);
    ha = shape(ha);

    let eff_headroom = headroom.clamp(0.1, 1.0);
    let budget = HD_RUMBLE2_CONSOLE_CAP * eff_headroom;
    let sum = la + ha;
    let k = if sum > 1.0 {
        budget / sum
    } else {
        budget
    };
    la *= k;
    ha *= k;

    let mut lf_amp = encode_amp_10bit(la);
    let mut hf_amp = encode_amp_10bit(ha);
    let max_total: u16 = if headroom < 0.6 {
        HD_RUMBLE2_JC2_MAX_SAFE_AMP
    } else {
        1002
    };
    let total = u32::from(lf_amp) + u32::from(hf_amp);
    if total > u32::from(max_total) {
        let scale = f32::from(max_total) / (total as f32);
        lf_amp = ((f32::from(lf_amp) * scale).floor() as u16).min(max_total);
        hf_amp = ((f32::from(hf_amp) * scale).floor() as u16).min(max_total.saturating_sub(lf_amp));
    }
    let lf_freq = if lf_amp > 0 {
        encode_freq_10bit(low_freq, HD_RUMBLE2_DEFAULT_LF_FREQ_CODE)
    } else {
        HD_RUMBLE2_DEFAULT_LF_FREQ_CODE
    };
    let hf_freq = if hf_amp > 0 {
        encode_freq_10bit(high_freq, HD_RUMBLE2_DEFAULT_HF_FREQ_CODE)
    } else {
        HD_RUMBLE2_DEFAULT_HF_FREQ_CODE
    };
    HdRumble2Frame {
        lf_freq,
        lf_amp,
        hf_freq,
        hf_amp,
    }
}

/// Per-channel 5 ms chronological ring-log resampler ported 1:1 from
/// `_refs/working_recomp/dkb-pc-recomp/runtime/switch2_proto.h:308-344`:
/// - Records each submitted `(now_us, HdRumble2Frame)` in a 64-entry ring buffer.
/// - Every 15 ms BLE tick pulls 3 exact 5 ms samples `[s0, s1, s2]` in time order
///   for `0x70 | (seq & 0x0F)` (so sustained tones hold smoothly for 15 ms AND 5 ms
///   game pulses play at full 200 Hz temporal accuracy).
/// - ZERO invented dedup, ZERO rx_pause, ZERO exponential slew.
#[derive(Clone, Copy, Debug)]
struct ChannelDspState {
    current_frame: HdRumble2Frame,
    active: bool,
    last_submit_us: u64,
    log_t: [u64; S2_RUMBLE_LOG_LEN],
    log_f: [HdRumble2Frame; S2_RUMBLE_LOG_LEN],
    log_n: u64,
    cur_next: u64,
    cur_end: u64,
    cur_now: HdRumble2Frame,
}

impl Default for ChannelDspState {
    fn default() -> Self {
        Self {
            current_frame: HdRumble2Frame::default(),
            active: false,
            last_submit_us: 0,
            log_t: [0; S2_RUMBLE_LOG_LEN],
            log_f: [HdRumble2Frame::default(); S2_RUMBLE_LOG_LEN],
            log_n: 0,
            cur_next: 0,
            cur_end: 0,
            cur_now: HdRumble2Frame::default(),
        }
    }
}

impl ChannelDspState {
    fn submit(
        &mut self,
        low_amp: f32,
        low_freq: f32,
        high_amp: f32,
        high_freq: f32,
        nx2_mode: i32,
        user_gain: f32,
        weak_boost: f32,
        headroom: f32,
        now_us: u64,
    ) {
        let frame = encode_hd_rumble2_frame_internal(
            low_amp, low_freq, high_amp, high_freq, nx2_mode, headroom, user_gain, weak_boost,
        );
        self.current_frame = frame;
        self.active = frame.is_active();
        self.last_submit_us = now_us;
        let idx = (self.log_n as usize) % S2_RUMBLE_LOG_LEN;
        self.log_t[idx] = now_us;
        self.log_f[idx] = frame;
        self.log_n = self.log_n.wrapping_add(1);
    }

    fn reset_stop(&mut self) {
        self.current_frame = HdRumble2Frame::default();
        self.active = false;
        self.last_submit_us = 0;
        self.cur_now = HdRumble2Frame::default();
        self.cur_next = self.log_n;
        self.cur_end = 0;
    }

    /// Pulls 3 chronological 5 ms samples matching `s2_rumble_resync` + 3x `s2_rumble_slot`
    /// (`_refs/working_recomp/dkb-pc-recomp/runtime/switch2_proto.h:324-344`).
    fn sample_3_slots(&mut self, now_us: u64) -> [HdRumble2Frame; 3] {
        // Silence watchdog: if game stops submitting for >= 1 s without sending 0.0, auto-stop
        // cleanly so motors never hang on loading screens (_refs/RenHDrum/src/nintendo2/pro2.rs:13).
        if self.active
            && self.last_submit_us > 0
            && now_us.saturating_sub(self.last_submit_us) >= HD_RUMBLE2_IDLE_WATCHDOG_US
        {
            self.reset_stop();
            return [HdRumble2Frame::default(); 3];
        }
        if !self.active && self.cur_next >= self.log_n && !self.cur_now.is_active() {
            return [HdRumble2Frame::default(); 3];
        }
        // Resync cursor if more than 1 packet behind/ahead (switch2_proto.h:341-344)
        let pkt_span = 3 * S2_RUMBLE_SLOT_US;
        let want = now_us.saturating_sub(S2_HD_LAG_US + pkt_span);
        if self.cur_end == 0 || self.cur_end + pkt_span < want || self.cur_end > want + pkt_span {
            self.cur_end = want;
        }
        let late = S2_RUMBLE_BACKLOG * S2_RUMBLE_SLOT_US;
        let mut out = [HdRumble2Frame::default(); 3];
        for slot_i in 0..3 {
            self.cur_end = self.cur_end.saturating_add(S2_RUMBLE_SLOT_US);
            let end = self.cur_end;
            if self.cur_next > self.log_n {
                self.cur_next = self.log_n;
            } else if self.log_n - self.cur_next > S2_RUMBLE_LOG_LEN as u64 {
                self.cur_next = self.log_n - S2_RUMBLE_LOG_LEN as u64;
            }
            while self.cur_next < self.log_n {
                let i = (self.cur_next as usize) % S2_RUMBLE_LOG_LEN;
                if self.log_t[i] > end && self.log_n > 1 {
                    // If this is the very first sample right after a fresh submit within the lag
                    // window, allow immediate playback instead of waiting 20 ms for latency!
                    if self.cur_now.is_active() {
                        break;
                    }
                }
                if self.cur_next + 1 < self.log_n {
                    let next_i = ((self.cur_next + 1) as usize) % S2_RUMBLE_LOG_LEN;
                    if self.log_t[next_i].saturating_add(late) < end {
                        self.cur_next += 1;
                        continue;
                    }
                }
                let cand = self.log_f[i];
                self.cur_next += 1;
                if cand != self.cur_now {
                    self.cur_now = cand;
                    break;
                }
            }
            out[slot_i] = if self.cur_now.is_active() {
                self.cur_now
            } else if self.active {
                self.current_frame
            } else {
                HdRumble2Frame::default()
            };
        }
        out
    }

    #[inline]
    fn frame(&mut self, now_us: u64) -> HdRumble2Frame {
        if self.active
            && self.last_submit_us > 0
            && now_us.saturating_sub(self.last_submit_us) >= HD_RUMBLE2_IDLE_WATCHDOG_US
        {
            self.reset_stop();
            return HdRumble2Frame::default();
        }
        if self.active {
            self.current_frame
        } else {
            HdRumble2Frame::default()
        }
    }
}

struct SlotRumbleState {
    left: ChannelDspState,
    right: ChannelDspState,
    packet_id: u8, // Independent 4-bit rolling counter (0..15), incremented ONLY on actual TX
    silence_remaining: u8,
    was_active: bool,
    edge_pending: bool,
    last_pace_us: u32,
    // Diagnostics
    packets_sent: u64,
    packets_dropped: u64,
    write_errors: u64,
    write_us_sum: u64,
    max_write_us: u64,
    neutral_interleaved: u64,
    max_input_gap_us: u64,
    first_tx_us: u64,
    last_tx_us: u64,
    first_raw_count: u8,
    first_raw_len: u8,
    first_raw_pkts: [[u8; SW2_USB_PRO2_RUMBLE_SIZE]; SW2_DIAG_RAW_PKT_COUNT],
    rumble_uuid: [c_char; SW2_DIAG_UUID_LEN],
}

impl Default for SlotRumbleState {
    fn default() -> Self {
        Self {
            left: ChannelDspState::default(),
            right: ChannelDspState::default(),
            packet_id: 0,
            silence_remaining: 0,
            was_active: false,
            edge_pending: false,
            last_pace_us: BLE_TICK_PACE_US,
            packets_sent: 0,
            packets_dropped: 0,
            write_errors: 0,
            write_us_sum: 0,
            max_write_us: 0,
            neutral_interleaved: 0,
            max_input_gap_us: 0,
            first_tx_us: 0,
            last_tx_us: 0,
            first_raw_count: 0,
            first_raw_len: 0,
            first_raw_pkts: [[0; SW2_USB_PRO2_RUMBLE_SIZE]; SW2_DIAG_RAW_PKT_COUNT],
            rumble_uuid: [0; SW2_DIAG_UUID_LEN],
        }
    }
}

impl SlotRumbleState {
    fn reset_diagnostics(&mut self) {
        self.last_pace_us = BLE_TICK_PACE_US;
        self.packets_sent = 0;
        self.packets_dropped = 0;
        self.write_errors = 0;
        self.write_us_sum = 0;
        self.max_write_us = 0;
        self.neutral_interleaved = 0;
        self.max_input_gap_us = 0;
        self.first_tx_us = 0;
        self.last_tx_us = 0;
        self.first_raw_count = 0;
        self.first_raw_len = 0;
        self.first_raw_pkts = [[0; SW2_USB_PRO2_RUMBLE_SIZE]; SW2_DIAG_RAW_PKT_COUNT];
    }

    #[inline]
    fn has_active_channel(&self, kind: u32) -> bool {
        match kind {
            SW2_KIND_JOYCON2_LEFT => self.left.active,
            SW2_KIND_JOYCON2_RIGHT => self.right.active,
            _ => self.left.active || self.right.active,
        }
    }
}

struct ControllerSlot {
    occupied: AtomicBool,
    device_key: AtomicU64,
    kind: AtomicU32,
    transport: AtomicU32,
    deadzone_bits: AtomicU32, // f32 bits, 0.0..20.0
    ci_ms_bits: AtomicU32,    // lock-free telemetry for adaptive BLE cadence
    polling_hz_bits: AtomicU32, // rolling 1-second RX packet count
    conn_latency: AtomicU16,
    last_input_gap_us: AtomicU64,
    max_input_gap_us_atomic: AtomicU64,
    burst_count: AtomicU64,   // RX gaps > 35 ms
    last_report_us: AtomicU64,
    rx_seq: AtomicU64,        // Monotonic incoming RX notification counter
    seqlock: SeqLockSnapshot,
    writer: Mutex<SlotWriterState>,
    rumble: Mutex<SlotRumbleState>, // Strictly per-slot isolated rumble state (ZERO cross-slot lock)
}

impl ControllerSlot {
    fn new() -> Self {
        Self {
            occupied: AtomicBool::new(false),
            device_key: AtomicU64::new(0),
            kind: AtomicU32::new(SW2_KIND_UNKNOWN),
            transport: AtomicU32::new(SW2_TRANSPORT_NONE),
            deadzone_bits: AtomicU32::new(5.0f32.to_bits()),
            ci_ms_bits: AtomicU32::new(15.0f32.to_bits()),
            polling_hz_bits: AtomicU32::new(0.0f32.to_bits()),
            conn_latency: AtomicU16::new(0),
            last_input_gap_us: AtomicU64::new(0),
            max_input_gap_us_atomic: AtomicU64::new(0),
            burst_count: AtomicU64::new(0),
            last_report_us: AtomicU64::new(0),
            rx_seq: AtomicU64::new(0),
            seqlock: SeqLockSnapshot::new(),
            writer: Mutex::new(SlotWriterState::default()),
            rumble: Mutex::new(SlotRumbleState::default()),
        }
    }
}

struct ScanState {
    mode: u32,
    scanning: bool,
    reason: u32,
    deadline_us: u64,
    last_now_us: u64,
    manual_start_ble_count: u32,
    expected_startup_keys: HashSet<u64>,
    missing_keys: HashSet<u64>,
    intentional_sleep_keys: HashSet<u64>,
}

impl Default for ScanState {
    fn default() -> Self {
        Self {
            mode: SW2_SCAN_MODE_AUTO_STOP,
            scanning: false,
            reason: SW2_SCAN_REASON_IDLE,
            deadline_us: 0,
            last_now_us: 0,
            manual_start_ble_count: 0,
            expected_startup_keys: HashSet::new(),
            missing_keys: HashSet::new(),
            intentional_sleep_keys: HashSet::new(),
        }
    }
}

struct BridgeCore {
    slots: [ControllerSlot; SW2_MAX_SLOTS],
    reg_lock: Mutex<()>,
    storage_dir: Mutex<Option<PathBuf>>,
    player_hints: Mutex<HashMap<u64, u8>>,
    test_mode_active: AtomicBool,
    weak_boost_bits: AtomicU32,
    scan: Mutex<ScanState>,
    is_scanning_atomic: AtomicBool,
    scan_reason_atomic: AtomicU32,
    scan_mode_atomic: AtomicU32,
    scan_deadline_us_atomic: AtomicU64,
}

impl BridgeCore {
    fn new() -> Self {
        Self {
            slots: std::array::from_fn(|_| ControllerSlot::new()),
            reg_lock: Mutex::new(()),
            storage_dir: Mutex::new(None),
            player_hints: Mutex::new(HashMap::new()),
            test_mode_active: AtomicBool::new(false),
            weak_boost_bits: AtomicU32::new(0.0f32.to_bits()),
            scan: Mutex::new(ScanState::default()),
            is_scanning_atomic: AtomicBool::new(false),
            scan_reason_atomic: AtomicU32::new(SW2_SCAN_REASON_IDLE),
            scan_mode_atomic: AtomicU32::new(SW2_SCAN_MODE_AUTO_STOP),
            scan_deadline_us_atomic: AtomicU64::new(0),
        }
    }

    fn ble_connected_breakdown(&self) -> (u32, u32, u32, u32) {
        let mut total_ble = 0u32;
        let mut jc_left = 0u32;
        let mut jc_right = 0u32;
        let mut full_pads = 0u32;
        for s in &self.slots {
            if !s.occupied.load(Ordering::Acquire) {
                continue;
            }
            let tr = s.transport.load(Ordering::Acquire);
            if tr != SW2_TRANSPORT_BLE && tr != SW2_TRANSPORT_BLE_WINUSB_HCI {
                continue;
            }
            total_ble += 1;
            match s.kind.load(Ordering::Acquire) {
                SW2_KIND_JOYCON2_LEFT => jc_left += 1,
                SW2_KIND_JOYCON2_RIGHT => jc_right += 1,
                SW2_KIND_PRO_CONTROLLER2 | SW2_KIND_NSO_GAMECUBE | SW2_KIND_THIRD_PARTY_SW2 => {
                    full_pads += 1;
                }
                _ => {}
            }
        }
        (total_ble, jc_left, jc_right, full_pads)
    }

    fn publish_scan_atomics(&self, st: &ScanState) {
        self.is_scanning_atomic.store(st.scanning, Ordering::Release);
        self.scan_reason_atomic.store(st.reason, Ordering::Release);
        self.scan_mode_atomic.store(st.mode, Ordering::Release);
        self.scan_deadline_us_atomic.store(st.deadline_us, Ordering::Release);
    }

    fn on_ble_connected(&self, device_key: u64, _kind: u32) {
        let (total_ble, jc_left, jc_right, full_pads) = self.ble_connected_breakdown();
        let Ok(mut st) = self.scan.lock() else {
            return;
        };
        st.intentional_sleep_keys.remove(&device_key);
        st.missing_keys.remove(&device_key);
        st.expected_startup_keys.remove(&device_key);
        if st.mode == SW2_SCAN_MODE_ALWAYS_SCAN {
            st.scanning = true;
            st.reason = SW2_SCAN_REASON_ALWAYS;
            st.deadline_us = 0;
            self.publish_scan_atomics(&st);
            return;
        }
        if st.mode == SW2_SCAN_MODE_MANUAL {
            self.publish_scan_atomics(&st);
            return;
        }
        if !st.scanning {
            self.publish_scan_atomics(&st);
            return;
        }
        let balanced_jc2 = jc_left == jc_right;
        if !balanced_jc2 {
            if st.last_now_us > 0 {
                st.deadline_us = st.last_now_us.saturating_add(SW2_SCAN_PAIR_IDLE_TIMEOUT_US);
            }
            self.publish_scan_atomics(&st);
            return;
        }
        let has_complete_target =
            (jc_left > 0 && jc_right > 0 && balanced_jc2) || (full_pads > 0 && balanced_jc2);
        match st.reason {
            SW2_SCAN_REASON_RECOVERY => {
                if st.missing_keys.is_empty() && balanced_jc2 {
                    st.scanning = false;
                    st.reason = SW2_SCAN_REASON_IDLE;
                    st.deadline_us = 0;
                }
            }
            SW2_SCAN_REASON_MANUAL => {
                if total_ble > st.manual_start_ble_count && balanced_jc2 {
                    st.scanning = false;
                    st.reason = SW2_SCAN_REASON_IDLE;
                    st.deadline_us = 0;
                }
            }
            SW2_SCAN_REASON_STARTUP => {
                if has_complete_target && st.expected_startup_keys.is_empty() {
                    st.scanning = false;
                    st.reason = SW2_SCAN_REASON_IDLE;
                    st.deadline_us = 0;
                } else if st.last_now_us > 0 {
                    st.deadline_us = st.last_now_us.saturating_add(SW2_SCAN_PAIR_IDLE_TIMEOUT_US);
                }
            }
            _ => {}
        }
        self.publish_scan_atomics(&st);
    }

    fn on_ble_disconnected(&self, device_key: u64) {
        let Ok(mut st) = self.scan.lock() else {
            return;
        };
        if st.intentional_sleep_keys.remove(&device_key) {
            self.publish_scan_atomics(&st);
            return;
        }
        if st.mode == SW2_SCAN_MODE_ALWAYS_SCAN {
            st.scanning = true;
            st.reason = SW2_SCAN_REASON_ALWAYS;
            self.publish_scan_atomics(&st);
            return;
        }
        if st.mode == SW2_SCAN_MODE_MANUAL {
            self.publish_scan_atomics(&st);
            return;
        }
        if device_key != 0 {
            st.missing_keys.insert(device_key);
        }
        st.scanning = true;
        st.reason = SW2_SCAN_REASON_RECOVERY;
        st.deadline_us = st.last_now_us.saturating_add(SW2_SCAN_RECOVERY_TIMEOUT_US);
        self.publish_scan_atomics(&st);
    }

    fn hints_path(&self) -> Option<PathBuf> {
        let dir = self.storage_dir.lock().ok()?.clone()?;
        Some(dir.join("sw2_paired_slots.txt"))
    }

    fn load_hints_from_disk(&self) {
        let Some(path) = self.hints_path() else {
            return;
        };
        let Ok(text) = fs::read_to_string(path) else {
            return;
        };
        let Ok(mut hints) = self.player_hints.lock() else {
            return;
        };
        hints.clear();
        for line in text.lines() {
            let mut parts = line.split('=');
            if let (Some(k), Some(v)) = (parts.next(), parts.next()) {
                if let (Ok(mac), Ok(slot)) = (u64::from_str_radix(k.trim(), 16), v.trim().parse::<u8>()) {
                    if slot < 8 {
                        hints.insert(mac, slot);
                    }
                }
            }
        }
    }

    fn save_hints_to_disk(&self) {
        let Some(path) = self.hints_path() else {
            return;
        };
        if let Some(parent) = path.parent() {
            let _ = fs::create_dir_all(parent);
        }
        let Ok(hints) = self.player_hints.lock() else {
            return;
        };
        let mut content = String::new();
        for (mac, slot) in hints.iter() {
            content.push_str(&format!("{mac:012x}={slot}\n"));
        }
        let _ = fs::write(path, content);
    }

    fn get_hint(&self, key: u64) -> u8 {
        self.player_hints
            .lock()
            .ok()
            .and_then(|m| m.get(&key).copied())
            .unwrap_or(0xFF)
    }

    fn set_hint(&self, key: u64, slot: u8) {
        if key == 0 {
            return;
        }
        if let Ok(mut hints) = self.player_hints.lock() {
            if slot < 8 {
                hints.insert(key, slot);
            } else {
                hints.remove(&key);
            }
        }
        self.save_hints_to_disk();
    }
}

static BRIDGE_CORE: OnceLock<BridgeCore> = OnceLock::new();

fn core() -> &'static BridgeCore {
    BRIDGE_CORE.get_or_init(BridgeCore::new)
}

#[no_mangle]
pub extern "C" fn sw2_bridge_abi_version() -> u32 {
    SW2_BRIDGE_ABI_VERSION
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_set_storage_dir(utf8_dir: *const c_char) {
    if utf8_dir.is_null() {
        return;
    }
    if let Ok(s) = CStr::from_ptr(utf8_dir).to_str() {
        if !s.is_empty() {
            if let Ok(mut guard) = core().storage_dir.lock() {
                *guard = Some(PathBuf::from(s));
            }
            core().load_hints_from_disk();
        }
    }
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_register_device(reg: *const Sw2ControllerRegistration) -> i32 {
    if reg.is_null() {
        return -1;
    }
    let reg = &*reg;
    let c = core();
    let _guard = c.reg_lock.lock().unwrap();

    // Reuse existing slot if the same physical device_key reconnects (e.g. BLE <-> USB hot-swap)
    let mut chosen: Option<usize> = None;
    for i in 0..SW2_MAX_SLOTS {
        if c.slots[i].occupied.load(Ordering::Acquire)
            && reg.device_key != 0
            && c.slots[i].device_key.load(Ordering::Acquire) == reg.device_key
        {
            chosen = Some(i);
            break;
        }
    }
    if chosen.is_none() {
        for i in 0..SW2_MAX_SLOTS {
            if !c.slots[i].occupied.load(Ordering::Acquire) {
                chosen = Some(i);
                break;
            }
        }
    }
    let Some(idx) = chosen else {
        return -1;
    };

    let slot = &c.slots[idx];
    let hint = c.get_hint(reg.device_key);

    let mut w = slot.writer.lock().unwrap();
    let mut snap = Sw2ControllerSnapshot::default();
    snap.slot_index = idx as u32;
    snap.device_key = reg.device_key;
    snap.vendor_id = reg.vendor_id;
    snap.product_id = reg.product_id;
    snap.kind = reg.kind;
    snap.transport = reg.transport;
    snap.connected = 1;
    snap.has_rumble_handle = reg.has_rumble_handle;
    snap.player_hint = hint;
    snap.ci_ms = reg.ci_ms;
    snap.conn_latency = reg.conn_latency;
    snap.serial = reg.serial;
    snap.name = reg.name;

    w.snapshot = snap;
    if reg.kind == SW2_KIND_JOYCON2_RIGHT {
        w.left_stick = DynamicStickState::from_cal(Sw2StickCal::default());
        w.right_stick = DynamicStickState::from_cal(reg.primary_cal);
    } else {
        w.left_stick = DynamicStickState::from_cal(reg.primary_cal);
        w.right_stick = DynamicStickState::from_cal(reg.secondary_cal);
    }
    w.prev_report_us = 0;
    w.rx_window_us.clear();
    w.mouse_seen = false;
    w.prev_mouse_x = 0;
    w.prev_mouse_y = 0;

    slot.device_key.store(reg.device_key, Ordering::Release);
    slot.kind.store(reg.kind, Ordering::Release);
    slot.transport.store(reg.transport, Ordering::Release);
    let init_ci = if reg.ci_ms.is_finite() && reg.ci_ms > 0.0 {
        reg.ci_ms
    } else if reg.transport == SW2_TRANSPORT_USB {
        2.0
    } else {
        15.0
    };
    slot.ci_ms_bits.store(init_ci.to_bits(), Ordering::Release);
    slot.polling_hz_bits.store(0.0f32.to_bits(), Ordering::Release);
    slot.conn_latency.store(reg.conn_latency, Ordering::Release);
    slot.last_input_gap_us.store(0, Ordering::Release);
    slot.max_input_gap_us_atomic.store(0, Ordering::Release);
    slot.burst_count.store(0, Ordering::Release);
    slot.last_report_us.store(0, Ordering::Release);
    slot.rx_seq.store(0, Ordering::Release);
    if let Ok(mut r) = slot.rumble.lock() {
        *r = SlotRumbleState::default();
    }
    slot.seqlock.write(snap);
    slot.occupied.store(true, Ordering::Release);
    if reg.transport == SW2_TRANSPORT_BLE || reg.transport == SW2_TRANSPORT_BLE_WINUSB_HCI {
        c.on_ble_connected(reg.device_key, reg.kind);
    }
    idx as i32
}

#[no_mangle]
pub extern "C" fn sw2_bridge_unregister_device(slot_index: u32) {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS {
        return;
    }
    let c = core();
    let _guard = c.reg_lock.lock().unwrap();
    let slot = &c.slots[idx];
    let was_occupied = slot.occupied.load(Ordering::Acquire);
    let prev_key = slot.device_key.load(Ordering::Acquire);
    let prev_tr = slot.transport.load(Ordering::Acquire);
    slot.occupied.store(false, Ordering::Release);
    slot.device_key.store(0, Ordering::Release);
    slot.kind.store(SW2_KIND_UNKNOWN, Ordering::Release);
    slot.transport.store(SW2_TRANSPORT_NONE, Ordering::Release);
    if let Ok(mut w) = slot.writer.lock() {
        w.snapshot.connected = 0;
        w.snapshot.buttons = 0;
        w.snapshot.left_stick_x = 0.0;
        w.snapshot.left_stick_y = 0.0;
        w.snapshot.right_stick_x = 0.0;
        w.snapshot.right_stick_y = 0.0;
        w.snapshot.seq = w.snapshot.seq.wrapping_add(1);
        slot.seqlock.write(w.snapshot);
    }
    if was_occupied
        && (prev_tr == SW2_TRANSPORT_BLE || prev_tr == SW2_TRANSPORT_BLE_WINUSB_HCI)
    {
        c.on_ble_disconnected(prev_key);
    }
}

#[no_mangle]
pub extern "C" fn sw2_bridge_update_connection_params(
    slot_index: u32,
    ci_ms: f32,
    conn_latency: u16,
    has_rumble_handle: u8,
) {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS {
        return;
    }
    let slot = &core().slots[idx];
    if !slot.occupied.load(Ordering::Acquire) {
        return;
    }
    if ci_ms.is_finite() && ci_ms > 0.0 {
        slot.ci_ms_bits.store(ci_ms.to_bits(), Ordering::Release);
    }
    slot.conn_latency.store(conn_latency, Ordering::Release);
    if let Ok(mut w) = slot.writer.lock() {
        if ci_ms.is_finite() && ci_ms > 0.0 {
            w.snapshot.ci_ms = ci_ms;
        }
        w.snapshot.conn_latency = conn_latency;
        w.snapshot.has_rumble_handle = has_rumble_handle;
        slot.seqlock.write(w.snapshot);
    }
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_ingest_report(
    slot_index: u32,
    report_id: u8,
    data: *const u8,
    len: usize,
    now_us: u64,
) -> bool {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS || data.is_null() || len < 11 {
        return false;
    }
    let slot = &core().slots[idx];
    if !slot.occupied.load(Ordering::Acquire) {
        return false;
    }
    let bytes = std::slice::from_raw_parts(data, len);
    let dz = f32::from_bits(slot.deadzone_bits.load(Ordering::Relaxed));

    let Ok(mut w) = slot.writer.lock() else {
        return false;
    };
    if w.snapshot.connected == 0 {
        return false;
    }

    let kind = w.snapshot.kind;
    let mut junk_guarded = false;

    match report_id {
        0x05 => {
            if bytes.len() < 16 {
                return false;
            }
            // Buttons at +4..+7 LE (_refs/switch2_controller_research/hid_reports.md:39,56-63)
            w.snapshot.buttons = read_u32_le(bytes, 4) & 0x03FF_FFFF;

            // Left/Right stick decoding with Left/Right Joy-Con 2 junk-byte guard:
            // - Left JC2 right-stick bytes (0x0D..0x0F) are garbage; Right JC2 left-stick bytes
            //   (0x0A..0x0C) are garbage (_refs/joycon2android/docs/protocol.md:110-124).
            // - Also guard all-0x000/all-0xFFF corruption across 0x0B..0x0D.
            match kind {
                SW2_KIND_JOYCON2_LEFT => {
                    let (lx, ly) = unpack_stick_12bit(bytes, 10);
                    let (nx, ny, g) = w.left_stick.normalize(lx, ly, dz);
                    junk_guarded |= g;
                    w.snapshot.raw_left_x = lx;
                    w.snapshot.raw_left_y = ly;
                    w.snapshot.left_stick_x = nx;
                    w.snapshot.left_stick_y = ny;
                    // Strictly ignore right-stick junk bytes at 0x0D..0x0F on Left Joy-Con 2
                    let (rx_junk, ry_junk) = unpack_stick_12bit(bytes, 13);
                    if rx_junk != 2048 || ry_junk != 2048 {
                        junk_guarded = true;
                    }
                    w.snapshot.raw_right_x = 2048;
                    w.snapshot.raw_right_y = 2048;
                    w.snapshot.right_stick_x = 0.0;
                    w.snapshot.right_stick_y = 0.0;
                }
                SW2_KIND_JOYCON2_RIGHT => {
                    let (rx, ry) = unpack_stick_12bit(bytes, 13);
                    let (nx, ny, g) = w.right_stick.normalize(rx, ry, dz);
                    junk_guarded |= g;
                    w.snapshot.raw_right_x = rx;
                    w.snapshot.raw_right_y = ry;
                    w.snapshot.right_stick_x = nx;
                    w.snapshot.right_stick_y = ny;
                    // Strictly ignore left-stick junk bytes at 0x0A..0x0C on Right Joy-Con 2
                    let (lx_junk, ly_junk) = unpack_stick_12bit(bytes, 10);
                    if lx_junk != 2048 || ly_junk != 2048 {
                        junk_guarded = true;
                    }
                    w.snapshot.raw_left_x = 2048;
                    w.snapshot.raw_left_y = 2048;
                    w.snapshot.left_stick_x = 0.0;
                    w.snapshot.left_stick_y = 0.0;
                }
                _ => {
                    let (lx, ly) = unpack_stick_12bit(bytes, 10);
                    let (rx, ry) = unpack_stick_12bit(bytes, 13);
                    let (nlx, nly, gl) = w.left_stick.normalize(lx, ly, dz);
                    let (nrx, nry, gr) = w.right_stick.normalize(rx, ry, dz);
                    junk_guarded |= gl || gr;
                    w.snapshot.raw_left_x = lx;
                    w.snapshot.raw_left_y = ly;
                    w.snapshot.left_stick_x = nlx;
                    w.snapshot.left_stick_y = nly;
                    w.snapshot.raw_right_x = rx;
                    w.snapshot.raw_right_y = ry;
                    w.snapshot.right_stick_x = nrx;
                    w.snapshot.right_stick_y = nry;
                }
            }

            // Optical mouse snapshot fields at +16..+23 (retained in ABI for Phase 4)
            // (_refs/switch2_controller_research/hid_reports.md:43,65-72)
            if bytes.len() >= 24
                && (kind == SW2_KIND_JOYCON2_LEFT || kind == SW2_KIND_JOYCON2_RIGHT)
            {
                let mx = read_i16_le(bytes, 16);
                let my = read_i16_le(bytes, 18);
                let mq = read_u16_le(bytes, 20);
                let ms = read_u16_le(bytes, 22);
                let on_surface = ms < SURFACE_MAX_THRESHOLD;
                let (dx, dy) = if w.mouse_seen && on_surface {
                    (
                        (mx as u16).wrapping_sub(w.prev_mouse_x as u16) as i16,
                        (my as u16).wrapping_sub(w.prev_mouse_y as u16) as i16,
                    )
                } else {
                    (0, 0)
                };
                w.mouse_seen = on_surface;
                w.prev_mouse_x = mx;
                w.prev_mouse_y = my;
                w.snapshot.mouse_x = mx;
                w.snapshot.mouse_y = my;
                w.snapshot.mouse_dx = dx;
                w.snapshot.mouse_dy = dy;
                w.snapshot.mouse_quality = mq;
                w.snapshot.mouse_surface = ms;
                w.snapshot.mouse_on_surface = u8::from(on_surface);
                w.snapshot.mouse_present = 1;
            }

            // Raw 3-axis AK09919C magnetometer at 0x19..0x1E (bytes 25..31)
            // (_refs/switch2_controller_research/hid_reports.md:45, _refs/Switch2Connect/src/controller.py:1460)
            if bytes.len() >= 31 {
                let mag_x = read_i16_le(bytes, 25);
                let mag_y = read_i16_le(bytes, 27);
                let mag_z = read_i16_le(bytes, 29);
                w.snapshot.mag_raw_x = mag_x;
                w.snapshot.mag_raw_y = mag_y;
                w.snapshot.mag_raw_z = mag_z;
                w.snapshot.mag_valid = u8::from(mag_x != 0 || mag_y != 0 || mag_z != 0);
            }

            // Battery voltage mV at 0x1F..0x20, charging at 0x21
            // (_refs/switch2_controller_research/hid_reports.md:46-47)
            if bytes.len() >= 34 {
                let mv = read_u16_le(bytes, 31);
                w.snapshot.battery_mv = mv;
                w.snapshot.battery_percent = battery_mv_to_percent(mv);
                w.snapshot.charging = u8::from(
                    w.snapshot.transport == SW2_TRANSPORT_USB || bytes[33] == 0x34 || bytes[33] == 0x20,
                );
            }

            // 6-axis IMU at +48..+59 (_refs/fritchii_v65/drivers/switch2_driver.cpp:1573-1593)
            if bytes.len() >= 60 {
                let gyro_scale = if kind == SW2_KIND_PRO_CONTROLLER2
                    || kind == SW2_KIND_THIRD_PARTY_SW2
                {
                    GYRO_LSB_PER_DPS_PRO * 360.0
                } else {
                    GYRO_LSB_PER_DPS_JOYCON * 360.0
                };
                w.snapshot.accel_x = -(read_i16_le(bytes, 48) as f32) / ACCEL_LSB_PER_G;
                w.snapshot.accel_y = -(read_i16_le(bytes, 50) as f32) / ACCEL_LSB_PER_G;
                w.snapshot.accel_z = -(read_i16_le(bytes, 52) as f32) / ACCEL_LSB_PER_G;
                w.snapshot.gyro_x = (read_i16_le(bytes, 54) as f32) / gyro_scale;
                w.snapshot.gyro_y = (read_i16_le(bytes, 56) as f32) / gyro_scale;
                w.snapshot.gyro_z = (read_i16_le(bytes, 58) as f32) / gyro_scale;
            }

            // GameCube analog triggers at 0x3C..0x3D (_refs/switch2_controller_research/hid_reports.md:52-53)
            if bytes.len() >= 62 && kind == SW2_KIND_NSO_GAMECUBE {
                w.snapshot.left_trigger = f32::from(bytes[60]) / 255.0;
                w.snapshot.right_trigger = f32::from(bytes[61]) / 255.0;
            }
        }
        0x09 => {
            // USB Pro Controller 2 compact Report 0x09 (ID stripped):
            // [0]=counter, [1]=power, [2..4]=buttons, [5..7]=L stick, [8..10]=R stick
            // (_refs/switch2_controller_research/hid_reports.md:166-191,
            //  _refs/procon2-mac/Sources/procon2/InputReport.swift:55-82)
            if bytes.len() < 11 {
                return false;
            }
            w.snapshot.buttons = pro2_report09_buttons_to_canonical(bytes[2], bytes[3], bytes[4]);
            let (lx, ly) = unpack_stick_12bit(bytes, 5);
            let (rx, ry) = unpack_stick_12bit(bytes, 8);
            let (nlx, nly, gl) = w.left_stick.normalize(lx, ly, dz);
            let (nrx, nry, gr) = w.right_stick.normalize(rx, ry, dz);
            junk_guarded |= gl || gr;
            w.snapshot.raw_left_x = lx;
            w.snapshot.raw_left_y = ly;
            w.snapshot.left_stick_x = nlx;
            w.snapshot.left_stick_y = nly;
            w.snapshot.raw_right_x = rx;
            w.snapshot.raw_right_y = ry;
            w.snapshot.right_stick_x = nrx;
            w.snapshot.right_stick_y = nry;

            let power = bytes[1];
            let level = ((power >> 2) & 0x0F).min(9);
            w.snapshot.charging = u8::from((power & 0x03) != 0 || w.snapshot.transport == SW2_TRANSPORT_USB);
            w.snapshot.battery_mv = 3100 + u16::from(level) * 110;
            w.snapshot.battery_percent = ((u32::from(level) * 100) / 9) as u8;
        }
        0x0A => {
            // NSO GameCube compact Report 0x0A (ID stripped):
            // [0]=counter, [1]=power, [2..4]=buttons, [5..7]=L stick, [8..10]=R stick,
            // [12]=L trigger, [13]=R trigger (_refs/switch2_controller_research/hid_reports.md:194-219)
            if bytes.len() < 11 {
                return false;
            }
            w.snapshot.buttons = gc_report0a_buttons_to_canonical(bytes[2], bytes[3], bytes[4]);
            let (lx, ly) = unpack_stick_12bit(bytes, 5);
            let (rx, ry) = unpack_stick_12bit(bytes, 8);
            let (nlx, nly, gl) = w.left_stick.normalize(lx, ly, dz);
            let (nrx, nry, gr) = w.right_stick.normalize(rx, ry, dz);
            junk_guarded |= gl || gr;
            w.snapshot.raw_left_x = lx;
            w.snapshot.raw_left_y = ly;
            w.snapshot.left_stick_x = nlx;
            w.snapshot.left_stick_y = nly;
            w.snapshot.raw_right_x = rx;
            w.snapshot.raw_right_y = ry;
            w.snapshot.right_stick_x = nrx;
            w.snapshot.right_stick_y = nry;
            if bytes.len() >= 14 {
                w.snapshot.left_trigger = f32::from(bytes[12]) / 255.0;
                w.snapshot.right_trigger = f32::from(bytes[13]) / 255.0;
            }
            let power = bytes[1];
            let level = ((power >> 2) & 0x0F).min(9);
            w.snapshot.charging = u8::from((power & 0x03) != 0 || w.snapshot.transport == SW2_TRANSPORT_USB);
            w.snapshot.battery_mv = 3100 + u16::from(level) * 110;
            w.snapshot.battery_percent = ((u32::from(level) * 100) / 9) as u8;
        }
        _ => return false,
    }

    // Update burst-immune rolling 1-second polling Hz, max RX gap, and burst_count (>35 ms)
    if w.prev_report_us > 0 && now_us > w.prev_report_us {
        let dt_us = now_us - w.prev_report_us;
        w.snapshot.last_input_gap_us = dt_us;
        slot.last_input_gap_us.store(dt_us, Ordering::Release);
        if dt_us < 2_000_000 {
            let mut cur_max = slot.max_input_gap_us_atomic.load(Ordering::Acquire);
            while dt_us > cur_max {
                match slot.max_input_gap_us_atomic.compare_exchange_weak(
                    cur_max,
                    dt_us,
                    Ordering::AcqRel,
                    Ordering::Acquire,
                ) {
                    Ok(_) => break,
                    Err(v) => cur_max = v,
                }
            }
            if dt_us > BLE_BURST_GAP_US {
                slot.burst_count.fetch_add(1, Ordering::AcqRel);
            }
        }
        w.snapshot.imu_delta_us = dt_us.clamp(1_000, 50_000);
    } else {
        w.snapshot.imu_delta_us = 15_000;
    }
    w.rx_window_us.push_back(now_us);
    let cutoff = now_us.saturating_sub(1_000_000);
    while let Some(&front) = w.rx_window_us.front() {
        if front < cutoff {
            w.rx_window_us.pop_front();
        } else {
            break;
        }
    }
    // Rolling 1-second packet count: burst recovery of 6 packets in 1 ms adds 6 to the 1s window,
    // never spiking polling_hz to fake 500 Hz!
    let rolling_hz = if w.rx_window_us.len() >= 2 {
        let span_us = now_us.saturating_sub(*w.rx_window_us.front().unwrap());
        if span_us >= 250_000 {
            let denom_s = (span_us.max(1_000_000) as f32) / 1_000_000.0;
            (w.rx_window_us.len() as f32) / denom_s
        } else {
            w.rx_window_us.len() as f32
        }
    } else {
        0.0
    };
    w.snapshot.polling_hz = rolling_hz;
    slot.polling_hz_bits
        .store(rolling_hz.to_bits(), Ordering::Release);
    slot.last_report_us.store(now_us, Ordering::Release);
    slot.rx_seq.fetch_add(1, Ordering::AcqRel);
    w.prev_report_us = now_us;
    w.snapshot.timestamp_us = now_us;
    w.snapshot.stick_junk_guarded = u8::from(junk_guarded);
    w.snapshot.seq = w.snapshot.seq.wrapping_add(1);

    slot.seqlock.write(w.snapshot);
    true
}

#[no_mangle]
pub extern "C" fn sw2_bridge_pro2_report09_buttons(b0: u8, b1: u8, b2: u8) -> u32 {
    pro2_report09_buttons_to_canonical(b0, b1, b2)
}

#[no_mangle]
pub extern "C" fn sw2_bridge_set_deadzone(slot_index: u32, deadzone_percent: f32) {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS {
        return;
    }
    let clamped = if deadzone_percent.is_finite() {
        deadzone_percent.clamp(0.0, 20.0)
    } else {
        5.0
    };
    core().slots[idx]
        .deadzone_bits
        .store(clamped.to_bits(), Ordering::Relaxed);
}

#[no_mangle]
pub extern "C" fn sw2_bridge_recenter_slot(slot_index: u32) {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS {
        return;
    }
    if let Ok(mut w) = core().slots[idx].writer.lock() {
        w.left_stick.request_recenter();
        w.right_stick.request_recenter();
    }
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_read_snapshot(
    slot_index: u32,
    out_snapshot: *mut Sw2ControllerSnapshot,
) -> bool {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS || out_snapshot.is_null() {
        return false;
    }
    let slot = &core().slots[idx];
    if !slot.occupied.load(Ordering::Acquire) {
        return false;
    }
    if let Some(snap) = slot.seqlock.read() {
        *out_snapshot = snap;
        return snap.connected != 0;
    }
    false
}

#[no_mangle]
pub extern "C" fn sw2_bridge_active_slot_count() -> u32 {
    let c = core();
    let mut n = 0u32;
    for s in &c.slots {
        if s.occupied.load(Ordering::Acquire) {
            n += 1;
        }
    }
    n
}

#[no_mangle]
pub extern "C" fn sw2_bridge_get_player_hint(device_key: u64) -> u8 {
    core().get_hint(device_key)
}

#[no_mangle]
pub extern "C" fn sw2_bridge_set_player_hint(device_key: u64, player_slot: u8) {
    core().set_hint(device_key, player_slot);
}

fn submit_vibration_internal(
    slot_index: u32,
    side: u32,
    low_amp: f32,
    low_freq: f32,
    high_amp: f32,
    high_freq: f32,
    nx2_mode: i32,
    user_gain: f32,
    now_us: u64,
    is_test_call: bool,
) -> bool {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS {
        return false;
    }
    let c = core();
    // Suppress background emulated_controller idle/zero writes during manual test sweeps
    // so zero 0x50 neutral frames can interleave with Test Left / Right / Pro 2 / Both.
    if !is_test_call && c.test_mode_active.load(Ordering::Acquire) {
        return true;
    }
    let slot = &c.slots[idx];
    if !slot.occupied.load(Ordering::Acquire) {
        return false;
    }
    let kind = slot.kind.load(Ordering::Acquire);
    let headroom = match kind {
        SW2_KIND_JOYCON2_LEFT | SW2_KIND_JOYCON2_RIGHT => HD_RUMBLE2_JC2_HEADROOM,
        _ => HD_RUMBLE2_PRO2_HEADROOM,
    };
    let weak_boost = f32::from_bits(c.weak_boost_bits.load(Ordering::Relaxed));

    let Ok(mut r) = slot.rumble.lock() else {
        return false;
    };
    let was_active_before = r.has_active_channel(kind);

    match kind {
        SW2_KIND_JOYCON2_LEFT => {
            if side == SW2_RUMBLE_SIDE_RIGHT {
                return true;
            }
            r.left.submit(
                low_amp, low_freq, high_amp, high_freq, nx2_mode, user_gain, weak_boost, headroom,
                now_us,
            );
        }
        SW2_KIND_JOYCON2_RIGHT => {
            if side == SW2_RUMBLE_SIDE_LEFT {
                return true;
            }
            r.right.submit(
                low_amp, low_freq, high_amp, high_freq, nx2_mode, user_gain, weak_boost, headroom,
                now_us,
            );
        }
        _ => {
            if side == SW2_RUMBLE_SIDE_BOTH || side == SW2_RUMBLE_SIDE_LEFT {
                r.left.submit(
                    low_amp, low_freq, high_amp, high_freq, nx2_mode, user_gain, weak_boost,
                    headroom, now_us,
                );
            }
            if side == SW2_RUMBLE_SIDE_BOTH || side == SW2_RUMBLE_SIDE_RIGHT {
                r.right.submit(
                    low_amp, low_freq, high_amp, high_freq, nx2_mode, user_gain, weak_boost,
                    headroom, now_us,
                );
            }
        }
    }

    let is_active_now = r.has_active_channel(kind);
    if is_active_now {
        if !was_active_before {
            r.edge_pending = true;
        }
        r.silence_remaining = 0;
    } else if was_active_before || r.was_active {
        // Arm bounded 3x stop sequence immediately (dkb-pc-recomp switch2.c:419)
        r.silence_remaining = HD_RUMBLE2_SILENCE_BURST;
        r.edge_pending = false;
    }
    true
}

#[no_mangle]
pub extern "C" fn sw2_bridge_submit_vibration_noop(
    slot_index: u32,
    side: u32,
    low_amp: f32,
    low_freq: f32,
    high_amp: f32,
    high_freq: f32,
    nx2_mode: i32,
    now_us: u64,
) -> bool {
    submit_vibration_internal(
        slot_index, side, low_amp, low_freq, high_amp, high_freq, nx2_mode, 1.0, now_us, false,
    )
}

#[no_mangle]
pub extern "C" fn sw2_bridge_submit_vibration(
    slot_index: u32,
    side: u32,
    low_amp: f32,
    low_freq: f32,
    high_amp: f32,
    high_freq: f32,
    nx2_mode: i32,
    user_gain: f32,
    now_us: u64,
) -> bool {
    submit_vibration_internal(
        slot_index, side, low_amp, low_freq, high_amp, high_freq, nx2_mode, user_gain, now_us,
        false,
    )
}

#[no_mangle]
pub extern "C" fn sw2_bridge_set_test_mode(active: bool) {
    core().test_mode_active.store(active, Ordering::Release);
}

#[no_mangle]
pub extern "C" fn sw2_bridge_submit_test_vibration(
    slot_index: u32,
    side: u32,
    low_amp: f32,
    low_freq: f32,
    high_amp: f32,
    high_freq: f32,
    nx2_mode: i32,
    user_gain: f32,
    now_us: u64,
) -> bool {
    submit_vibration_internal(
        slot_index, side, low_amp, low_freq, high_amp, high_freq, nx2_mode, user_gain, now_us, true,
    )
}

#[no_mangle]
pub extern "C" fn sw2_bridge_stop_all_vibration(_now_us: u64) {
    let c = core();
    for i in 0..SW2_MAX_SLOTS {
        if !c.slots[i].occupied.load(Ordering::Acquire) {
            continue;
        }
        if let Ok(mut r) = c.slots[i].rumble.lock() {
            let had_active = r.was_active || r.left.active || r.right.active || r.silence_remaining > 0;
            r.left.reset_stop();
            r.right.reset_stop();
            r.edge_pending = false;
            if had_active {
                r.silence_remaining = HD_RUMBLE2_SILENCE_BURST;
            }
        }
    }
}

/// Non-mutating work check so the BLE coordinator never wastes a packet_id before dispatch.
#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_has_rumble_work(
    slot_index: u32,
    out_is_priority: *mut bool,
) -> bool {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS {
        return false;
    }
    let slot = &core().slots[idx];
    if !slot.occupied.load(Ordering::Acquire) {
        return false;
    }
    let kind = slot.kind.load(Ordering::Acquire);
    if kind == SW2_KIND_NSO_GAMECUBE {
        return false;
    }
    let Ok(r) = slot.rumble.lock() else {
        return false;
    };
    let active = r.has_active_channel(kind);
    let has_stop = !active && (r.was_active || r.silence_remaining > 0);
    let has_work = active || has_stop;
    if !out_is_priority.is_null() {
        *out_is_priority = has_stop || r.edge_pending;
    }
    has_work
}

/// Writes a 16-byte actuator block using verified Switch 2 console 3-sample header
/// `0x40 | (3 << 4) | (seq & 0x0F)` = `0x70 | (seq & 0x0F)` so the controller plays ALL THREE
/// 5 ms samples (15 ms total) in turn (`_refs/working_recomp/dkb-pc-recomp/runtime/switch2_proto.h:248-249,285-289`).
#[inline]
fn write_block_0x70_3slots(dst: &mut [u8], packet_id: u8, slots: [HdRumble2Frame; 3]) {
    dst[0] = 0x70u8 | (packet_id & 0x0Fu8);
    for (i, frame) in slots.iter().enumerate() {
        let packed = frame.pack();
        let off = 1 + i * 5;
        dst[off..off + 5].copy_from_slice(&packed);
    }
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_build_rumble_packet(
    slot_index: u32,
    now_us: u64,
    out_buf: *mut u8,
    out_cap: usize,
    out_is_active: *mut bool,
    out_is_neutral: *mut bool,
) -> usize {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS || out_buf.is_null() {
        return 0;
    }
    let slot = &core().slots[idx];
    if !slot.occupied.load(Ordering::Acquire) {
        return 0;
    }
    let kind = slot.kind.load(Ordering::Acquire);
    let transport = slot.transport.load(Ordering::Acquire);
    if kind == SW2_KIND_NSO_GAMECUBE {
        return 0;
    }

    let Ok(mut r) = slot.rumble.lock() else {
        return 0;
    };

    let (is_active, pkt_len) = match (kind, transport) {
        (SW2_KIND_JOYCON2_LEFT, _) => {
            // 17-byte single-actuator BLE packet (`0x00` + 16B 0x70 3-slot block) matching
            // `_refs/Switch2Connect/src/controller.py:4159` — halves BLE airtime and fits in a
            // single ATT packet without fragmentation!
            if out_cap < SW2_BLE_JC2_RUMBLE_SIZE {
                return 0;
            }
            let slots = r.left.sample_3_slots(now_us);
            let active = slots.iter().any(|f| f.is_active());
            if !active {
                if r.was_active && r.silence_remaining == 0 {
                    r.silence_remaining = HD_RUMBLE2_SILENCE_BURST;
                }
                r.was_active = false;
                r.edge_pending = false;
                if r.silence_remaining == 0 {
                    return 0;
                }
                r.silence_remaining -= 1;
            } else {
                r.was_active = true;
                r.edge_pending = false;
                r.silence_remaining = 0;
            }
            let pid = r.packet_id;
            r.packet_id = (r.packet_id + 1) & 0x0Fu8;
            let dst = std::slice::from_raw_parts_mut(out_buf, SW2_BLE_JC2_RUMBLE_SIZE);
            dst[0] = 0x00;
            write_block_0x70_3slots(&mut dst[1..17], pid, slots);
            (active, SW2_BLE_JC2_RUMBLE_SIZE)
        }
        (SW2_KIND_JOYCON2_RIGHT, _) => {
            if out_cap < SW2_BLE_JC2_RUMBLE_SIZE {
                return 0;
            }
            let slots = r.right.sample_3_slots(now_us);
            let active = slots.iter().any(|f| f.is_active());
            if !active {
                if r.was_active && r.silence_remaining == 0 {
                    r.silence_remaining = HD_RUMBLE2_SILENCE_BURST;
                }
                r.was_active = false;
                r.edge_pending = false;
                if r.silence_remaining == 0 {
                    return 0;
                }
                r.silence_remaining -= 1;
            } else {
                r.was_active = true;
                r.edge_pending = false;
                r.silence_remaining = 0;
            }
            let pid = r.packet_id;
            r.packet_id = (r.packet_id + 1) & 0x0Fu8;
            let dst = std::slice::from_raw_parts_mut(out_buf, SW2_BLE_JC2_RUMBLE_SIZE);
            dst[0] = 0x00;
            write_block_0x70_3slots(&mut dst[1..17], pid, slots);
            (active, SW2_BLE_JC2_RUMBLE_SIZE)
        }
        (_, SW2_TRANSPORT_USB) => {
            if out_cap < SW2_USB_PRO2_RUMBLE_SIZE {
                return 0;
            }
            let lf = r.left.frame(now_us);
            let rf = r.right.frame(now_us);
            let active = lf.is_active() || rf.is_active();
            if !active {
                if r.was_active && r.silence_remaining == 0 {
                    r.silence_remaining = HD_RUMBLE2_SILENCE_BURST;
                }
                r.was_active = false;
                r.edge_pending = false;
                if r.silence_remaining == 0 {
                    return 0;
                }
                r.silence_remaining -= 1;
            } else {
                r.was_active = true;
                r.edge_pending = false;
                r.silence_remaining = 0;
            }
            let pid = r.packet_id;
            r.packet_id = (r.packet_id + 1) & 0x0Fu8;
            let dst = std::slice::from_raw_parts_mut(out_buf, SW2_USB_PRO2_RUMBLE_SIZE);
            dst.fill(0);
            dst[0] = 0x02; // Switch 2 USB Pro Controller HD Rumble 2 output report (5 ms stream)
            write_block_0x70_3slots(&mut dst[1..17], pid, [lf, lf, lf]);
            write_block_0x70_3slots(&mut dst[17..33], pid, [rf, rf, rf]);
            (active, SW2_USB_PRO2_RUMBLE_SIZE)
        }
        _ => {
            // Pro Controller 2 (or Switch 2 compatible pad) over BLE: 33B = 0x00 + L(16B) + R(16B)
            if out_cap < SW2_BLE_PRO2_RUMBLE_SIZE {
                return 0;
            }
            let l_slots = r.left.sample_3_slots(now_us);
            let r_slots = r.right.sample_3_slots(now_us);
            let active = l_slots.iter().any(|f| f.is_active()) || r_slots.iter().any(|f| f.is_active());
            if !active {
                if r.was_active && r.silence_remaining == 0 {
                    r.silence_remaining = HD_RUMBLE2_SILENCE_BURST;
                }
                r.was_active = false;
                r.edge_pending = false;
                if r.silence_remaining == 0 {
                    return 0;
                }
                r.silence_remaining -= 1;
            } else {
                r.was_active = true;
                r.edge_pending = false;
                r.silence_remaining = 0;
            }
            let pid = r.packet_id;
            r.packet_id = (r.packet_id + 1) & 0x0Fu8;
            let dst = std::slice::from_raw_parts_mut(out_buf, SW2_BLE_PRO2_RUMBLE_SIZE);
            dst[0] = 0x00;
            write_block_0x70_3slots(&mut dst[1..17], pid, l_slots);
            write_block_0x70_3slots(&mut dst[17..33], pid, r_slots);
            (active, SW2_BLE_PRO2_RUMBLE_SIZE)
        }
    };

    if !out_is_active.is_null() {
        *out_is_active = is_active;
    }
    if !out_is_neutral.is_null() {
        *out_is_neutral = !is_active;
    }
    pkt_len
}

#[no_mangle]
pub extern "C" fn sw2_bridge_ble_joycon2_count() -> u32 {
    let c = core();
    let mut n = 0u32;
    for s in &c.slots {
        if !s.occupied.load(Ordering::Acquire)
            || s.transport.load(Ordering::Acquire) != SW2_TRANSPORT_BLE
        {
            continue;
        }
        let k = s.kind.load(Ordering::Acquire);
        if k == SW2_KIND_JOYCON2_LEFT || k == SW2_KIND_JOYCON2_RIGHT {
            n += 1;
        }
    }
    n
}

/// Fixed 15 ms (66.7 Hz) BLE packet tick matching `dkb-pc-recomp` & `mkw-recomp`
/// (`_refs/working_recomp/dkb-pc-recomp/runtime/switch2_win.c:656`).
/// ZERO 33.3 ms downshifting!
#[no_mangle]
pub extern "C" fn sw2_bridge_recommended_ble_pace_us(slot_index: u32, _now_us: u64) -> u32 {
    let idx = slot_index as usize;
    let mut pace = BLE_TICK_PACE_US;
    if idx < SW2_MAX_SLOTS {
        let slot = &core().slots[idx];
        if slot.occupied.load(Ordering::Acquire) {
            if let Ok(w) = slot.writer.lock() {
                if w.snapshot.transport == SW2_TRANSPORT_BLE_WINUSB_HCI {
                    pace = BLE_WINUSB_HCI_PACE_US;
                }
            }
            if let Ok(mut r) = slot.rumble.lock() {
                r.last_pace_us = pace;
            }
        }
    }
    pace
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_classify_winusb_dongle(
    vendor_id: u16,
    product_id: u16,
    out_reason: *mut c_char,
    out_reason_cap: usize,
) -> bool {
    let (compat, reason): (bool, &str) = match (vendor_id, product_id) {
        (0x0A12, 0x0001) => (true, "CSR8510 on-chip firmware dongle compatible with WinUSB HCI (133 Hz)."),
        (0x8087, _) => (false, "Intel built-in Bluetooth requires Windows host firmware — use Standard WinRT."),
        (0x2357, 0x0604) => (false, "TP-Link UB500 (Realtek) requires Windows host firmware — use Standard WinRT."),
        (0x0BDA, _) => (false, "Realtek Bluetooth requires Windows host firmware — use Standard WinRT."),
        (0x0E8D, _) | (0x13D3, _) => (false, "MediaTek built-in Bluetooth requires Windows host firmware — use Standard WinRT."),
        (0x0CF3, _) | (0x0489, _) => (false, "Qualcomm/Atheros built-in Bluetooth requires Windows host firmware — use Standard WinRT."),
        (0x33FA, 0x0001) => (false, "Barrot brbtusb filter driver blocks WinUSB (Code 10) — use Standard WinRT."),
        _ => (false, "Unverified chipset for raw WinUSB HCI — use Standard WinRT."),
    };
    if !out_reason.is_null() && out_reason_cap > 0 {
        let bytes = reason.as_bytes();
        let n = bytes.len().min(out_reason_cap - 1);
        for i in 0..n {
            *out_reason.add(i) = bytes[i] as c_char;
        }
        *out_reason.add(n) = 0;
    }
    compat
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_build_le_create_conn_133hz(
    peer_addr: u64,
    random_addr: bool,
    out_buf: *mut u8,
    out_cap: usize,
) -> usize {
    const PKT_LEN: usize = 28;
    if out_buf.is_null() || out_cap < PKT_LEN {
        return 0;
    }
    let out = std::slice::from_raw_parts_mut(out_buf, PKT_LEN);
    out[0] = 0x0D;
    out[1] = 0x20;
    out[2] = 25;
    out[3] = 0x60;
    out[4] = 0x00;
    out[5] = 0x30;
    out[6] = 0x00;
    out[7] = 0x00;
    out[8] = u8::from(random_addr);
    for b in 0..6 {
        out[9 + b] = ((peer_addr >> (b * 8)) & 0xFF) as u8;
    }
    out[15] = 0x00;
    out[16] = 0x06;
    out[17] = 0x00;
    out[18] = 0x0C;
    out[19] = 0x00;
    out[20] = 0x00;
    out[21] = 0x00;
    out[22] = 0x90;
    out[23] = 0x01;
    out[24] = 0x00;
    out[25] = 0x00;
    out[26] = 0x00;
    out[27] = 0x00;
    PKT_LEN
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_build_sleep_command(out_buf: *mut u8, out_cap: usize) -> usize {
    const PKT_LEN: usize = 9;
    if out_buf.is_null() || out_cap < PKT_LEN {
        return 0;
    }
    let out = std::slice::from_raw_parts_mut(out_buf, PKT_LEN);
    out.copy_from_slice(&[0x01, 0x91, 0x01, 0x06, 0x00, 0x01, 0x00, 0x00, 0x00]);
    PKT_LEN
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_build_charging_grip_enable_command(
    is_ble: bool,
    out_buf: *mut u8,
    out_cap: usize,
) -> usize {
    const PKT_LEN: usize = 12;
    if out_buf.is_null() || out_cap < PKT_LEN {
        return 0;
    }
    let out = std::slice::from_raw_parts_mut(out_buf, PKT_LEN);
    out.copy_from_slice(&[
        0x08,
        0x91,
        if is_ble { 0x01 } else { 0x00 },
        0x02,
        0x00,
        0x04,
        0x00,
        0x00,
        0x01,
        0x00,
        0x00,
        0x00,
    ]);
    PKT_LEN
}

#[no_mangle]
pub extern "C" fn sw2_set_scan_mode(mode: u32) {
    let clamped = match mode {
        SW2_SCAN_MODE_ALWAYS_SCAN => SW2_SCAN_MODE_ALWAYS_SCAN,
        SW2_SCAN_MODE_MANUAL => SW2_SCAN_MODE_MANUAL,
        _ => SW2_SCAN_MODE_AUTO_STOP,
    };
    let c = core();
    let (_, jc_left, jc_right, full_pads) = c.ble_connected_breakdown();
    if let Ok(mut st) = c.scan.lock() {
        st.mode = clamped;
        if clamped == SW2_SCAN_MODE_ALWAYS_SCAN {
            st.scanning = true;
            st.reason = SW2_SCAN_REASON_ALWAYS;
            st.deadline_us = 0;
        } else if clamped == SW2_SCAN_MODE_MANUAL {
            if st.reason == SW2_SCAN_REASON_ALWAYS {
                st.scanning = false;
                st.reason = SW2_SCAN_REASON_IDLE;
            }
            st.deadline_us = 0;
        } else if st.reason == SW2_SCAN_REASON_ALWAYS {
            let balanced = jc_left == jc_right;
            let satisfied =
                (jc_left > 0 && jc_right > 0 && balanced) || (full_pads > 0 && balanced);
            if satisfied {
                st.scanning = false;
                st.reason = SW2_SCAN_REASON_IDLE;
                st.deadline_us = 0;
            } else {
                st.scanning = true;
                st.reason = SW2_SCAN_REASON_STARTUP;
                st.deadline_us = st.last_now_us.saturating_add(SW2_SCAN_STARTUP_TIMEOUT_US);
            }
        }
        c.publish_scan_atomics(&st);
    }
}

#[no_mangle]
pub extern "C" fn sw2_get_scan_mode() -> u32 {
    core().scan_mode_atomic.load(Ordering::Acquire)
}

#[no_mangle]
pub extern "C" fn sw2_start_scan(duration_ms: u32, now_us: u64) {
    let c = core();
    let (total_ble, _, _, _) = c.ble_connected_breakdown();
    if let Ok(mut st) = c.scan.lock() {
        if now_us > 0 {
            st.last_now_us = now_us;
        }
        let dur_us = if duration_ms > 0 {
            u64::from(duration_ms).saturating_mul(1_000)
        } else {
            SW2_SCAN_MANUAL_DEFAULT_US
        };
        st.scanning = true;
        st.reason = if st.mode == SW2_SCAN_MODE_ALWAYS_SCAN {
            SW2_SCAN_REASON_ALWAYS
        } else {
            SW2_SCAN_REASON_MANUAL
        };
        st.manual_start_ble_count = total_ble;
        st.deadline_us =
            if st.mode == SW2_SCAN_MODE_ALWAYS_SCAN || st.mode == SW2_SCAN_MODE_MANUAL {
                0
            } else {
                st.last_now_us.saturating_add(dur_us)
            };
        c.publish_scan_atomics(&st);
    }
}

#[no_mangle]
pub extern "C" fn sw2_stop_scan() {
    let c = core();
    if let Ok(mut st) = c.scan.lock() {
        st.scanning = false;
        st.reason = SW2_SCAN_REASON_IDLE;
        st.deadline_us = 0;
        st.missing_keys.clear();
        st.expected_startup_keys.clear();
        c.publish_scan_atomics(&st);
    }
}

#[no_mangle]
pub extern "C" fn sw2_is_scanning() -> bool {
    core().is_scanning_atomic.load(Ordering::Acquire)
}

#[no_mangle]
pub extern "C" fn sw2_get_scan_reason() -> u32 {
    core().scan_reason_atomic.load(Ordering::Acquire)
}

#[no_mangle]
pub extern "C" fn sw2_bridge_get_scan_remaining_ms(now_us: u64) -> u32 {
    let c = core();
    if !c.is_scanning_atomic.load(Ordering::Acquire) {
        return 0;
    }
    let deadline = c.scan_deadline_us_atomic.load(Ordering::Acquire);
    if deadline == 0 || now_us >= deadline {
        return 0;
    }
    let rem_us = deadline.saturating_sub(now_us);
    ((rem_us.saturating_add(999)) / 1_000).min(u32::MAX as u64) as u32
}

#[no_mangle]
pub extern "C" fn sw2_bridge_notify_scan_startup(now_us: u64) {
    let c = core();
    let (_, jc_left, jc_right, full_pads) = c.ble_connected_breakdown();
    let remembered: Vec<u64> = c
        .player_hints
        .lock()
        .map(|h| h.keys().copied().filter(|&k| k != 0).collect())
        .unwrap_or_default();
    if let Ok(mut st) = c.scan.lock() {
        st.last_now_us = now_us;
        st.missing_keys.clear();
        st.intentional_sleep_keys.clear();
        st.expected_startup_keys.clear();
        for key in remembered {
            let already_connected = c.slots.iter().any(|s| {
                s.occupied.load(Ordering::Acquire)
                    && s.device_key.load(Ordering::Acquire) == key
            });
            if !already_connected {
                st.expected_startup_keys.insert(key);
            }
        }
        if st.mode == SW2_SCAN_MODE_ALWAYS_SCAN {
            st.scanning = true;
            st.reason = SW2_SCAN_REASON_ALWAYS;
            st.deadline_us = 0;
        } else if st.mode == SW2_SCAN_MODE_MANUAL {
            st.scanning = false;
            st.reason = SW2_SCAN_REASON_IDLE;
            st.deadline_us = 0;
        } else {
            let balanced = jc_left == jc_right;
            let satisfied = ((jc_left > 0 && jc_right > 0 && balanced)
                || (full_pads > 0 && balanced))
                && st.expected_startup_keys.is_empty();
            if satisfied {
                st.scanning = false;
                st.reason = SW2_SCAN_REASON_IDLE;
                st.deadline_us = 0;
            } else {
                st.scanning = true;
                st.reason = SW2_SCAN_REASON_STARTUP;
                st.deadline_us = now_us.saturating_add(SW2_SCAN_STARTUP_TIMEOUT_US);
            }
        }
        c.publish_scan_atomics(&st);
    }
}

#[no_mangle]
pub extern "C" fn sw2_bridge_poll_scan_wanted(now_us: u64) -> bool {
    let c = core();
    if let Ok(mut st) = c.scan.lock() {
        if now_us > st.last_now_us {
            st.last_now_us = now_us;
        }
        if st.mode == SW2_SCAN_MODE_ALWAYS_SCAN {
            if st.reason == SW2_SCAN_REASON_ALWAYS {
                st.scanning = true;
            }
            c.publish_scan_atomics(&st);
            return st.scanning;
        }
        if st.mode == SW2_SCAN_MODE_MANUAL {
            c.publish_scan_atomics(&st);
            return st.scanning;
        }
        if st.scanning && st.deadline_us > 0 && now_us >= st.deadline_us {
            st.scanning = false;
            st.reason = SW2_SCAN_REASON_IDLE;
            st.deadline_us = 0;
            st.missing_keys.clear();
            st.expected_startup_keys.clear();
        }
        c.publish_scan_atomics(&st);
        return st.scanning;
    }
    false
}

#[no_mangle]
pub extern "C" fn sw2_bridge_mark_intentional_sleep(slot_index: u32) {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS {
        return;
    }
    let c = core();
    let key = c.slots[idx].device_key.load(Ordering::Acquire);
    if key == 0 {
        return;
    }
    if let Ok(mut st) = c.scan.lock() {
        st.intentional_sleep_keys.insert(key);
        st.missing_keys.remove(&key);
    }
}

#[no_mangle]
pub extern "C" fn sw2_bridge_reset_scanner_for_test(now_us: u64) {
    let c = core();
    if let Ok(mut st) = c.scan.lock() {
        *st = ScanState::default();
        st.last_now_us = now_us;
        c.publish_scan_atomics(&st);
    }
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_set_rumble_uuid(slot_index: u32, uuid_utf8: *const c_char) {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS || uuid_utf8.is_null() {
        return;
    }
    let Ok(s) = CStr::from_ptr(uuid_utf8).to_str() else {
        return;
    };
    if let Ok(mut r) = core().slots[idx].rumble.lock() {
        r.rumble_uuid.fill(0);
        let bytes = s.as_bytes();
        let n = bytes.len().min(SW2_DIAG_UUID_LEN - 1);
        for i in 0..n {
            r.rumble_uuid[i] = bytes[i] as c_char;
        }
    }
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_record_rumble_tx(
    slot_index: u32,
    ok: bool,
    write_us: u64,
    pkt: *const u8,
    len: usize,
    is_neutral: bool,
) {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS {
        return;
    }
    let slot = &core().slots[idx];
    if let Ok(mut r) = slot.rumble.lock() {
        if ok {
            r.packets_sent += 1;
            r.write_us_sum += write_us;
            if write_us > r.max_write_us {
                r.max_write_us = write_us;
            }
        } else {
            r.write_errors += 1;
        }
        if is_neutral && r.was_active {
            r.neutral_interleaved += 1;
        }
        if !pkt.is_null() && len > 0 && (r.first_raw_count as usize) < SW2_DIAG_RAW_PKT_COUNT {
            let copy_len = len.min(SW2_USB_PRO2_RUMBLE_SIZE);
            let src = std::slice::from_raw_parts(pkt, copy_len);
            let slot_i = r.first_raw_count as usize;
            r.first_raw_pkts[slot_i].fill(0);
            r.first_raw_pkts[slot_i][..copy_len].copy_from_slice(src);
            r.first_raw_len = copy_len as u8;
            r.first_raw_count += 1;
        }
        let now = slot.last_report_us.load(Ordering::Acquire);
        if r.first_tx_us == 0 {
            r.first_tx_us = now;
        }
        r.last_tx_us = now;
    }
}

#[no_mangle]
pub extern "C" fn sw2_bridge_record_rumble_drop(slot_index: u32) {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS {
        return;
    }
    if let Ok(mut r) = core().slots[idx].rumble.lock() {
        r.packets_dropped += 1;
    }
}

#[no_mangle]
pub extern "C" fn sw2_bridge_reset_rumble_diagnostics(slot_index: u32) {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS {
        return;
    }
    let slot = &core().slots[idx];
    slot.max_input_gap_us_atomic.store(0, Ordering::Release);
    slot.burst_count.store(0, Ordering::Release);
    if let Ok(mut r) = slot.rumble.lock() {
        r.reset_diagnostics();
    }
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_get_rumble_diagnostics(
    slot_index: u32,
    out_diag: *mut Sw2RumbleDiagnostics,
) -> bool {
    let idx = slot_index as usize;
    if idx >= SW2_MAX_SLOTS || out_diag.is_null() {
        return false;
    }
    let slot = &core().slots[idx];
    if !slot.occupied.load(Ordering::Acquire) {
        return false;
    }
    let Ok(r) = slot.rumble.lock() else {
        return false;
    };
    let mut d = Sw2RumbleDiagnostics::default();
    d.packets_sent = r.packets_sent;
    d.packets_dropped = r.packets_dropped;
    d.packets_dedup_skipped = 0;
    d.packets_rx_paused = 0;
    d.write_errors = r.write_errors;
    d.avg_write_us = if r.packets_sent > 0 {
        r.write_us_sum / r.packets_sent
    } else {
        0
    };
    d.max_write_us = r.max_write_us;
    d.neutral_interleaved = r.neutral_interleaved;
    d.last_input_gap_us = slot.last_input_gap_us.load(Ordering::Acquire);
    d.max_input_gap_us = r
        .max_input_gap_us
        .max(slot.max_input_gap_us_atomic.load(Ordering::Acquire));
    d.burst_count = slot.burst_count.load(Ordering::Acquire);
    d.ci_ms = f32::from_bits(slot.ci_ms_bits.load(Ordering::Acquire));
    d.polling_hz = f32::from_bits(slot.polling_hz_bits.load(Ordering::Acquire));
    d.pace_us = r.last_pace_us;
    d.conn_latency = slot.conn_latency.load(Ordering::Acquire);
    d.last_packet_id = r.packet_id;
    d.health_state = SW2_BLE_HEALTH_NORMAL;
    d.effective_hz = if r.last_pace_us > 0 {
        1_000_000.0 / (r.last_pace_us as f32)
    } else {
        62.5
    };
    d.first_raw_count = r.first_raw_count;
    d.first_raw_len = r.first_raw_len;
    d.first_raw_pkts = r.first_raw_pkts;
    d.rumble_uuid = r.rumble_uuid;
    *out_diag = d;
    true
}

#[no_mangle]
pub extern "C" fn sw2_bridge_set_rumble_weak_boost(weak_boost_0_to_1: f32) {
    let clamped = if weak_boost_0_to_1.is_finite() {
        weak_boost_0_to_1.clamp(0.0, 1.0)
    } else {
        0.0
    };
    core().weak_boost_bits.store(clamped.to_bits(), Ordering::Release);
}

#[no_mangle]
pub extern "C" fn sw2_bridge_get_rumble_weak_boost() -> f32 {
    f32::from_bits(core().weak_boost_bits.load(Ordering::Acquire))
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_encode_hd_rumble2_frame(
    low_amp: f32,
    low_freq: f32,
    high_amp: f32,
    high_freq: f32,
    nx2_mode: i32,
    headroom: f32,
    out_frame5: *mut u8,
) {
    if out_frame5.is_null() {
        return;
    }
    let frame = encode_hd_rumble2_frame_internal(
        low_amp, low_freq, high_amp, high_freq, nx2_mode, headroom, 1.0, 0.0,
    );
    let packed = frame.pack();
    std::slice::from_raw_parts_mut(out_frame5, 5).copy_from_slice(&packed);
}

#[no_mangle]
pub unsafe extern "C" fn sw2_bridge_encode_hd_rumble2_frame_ex(
    low_amp: f32,
    low_freq: f32,
    high_amp: f32,
    high_freq: f32,
    nx2_mode: i32,
    headroom: f32,
    user_gain: f32,
    weak_boost: f32,
    out_frame5: *mut u8,
) {
    if out_frame5.is_null() {
        return;
    }
    let frame = encode_hd_rumble2_frame_internal(
        low_amp, low_freq, high_amp, high_freq, nx2_mode, headroom, user_gain, weak_boost,
    );
    let packed = frame.pack();
    std::slice::from_raw_parts_mut(out_frame5, 5).copy_from_slice(&packed);
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::thread;

    static TEST_SERIAL: Mutex<()> = Mutex::new(());

    fn make_reg(key: u64, kind: u32, pid: u16, transport: u32) -> Sw2ControllerRegistration {
        Sw2ControllerRegistration {
            device_key: key,
            vendor_id: SW2_NINTENDO_VID,
            product_id: pid,
            kind,
            transport,
            ci_ms: 15.0,
            conn_latency: 0,
            has_rumble_handle: 1,
            _pad: 0,
            primary_cal: Sw2StickCal {
                center_x: 2048,
                center_y: 2048,
                min_x: 1400,
                max_x: 1400,
                min_y: 1400,
                max_y: 1400,
                valid: 1,
                _pad: [0; 3],
            },
            secondary_cal: Sw2StickCal {
                center_x: 2048,
                center_y: 2048,
                min_x: 1400,
                max_x: 1400,
                min_y: 1400,
                max_y: 1400,
                valid: 1,
                _pad: [0; 3],
            },
            serial: [0; SW2_MAX_SERIAL_LEN],
            name: [0; SW2_MAX_NAME_LEN],
        }
    }

    #[test]
    fn ble_vs_usb_pro2_button_parity_including_c_gl_gr() {
        // Verify every Pro Controller 2 button bit matches between BLE Report 0x05 and USB Report 0x09
        let cases: &[(u8, u8, u8, u32)] = &[
            (0x01, 0x00, 0x00, SW2_BTN_B),
            (0x02, 0x00, 0x00, SW2_BTN_A),
            (0x04, 0x00, 0x00, SW2_BTN_Y),
            (0x08, 0x00, 0x00, SW2_BTN_X),
            (0x10, 0x00, 0x00, SW2_BTN_R),
            (0x20, 0x00, 0x00, SW2_BTN_ZR),
            (0x40, 0x00, 0x00, SW2_BTN_PLUS),
            (0x80, 0x00, 0x00, SW2_BTN_R_STICK),
            (0x00, 0x01, 0x00, SW2_BTN_DOWN),
            (0x00, 0x02, 0x00, SW2_BTN_RIGHT),
            (0x00, 0x04, 0x00, SW2_BTN_LEFT),
            (0x00, 0x08, 0x00, SW2_BTN_UP),
            (0x00, 0x10, 0x00, SW2_BTN_L),
            (0x00, 0x20, 0x00, SW2_BTN_ZL),
            (0x00, 0x40, 0x00, SW2_BTN_MINUS),
            (0x00, 0x80, 0x00, SW2_BTN_L_STICK),
            (0x00, 0x00, 0x01, SW2_BTN_HOME),
            (0x00, 0x00, 0x02, SW2_BTN_CAPTURE),
            (0x00, 0x00, 0x04, SW2_BTN_GR),
            (0x00, 0x00, 0x08, SW2_BTN_GL),
            (0x00, 0x00, 0x10, SW2_BTN_C),
        ];
        for &(b0, b1, b2, expected) in cases {
            assert_eq!(pro2_report09_buttons_to_canonical(b0, b1, b2), expected);
        }
        // Combined C + GL + GR + A + ZL chord
        assert_eq!(
            pro2_report09_buttons_to_canonical(0x02, 0x20, 0x1C),
            SW2_BTN_A | SW2_BTN_ZL | SW2_BTN_C | SW2_BTN_GL | SW2_BTN_GR
        );
    }

    #[test]
    fn left_joycon2_junk_byte_guard_blocks_0x0b_0x0d_and_right_stick_garbage() {
        let _guard = TEST_SERIAL.lock().unwrap();
        let reg = make_reg(0xAABB_CCDD_0001, SW2_KIND_JOYCON2_LEFT, SW2_PID_JOYCON2_LEFT, SW2_TRANSPORT_BLE);
        let slot = unsafe { sw2_bridge_register_device(&reg) };
        assert!(slot >= 0);

        // First send valid centered left stick (2048, 2048) + garbage right-stick bytes at 0x0D..0x0F
        let mut rpt = [0u8; 63];
        rpt[10] = 0x00;
        rpt[11] = 0x08;
        rpt[12] = 0x80; // left = (2048, 2048)
        rpt[13] = 0xFF;
        rpt[14] = 0xAA;
        rpt[15] = 0x55; // garbage right-stick bytes
        assert!(unsafe { sw2_bridge_ingest_report(slot as u32, 0x05, rpt.as_ptr(), rpt.len(), 10_000) });

        let mut snap = Sw2ControllerSnapshot::default();
        assert!(unsafe { sw2_bridge_read_snapshot(slot as u32, &mut snap) });
        assert_eq!(snap.stick_junk_guarded, 1);
        assert_eq!(snap.right_stick_x, 0.0);
        assert_eq!(snap.right_stick_y, 0.0);
        assert_eq!(snap.raw_left_x, 2048);
        assert_eq!(snap.raw_left_y, 2048);

        // Now inject all-0xFF corruption across 0x0A..0x0D -> must preserve last good left stick
        rpt[10] = 0xFF;
        rpt[11] = 0xFF;
        rpt[12] = 0xFF;
        assert!(unsafe { sw2_bridge_ingest_report(slot as u32, 0x05, rpt.as_ptr(), rpt.len(), 25_000) });
        assert!(unsafe { sw2_bridge_read_snapshot(slot as u32, &mut snap) });
        assert_eq!(snap.stick_junk_guarded, 1);
        assert_eq!(snap.left_stick_x, 0.0);
        assert_eq!(snap.left_stick_y, 0.0);

        sw2_bridge_unregister_device(slot as u32);
    }

    #[test]
    fn six_plus_concurrent_slots_update_lock_free_without_cross_slot_blocking() {
        let _guard = TEST_SERIAL.lock().unwrap();
        // 2 pairs of Joy-Con 2 (4 slots) + 2 Pro Controller 2s (2 slots) = 6 concurrent devices
        let specs = [
            (0x1001u64, SW2_KIND_JOYCON2_LEFT, SW2_PID_JOYCON2_LEFT, SW2_TRANSPORT_BLE),
            (0x1002u64, SW2_KIND_JOYCON2_RIGHT, SW2_PID_JOYCON2_RIGHT, SW2_TRANSPORT_BLE),
            (0x1003u64, SW2_KIND_JOYCON2_LEFT, SW2_PID_JOYCON2_LEFT, SW2_TRANSPORT_BLE),
            (0x1004u64, SW2_KIND_JOYCON2_RIGHT, SW2_PID_JOYCON2_RIGHT, SW2_TRANSPORT_BLE),
            (0x1005u64, SW2_KIND_PRO_CONTROLLER2, SW2_PID_PRO_CONTROLLER2, SW2_TRANSPORT_BLE),
            (0x1006u64, SW2_KIND_PRO_CONTROLLER2, SW2_PID_PRO_CONTROLLER2, SW2_TRANSPORT_USB),
        ];
        let mut slots = Vec::new();
        for &(key, kind, pid, tr) in &specs {
            let reg = make_reg(key, kind, pid, tr);
            let s = unsafe { sw2_bridge_register_device(&reg) };
            assert!(s >= 0);
            slots.push((s as u32, tr));
        }

        let mut handles = Vec::new();
        for (i, &(slot, tr)) in slots.iter().enumerate() {
            handles.push(thread::spawn(move || {
                for tick in 1..=200u64 {
                    if tr == SW2_TRANSPORT_USB {
                        let mut rpt = [0u8; 16];
                        rpt[2] = 0x02; // A
                        rpt[4] = 0x1C; // C + GL + GR
                        rpt[5] = 0x00;
                        rpt[6] = 0x08;
                        rpt[7] = 0x80;
                        rpt[8] = 0x00;
                        rpt[9] = 0x08;
                        rpt[10] = 0x80;
                        assert!(unsafe {
                            sw2_bridge_ingest_report(slot, 0x09, rpt.as_ptr(), rpt.len(), tick * 2_000)
                        });
                    } else {
                        let mut rpt = [0u8; 63];
                        let btn = if i % 2 == 0 { SW2_BTN_L } else { SW2_BTN_R | SW2_BTN_C };
                        rpt[4..8].copy_from_slice(&btn.to_le_bytes());
                        rpt[10] = 0x00;
                        rpt[11] = 0x08;
                        rpt[12] = 0x80;
                        rpt[13] = 0x00;
                        rpt[14] = 0x08;
                        rpt[15] = 0x80;
                        assert!(unsafe {
                            sw2_bridge_ingest_report(slot, 0x05, rpt.as_ptr(), rpt.len(), tick * 15_000)
                        });
                    }
                    let mut snap = Sw2ControllerSnapshot::default();
                    assert!(unsafe { sw2_bridge_read_snapshot(slot, &mut snap) });
                    assert_eq!(snap.connected, 1);
                }
            }));
        }
        for h in handles {
            h.join().unwrap();
        }
        for &(slot, _) in &slots {
            let mut snap = Sw2ControllerSnapshot::default();
            assert!(unsafe { sw2_bridge_read_snapshot(slot, &mut snap) });
            assert_eq!(snap.seq, 200);
            sw2_bridge_unregister_device(slot);
        }
    }

    #[test]
    fn hd_rumble2_40bit_encoder_console_law_and_no_double_boost() {
        // 110 Hz -> 333, 160 Hz -> 385, 320 Hz -> 481, >3500 Hz clamped to 812
        assert_eq!(encode_freq_10bit(110.0, 385), 333);
        assert_eq!(encode_freq_10bit(160.0, 385), 385);
        assert_eq!(encode_freq_10bit(320.0, 481), 481);
        assert_eq!(encode_freq_10bit(7048.0, 481), 812);

        // Sub-LSB noise floor (<= 0.001) gates cleanly to zero EVEN at 150% Strength + 100% Weak Boost
        let quiet = encode_hd_rumble2_frame_internal(0.0005, 160.0, 0.001, 320.0, 2, 1.0, 1.5, 1.0);
        assert!(!quiet.is_active());
        let quiet_jc2 = encode_hd_rumble2_frame_internal(
            0.001, 160.0, 0.001, 320.0, 0, HD_RUMBLE2_JC2_HEADROOM, 1.5, 1.0,
        );
        assert!(!quiet_jc2.is_active());

        // Console 0.98 total-energy cap guarantees Pro 2 LF + HF never clip 1023
        let maxed = encode_hd_rumble2_frame_internal(1.0, 160.0, 1.0, 320.0, 2, 1.0, 1.5, 1.0);
        assert!(maxed.lf_amp + maxed.hf_amp <= 1002);
        assert_eq!(maxed.lf_freq, 385);
        assert_eq!(maxed.hf_freq, 481);

        // Joy-Con 2 safe LRA ceiling at 100% gain guarantees LF + HF <= 450 (libjoy2 rumble.rs:27)
        let jc2_100 = encode_hd_rumble2_frame_internal(
            1.0, 160.0, 1.0, 320.0, 2, HD_RUMBLE2_JC2_HEADROOM, 1.0, 0.0,
        );
        assert!(jc2_100.lf_amp + jc2_100.hf_amp <= HD_RUMBLE2_JC2_MAX_SAFE_AMP);

        // Mode 2 curve lifts tiny Switch 2 game amplitudes (0.05 -> ~37% of ceiling) cleanly
        let jc2_subtle = encode_hd_rumble2_frame_internal(
            0.05, 160.0, 0.0, 320.0, 2, HD_RUMBLE2_JC2_HEADROOM, 1.0, 0.0,
        );
        assert!(jc2_subtle.lf_amp >= 140 && jc2_subtle.lf_amp <= 200);

        // Weak Boost (0% vs 100%) measurably lifts subtle low amplitudes (0.001..0.35) without raising silence
        let base_low = encode_hd_rumble2_frame_internal(
            0.05, 160.0, 0.0, 320.0, 0, HD_RUMBLE2_JC2_HEADROOM, 1.0, 0.0,
        );
        let lifted_low = encode_hd_rumble2_frame_internal(
            0.05, 160.0, 0.0, 320.0, 0, HD_RUMBLE2_JC2_HEADROOM, 1.0, 1.0,
        );
        assert!(lifted_low.lf_amp > base_low.lf_amp);

        // Hard Joy-Con 2 combined ceiling (<= 450/1023) holds across ALL inputs even at 150% Strength + 100% Weak Boost
        for step in 0..=100 {
            let a = (step as f32) / 100.0;
            for mode in [0, 2] {
                let f = encode_hd_rumble2_frame_internal(
                    a, 160.0, a, 320.0, mode, HD_RUMBLE2_JC2_HEADROOM, 1.5, 1.0,
                );
                assert!(f.lf_amp + f.hf_amp <= HD_RUMBLE2_JC2_MAX_SAFE_AMP);
            }
        }
    }

    #[test]
    fn dual_joycon2_30s_synthetic_stress_parity_and_steady_delivery() {
        let _guard = TEST_SERIAL.lock().unwrap();
        let reg_l = make_reg(0xDEADBEEF0001, SW2_KIND_JOYCON2_LEFT, SW2_PID_JOYCON2_LEFT, SW2_TRANSPORT_BLE);
        let reg_r = make_reg(0xDEADBEEF0002, SW2_KIND_JOYCON2_RIGHT, SW2_PID_JOYCON2_RIGHT, SW2_TRANSPORT_BLE);
        let slot_l = unsafe { sw2_bridge_register_device(&reg_l) } as u32;
        let slot_r = unsafe { sw2_bridge_register_device(&reg_r) } as u32;
        sw2_bridge_reset_rumble_diagnostics(slot_l);
        sw2_bridge_reset_rumble_diagnostics(slot_r);

        // Simulate 30 seconds of symmetric dual Joy-Con 2 steady 15 ms delivery (ZERO dedup, ZERO rx_pause!)
        sw2_bridge_set_test_mode(true);
        let mut expected_seq_l = 0u8;
        let mut expected_seq_r = 0u8;
        let mut pkt_l = [0u8; SW2_USB_PRO2_RUMBLE_SIZE];
        let mut pkt_r = [0u8; SW2_USB_PRO2_RUMBLE_SIZE];
        let rx_rpt = [0u8; 63];
        for tick in 0..2000u64 {
            let t_us = (tick + 1) * 15_000;
            assert!(unsafe { sw2_bridge_ingest_report(slot_l, 0x05, rx_rpt.as_ptr(), rx_rpt.len(), t_us) });
            assert!(unsafe { sw2_bridge_ingest_report(slot_r, 0x05, rx_rpt.as_ptr(), rx_rpt.len(), t_us) });

            let amp = 0.5 + 0.35 * ((tick as f32) * 0.05).sin();
            let freq = 120.0 + 180.0 * ((tick as f32) / 2000.0);
            assert!(sw2_bridge_submit_test_vibration(
                slot_l, SW2_RUMBLE_SIDE_LEFT, amp, freq, amp * 0.5, freq * 2.0, 2, 1.0, t_us
            ));
            assert!(sw2_bridge_submit_test_vibration(
                slot_r, SW2_RUMBLE_SIDE_RIGHT, amp, freq, amp * 0.5, freq * 2.0, 2, 1.0, t_us
            ));
            // Background idle write attempt during test mode MUST be suppressed!
            assert!(sw2_bridge_submit_vibration(
                slot_l, SW2_RUMBLE_SIDE_LEFT, 0.0, 160.0, 0.0, 320.0, 0, 1.0, t_us + 100
            ));

            let (mut act_l, mut neu_l) = (false, false);
            let (mut act_r, mut neu_r) = (false, false);
            let len_l = unsafe {
                sw2_bridge_build_rumble_packet(slot_l, t_us + 200, pkt_l.as_mut_ptr(), pkt_l.len(), &mut act_l, &mut neu_l)
            };
            let len_r = unsafe {
                sw2_bridge_build_rumble_packet(slot_r, t_us + 200, pkt_r.as_mut_ptr(), pkt_r.len(), &mut act_r, &mut neu_r)
            };
            // Every active tick MUST emit a compact 17-byte single-actuator 0x70 packet
            // (Switch2Connect controller.py:4159 — fits in 1 BLE ATT PDU without fragmentation)
            assert_eq!(len_l, SW2_BLE_JC2_RUMBLE_SIZE);
            assert_eq!(len_r, SW2_BLE_JC2_RUMBLE_SIZE);
            assert!(act_l && !neu_l);
            assert!(act_r && !neu_r);
            assert_eq!(pkt_l[0], 0x00);
            assert_eq!(pkt_r[0], 0x00);
            assert_eq!(pkt_l[1], 0x70 | expected_seq_l);
            assert_eq!(pkt_r[1], 0x70 | expected_seq_r);
            assert_eq!(&pkt_l[..SW2_BLE_JC2_RUMBLE_SIZE], &pkt_r[..SW2_BLE_JC2_RUMBLE_SIZE]);
            expected_seq_l = (expected_seq_l + 1) & 0x0F;
            expected_seq_r = (expected_seq_r + 1) & 0x0F;

            unsafe {
                sw2_bridge_record_rumble_tx(slot_l, true, 30, pkt_l.as_ptr(), len_l, neu_l);
                sw2_bridge_record_rumble_tx(slot_r, true, 30, pkt_r.as_ptr(), len_r, neu_r);
            }
        }
        sw2_bridge_set_test_mode(false);

        let mut diag_l = Sw2RumbleDiagnostics::default();
        let mut diag_r = Sw2RumbleDiagnostics::default();
        assert!(unsafe { sw2_bridge_get_rumble_diagnostics(slot_l, &mut diag_l) });
        assert!(unsafe { sw2_bridge_get_rumble_diagnostics(slot_r, &mut diag_r) });
        assert_eq!(diag_l.packets_sent, 2000);
        assert_eq!(diag_r.packets_sent, 2000);
        assert_eq!(diag_l.packets_dedup_skipped, 0);
        assert_eq!(diag_l.packets_rx_paused, 0);
        assert_eq!(diag_l.neutral_interleaved, 0);
        assert_eq!(diag_r.neutral_interleaved, 0);
        assert_eq!(diag_l.burst_count, 0);
        assert_eq!(diag_r.burst_count, 0);
        assert_eq!(diag_l.first_raw_count, 3);
        assert_eq!(diag_r.first_raw_count, 3);
        assert_eq!(sw2_bridge_recommended_ble_pace_us(slot_l, 35_000_000), BLE_TICK_PACE_US);
        assert_eq!(sw2_bridge_recommended_ble_pace_us(slot_r, 35_000_000), BLE_TICK_PACE_US);

        // Explicit stop emits exactly 3x neutral stop frames then goes idle (len == 0)
        sw2_bridge_stop_all_vibration(35_000_000);
        for stop_i in 0..3 {
            let mut prio = false;
            assert!(unsafe { sw2_bridge_has_rumble_work(slot_l, &mut prio) });
            assert!(prio);
            let (mut act, mut neu) = (true, false);
            let len_l = unsafe {
                sw2_bridge_build_rumble_packet(
                    slot_l,
                    35_000_000 + (stop_i + 1) * 15_000,
                    pkt_l.as_mut_ptr(),
                    pkt_l.len(),
                    &mut act,
                    &mut neu,
                )
            };
            assert_eq!(len_l, SW2_BLE_JC2_RUMBLE_SIZE);
            assert!(!act && neu);
        }
        let mut prio = true;
        assert!(!unsafe { sw2_bridge_has_rumble_work(slot_l, &mut prio) });
        let (mut act, mut neu) = (true, false);
        let idle_len = unsafe {
            sw2_bridge_build_rumble_packet(slot_l, 35_060_000, pkt_l.as_mut_ptr(), pkt_l.len(), &mut act, &mut neu)
        };
        assert_eq!(idle_len, 0);

        sw2_bridge_unregister_device(slot_l);
        sw2_bridge_unregister_device(slot_r);
    }

    #[test]
    fn sustained_tone_never_dedups_or_downshifts_to_33ms_and_rolling_hz_stays_sane() {
        let _guard = TEST_SERIAL.lock().unwrap();
        let reg_l = make_reg(0xCAFEBABE0001, SW2_KIND_JOYCON2_LEFT, SW2_PID_JOYCON2_LEFT, SW2_TRANSPORT_BLE);
        let reg_r = make_reg(0xCAFEBABE0002, SW2_KIND_JOYCON2_RIGHT, SW2_PID_JOYCON2_RIGHT, SW2_TRANSPORT_BLE);
        let slot_l = unsafe { sw2_bridge_register_device(&reg_l) } as u32;
        let slot_r = unsafe { sw2_bridge_register_device(&reg_r) } as u32;
        sw2_bridge_reset_rumble_diagnostics(slot_l);
        sw2_bridge_reset_rumble_diagnostics(slot_r);

        let rpt = [0u8; 63];
        for i in 1..=66u64 {
            assert!(unsafe { sw2_bridge_ingest_report(slot_l, 0x05, rpt.as_ptr(), rpt.len(), i * 15_000) });
            assert!(unsafe { sw2_bridge_ingest_report(slot_r, 0x05, rpt.as_ptr(), rpt.len(), i * 15_000) });
        }

        // Constant sustained tone MUST keep emitting 0x70 on every 15 ms tick (never dedup-skipped!)
        let base_t = 66 * 15_000;
        let mut pkt = [0u8; SW2_USB_PRO2_RUMBLE_SIZE];
        let (mut act, mut neu) = (false, false);
        assert!(sw2_bridge_submit_test_vibration(
            slot_l, SW2_RUMBLE_SIDE_LEFT, 0.7, 659.25, 0.35, 1318.5, 0, 1.0, base_t
        ));
        for k in 0..10u64 {
            let len = unsafe {
                sw2_bridge_build_rumble_packet(
                    slot_l,
                    base_t + k * 15_000,
                    pkt.as_mut_ptr(),
                    pkt.len(),
                    &mut act,
                    &mut neu,
                )
            };
            assert_eq!(len, SW2_BLE_JC2_RUMBLE_SIZE);
            assert!(act && !neu);
            assert_eq!(pkt[1], 0x70 | (k as u8 & 0x0F));
        }

        // Even after a 95 ms RX gap + 6-packet burst, pace NEVER drops to 33333 us and rolling Hz stays sane
        let burst_start = base_t + 95_000;
        for b in 0..6u64 {
            assert!(unsafe {
                sw2_bridge_ingest_report(slot_l, 0x05, rpt.as_ptr(), rpt.len(), burst_start + b * 200)
            });
        }
        assert_eq!(sw2_bridge_recommended_ble_pace_us(slot_l, burst_start + 2_000), BLE_TICK_PACE_US);
        let mut diag_l = Sw2RumbleDiagnostics::default();
        assert!(unsafe { sw2_bridge_get_rumble_diagnostics(slot_l, &mut diag_l) });
        assert!(diag_l.polling_hz < 120.0, "rolling Hz spiked to {}", diag_l.polling_hz);
        assert_eq!(diag_l.burst_count, 1);
        assert_eq!(diag_l.packets_rx_paused, 0);
        assert_eq!(diag_l.packets_dedup_skipped, 0);

        sw2_bridge_unregister_device(slot_l);
        sw2_bridge_unregister_device(slot_r);
    }

    #[test]
    fn nso_gamecube_poweroff_guard_and_idle_watchdog_stop() {
        let _guard = TEST_SERIAL.lock().unwrap();
        // NSO GameCube (057E:2073) MUST NEVER emit HD rumble packets (powers off controller per
        // _refs/switch2-controllers-linux).
        let reg_gc = make_reg(
            0xABCD00002073,
            SW2_KIND_NSO_GAMECUBE,
            SW2_PID_NSO_GAMECUBE,
            SW2_TRANSPORT_BLE,
        );
        let slot_gc = unsafe { sw2_bridge_register_device(&reg_gc) } as u32;
        assert!(sw2_bridge_submit_vibration(
            slot_gc,
            SW2_RUMBLE_SIDE_BOTH,
            0.8,
            160.0,
            0.8,
            320.0,
            2,
            1.0,
            100_000,
        ));
        let mut prio = true;
        assert!(!unsafe { sw2_bridge_has_rumble_work(slot_gc, &mut prio) });
        let mut pkt = [0u8; SW2_USB_PRO2_RUMBLE_SIZE];
        let (mut act, mut neu) = (true, false);
        assert_eq!(
            unsafe {
                sw2_bridge_build_rumble_packet(
                    slot_gc,
                    115_000,
                    pkt.as_mut_ptr(),
                    pkt.len(),
                    &mut act,
                    &mut neu,
                )
            },
            0
        );
        sw2_bridge_unregister_device(slot_gc);

        // Idle watchdog: submitting active rumble at t=100ms then freezing for >1s emits 3x neutral
        // stop frames and returns to idle (len == 0), preventing 2000ms hanging rumble!
        let reg_l = make_reg(
            0xABCD00002067,
            SW2_KIND_JOYCON2_LEFT,
            SW2_PID_JOYCON2_LEFT,
            SW2_TRANSPORT_BLE,
        );
        let slot_l = unsafe { sw2_bridge_register_device(&reg_l) } as u32;
        assert!(sw2_bridge_submit_vibration(
            slot_l,
            SW2_RUMBLE_SIDE_LEFT,
            0.6,
            160.0,
            0.4,
            320.0,
            2,
            1.0,
            100_000,
        ));
        let len_active = unsafe {
            sw2_bridge_build_rumble_packet(
                slot_l,
                115_000,
                pkt.as_mut_ptr(),
                pkt.len(),
                &mut act,
                &mut neu,
            )
        };
        assert_eq!(len_active, SW2_BLE_JC2_RUMBLE_SIZE);
        assert!(act && !neu);

        // Jump forward > 1.0 s with zero new submissions -> 3x neutral stop frames then idle (0)
        for stop_i in 0..3u64 {
            let len_stop = unsafe {
                sw2_bridge_build_rumble_packet(
                    slot_l,
                    1_200_000 + stop_i * 15_000,
                    pkt.as_mut_ptr(),
                    pkt.len(),
                    &mut act,
                    &mut neu,
                )
            };
            assert_eq!(len_stop, SW2_BLE_JC2_RUMBLE_SIZE);
            assert!(!act && neu);
        }
        assert_eq!(
            unsafe {
                sw2_bridge_build_rumble_packet(
                    slot_l,
                    1_260_000,
                    pkt.as_mut_ptr(),
                    pkt.len(),
                    &mut act,
                    &mut neu,
                )
            },
            0
        );
        sw2_bridge_unregister_device(slot_l);
    }

    #[test]
    fn ble_scanner_auto_stop_lifecycle_and_charging_grip_gl_gr() {
        let _guard = TEST_SERIAL.lock().unwrap();
        sw2_bridge_reset_scanner_for_test(1_000_000);
        sw2_set_scan_mode(SW2_SCAN_MODE_AUTO_STOP);
        sw2_bridge_notify_scan_startup(1_000_000);
        assert!(sw2_bridge_poll_scan_wanted(1_000_000));
        assert!(sw2_is_scanning());
        assert_eq!(sw2_get_scan_reason(), SW2_SCAN_REASON_STARTUP);

        // 45 s startup timeout stops scanning automatically when nothing connects
        assert!(sw2_bridge_poll_scan_wanted(45_999_999));
        assert!(!sw2_bridge_poll_scan_wanted(46_000_000));
        assert!(!sw2_is_scanning());
        assert_eq!(sw2_get_scan_reason(), SW2_SCAN_REASON_IDLE);

        // Fresh startup: connecting Left half alone keeps scanning; even switching Always -> Auto-Stop
        // with only 1 lone Joy-Con 2 must keep scanning until Right completes the pair
        sw2_bridge_notify_scan_startup(50_000_000);
        assert!(sw2_is_scanning());
        let reg_l = make_reg(
            0xAA11_2233_4401,
            SW2_KIND_JOYCON2_LEFT,
            SW2_PID_JOYCON2_LEFT,
            SW2_TRANSPORT_BLE,
        );
        let reg_r = make_reg(
            0xAA11_2233_4402,
            SW2_KIND_JOYCON2_RIGHT,
            SW2_PID_JOYCON2_RIGHT,
            SW2_TRANSPORT_BLE,
        );
        let slot_l = unsafe { sw2_bridge_register_device(&reg_l) } as u32;
        assert!(sw2_is_scanning());
        sw2_set_scan_mode(SW2_SCAN_MODE_ALWAYS_SCAN);
        assert!(sw2_is_scanning());
        sw2_set_scan_mode(SW2_SCAN_MODE_AUTO_STOP);
        assert!(sw2_is_scanning());
        let slot_r = unsafe { sw2_bridge_register_device(&reg_r) } as u32;
        assert!(!sw2_is_scanning());
        assert_eq!(sw2_get_scan_reason(), SW2_SCAN_REASON_IDLE);
        assert!(sw2_bridge_active_slot_count() >= 2);

        // Manual Scan mode: never stops on connects or timeout; stops ONLY on sw2_stop_scan()
        sw2_set_scan_mode(SW2_SCAN_MODE_MANUAL);
        assert!(!sw2_is_scanning());
        sw2_start_scan(0, 51_000_000);
        assert!(sw2_is_scanning());
        assert!(sw2_bridge_poll_scan_wanted(500_000_000));
        let reg_pro = make_reg(
            0xAA11_2233_4403,
            SW2_KIND_PRO_CONTROLLER2,
            SW2_PID_PRO_CONTROLLER2,
            SW2_TRANSPORT_BLE,
        );
        let slot_pro = unsafe { sw2_bridge_register_device(&reg_pro) } as u32;
        assert!(sw2_is_scanning());
        assert!(sw2_bridge_active_slot_count() >= 3);
        sw2_stop_scan();
        assert!(!sw2_is_scanning());
        sw2_set_scan_mode(SW2_SCAN_MODE_AUTO_STOP);

        // Unexpected disconnect of Right half reopens recovery scan; reconnecting stops it
        sw2_bridge_unregister_device(slot_r);
        assert!(sw2_is_scanning());
        assert_eq!(sw2_get_scan_reason(), SW2_SCAN_REASON_RECOVERY);
        let slot_r2 = unsafe { sw2_bridge_register_device(&reg_r) } as u32;
        assert!(!sw2_is_scanning());
        assert_eq!(sw2_get_scan_reason(), SW2_SCAN_REASON_IDLE);

        // Intentional sleep does NOT reopen scanning
        sw2_bridge_mark_intentional_sleep(slot_pro);
        sw2_bridge_unregister_device(slot_pro);
        assert!(!sw2_is_scanning());

        // Charging grip enable command bytes (08:02 payload 01 00 00 00) & GL/GR Report 0x05 parsing
        let mut grip_ble = [0u8; 16];
        let mut grip_usb = [0u8; 16];
        assert_eq!(
            unsafe {
                sw2_bridge_build_charging_grip_enable_command(true, grip_ble.as_mut_ptr(), grip_ble.len())
            },
            12
        );
        assert_eq!(&grip_ble[..12], &[0x08, 0x91, 0x01, 0x02, 0x00, 0x04, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00]);
        assert_eq!(
            unsafe {
                sw2_bridge_build_charging_grip_enable_command(false, grip_usb.as_mut_ptr(), grip_usb.len())
            },
            12
        );
        assert_eq!(grip_usb[2], 0x00);

        let mut rpt_l = [0u8; 63];
        rpt_l[4..8].copy_from_slice(&SW2_BTN_GL.to_le_bytes());
        assert!(unsafe { sw2_bridge_ingest_report(slot_l, 0x05, rpt_l.as_ptr(), rpt_l.len(), 32_000_000) });
        let mut snap_l = Sw2ControllerSnapshot::default();
        assert!(unsafe { sw2_bridge_read_snapshot(slot_l, &mut snap_l) });
        assert_eq!(snap_l.buttons & SW2_BTN_GL, SW2_BTN_GL);

        let mut rpt_r = [0u8; 63];
        rpt_r[4..8].copy_from_slice(&SW2_BTN_GR.to_le_bytes());
        assert!(unsafe { sw2_bridge_ingest_report(slot_r2, 0x05, rpt_r.as_ptr(), rpt_r.len(), 32_000_000) });
        let mut snap_r = Sw2ControllerSnapshot::default();
        assert!(unsafe { sw2_bridge_read_snapshot(slot_r2, &mut snap_r) });
        assert_eq!(snap_r.buttons & SW2_BTN_GR, SW2_BTN_GR);

        sw2_bridge_mark_intentional_sleep(slot_l);
        sw2_bridge_mark_intentional_sleep(slot_r2);
        sw2_bridge_unregister_device(slot_l);
        sw2_bridge_unregister_device(slot_r2);
    }
}
