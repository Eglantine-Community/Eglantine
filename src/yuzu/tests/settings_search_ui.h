// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QObject>

class SettingsSearchUiTest : public QObject {
    Q_OBJECT

private slots:
    void findsSettingsAcrossPages();
    void enterOpensTheSettingAndFocusesItsControl();
    void nestedTabsAreOpened();
    void hiddenSettingsAreSkipped();
    void escapeRestoresThePage();
};
