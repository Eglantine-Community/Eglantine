/* fastrpc.h - the fastrpc resolute's functions (fastrpc.c): src/isa/hexagon/kmd.lisp's defhosts.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * The system calls Qualcomm's Hexagon FastRPC kernel drivers take (Linux mainline /dev/fastrpc-*
 * and Android downstream /dev/adsprpc-smd*, /dev/cdsprpc-smd) and no more: open, close, ioctl,
 * mmap/munmap, over an aligned 4 KiB block of bytes this file owns (the argument block). What the
 * ioctls are and what their structs hold is the description's (src/isa/hexagon/kmd.lisp). Off Linux
 * every open answers -ENOSYS and the description says so.
 */
#ifndef CTIL_FASTRPC_H
#define CTIL_FASTRPC_H

#if defined(__linux__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif

#include <stdint.h>

#include "ctilrt.h"

/* open PATH read-write, close-on-exec, verified as a char device: an fd (>= 0), or -errno */
int32_t CTIL_N(host_fastrpc_open)(const char *path);
void CTIL_N(host_fastrpc_close)(int32_t fd);
/* ioctl(FD, REQUEST, the argument block): 0, or -errno (EINTR and EAGAIN retried) */
int32_t CTIL_N(host_fastrpc_ioctl)(int32_t fd, uint64_t request);
/* the argument block (4 KiB): cleared, written, read little-endian at a byte offset */
void CTIL_N(host_fastrpc_arg_clear)(void);
void CTIL_N(host_fastrpc_arg_set32)(uint32_t off, uint32_t v);
void CTIL_N(host_fastrpc_arg_set64)(uint32_t off, uint64_t v);
uint32_t CTIL_N(host_fastrpc_arg_get32)(uint32_t off);
uint64_t CTIL_N(host_fastrpc_arg_get64)(uint32_t off);
/* the block's address plus OFF: a pointer an argument struct holds */
uint64_t CTIL_N(host_fastrpc_arg_addr)(uint32_t off);
/* copy N bytes from SRC into the argument block at OFF (bounds-checked) */
void CTIL_N(host_fastrpc_arg_put_bytes)(uint32_t off, const uint8_t *src, uint32_t n);
/* mmap(FD, OFFSET, SIZE) read-write shared: a 1-based map handle, 0 on failure (see _errno) */
uint32_t CTIL_N(host_fastrpc_map)(int32_t fd, uint64_t offset, uint64_t size);
void CTIL_N(host_fastrpc_unmap)(uint32_t map);
/* the CPU virtual address of map MAP plus OFF (for invoke args or init ELF pointers) */
uint64_t CTIL_N(host_fastrpc_map_addr)(uint32_t map, uint64_t off);
void CTIL_N(host_fastrpc_map_write32)(uint32_t map, uint64_t off, uint32_t v);
uint32_t CTIL_N(host_fastrpc_map_read32)(uint32_t map, uint64_t off);
void CTIL_N(host_fastrpc_map_put_bytes)(uint32_t map, uint64_t off, const uint8_t *src, uint32_t n);
/* the last failure's errno, and an errno's text printed (strerror) */
int32_t CTIL_N(host_fastrpc_errno)(void);
void CTIL_N(host_fastrpc_say_errno)(int32_t e);
/* CLOCK_MONOTONIC in nanoseconds */
uint64_t CTIL_N(host_fastrpc_now_ns)(void);

#endif
