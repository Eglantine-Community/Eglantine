// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <vector>

#include <QString>
#include <QStringList>
#include <QVariantList>

#include "yuzu/util/qml_dialog.h"

class QmlMessageBox : public QmlDialog {
    Q_OBJECT

    Q_PROPERTY(QString text READ text NOTIFY contentChanged)
    Q_PROPERTY(QString informativeText READ informativeText NOTIFY contentChanged)
    Q_PROPERTY(QString detailedText READ detailedText NOTIFY contentChanged)
    Q_PROPERTY(QString iconName READ iconName NOTIFY contentChanged)
    Q_PROPERTY(bool richText READ richText NOTIFY contentChanged)
    Q_PROPERTY(QVariantList buttons READ buttons NOTIFY contentChanged)
    Q_PROPERTY(int defaultButton READ defaultButton NOTIFY contentChanged)

public:
    enum class Icon { None, Information, Warning, Critical, Question };
    enum class Role { Accept, Reject, Destructive };

    explicit QmlMessageBox(QWidget* parent, Icon icon, const QString& title, const QString& text);
    ~QmlMessageBox() override;

    int AddButton(const QString& label, Role role, const QString& object_name = {});
    void SetDefaultButton(int id);
    void SetEscapeButton(int id);
    void SetInformativeText(const QString& informative);
    void SetDetailedText(const QString& detailed);
    void SetRichText(bool rich);

    int Exec();
    [[nodiscard]] int ClickedButton() const {
        return clicked_;
    }
    [[nodiscard]] QStringList ButtonTexts() const;
    [[nodiscard]] QString DefaultButtonObjectName() const;

    [[nodiscard]] QString text() const {
        return text_;
    }
    [[nodiscard]] QString informativeText() const {
        return informative_;
    }
    [[nodiscard]] QString detailedText() const {
        return detailed_;
    }
    [[nodiscard]] QString iconName() const;
    [[nodiscard]] bool richText() const {
        return rich_;
    }
    [[nodiscard]] QVariantList buttons() const;
    [[nodiscard]] int defaultButton() const {
        return default_;
    }

    Q_INVOKABLE void click(int id);
    Q_INVOKABLE void escape();

    static void Information(QWidget* parent, const QString& title, const QString& text);
    static void Warning(QWidget* parent, const QString& title, const QString& text);
    static void Critical(QWidget* parent, const QString& title, const QString& text);
    static bool Question(QWidget* parent, const QString& title, const QString& text,
                         bool default_yes = false);
    static bool Confirm(QWidget* parent, const QString& title, const QString& text);

signals:
    void contentChanged();

private:
    struct Button {
        QString label;
        Role role;
        QString object_name;
    };

    void Load();

    Icon icon_;
    QString text_;
    QString informative_;
    QString detailed_;
    bool rich_{};
    std::vector<Button> buttons_;
    int default_{-1};
    int escape_{-1};
    int clicked_{-1};
    bool loaded_{};
};
