// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <condition_variable>
#include <locale>
#include <mutex>

#include "video_core/renderer_vulkan/present/present_timing_capture.h"

namespace Vulkan {
namespace {

using namespace std::chrono_literals;

s64 ToNs(auto duration) {
    return std::chrono::duration_cast<std::chrono::nanoseconds>(duration).count();
}

} // namespace

PresentTimingCapture::PresentTimingCapture(const std::filesystem::path& path)
    : file{path, std::ios::binary} {
    if (!file) {
        return;
    }
    file.imbue(std::locale::classic());
    const auto before = Clock::now();
    const auto wall = std::chrono::system_clock::now();
    const auto after = Clock::now();
    const auto steady = before + (after - before) / 2;
    file << "event,steady_ns,unix_ns,sequence,kind,interval_ns,real_interval_ns,dropped_total,"
            "over_50_total,real_over_50_total,nvn_seq\n";
    file << "start," << ToNs(steady.time_since_epoch()) << ',' << ToNs(wall.time_since_epoch())
         << ",0,,,,0,0,0,\n";
    file.flush();
    if (file) {
        writer = std::jthread([this](std::stop_token stop) { WriteLoop(stop); });
    }
}

PresentTimingCapture::~PresentTimingCapture() {
    Finish();
}

bool PresentTimingCapture::IsOpen() const noexcept {
    return writer.joinable();
}

void PresentTimingCapture::Record(Clock::time_point time, bool generated, u64 nvn_seq) noexcept {
    const s64 interval = sequence == 0 ? -1 : ToNs(time - last);
    s64 real_interval = -1;
    if (!generated) {
        real_interval = real_count == 0 ? -1 : ToNs(time - last_real);
        ++real_count;
        last_real = time;
    }
    last = time;
    ++sequence;
    over_50 += interval > ToNs(50ms);
    real_over_50 += real_interval > ToNs(50ms);

    const size_t write = write_index.load(std::memory_order_relaxed);
    if (write - read_index.load(std::memory_order_acquire) == CAPACITY) {
        dropped.fetch_add(1, std::memory_order_relaxed);
        return;
    }
    samples[write % CAPACITY] = {
        ToNs(time.time_since_epoch()), interval, real_interval, sequence,
        dropped.load(std::memory_order_relaxed), over_50, real_over_50,
        generated ? 0 : nvn_seq, generated,
    };
    write_index.store(write + 1, std::memory_order_release);
}

void PresentTimingCapture::Drain() {
    const size_t end = write_index.load(std::memory_order_acquire);
    size_t read = read_index.load(std::memory_order_relaxed);
    while (read != end) {
        const Sample sample = samples[read % CAPACITY];
        read_index.store(++read, std::memory_order_release);
        file << "present," << sample.steady_ns << ",," << sample.sequence << ','
             << (sample.generated ? "generated" : "real") << ',';
        if (sample.interval_ns >= 0) {
            file << sample.interval_ns;
        }
        file << ',';
        if (sample.real_interval_ns >= 0) {
            file << sample.real_interval_ns;
        }
        file << ',' << sample.dropped << ',' << sample.over_50 << ',' << sample.real_over_50 << ',';
        if (sample.nvn_seq != 0) {
            file << sample.nvn_seq;
        }
        file << '\n';
    }
}

void PresentTimingCapture::WriteLoop(std::stop_token stop) {
    std::mutex mutex;
    std::condition_variable_any wake;
    std::unique_lock lock{mutex};
    u64 reported_drops{};
    while (!stop.stop_requested() && file) {
        wake.wait_for(lock, stop, 100ms, [] { return false; });
        const bool pending = read_index.load(std::memory_order_relaxed) !=
                             write_index.load(std::memory_order_acquire);
        if (pending) {
            Drain();
        }
        const u64 drops = dropped.load(std::memory_order_relaxed);
        if (drops != reported_drops) {
            file << "dropped,,,,,,," << drops << ",,,\n";
        }
        if (pending || drops != reported_drops) {
            file.flush();
            reported_drops = drops;
        }
    }
    Drain();
}

PresentTimingCapture::Status PresentTimingCapture::Finish() {
    const u64 lost = dropped.load(std::memory_order_relaxed);
    if (writer.joinable()) {
        writer.request_stop();
        writer.join();
        file << "end,,," << sequence << ",,,," << lost << ',' << over_50 << ',' << real_over_50
             << ",\n";
        file.close();
    }
    return {sequence, lost, over_50, real_over_50, !file};
}

} // namespace Vulkan
