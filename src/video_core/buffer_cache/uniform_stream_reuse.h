// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <concepts>
#include <cstddef>
#include <cstdlib>
#include <cstring>
#include <span>
#include <type_traits>

#if defined(ARCHITECTURE_x86_64)
#include <emmintrin.h>
#endif

#include "common/common_types.h"
#include "video_core/buffer_cache/buffer_bytes_equal.h"
#include "video_core/nx2_draw_stats.h"

namespace VideoCommon {

struct DeferredStreamUniform {
    u64 device_addr;
    u32 size;
    u16 entry_index;
    u8 stage;
    u8 slot;
};

template <class R>
concept StreamUniformReusable = requires(R& runtime, u32 size) {
    typename R::StreamUniformRef;
    requires std::is_trivially_copyable_v<typename R::StreamUniformRef>;
    { runtime.LastStreamUniformRef() } -> std::same_as<typename R::StreamUniformRef>;
    runtime.RebindStreamUniform(runtime.LastStreamUniformRef(), size);
    { runtime.CurrentTick() } -> std::convertible_to<u64>;
};

inline const bool g_uniform_stream_reuse_enabled = [] {
    const char* const value = std::getenv("EDEN_NX2_UBOREUSE");
    return value == nullptr || value[0] != '0';
}();

[[nodiscard]] inline bool UniformStreamReuseEnabled() noexcept {
    return g_uniform_stream_reuse_enabled;
}

[[nodiscard]] inline bool AdaptiveUniformStreamEnabled() noexcept {
    static constexpr bool enabled = true;
    return enabled;
}

template <class Ref>
class UniformStreamReuse {
public:
    static constexpr u32 MaxBytes = 32768;
    static constexpr size_t NumStages = 5;
    static constexpr size_t NumSlots = 18;

    struct Slot {
        Ref ref{};
        u64 tick{};
        u32 size{};
        u32 misses{};
        u32 cooldown{};
        std::array<u8, MaxBytes> bytes{};
    };

    void Reset() noexcept {
        for (auto& stage : slots) {
            for (Slot& slot : stage) {
                slot.size = 0;
                slot.tick = 0;
                slot.misses = 0;
                slot.cooldown = 0;
            }
        }
        for (Slot& slot : compute_slots) {
            slot.size = 0;
            slot.tick = 0;
        }
    }

    std::array<std::array<Slot, NumSlots>, NumStages> slots{};
    std::array<Slot, NumSlots> compute_slots{};
    std::array<u8, MaxBytes> scratch{};
};

template <class Ref>
[[nodiscard]] inline UniformStreamReuse<Ref>& UniformStreamReuseState() noexcept {
    static UniformStreamReuse<Ref> state;
    return state;
}

template <class Runtime>
inline void ResetUniformStreamReuse() noexcept {
    if constexpr (StreamUniformReusable<Runtime>) {
        UniformStreamReuseState<typename Runtime::StreamUniformRef>().Reset();
    }
}

namespace uniform_reuse_detail {

template <class DeviceMemory>
[[nodiscard]] inline const u8* DirectUniformPointer(DeviceMemory& device_memory, u64 device_addr,
                                                    u32 size) {
    if constexpr (requires { device_memory.template GetPointer<u8>(device_addr); }) {
        constexpr u64 PageSize = 0x1000ULL;
        const u64 page_off = device_addr & (PageSize - 1);
        if (page_off + size <= PageSize) [[likely]] {
            return device_memory.template GetPointer<u8>(device_addr);
        }
        if (const u8* const p0 = device_memory.template GetPointer<u8>(device_addr)) {
            const u64 first_chunk = PageSize - page_off;
            if (size - first_chunk <= PageSize &&
                device_memory.template GetPointer<u8>(device_addr + first_chunk) ==
                    p0 + first_chunk) [[likely]] {
                return p0;
            }
        }
    }
    if constexpr (requires { device_memory.GetSpan(device_addr, size); }) {
        return device_memory.GetSpan(device_addr, size);
    }
    return nullptr;
}

[[nodiscard]] inline bool SmallBytesEqual(const u8* a, const u8* b, u32 size) noexcept {
    if (size >= 8) {
        u64 x0, y0;
        std::memcpy(&x0, a, sizeof(u64));
        std::memcpy(&y0, b, sizeof(u64));
        if (x0 != y0) {
            return false;
        }
    }
#if defined(ARCHITECTURE_x86_64)
    if (size <= 512) [[likely]] {
        if (size >= 32) [[likely]] {
            u32 off = 0;
            while (off + 32 < size) {
                const __m128i va0 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(a + off));
                const __m128i vb0 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(b + off));
                const __m128i va1 =
                    _mm_loadu_si128(reinterpret_cast<const __m128i*>(a + off + 16));
                const __m128i vb1 =
                    _mm_loadu_si128(reinterpret_cast<const __m128i*>(b + off + 16));
                const __m128i eq =
                    _mm_and_si128(_mm_cmpeq_epi8(va0, vb0), _mm_cmpeq_epi8(va1, vb1));
                if (_mm_movemask_epi8(eq) != 0xFFFF) {
                    return false;
                }
                off += 32;
            }
            const __m128i va0 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(a + size - 32));
            const __m128i vb0 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(b + size - 32));
            const __m128i va1 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(a + size - 16));
            const __m128i vb1 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(b + size - 16));
            const __m128i eq = _mm_and_si128(_mm_cmpeq_epi8(va0, vb0), _mm_cmpeq_epi8(va1, vb1));
            return _mm_movemask_epi8(eq) == 0xFFFF;
        }
        if (size >= 16) [[likely]] {
            const __m128i va0 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(a));
            const __m128i vb0 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(b));
            const __m128i va1 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(a + size - 16));
            const __m128i vb1 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(b + size - 16));
            const __m128i eq = _mm_and_si128(_mm_cmpeq_epi8(va0, vb0), _mm_cmpeq_epi8(va1, vb1));
            return _mm_movemask_epi8(eq) == 0xFFFF;
        }
        if (size >= 8) {
            u64 x1, y1;
            std::memcpy(&x1, a + size - 8, sizeof(u64));
            std::memcpy(&y1, b + size - 8, sizeof(u64));
            return x1 == y1;
        }
        for (u32 i = 0; i < size; ++i) {
            if (a[i] != b[i]) {
                return false;
            }
        }
        return true;
    }
#endif
    return std::memcmp(a, b, size) == 0;
}

inline void SmallBytesCopy(u8* dst, const u8* src, u32 size) noexcept {
#if defined(ARCHITECTURE_x86_64)
    if (size <= 512) [[likely]] {
        if (size >= 32) [[likely]] {
            u32 off = 0;
            while (off + 32 < size) {
                const __m128i v0 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(src + off));
                const __m128i v1 =
                    _mm_loadu_si128(reinterpret_cast<const __m128i*>(src + off + 16));
                _mm_storeu_si128(reinterpret_cast<__m128i*>(dst + off), v0);
                _mm_storeu_si128(reinterpret_cast<__m128i*>(dst + off + 16), v1);
                off += 32;
            }
            const __m128i v0 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(src + size - 32));
            const __m128i v1 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(src + size - 16));
            _mm_storeu_si128(reinterpret_cast<__m128i*>(dst + size - 32), v0);
            _mm_storeu_si128(reinterpret_cast<__m128i*>(dst + size - 16), v1);
            return;
        }
        if (size >= 16) [[likely]] {
            const __m128i v0 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(src));
            const __m128i v1 = _mm_loadu_si128(reinterpret_cast<const __m128i*>(src + size - 16));
            _mm_storeu_si128(reinterpret_cast<__m128i*>(dst), v0);
            _mm_storeu_si128(reinterpret_cast<__m128i*>(dst + size - 16), v1);
            return;
        }
        if (size >= 8) {
            u64 a, b;
            std::memcpy(&a, src, 8);
            std::memcpy(&b, src + size - 8, 8);
            std::memcpy(dst, &a, 8);
            std::memcpy(dst + size - 8, &b, 8);
            return;
        }
        if (size >= 4) {
            u32 a, b;
            std::memcpy(&a, src, 4);
            std::memcpy(&b, src + size - 4, 4);
            std::memcpy(dst, &a, 4);
            std::memcpy(dst + size - 4, &b, 4);
            return;
        }
        for (u32 i = 0; i < size; ++i) {
            dst[i] = src[i];
        }
        return;
    }
#endif
    std::memcpy(dst, src, size);
}

template <class Runtime>
[[nodiscard]] inline bool StreamUniformSlotAlive(const Runtime& runtime,
                                                 const typename Runtime::StreamUniformRef& ref,
                                                 u64 slot_tick) noexcept {
    if constexpr (requires { runtime.IsStreamUniformAlive(ref); }) {
        return runtime.IsStreamUniformAlive(ref) || slot_tick == runtime.CurrentTick();
    } else {
        return slot_tick == runtime.CurrentTick();
    }
}

}

using uniform_reuse_detail::SmallBytesCopy;
using uniform_reuse_detail::SmallBytesEqual;
using uniform_reuse_detail::StreamUniformSlotAlive;

template <class Runtime, class DeviceMemory>
[[nodiscard]] bool BindSmallUniformReusing(Runtime& runtime, DeviceMemory& device_memory,
                                           size_t stage, u32 index, u32 binding_index,
                                           u64 device_addr, u32 size) {
    using Reuse = UniformStreamReuse<typename Runtime::StreamUniformRef>;
    if (size == 0 || size > Reuse::MaxBytes || stage >= Reuse::NumStages ||
        index >= Reuse::NumSlots) {
        return false;
    }
    Reuse& reuse = UniformStreamReuseState<typename Runtime::StreamUniformRef>();
    typename Reuse::Slot& slot = reuse.slots[stage][index];
    const bool adaptive = AdaptiveUniformStreamEnabled();
    if (adaptive && slot.cooldown != 0) {
        --slot.cooldown;
        const std::span<u8> span = runtime.BindMappedUniformBuffer(stage, binding_index, size);
        if (const u8* const data = uniform_reuse_detail::DirectUniformPointer(device_memory,
                                                                              device_addr, size)) {
            SmallBytesCopy(span.data(), data, size);
        } else {
            device_memory.ReadBlockUnsafe(device_addr, span.data(), size);
        }
        return true;
    }
    u8* const scratch = reuse.scratch.data();
    const u8* source = uniform_reuse_detail::DirectUniformPointer(device_memory, device_addr, size);
    const bool direct = source != nullptr;
    if (!direct) {
        device_memory.ReadBlockUnsafe(device_addr, scratch, size);
        source = scratch;
    }

    const bool same_bytes =
        slot.size == size && SmallBytesEqual(slot.bytes.data(), source, size);
    const bool same_tick = same_bytes && StreamUniformSlotAlive(runtime, slot.ref, slot.tick);
    if (VideoCommon::Nx2DrawStats::Enabled()) [[unlikely]] {
        VideoCommon::Nx2DrawStats::Note(VideoCommon::Nx2DrawStats::Site::UniformSmallBinds,
                                        same_tick);
        if (same_bytes && !same_tick) {
            VideoCommon::Nx2DrawStats::Note(VideoCommon::Nx2DrawStats::Site::UniformTickMiss,
                                            false);
        }
    }
    if (same_tick) {
        slot.misses = 0;
        runtime.RebindStreamUniform(slot.ref, size);
        return true;
    }
    if (adaptive && !same_bytes && ++slot.misses == 2) {
        slot.misses = 0;
        slot.cooldown = 32;
        slot.size = 0;
        const std::span<u8> span = runtime.BindMappedUniformBuffer(stage, binding_index, size);
        SmallBytesCopy(span.data(), source, size);
        return true;
    }
    if (same_bytes) {
        slot.misses = 0;
    }
    if (direct && !same_bytes) {
        slot.size = size;
        SmallBytesCopy(slot.bytes.data(), source, size);
    }
    const std::span<u8> span = runtime.BindMappedUniformBuffer(stage, binding_index, size);
    SmallBytesCopy(span.data(), direct ? slot.bytes.data() : scratch, size);
    slot.ref = runtime.LastStreamUniformRef();
    slot.tick = runtime.CurrentTick();
    if (!direct && !same_bytes) {
        slot.size = size;
        SmallBytesCopy(slot.bytes.data(), scratch, size);
    }
    return true;
}

template <class Runtime, class DeviceMemory>
[[nodiscard]] bool BindSmallComputeUniformReusing(Runtime& runtime, DeviceMemory& device_memory,
                                                  u32 index, u32 binding_index, u64 device_addr,
                                                  u32 size) {
    using Reuse = UniformStreamReuse<typename Runtime::StreamUniformRef>;
    if (size == 0 || size > Reuse::MaxBytes || index >= Reuse::NumSlots) {
        return false;
    }
    Reuse& reuse = UniformStreamReuseState<typename Runtime::StreamUniformRef>();
    typename Reuse::Slot& slot = reuse.compute_slots[index];
    u8* const scratch = reuse.scratch.data();
    device_memory.ReadBlockUnsafe(device_addr, scratch, size);

    const bool same_bytes =
        slot.size == size && SmallBytesEqual(slot.bytes.data(), scratch, size);
    if (same_bytes && StreamUniformSlotAlive(runtime, slot.ref, slot.tick)) {
        runtime.RebindStreamUniform(slot.ref, size);
        return true;
    }
    const std::span<u8> span = runtime.BindMappedUniformBuffer(0, binding_index, size);
    SmallBytesCopy(span.data(), scratch, size);
    slot.ref = runtime.LastStreamUniformRef();
    slot.tick = runtime.CurrentTick();
    if (!same_bytes) {
        slot.size = size;
        SmallBytesCopy(slot.bytes.data(), scratch, size);
    }
    return true;
}

}
