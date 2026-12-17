/* hsa.c - the hsa resolute: an AMD GPU through ROCm's HSA runtime (hsa.h).
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * The runtime is libhsa-runtime64.so.1 opened with dlopen (CTIL_ENV("HSA_RUNTIME") names another), so a
 * binary builds against ROCm's headers alone and says why it cannot run where there is no runtime, no
 * /dev/kfd or no GPU agent. One GPU agent (the first), one queue of 64 packets with the runtime's
 * profiling on, one completion signal: a dispatch is written, rung and waited for before the next.
 *
 * Buffers in system memory come from the agent's kernel-argument region (system memory the GPU reads
 * and writes, as hsarun has always used); buffers in the GPU's own memory from its coarse-grained global
 * pool. A kernel takes three pointers, the harness ABI of src/isa/rdna/elf.lisp's files; its arguments
 * are written to one kernel-argument block that every dispatch reuses (each is waited for). */
#define _POSIX_C_SOURCE 200809L /* clock_gettime */
#include <dlfcn.h>
#include <errno.h>
#include <hsa/hsa.h>
#include <hsa/hsa_ext_amd.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#include "ctilrt.h"
#include "hsa.h"
#include "setting.h" /* --hsa-runtime: the platform's store */

#define KERNELS 256
#define BUFFERS 1024

/* the runtime's entries, looked up by name */
static struct {
	hsa_status_t (*init)(void);
	hsa_status_t (*shut_down)(void);
	hsa_status_t (*system_get_info)(hsa_system_info_t, void *);
	hsa_status_t (*status_string)(hsa_status_t, const char **);
	hsa_status_t (*iterate_agents)(hsa_status_t (*)(hsa_agent_t, void *), void *);
	hsa_status_t (*agent_get_info)(hsa_agent_t, hsa_agent_info_t, void *);
	hsa_status_t (*agent_iterate_regions)(hsa_agent_t, hsa_status_t (*)(hsa_region_t, void *), void *);
	hsa_status_t (*region_get_info)(hsa_region_t, hsa_region_info_t, void *);
	hsa_status_t (*memory_allocate)(hsa_region_t, size_t, void **);
	hsa_status_t (*memory_free)(void *);
	hsa_status_t (*memory_copy)(void *, const void *, size_t);
	hsa_status_t (*queue_create)(hsa_agent_t, uint32_t, hsa_queue_type32_t,
				     void (*)(hsa_status_t, hsa_queue_t *, void *), void *, uint32_t, uint32_t,
				     hsa_queue_t **);
	hsa_status_t (*queue_destroy)(hsa_queue_t *);
	uint64_t (*queue_add_write_index_relaxed)(const hsa_queue_t *, uint64_t);
	hsa_status_t (*signal_create)(hsa_signal_value_t, uint32_t, const hsa_agent_t *, hsa_signal_t *);
	hsa_status_t (*signal_destroy)(hsa_signal_t);
	void (*signal_store_relaxed)(hsa_signal_t, hsa_signal_value_t);
	void (*signal_store_screlease)(hsa_signal_t, hsa_signal_value_t);
	hsa_signal_value_t (*signal_wait_scacquire)(hsa_signal_t, hsa_signal_condition_t, hsa_signal_value_t,
						    uint64_t, hsa_wait_state_t);
	hsa_status_t (*code_object_reader_create_from_memory)(const void *, size_t, hsa_code_object_reader_t *);
	hsa_status_t (*code_object_reader_destroy)(hsa_code_object_reader_t);
	hsa_status_t (*executable_create_alt)(hsa_profile_t, hsa_default_float_rounding_mode_t, const char *,
					      hsa_executable_t *);
	hsa_status_t (*executable_load_agent_code_object)(hsa_executable_t, hsa_agent_t, hsa_code_object_reader_t,
							  const char *, hsa_loaded_code_object_t *);
	hsa_status_t (*executable_freeze)(hsa_executable_t, const char *);
	hsa_status_t (*executable_get_symbol_by_name)(hsa_executable_t, const char *, const hsa_agent_t *,
						      hsa_executable_symbol_t *);
	hsa_status_t (*executable_symbol_get_info)(hsa_executable_symbol_t, hsa_executable_symbol_info_t, void *);
	hsa_status_t (*executable_destroy)(hsa_executable_t);
	hsa_status_t (*profiling_set_profiler_enabled)(hsa_queue_t *, int);
	hsa_status_t (*profiling_get_dispatch_time)(hsa_agent_t, hsa_signal_t, hsa_amd_profiling_dispatch_time_t *);
	hsa_status_t (*agent_iterate_memory_pools)(hsa_agent_t, hsa_status_t (*)(hsa_amd_memory_pool_t, void *),
						   void *);
	hsa_status_t (*memory_pool_get_info)(hsa_amd_memory_pool_t, hsa_amd_memory_pool_info_t, void *);
	hsa_status_t (*memory_pool_allocate)(hsa_amd_memory_pool_t, size_t, uint32_t, void **);
	hsa_status_t (*memory_pool_free)(void *);
} hsa;

static struct {
	void *lib;
	int up;			/* host_hsa_open succeeded */
	char why[512];		/* why it did not */
	hsa_agent_t gpu;
	int have_gpu;
	uint32_t gfx;
	hsa_region_t kernarg;
	int have_kernarg;
	hsa_amd_memory_pool_t vram;
	int have_vram;
	hsa_queue_t *queue;
	hsa_signal_t done;
	uint64_t *args;		/* the kernel-argument block every dispatch writes */
	uint64_t ticks;		/* the system clock's ticks a second */
	uint64_t last_ns;
	struct {
		int used;
		hsa_code_object_reader_t reader;
		hsa_executable_t exe;
		uint64_t object;
		uint32_t kernarg_size, group_size, private_size;
	} k[KERNELS];
	struct {
		void *p;
		uint32_t bytes, place;
	} b[BUFFERS];
} g_hsa;

static const char *say(hsa_status_t s)
{
	const char *t = NULL;
	if (hsa.status_string && hsa.status_string(s, &t) == HSA_STATUS_SUCCESS && t)
		return t;
	return "an unknown status";
}

/* the call's failure on stderr with the runtime's words -> 0; 1 when it succeeded */
static int ok(hsa_status_t s, const char *call)
{
	if (s == HSA_STATUS_SUCCESS || s == HSA_STATUS_INFO_BREAK)
		return 1;
	fprintf(stderr, "hsa: %s: status 0x%x: %s\n", call, (unsigned)s, say(s));
	return 0;
}

static int load_runtime(const char *path)
{
	void *h = dlopen(path, RTLD_NOW | RTLD_LOCAL);
	if (!h) {
		snprintf(g_hsa.why, sizeof g_hsa.why, "no ROCm runtime: dlopen(%s): %s", path, dlerror());
		return 0;
	}
#define SYM(field, name)                                                                            \
	do {                                                                                        \
		*(void **)(&hsa.field) = dlsym(h, name);                                            \
		if (!hsa.field) {                                                                   \
			snprintf(g_hsa.why, sizeof g_hsa.why, "the ROCm runtime %s has no %s", path, name); \
			dlclose(h);                                                                 \
			return 0;                                                                   \
		}                                                                                   \
	} while (0)
	SYM(init, "hsa_init");
	SYM(shut_down, "hsa_shut_down");
	SYM(system_get_info, "hsa_system_get_info");
	SYM(status_string, "hsa_status_string");
	SYM(iterate_agents, "hsa_iterate_agents");
	SYM(agent_get_info, "hsa_agent_get_info");
	SYM(agent_iterate_regions, "hsa_agent_iterate_regions");
	SYM(region_get_info, "hsa_region_get_info");
	SYM(memory_allocate, "hsa_memory_allocate");
	SYM(memory_free, "hsa_memory_free");
	SYM(memory_copy, "hsa_memory_copy");
	SYM(queue_create, "hsa_queue_create");
	SYM(queue_destroy, "hsa_queue_destroy");
	SYM(queue_add_write_index_relaxed, "hsa_queue_add_write_index_relaxed");
	SYM(signal_create, "hsa_signal_create");
	SYM(signal_destroy, "hsa_signal_destroy");
	SYM(signal_store_relaxed, "hsa_signal_store_relaxed");
	SYM(signal_store_screlease, "hsa_signal_store_screlease");
	SYM(signal_wait_scacquire, "hsa_signal_wait_scacquire");
	SYM(code_object_reader_create_from_memory, "hsa_code_object_reader_create_from_memory");
	SYM(code_object_reader_destroy, "hsa_code_object_reader_destroy");
	SYM(executable_create_alt, "hsa_executable_create_alt");
	SYM(executable_load_agent_code_object, "hsa_executable_load_agent_code_object");
	SYM(executable_freeze, "hsa_executable_freeze");
	SYM(executable_get_symbol_by_name, "hsa_executable_get_symbol_by_name");
	SYM(executable_symbol_get_info, "hsa_executable_symbol_get_info");
	SYM(executable_destroy, "hsa_executable_destroy");
	SYM(profiling_set_profiler_enabled, "hsa_amd_profiling_set_profiler_enabled");
	SYM(profiling_get_dispatch_time, "hsa_amd_profiling_get_dispatch_time");
	SYM(agent_iterate_memory_pools, "hsa_amd_agent_iterate_memory_pools");
	SYM(memory_pool_get_info, "hsa_amd_memory_pool_get_info");
	SYM(memory_pool_allocate, "hsa_amd_memory_pool_allocate");
	SYM(memory_pool_free, "hsa_amd_memory_pool_free");
#undef SYM
	g_hsa.lib = h;
	return 1;
}

static hsa_status_t find_gpu(hsa_agent_t agent, void *data)
{
	hsa_device_type_t type;
	(void)data;
	if (!ok(hsa.agent_get_info(agent, HSA_AGENT_INFO_DEVICE, &type), "hsa_agent_get_info(DEVICE)"))
		return HSA_STATUS_ERROR;
	if (type != HSA_DEVICE_TYPE_GPU)
		return HSA_STATUS_SUCCESS;
	g_hsa.gpu = agent;
	g_hsa.have_gpu = 1;
	return HSA_STATUS_INFO_BREAK;
}

static hsa_status_t find_kernarg(hsa_region_t region, void *data)
{
	hsa_region_segment_t segment;
	uint32_t flags;
	(void)data;
	if (!ok(hsa.region_get_info(region, HSA_REGION_INFO_SEGMENT, &segment), "hsa_region_get_info(SEGMENT)"))
		return HSA_STATUS_ERROR;
	if (segment != HSA_REGION_SEGMENT_GLOBAL)
		return HSA_STATUS_SUCCESS;
	if (!ok(hsa.region_get_info(region, HSA_REGION_INFO_GLOBAL_FLAGS, &flags), "hsa_region_get_info(FLAGS)"))
		return HSA_STATUS_ERROR;
	if (!(flags & HSA_REGION_GLOBAL_FLAG_KERNARG))
		return HSA_STATUS_SUCCESS;
	g_hsa.kernarg = region;
	g_hsa.have_kernarg = 1;
	return HSA_STATUS_INFO_BREAK;
}

static hsa_status_t find_vram(hsa_amd_memory_pool_t pool, void *data)
{
	hsa_amd_segment_t segment;
	uint32_t flags;
	bool alloc;
	(void)data;
	if (!ok(hsa.memory_pool_get_info(pool, HSA_AMD_MEMORY_POOL_INFO_SEGMENT, &segment), "pool SEGMENT") ||
	    !ok(hsa.memory_pool_get_info(pool, HSA_AMD_MEMORY_POOL_INFO_GLOBAL_FLAGS, &flags), "pool FLAGS") ||
	    !ok(hsa.memory_pool_get_info(pool, HSA_AMD_MEMORY_POOL_INFO_RUNTIME_ALLOC_ALLOWED, &alloc), "pool ALLOC"))
		return HSA_STATUS_ERROR;
	if (segment != HSA_AMD_SEGMENT_GLOBAL || !(flags & HSA_AMD_MEMORY_POOL_GLOBAL_FLAG_COARSE_GRAINED) || !alloc)
		return HSA_STATUS_SUCCESS;
	g_hsa.vram = pool;
	g_hsa.have_vram = 1;
	return HSA_STATUS_INFO_BREAK;
}

static void queue_error(hsa_status_t s, hsa_queue_t *q, void *data)
{
	(void)q;
	(void)data;
	/* the queue cannot take another packet: no dispatch of this process can end any more */
	fprintf(stderr, "hsa: the queue stopped: status 0x%x: %s\n", (unsigned)s, say(s));
	_exit(2);
}

static int32_t open_fails(void)
{
	fprintf(stderr, "hsa: %s\n", g_hsa.why);
	return -1;
}

int32_t CTIL_N(host_hsa_open)(void)
{
	const char *runtime = CTIL_N(setting)("HSA_RUNTIME");
	hsa_status_t s;
	char name[64] = {0};
	if (g_hsa.up)
		return 0;
	if (!runtime || !*runtime)
		runtime = "libhsa-runtime64.so.1";
	if (!g_hsa.lib && !load_runtime(runtime))
		return open_fails();
	if (access("/dev/kfd", R_OK | W_OK) != 0) {
		snprintf(g_hsa.why, sizeof g_hsa.why, "/dev/kfd: %s", strerror(errno));
		return open_fails();
	}
	s = hsa.init();
	if (s != HSA_STATUS_SUCCESS) {
		snprintf(g_hsa.why, sizeof g_hsa.why, "hsa_init: status 0x%x: %s", (unsigned)s, say(s));
		return open_fails();
	}
	if (!ok(hsa.iterate_agents(find_gpu, NULL), "hsa_iterate_agents"))
		return -1;
	if (!g_hsa.have_gpu) {
		snprintf(g_hsa.why, sizeof g_hsa.why, "the HSA runtime %s has no GPU agent", runtime);
		hsa.shut_down();
		return open_fails();
	}
	if (!ok(hsa.agent_iterate_regions(g_hsa.gpu, find_kernarg, NULL), "hsa_agent_iterate_regions") ||
	    !ok(hsa.agent_iterate_memory_pools(g_hsa.gpu, find_vram, NULL), "hsa_amd_agent_iterate_memory_pools"))
		return -1;
	if (!g_hsa.have_kernarg) {
		snprintf(g_hsa.why, sizeof g_hsa.why, "the GPU agent has no kernel-argument region");
		hsa.shut_down();
		return open_fails();
	}
	if (!ok(hsa.agent_get_info(g_hsa.gpu, HSA_AGENT_INFO_NAME, name), "hsa_agent_get_info(NAME)") ||
	    !ok(hsa.system_get_info(HSA_SYSTEM_INFO_TIMESTAMP_FREQUENCY, &g_hsa.ticks), "TIMESTAMP_FREQUENCY") ||
	    !ok(hsa.queue_create(g_hsa.gpu, 64, HSA_QUEUE_TYPE_SINGLE, queue_error, NULL, UINT32_MAX, UINT32_MAX,
				 &g_hsa.queue), "hsa_queue_create") ||
	    !ok(hsa.profiling_set_profiler_enabled(g_hsa.queue, 1), "hsa_amd_profiling_set_profiler_enabled") ||
	    !ok(hsa.signal_create(1, 0, NULL, &g_hsa.done), "hsa_signal_create") ||
	    !ok(hsa.memory_allocate(g_hsa.kernarg, 64, (void **)&g_hsa.args), "hsa_memory_allocate(arguments)"))
		return -1;
	g_hsa.gfx = strncmp(name, "gfx", 3) == 0 ? (uint32_t)strtoul(name + 3, NULL, 16) : 0;
	if (!g_hsa.gfx) {
		fprintf(stderr, "hsa: the GPU agent's name '%s' is no gfx processor\n", name);
		return -1;
	}
	g_hsa.up = 1;
	return 0;
}

uint32_t CTIL_N(host_hsa_gfx)(void) { return g_hsa.up ? g_hsa.gfx : 0; }

const char *CTIL_N(hsa_why)(void) { return g_hsa.why; }

uint32_t CTIL_N(host_hsa_load)(uint8_t *bytes, uint32_t n)
{
	uint32_t i;
	hsa_status_t s;
	hsa_executable_symbol_t sym;
	if (!g_hsa.up) {
		fprintf(stderr, "hsa: a code object of %u bytes, and the runtime is not open\n", n);
		return 0;
	}
	for (i = 0; i < KERNELS && g_hsa.k[i].used; i++)
		;
	if (i == KERNELS) {
		fprintf(stderr, "hsa: a code object of %u bytes, and the %d kernels' places are taken\n", n, KERNELS);
		return 0;
	}
	if (!ok(hsa.code_object_reader_create_from_memory(bytes, n, &g_hsa.k[i].reader),
		"hsa_code_object_reader_create_from_memory"))
		return 0;
	if (!ok(hsa.executable_create_alt(HSA_PROFILE_FULL, HSA_DEFAULT_FLOAT_ROUNDING_MODE_DEFAULT, NULL,
					  &g_hsa.k[i].exe), "hsa_executable_create_alt")) {
		hsa.code_object_reader_destroy(g_hsa.k[i].reader);
		return 0;
	}
	s = hsa.executable_load_agent_code_object(g_hsa.k[i].exe, g_hsa.gpu, g_hsa.k[i].reader, NULL, NULL);
	if (ok(s, "hsa_executable_load_agent_code_object") && ok(hsa.executable_freeze(g_hsa.k[i].exe, NULL),
								 "hsa_executable_freeze")) {
		s = hsa.executable_get_symbol_by_name(g_hsa.k[i].exe, "xspe_main.kd", &g_hsa.gpu, &sym);
		if (ok(s, "hsa_executable_get_symbol_by_name(xspe_main.kd)") &&
		    ok(hsa.executable_symbol_get_info(sym, HSA_EXECUTABLE_SYMBOL_INFO_KERNEL_OBJECT, &g_hsa.k[i].object),
		       "KERNEL_OBJECT") &&
		    ok(hsa.executable_symbol_get_info(sym, HSA_EXECUTABLE_SYMBOL_INFO_KERNEL_KERNARG_SEGMENT_SIZE,
						      &g_hsa.k[i].kernarg_size), "KERNARG_SEGMENT_SIZE") &&
		    ok(hsa.executable_symbol_get_info(sym, HSA_EXECUTABLE_SYMBOL_INFO_KERNEL_GROUP_SEGMENT_SIZE,
						      &g_hsa.k[i].group_size), "GROUP_SEGMENT_SIZE") &&
		    ok(hsa.executable_symbol_get_info(sym, HSA_EXECUTABLE_SYMBOL_INFO_KERNEL_PRIVATE_SEGMENT_SIZE,
						      &g_hsa.k[i].private_size), "PRIVATE_SEGMENT_SIZE")) {
			if (g_hsa.k[i].kernarg_size <= 64) {
				g_hsa.k[i].used = 1;
				return i + 1;
			}
			fprintf(stderr, "hsa: xspe_main takes %u bytes of arguments, past the 64 of its block\n",
				g_hsa.k[i].kernarg_size);
		}
	}
	hsa.executable_destroy(g_hsa.k[i].exe);
	hsa.code_object_reader_destroy(g_hsa.k[i].reader);
	return 0;
}

void CTIL_N(host_hsa_unload)(uint32_t kernel)
{
	if (kernel < 1 || kernel > KERNELS || !g_hsa.k[kernel - 1].used) {
		fprintf(stderr, "hsa: unload of kernel %u, which is not loaded\n", kernel);
		return;
	}
	ok(hsa.executable_destroy(g_hsa.k[kernel - 1].exe), "hsa_executable_destroy");
	ok(hsa.code_object_reader_destroy(g_hsa.k[kernel - 1].reader), "hsa_code_object_reader_destroy");
	g_hsa.k[kernel - 1].used = 0;
}

uint32_t CTIL_N(host_hsa_alloc)(uint32_t bytes, uint32_t place)
{
	uint32_t i;
	void *p = NULL;
	if (!g_hsa.up || place > 1 || bytes == 0) {
		fprintf(stderr, "hsa: a buffer of %u bytes in place %u (0 system memory, 1 the GPU's)%s\n", bytes, place,
			g_hsa.up ? "" : ", and the runtime is not open");
		return 0;
	}
	if (place == 1 && !g_hsa.have_vram) {
		fprintf(stderr, "hsa: a buffer of %u bytes in the GPU's memory, and the agent has no such pool\n", bytes);
		return 0;
	}
	for (i = 0; i < BUFFERS && g_hsa.b[i].p; i++)
		;
	if (i == BUFFERS) {
		fprintf(stderr, "hsa: a buffer of %u bytes, and the %d buffers' places are taken\n", bytes, BUFFERS);
		return 0;
	}
	if (place == 0 ? !ok(hsa.memory_allocate(g_hsa.kernarg, bytes, &p), "hsa_memory_allocate")
		       : !ok(hsa.memory_pool_allocate(g_hsa.vram, bytes, 0, &p), "hsa_amd_memory_pool_allocate"))
		return 0;
	if (place == 0)
		memset(p, 0, bytes);
	g_hsa.b[i].p = p;
	g_hsa.b[i].bytes = bytes;
	g_hsa.b[i].place = place;
	return i + 1;
}

/* buffer BUF's entry, NULL (said, with WHAT) when there is none */
static void *buffer(uint32_t buf, const char *what)
{
	if (buf < 1 || buf > BUFFERS || !g_hsa.b[buf - 1].p) {
		fprintf(stderr, "hsa: %s of buffer %u, which is not allocated\n", what, buf);
		return NULL;
	}
	return g_hsa.b[buf - 1].p;
}

void CTIL_N(host_hsa_free)(uint32_t buf)
{
	void *p = buffer(buf, "free");
	if (!p)
		return;
	if (g_hsa.b[buf - 1].place == 0)
		ok(hsa.memory_free(p), "hsa_memory_free");
	else
		ok(hsa.memory_pool_free(p), "hsa_amd_memory_pool_free");
	g_hsa.b[buf - 1].p = NULL;
}

void *CTIL_N(hsa_pointer)(uint32_t buf)
{
	void *p = buffer(buf, "the address");
	if (p && g_hsa.b[buf - 1].place != 0) {
		fprintf(stderr, "hsa: the address of buffer %u, in the GPU's memory: only a copy reaches it\n", buf);
		return NULL;
	}
	return p;
}

/* word INDEX of system-memory buffer BUF, NULL (said) out of it */
static uint32_t *word(uint32_t buf, uint32_t index, const char *what)
{
	uint32_t *p = CTIL_N(hsa_pointer)(buf);
	if (!p)
		return NULL;
	if (index >= g_hsa.b[buf - 1].bytes / 4) {
		fprintf(stderr, "hsa: %s of word %u of buffer %u, past its %u words\n", what, index, buf,
			g_hsa.b[buf - 1].bytes / 4);
		return NULL;
	}
	return p + index;
}

uint32_t CTIL_N(host_hsa_read32)(uint32_t buf, uint32_t index)
{
	uint32_t *p = word(buf, index, "a read");
	return p ? *p : 0;
}

void CTIL_N(host_hsa_write32)(uint32_t buf, uint32_t index, uint32_t v)
{
	uint32_t *p = word(buf, index, "a write");
	if (p)
		*p = v;
}

int32_t CTIL_N(host_hsa_copy)(uint32_t dst, uint32_t src, uint32_t bytes)
{
	void *d = buffer(dst, "a copy to"), *s = buffer(src, "a copy from");
	if (!d || !s)
		return -1;
	if (bytes > g_hsa.b[dst - 1].bytes || bytes > g_hsa.b[src - 1].bytes) {
		fprintf(stderr, "hsa: a copy of %u bytes from buffer %u (%u bytes) to buffer %u (%u bytes)\n", bytes,
			src, g_hsa.b[src - 1].bytes, dst, g_hsa.b[dst - 1].bytes);
		return -1;
	}
	return ok(hsa.memory_copy(d, s, bytes), "hsa_memory_copy") ? 0 : -1;
}

int32_t CTIL_N(host_hsa_dispatch)(uint32_t kernel, uint32_t invocations, uint32_t workgroup, uint32_t b0,
				  uint32_t b1, uint32_t b2)
{
	const uint32_t bufs[3] = {b0, b1, b2};
	uint32_t i;
	uint64_t index;
	uint16_t header, setup;
	hsa_kernel_dispatch_packet_t *p;
	hsa_amd_profiling_dispatch_time_t t;
	struct timespec t0, t1;
	if (!g_hsa.up || kernel < 1 || kernel > KERNELS || !g_hsa.k[kernel - 1].used) {
		fprintf(stderr, "hsa: a dispatch of kernel %u, which is not loaded\n", kernel);
		return -1;
	}
	if (invocations == 0 || workgroup == 0 || workgroup > 1024) {
		fprintf(stderr, "hsa: a dispatch of %u invocations in workgroups of %u (1 to 1024)\n", invocations,
			workgroup);
		return -1;
	}
	for (i = 0; i < 3; i++) {
		const void *b = NULL;
		if (bufs[i] && !(b = buffer(bufs[i], "a dispatch's argument")))
			return -1;
		g_hsa.args[i] = (uint64_t)(uintptr_t)b;
	}
	hsa.signal_store_relaxed(g_hsa.done, 1);
	index = hsa.queue_add_write_index_relaxed(g_hsa.queue, 1);
	p = (hsa_kernel_dispatch_packet_t *)g_hsa.queue->base_address + (index & (g_hsa.queue->size - 1));
	memset((char *)p + 4, 0, sizeof *p - 4);
	setup = 1 << HSA_KERNEL_DISPATCH_PACKET_SETUP_DIMENSIONS;
	p->workgroup_size_x = (uint16_t)workgroup;
	p->workgroup_size_y = 1;
	p->workgroup_size_z = 1;
	p->grid_size_x = invocations;
	p->grid_size_y = 1;
	p->grid_size_z = 1;
	p->private_segment_size = g_hsa.k[kernel - 1].private_size;
	p->group_segment_size = g_hsa.k[kernel - 1].group_size;
	p->kernel_object = g_hsa.k[kernel - 1].object;
	p->kernarg_address = g_hsa.args;
	p->completion_signal = g_hsa.done;
	header = (uint16_t)((HSA_PACKET_TYPE_KERNEL_DISPATCH << HSA_PACKET_HEADER_TYPE) |
			    (HSA_FENCE_SCOPE_SYSTEM << HSA_PACKET_HEADER_SCACQUIRE_FENCE_SCOPE) |
			    (HSA_FENCE_SCOPE_SYSTEM << HSA_PACKET_HEADER_SCRELEASE_FENCE_SCOPE));
	/* the packet's first word last, so the packet processor never sees a half-written packet */
	__atomic_store_n((uint32_t *)(void *)p, (uint32_t)header | ((uint32_t)setup << 16), __ATOMIC_RELEASE);
	hsa.signal_store_screlease(g_hsa.queue->doorbell_signal, (hsa_signal_value_t)index);
	/* each wait at most a tenth of a second (the system clock's ticks), so a hang meets the bound */
	clock_gettime(CLOCK_MONOTONIC, &t0);
	while (hsa.signal_wait_scacquire(g_hsa.done, HSA_SIGNAL_CONDITION_LT, 1, g_hsa.ticks / 10,
					 HSA_WAIT_STATE_BLOCKED) >= 1) {
		clock_gettime(CLOCK_MONOTONIC, &t1);
		if (t1.tv_sec - t0.tv_sec > CTIL_HSA_WAIT_SECONDS) {
			fprintf(stderr, "hsa: the dispatch of %u invocations has not ended in %d s\n", invocations,
				CTIL_HSA_WAIT_SECONDS);
			return -1;
		}
	}
	if (!ok(hsa.profiling_get_dispatch_time(g_hsa.gpu, g_hsa.done, &t), "hsa_amd_profiling_get_dispatch_time"))
		return -1;
	g_hsa.last_ns = (uint64_t)((double)(t.end - t.start) * 1e9 / (double)g_hsa.ticks);
	return 0;
}

uint64_t CTIL_N(host_hsa_dispatch_ns)(void) { return g_hsa.last_ns; }

void CTIL_N(host_hsa_close)(void)
{
	uint32_t i;
	if (!g_hsa.up)
		return;
	for (i = 0; i < KERNELS; i++)
		if (g_hsa.k[i].used)
			CTIL_N(host_hsa_unload)(i + 1);
	for (i = 0; i < BUFFERS; i++)
		if (g_hsa.b[i].p)
			CTIL_N(host_hsa_free)(i + 1);
	ok(hsa.memory_free(g_hsa.args), "hsa_memory_free(arguments)");
	ok(hsa.signal_destroy(g_hsa.done), "hsa_signal_destroy");
	ok(hsa.queue_destroy(g_hsa.queue), "hsa_queue_destroy");
	ok(hsa.shut_down(), "hsa_shut_down");
	g_hsa.up = 0;
	g_hsa.have_gpu = g_hsa.have_kernarg = g_hsa.have_vram = 0;
}
