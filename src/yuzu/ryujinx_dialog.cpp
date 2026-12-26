// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <filesystem>
#include "qt_common/abstract/frontend.h"
#include "qt_common/util/fs.h"
#include <QUrl>
#include "yuzu/ryujinx_dialog.h"

RyujinxDialog::RyujinxDialog(std::filesystem::path eden_path, std::filesystem::path ryu_path,
                             QWidget* parent)
    : QmlDialog(parent), m_eden(eden_path.make_preferred()), m_ryu(ryu_path.make_preferred()) {
    setObjectName(QStringLiteral("ryujinxDialog"));
    setWindowTitle(tr("Ryujinx Link"));
    LoadQml(QUrl{QStringLiteral("qrc:/qml/RyujinxLink.qml")});
}

RyujinxDialog::~RyujinxDialog() = default;

void RyujinxDialog::fromEden() {
    accept();

    namespace fs = std::filesystem;
    try {
        fs::remove_all(m_ryu);
        fs::create_directories(m_ryu);
        fs::copy(m_eden, m_ryu, fs::copy_options::recursive);
    } catch (std::exception& e) {
        QtCommon::Frontend::Critical(
            tr("Failed to link save data"),
            tr("OS returned error: %1").arg(QString::fromStdString(e.what())));
    }

    QtCommon::FS::LinkRyujinx(m_ryu, m_eden);
}

void RyujinxDialog::fromRyujinx() {
    accept();
    QtCommon::FS::LinkRyujinx(m_ryu, m_eden);
}
