// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <optional>

#include <QString>
#include <QStringList>

#include "yuzu/util/qml_dialog.h"

class QShowEvent;

class QmlMessageDialog : public QmlDialog {
    Q_OBJECT

    Q_PROPERTY(QString text READ text CONSTANT)
    Q_PROPERTY(QString iconName READ iconName CONSTANT)
    Q_PROPERTY(QString iconColor READ iconColor CONSTANT)
    Q_PROPERTY(QStringList buttons READ buttons CONSTANT)
    Q_PROPERTY(int defaultButton READ defaultButton CONSTANT)
    Q_PROPERTY(bool hasInput READ hasInput CONSTANT)
    Q_PROPERTY(bool passwordInput READ passwordInput CONSTANT)
    Q_PROPERTY(QString inputLabel READ inputLabel CONSTANT)
    Q_PROPERTY(QString inputText READ inputText WRITE setInputText NOTIFY inputTextChanged)

public:
    enum class Icon { None, Information, Warning, Critical, Question };

    explicit QmlMessageDialog(QWidget* parent, Icon icon, const QString& title,
                              const QString& text, const QStringList& buttons,
                              int default_button, int escape_button);
    ~QmlMessageDialog() override;

    void SetInput(const QString& label, bool password);
    int Run();

    [[nodiscard]] int Clicked() const {
        return clicked_;
    }
    [[nodiscard]] QString text() const {
        return text_;
    }
    [[nodiscard]] QString iconName() const;
    [[nodiscard]] QString iconColor() const;
    [[nodiscard]] QStringList buttons() const {
        return buttons_;
    }
    [[nodiscard]] int defaultButton() const {
        return default_button_;
    }
    [[nodiscard]] bool hasInput() const {
        return has_input_;
    }
    [[nodiscard]] bool passwordInput() const {
        return password_input_;
    }
    [[nodiscard]] QString inputLabel() const {
        return input_label_;
    }
    [[nodiscard]] QString inputText() const {
        return input_text_;
    }
    void setInputText(const QString& value);

    Q_INVOKABLE void choose(int index);
    Q_INVOKABLE void cancel();

    static void Critical(QWidget* parent, const QString& title, const QString& text);
    static void Warning(QWidget* parent, const QString& title, const QString& text);
    static bool WarningOkCancel(QWidget* parent, const QString& title, const QString& text);
    static bool Question(QWidget* parent, const QString& title, const QString& text);
    static std::optional<QString> GetPassword(QWidget* parent, const QString& title,
                                              const QString& label);

signals:
    void inputTextChanged();

protected:
    void showEvent(QShowEvent* event) override;

private:
    void EnsureLoaded();

    QString text_;
    QStringList buttons_;
    QString input_label_;
    QString input_text_;
    Icon icon_;
    int default_button_;
    int escape_button_;
    int clicked_;
    bool has_input_{};
    bool password_input_{};
    bool loaded_{};
};
