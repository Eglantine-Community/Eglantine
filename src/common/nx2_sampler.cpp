// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "common/nx2_sampler.h"
#include "common/switches.h"

#ifdef _WIN32

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <set>
#include <string>
#include <thread>
#include <unordered_map>
#include <vector>

#include <fmt/format.h>

#include <windows.h>
#include <dbghelp.h>
#include <tlhelp32.h>

namespace Nx2Sampler {
namespace {

constexpr size_t MaxDepth = 40;
constexpr size_t MaxStalls = 4096;
constexpr size_t GuestWords = 34;
constexpr size_t GuestLinkWord = 30;
constexpr size_t GuestPcWord = 33;
constexpr long long StallsPerSecond = 250;

struct Sample {
    long long qpc;
    unsigned thread;
    unsigned depth;
    std::array<DWORD64, MaxDepth> frames;
};

struct Stall {
    unsigned thread;
    std::array<long long, 5> steps;
    CONTEXT context;
    std::array<DWORD64, GuestWords> guest;
    std::array<unsigned char, 16> code;
};

struct Beat {
    long long last;
    long long start;
    long long end;
};

std::atomic<bool> recording_presents{false};
std::atomic<size_t> present_count{0};
std::array<long long, 1 << 17> presents{};

struct Target {
    HANDLE handle;
    std::string name;
};

double EnvSeconds(const char* name, double fallback) {
    const char* text = Common::Switch::Find(name);
    return text != nullptr ? std::strtod(text, nullptr) : fallback;
}

std::vector<std::string> SplitNames(const char* text) {
    std::vector<std::string> names;
    std::string current;
    for (const char* c = text; *c != '\0'; ++c) {
        if (*c == ',') {
            names.push_back(current);
            current.clear();
        } else {
            current += *c;
        }
    }
    if (!current.empty()) {
        names.push_back(current);
    }
    return names;
}

bool Matches(const std::string& thread_name, const std::vector<std::string>& patterns) {
    for (const auto& pattern : patterns) {
        if (!pattern.empty() && pattern.back() == '*') {
            if (thread_name.compare(0, pattern.size() - 1, pattern, 0, pattern.size() - 1) == 0) {
                return true;
            }
        } else if (thread_name == pattern) {
            return true;
        }
    }
    return false;
}

std::vector<Target> FindThreads(const std::vector<std::string>& patterns) {
    using GetThreadDescriptionFn = HRESULT(WINAPI*)(HANDLE, PWSTR*);
    const auto get_description = reinterpret_cast<GetThreadDescriptionFn>(
        GetProcAddress(GetModuleHandleA("KernelBase.dll"), "GetThreadDescription"));
    std::vector<Target> targets;
    if (get_description == nullptr) {
        return targets;
    }
    const HANDLE snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0);
    if (snapshot == INVALID_HANDLE_VALUE) {
        return targets;
    }
    THREADENTRY32 entry{};
    entry.dwSize = sizeof(entry);
    const DWORD self = GetCurrentThreadId();
    for (BOOL ok = Thread32First(snapshot, &entry); ok; ok = Thread32Next(snapshot, &entry)) {
        if (entry.th32OwnerProcessID != GetCurrentProcessId() || entry.th32ThreadID == self) {
            continue;
        }
        const HANDLE handle = OpenThread(THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT |
                                             THREAD_QUERY_LIMITED_INFORMATION,
                                         FALSE, entry.th32ThreadID);
        if (handle == nullptr) {
            continue;
        }
        PWSTR wide{};
        std::string name;
        if (SUCCEEDED(get_description(handle, &wide)) && wide != nullptr) {
            char buffer[256]{};
            WideCharToMultiByte(CP_UTF8, 0, wide, -1, buffer, sizeof(buffer) - 1, nullptr, nullptr);
            name = buffer;
            LocalFree(wide);
        }
        if (Matches(name, patterns)) {
            targets.push_back({handle, name});
        } else {
            CloseHandle(handle);
        }
    }
    CloseHandle(snapshot);
    return targets;
}

#ifdef _MSC_VER
__declspec(noinline)
#endif
void WalkFrames(CONTEXT& context, std::array<DWORD64, MaxDepth>& frames, unsigned& depth) {
    while (depth < MaxDepth && context.Rip != 0) {
        frames[depth++] = context.Rip;
        DWORD64 image_base{};
        const PRUNTIME_FUNCTION function =
            RtlLookupFunctionEntry(context.Rip, &image_base, nullptr);
        if (function == nullptr) {
            if (depth != 1) {
                break;
            }
            context.Rip = *reinterpret_cast<const DWORD64*>(context.Rsp);
            context.Rsp += 8;
            continue;
        }
        PVOID handler_data{};
        DWORD64 establisher_frame{};
        RtlVirtualUnwind(UNW_FLAG_NHANDLER, image_base, context.Rip, function, &context,
                         &handler_data, &establisher_frame, nullptr);
    }
}

unsigned Walk(CONTEXT context, std::array<DWORD64, MaxDepth>& frames) {
    volatile unsigned walked = 0;
    unsigned depth = 0;
#ifdef _MSC_VER
    __try {
        WalkFrames(context, frames, depth);
        walked = depth;
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        walked = 1;
    }
#else
    WalkFrames(context, frames, depth);
    walked = depth;
#endif
    return walked;
}

long long Now() {
    LARGE_INTEGER now{};
    QueryPerformanceCounter(&now);
    return now.QuadPart;
}

HANDLE MakeTimer() {
    constexpr DWORD HighResolutionTimer = 0x2;
    return CreateWaitableTimerExW(nullptr, nullptr, HighResolutionTimer, TIMER_ALL_ACCESS);
}

void WaitOneMillisecond(HANDLE timer) {
    LARGE_INTEGER due{};
    due.QuadPart = -10000;
    if (timer != nullptr && SetWaitableTimer(timer, &due, 0, nullptr, nullptr, FALSE)) {
        WaitForSingleObject(timer, INFINITE);
    } else {
        Sleep(1);
    }
}

class Heartbeat {
public:
    explicit Heartbeat(long long limit_) : limit{limit_} {
        beats.reserve(MaxStalls);
        worker = std::thread{[this] { Run(); }};
    }

    ~Heartbeat() {
        Stop();
    }

    Heartbeat(const Heartbeat&) = delete;
    Heartbeat& operator=(const Heartbeat&) = delete;

    void Stop() {
        stop.store(true, std::memory_order_relaxed);
        if (worker.joinable()) {
            worker.join();
        }
    }

    const std::vector<Beat>& Late() const {
        return beats;
    }

    size_t Count() const {
        return count;
    }

private:
    void Run() {
        SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_TIME_CRITICAL);
        const HANDLE timer = MakeTimer();
        long long last = Now();
        while (!stop.load(std::memory_order_relaxed)) {
            WaitOneMillisecond(timer);
            const long long start = Now();
            MEMORY_BASIC_INFORMATION region{};
            VirtualQuery(&region, &region, sizeof(region));
            const long long end = Now();
            if (end - last > limit && beats.size() < beats.capacity()) {
                beats.push_back({last, start, end});
            }
            last = end;
            ++count;
        }
        if (timer != nullptr) {
            CloseHandle(timer);
        }
    }

    long long limit;
    size_t count{};
    std::vector<Beat> beats;
    std::atomic<bool> stop{false};
    std::thread worker;
};

void ReadStall(Stall& stall) {
    const HANDLE process = GetCurrentProcess();
    SIZE_T read{};
    ReadProcessMemory(process, reinterpret_cast<LPCVOID>(stall.context.R15), stall.guest.data(),
                      sizeof(stall.guest), &read);
    ReadProcessMemory(process, reinterpret_cast<LPCVOID>(stall.context.Rip), stall.code.data(),
                      sizeof(stall.code), &read);
}

struct Symbolizer {
    using SymInitializeFn = BOOL(WINAPI*)(HANDLE, PCSTR, BOOL);
    using SymSetOptionsFn = DWORD(WINAPI*)(DWORD);
    using SymFromAddrFn = BOOL(WINAPI*)(HANDLE, DWORD64, PDWORD64, PSYMBOL_INFO);

    Symbolizer() {
        const HMODULE dbghelp = LoadLibraryA("dbghelp.dll");
        if (dbghelp == nullptr) {
            return;
        }
        const auto set_options =
            reinterpret_cast<SymSetOptionsFn>(GetProcAddress(dbghelp, "SymSetOptions"));
        const auto initialize =
            reinterpret_cast<SymInitializeFn>(GetProcAddress(dbghelp, "SymInitialize"));
        from_address = reinterpret_cast<SymFromAddrFn>(GetProcAddress(dbghelp, "SymFromAddr"));
        if (set_options == nullptr || initialize == nullptr || from_address == nullptr) {
            from_address = nullptr;
            return;
        }
        set_options(SYMOPT_UNDNAME | SYMOPT_DEFERRED_LOADS);
        if (!initialize(GetCurrentProcess(), nullptr, TRUE)) {
            from_address = nullptr;
        }
    }

    const std::string& Name(DWORD64 address) {
        const auto [it, is_new] = cache.try_emplace(address);
        if (!is_new) {
            return it->second;
        }
        if (from_address != nullptr) {
            alignas(SYMBOL_INFO) char buffer[sizeof(SYMBOL_INFO) + 1024]{};
            auto* const symbol = reinterpret_cast<SYMBOL_INFO*>(buffer);
            symbol->SizeOfStruct = sizeof(SYMBOL_INFO);
            symbol->MaxNameLen = 1024;
            DWORD64 displacement{};
            if (from_address(GetCurrentProcess(), address, &displacement, symbol)) {
                it->second.assign(symbol->Name, std::min<size_t>(symbol->NameLen, 160));
                return it->second;
            }
        }
        HMODULE module{};
        if (GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                                   GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                               reinterpret_cast<LPCSTR>(address), &module)) {
            char path[MAX_PATH] = "?";
            GetModuleFileNameA(module, path, sizeof(path));
            const char* base = std::strrchr(path, '\\');
            it->second = std::string{base != nullptr ? base + 1 : path} + "!?";
        } else {
            it->second = "(jit)";
        }
        return it->second;
    }

    SymFromAddrFn from_address{};
    std::unordered_map<DWORD64, std::string> cache;
};

std::string Report(Symbolizer& symbolizer, const std::vector<Target>& targets,
                   const std::vector<Sample>& samples, const char* path) {
    std::string text;
    for (unsigned thread = 0; thread < targets.size(); ++thread) {
        std::map<std::string, unsigned> self;
        std::map<std::string, unsigned> inclusive;
        std::map<std::string, unsigned> self_caller;
        unsigned total = 0;
        for (const Sample& sample : samples) {
            if (sample.thread != thread || sample.depth == 0) {
                continue;
            }
            ++total;
            const std::string& top = symbolizer.Name(sample.frames[0]);
            ++self[top];
            if (sample.depth > 1) {
                ++self_caller[top + "  <-  " + symbolizer.Name(sample.frames[1])];
            }
            std::set<std::string> seen;
            for (unsigned i = 0; i < sample.depth; ++i) {
                const std::string& name = symbolizer.Name(sample.frames[i]);
                if (seen.insert(name).second) {
                    ++inclusive[name];
                }
            }
        }
        const auto print = [&](const char* title, const std::map<std::string, unsigned>& counts,
                               size_t limit) {
            std::vector<std::pair<unsigned, std::string>> sorted;
            for (const auto& [name, count] : counts) {
                sorted.emplace_back(count, name);
            }
            std::sort(sorted.rbegin(), sorted.rend());
            text += fmt::format("-- {}\n", title);
            for (size_t i = 0; i < (std::min)(limit, sorted.size()); ++i) {
                text += fmt::format("{:6} {:5.1f}% {}\n", sorted[i].first,
                                    100.0 * sorted[i].first / (std::max)(total, 1U),
                                    sorted[i].second.c_str());
            }
        };
        text += fmt::format("=== thread \"{}\": {} samples\n", targets[thread].name, total);
        print("self (where the thread is)", self, 60);
        std::map<DWORD64, unsigned> addresses;
        for (const Sample& sample : samples) {
            if (sample.thread == thread && sample.depth != 0) {
                ++addresses[sample.frames[0]];
            }
        }
        std::vector<std::pair<unsigned, DWORD64>> hot;
        for (const auto& [address, count] : addresses) {
            hot.emplace_back(count, address);
        }
        std::sort(hot.rbegin(), hot.rend());
        text += "-- self by instruction (module+offset)\n";
        for (size_t i = 0; i < (std::min<size_t>)(hot.size(), 60); ++i) {
            const DWORD64 address = hot[i].second;
            HMODULE module{};
            char module_path[MAX_PATH] = "?";
            DWORD64 offset = address;
            if (GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                                       GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                                   reinterpret_cast<LPCSTR>(address), &module)) {
                GetModuleFileNameA(module, module_path, sizeof(module_path));
                offset = address - reinterpret_cast<DWORD64>(module);
            }
            const char* base = std::strrchr(module_path, '\\');
            text += fmt::format("{:6} {}+{:#x} {}\n", hot[i].first,
                                base != nullptr ? base + 1 : module_path, offset,
                                symbolizer.Name(address));
        }
        print("self <- caller", self_caller, 50);
        print("inclusive (on the stack)", inclusive, 90);
        text += "\n";
    }
    if (std::FILE* const file = std::fopen(path, "w")) {
        std::fwrite(text.data(), 1, text.size(), file);
        std::fclose(file);
    }

    std::map<std::string, unsigned> folded;
    for (const Sample& sample : samples) {
        std::string line = targets[sample.thread].name;
        for (unsigned i = sample.depth; i-- > 0;) {
            line += ';';
            line += symbolizer.Name(sample.frames[i]);
        }
        ++folded[line];
    }
    if (std::FILE* const out = std::fopen((std::string{path} + ".folded").c_str(), "w")) {
        for (const auto& [line, count] : folded) {
            std::fprintf(out, "%s %u\n", line.c_str(), count);
        }
        std::fclose(out);
    }

    if (std::FILE* const out = std::fopen((std::string{path} + ".timeline").c_str(), "w")) {
        LARGE_INTEGER frequency{};
        QueryPerformanceFrequency(&frequency);
        std::fprintf(out, "F %lld\n", static_cast<long long>(frequency.QuadPart));
        const size_t count = (std::min)(present_count.load(), presents.size());
        for (size_t i = 0; i < count; ++i) {
            std::fprintf(out, "P %lld\n", presents[i]);
        }
        for (const Sample& sample : samples) {
            std::string stack;
            for (unsigned i = sample.depth; i-- > 0;) {
                stack += symbolizer.Name(sample.frames[i]);
                if (i != 0) {
                    stack += ';';
                }
            }
            std::fprintf(out, "S %lld\t%s\t%s\n", sample.qpc, targets[sample.thread].name.c_str(),
                         stack.c_str());
        }
        std::fclose(out);
    }
    return text;
}

void WriteStalls(Symbolizer& symbolizer, const std::vector<Target>& targets,
                 const std::vector<Stall>& stalls, const Heartbeat& heartbeat, long long frequency,
                 const std::string& path) {
    std::FILE* const out = std::fopen(path.c_str(), "w");
    if (out == nullptr) {
        return;
    }
    const auto us = [frequency](long long from, long long to) {
        return (to - from) * 1'000'000 / frequency;
    };
    std::fprintf(out, "F %lld\n", frequency);
    std::fprintf(out, "B %zu beats, %zu late\n", heartbeat.Count(), heartbeat.Late().size());
    for (const Beat& beat : heartbeat.Late()) {
        std::fprintf(out, "H %lld wait_us=%lld query_us=%lld\n", beat.last,
                     us(beat.last, beat.start), us(beat.start, beat.end));
    }
    for (const Stall& stall : stalls) {
        const auto& steps = stall.steps;
        const CONTEXT& c = stall.context;
        const std::string& where = symbolizer.Name(c.Rip);
        std::string line = fmt::format(
            "W {} {} suspend_us={} context_us={} walk_us={} resume_us={} rip={:#x} {}", steps[0],
            targets[stall.thread].name, us(steps[0], steps[1]), us(steps[1], steps[2]),
            us(steps[2], steps[3]), us(steps[3], steps[4]), c.Rip, where);
        if (where == "(jit)") {
            line += fmt::format(" guest_pc={:#x} guest_lr={:#x}", stall.guest[GuestPcWord],
                                stall.guest[GuestLinkWord]);
        }
        line += " code=";
        for (const unsigned char byte : stall.code) {
            line += fmt::format("{:02x}", byte);
        }
        line += fmt::format(" rax={:#x} rcx={:#x} rdx={:#x} rbx={:#x} rsp={:#x} rbp={:#x} "
                            "rsi={:#x} rdi={:#x} r8={:#x} r9={:#x} r10={:#x} r11={:#x} r12={:#x} "
                            "r13={:#x} r14={:#x} r15={:#x}",
                            c.Rax, c.Rcx, c.Rdx, c.Rbx, c.Rsp, c.Rbp, c.Rsi, c.Rdi, c.R8, c.R9,
                            c.R10, c.R11, c.R12, c.R13, c.R14, c.R15);
        std::fprintf(out, "%s\n", line.c_str());
    }
    std::fclose(out);
}

std::string SampleThreads(const std::vector<std::string>& patterns, double seconds,
                          const std::string& out) {
    const std::string completion_path = out + ".complete";
    std::remove(completion_path.c_str());
    const std::vector<Target> targets = FindThreads(patterns);
    std::fprintf(stderr, "nx2 sampler: %zu threads match, sampling %.0f s\n", targets.size(),
                 seconds);
    if (targets.empty()) {
        return "no thread matches";
    }
    std::vector<Sample> samples;
    samples.reserve(static_cast<size_t>(seconds * 1100.0) * targets.size() + 16);
    LARGE_INTEGER start_qpc{}, end_qpc{}, qpc_frequency{};
    QueryPerformanceFrequency(&qpc_frequency);
    QueryPerformanceCounter(&start_qpc);
    const HANDLE timer = MakeTimer();
    const long long stall_limit = qpc_frequency.QuadPart / StallsPerSecond;
    std::vector<Stall> stalls;
    stalls.reserve(MaxStalls);
    Heartbeat heartbeat{stall_limit};
    present_count.store(0);
    recording_presents.store(true);
    const auto deadline = std::chrono::steady_clock::now() + std::chrono::duration<double>(seconds);
    while (std::chrono::steady_clock::now() < deadline &&
           samples.size() + targets.size() <= samples.capacity()) {
        for (unsigned i = 0; i < targets.size(); ++i) {
            const HANDLE handle = targets[i].handle;
            std::array<long long, 5> steps{Now()};
            if (SuspendThread(handle) == static_cast<DWORD>(-1)) {
                continue;
            }
            steps[1] = Now();
            CONTEXT context{};
            context.ContextFlags = CONTEXT_FULL;
            const bool has_context = GetThreadContext(handle, &context) != FALSE;
            steps[2] = Now();
            if (has_context) {
                Sample& sample = samples.emplace_back();
                sample.qpc = steps[0];
                sample.thread = i;
                sample.depth = Walk(context, sample.frames);
            }
            steps[3] = Now();
            Stall* stall{};
            if (steps[3] - steps[0] > stall_limit && stalls.size() < stalls.capacity()) {
                stall = &stalls.emplace_back();
                stall->thread = i;
                stall->context = context;
                ReadStall(*stall);
                steps[3] = Now();
            }
            ResumeThread(handle);
            if (stall != nullptr) {
                steps[4] = Now();
                stall->steps = steps;
            }
        }
        WaitOneMillisecond(timer);
    }
    recording_presents.store(false);
    heartbeat.Stop();
    if (timer != nullptr) {
        CloseHandle(timer);
    }
    QueryPerformanceCounter(&end_qpc);
    Symbolizer symbolizer;
    std::string text = Report(symbolizer, targets, samples, out.c_str());
    WriteStalls(symbolizer, targets, stalls, heartbeat, qpc_frequency.QuadPart, out + ".stalls");
    if (std::FILE* complete = std::fopen(completion_path.c_str(), "w")) {
        std::fprintf(complete,
                     "{\"start_qpc\":%lld,\"end_qpc\":%lld,\"qpc_frequency\":%lld,"
                     "\"samples\":%zu,\"threads\":%zu}\n",
                     static_cast<long long>(start_qpc.QuadPart),
                     static_cast<long long>(end_qpc.QuadPart),
                     static_cast<long long>(qpc_frequency.QuadPart), samples.size(), targets.size());
        std::fclose(complete);
    }
    std::fprintf(stderr, "nx2 sampler: %zu samples written to %s\n", samples.size(), out.c_str());
    for (const auto& target : targets) {
        CloseHandle(target.handle);
    }
    return text;
}

}

std::string Sample(const char* names, double seconds, const std::string& out) {
    return SampleThreads(SplitNames(names), seconds, out);
}

bool Supported() {
    return true;
}

void NotePresent() {
    if (!recording_presents.load(std::memory_order_relaxed)) {
        return;
    }
    LARGE_INTEGER now{};
    QueryPerformanceCounter(&now);
    const size_t index = present_count.fetch_add(1, std::memory_order_relaxed);
    if (index < presents.size()) {
        presents[index] = now.QuadPart;
    }
}

void StartFromSwitches() {
    const char* names = Common::Switch::Get("EDEN_NX2_SAMPLE");
    if (names == nullptr || *names == '\0') {
        return;
    }
    const char* out = Common::Switch::Get("EDEN_NX2_SAMPLE_OUT");
    std::thread{[patterns = SplitNames(names), start = EnvSeconds("EDEN_NX2_SAMPLE_START", 60.0),
                 seconds = EnvSeconds("EDEN_NX2_SAMPLE_SECONDS", 30.0),
                 out = std::string{out != nullptr ? out : "nx2_samples.txt"}] {
        std::this_thread::sleep_for(std::chrono::duration<double>(start));
        SampleThreads(patterns, seconds, out);
    }}.detach();
}

}

#else

namespace Nx2Sampler {
void StartFromSwitches() {}
std::string Sample(const char*, double, const std::string&) {
    return "the sampler is Windows only";
}
void NotePresent() {}
bool Supported() {
    return false;
}
}

#endif
