// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <filesystem>
#include "yuzu/util/qml_dialog.h"

class RyujinxDialog : public QmlDialog {
    Q_OBJECT

public:
    explicit RyujinxDialog(std::filesystem::path eden_path, std::filesystem::path ryu_path,
                           QWidget* parent = nullptr);
    ~RyujinxDialog() override;

    Q_INVOKABLE void fromEden();
    Q_INVOKABLE void fromRyujinx();

private:
    std::filesystem::path m_eden;
    std::filesystem::path m_ryu;
};
