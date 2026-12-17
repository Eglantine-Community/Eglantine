/* gpudispatch_run.c - runnable Vulkan end-to-end test for ctil_gpu_for + lower.c GRVKERN kernels.
 * SPDX-License-Identifier: GPL-3.0-or-later */
#if !defined(__FreeBSD__) && !defined(_POSIX_C_SOURCE)
#define _POSIX_C_SOURCE 200809L
#endif
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "gpudisp.h"

void kit_trap(const char *what, const char *where)
{
	fprintf(stderr, "ctil trap: %s (%s)\n", what, where);
	exit(2);
}

void ctil_engine_par_for(void (*fn)(void *, uint32_t), void *ctx, uint32_t n)
{
	uint32_t i;
	for (i = 0; i < n; i++)
		fn(ctx, i);
}

#include "kernels.c"

void kit_host_par_for(ctil_par_fn fn, void *ctx, uint32_t n)
{
	ctil_engine_par_for(fn, ctx, n);
}

static uint32_t ref_u32(uint32_t i)
{
	uint32_t x = i + 1u;
	uint32_t r;
	for (r = 0; r < 64u; r++)
		x = x * UINT32_C(2654435761) + r;
	return x;
}

static void ref_wide(uint32_t i, uint8_t in8, uint8_t *out8, uint16_t *out16)
{
	uint32_t x = i + (uint32_t)in8 + 1u;
	uint32_t r;
	for (r = 0; r < 64u; r++)
		x = x * UINT32_C(2654435761) + r;
	*out8 = (uint8_t)(x & 0xFFu);
	*out16 = (uint16_t)((x >> 8) & 0xFFFFu);
}

static void noop_fn(void *ctx, uint32_t i)
{
	(void)ctx;
	(void)i;
}

static int has_viable_vk_compute(void)
{
	struct ctil_gpu_slot slots[CTIL_GPU_SLOTS_MAX];
	struct ctil_gpu_probe probes[CTIL_GPU_SLOTS_MAX];
	uint32_t ns = ctil_gpu_discover(slots, CTIL_GPU_SLOTS_MAX);
	uint32_t np, i, j;
	if (ns == 0)
		return 0;
	np = ctil_gpu_probe(UINT32_MAX, probes, CTIL_GPU_SLOTS_MAX);
	for (i = 0; i < np; i++) {
		if (!probes[i].ok || probes[i].op_fs == 0)
			continue;
		for (j = 0; j < ns; j++) {
			if (slots[j].index == probes[i].index && !slots[j].shadowed && slots[j].compute_queues > 0)
				return 1;
		}
	}
	return 0;
}

static int mock_launch(void *handle, const struct ctil_gpu_launch_req *req)
{
	(void)handle;
	(void)req;
	return 1;
}

static const struct ctil_gpu_backend_ops g_mock_backend = {
	"test-mock",
	NULL,
	mock_launch,
	NULL,
	NULL,
	NULL
};

int main(void)
{
	struct ctil_gpu_stats st;
	uint32_t i;

	if (!ctil_gpu_find_backend("vk") || !ctil_gpu_register_backend(&g_mock_backend) ||
	    ctil_gpu_find_backend("test-mock") != &g_mock_backend) {
		fprintf(stderr, "FAIL: backend registry check failed\n");
		return 1;
	}

	if (!has_viable_vk_compute()) {
		printf("SKIP: no Vulkan compute device\n");
		return 0;
	}

	/* (a) Small n = 16: stays on CPU (vk_dispatches == 0, cpu_priced_skips >= 1), exact CPU parity */
	kit_fill_u32(100000u, UINT32_C(0x11223344));
	ctil_gpu_reset_stats();
	kit_run_u32(16u);
	ctil_gpu_get_stats(&st);
	if (st.vk_dispatches != 0 || st.cpu_priced_skips < 1u) {
		fprintf(stderr, "FAIL(a): expected CPU skip on n=16, got vk=%llu skips=%llu\n",
		        (unsigned long long)st.vk_dispatches, (unsigned long long)st.cpu_priced_skips);
		return 1;
	}
	for (i = 0; i < 16u; i++) {
		uint32_t got = kit_get_u32(i), want = ref_u32(i);
		if (got != want) {
			fprintf(stderr, "FAIL(a): mismatch at %u: got 0x%08x want 0x%08x\n", i, got, want);
			return 1;
		}
	}
	if (kit_get_u32(16u) != UINT32_C(0x11223344)) {
		fprintf(stderr, "FAIL(a): out-of-range write at 16: 0x%08x\n", kit_get_u32(16u));
		return 1;
	}

	/* (b) Large n = 100000: runs on GPU with exec_counter == groups_x and word-for-word parity */
	kit_fill_u32(100000u, 0u);
	ctil_gpu_reset_stats();
	kit_run_u32(100000u);
	ctil_gpu_get_stats(&st);
	if (st.gpu_dispatches == 0 || st.vk_dispatches == 0 || st.cpu_fallbacks != 0 || st.last_groups_x == 0 ||
	    st.last_exec_counter != st.last_groups_x || !st.last_backend || strcmp(st.last_backend, "vk") != 0) {
		fprintf(stderr, "FAIL(b): gpu=%llu vk=%llu fb=%llu groups=%u exec=%u\n",
		        (unsigned long long)st.gpu_dispatches, (unsigned long long)st.vk_dispatches,
		        (unsigned long long)st.cpu_fallbacks, st.last_groups_x, st.last_exec_counter);
		return 1;
	}
	for (i = 0; i < 100000u; i++) {
		uint32_t got = kit_get_u32(i), want = ref_u32(i);
		if (got != want) {
			fprintf(stderr, "FAIL(b): parity mismatch at %u: got 0x%08x want 0x%08x\n", i, got, want);
			return 1;
		}
	}

	/* (c) Widened writable u8/u16 array loop + read-only packed u8 input: GPU dispatch + parity */
	for (i = 0; i < 100000u; i++)
		kit_set_u8_in(i, (uint8_t)((i * 7u + 3u) & 0xFFu));
	kit_fill_wide(100000u, 0u, 0u);
	ctil_gpu_reset_stats();
	kit_run_wide(100000u);
	ctil_gpu_get_stats(&st);
	if (st.vk_dispatches == 0 || st.cpu_fallbacks != 0 || st.last_exec_counter != st.last_groups_x) {
		fprintf(stderr, "FAIL(c): vk=%llu fb=%llu groups=%u exec=%u\n",
		        (unsigned long long)st.vk_dispatches, (unsigned long long)st.cpu_fallbacks,
		        st.last_groups_x, st.last_exec_counter);
		return 1;
	}
	for (i = 0; i < 100000u; i++) {
		uint8_t w8 = 0, g8 = kit_get_u8_out(i);
		uint16_t w16 = 0, g16 = kit_get_u16_out(i);
		ref_wide(i, (uint8_t)((i * 7u + 3u) & 0xFFu), &w8, &w16);
		if (g8 != w8 || g16 != w16) {
			fprintf(stderr, "FAIL(c): mismatch at %u: u8=(%u vs %u) u16=(%u vs %u)\n",
			        i, g8, w8, g16, w16);
			return 1;
		}
	}

	/* (d) Forced launch failure: prefill 0xA5A5A5A5, cpu_fallbacks == 1, zero partial writes, parity */
	kit_fill_u32(100000u, UINT32_C(0xA5A5A5A5));
	ctil_gpu_reset_stats();
	ctil_gpu_force_fail(1);
	kit_run_u32(100000u);
	ctil_gpu_force_fail(0);
	ctil_gpu_get_stats(&st);
	if (st.cpu_fallbacks != 1u || st.vk_dispatches != 0) {
		fprintf(stderr, "FAIL(d): expected cpu_fallbacks=1 vk=0, got fb=%llu vk=%llu\n",
		        (unsigned long long)st.cpu_fallbacks, (unsigned long long)st.vk_dispatches);
		return 1;
	}
	for (i = 0; i < 100000u; i++) {
		uint32_t got = kit_get_u32(i), want = ref_u32(i);
		if (got != want) {
			fprintf(stderr, "FAIL(d): fallback parity mismatch at %u: got 0x%08x want 0x%08x\n", i, got, want);
			return 1;
		}
	}
	{
		static const uint32_t dummy_spv[1] = {0x07230203u};
		uint32_t *guard = (uint32_t *)malloc(100000u * sizeof(uint32_t));
		struct ctil_gpu_buf_desc bd;
		struct ctil_gpu_kernel_desc kd;
		if (!guard)
			return 1;
		for (i = 0; i < 100000u; i++)
			guard[i] = UINT32_C(0xA5A5A5A5);
		memset(&bd, 0, sizeof bd);
		bd.host_ptr = guard;
		bd.len = 100000u;
		bd.elem_bytes = 4u;
		bd.flags = CTIL_GPU_BUF_WRITE;
		memset(&kd, 0, sizeof kd);
		kd.spv_words = dummy_spv;
		kd.spv_word_count = 1u;
		kd.bufs = &bd;
		kd.nbufs = 1u;
		kd.ops_per_item = 256u;
		kd.has_exec_counter = 1u;
		kd.ban_opsrem_ok = 1u;
		ctil_gpu_force_fail(1);
		ctil_gpu_for(noop_fn, NULL, 100000u, &kd, 0, 0, 0);
		ctil_gpu_force_fail(0);
		ctil_gpu_get_stats(&st);
		if (st.cpu_fallbacks != 2u) {
			free(guard);
			fprintf(stderr, "FAIL(d2): expected cpu_fallbacks=2, got %llu\n",
			        (unsigned long long)st.cpu_fallbacks);
			return 1;
		}
		for (i = 0; i < 100000u; i++) {
			if (guard[i] != UINT32_C(0xA5A5A5A5)) {
				uint32_t got = guard[i];
				free(guard);
				fprintf(stderr, "FAIL(d2): partial write at %u: 0x%08x\n", i, got);
				return 1;
			}
		}
		free(guard);
	}

	/* (e) Ineligible f64 loop runs on CPU without error */
	{
		double f64_out = kit_run_f64();
		if (fabs(f64_out - 2.25) > 1e-12) {
			fprintf(stderr, "FAIL(e): f64 loop returned %g want 2.25\n", f64_out);
			return 1;
		}
	}

	printf("PASS: gpudispatch_run (a)-(e) verified on Vulkan slot %u\n", st.last_slot);
	return 0;
}
