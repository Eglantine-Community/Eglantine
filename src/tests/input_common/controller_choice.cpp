// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <catch2/catch_test_macros.hpp>
#include "input_common/controller_choice.h"

namespace {
using Params = Common::ParamPackage;

const Params KEYBOARD{{"engine", "keyboard"}};
const Params MOUSE{{"engine", "mouse"}};
const Params USB_PAD{
    {"engine", "sdl"}, {"guid", "030000004c050000e60c000000016800"}, {"port", "0"}};
const Params BLUETOOTH_PAD{
    {"engine", "sdl"}, {"guid", "050000004c050000e60c000000006800"}, {"port", "0"}};
const Params OTHER_PAD{
    {"engine", "sdl"}, {"guid", "030000005e040000ff02000000007801"}, {"port", "0"}};
}

TEST_CASE("A connected controller replaces keyboard controls", "[input_common]") {
    const auto choice =
        InputCommon::ControllerToSelect({KEYBOARD, MOUSE, USB_PAD}, {KEYBOARD, MOUSE});
    REQUIRE(choice == 2);
    REQUIRE_FALSE(InputCommon::ControllerToSelect({KEYBOARD, MOUSE}, {KEYBOARD}));
}

TEST_CASE("A controller that is mapped and connected keeps its mapping", "[input_common]") {
    REQUIRE_FALSE(InputCommon::ControllerToSelect({OTHER_PAD, USB_PAD}, {USB_PAD}));
}

TEST_CASE("A controller on another connection is found by its model", "[input_common]") {
    const auto choice = InputCommon::ControllerToSelect({OTHER_PAD, BLUETOOTH_PAD}, {USB_PAD});
    REQUIRE(choice == 1);
}

TEST_CASE("A Joy-Con pair is chosen over one of its sides", "[input_common]") {
    const Params left{{"engine", "joycon"}, {"guid", "left"}, {"port", "0"}};
    const Params pair{
        {"engine", "joycon"}, {"guid", "left"}, {"guid2", "right"}, {"port", "0"}};
    const auto choice = InputCommon::ControllerToSelect({left, pair}, {KEYBOARD});
    REQUIRE(choice == 1);
}
