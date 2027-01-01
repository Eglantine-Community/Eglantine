// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#version 460 core

layout (push_constant) uniform PushConstants {
    uvec4 clear_color;
};

layout(location = 0) out uvec4 color;

void main() {
    color = clear_color;
}
