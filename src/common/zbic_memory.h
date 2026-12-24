// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#define ZBIC_DST 0x10000000u
#define ZBIC_LITERALS 0x60000000u
#define ZBIC_SRC 0x80000000u
#define ZBIC_LIMIT 0x40000000u

static const uint8_t* zbic_src;
static uint32_t zbic_src_size;
static uint8_t* zbic_dst;
static uint32_t zbic_dst_size;
static uint8_t zbic_literals[0x20040];
static int zbic_fault;

static inline uint8_t* zbic_writable(uint32_t ea, uint32_t n) {
    if (ea >= ZBIC_LITERALS && (uint64_t)(ea - ZBIC_LITERALS) + n <= sizeof(zbic_literals)) {
        return zbic_literals + (ea - ZBIC_LITERALS);
    }
    if (ea >= ZBIC_DST && (uint64_t)(ea - ZBIC_DST) + n <= zbic_dst_size) {
        return zbic_dst + (ea - ZBIC_DST);
    }
    return NULL;
}

static inline const uint8_t* zbic_readable(uint32_t ea, uint32_t n) {
    if (ea >= ZBIC_SRC && (uint64_t)(ea - ZBIC_SRC) + n <= zbic_src_size) {
        return zbic_src + (ea - ZBIC_SRC);
    }
    return zbic_writable(ea, n);
}

static inline uint64_t zbic_read(uint32_t ea, uint32_t n) {
    const uint8_t* p = zbic_readable(ea, n);
    uint64_t value = 0;
    uint32_t i;
    for (i = 0; i < n; i++) {
        const uint8_t* byte = p ? p + i : zbic_readable(ea + i, 1);
        value = value << 8 | (byte ? *byte : 0);
    }
    return value;
}

static inline void zbic_write(uint32_t ea, uint32_t n, uint64_t value) {
    uint8_t* p = zbic_writable(ea, n);
    uint32_t i;
    if (!p) {
        zbic_fault = 1;
        return;
    }
    for (i = 0; i < n; i++) {
        p[i] = (uint8_t)(value >> (8 * (n - 1 - i)));
    }
}

static inline uint8_t xspe_zbic_host_mem_read8(uint32_t ea) {
    return (uint8_t)zbic_read(ea, 1);
}

static inline uint16_t xspe_zbic_host_mem_read16(uint32_t ea) {
    return (uint16_t)zbic_read(ea, 2);
}

static inline uint32_t xspe_zbic_host_mem_read32(uint32_t ea) {
    return (uint32_t)zbic_read(ea, 4);
}

static inline uint64_t xspe_zbic_host_mem_read64(uint32_t ea) {
    return zbic_read(ea, 8);
}

static inline void xspe_zbic_host_mem_write8(uint32_t ea, uint8_t value) {
    zbic_write(ea, 1, value);
}

static inline void xspe_zbic_host_mem_write16(uint32_t ea, uint16_t value) {
    zbic_write(ea, 2, value);
}

static inline void xspe_zbic_host_mem_write32(uint32_t ea, uint32_t value) {
    zbic_write(ea, 4, value);
}

static inline void xspe_zbic_host_mem_write64(uint32_t ea, uint64_t value) {
    zbic_write(ea, 8, value);
}

static inline void xspe_zbic_host_mem_move(uint32_t dst, uint32_t src, uint32_t size) {
    uint8_t* to = zbic_writable(dst, size);
    const uint8_t* from = zbic_readable(src, size);
    if (!to || !from) {
        zbic_fault = 1;
        return;
    }
    memmove(to, from, size);
}

static inline uint8_t xspe_zbic_host_wmem_read8(uint64_t ea) {
    (void)ea;
    zbic_fault = 1;
    return 0;
}

static inline void xspe_zbic_host_wmem_write8(uint64_t ea, uint8_t value) {
    (void)ea;
    (void)value;
    zbic_fault = 1;
}

static inline uint16_t xspe_zbic_host_wmem_read16(uint64_t ea) {
    (void)ea;
    zbic_fault = 1;
    return 0;
}

static inline void xspe_zbic_host_wmem_write16(uint64_t ea, uint16_t value) {
    (void)ea;
    (void)value;
    zbic_fault = 1;
}

static inline uint32_t xspe_zbic_host_wmem_read32(uint64_t ea) {
    (void)ea;
    zbic_fault = 1;
    return 0;
}

static inline void xspe_zbic_host_wmem_write32(uint64_t ea, uint32_t value) {
    (void)ea;
    (void)value;
    zbic_fault = 1;
}

static inline uint64_t xspe_zbic_host_wmem_read64(uint64_t ea) {
    (void)ea;
    zbic_fault = 1;
    return 0;
}

static inline void xspe_zbic_host_wmem_write64(uint64_t ea, uint64_t value) {
    (void)ea;
    (void)value;
    zbic_fault = 1;
}

static inline uint32_t xspe_zbic_host_code_commit_kern(const uint8_t* code, uint32_t size) {
    (void)code;
    (void)size;
    return 0xFFFFFFFFu;
}

static inline uint32_t xspe_zbic_host_code_epoch_kern(void) {
    return 0;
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

int32_t xspe_zbic_decompress(uint32_t src, uint32_t src_size, uint32_t dst, uint32_t dst_size);

int xspe_zbic_run(uint8_t* dst, size_t dst_size, const uint8_t* src, size_t src_size) {
    int32_t written;
    if (dst_size > ZBIC_LIMIT || src_size > ZBIC_LIMIT) {
        return -1;
    }
    zbic_src = src;
    zbic_src_size = (uint32_t)src_size;
    zbic_dst = dst;
    zbic_dst_size = (uint32_t)dst_size;
    zbic_fault = 0;
    written =
        xspe_zbic_decompress(ZBIC_SRC, (uint32_t)src_size, ZBIC_DST, (uint32_t)dst_size);
    return written < 0 || zbic_fault ? -1 : written;
}
