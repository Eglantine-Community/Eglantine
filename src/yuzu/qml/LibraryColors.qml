// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

QtObject {
    function mix(a, b, t) {
        return Qt.rgba(a.r * (1 - t) + b.r * t, a.g * (1 - t) + b.g * t,
                       a.b * (1 - t) + b.b * t, a.a * (1 - t) + b.a * t);
    }

    function withAlpha(c, alpha) {
        return Qt.rgba(c.r, c.g, c.b, alpha);
    }

    function gray(c) {
        return (c.r * 11 + c.g * 16 + c.b * 5) / 32 * 255;
    }

    readonly property color accent: theme.highlight
    readonly property color text: theme.text
    readonly property color baseCard: {
        const blended = mix(theme.window, theme.button, 0.8);
        return Math.abs(gray(blended) - gray(theme.window)) < 8 ? mix(theme.window, theme.text, 0.07)
                                                               : blended;
    }
    readonly property color card: withAlpha(baseCard, 240 / 255)
    readonly property color hover: withAlpha(mix(baseCard, accent, 0.12), 240 / 255)
    readonly property color selected: withAlpha(mix(baseCard, accent, 0.30), 245 / 255)
    readonly property color selectedUnfocused: withAlpha(mix(baseCard, accent, 0.18), 245 / 255)
    readonly property color muted: withAlpha(mix(theme.text, baseCard, 0.38), 1)
    readonly property color divider: withAlpha(mix(baseCard, theme.text, 0.16), 1)
    readonly property color pill: withAlpha(mix(baseCard, accent, 0.35), 1)
    readonly property color mutedWindowText: withAlpha(theme.windowText, 170 / 255)
}
