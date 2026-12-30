// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/configuration/settings_theme.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <QFont>
#include <QFontInfo>
#include <QGuiApplication>
#include <QPalette>

namespace {
double Luminance(const QColor& color) {
    const auto linear = [](double c) {
        return c <= 0.04045 ? c / 12.92 : std::pow((c + 0.055) / 1.055, 2.4);
    };
    return 0.2126 * linear(color.redF()) + 0.7152 * linear(color.greenF()) +
           0.0722 * linear(color.blueF());
}

double Contrast(const QColor& a, const QColor& b) {
    const auto first = Luminance(a);
    const auto second = Luminance(b);
    return (std::max(first, second) + 0.05) / (std::min(first, second) + 0.05);
}

QColor Mix(const QColor& a, const QColor& b, qreal t) {
    return QColor::fromRgbF(a.redF() + (b.redF() - a.redF()) * t,
                            a.greenF() + (b.greenF() - a.greenF()) * t,
                            a.blueF() + (b.blueF() - a.blueF()) * t, a.alphaF());
}
}

SettingsTheme::SettingsTheme(QObject* parent) : QObject(parent) {
    Update(QGuiApplication::palette());
}

QColor SettingsTheme::Border(const QPalette& palette) {
    const QColor window = palette.color(QPalette::Window);
    if (window == QColor(Qt::black) || window == QColor(Qt::white)) {
        return palette.color(QPalette::WindowText);
    }
    return QColor{0, 0, 0, 0};
}

void SettingsTheme::Update(const QPalette& palette) {
    window_ = palette.color(QPalette::Window);
    base_ = palette.color(QPalette::Base);
    alternate_base_ = palette.color(QPalette::AlternateBase);
    text_ = palette.color(QPalette::Text);
    window_text_ = palette.color(QPalette::WindowText);
    disabled_text_ = palette.color(QPalette::Disabled, QPalette::Text);
    button_ = palette.color(QPalette::Button);
    button_text_ = palette.color(QPalette::ButtonText);
    highlight_ = palette.color(QPalette::Highlight);
    highlighted_text_ = palette.color(QPalette::HighlightedText);
    mid_ = palette.color(QPalette::Mid);
    midlight_ = palette.color(QPalette::Midlight);
    dark_ = palette.color(QPalette::Dark);
    shadow_ = palette.color(QPalette::Shadow);
    placeholder_text_ = palette.color(QPalette::PlaceholderText);
    link_ = palette.color(QPalette::Link);
    border_ = Border(palette);

    const QFont font = QGuiApplication::font();
    font_family_ = font.family();
    font_size_ = font.pixelSize() > 0 ? font.pixelSize() : QFontInfo(font).pixelSize();
    dark_mode_ = qGray(window_.rgb()) < qGray(window_text_.rgb());
    if (dark_mode_) {
        border_ = Mix(mid_, window_, 0.55);
        border_light_ = Mix(mid_, window_, 0.35);
        muted_ = Mix(text_, window_, 0.38);
    } else {
        border_ = mid_;
        border_light_ = Mix(mid_, text_, 0.15);
        muted_ = disabled_text_;
    }
    focus_ = highlight_;
    const std::array surfaces{window_, base_, alternate_base_, button_};
    const auto status = [&](QColor candidate) {
        for (int i = 0; i <= 100; ++i) {
            const QColor value = Mix(candidate, text_, i / 100.0);
            if (std::all_of(surfaces.begin(), surfaces.end(), [&](const QColor& surface) {
                    return Contrast(value, surface) >= 4.5 &&
                           Contrast(value, Mix(surface, value, 0.22)) >= 4.5;
                })) {
                return value;
            }
        }
        return text_;
    };
    success_ = status(dark_mode_ ? QColor{0x4a, 0xde, 0x80} : QColor{0x18, 0x75, 0x39});
    warning_ = status(dark_mode_ ? QColor{0xe0, 0xa8, 0x00} : QColor{0x8a, 0x55, 0x00});
    error_ = status(dark_mode_ ? QColor{0xf8, 0x71, 0x71} : QColor{0xb3, 0x22, 0x22});
    on_success_ = Contrast(window_, success_) >= Contrast(text_, success_) ? window_ : text_;
    accent_hover_ = Mix(highlight_, highlighted_text_, 0.06);
    accent_pressed_ = Mix(highlight_, highlighted_text_, 0.12);
    if (Contrast(accent_hover_, highlighted_text_) < 4.5) {
        accent_hover_ = highlight_;
    }
    if (Contrast(accent_pressed_, highlighted_text_) < 4.5) {
        accent_pressed_ = highlight_;
    }
    library_card_ = button_;
    const auto libraryState = [&](qreal amount) {
        for (int i = 100; i >= 0; --i) {
            const auto value = Mix(library_card_, highlight_, amount * i / 100.0);
            if (Contrast(value, text_) >= 4.5 && Contrast(value, highlight_) >= 3.0) {
                return value;
            }
        }
        return library_card_;
    };
    library_hover_ = libraryState(0.12);
    library_selected_ = libraryState(0.30);
    library_unfocused_ = libraryState(0.18);
    const std::array library_surfaces{library_card_, library_hover_, library_selected_,
                                      library_unfocused_};
    library_secondary_ = std::all_of(library_surfaces.begin(), library_surfaces.end(),
                                     [&](const QColor& surface) {
                                         return Contrast(muted_, surface) >= 4.5;
                                     })
                             ? muted_
                             : text_;
    ++revision_;

    emit changed();
}
