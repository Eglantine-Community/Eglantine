// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <QAbstractButton>
#include <QEvent>
#include <QGroupBox>
#include <QKeyEvent>
#include <QLabel>
#include <QLineEdit>
#include <QListWidget>
#include <QRegularExpression>
#include <QRubberBand>
#include <QScrollArea>
#include <QSet>
#include <QStackedWidget>
#include <QTabWidget>
#include <QTextDocumentFragment>
#include <QTimer>
#include "yuzu/configuration/settings_search.h"

namespace {

constexpr int MinimumQueryLength = 2;
constexpr int MaximumTitleLength = 80;
constexpr int HighlightMilliseconds = 1600;

QString PlainText(const QString& text) {
    return Qt::mightBeRichText(text) ? QTextDocumentFragment::fromHtml(text).toPlainText() : text;
}

QString Title(const QWidget* widget) {
    QString text;
    if (const auto* const button = qobject_cast<const QAbstractButton*>(widget)) {
        text = button->text();
    } else if (const auto* const group = qobject_cast<const QGroupBox*>(widget)) {
        text = group->title();
    } else if (const auto* const label = qobject_cast<const QLabel*>(widget)) {
        text = PlainText(label->text());
    }
    static const QRegularExpression mnemonic{QStringLiteral("&(.)")};
    text.replace(mnemonic, QStringLiteral("\\1"));
    text = text.simplified();
    if (text.endsWith(QLatin1Char(':'))) {
        text.chop(1);
    }
    return text;
}

QTabWidget* OwningTabs(const QWidget* page) {
    const auto* const stack = qobject_cast<const QStackedWidget*>(page->parentWidget());
    return stack ? qobject_cast<QTabWidget*>(stack->parentWidget()) : nullptr;
}

bool IsReachable(const QWidget* widget, const QWidget* page) {
    for (; widget && widget != page; widget = widget->parentWidget()) {
        if (widget->isHidden() && !OwningTabs(widget)) {
            return false;
        }
    }
    return true;
}

QString ToolTip(const QWidget* widget, const QWidget* page) {
    for (; widget && widget != page; widget = widget->parentWidget()) {
        if (!widget->toolTip().isEmpty()) {
            return PlainText(widget->toolTip());
        }
        if (qobject_cast<const QGroupBox*>(widget)) {
            break;
        }
    }
    return {};
}

QWidget* Control(QWidget* widget) {
    if (widget->focusPolicy() & Qt::TabFocus) {
        return widget;
    }
    if (const auto* const label = qobject_cast<QLabel*>(widget); label && label->buddy()) {
        return label->buddy();
    }
    QWidget* const row = widget->parentWidget();
    const auto* const layout_owner = qobject_cast<QGroupBox*>(row);
    if (row && !layout_owner && !qobject_cast<QGroupBox*>(widget)) {
        const auto siblings = row->findChildren<QWidget*>(Qt::FindDirectChildrenOnly);
        const auto position = std::find(siblings.begin(), siblings.end(), widget);
        const auto next = std::find_if(position, siblings.end(), [](const QWidget* sibling) {
            return (sibling->focusPolicy() & Qt::TabFocus) && !sibling->isHidden();
        });
        if (next != siblings.end()) {
            return *next;
        }
    }
    return nullptr;
}

void Highlight(QWidget* widget) {
    auto* const mark = new QRubberBand(QRubberBand::Rectangle, widget->parentWidget());
    mark->setGeometry(widget->geometry().adjusted(-2, -2, 2, 2));
    mark->show();
    QTimer::singleShot(HighlightMilliseconds, mark, &QObject::deleteLater);
}

}

SettingsSearch::SettingsSearch(QLineEdit* edit_, QListWidget* categories_, QStackedWidget* stack_)
    : QObject(stack_), edit{edit_}, categories{categories_}, stack{stack_},
      results{new QListWidget(stack_)} {
    results->setObjectName(QStringLiteral("settingsSearchResults"));
    results->setAccessibleName(tr("Search results"));
    results->setWordWrap(true);
    results->setSpacing(2);
    stack->addWidget(results);

    edit->installEventFilter(this);
    results->installEventFilter(this);
    connect(edit, &QLineEdit::textChanged, this, &SettingsSearch::Update);
    connect(results, &QListWidget::itemClicked, this, &SettingsSearch::Open);
    connect(categories, &QListWidget::currentRowChanged, this, &SettingsSearch::Clear);
    connect(categories, &QListWidget::itemClicked, this, &SettingsSearch::Clear);
}

SettingsSearch::~SettingsSearch() = default;

void SettingsSearch::Clear() {
    edit->clear();
}

bool SettingsSearch::eventFilter(QObject* watched, QEvent* event) {
    if (event->type() != QEvent::KeyPress) {
        return QObject::eventFilter(watched, event);
    }
    const int key = static_cast<QKeyEvent*>(event)->key();
    if (key == Qt::Key_Return || key == Qt::Key_Enter) {
        Open(results->currentItem());
        return true;
    }
    if (key == Qt::Key_Escape && !edit->text().isEmpty()) {
        Clear();
        edit->setFocus();
        return true;
    }
    if (watched == edit && key == Qt::Key_Down && stack->currentWidget() == results) {
        results->setFocus();
        return true;
    }
    return QObject::eventFilter(watched, event);
}

void SettingsSearch::CollectEntries() {
    entries.clear();
    for (int category = 0; category < categories->count(); ++category) {
        const auto* const tabs = qobject_cast<QTabWidget*>(stack->widget(category));
        if (!tabs) {
            continue;
        }
        const QString name = categories->item(category)->text();
        for (int i = 0; i < tabs->count(); ++i) {
            CollectPage(tabs->widget(i), tr("%1 > %2").arg(name, tabs->tabText(i)), category);
        }
    }
}

void SettingsSearch::CollectPage(QWidget* page, const QString& location, int category) {
    QSet<QString> seen;
    for (QWidget* const widget : page->findChildren<QWidget*>()) {
        const QString title = Title(widget);
        if (title.size() < MinimumQueryLength || title.size() > MaximumTitleLength ||
            seen.contains(title) || !IsReachable(widget, page)) {
            continue;
        }
        seen.insert(title);
        entries.push_back({title, ToolTip(widget, page), location, widget, category});
    }
}

void SettingsSearch::Update(const QString& text) {
    const QString query = text.simplified();
    if (query.size() < MinimumQueryLength) {
        entries.clear();
        results->clear();
        stack->setCurrentIndex(categories->currentRow());
        return;
    }
    if (entries.empty()) {
        CollectEntries();
    }

    const QStringList words = query.split(QLatin1Char(' '));
    const auto matches = [&words](const QString& haystack) {
        return std::all_of(words.begin(), words.end(), [&haystack](const QString& word) {
            return haystack.contains(word, Qt::CaseInsensitive);
        });
    };
    std::vector<int> found;
    for (int i = 0; i < static_cast<int>(entries.size()); ++i) {
        if (matches(entries[i].title)) {
            found.push_back(i);
        }
    }
    for (int i = 0; i < static_cast<int>(entries.size()); ++i) {
        const Entry& entry = entries[i];
        if (!matches(entry.title) &&
            matches(entry.title + QLatin1Char('\n') + entry.location + QLatin1Char('\n') +
                    entry.details)) {
            found.push_back(i);
        }
    }

    results->clear();
    for (const int index : found) {
        const Entry& entry = entries[index];
        auto* const item =
            new QListWidgetItem(entry.title + QLatin1Char('\n') + entry.location, results);
        item->setData(Qt::UserRole, index);
        item->setToolTip(entry.details);
    }
    if (found.empty()) {
        auto* const item = new QListWidgetItem(tr("No settings match."), results);
        item->setFlags(Qt::NoItemFlags);
    } else {
        results->setCurrentRow(0);
    }
    stack->setCurrentWidget(results);
}

void SettingsSearch::Open(const QListWidgetItem* item) {
    const QVariant index = item ? item->data(Qt::UserRole) : QVariant{};
    if (!index.isValid()) {
        return;
    }
    const Entry entry = entries[static_cast<size_t>(index.toInt())];
    categories->setCurrentRow(entry.category);
    Clear();
    if (!entry.widget) {
        return;
    }
    for (QWidget* page = entry.widget; page != stack; page = page->parentWidget()) {
        if (auto* const tabs = OwningTabs(page)) {
            tabs->setCurrentWidget(page);
        }
    }
    QWidget* const control = Control(entry.widget);
    if (control && control->isEnabled()) {
        control->setFocus(Qt::TabFocusReason);
    }
    QTimer::singleShot(0, entry.widget, [widget = entry.widget.data(), root = stack] {
        for (QWidget* parent = widget->parentWidget(); parent && parent != root;
             parent = parent->parentWidget()) {
            if (auto* const scroll = qobject_cast<QScrollArea*>(parent)) {
                scroll->ensureWidgetVisible(widget);
            }
        }
        Highlight(widget);
    });
}
