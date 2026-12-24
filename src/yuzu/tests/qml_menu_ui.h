// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QObject>

class QmlMenuUiTest : public QObject {
    Q_OBJECT

private slots:
    void displayTextStripsMnemonics();
    void entriesDescribeActions();
    void menuBarListsMenusAndExposesShortcuts();
    void menuPopupSizesToContent();
    void execTriggersChosenAction();
    void escapeClosesWithoutTriggering();
    void submenuOpensAndTriggersLeaf();
    void settingsFrameDestroysWithoutContextErrors();
    void statusItemsBehaveLikeWidgets();
    void statusBarMessagesExpire();
    void sliderPopupClampsAndEmits();
};
