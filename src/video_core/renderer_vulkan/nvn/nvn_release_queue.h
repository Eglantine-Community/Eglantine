// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <chrono>
#include <condition_variable>
#include <cstddef>
#include <memory>
#include <mutex>
#include <thread>
#include <utility>
#include <vector>

#include "common/common_types.h"
#include "common/logging.h"
#include "common/thread.h"

namespace Vulkan::Nvn {

class ReleaseQueue {
public:
    static constexpr u64 DEFAULT_LIMIT = u64{256} << 20;

    struct Item {
        std::shared_ptr<void> object;
        u64 bytes{};
    };

    explicit ReleaseQueue(u64 limit_ = DEFAULT_LIMIT) : limit{limit_}, worker{[this] { Run(); }} {}

    ~ReleaseQueue() {
        {
            std::scoped_lock lock{mutex};
            stopping = true;
        }
        work.notify_one();
        worker.join();
    }

    ReleaseQueue(const ReleaseQueue&) = delete;
    ReleaseQueue& operator=(const ReleaseQueue&) = delete;

    template <typename T>
    static void TakeLast(std::vector<std::shared_ptr<T>>& references, std::vector<Item>& items,
                         auto&& bytes_of) {
        for (std::shared_ptr<T>& reference : references) {
            if (reference.use_count() == 1) {
                const u64 bytes = bytes_of(*reference);
                items.push_back({std::move(reference), bytes});
            }
            reference.reset();
        }
        references.clear();
    }

    void Push(std::vector<Item>& items) {
        size_t taken = 0;
        {
            std::scoped_lock lock{mutex};
            for (Item& item : items) {
                if (item.bytes > limit - held_bytes) {
                    continue;
                }
                held_bytes += item.bytes;
                waiting.push_back(std::move(item));
                ++taken;
            }
            pending += taken;
        }
        if (taken != 0) {
            work.notify_one();
        }
    }

    void Drain() {
        std::unique_lock lock{mutex};
        idle.wait(lock, [this] { return pending == 0; });
    }

    [[nodiscard]] size_t Pending() const {
        std::scoped_lock lock{mutex};
        return pending;
    }

private:
    void Run() {
        Common::SetCurrentThreadName("NvnRelease");
        std::vector<Item> batch;
        std::unique_lock lock{mutex};
        for (;;) {
            work.wait(lock, [this] { return stopping || !waiting.empty(); });
            if (waiting.empty()) {
                return;
            }
            batch.swap(waiting);
            const auto start = std::chrono::steady_clock::now();
            u64 bytes = 0;
            for (Item& item : batch) {
                lock.unlock();
                item.object.reset();
                lock.lock();
                bytes += item.bytes;
                held_bytes -= item.bytes;
                --pending;
            }
            if (pending == 0) {
                idle.notify_all();
            }
            if (const auto time = std::chrono::steady_clock::now() - start;
                time >= std::chrono::milliseconds{20}) {
                const size_t count = batch.size();
                lock.unlock();
                LOG_INFO(Render_Vulkan,
                         "[nvn] slow release on its own thread: {} objects, {} MiB took {} ms",
                         count, bytes >> 20,
                         std::chrono::duration_cast<std::chrono::milliseconds>(time).count());
                lock.lock();
            }
            batch.clear();
        }
    }

    const u64 limit;
    mutable std::mutex mutex;
    std::condition_variable work;
    std::condition_variable idle;
    std::vector<Item> waiting;
    u64 held_bytes{};
    size_t pending{};
    bool stopping{};
    std::thread worker;
};

}
