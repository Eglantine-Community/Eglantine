// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <unordered_map>
#include <vector>

#include <QObject>
#include <QRect>
#include <QString>
#include <QStringList>

#include "yuzu/configuration/settings_theme.h"

class QDialog;
class QQuickWidget;
class QStackedWidget;
class QWidget;
class SettingsSearch;

namespace ConfigurationShared {

class SettingsFrame : public QObject {
    Q_OBJECT

    Q_PROPERTY(QStringList categories READ categories NOTIFY structureChanged)
    Q_PROPERTY(QStringList tabs READ tabs NOTIFY currentChanged)
    Q_PROPERTY(int currentCategory READ currentCategory NOTIFY currentChanged)
    Q_PROPERTY(int currentTab READ currentTab NOTIFY currentChanged)
    Q_PROPERTY(QString footerNote READ footerNote NOTIFY structureChanged)
    Q_PROPERTY(bool applyVisible READ applyVisible CONSTANT)
    Q_PROPERTY(bool searchVisible READ searchVisible CONSTANT)

public:
    struct Tab {
        QString name;
        QWidget* page{};
    };
    struct Category {
        QString name;
        std::vector<Tab> tabs;
    };

    SettingsFrame(QDialog* dialog, QWidget* side_panel, SettingsSearch* search,
                  bool apply_visible);
    ~SettingsFrame() override;

    void SetCategories(std::vector<Category> categories);
    void SetFooterNote(const QString& note);
    void Select(int category, int tab);
    void SelectPage(QWidget* page);
    void RefreshPalette();
    void Retranslate();

    [[nodiscard]] QWidget* CurrentPage() const;
    [[nodiscard]] QRect SearchFieldRect() const;
    [[nodiscard]] SettingsTheme& Theme() {
        return theme;
    }

    [[nodiscard]] QStringList categories() const;
    [[nodiscard]] QStringList tabs() const;
    [[nodiscard]] int currentCategory() const {
        return current_category;
    }
    [[nodiscard]] int currentTab() const {
        return current_tab;
    }
    [[nodiscard]] QString footerNote() const {
        return footer_note;
    }
    [[nodiscard]] bool applyVisible() const {
        return apply_visible;
    }
    [[nodiscard]] bool searchVisible() const {
        return search != nullptr;
    }

    Q_INVOKABLE void selectCategory(int category);
    Q_INVOKABLE void selectTab(int tab);
    Q_INVOKABLE void accept();
    Q_INVOKABLE void reject();
    Q_INVOKABLE void apply();

signals:
    void structureChanged();
    void currentChanged();
    void applyRequested();

private:
    QQuickWidget* MakeView(const QString& source, int height);
    QWidget* Container(QWidget* page);
    void ShowCurrent();

    QDialog* dialog;
    SettingsSearch* search;
    const bool apply_visible;
    SettingsTheme theme;
    QQuickWidget* sidebar{};
    QQuickWidget* tab_bar{};
    QQuickWidget* footer{};
    QStackedWidget* stack{};
    std::unordered_map<QWidget*, QWidget*> containers;
    std::vector<Category> category_list;
    std::vector<int> remembered_tabs;
    QString footer_note;
    int current_category{};
    int current_tab{};
};

}
