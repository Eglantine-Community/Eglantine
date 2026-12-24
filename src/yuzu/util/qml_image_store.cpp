// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/util/qml_image_store.h"

#include <QMutexLocker>

QmlImageStore::QmlImageStore() : QQuickImageProvider{QQuickImageProvider::Image} {}

QmlImageStore::~QmlImageStore() = default;

void QmlImageStore::Set(const QString& id, const QImage& image) {
    QMutexLocker locker{&mutex_};
    images_.insert(id, image);
}

void QmlImageStore::Clear() {
    QMutexLocker locker{&mutex_};
    images_.clear();
}

QImage QmlImageStore::requestImage(const QString& id, QSize* size, const QSize& requested) {
    QImage image;
    {
        QMutexLocker locker{&mutex_};
        image = images_.value(id.section(QLatin1Char('?'), 0, 0));
    }
    if (image.isNull()) {
        return image;
    }
    if (size != nullptr) {
        *size = image.size();
    }
    if (requested.isValid() && !requested.isEmpty() && requested != image.size()) {
        image = image.scaled(requested, Qt::KeepAspectRatio, Qt::SmoothTransformation);
    }
    return image;
}
