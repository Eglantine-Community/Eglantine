// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/util/qml_progress_dialog.h"

#include <algorithm>

#include <QUrl>

QmlProgressDialog::QmlProgressDialog(QWidget* parent, const QString& title, const QString& label,
                                     const QString& cancel_text, int minimum, int maximum)
    : QmlDialog(parent), label_{label}, cancel_text_{cancel_text}, minimum_{minimum},
      maximum_{maximum}, value_{minimum} {
    setObjectName(QStringLiteral("qmlProgressDialog"));
    setWindowTitle(title);
    setWindowModality(Qt::WindowModal);
    setWindowFlag(Qt::WindowCloseButtonHint, !cancel_text_.isEmpty());
    Expose(QStringLiteral("progress"), this);
    LoadQml(QUrl{QStringLiteral("qrc:/qml/ProgressDialog.qml")});
}

QmlProgressDialog::~QmlProgressDialog() = default;

void QmlProgressDialog::SetValue(int value) {
    value = std::clamp(value, minimum_, std::max(minimum_, maximum_));
    if (value_ == value) {
        return;
    }
    value_ = value;
    emit progressChanged();
}

void QmlProgressDialog::SetLabel(const QString& label) {
    label_ = label;
    emit progressChanged();
}

void QmlProgressDialog::Finish() {
    if (isVisible()) {
        done(QDialog::Accepted);
    }
}

void QmlProgressDialog::cancel() {
    if (cancel_text_.isEmpty() || canceled_) {
        return;
    }
    canceled_ = true;
    emit canceled();
    done(QDialog::Rejected);
}

void QmlProgressDialog::reject() {
    cancel();
}
