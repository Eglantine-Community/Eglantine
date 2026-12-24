// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <stdint.h>
#include <string.h>

#define ZBIC_KERNEL_SLOTS 8
#define ZBIC_NO_KERNEL 0xFFFFFFFFu

#if defined(ZBIC_KERNEL_X86) && defined(__x86_64__) && (defined(__GNUC__) || defined(__clang__))
#include <cpuid.h>
#define ZBIC_KERNEL_ABI __attribute__((sysv_abi))
#define ZBIC_KERNELS 1
#elif defined(ZBIC_KERNEL_A64) && defined(__aarch64__) && !defined(_WIN32)
#define ZBIC_KERNEL_ABI
#define ZBIC_KERNELS 1
#endif

#ifdef ZBIC_KERNELS

#ifdef _WIN32
#include <windows.h>
#else
#include <sys/mman.h>
#endif

typedef void(ZBIC_KERNEL_ABI* zbic_kernel)(const uint8_t* src, uint8_t* dst, const uint8_t* aux,
                                           const uint8_t* table, uint64_t* state);

static zbic_kernel zbic_kernel_code[ZBIC_KERNEL_SLOTS];
static uint32_t zbic_kernel_count;

static inline void* zbic_executable(const uint8_t* code, uint32_t size) {
#ifdef _WIN32
    DWORD old;
    void* page = VirtualAlloc(NULL, size, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!page) {
        return NULL;
    }
    memcpy(page, code, size);
    if (!VirtualProtect(page, size, PAGE_EXECUTE_READ, &old) ||
        !FlushInstructionCache(GetCurrentProcess(), page, size)) {
        VirtualFree(page, 0, MEM_RELEASE);
        return NULL;
    }
    return page;
#else
    void* page = mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (page == MAP_FAILED) {
        return NULL;
    }
    memcpy(page, code, size);
    if (mprotect(page, size, PROT_READ | PROT_EXEC) != 0) {
        munmap(page, size);
        return NULL;
    }
    __builtin___clear_cache((char*)page, (char*)page + size);
    return page;
#endif
}

static inline uint32_t xspe_zbic_host_code_commit_kern(const uint8_t* code, uint32_t size) {
    void* page;
    if (zbic_kernel_count == ZBIC_KERNEL_SLOTS) {
        return ZBIC_NO_KERNEL;
    }
    page = zbic_executable(code, size);
    if (!page) {
        return ZBIC_NO_KERNEL;
    }
    memcpy(&zbic_kernel_code[zbic_kernel_count], &page, sizeof(page));
    return zbic_kernel_count++;
}

static inline uint32_t xspe_zbic_host_code_run_spans(uint32_t entry, uint32_t src, uint32_t src_size,
                                                     uint32_t dst, uint32_t dst_size, uint32_t aux,
                                                     uint32_t aux_size, const uint8_t* table,
                                                     uint64_t* state) {
    const uint8_t* from;
    const uint8_t* extra = NULL;
    uint8_t* to;
    if (entry >= zbic_kernel_count || src_size == 0 || dst_size == 0) {
        return 0;
    }
    from = zbic_readable(src, src_size);
    to = zbic_writable(dst, dst_size);
    if (aux_size != 0) {
        extra = zbic_readable(aux, aux_size);
        if (!extra) {
            return 0;
        }
    }
    if (!from || !to) {
        return 0;
    }
    zbic_kernel_code[entry](from, to, extra, table, state);
    return 1;
}

#else

static inline uint32_t xspe_zbic_host_code_commit_kern(const uint8_t* code, uint32_t size) {
    (void)code;
    (void)size;
    return ZBIC_NO_KERNEL;
}

static inline uint32_t xspe_zbic_host_code_run_spans(uint32_t entry, uint32_t src, uint32_t src_size,
                                                     uint32_t dst, uint32_t dst_size, uint32_t aux,
                                                     uint32_t aux_size, const uint8_t* table,
                                                     uint64_t* state) {
    (void)entry;
    (void)src;
    (void)src_size;
    (void)dst;
    (void)dst_size;
    (void)aux;
    (void)aux_size;
    (void)table;
    (void)state;
    return 0;
}

#endif

static inline uint32_t xspe_zbic_host_code_epoch_kern(void) {
    return 0;
}

#if defined(ZBIC_KERNELS) && defined(__x86_64__)

static inline uint32_t xspe_zbic_host_cpuid_ok(void) {
    return 1;
}

static inline uint32_t xspe_zbic_host_cpuid(uint32_t leaf, uint32_t sub, uint32_t reg) {
    uint32_t registers[4] = {0, 0, 0, 0};
    __cpuid_count(leaf, sub, registers[0], registers[1], registers[2], registers[3]);
    return registers[reg & 3];
}

static inline uint64_t xspe_zbic_host_xgetbv0(void) {
    uint32_t low;
    uint32_t high;
    __asm__ volatile("xgetbv" : "=a"(low), "=d"(high) : "c"(0));
    return (uint64_t)high << 32 | low;
}

#else

static inline uint32_t xspe_zbic_host_cpuid_ok(void) {
    return 0;
}

static inline uint32_t xspe_zbic_host_cpuid(uint32_t leaf, uint32_t sub, uint32_t reg) {
    (void)leaf;
    (void)sub;
    (void)reg;
    return 0;
}

static inline uint64_t xspe_zbic_host_xgetbv0(void) {
    return 0;
}

#endif
