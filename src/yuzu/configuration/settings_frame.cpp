// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/configuration/settings_frame.h"

#include <algorithm>
#include <utility>

#include <QDialog>
#include <QFrame>
#include <QGuiApplication>
#include <QHBoxLayout>
#include <QLayout>
#include <QMouseEvent>
#include <QPalette>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickImageProvider>
#include <QQuickItem>
#include <QQuickWidget>
#include <QScreen>
#include <QScrollArea>
#include <QStackedWidget>
#include <QtMath>
#include <QUrl>
#include <QVBoxLayout>
#include <QVariantMap>

#include "yuzu/configuration/configure_search.h"
#include "yuzu/configuration/profile_sidebar.h"
#include "yuzu/util/theme_icon_provider.h"

namespace ConfigurationShared {

namespace {

class ProfileSwitcherPopup final : public QQuickWidget {
public:
    using QQuickWidget::QQuickWidget;

protected:
    void mousePressEvent(QMouseEvent* event) override {
        if (!rect().contains(event->position().toPoint())) {
            setAttribute(Qt::WA_NoMouseReplay);
            hide();
            event->accept();
            return;
        }
        QQuickWidget::mousePressEvent(event);
    }
};

}

SettingsFrame::SettingsFrame(QDialog* dialog_, QWidget* side_panel, SettingsSearch* search_,
                             bool apply_visible_, ProfileSidebarSource* profile_manager,
                             QWidget* profile_page)
    : QObject(dialog_), dialog{dialog_}, search{search_}, apply_visible{apply_visible_},
      profile_manager_{profile_manager},
      profile_page_{profile_page != nullptr
                        ? profile_page
                        : qobject_cast<QWidget*>(profile_manager)} {
    theme.Update(dialog->palette());

    auto* root = new QVBoxLayout(dialog);
    root->setContentsMargins(0, 0, 0, 0);
    root->setSpacing(0);

    auto* body = new QHBoxLayout;
    body->setContentsMargins(0, 0, 0, 0);
    body->setSpacing(0);
    if (side_panel != nullptr) {
        body->addWidget(side_panel);
    } else {
        sidebar = MakeView(QStringLiteral("qrc:/qml/SettingsSidebar.qml"), -1);
        sidebar->setObjectName(QStringLiteral("settingsSidebar"));
        sidebar->setFixedWidth(204);
        body->addWidget(sidebar);
    }

    auto* right = new QVBoxLayout;
    right->setContentsMargins(0, 0, 0, 0);
    right->setSpacing(0);
    tab_bar = MakeView(QStringLiteral("qrc:/qml/SettingsFrameTabs.qml"), 36);
    tab_bar->setObjectName(QStringLiteral("settingsTabBar"));
    right->addWidget(tab_bar);
    stack = new QStackedWidget(dialog);
    stack->setObjectName(QStringLiteral("settingsPages"));
    right->addWidget(stack, 1);
    body->addLayout(right, 1);
    root->addLayout(body, 1);

    footer = MakeView(QStringLiteral("qrc:/qml/SettingsFooter.qml"), 40);
    footer->setObjectName(QStringLiteral("settingsFooter"));
    root->addWidget(footer);
    if (search != nullptr) {
        search_results = MakeView(QStringLiteral("qrc:/qml/SettingsSearchResults.qml"), 0);
        search_results->setObjectName(QStringLiteral("settingsSearchResults"));
        search_results->setClearColor(Qt::transparent);
        search_results->setAttribute(Qt::WA_TranslucentBackground);
        search_results->setFocusPolicy(Qt::NoFocus);
        search_results->hide();
    }
}

SettingsFrame::~SettingsFrame() {
    if (profile_popup_ != nullptr) {
        QQuickWidget* popup = profile_popup_;
        profile_popup_.clear();
        popup->hide();
        popup->setSource(QUrl{});
        delete popup;
    }
    for (QQuickWidget* view : {sidebar, tab_bar, footer, search_results}) {
        if (view == nullptr) {
            continue;
        }
        view->setSource(QUrl{});
        delete view;
    }
}

QQuickWidget* SettingsFrame::MakeView(const QString& source, int height) {
    auto* view = new QQuickWidget(dialog);
    view->setResizeMode(QQuickWidget::SizeRootObjectToView);
    view->setClearColor(dialog->palette().color(QPalette::Window));
    view->engine()->addImageProvider(QStringLiteral("themeicon"), new ThemeIconProvider{dialog});
    view->rootContext()->setContextProperty(QStringLiteral("theme"), &theme);
    view->rootContext()->setContextProperty(QStringLiteral("frame"), this);
    if (search != nullptr) {
        view->rootContext()->setContextProperty(QStringLiteral("settingsSearch"), search);
    }
    if (height > 0) {
        view->setFixedHeight(height);
    }
    if (profile_manager_ != nullptr && source == QStringLiteral("qrc:/qml/SettingsSidebar.qml")) {
        profile_manager_->attachQmlEngine(view->engine());
    }
    view->setSource(QUrl{source});
    return view;
}

void SettingsFrame::SetProfileManager(ProfileSidebarSource* manager, QWidget* profile_page) {
    if (profile_manager_ == manager && profile_page_ == profile_page) {
        return;
    }
    profile_manager_ = manager;
    profile_page_ = profile_page != nullptr ? profile_page : qobject_cast<QWidget*>(manager);
    if (profile_manager_ != nullptr && sidebar != nullptr) {
        profile_manager_->attachQmlEngine(sidebar->engine());
    }
    emit profileManagerChanged();
}

void SettingsFrame::SetGameHeader(QObject* header, QQuickImageProvider* icon_provider) {
    if (sidebar != nullptr && icon_provider != nullptr) {
        sidebar->engine()->addImageProvider(QStringLiteral("pergame"), icon_provider);
    }
    game_header = header;
    if (sidebar != nullptr) {
        sidebar->setFixedWidth(game_header != nullptr ? 236 : 204);
    }
    emit gameHeaderChanged();
}

void SettingsFrame::UpdateSearchPopup() {
    if (search_results == nullptr) {
        return;
    }
    if (!search->resultsVisible()) {
        search_results->hide();
        return;
    }
    const auto* root = search_results->rootObject();
    if (root == nullptr) {
        return;
    }
    const int margin = SettingsTheme::spacing();
    const int width = std::min(qCeil(root->implicitWidth()), dialog->width() - 2 * margin);
    const int height = std::min(qCeil(root->implicitHeight()), dialog->height() - 2 * margin);
    const QRect field = SearchFieldRect();
    const int x = field.isValid() ? field.right() + 1 - width : dialog->width() - width - 2 * margin;
    const int y = field.isValid() ? field.bottom() + 1 + SettingsTheme::smallSpacing() : tab_bar->height();
    search_results->setGeometry(std::clamp(x, margin, dialog->width() - width - margin),
                                std::clamp(y, margin, dialog->height() - height - margin),
                                width, height);
    search_results->show();
    search_results->raise();
}

void SettingsFrame::RefreshPalette() {
    const QPalette palette = dialog->palette();
    theme.Update(palette);
    for (QQuickWidget* view : {sidebar, tab_bar, footer}) {
        if (view != nullptr) {
            view->setClearColor(palette.color(QPalette::Window));
        }
    }
    if (profile_popup_ != nullptr) {
        profile_popup_->setClearColor(Qt::transparent);
    }
}

void SettingsFrame::Retranslate() {
    for (QQuickWidget* view : {sidebar, tab_bar, footer, search_results}) {
        if (view != nullptr) {
            view->engine()->retranslate();
        }
    }
    if (profile_popup_ != nullptr) {
        profile_popup_->engine()->retranslate();
    }
}

QWidget* SettingsFrame::Container(QWidget* page) {
    if (const auto it = containers.find(page); it != containers.end()) {
        return it->second;
    }
    QWidget* container = page;
    if (qobject_cast<QScrollArea*>(page) == nullptr) {
        auto* scroll = new QScrollArea(stack);
        scroll->setFrameShape(QFrame::NoFrame);
        scroll->setWidgetResizable(true);
        scroll->viewport()->setBackgroundRole(QPalette::Window);
        if (auto* layout = page->layout();
            layout != nullptr && layout->sizeConstraint() == QLayout::SetDefaultConstraint) {
            layout->setSizeConstraint(QLayout::SetMinimumSize);
        }
        scroll->setWidget(page);
        container = scroll;
        connect(page, &QObject::destroyed, scroll, &QObject::deleteLater);
    }
    connect(page, &QObject::destroyed, this, [this, page] { containers.erase(page); });
    containers.emplace(page, container);
    stack->addWidget(container);
    return container;
}

void SettingsFrame::SetCategories(std::vector<Category> categories) {
    category_list = std::move(categories);
    for (const Category& category : category_list) {
        for (const Tab& tab : category.tabs) {
            if (tab.page != nullptr) {
                Container(tab.page);
            }
        }
    }
    current_category =
        std::clamp(current_category, 0, std::max(0, static_cast<int>(category_list.size()) - 1));
    const int tab_count = category_list.empty()
                              ? 0
                              : static_cast<int>(category_list[current_category].tabs.size());
    current_tab = std::clamp(current_tab, 0, std::max(0, tab_count - 1));
    remembered_tabs.resize(category_list.size(), 0);
    for (size_t i = 0; i < category_list.size(); ++i) {
        const int count = static_cast<int>(category_list[i].tabs.size());
        remembered_tabs[i] = std::clamp(remembered_tabs[i], 0, std::max(0, count - 1));
    }
    emit structureChanged();
    ShowCurrent();
}

void SettingsFrame::SetFooterNote(const QString& note) {
    footer_note = note;
    emit structureChanged();
}

void SettingsFrame::ShowCurrent() {
    if (current_category >= 0 && current_category < static_cast<int>(remembered_tabs.size())) {
        remembered_tabs[static_cast<size_t>(current_category)] = current_tab;
    }
    if (QWidget* page = CurrentPage()) {
        stack->setCurrentWidget(Container(page));
    }
    emit currentChanged();
}

void SettingsFrame::Select(int category, int tab) {
    if (category < 0 || category >= static_cast<int>(category_list.size())) {
        return;
    }
    const int tab_count = static_cast<int>(category_list[category].tabs.size());
    if (tab < 0 || tab >= tab_count) {
        tab = 0;
    }
    if (category == current_category && tab == current_tab) {
        return;
    }
    current_category = category;
    current_tab = tab;
    ShowCurrent();
}

void SettingsFrame::SelectPage(QWidget* page) {
    for (int category = 0; category < static_cast<int>(category_list.size()); ++category) {
        const auto& tabs = category_list[category].tabs;
        for (int tab = 0; tab < static_cast<int>(tabs.size()); ++tab) {
            if (tabs[tab].page == page) {
                Select(category, tab);
                return;
            }
        }
    }
}

QWidget* SettingsFrame::CurrentPage() const {
    if (current_category < 0 || current_category >= static_cast<int>(category_list.size())) {
        return nullptr;
    }
    const auto& tabs = category_list[current_category].tabs;
    if (current_tab < 0 || current_tab >= static_cast<int>(tabs.size())) {
        return nullptr;
    }
    return tabs[current_tab].page;
}

QRect SettingsFrame::SearchFieldRect() const {
    QQuickItem* root = tab_bar->rootObject();
    if (root == nullptr) {
        return {};
    }
    auto* field = root->findChild<QQuickItem*>(QStringLiteral("settingsSearchField"));
    if (field == nullptr || !field->isVisible()) {
        return {};
    }
    const QRectF local = field->mapRectToScene(QRectF{0, 0, field->width(), field->height()});
    const QPoint origin = tab_bar->mapTo(dialog, local.topLeft().toPoint());
    return QRect{origin, local.size().toSize()};
}

QStringList SettingsFrame::categories() const {
    QStringList names;
    for (const Category& category : category_list) {
        names.push_back(category.name);
    }
    return names;
}

QVariantList SettingsFrame::categoryItems() const {
    QVariantList items;
    items.reserve(static_cast<qsizetype>(category_list.size()));
    for (const Category& category : category_list) {
        QVariantMap item;
        item.insert(QStringLiteral("name"), category.name);
        item.insert(QStringLiteral("icon"), category.icon);
        item.insert(QStringLiteral("separator"), category.separator);
        items.push_back(std::move(item));
    }
    return items;
}

QStringList SettingsFrame::tabs() const {
    QStringList names;
    if (current_category >= 0 && current_category < static_cast<int>(category_list.size())) {
        for (const Tab& tab : category_list[current_category].tabs) {
            names.push_back(tab.name);
        }
    }
    return names;
}

QString SettingsFrame::currentCategoryName() const {
    if (current_category >= 0 && current_category < static_cast<int>(category_list.size())) {
        return category_list[current_category].name;
    }
    return {};
}

void SettingsFrame::preparePage(int category, int tab) {
    if (category < 0 || category >= static_cast<int>(category_list.size())) {
        return;
    }
    if (tab < 0) {
        tab = remembered_tabs[static_cast<size_t>(category)];
    }
    const auto& tabs = category_list[category].tabs;
    if (tab >= 0 && tab < static_cast<int>(tabs.size()) && tabs[tab].page != nullptr &&
        tabs[tab].page != CurrentPage()) {
        emit pageHovered(tabs[tab].page);
    }
}

void SettingsFrame::selectCategory(int category) {
    if (category == current_category) {
        return;
    }
    if (category < 0 || category >= static_cast<int>(category_list.size())) {
        return;
    }
    current_category = category;
    current_tab = remembered_tabs[static_cast<size_t>(category)];
    ShowCurrent();
}

void SettingsFrame::selectTab(int tab) {
    Select(current_category, tab);
}

void SettingsFrame::accept() {
    dialog->accept();
}

void SettingsFrame::reject() {
    dialog->reject();
}

void SettingsFrame::apply() {
    emit applyRequested();
}

void SettingsFrame::CreateProfileSwitcher() {
    if (profile_popup_ != nullptr || profile_manager_ == nullptr) {
        return;
    }
    auto* popup = new ProfileSwitcherPopup(dialog);
    popup->setObjectName(QStringLiteral("settingsProfileSwitcher"));
    popup->setWindowFlags(Qt::Popup | Qt::FramelessWindowHint | Qt::NoDropShadowWindowHint);
    popup->setAttribute(Qt::WA_TranslucentBackground);
    popup->setClearColor(Qt::transparent);
    popup->setResizeMode(QQuickWidget::SizeRootObjectToView);
    popup->setFocusPolicy(Qt::StrongFocus);
    popup->engine()->addImageProvider(QStringLiteral("themeicon"), new ThemeIconProvider{dialog});
    profile_manager_->attachQmlEngine(popup->engine());
    popup->rootContext()->setContextProperty(QStringLiteral("theme"), &theme);
    popup->rootContext()->setContextProperty(QStringLiteral("frame"), this);
    popup->setSource(QUrl{QStringLiteral("qrc:/qml/ProfileSwitcher.qml")});
    profile_popup_ = popup;
    if (QQuickItem* root = popup->rootObject()) {
        popup->resize(qMax(1, qCeil(root->implicitWidth())),
                      qMax(1, qCeil(root->implicitHeight())));
    }
}

void SettingsFrame::UpdateProfileSwitcherPosition() {
    if (profile_popup_ == nullptr || sidebar == nullptr) {
        return;
    }
    const QSize popup_size = profile_popup_->size();
    const QPoint origin = sidebar->mapToGlobal(QPoint(0, 0));
    int x = origin.x() + 8;
    int y = origin.y() + sidebar->height() - 68 - popup_size.height();
    QScreen* screen = sidebar->screen();
    if (screen == nullptr) {
        screen = QGuiApplication::primaryScreen();
    }
    if (screen != nullptr) {
        const QRect available = screen->availableGeometry();
        x = std::clamp(x, available.left(),
                       std::max(available.left(), available.right() - popup_size.width() + 1));
        y = std::clamp(y, available.top(),
                       std::max(available.top(), available.bottom() - popup_size.height() + 1));
    }
    profile_popup_->move(x, y);
}

void SettingsFrame::showProfileSwitcher() {
    if (profile_manager_ == nullptr) {
        return;
    }
    if (profile_popup_ == nullptr) {
        CreateProfileSwitcher();
    }
    if (profile_popup_ == nullptr) {
        return;
    }
    theme.Update(dialog->palette());
    if (QQuickItem* root = profile_popup_->rootObject()) {
        profile_popup_->resize(qMax(1, qCeil(root->implicitWidth())),
                               qMax(1, qCeil(root->implicitHeight())));
        QMetaObject::invokeMethod(root, "animateOpen");
    }
    UpdateProfileSwitcherPosition();
    profile_popup_->show();
    profile_popup_->raise();
    profile_popup_->activateWindow();
    profile_popup_->setFocus(Qt::PopupFocusReason);
}

void SettingsFrame::closeProfileSwitcher() {
    if (profile_popup_ != nullptr) {
        profile_popup_->hide();
    }
}

void SettingsFrame::setProfileSwitcherSize(qreal width, qreal height) {
    if (profile_popup_ == nullptr) {
        return;
    }
    const int new_width = qMax(1, qCeil(width));
    const int new_height = qMax(1, qCeil(height));
    if (profile_popup_->width() == new_width && profile_popup_->height() == new_height) {
        return;
    }
    profile_popup_->resize(new_width, new_height);
    if (profile_popup_->isVisible()) {
        UpdateProfileSwitcherPosition();
    }
}

void SettingsFrame::selectProfile(int index) {
    closeProfileSwitcher();
    if (profile_manager_ != nullptr) {
        profile_manager_->selectProfile(index);
    }
}

void SettingsFrame::addProfile() {
    closeProfileSwitcher();
    if (profile_manager_ != nullptr) {
        profile_manager_->addUser();
    }
}

void SettingsFrame::openProfileManager() {
    closeProfileSwitcher();
    if (profile_page_ == nullptr) {
        return;
    }
    for (int category = 0; category < static_cast<int>(category_list.size()); ++category) {
        const auto& tabs = category_list[category].tabs;
        for (int tab = 0; tab < static_cast<int>(tabs.size()); ++tab) {
            if (tabs[tab].page == profile_page_) {
                Select(category, tab);
                return;
            }
        }
    }
}

}
