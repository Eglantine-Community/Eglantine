// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/configuration/settings_theme.h"

#include <QFont>
#include <QFontInfo>
#include <QGuiApplication>
#include <QPalette>
#include <QUrl>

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

QColor SettingsTheme::withAlpha(QColor color, qreal alpha) const {
    color.setAlphaF(alpha);
    return color;
}

QString SettingsTheme::iconUrl(const QString& name, const QColor& color) const {
    const auto format = color.alpha() == 255 ? QColor::HexRgb : QColor::HexArgb;
    return QStringLiteral("image://themeicon/%1?color=%2&rev=%3")
        .arg(name, QString::fromLatin1(QUrl::toPercentEncoding(color.name(format))))
        .arg(revision_);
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
    const auto mix = [](const QColor& a, const QColor& b, qreal t) {
        return QColor::fromRgbF(a.redF() + (b.redF() - a.redF()) * t,
                                a.greenF() + (b.greenF() - a.greenF()) * t,
                                a.blueF() + (b.blueF() - a.blueF()) * t, a.alphaF());
    };
    if (dark_mode_) {
        border_ = mix(mid_, window_, 0.55);
        border_light_ = mix(mid_, window_, 0.35);
        muted_ = mix(text_, window_, 0.38);
    } else {
        border_ = mid_;
        border_light_ = mix(mid_, text_, 0.15);
        muted_ = disabled_text_;
    }
    ++revision_;

    emit changed();
}
