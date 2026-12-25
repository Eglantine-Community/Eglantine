// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#ifdef __linux__

#include "platform/linux/sw2_linux_ble.h"

#include <cerrno>
#include <cstring>
#include <fcntl.h>
#include <poll.h>
#include <strings.h>
#include <sys/socket.h>
#include <unistd.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstring>
#include <mutex>
#include <string>
#include <thread>
#include <unordered_map>
#include <vector>

#ifdef SW2_ENABLE_DBUS
#include <dbus/dbus.h>
#endif

#include "sw2_input_bridge.h"

namespace Sw2Bridge::Linux {
namespace {

constexpr int kAfBluetooth = 31;
constexpr int kBtProtoL2cap = 0;
constexpr int kSolBluetooth = 274;
constexpr int kBtSecurity = 4;
constexpr uint8_t kBtSecurityLow = 1;
constexpr uint8_t kBdAddrLePublic = 1;
constexpr uint8_t kBdAddrLeRandom = 2;
constexpr uint16_t kL2capCidAtt = 4;

struct Sw2BdAddr {
    uint8_t b[6];
};

struct Sw2SockAddrL2 {
    sa_family_t l2_family;
    uint16_t l2_psm;
    Sw2BdAddr l2_bdaddr;
    uint16_t l2_cid;
    uint8_t l2_bdaddr_type;
};

struct Sw2BtSecurity {
    uint8_t level;
    uint8_t key_size;
};

uint64_t SteadyNowUs() noexcept {
    return static_cast<uint64_t>(
        std::chrono::duration_cast<std::chrono::microseconds>(
            std::chrono::steady_clock::now().time_since_epoch())
            .count());
}

bool ParseMacString(const std::string& mac, Sw2BdAddr& out_bd, uint64_t& out_key) noexcept {
    unsigned int parts[6]{};
    if (std::sscanf(mac.c_str(), "%2x:%2x:%2x:%2x:%2x:%2x", &parts[5], &parts[4], &parts[3],
                    &parts[2], &parts[1], &parts[0]) != 6) {
        return false;
    }
    uint64_t k = 0;
    for (int i = 0; i < 6; ++i) {
        out_bd.b[i] = static_cast<uint8_t>(parts[i]);
        k |= static_cast<uint64_t>(out_bd.b[i]) << (i * 8);
    }
    out_key = k;
    return true;
}

bool SendAttWriteCmd(int fd, uint16_t handle, const uint8_t* data, size_t len) noexcept {
    if (fd < 0 || !data || len == 0 || len > 240) {
        return false;
    }
    std::array<uint8_t, 256> pdu{};
    pdu[0] = 0x52u;
    pdu[1] = static_cast<uint8_t>(handle & 0xFFu);
    pdu[2] = static_cast<uint8_t>((handle >> 8) & 0xFFu);
    std::memcpy(pdu.data() + 3, data, len);
    return ::send(fd, pdu.data(), 3 + len, MSG_NOSIGNAL) == static_cast<ssize_t>(3 + len);
}

bool SendAttWriteReq(int fd, uint16_t handle, const uint8_t* data, size_t len) noexcept {
    if (fd < 0 || !data || len == 0 || len > 240) {
        return false;
    }
    std::array<uint8_t, 256> pdu{};
    pdu[0] = 0x12u;
    pdu[1] = static_cast<uint8_t>(handle & 0xFFu);
    pdu[2] = static_cast<uint8_t>((handle >> 8) & 0xFFu);
    std::memcpy(pdu.data() + 3, data, len);
    return ::send(fd, pdu.data(), 3 + len, MSG_NOSIGNAL) == static_cast<ssize_t>(3 + len);
}

struct DiscoveredBluezDevice {
    std::string mac;
    uint16_t pid{0};
    uint32_t kind{SW2_KIND_PRO_CONTROLLER2};
    bool is_random{false};
};

#ifdef SW2_ENABLE_DBUS
std::string FindBluezAdapterPath(DBusConnection* bus) {
    DBusError err{};
    dbus_error_init(&err);
    DBusMessage* msg = dbus_message_new_method_call(
        "org.bluez", "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects");
    if (!msg) {
        return {};
    }
    DBusMessage* reply = dbus_connection_send_with_reply_and_block(bus, msg, 1500, &err);
    dbus_message_unref(msg);
    if (!reply || dbus_error_is_set(&err)) {
        if (dbus_error_is_set(&err)) {
            dbus_error_free(&err);
        }
        if (reply) {
            dbus_message_unref(reply);
        }
        return {};
    }
    std::string found;
    DBusMessageIter root{};
    if (dbus_message_iter_init(reply, &root) &&
        dbus_message_iter_get_arg_type(&root) == DBUS_TYPE_ARRAY) {
        DBusMessageIter obj_dict{};
        dbus_message_iter_recurse(&root, &obj_dict);
        while (!found.empty() || dbus_message_iter_get_arg_type(&obj_dict) == DBUS_TYPE_DICT_ENTRY) {
            if (dbus_message_iter_get_arg_type(&obj_dict) != DBUS_TYPE_DICT_ENTRY) {
                break;
            }
            DBusMessageIter obj_entry{};
            dbus_message_iter_recurse(&obj_dict, &obj_entry);
            const char* object_path = nullptr;
            if (dbus_message_iter_get_arg_type(&obj_entry) == DBUS_TYPE_OBJECT_PATH) {
                dbus_message_iter_get_basic(&obj_entry, &object_path);
            }
            dbus_message_iter_next(&obj_entry);
            if (object_path && dbus_message_iter_get_arg_type(&obj_entry) == DBUS_TYPE_ARRAY) {
                DBusMessageIter if_dict{};
                dbus_message_iter_recurse(&obj_entry, &if_dict);
                while (dbus_message_iter_get_arg_type(&if_dict) == DBUS_TYPE_DICT_ENTRY) {
                    DBusMessageIter if_entry{};
                    dbus_message_iter_recurse(&if_dict, &if_entry);
                    const char* if_name = nullptr;
                    if (dbus_message_iter_get_arg_type(&if_entry) == DBUS_TYPE_STRING) {
                        dbus_message_iter_get_basic(&if_entry, &if_name);
                    }
                    if (if_name && std::strcmp(if_name, "org.bluez.Adapter1") == 0) {
                        found = object_path;
                        break;
                    }
                    dbus_message_iter_next(&if_dict);
                }
            }
            if (!found.empty()) {
                break;
            }
            dbus_message_iter_next(&obj_dict);
        }
    }
    dbus_message_unref(reply);
    return found;
}

bool ParseSwitch2ManufacturerData(const std::vector<uint8_t>& bytes, uint16_t& out_pid) {
    const auto read_u16 = [&](size_t off) -> uint16_t {
        return static_cast<uint16_t>(bytes[off]) | (static_cast<uint16_t>(bytes[off + 1]) << 8);
    };
    if (bytes.size() >= 7 && read_u16(3) == SW2_NINTENDO_VID) {
        out_pid = read_u16(5);
        return true;
    }
    if (bytes.size() >= 9 && read_u16(0) == SW2_NINTENDO_BLE_COMPANY_ID &&
        read_u16(5) == SW2_NINTENDO_VID) {
        out_pid = read_u16(7);
        return true;
    }
    if (bytes.size() >= 9 && read_u16(5) == SW2_NINTENDO_VID) {
        out_pid = read_u16(7);
        return true;
    }
    return false;
}

bool SetBluezDiscoveryFilter(DBusConnection* bus, const std::string& adapter_path) {
    DBusError err{};
    dbus_error_init(&err);
    DBusMessage* msg = dbus_message_new_method_call(
        "org.bluez", adapter_path.c_str(), "org.bluez.Adapter1", "SetDiscoveryFilter");
    if (!msg) {
        return false;
    }
    DBusMessageIter args{};
    DBusMessageIter dict{};
    dbus_message_iter_init_append(msg, &args);
    dbus_message_iter_open_container(&args, DBUS_TYPE_ARRAY, "{sv}", &dict);
    const auto append_entry = [&](const char* key, const char* value) {
        DBusMessageIter entry{};
        DBusMessageIter variant{};
        dbus_message_iter_open_container(&dict, DBUS_TYPE_DICT_ENTRY, nullptr, &entry);
        dbus_message_iter_append_basic(&entry, DBUS_TYPE_STRING, &key);
        dbus_message_iter_open_container(&entry, DBUS_TYPE_VARIANT, "s", &variant);
        dbus_message_iter_append_basic(&variant, DBUS_TYPE_STRING, &value);
        dbus_message_iter_close_container(&entry, &variant);
        dbus_message_iter_close_container(&dict, &entry);
    };
    append_entry("Transport", "le");
    {
        DBusMessageIter entry{};
        DBusMessageIter variant{};
        const char* key = "DuplicateData";
        dbus_bool_t value = 1;
        dbus_message_iter_open_container(&dict, DBUS_TYPE_DICT_ENTRY, nullptr, &entry);
        dbus_message_iter_append_basic(&entry, DBUS_TYPE_STRING, &key);
        dbus_message_iter_open_container(&entry, DBUS_TYPE_VARIANT, "b", &variant);
        dbus_message_iter_append_basic(&variant, DBUS_TYPE_BOOLEAN, &value);
        dbus_message_iter_close_container(&entry, &variant);
        dbus_message_iter_close_container(&dict, &entry);
    }
    dbus_message_iter_close_container(&args, &dict);
    DBusMessage* reply = dbus_connection_send_with_reply_and_block(bus, msg, 1000, &err);
    dbus_message_unref(msg);
    if (reply) {
        dbus_message_unref(reply);
    }
    if (dbus_error_is_set(&err)) {
        dbus_error_free(&err);
        return false;
    }
    return true;
}

void SetBluezDiscovery(bool start) {
    DBusError err{};
    dbus_error_init(&err);
    DBusConnection* bus = dbus_bus_get(DBUS_BUS_SYSTEM, &err);
    if (!bus || dbus_error_is_set(&err)) {
        if (dbus_error_is_set(&err)) {
            dbus_error_free(&err);
        }
        if (bus) {
            dbus_connection_unref(bus);
        }
        return;
    }
    std::string adapter_path = FindBluezAdapterPath(bus);
    if (adapter_path.empty()) {
        adapter_path = "/org/bluez/hci0";
    }
    if (start) {
        SetBluezDiscoveryFilter(bus, adapter_path);
    }
    DBusMessage* msg = dbus_message_new_method_call(
        "org.bluez", adapter_path.c_str(), "org.bluez.Adapter1",
        start ? "StartDiscovery" : "StopDiscovery");
    if (msg != nullptr) {
        DBusMessage* reply = dbus_connection_send_with_reply_and_block(bus, msg, 1000, &err);
        dbus_message_unref(msg);
        if (reply != nullptr) {
            dbus_message_unref(reply);
        }
    }
    if (dbus_error_is_set(&err)) {
        dbus_error_free(&err);
    }
    dbus_connection_unref(bus);
}

std::vector<DiscoveredBluezDevice> QueryBluezSwitch2Devices(std::string& diag_out) {
    std::vector<DiscoveredBluezDevice> out;
    DBusError err{};
    dbus_error_init(&err);
    DBusConnection* bus = dbus_bus_get(DBUS_BUS_SYSTEM, &err);
    if (!bus || dbus_error_is_set(&err)) {
        diag_out = "BlueZ system D-Bus unavailable — ensure bluetooth.service is running.";
        dbus_error_free(&err);
        return out;
    }
    DBusMessage* msg = dbus_message_new_method_call(
        "org.bluez", "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects");
    if (!msg) {
        dbus_connection_unref(bus);
        return out;
    }
    DBusMessage* reply = dbus_connection_send_with_reply_and_block(bus, msg, 1500, &err);
    dbus_message_unref(msg);
    if (!reply || dbus_error_is_set(&err)) {
        diag_out = "BlueZ GetManagedObjects failed — ensure bluetooth.service is active.";
        dbus_error_free(&err);
        dbus_connection_unref(bus);
        return out;
    }

    DBusMessageIter root{};
    if (dbus_message_iter_init(reply, &root) &&
        dbus_message_iter_get_arg_type(&root) == DBUS_TYPE_ARRAY) {
        DBusMessageIter obj_dict{};
        dbus_message_iter_recurse(&root, &obj_dict);
        while (dbus_message_iter_get_arg_type(&obj_dict) == DBUS_TYPE_DICT_ENTRY) {
            DBusMessageIter obj_entry{};
            dbus_message_iter_recurse(&obj_dict, &obj_entry);
            dbus_message_iter_next(&obj_entry);
            if (dbus_message_iter_get_arg_type(&obj_entry) == DBUS_TYPE_ARRAY) {
                DBusMessageIter if_dict{};
                dbus_message_iter_recurse(&obj_entry, &if_dict);
                while (dbus_message_iter_get_arg_type(&if_dict) == DBUS_TYPE_DICT_ENTRY) {
                    DBusMessageIter if_entry{};
                    dbus_message_iter_recurse(&if_dict, &if_entry);
                    const char* if_name = nullptr;
                    dbus_message_iter_get_basic(&if_entry, &if_name);
                    dbus_message_iter_next(&if_entry);
                    if (if_name && std::strcmp(if_name, "org.bluez.Device1") == 0 &&
                        dbus_message_iter_get_arg_type(&if_entry) == DBUS_TYPE_ARRAY) {
                        std::string addr;
                        bool is_random = false;
                        bool matched = false;
                        bool service_match = false;
                        uint16_t pid = 0;

                        DBusMessageIter prop_dict{};
                        dbus_message_iter_recurse(&if_entry, &prop_dict);
                        while (dbus_message_iter_get_arg_type(&prop_dict) == DBUS_TYPE_DICT_ENTRY) {
                            DBusMessageIter p_entry{};
                            dbus_message_iter_recurse(&prop_dict, &p_entry);
                            const char* p_name = nullptr;
                            dbus_message_iter_get_basic(&p_entry, &p_name);
                            dbus_message_iter_next(&p_entry);
                            if (p_name &&
                                dbus_message_iter_get_arg_type(&p_entry) == DBUS_TYPE_VARIANT) {
                                DBusMessageIter var{};
                                dbus_message_iter_recurse(&p_entry, &var);
                                if (std::strcmp(p_name, "Address") == 0 &&
                                    dbus_message_iter_get_arg_type(&var) == DBUS_TYPE_STRING) {
                                    const char* s = nullptr;
                                    dbus_message_iter_get_basic(&var, &s);
                                    if (s) {
                                        addr = s;
                                    }
                                } else if (std::strcmp(p_name, "AddressType") == 0 &&
                                           dbus_message_iter_get_arg_type(&var) ==
                                               DBUS_TYPE_STRING) {
                                    const char* s = nullptr;
                                    dbus_message_iter_get_basic(&var, &s);
                                    if (s && std::strcmp(s, "random") == 0) {
                                        is_random = true;
                                    }
                                } else if (std::strcmp(p_name, "UUIDs") == 0 &&
                                           dbus_message_iter_get_arg_type(&var) ==
                                               DBUS_TYPE_ARRAY) {
                                    DBusMessageIter uuids{};
                                    dbus_message_iter_recurse(&var, &uuids);
                                    while (dbus_message_iter_get_arg_type(&uuids) ==
                                           DBUS_TYPE_STRING) {
                                        const char* uuid = nullptr;
                                        dbus_message_iter_get_basic(&uuids, &uuid);
                                        if (uuid &&
                                            strcasecmp(uuid,
                                                       "ab7de9be-89fe-49ad-828f-118f09df7fd0") == 0) {
                                            service_match = true;
                                        }
                                        dbus_message_iter_next(&uuids);
                                    }
                                } else if (std::strcmp(p_name, "ManufacturerData") == 0 &&
                                           dbus_message_iter_get_arg_type(&var) ==
                                               DBUS_TYPE_ARRAY) {
                                    DBusMessageIter mdict{};
                                    dbus_message_iter_recurse(&var, &mdict);
                                    while (dbus_message_iter_get_arg_type(&mdict) ==
                                           DBUS_TYPE_DICT_ENTRY) {
                                        DBusMessageIter mentry{};
                                        dbus_message_iter_recurse(&mdict, &mentry);
                                        uint16_t cid = 0;
                                        if (dbus_message_iter_get_arg_type(&mentry) ==
                                            DBUS_TYPE_UINT16) {
                                            dbus_message_iter_get_basic(&mentry, &cid);
                                        }
                                        dbus_message_iter_next(&mentry);
                                        if (cid == SW2_NINTENDO_BLE_COMPANY_ID &&
                                            dbus_message_iter_get_arg_type(&mentry) ==
                                                DBUS_TYPE_VARIANT) {
                                            DBusMessageIter mvar{};
                                            dbus_message_iter_recurse(&mentry, &mvar);
                                            if (dbus_message_iter_get_arg_type(&mvar) ==
                                                DBUS_TYPE_ARRAY) {
                                                DBusMessageIter bytes_it{};
                                                dbus_message_iter_recurse(&mvar, &bytes_it);
                                                std::vector<uint8_t> bytes;
                                                while (dbus_message_iter_get_arg_type(&bytes_it) ==
                                                       DBUS_TYPE_BYTE) {
                                                    unsigned char byte = 0;
                                                    dbus_message_iter_get_basic(&bytes_it, &byte);
                                                    bytes.push_back(byte);
                                                    dbus_message_iter_next(&bytes_it);
                                                }
                                                uint16_t parsed_pid = 0;
                                                if (ParseSwitch2ManufacturerData(bytes,
                                                                                 parsed_pid)) {
                                                    pid = parsed_pid;
                                                    matched = true;
                                                }
                                            }
                                        }
                                        dbus_message_iter_next(&mdict);
                                    }
                                }
                            }
                            dbus_message_iter_next(&prop_dict);
                        }

                        if ((matched || service_match) && !addr.empty()) {
                            uint32_t kind = SW2_KIND_PRO_CONTROLLER2;
                            if (pid == SW2_PID_JOYCON2_LEFT) {
                                kind = SW2_KIND_JOYCON2_LEFT;
                            } else if (pid == SW2_PID_JOYCON2_RIGHT) {
                                kind = SW2_KIND_JOYCON2_RIGHT;
                            } else if (pid == SW2_PID_NSO_GAMECUBE) {
                                kind = SW2_KIND_NSO_GAMECUBE;
                            }
                            out.push_back({addr, pid, kind, is_random});
                        }
                    }
                    dbus_message_iter_next(&if_dict);
                }
            }
            dbus_message_iter_next(&obj_dict);
        }
    }

    dbus_message_unref(reply);
    dbus_connection_unref(bus);
    diag_out = "BlueZ L2CAP ready";
    return out;
}
#endif

}

struct LinuxBleTransport::Impl {
    struct L2capSession {
        uint64_t key{0};
        std::string mac;
        int fd{-1};
        int32_t slot{-1};
        uint16_t pid{0};
        uint32_t kind{SW2_KIND_PRO_CONTROLLER2};
        uint16_t cmd_handle{0x0014};
        uint16_t rumble_handle{0x001A};
        std::atomic<bool> alive{true};
        std::jthread rx_thread;
        std::jthread rumble_thread;
    };

    std::atomic<bool> running{false};
    std::atomic<bool> force_scan{false};
    std::mutex connect_serialize_mutex;
    mutable std::mutex sessions_mutex;
    std::unordered_map<uint64_t, std::shared_ptr<L2capSession>> sessions;
    mutable std::mutex diag_mutex;
    std::string diag_text{"BlueZ L2CAP ready"};
    std::jthread scan_thread;

    void CloseSession(const std::shared_ptr<L2capSession>& s) {
        if (!s) {
            return;
        }
        s->alive.store(false, std::memory_order_release);
        if (s->fd >= 0) {
            ::shutdown(s->fd, SHUT_RDWR);
        }
        if (s->rumble_thread.joinable()) {
            s->rumble_thread.request_stop();
            s->rumble_thread.join();
        }
        if (s->rx_thread.joinable()) {
            s->rx_thread.request_stop();
            s->rx_thread.join();
        }
        if (s->fd >= 0) {
            ::close(s->fd);
            s->fd = -1;
        }
        if (s->slot >= 0) {
            sw2_bridge_unregister_device(static_cast<uint32_t>(s->slot));
            s->slot = -1;
        }
    }

    void ConnectDevice(const DiscoveredBluezDevice& dev) {
        Sw2BdAddr bd{};
        uint64_t key = 0;
        if (!ParseMacString(dev.mac, bd, key)) {
            return;
        }
        {
            std::scoped_lock lk{sessions_mutex};
            if (sessions.find(key) != sessions.end()) {
                return;
            }
        }

        std::scoped_lock connect_lk{connect_serialize_mutex};
        int fd = ::socket(kAfBluetooth, SOCK_SEQPACKET, kBtProtoL2cap);
        if (fd < 0) {
            return;
        }

        Sw2BtSecurity sec{kBtSecurityLow, 0};
        ::setsockopt(fd, kSolBluetooth, kBtSecurity, &sec, sizeof(sec));

        Sw2SockAddrL2 dst{};
        dst.l2_family = static_cast<sa_family_t>(kAfBluetooth);
        dst.l2_cid = kL2capCidAtt;
        dst.l2_bdaddr = bd;
        dst.l2_bdaddr_type = dev.is_random ? kBdAddrLeRandom : kBdAddrLePublic;

        const int flags = ::fcntl(fd, F_GETFL, 0);
        if (flags >= 0) {
            ::fcntl(fd, F_SETFL, flags | O_NONBLOCK);
        }
        int connect_result = ::connect(fd, reinterpret_cast<const sockaddr*>(&dst), sizeof(dst));
        if (connect_result != 0 && errno == EINPROGRESS) {
            pollfd pfd{fd, POLLOUT, 0};
            const int poll_result = ::poll(&pfd, 1, 1500);
            if (poll_result <= 0) {
                ::close(fd);
                return;
            }
            int socket_error = 0;
            socklen_t error_length = sizeof(socket_error);
            if (::getsockopt(fd, SOL_SOCKET, SO_ERROR, &socket_error, &error_length) != 0 ||
                socket_error != 0) {
                ::close(fd);
                return;
            }
            connect_result = 0;
        }
        if (connect_result != 0) {
            ::close(fd);
            return;
        }
        if (flags >= 0) {
            ::fcntl(fd, F_SETFL, flags);
        }

        auto s = std::make_shared<L2capSession>();
        s->key = key;
        s->mac = dev.mac;
        s->fd = fd;
        s->pid = dev.pid;
        s->kind = dev.kind;

        const uint8_t cccd_on[2] = {0x01u, 0x00u};
        SendAttWriteReq(fd, 0x0013u, cccd_on, sizeof(cccd_on));

        const uint8_t feat = (s->kind == SW2_KIND_JOYCON2_LEFT ||
                              s->kind == SW2_KIND_JOYCON2_RIGHT)
                                 ? 0xB7u
                                 : 0xA7u;
        const uint8_t led_cmd[12] = {0x09, 0x91, 0x01, 0x07, 0x00, 0x04,
                                     0x00, 0x00, 0x01, 0x00, 0x00, 0x00};
        const uint8_t feat_set[12] = {0x0C, 0x91, 0x01, 0x02, 0x00, 0x04,
                                      0x00, 0x00, feat, 0x00, 0x00, 0x00};
        const uint8_t feat_en[12] = {0x0C, 0x91, 0x01, 0x04, 0x00, 0x04,
                                     0x00, 0x00, feat, 0x00, 0x00, 0x00};
        SendAttWriteCmd(fd, s->cmd_handle, led_cmd, sizeof(led_cmd));
        SendAttWriteCmd(fd, s->cmd_handle, feat_set, sizeof(feat_set));
        SendAttWriteCmd(fd, s->cmd_handle, feat_en, sizeof(feat_en));
        if (s->kind == SW2_KIND_JOYCON2_LEFT || s->kind == SW2_KIND_JOYCON2_RIGHT) {
            std::array<uint8_t, 12> grip_cmd{};
            const size_t glen = sw2_bridge_build_charging_grip_enable_command(
                true, grip_cmd.data(), grip_cmd.size());
            if (glen > 0) {
                SendAttWriteCmd(fd, s->cmd_handle, grip_cmd.data(), glen);
            }
        }

        Sw2ControllerRegistration reg{};
        reg.device_key = key;
        reg.vendor_id = SW2_NINTENDO_VID;
        reg.product_id = dev.pid;
        reg.kind = dev.kind;
        reg.transport = SW2_TRANSPORT_BLE;
        reg.ci_ms = 7.5f;
        reg.conn_latency = 0;
        reg.has_rumble_handle = (dev.kind != SW2_KIND_NSO_GAMECUBE) ? 1u : 0u;
        std::snprintf(reg.name, sizeof(reg.name), "%s",
                      dev.kind == SW2_KIND_JOYCON2_LEFT    ? "Joy-Con 2 (L)"
                      : dev.kind == SW2_KIND_JOYCON2_RIGHT ? "Joy-Con 2 (R)"
                      : dev.kind == SW2_KIND_NSO_GAMECUBE  ? "NSO GameCube Controller"
                                                           : "Switch 2 Pro Controller");
        s->slot = sw2_bridge_register_device(&reg);
        if (s->slot < 0) {
            CloseSession(s);
            return;
        }

        {
            std::scoped_lock lk{sessions_mutex};
            sessions[key] = s;
        }

        s->rx_thread = std::jthread([s](std::stop_token st) {
            std::array<uint8_t, 512> pdu{};
            while (!st.stop_requested() && s->alive.load(std::memory_order_acquire)) {
                pollfd pfd{s->fd, POLLIN, 0};
                const int prc = ::poll(&pfd, 1, 100);
                if (prc <= 0) {
                    continue;
                }
                const ssize_t n = ::recv(s->fd, pdu.data(), pdu.size(), 0);
                if (n <= 0) {
                    s->alive.store(false, std::memory_order_release);
                    break;
                }
                if (n >= 19 && pdu[0] == 0x1Bu) {
                    sw2_bridge_ingest_report(static_cast<uint32_t>(s->slot), 0x05u, pdu.data() + 3,
                                             static_cast<size_t>(n - 3), SteadyNowUs());
                }
            }
        });

        if (s->kind != SW2_KIND_NSO_GAMECUBE) {
            s->rumble_thread = std::jthread([s](std::stop_token st) {
                std::array<uint8_t, SW2_USB_PRO2_RUMBLE_SIZE> pkt{};
                while (!st.stop_requested() && s->alive.load(std::memory_order_acquire)) {
                    bool prio = false;
                    if (sw2_bridge_has_rumble_work(static_cast<uint32_t>(s->slot), &prio)) {
                        bool active = false;
                        bool neutral = false;
                        const size_t len = sw2_bridge_build_rumble_packet(
                            static_cast<uint32_t>(s->slot), SteadyNowUs(), pkt.data(), pkt.size(),
                            &active, &neutral);
                        if (len > 0) {
                            const uint64_t t0 = SteadyNowUs();
                            const bool ok =
                                SendAttWriteCmd(s->fd, s->rumble_handle, pkt.data(), len);
                            sw2_bridge_record_rumble_tx(static_cast<uint32_t>(s->slot), ok,
                                                        SteadyNowUs() - t0, pkt.data(), len,
                                                        neutral);
                        }
                    }
                    std::this_thread::sleep_for(std::chrono::milliseconds(8));
                }
            });
        }
    }

    void ScanLoop(std::stop_token st) {
        sw2_bridge_notify_scan_startup(SteadyNowUs());
        bool discovery_active = false;
        while (!st.stop_requested() && running.load(std::memory_order_acquire)) {
            std::vector<std::shared_ptr<L2capSession>> dead;
            {
                std::scoped_lock lk{sessions_mutex};
                for (auto it = sessions.begin(); it != sessions.end();) {
                    if (!it->second || !it->second->alive.load(std::memory_order_acquire)) {
                        dead.push_back(std::move(it->second));
                        it = sessions.erase(it);
                    } else {
                        ++it;
                    }
                }
            }
            for (auto& d : dead) {
                CloseSession(d);
            }

            const bool want_scan = sw2_bridge_poll_scan_wanted(SteadyNowUs());
#ifdef SW2_ENABLE_DBUS
            if (want_scan && !discovery_active) {
                SetBluezDiscovery(true);
                discovery_active = true;
                std::fprintf(stderr, "[SW2 BLE] BlueZ scanner started\n");
            } else if (!want_scan && discovery_active) {
                SetBluezDiscovery(false);
                discovery_active = false;
                std::fprintf(stderr, "[SW2 BLE] BlueZ scanner stopped (radio free)\n");
            }
            if (want_scan) {
                std::string diag;
                const auto found = QueryBluezSwitch2Devices(diag);
                {
                    std::scoped_lock dlk{diag_mutex};
                    diag_text = diag;
                }
                for (const auto& dev : found) {
                    ConnectDevice(dev);
                }
            }
#else
            (void)want_scan;
            (void)discovery_active;
            {
                std::scoped_lock dlk{diag_mutex};
                diag_text = "BlueZ L2CAP compiled without libdbus-1; wired USB Pro 2 active.";
            }
#endif
            for (int i = 0; i < 10 && !st.stop_requested(); ++i) {
                if (force_scan.exchange(false, std::memory_order_acq_rel)) {
                    break;
                }
                std::this_thread::sleep_for(std::chrono::milliseconds(100));
            }
        }
#ifdef SW2_ENABLE_DBUS
        if (discovery_active) {
            SetBluezDiscovery(false);
        }
#endif
        sw2_stop_scan();

        std::vector<std::shared_ptr<L2capSession>> all;
        {
            std::scoped_lock lk{sessions_mutex};
            for (auto& [k, s] : sessions) {
                all.push_back(std::move(s));
            }
            sessions.clear();
        }
        for (auto& s : all) {
            CloseSession(s);
        }
    }

    void SendSleepToSession(const std::shared_ptr<L2capSession>& s) {
        if (!s || s->fd < 0) {
            return;
        }
        if (s->slot >= 0) {
            sw2_bridge_mark_intentional_sleep(static_cast<uint32_t>(s->slot));
        }
        std::array<uint8_t, 16> sleep_cmd{};
        const size_t slen = sw2_bridge_build_sleep_command(sleep_cmd.data(), sleep_cmd.size());
        if (slen > 0) {
            SendAttWriteCmd(s->fd, s->cmd_handle, sleep_cmd.data(), slen);
        }
        std::array<uint8_t, 20> pwr_off{};
        pwr_off[0] = 0x06u;
        pwr_off[1] = 0x91u;
        pwr_off[2] = 0x01u;
        pwr_off[3] = 0x02u;
        pwr_off[5] = 12u;
        SendAttWriteCmd(s->fd, s->cmd_handle, pwr_off.data(), pwr_off.size());
        s->alive.store(false, std::memory_order_release);
    }
};

LinuxBleTransport::LinuxBleTransport() : impl_(std::make_unique<Impl>()) {}
LinuxBleTransport::~LinuxBleTransport() {
    Stop();
}

void LinuxBleTransport::Start() {
    if (impl_->running.exchange(true, std::memory_order_acq_rel)) {
        return;
    }
    impl_->scan_thread = std::jthread([this](std::stop_token st) { impl_->ScanLoop(st); });
}

void LinuxBleTransport::Stop() {
    if (!impl_->running.exchange(false, std::memory_order_acq_rel)) {
        return;
    }
    if (impl_->scan_thread.joinable()) {
        impl_->scan_thread.request_stop();
        impl_->scan_thread.join();
    }
}

void LinuxBleTransport::TriggerActiveScan(uint32_t duration_ms) {
    sw2_start_scan(duration_ms > 0 ? duration_ms : 30000u, SteadyNowUs());
    impl_->force_scan.store(true, std::memory_order_release);
}

void LinuxBleTransport::StopScan() {
    sw2_stop_scan();
    impl_->force_scan.store(true, std::memory_order_release);
}

void LinuxBleTransport::SetScanMode(uint32_t mode) {
    sw2_set_scan_mode(mode);
    impl_->force_scan.store(true, std::memory_order_release);
}

void LinuxBleTransport::WakeRumbleSlot(uint32_t) {}
void LinuxBleTransport::WakeAllRumble() {}

void LinuxBleTransport::SleepAllControllers() {
    std::scoped_lock lk{impl_->sessions_mutex};
    for (const auto& [k, s] : impl_->sessions) {
        impl_->SendSleepToSession(s);
    }
}

void LinuxBleTransport::SleepSlot(uint32_t slot_index) {
    std::scoped_lock lk{impl_->sessions_mutex};
    for (const auto& [k, s] : impl_->sessions) {
        if (s && s->slot == static_cast<int32_t>(slot_index)) {
            impl_->SendSleepToSession(s);
            break;
        }
    }
}

std::string LinuxBleTransport::GetDiagnosticsText() const {
    std::string base;
    {
        std::scoped_lock dlk{impl_->diag_mutex};
        base = impl_->diag_text;
    }
    size_t count = 0;
    {
        std::scoped_lock lk{impl_->sessions_mutex};
        count = impl_->sessions.size();
    }
    return base + " (" + std::to_string(count) + " BLE controller(s) active).";
}

}

#endif
