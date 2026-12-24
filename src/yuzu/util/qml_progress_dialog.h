// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QString>

#include "yuzu/util/qml_dialog.h"

class QmlProgressDialog : public QmlDialog {
    Q_OBJECT

    Q_PROPERTY(QString label READ label NOTIFY progressChanged)
    Q_PROPERTY(int value READ value NOTIFY progressChanged)
    Q_PROPERTY(int minimum READ minimum CONSTANT)
    Q_PROPERTY(int maximum READ maximum CONSTANT)
    Q_PROPERTY(QString cancelText READ cancelText CONSTANT)

public:
    explicit QmlProgressDialog(QWidget* parent, const QString& title, const QString& label,
                               const QString& cancel_text, int minimum, int maximum);
    ~QmlProgressDialog() override;

    void SetValue(int value);
    void SetLabel(const QString& label);
    void Finish();
    [[nodiscard]] bool WasCanceled() const {
        return canceled_;
    }

    [[nodiscard]] QString label() const {
        return label_;
    }
    [[nodiscard]] int value() const {
        return value_;
    }
    [[nodiscard]] int minimum() const {
        return minimum_;
    }
    [[nodiscard]] int maximum() const {
        return maximum_;
    }
    [[nodiscard]] QString cancelText() const {
        return cancel_text_;
    }

    Q_INVOKABLE void cancel();

    void reject() override;

signals:
    void progressChanged();
    void canceled();

private:
    QString label_;
    QString cancel_text_;
    int minimum_;
    int maximum_;
    int value_;
    bool canceled_{};
};
