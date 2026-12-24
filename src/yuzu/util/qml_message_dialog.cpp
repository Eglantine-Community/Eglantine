// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/util/qml_message_dialog.h"

#include <QShowEvent>
#include <QUrl>

QmlMessageDialog::QmlMessageDialog(QWidget* parent, Icon icon, const QString& title,
                                   const QString& text, const QStringList& buttons,
                                   int default_button, int escape_button)
    : QmlDialog(parent), text_{text}, buttons_{buttons}, icon_{icon},
      default_button_{default_button}, escape_button_{escape_button}, clicked_{escape_button} {
    setObjectName(QStringLiteral("qmlMessageDialog"));
    setWindowTitle(title);
    setModal(true);
}

QmlMessageDialog::~QmlMessageDialog() = default;

void QmlMessageDialog::SetInput(const QString& label, bool password) {
    has_input_ = true;
    password_input_ = password;
    input_label_ = label;
}

void QmlMessageDialog::EnsureLoaded() {
    if (loaded_) {
        return;
    }
    loaded_ = true;
    LoadQml(QUrl{QStringLiteral("qrc:/qml/MessageDialog.qml")});
}

void QmlMessageDialog::showEvent(QShowEvent* event) {
    EnsureLoaded();
    QmlDialog::showEvent(event);
}

int QmlMessageDialog::Run() {
    EnsureLoaded();
    clicked_ = escape_button_;
    exec();
    return clicked_;
}

QString QmlMessageDialog::iconName() const {
    switch (icon_) {
    case Icon::None:
        return {};
    case Icon::Information:
    case Icon::Question:
        return QStringLiteral("info");
    case Icon::Warning:
    case Icon::Critical:
        return QStringLiteral("failed");
    }
    return {};
}

QString QmlMessageDialog::iconColor() const {
    switch (icon_) {
    case Icon::Warning:
        return QStringLiteral("#f57c00");
    case Icon::Critical:
        return QStringLiteral("#d32f2f");
    case Icon::None:
    case Icon::Information:
    case Icon::Question:
        return {};
    }
    return {};
}

void QmlMessageDialog::setInputText(const QString& value) {
    if (input_text_ == value) {
        return;
    }
    input_text_ = value;
    emit inputTextChanged();
}

void QmlMessageDialog::choose(int index) {
    if (index < 0 || index >= buttons_.size()) {
        return;
    }
    clicked_ = index;
    if (index == escape_button_) {
        reject();
    } else {
        accept();
    }
}

void QmlMessageDialog::cancel() {
    clicked_ = escape_button_;
    reject();
}

void QmlMessageDialog::Critical(QWidget* parent, const QString& title, const QString& text) {
    QmlMessageDialog dialog{parent, Icon::Critical, title, text, {tr("OK")}, 0, 0};
    dialog.Run();
}

void QmlMessageDialog::Warning(QWidget* parent, const QString& title, const QString& text) {
    QmlMessageDialog dialog{parent, Icon::Warning, title, text, {tr("OK")}, 0, 0};
    dialog.Run();
}

bool QmlMessageDialog::WarningOkCancel(QWidget* parent, const QString& title,
                                       const QString& text) {
    QmlMessageDialog dialog{parent, Icon::Warning, title, text, {tr("OK"), tr("Cancel")}, 0, 1};
    return dialog.Run() == 0;
}

bool QmlMessageDialog::Question(QWidget* parent, const QString& title, const QString& text) {
    QmlMessageDialog dialog{parent, Icon::Question, title, text, {tr("Yes"), tr("No")}, 0, 1};
    return dialog.Run() == 0;
}

std::optional<QString> QmlMessageDialog::GetPassword(QWidget* parent, const QString& title,
                                                     const QString& label) {
    QmlMessageDialog dialog{parent, Icon::None, title, {}, {tr("OK"), tr("Cancel")}, 0, 1};
    dialog.SetInput(label, true);
    if (dialog.Run() != 0) {
        return std::nullopt;
    }
    return dialog.inputText();
}
