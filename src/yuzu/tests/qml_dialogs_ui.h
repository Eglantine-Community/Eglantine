// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QObject>

class QmlDialogsUiTest : public QObject {
    Q_OBJECT

private slots:
    void setPlayTimeLoadsAndSplitsTime();
    void setPlayTimeClampsAndReportsMaximum();
    void setPlayTimeEscapeRejects();
    void aboutShowsBuildAndAccepts();
    void dependenciesListsEveryDependency();
    void ryujinxLinkCancelLeavesSavesAlone();
    void touchscreenAdvancedRestoresAndApplies();
    void tasDialogLoadsAndApplies();
    void mousePanningClampsAndRestoresDefaults();
    void sequenceDialogCapturesFirstCombination();
    void limitableInputStripsInvalidCharacters();
    void installDialogReturnsCheckedFiles();
    void checklistReturnsTicks();
    void iconCropKeepsSquareInside();
    void modSelectReturnsCheckedMods();
    void messageDialogChoosesAndCancels();
    void passwordPromptReturnsInput();
    void messageBoxMapsStandardButtons();
    void messageBoxCheckBoxReportsState();
    void messageBoxPromptsReturnInput();
    void iconChoiceSkipsUnreadableImages();
    void progressDialogBehavesLikeQProgressDialog();
    void lobbyModelFiltersAndSorts();
};
