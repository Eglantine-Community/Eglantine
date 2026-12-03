// SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <atomic>
#include <condition_variable>
#include <memory>
#include <mutex>

#include "common/common_types.h"
#include "common/thread_worker.h"

namespace Tegra::Texture {

Common::ThreadWorker& GetThreadWorkers();

// Wait only for this batch, even if another texture is using the same pool.
template <typename ProcessRow>
void RunTranscodeRows(u32 rows, const ProcessRow& process_row) {
    if (rows == 0) {
        return;
    }
    struct Batch {
        explicit Batch(u32 count) : remaining{count} {}

        void Finish(u32 count = 1) {
            if (remaining.fetch_sub(count, std::memory_order_acq_rel) == count) {
                std::scoped_lock lock{mutex};
                ready.notify_one();
            }
        }

        void Wait() {
            std::unique_lock lock{mutex};
            ready.wait(lock, [&] { return remaining.load(std::memory_order_acquire) == 0; });
        }

        std::mutex mutex;
        std::condition_variable ready;
        std::atomic<u32> remaining;
    };
    auto& workers = GetThreadWorkers();
    auto done = std::make_shared<Batch>(rows);
    u32 row = 0;
    try {
        for (; row < rows; ++row) {
            workers.QueueWork([&process_row, row, done] {
                process_row(row);
                done->Finish();
            });
        }
    } catch (...) {
        // Queued rows still borrow the caller's input and output.
        done->Finish(rows - row);
        done->Wait();
        throw;
    }
    done->Wait();
}

}
