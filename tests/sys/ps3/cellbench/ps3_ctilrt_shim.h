/* ps3_ctilrt_shim.h - Minimal freestanding header allowing ctil --emit C99 runtime
 * dispatcher code (cell_rt_gen.c) to compile cleanly with ppu-gcc -std=c99 -O2 on PS3.
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#ifndef PS3_CTILRT_SHIM_H
#define PS3_CTILRT_SHIM_H

#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>

/* Suppress pulling host POSIX unix.h when compiling pure static-subset C99 on PS3. */
#define CTIL_UNIX_H 1

/* Non-hanging trap handler (longjmps back to ps3_main.c error path). */
extern void cb_ctil_trap(const char *what, const char *where) __attribute__((noreturn));
static inline void kit_trap(const char *what, const char *where) {
    cb_ctil_trap(what, where);
}

/* Unused interpreter host stubs (keeps -Wall clean when linking without unix.c) */
static inline void kit_host_mem_get(uint8_t *dst, uint32_t ea, uint32_t n) { (void)dst; (void)ea; (void)n; }
static inline void kit_host_mem_put(const uint8_t *src, uint32_t ea, uint32_t n) { (void)src; (void)ea; (void)n; }
static inline uint8_t kit_host_mem_read8(uint32_t ea) { (void)ea; return 0u; }
static inline void kit_host_mem_write8(uint32_t ea, uint8_t v) { (void)ea; (void)v; }
static inline uint64_t kit_host_mem_read64(uint32_t ea) { (void)ea; return 0ull; }

#endif
