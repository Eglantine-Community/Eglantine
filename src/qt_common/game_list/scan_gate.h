// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-FileCopyrightText: Copyright 2026 Lichii Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

namespace GameListScanGate {

class Gate {
public:
    enum class Launch { Proceed, Wait };

    void BeginScan() {
        verifying = true;
        showing_snapshot = false;
        rows_ready = false;
        content_ready = false;
    }

    void ShowSnapshot() {
        showing_snapshot = true;
    }

    void MarkRowsReady() {
        rows_ready = true;
    }

    void ResetRows() {
        showing_snapshot = false;
        rows_ready = false;
        content_ready = false;
    }

    void Complete() {
        verifying = false;
        showing_snapshot = false;
        content_ready = true;
        rows_ready = true;
    }

    void Stop() {
        verifying = false;
        showing_snapshot = false;
        content_ready = false;
    }

    bool Verifying() const {
        return verifying;
    }

    bool ShowingSnapshot() const {
        return showing_snapshot;
    }

    bool RowsReady() const {
        return rows_ready;
    }

    bool ContentReady() const {
        return content_ready;
    }

    bool DeferLaunch() const {
        return verifying && showing_snapshot && rows_ready && !content_ready;
    }

    Launch RequestLaunch() const {
        return DeferLaunch() ? Launch::Wait : Launch::Proceed;
    }

private:
    bool verifying{};
    bool showing_snapshot{};
    bool rows_ready{};
    bool content_ready{};
};

}
