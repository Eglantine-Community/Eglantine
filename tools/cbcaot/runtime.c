/* runtime.c - the C side of a C bitcode program's ahead-of-time runtime (tools/cbcaot/runtime.lisp).
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * The object cbcaot wrote (src/rec/aot.lisp) holds the image's words, a descriptor of it, the blocks, a
 * 32-bit word per code word naming the block that starts there, a thunk per exported function and the
 * image's home, a page-aligned block of .bss where its exported objects have their names. Here the words
 * are put at their base (the native memory mode: an address of the bitcode is the host's) in one memory
 * mapped there and over the home, so the host and the bitcode read and write the same bytes, before main (a
 * fork's child gets a copy of its own, fork_prepare);
 * a block is found and run (a function (state, membase), membase 0 as the wide space's base is), each host
 * thread gets a slot (a state of runtime.lisp's), and a thunk's call runs its function there.
 *
 * A host may be given the address of a function of the image (a kit hands its recompiler the steps its blocks
 * call) and call it: load writes `call [rip+slot]` (x86-64) or `b stub` (AArch64) over the first word of each
 * function the object lists (cbc_aot_fns: one whose address the code or the data holds), in pages it maps after
 * the image, the slot or stub holding cbc_aot_enter and the function's descriptor; the code's pages are then
 * executable and no longer writable. The address stays the bitcode's own, so the host and the bitcode compare, store and call the same
 * value; an instruction is read from the object's copy of the words, never from there. */
#define _GNU_SOURCE /* memfd_create */
#include <errno.h>
#include <inttypes.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
#include "runtime.h"
#if defined(__ANDROID__) && __ANDROID_API__ < 30
/* bionic declares memfd_create from API 30 on (an app of a lower API level, tools/dist/dist.sh's 28); the kernel's
 * call is Linux 3.17's */
#include <linux/memfd.h>
#include <sys/syscall.h>
static int memfd_create(const char *name, unsigned int flags) { return (int)syscall(__NR_memfd_create, name, flags); }
#endif

#ifdef CBCAOT_EXEC
/* The runtime of an executable that cbcaot writes (cbcaot --exec, src/rec/elfexe.lisp): this file is linked once,
 * when cbcaot is built, into cbcaot_exe, which has no object. cbcaot copies cbcaot_exe into each executable,
 * adds the object's sections, and writes their addresses here: the table is cbc_aot_link of the symbol table,
 * in .data, its first word the magic that cbcaot checks. Before that the magic is all that is set, and load
 * says that this file is not an executable of cbcaot's */
struct cbc_aot_link_table {
	uint64_t magic; /* "CBCLINK1" */
	const uint8_t *image;
	const uint64_t *desc;
	const uint32_t *table;
	const uint8_t *text;
	uint8_t *home;
	const uint64_t *fns;
};
__attribute__((used, section(".data"))) struct cbc_aot_link_table cbc_aot_link = {0x314B4E494C434243ull};
#define cbc_aot_image (cbc_aot_link.image)
#define cbc_aot_desc (cbc_aot_link.desc)
#define cbc_aot_table (cbc_aot_link.table)
#define cbc_aot_text (cbc_aot_link.text)
#define cbc_aot_home (cbc_aot_link.home)
#define cbc_aot_fns (cbc_aot_link.fns)
#else
/* the object's (aot.lisp, aot-run) */
extern const uint8_t cbc_aot_image[];
extern const uint64_t cbc_aot_desc[8]; /* base, entry, words, code words, zeroed bytes, TLS size, init, init size */
extern const uint32_t cbc_aot_table[];
extern const uint8_t cbc_aot_text[];
extern uint8_t cbc_aot_home[]; /* the image's words and zeroed bytes in whole pages, page-aligned */
/* their number, then each descriptor: the function's address, its signature (the host table's letters) and
 * its name, each ended by a zero, the whole to a multiple of 8 (aot.lisp, aot-fns) */
extern const uint64_t cbc_aot_fns[];
#endif

/* runtime.lisp's entry for a thunk */
uint64_t CTIL_N(aot_call)(uint32_t slot, uint64_t pc, uint64_t sig, uint64_t regs, uint64_t fault);

#define CBC_AOT_THREADS 256u /* runtime.lisp's +aot-threads+ */
#define CBC_AOT_SIGNAL_SLOT (CBC_AOT_THREADS - 1) /* the state of a signal's handler (signal_run) */

/* the end of a call into the image (runtime.lisp's aot_call): FAULT 1 a run that ended otherwise than by the
 * function's return (said), 2 + 256 * status the program's own end (exit or _Exit below the call) */
static void call_end(uint64_t fault)
{
	if (fault >= 2)
		exit((int)((fault >> 8) & 0xff));
	if (fault)
		exit(3);
}

static void signal_run(uint64_t pc, int sig);
/* the unix resolute's (unix.c): the runner of a signal's handler that is a function of the image */
extern void (*CTIL_N(cbc_signal_hook))(uint64_t pc, int sig);

static pthread_once_t load_once = PTHREAD_ONCE_INIT;
static int32_t load_status = -1;
static int image_fd = -1; /* the image's memory, kept for a fork's child (fork_child) */

uint64_t cbc_aot_call(const uint8_t *desc, const uint64_t *regs);

/* the way in from a host's call of a function's address: the call [rip+slot] that load wrote there pushed
 * the word's address + 6, which tells the slot, whose second word is the descriptor; then as a thunk
 * (aot.lisp, aot-thunk): rdi to r9 and xmm0 to xmm7 saved below rsp, cbc_aot_call, r0 in rax and xmm0. The
 * pop leaves the host's return address on top, rsp 8 past a multiple of 16, as at any function's start */
__attribute__((visibility("hidden"))) void cbc_aot_enter(void);
#if defined(__x86_64__)
__asm__(".text\n"
	".p2align 4\n"
	".globl cbc_aot_enter\n"
	".hidden cbc_aot_enter\n"
	".type cbc_aot_enter, @function\n"
	"cbc_aot_enter:\n"
	"	pop %r11\n"
	"	movslq -4(%r11), %rax\n"
	"	mov 8(%r11,%rax), %rax\n"
	"	sub $120, %rsp\n"
	"	mov %rdi, 0(%rsp)\n"
	"	mov %rsi, 8(%rsp)\n"
	"	mov %rdx, 16(%rsp)\n"
	"	mov %rcx, 24(%rsp)\n"
	"	mov %r8, 32(%rsp)\n"
	"	mov %r9, 40(%rsp)\n"
	"	movsd %xmm0, 48(%rsp)\n"
	"	movsd %xmm1, 56(%rsp)\n"
	"	movsd %xmm2, 64(%rsp)\n"
	"	movsd %xmm3, 72(%rsp)\n"
	"	movsd %xmm4, 80(%rsp)\n"
	"	movsd %xmm5, 88(%rsp)\n"
	"	movsd %xmm6, 96(%rsp)\n"
	"	movsd %xmm7, 104(%rsp)\n"
	"	mov %rax, %rdi\n"
	"	mov %rsp, %rsi\n"
	"	call cbc_aot_call@PLT\n"
	"	movq %rax, %xmm0\n"
	"	add $120, %rsp\n"
	"	ret\n"
	".size cbc_aot_enter, .-cbc_aot_enter\n");
#define WAY_BYTES 16u /* a slot: cbc_aot_enter, the descriptor */
#elif defined(__aarch64__)
/* AArch64: the `b stub` that load wrote over the function's first word went to its stub (ways_in), whose adr left
 * the stub's address in x17, its descriptor at x17 + 24; then as a thunk (aota64.lisp, aot-thunk): x0 to x5
 * and d0 to d7 saved below sp, cbc_aot_call, r0 in x0 and d0. x30 is still the host's return address */
__asm__(".text\n"
	".p2align 4\n"
	".globl cbc_aot_enter\n"
	".hidden cbc_aot_enter\n"
	".type cbc_aot_enter, %function\n"
	"cbc_aot_enter:\n"
	"	stp x29, x30, [sp, #-128]!\n"
	"	mov x29, sp\n"
	"	stp x0, x1, [sp, #16]\n"
	"	stp x2, x3, [sp, #32]\n"
	"	stp x4, x5, [sp, #48]\n"
	"	stp d0, d1, [sp, #64]\n"
	"	stp d2, d3, [sp, #80]\n"
	"	stp d4, d5, [sp, #96]\n"
	"	stp d6, d7, [sp, #112]\n"
	"	ldr x0, [x17, #24]\n"
	"	add x1, sp, #16\n"
	"	bl cbc_aot_call\n"
	"	fmov d0, x0\n"
	"	ldp x29, x30, [sp], #128\n"
	"	ret\n"
	".size cbc_aot_enter, .-cbc_aot_enter\n");
#define WAY_BYTES 32u /* a stub: adr x17, .; ldr x16, [x17, #16]; br x16; nop; cbc_aot_enter; the descriptor */
#else
#error "cbcaot's runtime has a way in for x86-64 and AArch64 only (tools/xcc/README.md, N2)"
#endif

/* the descriptor after D (cbc_aot_fns) */
static const uint8_t *desc_next(const uint8_t *d)
{
	size_t n = 8 + strlen((const char *)d + 8) + 1;

	n += strlen((const char *)d + n) + 1;
	return d + ((n + 7) & ~(size_t)7);
}

/* the ways in (the comment at the top), in pages at AFTER, past the image's memory at BASE -> 0, or -1
 * after saying why */
static int ways_in(uint64_t base, uint64_t after, int noreplace)
{
	uint64_t n = cbc_aot_fns[0], code = 8 * cbc_aot_desc[3], room = (WAY_BYTES * n + 4095) & ~(uint64_t)4095, i;
	uint64_t pages = (code + 4095) & ~(uint64_t)4095; /* to the data's page (cbcaot checks the image's flags) */
	const uint8_t *d = (const uint8_t *)&cbc_aot_fns[1];
	void *want = (void *)(uintptr_t)after, *m;
	uint64_t *slot;

	if (n == 0)
		return 0;
	m = mmap(want, (size_t)room, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON | noreplace, -1, 0);
	if (m != want) {
		fprintf(stderr, "cbcaot: the slots of %" PRIu64 " functions a host may call, 0x%" PRIx64 " bytes, do "
			"not map at 0x%" PRIx64 ", after the image: %s\n", n, room, after,
			m == MAP_FAILED ? strerror(errno) : "the host gave another address");
		if (m != MAP_FAILED)
			munmap(m, (size_t)room);
		return -1;
	}
	slot = m;
	for (i = 0; i < n; i++, d = desc_next(d)) {
		uint64_t pc;
		int64_t disp;
		uint8_t *at;

		memcpy(&pc, d, 8);
#if defined(__x86_64__)
		disp = (int64_t)((uint64_t)(uintptr_t)&slot[2 * i] - (pc + 6));
		if (pc < base || pc - base >= code || (pc & 7) != 0 || disp != (int32_t)disp) {
#else
		disp = (int64_t)((uint64_t)(uintptr_t)&slot[4 * i] - pc);
		if (pc < base || pc - base >= code || (pc & 7) != 0 || disp >= (1 << 27) || disp < -(1 << 27)) {
#endif
			fprintf(stderr, "cbcaot: the function %s at 0x%" PRIx64 " is no word of the code from 0x%" PRIx64
				" to 0x%" PRIx64 " within %s of its way in at %p\n", (const char *)d + 8 +
				strlen((const char *)d + 8) + 1, pc, base, base + code,
				WAY_BYTES == 16 ? "2 GiB" : "128 MiB", (void *)&slot[WAY_BYTES / 8 * i]);
			return -1;
		}
		at = (uint8_t *)(uintptr_t)pc;
#if defined(__x86_64__)
		{
			int32_t d32 = (int32_t)disp;

			slot[2 * i] = (uint64_t)(uintptr_t)cbc_aot_enter;
			slot[2 * i + 1] = (uint64_t)(uintptr_t)d;
			/* call [rip+disp32]: 6 bytes, inside the function's own first word of 8, so never over the next
			 * function; the blocks and the interpreter never read it (the comment at the top) */
			at[0] = 0xFF;
			at[1] = 0x15;
			memcpy(at + 2, &d32, 4);
		}
#else
		{
			/* the stub: adr x17, .; ldr x16, [x17, #16]; br x16; nop; then its two words. Over the function's
			 * first word, b to it: 4 bytes of the 8, as on x86-64 */
			uint32_t stub[4] = {0x10000011u, 0xF9400A30u, 0xD61F0200u, 0xD503201Fu};
			uint32_t b = 0x14000000u | ((uint32_t)(disp >> 2) & 0x03FFFFFFu);

			memcpy(&slot[4 * i], stub, 16);
			slot[4 * i + 2] = (uint64_t)(uintptr_t)cbc_aot_enter;
			slot[4 * i + 3] = (uint64_t)(uintptr_t)d;
			memcpy(at, &b, 4);
		}
#endif
	}
#if defined(__aarch64__)
	/* the stubs and the words written over are code: the instruction cache must see them */
	__builtin___clear_cache((char *)m, (char *)m + WAY_BYTES * n);
	__builtin___clear_cache((char *)(uintptr_t)base, (char *)(uintptr_t)(base + code));
#endif
	/* x86-64's slots are data, AArch64's stubs code */
	if (mprotect(m, (size_t)room, WAY_BYTES == 16 ? PROT_READ : PROT_READ | PROT_EXEC) != 0) {
		fprintf(stderr, "cbcaot: the ways in at %p, 0x%" PRIx64 " bytes, do not become read-only: %s\n", m, room,
			strerror(errno));
		return -1;
	}
	if (mprotect((void *)(uintptr_t)base, (size_t)pages, PROT_READ | PROT_EXEC) != 0) {
		fprintf(stderr, "cbcaot: the image's code at 0x%" PRIx64 ", 0x%" PRIx64 " bytes, does not become "
			"executable: %s\n", base, pages, strerror(errno));
		return -1;
	}
	return 0;
}

/* the image's memory, made executable where a host may call into it (load) */
static int image_memfd(void)
{
	int fd;

#if defined(MFD_EXEC)
	/* the code's pages become executable when a host may call into them (ways_in); a kernel older than
	 * MFD_EXEC refuses the flag with EINVAL and makes every memfd executable */
	if (cbc_aot_fns[0] != 0) {
		fd = memfd_create("cbcaot-image", MFD_CLOEXEC | MFD_EXEC);
		if (fd < 0 && errno == EINVAL)
			fd = memfd_create("cbcaot-image", MFD_CLOEXEC);
		return fd;
	}
#endif
	return memfd_create("cbcaot-image", MFD_CLOEXEC);
}

static void fork_prepare(void);
static void fork_parent(void);
static void fork_child(void);

static void load(void)
{
	uint64_t base, words, bss, page = 4096, size;
	void *want, *m, *h;
	int flags = MAP_SHARED, fd;

#ifdef CBCAOT_EXEC
	if (cbc_aot_desc == NULL) {
		fprintf(stderr, "cbcaot: this is cbcaot's runtime with no program: cbcaot --exec copies it into an "
			"executable with one\n");
		return;
	}
#endif
	base = cbc_aot_desc[0], words = cbc_aot_desc[2], bss = cbc_aot_desc[4];
	size = (8 * words + bss + page - 1) & ~(page - 1);
	want = (void *)(uintptr_t)base;

#if defined(MAP_FIXED_NOREPLACE)
	flags |= MAP_FIXED_NOREPLACE;
#elif defined(MAP_EXCL)
	flags |= MAP_FIXED | MAP_EXCL;
#endif
	fd = image_memfd();
	if (fd < 0 || ftruncate(fd, (off_t)size) != 0) {
		fprintf(stderr, "cbcaot: the image's memory of 0x%" PRIx64 " bytes: %s\n", size, strerror(errno));
		if (fd >= 0)
			close(fd);
		return;
	}
	m = mmap(want, (size_t)size, PROT_READ | PROT_WRITE, flags, fd, 0);
	if (m != want) {
		fprintf(stderr, "cbcaot: the image's 0x%" PRIx64 " bytes at its base 0x%" PRIx64 " do not map there: %s\n",
			size, base, m == MAP_FAILED ? strerror(errno) : "the host gave another address");
		if (m != MAP_FAILED)
			munmap(m, (size_t)size);
		close(fd);
		return;
	}
	/* the same pages over the home, where the host's names for the image's objects are */
	h = mmap(cbc_aot_home, (size_t)size, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_FIXED, fd, 0);
	image_fd = fd;
	if (h != (void *)cbc_aot_home) {
		fprintf(stderr, "cbcaot: the image's 0x%" PRIx64 " bytes over its home at %p do not map: %s\n", size,
			(void *)cbc_aot_home, h == MAP_FAILED ? strerror(errno) : "the host gave another address");
		return;
	}
	memcpy(m, cbc_aot_image, (size_t)(8 * words));
	if (ways_in(base, base + size, flags & ~MAP_SHARED) != 0)
		return;
	if (pthread_atfork(fork_prepare, fork_parent, fork_child) != 0) {
		fprintf(stderr, "cbcaot: no handler for a fork's child (pthread_atfork): a child would share the image's "
			"memory with its parent\n");
		return;
	}
	CTIL_N(cbc_signal_hook) = signal_run;
	load_status = 0;
}

/* A fork: the image's memory is one shared mapping, under the base and over the home, so a child and its parent
 * would write the same objects. While the program waits in fork, the parent copies the memory as it is into a
 * memory of its own (fork_prepare); the child maps that copy under both views, the code's pages executable again
 * as ways_in left them (fork_child), and the parent lets it go (fork_parent). The copy is the parent's and made
 * before fork returns: a child that copied for itself would read the memory while its parent went on writing it.
 * Only the pages the memory holds are copied (SEEK_DATA): the zeroed bytes no one wrote stay a hole, a program's
 * large static heap among them. When there is no copy, the child says why and ends, as running on would change
 * its parent's objects. */
static int fork_fd = -1;
static const char *fork_why;
static int fork_errno;

static void fork_prepare(void)
{
	uint64_t base = cbc_aot_desc[0], words = cbc_aot_desc[2], bss = cbc_aot_desc[4];
	uint64_t page = 4096, size = (8 * words + bss + page - 1) & ~(page - 1);
	const char *why = NULL;
	off_t at = 0, end;
	int fd;

	fork_fd = -1;
	fork_why = NULL;
	if (load_status != 0)
		return;
	fd = image_memfd();
	if (fd < 0 || ftruncate(fd, (off_t)size) != 0)
		why = "a memory for the image";
	while (!why && (uint64_t)at < size) {
		at = lseek(image_fd, at, SEEK_DATA);
		if (at < 0) {
			if (errno != ENXIO) /* ENXIO: no data past AT */
				why = "the image's written pages (SEEK_DATA)";
			break;
		}
		end = lseek(image_fd, at, SEEK_HOLE);
		if (end < 0) {
			why = "the image's written pages (SEEK_HOLE)";
			break;
		}
		if ((uint64_t)end > size)
			end = (off_t)size;
		while (!why && at < end) {
			ssize_t n = pwrite(fd, (const uint8_t *)(uintptr_t)base + at, (size_t)(end - at), at);

			if (n < 0 && errno == EINTR)
				continue;
			if (n <= 0)
				why = "the image's bytes copied";
			else
				at += n;
		}
	}
	if (why) {
		fork_why = why;
		fork_errno = errno;
		if (fd >= 0)
			close(fd);
		return;
	}
	fork_fd = fd;
}

static void fork_parent(void)
{
	if (fork_fd >= 0)
		close(fork_fd);
	fork_fd = -1;
}

static void fork_child(void)
{
	uint64_t base = cbc_aot_desc[0], words = cbc_aot_desc[2], bss = cbc_aot_desc[4];
	uint64_t page = 4096, size = (8 * words + bss + page - 1) & ~(page - 1);
	uint64_t code = (8 * cbc_aot_desc[3] + page - 1) & ~(page - 1);
	const char *why = fork_why;
	int e = fork_errno;

	if (load_status != 0)
		return;
	if (!why && mmap((void *)(uintptr_t)base, (size_t)size, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_FIXED, fork_fd,
			 0) != (void *)(uintptr_t)base)
		why = "the image's own memory at its base", e = errno;
	if (!why && mmap(cbc_aot_home, (size_t)size, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_FIXED, fork_fd, 0) !=
	    (void *)cbc_aot_home)
		why = "the image's own memory over its home", e = errno;
	if (!why && cbc_aot_fns[0] != 0 && mprotect((void *)(uintptr_t)base, (size_t)code, PROT_READ | PROT_EXEC) != 0)
		why = "the image's code executable again", e = errno;
	if (why) {
		fprintf(stderr, "cbcaot: a fork's child, pid %ld, gets no %s (%s): it would share the image's memory "
			"with its parent, and ends\n", (long)getpid(), why, strerror(e));
		_exit(127);
	}
	/* the child's own, for its own children */
	close(image_fd);
	image_fd = fork_fd;
	fork_fd = -1;
}

/* the image in place before main: the host may read one of its objects before it calls a function */
__attribute__((constructor)) static void load_early(void) { pthread_once(&load_once, load); }

int32_t CTIL_N(host_aot_load)(void)
{
	pthread_once(&load_once, load);
	return load_status;
}

uint64_t CTIL_N(host_aot_desc)(uint32_t i) { return i < 8 ? cbc_aot_desc[i] : 0; }

uint32_t CTIL_N(host_aot_block)(uint64_t pc)
{
	uint64_t at = pc - cbc_aot_desc[0];

	return pc >= cbc_aot_desc[0] && at / 8 < cbc_aot_desc[3] && (at & 7) == 0 ? cbc_aot_table[at / 8] : 0;
}

uint32_t CTIL_N(host_aot_run)(uint32_t off, void *cpu)
{
	uint32_t (*fn)(void *, uint8_t *);
	const uint8_t *p = cbc_aot_text + off;

	memcpy(&fn, &p, sizeof fn);
	return fn(cpu, NULL);
}

uint64_t CTIL_N(host_aot_word)(uint64_t pc)
{
	uint64_t at = pc - cbc_aot_desc[0], w;

	if (pc >= cbc_aot_desc[0] && at / 8 < cbc_aot_desc[3])
		memcpy(&w, cbc_aot_image + (at & ~(uint64_t)7), 8);
	else
		memcpy(&w, (const void *)(uintptr_t)pc, 8);
	return w;
}

uint64_t CTIL_N(host_aot_map)(uint64_t n)
{
	void *m = mmap(NULL, (size_t)n, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);

	return m == MAP_FAILED ? 0 : (uint64_t)(uintptr_t)m;
}

static uint32_t slots;
static __thread uint32_t slot_1; /* this thread's slot + 1, 0 before its first ask */

uint32_t CTIL_N(host_aot_slot)(void)
{
	if (slot_1 == 0) {
		uint32_t s = __atomic_fetch_add(&slots, 1u, __ATOMIC_RELAXED);

		if (s >= CBC_AOT_SIGNAL_SLOT) {
			fprintf(stderr, "cbcaot: host thread %" PRIu32 " runs bitcode: the runtime has states for %u\n", s + 1,
				CBC_AOT_SIGNAL_SLOT);
			return CBC_AOT_THREADS;
		}
		slot_1 = s + 1;
	}
	return slot_1 - 1;
}

/* a thunk's call, or cbc_aot_enter's: DESC the function's descriptor (cbc_aot_fns); REGS rdi to r9, then
 * xmm0 to xmm7, as the thunk saved them -> r0, which the thunk gives as rax and xmm0. A function whose
 * arguments the registers do not carry, or a run that ends otherwise than by the function's return, is said:
 * the process ends with status 3 */
uint64_t cbc_aot_call(const uint8_t *desc, const uint64_t *regs)
{
	const char *sig = (const char *)desc + 8, *c;
	uint64_t pc, r, fault = 0;
	uint32_t slot, ni = 0;

	memcpy(&pc, desc, 8);
	for (c = sig + 1; *c; c++)
		ni += *c == 'i';
	if (sig[0] == 0 || ni > 6) {
		fprintf(stderr, "cbcaot: the host called %s at 0x%" PRIx64 ", whose ", sig + strlen(sig) + 1, pc);
		if (sig[0] == 0)
			fprintf(stderr, "arguments or result have no letters in the host table (variable arguments, more "
				"than 8, or one that is no integer, pointer or floating value)\n");
		else
			fprintf(stderr, "signature %s passes the seventh of its %" PRIu32 " integer arguments on the "
				"stack, which no way in reads\n", sig, ni);
		exit(3);
	}
	if (CTIL_N(host_aot_load)() != 0)
		exit(2);
	slot = CTIL_N(host_aot_slot)();
	if (slot >= CBC_AOT_THREADS)
		exit(3);
	r = CTIL_N(aot_call)(slot, pc, (uint64_t)(uintptr_t)(desc + 8), (uint64_t)(uintptr_t)regs,
			     (uint64_t)(uintptr_t)&fault);
	call_end(fault);
	return r;
}

/* A signal's handler, a function of the image that the program gave the bitcode's sys signal (the unix
 * resolute's cbc_signal_hook, set at load): it runs on a state of its own, the last slot, with its own stack and
 * TLS block, as a thread would, while the state it came on waits where the signal found it. One handler at a
 * time: a signal that comes while one runs is said, and its handler does not run. A handler that ends the
 * program (exit, _exit) ends the process with its status */
static void signal_run(uint64_t pc, int sig)
{
	static const char letters[] = "v:i";
	static int busy;
	uint64_t regs[14] = {(uint64_t)sig}, fault = 0;

	if (__atomic_exchange_n(&busy, 1, __ATOMIC_ACQUIRE)) {
		static const char m[] = "cbcaot: a signal came while a handler ran: its handler does not run\n";

		(void)!write(2, m, sizeof m - 1);
		return;
	}
	(void)CTIL_N(aot_call)(CBC_AOT_SIGNAL_SLOT, pc, (uint64_t)(uintptr_t)letters, (uint64_t)(uintptr_t)regs,
			       (uint64_t)(uintptr_t)&fault);
	__atomic_store_n(&busy, 0, __ATOMIC_RELEASE);
	call_end(fault);
}
