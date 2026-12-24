// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QImage>
#include <QQuickPaintedItem>

class QPainter;

class QmlImageItem : public QQuickPaintedItem {
    Q_OBJECT

    Q_PROPERTY(QImage image READ image WRITE setImage NOTIFY imageChanged)
    Q_PROPERTY(bool smooth READ smoothScaling WRITE setSmoothScaling NOTIFY imageChanged)

public:
    explicit QmlImageItem(QQuickItem* parent = nullptr);
    ~QmlImageItem() override;

    [[nodiscard]] QImage image() const {
        return image_;
    }
    void setImage(const QImage& value);

    [[nodiscard]] bool smoothScaling() const {
        return smooth_;
    }
    void setSmoothScaling(bool value);

    void paint(QPainter* painter) override;

signals:
    void imageChanged();

private:
    QImage image_;
    bool smooth_{true};
};

namespace QmlItems {
void Register();
}
