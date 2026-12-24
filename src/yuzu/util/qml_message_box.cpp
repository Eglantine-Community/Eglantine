// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/util/qml_message_box.h"

#include <QUrl>
#include <QVariantMap>

QmlMessageBox::QmlMessageBox(QWidget* parent, Icon icon, const QString& title,
                             const QString& text)
    : QmlDialog(parent), icon_{icon}, text_{text} {
    setObjectName(QStringLiteral("qmlMessageBox"));
    setWindowTitle(title);
    setModal(true);
}

QmlMessageBox::~QmlMessageBox() = default;

int QmlMessageBox::AddButton(const QString& label, Role role, const QString& object_name) {
    buttons_.push_back({label, role, object_name});
    const int id = static_cast<int>(buttons_.size()) - 1;
    if (role == Role::Reject && escape_ < 0) {
        escape_ = id;
    }
    emit contentChanged();
    return id;
}

void QmlMessageBox::SetDefaultButton(int id) {
    default_ = id;
    emit contentChanged();
}

void QmlMessageBox::SetEscapeButton(int id) {
    escape_ = id;
}

void QmlMessageBox::SetInformativeText(const QString& informative) {
    informative_ = informative;
    emit contentChanged();
}

void QmlMessageBox::SetDetailedText(const QString& detailed) {
    detailed_ = detailed;
    emit contentChanged();
}

void QmlMessageBox::SetRichText(bool rich) {
    rich_ = rich;
    emit contentChanged();
}

void QmlMessageBox::Load() {
    if (loaded_) {
        return;
    }
    loaded_ = true;
    if (buttons_.empty()) {
        default_ = AddButton(tr("OK"), Role::Accept, QStringLiteral("okButton"));
    }
    if (default_ < 0) {
        default_ = 0;
    }
    Expose(QStringLiteral("messageBox"), this);
    LoadQml(QUrl{QStringLiteral("qrc:/qml/MessageBox.qml")});
}

int QmlMessageBox::Exec() {
    Load();
    clicked_ = -1;
    exec();
    if (clicked_ < 0) {
        clicked_ = escape_;
    }
    return clicked_;
}

QStringList QmlMessageBox::ButtonTexts() const {
    QStringList texts;
    for (const Button& button : buttons_) {
        texts.push_back(button.label);
    }
    return texts;
}

QString QmlMessageBox::DefaultButtonObjectName() const {
    if (default_ < 0 || default_ >= static_cast<int>(buttons_.size())) {
        return {};
    }
    return buttons_[static_cast<size_t>(default_)].object_name;
}

QString QmlMessageBox::iconName() const {
    switch (icon_) {
    case Icon::Information:
        return QStringLiteral("information");
    case Icon::Warning:
        return QStringLiteral("warning");
    case Icon::Critical:
        return QStringLiteral("critical");
    case Icon::Question:
        return QStringLiteral("question");
    case Icon::None:
        break;
    }
    return {};
}

QVariantList QmlMessageBox::buttons() const {
    QVariantList list;
    for (const Button& button : buttons_) {
        QVariantMap entry;
        entry.insert(QStringLiteral("text"), button.label);
        entry.insert(QStringLiteral("objectName"), button.object_name);
        entry.insert(QStringLiteral("destructive"), button.role == Role::Destructive);
        list.push_back(entry);
    }
    return list;
}

void QmlMessageBox::click(int id) {
    if (id < 0 || id >= static_cast<int>(buttons_.size())) {
        return;
    }
    clicked_ = id;
    if (buttons_[static_cast<size_t>(id)].role == Role::Accept) {
        accept();
    } else {
        reject();
    }
}

void QmlMessageBox::escape() {
    if (escape_ >= 0) {
        click(escape_);
        return;
    }
    reject();
}

void QmlMessageBox::Information(QWidget* parent, const QString& title, const QString& text) {
    QmlMessageBox box{parent, Icon::Information, title, text};
    box.Exec();
}

void QmlMessageBox::Warning(QWidget* parent, const QString& title, const QString& text) {
    QmlMessageBox box{parent, Icon::Warning, title, text};
    box.Exec();
}

void QmlMessageBox::Critical(QWidget* parent, const QString& title, const QString& text) {
    QmlMessageBox box{parent, Icon::Critical, title, text};
    box.Exec();
}

bool QmlMessageBox::Question(QWidget* parent, const QString& title, const QString& text,
                             bool default_yes) {
    QmlMessageBox box{parent, Icon::Question, title, text};
    const int yes = box.AddButton(tr("Yes"), Role::Accept, QStringLiteral("yesButton"));
    const int no = box.AddButton(tr("No"), Role::Reject, QStringLiteral("noButton"));
    box.SetDefaultButton(default_yes ? yes : no);
    return box.Exec() == yes;
}

bool QmlMessageBox::Confirm(QWidget* parent, const QString& title, const QString& text) {
    QmlMessageBox box{parent, Icon::Question, title, text};
    const int ok = box.AddButton(tr("OK"), Role::Accept, QStringLiteral("okButton"));
    box.AddButton(tr("Cancel"), Role::Reject, QStringLiteral("cancelButton"));
    box.SetDefaultButton(ok);
    return box.Exec() == ok;
}
