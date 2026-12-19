// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: 2014 Citra Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <algorithm>
#include <atomic>
#include <cerrno>
#include <chrono>
#include <climits>
#include <condition_variable>
#include <cstdio>
#include <cstdlib>
#include <deque>
#include <filesystem>
#include <fstream>
#include <mutex>
#include <string>
#include <string_view>
#include <thread>
#include <vector>

#if defined(__ANDROID__)
#include <android/log.h>
#endif
#ifdef _WIN32
#include <windows.h>
#else
#include <fcntl.h>
#include <signal.h>
#include <sys/mman.h>
#include <unistd.h>
#endif

#include <fmt/ranges.h>

#include "common/exception_boundary.h"
#include "common/fs/fs.h"
#include "common/fs/fs_paths.h"
#include "common/fs/path_util.h"
#include "common/literals.h"
#include "common/log_ring.h"
#include "common/log_shm.h"
#include "common/terminate_handler.h"
#include "common/thread.h"

#include "common/bounded_threadsafe_queue.h"
#include "common/logging.h"
#include "common/settings.h"
#include "common/string_util.h"

namespace Common::Log {

struct Entry {
    char const* message = nullptr;
    size_t message_len = 0;
    std::chrono::microseconds timestamp;
    Class log_class{};
    Level log_level{};
    const char* filename = nullptr;
    const char* function = nullptr;
    uint32_t line_num = 0;
};

namespace {

const char* GetLogClassName(Class log_class) {
    switch (log_class) {
#define CLS(x) case Class::x: return #x;
#define SUB(x, y) case Class::x##_##y: return #x "." #y;
#include "common/log_classes.inc"
#undef CLS
#undef SUB
    default: return "?";
    }
}

const char* GetLevelName(Level log_level) {
    switch (log_level) {
#define LVL(x) case Level::x: return #x;
    LVL(Trace)
    LVL(Debug)
    LVL(Info)
    LVL(Warning)
    LVL(Error)
    LVL(Critical)
#undef LVL
    default: return "?";
    }
}

constexpr char LogLineFormat[] = "[{:4d}.{:06d}] {} <{}> {}:{}:{}: {}\n";

#ifdef _WIN32
std::string FormatLogMessage(const Entry& entry) {
    if (!entry.filename) return "";
    auto const time_seconds = uint32_t(entry.timestamp.count() / 1000000);
    auto const time_fractional = uint32_t(entry.timestamp.count() % 1000000);
    auto const class_name = GetLogClassName(entry.log_class);
    auto const level_name = GetLevelName(entry.log_level);
    return fmt::format(LogLineFormat, time_seconds, time_fractional, class_name, level_name, entry.filename, entry.line_num, entry.function, entry.message);
}
#endif

template <typename It>
Level GetLevelByName(const It begin, const It end) {
    for (u32 i = 0; i < u32(Level::Count); ++i) {
        const char* level_name = GetLevelName(Level(i));
        if (Common::ComparePartialString(begin, end, level_name))
            return Level(i);
    }
    return Level::Count;
}

template <typename It>
Class GetClassByName(const It begin, const It end) {
    for (u32 i = 0; i < u32(Class::Count); ++i) {
        const char* level_name = GetLogClassName(Class(i));
        if (Common::ComparePartialString(begin, end, level_name))
            return Class(i);
    }
    return Class::Count;
}

template <typename Iterator>
bool ParseFilterRule(Filter& instance, Iterator begin, Iterator end) {
    auto level_separator = std::find(begin, end, ':');
    if (level_separator == end) {
        LOG_ERROR(Log, "Invalid log filter. Must specify a log level after `:`: {}", std::string(begin, end));
        return false;
    }
    const Level level = GetLevelByName(level_separator + 1, end);
    if (level == Level::Count) {
        LOG_ERROR(Log, "Unknown log level in filter: {}", std::string(begin, end));
        return false;
    }
    if (Common::ComparePartialString(begin, level_separator, "*")) {
        instance.class_levels.fill(level);
        return true;
    }
    const Class log_class = GetClassByName(begin, level_separator);
    if (log_class == Class::Count) {
        LOG_ERROR(Log, "Unknown log class in filter: {}", std::string(begin, end));
        return false;
    }
    instance.SetClassLevel(log_class, level);
    return true;
}

constexpr const char* TrimSourcePath(std::string_view source) noexcept {
    const auto rfind = [source](const std::string_view match) {
        return source.rfind(match) == source.npos ? 0 : (source.rfind(match) + match.size());
    };
    auto idx = (std::max)({rfind("src/"), rfind("src\\"), rfind("../"), rfind("..\\")});
    return source.data() + idx;
}

struct Backend {
    virtual ~Backend() noexcept = default;
    virtual void Write(const Entry& entry) noexcept = 0;
    virtual void Flush() noexcept = 0;
};

struct DirectFormatArgs {
    const char *class_name;
    const char *level_name;
    uint32_t time_seconds;
    uint32_t time_fractional;
};
[[nodiscard]] inline DirectFormatArgs GetDirectFormatArgs(Entry const& entry) noexcept {
    return {
        .class_name = GetLogClassName(entry.log_class),
        .level_name = GetLevelName(entry.log_level),
        .time_seconds = uint32_t(entry.timestamp.count() / 1000000),
        .time_fractional = uint32_t(entry.timestamp.count() % 1000000),
    };
}

struct ColorConsoleBackend final : public Backend {
#ifdef _WIN32
    explicit ColorConsoleBackend() noexcept {
        console_handle = GetStdHandle(STD_ERROR_HANDLE);
        GetConsoleScreenBufferInfo(console_handle, &original_info);
    }
    ~ColorConsoleBackend() noexcept override {
        SetConsoleTextAttribute(console_handle, original_info.wAttributes);
    }
    void Write(const Entry& entry) noexcept override {
        if (enabled && console_handle != INVALID_HANDLE_VALUE) {
            WORD color = WORD([&entry]() {
                switch (entry.log_level) {
                case Level::Debug: return FOREGROUND_GREEN | FOREGROUND_BLUE;
                case Level::Info: return FOREGROUND_RED | FOREGROUND_GREEN | FOREGROUND_BLUE;
                case Level::Warning: return FOREGROUND_RED | FOREGROUND_GREEN | FOREGROUND_INTENSITY;
                case Level::Error: return FOREGROUND_RED | FOREGROUND_INTENSITY;
                case Level::Critical: return FOREGROUND_RED | FOREGROUND_BLUE | FOREGROUND_INTENSITY;
                default: break;
                }
                return FOREGROUND_INTENSITY;
            }());
            SetConsoleTextAttribute(console_handle, color);
            auto const df = GetDirectFormatArgs(entry);
            fmt::memory_buffer line;
            fmt::format_to(fmt::appender(line), "[{:4d}.{:06d}] {} <{}> {}:{}:{}: ", df.time_seconds, df.time_fractional, df.class_name, df.level_name, entry.filename, entry.line_num, entry.function);
            line.append(entry.message, entry.message + entry.message_len);
            line.push_back('\n');
            std::fwrite(line.data(), 1, line.size(), stdout);
        }
    }
    void Flush() noexcept override {}
    CONSOLE_SCREEN_BUFFER_INFO original_info = {};
    HANDLE console_handle = INVALID_HANDLE_VALUE;
    std::atomic_bool enabled = false;
#else
    explicit ColorConsoleBackend() noexcept {}
    ~ColorConsoleBackend() noexcept override {}
    void Write(const Entry& entry) noexcept override {
        if (enabled) {
            auto const color_str = [&entry]() -> const char* {
                switch (entry.log_level) {
                case Level::Debug: return "[0;36m";
                case Level::Info: return "[0;37m";
                case Level::Warning: return "[1;33m";
                case Level::Error: return "[1;31m";
                case Level::Critical: return "[1;35m";
                default: return "[1;30m";
                }
            }();
            auto const df = GetDirectFormatArgs(entry);
            char buffer[256];
            auto result = fmt::format_to_n(buffer, sizeof(buffer) - 1, "\x1b{}[{:4d}.{:06d}] {} <{}> {}:{}:{}: ", color_str, df.time_seconds, df.time_fractional, df.class_name, df.level_name, entry.filename, entry.line_num, entry.function, entry.message);
            std::fwrite(buffer, 1, (std::min)(sizeof(buffer) - 1, result.size), stdout);
            std::fwrite(entry.message, 1, entry.message_len, stdout);
            std::fwrite("\x1b[0m\n", 1, sizeof("\x1b[0m\n"), stdout);
        }
    }
    void Flush() noexcept override {}
    std::atomic_bool enabled = false;
#endif
};

#ifndef __OPENORBIS__
struct SharedLogBackend final : public Backend {
    SharedLogWriter* writer = nullptr;

    void Write(const Entry& entry) noexcept override {
        if (writer == nullptr || !writer->IsOpen() || !entry.filename) {
            return;
        }
        auto df = GetDirectFormatArgs(entry);
        const char* class_name = df.class_name;
        const char* level_name = df.level_name;
        const char* filename = entry.filename;
        const char* function = entry.function != nullptr ? entry.function : "";
        const char* message = entry.message != nullptr ? entry.message : "";
        unsigned int line_num = entry.line_num;
        auto args = fmt::make_format_args(df.time_seconds, df.time_fractional, class_name,
                                           level_name, filename, line_num, function, message);
        (void)writer->WriteLine(fmt::string_view{LogLineFormat, sizeof(LogLineFormat) - 1}, args);
    }

    void Flush() noexcept override {}
};

struct FileBackend {
    FileBackend(const std::filesystem::path& filename, SharedLogWriter& ring) noexcept
        : file_path(filename), ring(&ring) {
        auto old_path = filename;
        old_path += ".old.txt";
        std::error_code ec;
        std::filesystem::remove(old_path, ec);
        ec.clear();
        if (std::filesystem::exists(filename, ec)) {
            ec.clear();
            std::filesystem::rename(filename, old_path, ec);
        }
#ifndef __ANDROID__
        for (const auto var : {"LOGNAME", "USERNAME", "USER"}) {
            if (const char* value = std::getenv(var); value != nullptr && value[0] != '\0') {
                username = value;
                break;
            }
        }
#endif
        OpenFile();
    }

    ~FileBackend() {
        Stop();
        CloseFile();
    }

    FileBackend(const FileBackend&) = delete;
    FileBackend& operator=(const FileBackend&) = delete;

    void Start() {
        if (thread.joinable()) {
            return;
        }
        if (!enabled) {
            ring->SetConsumerActive(false);
            return;
        }
        stop_requested.store(false, std::memory_order_release);
        running.store(true, std::memory_order_release);
        ring->SetConsumerActive(true);
        thread = std::thread([this] { ThreadMain(); });
    }

    void Stop() {
        if (thread.joinable()) {
            stop_boundary.store(ring->NewestSequence(), std::memory_order_release);
            stop_requested.store(true, std::memory_order_release);
            {
                std::scoped_lock lock{wake_mutex};
                ++wake_generation;
            }
            wake_cv.notify_all();
            thread.join();
        }
        running.store(false, std::memory_order_release);
        ring->SetConsumerActive(false);
        CloseFile();
    }

    void Notify() noexcept {
        if (!running.load(std::memory_order_acquire)) {
            return;
        }
        {
            std::scoped_lock lock{wake_mutex};
            ++wake_generation;
        }
        wake_cv.notify_one();
    }

private:
    void OpenFile() {
#ifdef _WIN32
        handle = CreateFileW(file_path.c_str(), GENERIC_WRITE, FILE_SHARE_READ, nullptr,
                             CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
        enabled = handle != INVALID_HANDLE_VALUE;
#else
        int flags = O_WRONLY | O_CREAT | O_TRUNC;
#ifdef O_CLOEXEC
        flags |= O_CLOEXEC;
#endif
        fd = ::open(file_path.c_str(), flags, 0644);
        enabled = fd >= 0;
#endif
        if (!enabled) {
            std::fprintf(stderr, "Failed to open log file %s\n",
                         Common::FS::PathToUTF8String(file_path).c_str());
        }
    }

    void CloseFile() {
#ifdef _WIN32
        if (handle != INVALID_HANDLE_VALUE) {
            CloseHandle(handle);
            handle = INVALID_HANDLE_VALUE;
        }
#else
        if (fd >= 0) {
            ::close(fd);
            fd = -1;
        }
#endif
    }

    void Disable() {
        if (enabled) {
            enabled = false;
            running.store(false, std::memory_order_release);
            ring->SetConsumerActive(false);
        }
    }

    bool WriteBytes(const char* data, std::size_t length) {
        if (!enabled) {
            return false;
        }
#ifdef _WIN32
        std::size_t total = 0;
        while (total < length) {
            const DWORD chunk = static_cast<DWORD>(
                (std::min)(length - total, static_cast<std::size_t>(1u << 30)));
            DWORD written = 0;
            if (!WriteFile(static_cast<HANDLE>(handle), data + total, chunk, &written,
                           nullptr) ||
                written == 0) {
                Disable();
                return false;
            }
            total += written;
            bytes_written += written;
        }
#else
        std::size_t total = 0;
        while (total < length) {
            const ssize_t written = ::write(fd, data + total, length - total);
            if (written < 0) {
                if (errno == EINTR) {
                    continue;
                }
                Disable();
                return false;
            }
            if (written == 0) {
                Disable();
                return false;
            }
            total += static_cast<std::size_t>(written);
            bytes_written += static_cast<std::size_t>(written);
        }
#endif
        return true;
    }

    static std::size_t ChunkBytes(const SharedLogChunkRef* chunks, u32 count) {
        std::size_t total = 0;
        for (u32 i = 0; i < count; ++i) {
            total += chunks[i].length;
        }
        return total;
    }

    char ChunkChar(const SharedLogChunkRef* chunks, u32 count, std::size_t index) const {
        std::size_t offset = 0;
        for (u32 i = 0; i < count; ++i) {
            const std::size_t length = chunks[i].length;
            if (index < offset + length) {
                return chunks[i].slot->data[index - offset];
            }
            offset += length;
        }
        return '\0';
    }

    bool WriteChunkRange(const SharedLogChunkRef* chunks, u32 count, std::size_t begin,
                         std::size_t end) {
        std::size_t offset = 0;
        for (u32 i = 0; i < count && offset < end; ++i) {
            const std::size_t length = chunks[i].length;
            const std::size_t start = (std::max)(begin, offset);
            const std::size_t stop = (std::min)(end, offset + length);
            if (start < stop &&
                !WriteBytes(chunks[i].slot->data + (start - offset), stop - start)) {
                return false;
            }
            offset += length;
        }
        return true;
    }

    bool WriteCensored(const SharedLogChunkRef* chunks, u32 count, std::size_t total) {
        const std::size_t name_size = username.size();
        std::size_t position = 0;
        std::size_t segment_start = 0;
        while (position + name_size <= total) {
            bool match = true;
            for (std::size_t i = 0; i < name_size; ++i) {
                if (ChunkChar(chunks, count, position + i) != username[i]) {
                    match = false;
                    break;
                }
            }
            if (!match) {
                ++position;
                continue;
            }
            if (!WriteChunkRange(chunks, count, segment_start, position) ||
                !WriteBytes("user", 4)) {
                return false;
            }
            position += name_size;
            segment_start = position;
        }
        return WriteChunkRange(chunks, count, segment_start, total);
    }

    void WriteBatch(const SharedLogBatch& batch) {
        if (!enabled) {
            return;
        }
        const bool censor =
            Settings::values.censor_username.GetValue() && !username.empty();
        using namespace Common::Literals;
        for (const SharedLogLineRef& line : batch.lines) {
            if (!enabled) {
                break;
            }
            const SharedLogChunkRef* chunks = batch.chunks.data() + line.first_chunk;
            const std::size_t total = ChunkBytes(chunks, line.chunk_count);
            const bool ok = censor ? WriteCensored(chunks, line.chunk_count, total)
                                   : WriteChunkRange(chunks, line.chunk_count, 0, total);
            if (!ok) {
                Disable();
                break;
            }
            const auto write_limit =
                Settings::values.extended_logging.GetValue() ? 1_GiB : 100_MiB;
            if (bytes_written > write_limit) {
                Disable();
                break;
            }
        }
    }

    void ThreadMain() {
        u64 last = 0;
        for (;;) {
            if (enabled) {
                for (;;) {
                    SharedLogBatch batch;
                    if (!ring->BeginBatch(last, batch)) {
                        break;
                    }
                    WriteBatch(batch);
                    last = batch.newest_sequence;
                    ring->ReleaseThrough(batch.slot_end);
                    if (!enabled) {
                        break;
                    }
                    if (stop_requested.load(std::memory_order_acquire) &&
                        last >= stop_boundary.load(std::memory_order_acquire)) {
                        break;
                    }
                }
            }
            if (stop_requested.load(std::memory_order_acquire) &&
                (!enabled || last >= stop_boundary.load(std::memory_order_acquire))) {
                break;
            }
            std::unique_lock lock{wake_mutex};
            const u64 seen = wake_generation;
            wake_cv.wait(lock, [this, seen, last] {
                return stop_requested.load(std::memory_order_acquire) ||
                       wake_generation != seen ||
                       (enabled && ring->NewestSequence() > last);
            });
        }
        running.store(false, std::memory_order_release);
    }

    std::filesystem::path file_path;
    SharedLogWriter* ring = nullptr;
    std::thread thread;
    std::atomic<bool> stop_requested{false};
    std::atomic<bool> running{false};
    std::atomic<u64> stop_boundary{0};
    std::mutex wake_mutex;
    std::condition_variable wake_cv;
    u64 wake_generation = 0;
    std::size_t bytes_written = 0;
    bool enabled = false;
    std::string username;
#ifdef _WIN32
    HANDLE handle = INVALID_HANDLE_VALUE;
#else
    int fd = -1;
#endif
};
#endif

struct RingBackend final : public Backend {
    void Write(const Entry& entry) noexcept override {
        if (capacity.load(std::memory_order_relaxed) == 0) {
            return;
        }
        if (!entry.filename) {
            TryAppendRingLine(mutex, capacity, lines, next_sequence, "", {});
            return;
        }
        const auto format = GetDirectFormatArgs(entry);
        TryAppendRingLine(mutex, capacity, lines, next_sequence, LogLineFormat,
                          fmt::make_format_args(format.time_seconds, format.time_fractional,
                                                format.class_name, format.level_name, entry.filename,
                                                entry.line_num, entry.function, entry.message));
    }
    void Flush() noexcept override {}

    std::atomic<std::size_t> capacity{};
    std::mutex mutex;
    std::deque<RingLine> lines;
    u64 next_sequence = 1;
};
#ifdef _WIN32
struct DebuggerBackend final : public Backend {
    explicit DebuggerBackend() noexcept = default;
    ~DebuggerBackend() noexcept override = default;
    void Write(const Entry& entry) noexcept override {
        if (::IsDebuggerPresent()) {
            ::OutputDebugStringW(UTF8ToUTF16W(FormatLogMessage(entry)).c_str());
        }
    }
    void Flush() noexcept override {}
};
#endif
#ifdef __ANDROID__
struct LogcatBackend : public Backend {
    explicit LogcatBackend() noexcept = default;
    ~LogcatBackend() noexcept override = default;
    void Write(const Entry& entry) noexcept override {
        android_LogPriority android_log_priority = [&]() {
            switch (entry.log_level) {
            case Level::Debug: return ANDROID_LOG_DEBUG;
            case Level::Info: return ANDROID_LOG_INFO;
            case Level::Warning: return ANDROID_LOG_WARN;
            case Level::Error: return ANDROID_LOG_ERROR;
            case Level::Critical: return ANDROID_LOG_FATAL;
            case Level::Count:
            case Level::Trace: return ANDROID_LOG_VERBOSE;
            }
        }();
        auto const df = GetDirectFormatArgs(entry);
        __android_log_print(android_log_priority, "YuzuNative", "%s %s:%u:%s: %s", df.class_name, entry.filename, entry.line_num, entry.function, entry.message);
    }
    void Flush() noexcept override {}
};
#endif

#ifndef __OPENORBIS__
std::filesystem::path SharedLogMetadataPath(const std::filesystem::path& log_dir) {
    return log_dir / "eglantine_log.shm";
}

std::string SharedLogObjectName(const std::filesystem::path& log_dir, u64 pid) {
#ifdef _WIN32
    (void)log_dir;
    return "Local\\EglantineLog_" + std::to_string(pid);
#elif defined(__ANDROID__)
    return Common::FS::PathToUTF8String(log_dir /
                                         ("eglantine_log_" + std::to_string(pid) + ".shm"));
#else
    (void)log_dir;
    return "/eglantine_log_" + std::to_string(pid);
#endif
}

u64 CurrentProcessId() {
#ifdef _WIN32
    return static_cast<u64>(GetCurrentProcessId());
#else
    return static_cast<u64>(getpid());
#endif
}

void CleanupStaleSharedLog(const std::filesystem::path& metadata_path, u64 current_pid) {
#ifndef _WIN32
    std::ifstream input{metadata_path, std::ios::binary};
    if (!input) {
        return;
    }
    std::string tag;
    std::string old_name;
    u64 old_pid = 0;
    u64 old_size = 0;
    if (!(input >> tag >> old_name >> old_pid >> old_size) || tag != "v1") {
        return;
    }
    if (old_name.empty() || old_name.front() != '/') {
        return;
    }
    bool alive = old_pid == current_pid;
    if (!alive && old_pid != 0) {
        if (kill(static_cast<pid_t>(old_pid), 0) == 0 || errno == EPERM) {
            alive = true;
        }
    }
    if (!alive) {
#ifdef __ANDROID__
        ::unlink(old_name.c_str());
#else
        shm_unlink(old_name.c_str());
#endif
    }
#else
    (void)metadata_path;
    (void)current_pid;
#endif
}

void WriteSharedLogMetadata(const std::filesystem::path& metadata_path, const SharedLogWriter& writer,
                            u64 pid) {
    if (!writer.IsShared()) {
        return;
    }
    std::ofstream output{metadata_path, std::ios::binary | std::ios::trunc};
    if (!output) {
        return;
    }
    output << "v1 " << writer.Name() << ' ' << pid << ' ' << SharedLogTotalSize << '\n';
}

void RemoveSharedLogMetadata(const std::filesystem::path& metadata_path,
                             const SharedLogWriter& writer) {
    if (!writer.IsShared()) {
        return;
    }
    std::ifstream input{metadata_path, std::ios::binary};
    if (!input) {
        return;
    }
    std::string tag;
    std::string name;
    u64 pid = 0;
    u64 size = 0;
    if (!(input >> tag >> name >> pid >> size) || tag != "v1" || name != writer.Name()) {
        return;
    }
    input.close();
    std::error_code ec;
    std::filesystem::remove(metadata_path, ec);
}
#endif

struct Impl {
    explicit Impl() noexcept : filter(Level::Trace) {}

    ~Impl() {
#ifndef __OPENORBIS__
        if (file_writer) {
            file_writer->Stop();
        }
        if (shared_log && shared_metadata_path) {
            RemoveSharedLogMetadata(*shared_metadata_path, *shared_log);
        }
#endif
    }

    template<typename F>
    void ForEachBackend(F&& lambda) noexcept {
        lambda(static_cast<Backend&>(color_console_backend));
        lambda(static_cast<Backend&>(ring_backend));
#ifndef __OPENORBIS__
        lambda(static_cast<Backend&>(shared_log_backend));
#endif
#ifdef _WIN32
        lambda(static_cast<Backend&>(debugger_backend));
#endif
#ifdef __ANDROID__
        lambda(static_cast<Backend&>(lc_backend));
#endif
    }

    void NotifyFileWriter() noexcept {
#ifndef __OPENORBIS__
        if (file_writer) {
            file_writer->Notify();
        }
#endif
    }

    Filter filter;
    ColorConsoleBackend color_console_backend{};
    RingBackend ring_backend{};
#ifndef __OPENORBIS__
    SharedLogBackend shared_log_backend{};
    std::optional<SharedLogWriter> shared_log;
    std::optional<std::filesystem::path> shared_metadata_path;
    std::optional<FileBackend> file_writer;
#endif
#ifdef _WIN32
    DebuggerBackend debugger_backend{};
#endif
#ifdef __ANDROID__
    LogcatBackend lc_backend{};
#endif
    std::chrono::steady_clock::time_point time_origin{std::chrono::steady_clock::now()};
};
}

void Filter::ParseFilterString(std::string_view filter_view) {
    auto clause_begin = filter_view.cbegin();
    while (clause_begin < filter_view.cend()) {
        auto clause_end = std::find(clause_begin, filter_view.cend(), ' ');
        if (clause_end != clause_begin) {
            ParseFilterRule(*this, clause_begin, clause_end);
        }
        if (clause_end != filter_view.cend()) {
            ++clause_end;
        }
        clause_begin = clause_end;
    }
}

static std::optional<Common::Log::Impl> logging_instance{};
static std::atomic<Common::Log::ExternalSink> external_sink{nullptr};

void SetExternalSink(ExternalSink sink) {
    external_sink.store(sink, std::memory_order_release);
}

void Initialize() {
    if (logging_instance) {
        LOG_WARNING(Log, "Reinitializing logging backend");
    } else {
        logging_instance.emplace();
        logging_instance->filter.ParseFilterString(Settings::values.log_filter.GetValue());
#ifndef __OPENORBIS__
        using namespace Common::FS;
        const auto& log_dir = GetEdenPath(EdenPath::LogDir);
        void(CreateDir(log_dir));
        const u64 pid = CurrentProcessId();
        const auto metadata_path = SharedLogMetadataPath(log_dir);
        CleanupStaleSharedLog(metadata_path, pid);
        logging_instance->shared_log.emplace();
        (void)logging_instance->shared_log->Create(SharedLogObjectName(log_dir, pid));
        logging_instance->shared_log_backend.writer = &*logging_instance->shared_log;
        logging_instance->shared_metadata_path = metadata_path;
        if (logging_instance->shared_log->IsShared()) {
            WriteSharedLogMetadata(metadata_path, *logging_instance->shared_log, pid);
        } else {
            std::error_code ec;
            std::filesystem::remove(metadata_path, ec);
        }
        logging_instance->file_writer.emplace(log_dir / LOG_FILE, *logging_instance->shared_log);
#endif
        InstallTerminateHandler();
    }
}

void Start() {
#ifndef __OPENORBIS__
    if (logging_instance && logging_instance->file_writer) {
        logging_instance->file_writer->Start();
    }
#endif
}

void Stop() {
    if (!logging_instance)
        return;
#ifndef __OPENORBIS__
    if (logging_instance->file_writer) {
        logging_instance->file_writer->Stop();
    }
#endif
    logging_instance->ForEachBackend([](Backend& backend) { backend.Flush(); });
}

void SetGlobalFilter(const Filter& filter) {
    if (logging_instance)
        logging_instance->filter = filter;
}

void SetColorConsoleBackendEnabled(bool enabled) {
    if (logging_instance)
        logging_instance->color_console_backend.enabled = enabled;
}

void SetRingCapacity(std::size_t capacity) {
    if (!logging_instance)
        return;
    auto& ring = logging_instance->ring_backend;
    std::scoped_lock lock{ring.mutex};
    ring.capacity.store(capacity, std::memory_order_relaxed);
    while (ring.lines.size() > capacity) {
        ring.lines.pop_front();
    }
}

std::size_t RingCapacity() {
    return logging_instance ? logging_instance->ring_backend.capacity.load(std::memory_order_relaxed)
                            : 0;
}

u64 RingNewestSequence() {
    if (!logging_instance)
        return 0;
    auto& ring = logging_instance->ring_backend;
    std::scoped_lock lock{ring.mutex};
    return ring.next_sequence - 1;
}

std::vector<RingLine> ReadRing(u64 after) {
    std::vector<RingLine> result;
    if (!logging_instance)
        return result;
    auto& ring = logging_instance->ring_backend;
    std::scoped_lock lock{ring.mutex};
    for (const RingLine& line : ring.lines) {
        if (line.sequence > after) {
            result.push_back(line);
        }
    }
    return result;
}

bool IsLevelEnabled(Class log_class, Level log_level) {
    return logging_instance && logging_instance->filter.CheckMessage(log_class, log_level);
}

void FmtLogMessageImpl(Class log_class, Level log_level, const char* filename, unsigned int line_num, const char* function, fmt::string_view format, const fmt::format_args& args) {
    if (logging_instance && logging_instance->filter.CheckMessage(log_class, log_level)) {
        auto const flush = ::Settings::values.log_flush_line.GetValue();
        char buffer[BUFSIZ];
        auto result = fmt::vformat_to_n(buffer, sizeof(buffer) - 1, format, args);
        Entry e{
            .message = nullptr,
            .message_len = 0,
            .timestamp = std::chrono::duration_cast<std::chrono::microseconds>(std::chrono::steady_clock::now() - logging_instance->time_origin),
            .log_class = log_class,
            .log_level = log_level,
            .filename = TrimSourcePath(filename),
            .function = function,
            .line_num = line_num,
        };
        const auto sink = external_sink.load(std::memory_order_acquire);
        if (result.size <= sizeof(buffer) - 1) {
            buffer[(std::min)(result.size, sizeof(buffer) - 1)] = '\0';
            e.message = buffer;
            e.message_len = (std::min)(result.size, sizeof(buffer) - 1);
            logging_instance->ForEachBackend([=](Backend& backend) {
                backend.Write(e);
                if (flush) backend.Flush();
            });
            logging_instance->NotifyFileWriter();
            if (sink) sink(GetLogClassName(log_class), log_level, {e.message, e.message_len});
        } else {
            std::string s = fmt::vformat(format, args);
            e.message = s.c_str();
            e.message_len = s.size();
            logging_instance->ForEachBackend([=](Backend& backend) {
                backend.Write(e);
                if (flush) backend.Flush();
            });
            logging_instance->NotifyFileWriter();
            if (sink) sink(GetLogClassName(log_class), log_level, s);
        }
    }
}
}
