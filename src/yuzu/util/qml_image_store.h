// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QHash>
#include <QImage>
#include <QMutex>
#include <QQuickImageProvider>
#include <QString>

class QmlImageStore final : public QQuickImageProvider {
public:
    QmlImageStore();
    ~QmlImageStore() override;

    void Set(const QString& id, const QImage& image);
    void Clear();

    QImage requestImage(const QString& id, QSize* size, const QSize& requested) override;

private:
    QMutex mutex_;
    QHash<QString, QImage> images_;
};
