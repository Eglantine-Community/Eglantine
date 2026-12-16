/* devioc.h - an ioctl request number in Linux's encoding as this OS's kernel takes it (unix.c's host_dev_ioctl).
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * The descriptions write every request in Linux's encoding (src/core/kmd.lisp's KMD-IOC, the uapi headers'
 * _IOC: asm-generic/ioctl.h): bits 0-7 the number, 8-15 the type, 16-29 the argument's size (14 bits), bit 30
 * _IOC_WRITE (the caller writes the argument, the kernel reads it), bit 31 _IOC_READ (the kernel writes it), neither
 * _IOC_NONE. The BSDs and macOS (sys/ioccom.h) keep the number and the type, and put the size's 13 bits at 16-28
 * (IOCPARM_MASK 0x1fff), IOC_VOID at bit 29 (no argument), IOC_OUT at bit 30 (the kernel writes it) and IOC_IN at
 * bit 31 (the caller writes it): the same directions on swapped bits, and none as IOC_VOID. So a request written
 * by the caller only, GEM_EXECBUFFER2's, is 40406469h on Linux and 80406469h on FreeBSD.
 *
 *   devioc_bsd(req, &out)    REQ in the BSDs' encoding: 0, or EINVAL when its size is over 8191 bytes (the BSDs
 *                            have no form for it: refused, never cut to 13 bits) or REQ is wider than 32 bits
 *   devioc_host(req, &out)   REQ as this OS takes it: Linux's as it is, the BSDs' and macOS's by devioc_bsd; 0, or
 *                            devioc_bsd's EINVAL, or ENOSYS on an OS whose encoding is neither (DEVIOC_OS names it)
 *   devioc_size(req)         REQ's argument size, Linux's 14 bits
 *
 * tests/core/devioc.lisp checks both on known requests against this OS's own macros (sys/ioctl.h). */
#ifndef CTIL_DEVIOC_H
#define CTIL_DEVIOC_H

#include <errno.h>
#include <stdint.h>

#define DEVIOC_BSD_SIZE_MAX 0x1fffu /* IOCPARM_MASK: the BSDs' largest argument */

#if defined(__linux__)
#define DEVIOC_OS "Linux"
#elif defined(__FreeBSD__)
#define DEVIOC_OS "FreeBSD"
#define DEVIOC_BSD 1
#elif defined(__DragonFly__)
#define DEVIOC_OS "DragonFly"
#define DEVIOC_BSD 1
#elif defined(__NetBSD__)
#define DEVIOC_OS "NetBSD"
#define DEVIOC_BSD 1
#elif defined(__OpenBSD__)
#define DEVIOC_OS "OpenBSD"
#define DEVIOC_BSD 1
#elif defined(__APPLE__)
#define DEVIOC_OS "macOS"
#define DEVIOC_BSD 1
#else
#define DEVIOC_OS "this OS"
#endif

static inline uint32_t devioc_size(uint64_t req) { return (uint32_t)(req >> 16) & 0x3fffu; }

static inline int devioc_bsd(uint64_t req, uint32_t *out)
{
	uint32_t dir = (uint32_t)(req >> 30) & 3u, size = devioc_size(req);
	if (req > 0xffffffffu || size > DEVIOC_BSD_SIZE_MAX)
		return EINVAL;
	*out = (uint32_t)(req & 0xffffu) | size << 16 | (dir == 0 ? 0x20000000u : 0) | (dir & 1u ? 0x80000000u : 0) |
	       (dir & 2u ? 0x40000000u : 0);
	return 0;
}

static inline int devioc_host(uint64_t req, unsigned long *out)
{
#if defined(__linux__)
	*out = (unsigned long)req;
	return 0;
#elif defined(DEVIOC_BSD)
	uint32_t b;
	int e = devioc_bsd(req, &b);
	if (e == 0)
		*out = b;
	return e;
#else
	(void)req;
	(void)out;
	return ENOSYS;
#endif
}

#endif
