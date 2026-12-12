/* ps3_main.c - Real PS3 Cell Broadband Engine Silicon Benchmark (PPU + 6x SPU + RSX).
 * Executes actual machine code emitted by src/sys/ps3/cellplan.lisp (via ppu-assemble and
 * spu-assemble) against independent handwritten optimal Cell assembly and naive baselines
 * on real hardware, plus the C99-lowered runtime Cell dispatcher compiled with ppu-gcc -O2.
 *
 * Writes a JSON report to /dev_hdd0/game/AMBR00001/USRDIR/cell_silicon_report.json and
 * exits cleanly back to the XMB. Every SPU and RSX wait has a hard timeout guard.
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#include <lv2/spu.h>
#include <malloc.h>
#include <ppu-asm.h>
#include <ppu-lv2.h>
#include <rsx/gcm_sys.h>
#include <rsx/rsx.h>
#include <setjmp.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/process.h>
#include <sys/spu.h>
#include <sys/systime.h>
#include <sys/tty.h>
#include <sysutil/video.h>
#include <unistd.h>

#include "cell_payloads_gen.h"

SYS_PROCESS_PARAM(1001, 0x100000);

#ifndef CB_REPORT_PATH
#define CB_REPORT_PATH "/dev_hdd0/game/XSPECELL1/USRDIR/cell_silicon_report.json"
#endif
#define CB_SPU_COUNT   6u
#define CB_RUNS        5u
#define CB_W1_PPU_BATCH 2000u
#define CB_W1_SPU_BATCH 100u
#define CB_W5_BATCH     10000u
#define CB_TIMEOUT_SEC  3u

#define CB_SPU_CMD_EXIT 0u
#define CB_SPU_CMD_LOAD 1u
#define CB_SPU_CMD_RUN  2u

/* Embedded SPU runner ELF from bin2s */
extern const uint8_t spu_runner_elf[];

/* Real PPU machine code emitted by cellplan.lisp / handwritten via isa.ppc:ppu-assemble */
extern void cb_ppu_w1_sol(const uint32_t *src, uint32_t *dst);
extern void cb_ppu_w1_hw(const uint32_t *src, uint32_t *dst);
extern void cb_ppu_w4_sol(const uint32_t *src, uint32_t *dst);
extern void cb_ppu_w4_hw(const uint32_t *src, uint32_t *dst);
extern void cb_ppu_w2_vmx(const float *src, float *dst, const float *consts);
extern void cb_ppu_w3_vmx(const float *src, float *dst, const float *consts);

/* Real C99-lowered runtime Cell dispatcher from ctil --emit (cell_rt_gen.c) */
extern uint32_t kit_cb_rt_init(void);
extern uint32_t kit_cb_rt_pick(uint32_t op_kind, uint64_t items, uint64_t bytes,
                               uint32_t src_mem, uint32_t dst_mem);
extern uint64_t kit_cb_rt_solve_frame(void);
extern uint32_t kit_cb_rt_verify_all(void);

static volatile uint32_t g_trap_hit = 0u;
static const char *g_trap_what = "";
static const char *g_trap_where = "";
static jmp_buf g_trap_jmp;
static bool g_trap_jmp_armed = false;

void cb_ctil_trap(const char *what, const char *where) {
    g_trap_hit = 1u;
    g_trap_what = what ? what : "";
    g_trap_where = where ? where : "";
    if (g_trap_jmp_armed) {
        longjmp(g_trap_jmp, 1);
    }
    sysProcessExit(1);
    for (;;) {}
}

typedef struct __attribute__((aligned(128))) {
    uint32_t kernel_ea;
    uint32_t kernel_bytes;
    uint32_t seq;
    uint32_t pad[29];
} CbSpuJobSlot;

typedef struct __attribute__((aligned(128))) {
    volatile uint32_t seq;
    volatile uint32_t dec_ticks;
    volatile uint32_t status;
    volatile uint32_t pad[29];
} CbSpuAckSlot;

static CbSpuJobSlot g_spu_jobs[CB_SPU_COUNT];
static CbSpuAckSlot g_spu_acks[CB_SPU_COUNT];
static uint32_t g_spu_kernel_buf[CB_SPU_COUNT][2048] __attribute__((aligned(128)));

static sysSpuImage g_spu_image;
static sys_spu_group_t g_spu_group;
static sys_spu_thread_t g_spu_threads[CB_SPU_COUNT];
static bool g_spu_up = false;
static uint32_t g_spu_seq = 1u;
static uint64_t g_tb_hz = 79800000ull;

static void tty_log(const char *msg) {
    u32 written = 0;
    sysTtyWrite(0, msg, (u32)strlen(msg), &written);
}

static void write_stage(const char *stage) {
    char buf[192];
    snprintf(buf, sizeof(buf), "cellbench: stage=%s\n", stage);
    tty_log(buf);
    FILE *f = fopen(CB_REPORT_PATH, "w");
    if (f) {
        fprintf(f, "{\"status\":\"running\",\"stage\":\"%s\",\"timebase_hz\":%llu}\n",
                stage, (unsigned long long)g_tb_hz);
        fflush(f);
        fclose(f);
    }
}

static inline uint64_t tb_now(void) {
    return __gettime();
}

static double ticks_to_ns(double ticks) {
    return (ticks * 1e9) / (double)g_tb_hz;
}

static uint32_t fnv1a_u32(const uint32_t *buf, uint32_t count) {
    uint32_t h = 2166136261u;
    for (uint32_t i = 0; i < count; ++i) {
        uint32_t v = buf[i];
        h ^= (v & 0xFFu); h *= 16777619u;
        h ^= ((v >> 8) & 0xFFu); h *= 16777619u;
        h ^= ((v >> 16) & 0xFFu); h *= 16777619u;
        h ^= ((v >> 24) & 0xFFu); h *= 16777619u;
    }
    return h;
}

static bool compare_u32(const uint32_t *a, const uint32_t *b, uint32_t count) {
    for (uint32_t i = 0; i < count; ++i) {
        if (a[i] != b[i]) {
            return false;
        }
    }
    return true;
}

static double median5(const double v[CB_RUNS]) {
    double tmp[CB_RUNS];
    memcpy(tmp, v, sizeof(tmp));
    for (uint32_t i = 0; i < CB_RUNS; ++i) {
        for (uint32_t j = i + 1u; j < CB_RUNS; ++j) {
            if (tmp[j] < tmp[i]) {
                double t = tmp[i];
                tmp[i] = tmp[j];
                tmp[j] = t;
            }
        }
    }
    return tmp[CB_RUNS / 2u];
}

/* Relocate ilhu $3, imm16 sentinel base addresses (0x10XX -> real src_ea, 0x20XX -> real dst_ea).
 * Requires src_ea and dst_ea to be 64 KiB-aligned (lo16 == 0) so ZERO instructions are added/removed!
 */
static uint32_t relocate_spu_kernel(uint32_t *dst_words, const uint32_t *src_words, uint32_t nwords,
                                    uint32_t real_src_ea, uint32_t real_dst_ea) {
    const uint32_t src_hi_base = real_src_ea >> 16;
    const uint32_t dst_hi_base = real_dst_ea >> 16;
    uint32_t relocs = 0u;
    for (uint32_t i = 0; i < nwords; ++i) {
        uint32_t w = src_words[i];
        /* Match SPU ilhu $3, imm16: opcode bits [31:23] == 0x082 (0x41000000), rt == 3 */
        if ((w & 0xFF80007Fu) == 0x41000003u) {
            uint32_t imm = (w >> 7) & 0xFFFFu;
            if (imm >= 0x1000u && imm < 0x1100u) {
                uint32_t new_imm = (src_hi_base + (imm - 0x1000u)) & 0xFFFFu;
                w = (w & ~0x007FFF80u) | (new_imm << 7);
                relocs++;
            } else if (imm >= 0x2000u && imm < 0x2100u) {
                uint32_t new_imm = (dst_hi_base + (imm - 0x2000u)) & 0xFFFFu;
                w = (w & ~0x007FFF80u) | (new_imm << 7);
                relocs++;
            }
        }
        dst_words[i] = w;
    }
    return relocs;
}

static bool spu_start_group(void) {
    memset(g_spu_jobs, 0, sizeof(g_spu_jobs));
    memset((void *)g_spu_acks, 0, sizeof(g_spu_acks));
    if (sysSpuInitialize(CB_SPU_COUNT, 0) != 0) {
        return false;
    }
    if (sysSpuImageImport(&g_spu_image, spu_runner_elf, SPU_IMAGE_DIRECT) != 0) {
        return false;
    }
    static const char GNAME[] = "cbspug";
    sysSpuThreadGroupAttribute gattr = { 0 };
    sysSpuThreadGroupAttributeInitialize(gattr);
    sysSpuThreadGroupAttributeName(gattr, GNAME);
    if (sysSpuThreadGroupCreate(&g_spu_group, CB_SPU_COUNT, 100, &gattr) != 0) {
        return false;
    }
    static const char TNAME[] = "cbsput";
    const uint64_t jobs_ea = (uint64_t)(uintptr_t)g_spu_jobs;
    const uint64_t acks_ea = (uint64_t)(uintptr_t)g_spu_acks;
    for (uint32_t i = 0; i < CB_SPU_COUNT; ++i) {
        sysSpuThreadAttribute tattr = { 0 };
        sysSpuThreadAttributeInitialize(tattr);
        sysSpuThreadAttributeName(tattr, TNAME);
        sysSpuThreadArgument targ = { jobs_ea, acks_ea, (uint64_t)i, 0ull };
        if (sysSpuThreadInitialize(&g_spu_threads[i], g_spu_group, i, &g_spu_image, &tattr, &targ) != 0) {
            (void)sysSpuThreadGroupDestroy(g_spu_group);
            return false;
        }
    }
    if (sysSpuThreadGroupStart(g_spu_group) != 0) {
        (void)sysSpuThreadGroupDestroy(g_spu_group);
        return false;
    }
    g_spu_up = true;
    return true;
}

static bool spu_load_slot(uint32_t slot, const uint32_t *words, uint32_t nwords,
                          uint32_t real_src_ea, uint32_t real_dst_ea) {
    if (!g_spu_up || slot >= CB_SPU_COUNT || nwords > 2048u) {
        return false;
    }
    (void)relocate_spu_kernel(g_spu_kernel_buf[slot], words, nwords, real_src_ea, real_dst_ea);
    const uint32_t seq = g_spu_seq++;
    g_spu_jobs[slot].kernel_ea = (uint32_t)(uintptr_t)g_spu_kernel_buf[slot];
    g_spu_jobs[slot].kernel_bytes = nwords * 4u;
    g_spu_jobs[slot].seq = seq;
    __asm__ volatile("sync" ::: "memory");
    if (sysSpuThreadWriteMb(g_spu_threads[slot], (CB_SPU_CMD_LOAD << 24) | (seq & 0x00FFFFFFu)) != 0) {
        return false;
    }
    const uint64_t deadline = tb_now() + g_tb_hz * CB_TIMEOUT_SEC;
    while (g_spu_acks[slot].seq != seq) {
        if (tb_now() > deadline) {
            return false;
        }
    }
    __asm__ volatile("lwsync" ::: "memory");
    return g_spu_acks[slot].status == 1u;
}

static bool spu_run_slots(uint32_t count, uint64_t *out_wall_ticks, uint32_t *out_max_dec_ticks) {
    if (!g_spu_up || count == 0u || count > CB_SPU_COUNT) {
        return false;
    }
    const uint32_t seq = g_spu_seq++;
    const uint32_t msg = (CB_SPU_CMD_RUN << 24) | (seq & 0x00FFFFFFu);
    __asm__ volatile("sync" ::: "memory");
    const uint64_t t0 = tb_now();
    for (uint32_t i = 0; i < count; ++i) {
        if (sysSpuThreadWriteMb(g_spu_threads[i], msg) != 0) {
            return false;
        }
    }
    const uint64_t deadline = t0 + g_tb_hz * CB_TIMEOUT_SEC;
    uint32_t done_mask = 0u;
    const uint32_t want_mask = (1u << count) - 1u;
    while (done_mask != want_mask) {
        for (uint32_t i = 0; i < count; ++i) {
            if (!(done_mask & (1u << i)) && g_spu_acks[i].seq == seq) {
                done_mask |= (1u << i);
            }
        }
        if (tb_now() > deadline) {
            return false;
        }
    }
    const uint64_t t1 = tb_now();
    __asm__ volatile("lwsync" ::: "memory");
    uint32_t max_dec = 0u;
    for (uint32_t i = 0; i < count; ++i) {
        if (g_spu_acks[i].dec_ticks > max_dec) {
            max_dec = g_spu_acks[i].dec_ticks;
        }
    }
    *out_wall_ticks = t1 - t0;
    if (out_max_dec_ticks) {
        *out_max_dec_ticks = max_dec;
    }
    return true;
}

static void spu_stop_group(void) {
    if (!g_spu_up) {
        return;
    }
    const uint32_t seq = g_spu_seq++;
    const uint32_t msg = (CB_SPU_CMD_EXIT << 24) | (seq & 0x00FFFFFFu);
    for (uint32_t i = 0; i < CB_SPU_COUNT; ++i) {
        (void)sysSpuThreadWriteMb(g_spu_threads[i], msg);
    }
    const uint64_t deadline = tb_now() + g_tb_hz;
    uint32_t done_mask = 0u;
    const uint32_t want_mask = (1u << CB_SPU_COUNT) - 1u;
    while (done_mask != want_mask && tb_now() < deadline) {
        for (uint32_t i = 0; i < CB_SPU_COUNT; ++i) {
            if (g_spu_acks[i].seq == seq && g_spu_acks[i].status == 99u) {
                done_mask |= (1u << i);
            }
        }
    }
    if (done_mask != want_mask) {
        (void)sysSpuThreadGroupTerminate(g_spu_group, 0);
    }
    u32 cause = 0, status = 0;
    (void)sysSpuThreadGroupJoin(g_spu_group, &cause, &status);
    (void)sysSpuThreadGroupDestroy(g_spu_group);
    g_spu_up = false;
}

/* Seed exact dyadic IEEE-754 f32 values (0.5, 1.0, ..., 32.0 repeating) matching cell_dispatch.lisp */
static void seed_f32_dyadic(uint32_t *dst, uint32_t count) {
    uint32_t lut[64];
    for (uint32_t k = 0; k < 64u; ++k) {
        float f = 0.5f * (float)(k + 1u);
        uint32_t bits = 0;
        memcpy(&bits, &f, 4u);
        lut[k] = bits;
    }
    for (uint32_t i = 0; i < count; ++i) {
        dst[i] = lut[i & 63u];
    }
}

static void seed_u32_array(uint32_t *dst, uint32_t count, uint32_t seed) {
    for (uint32_t i = 0; i < count; ++i) {
        dst[i] = seed + i * 5u;
    }
}

static void write_double_array(FILE *f, const double v[CB_RUNS]) {
    fprintf(f, "[%.2f, %.2f, %.2f, %.2f, %.2f]", v[0], v[1], v[2], v[3], v[4]);
}

int main(void) {
    g_tb_hz = sysGetTimebaseFrequency();
    if (g_tb_hz == 0ull) {
        g_tb_hz = 79800000ull;
    }
    tty_log("cellbench: starting real PS3 Cell silicon benchmark\n");

    /* Write early marker so host monitor sees immediate startup */
    write_stage("init");

    /* 64 KiB-aligned XDR buffers (guarantees (ea & 0xFFFF) == 0 for exact SPU ilhu relocation) */
    const uint32_t W1_WORDS = 32u;
    const uint32_t W2_WORDS = 16384u;   /* 64 KiB */
    const uint32_t W3_WORDS = 524288u;  /* 2 MiB */

    uint32_t *w1_src     = (uint32_t *)memalign(65536u, 65536u);
    uint32_t *w1_dst_sol = (uint32_t *)memalign(65536u, 65536u);
    uint32_t *w1_dst_hw  = (uint32_t *)memalign(65536u, 65536u);
    uint32_t *w1_dst_spu = (uint32_t *)memalign(65536u, 65536u);

    uint32_t *w2_src     = (uint32_t *)memalign(65536u, 65536u);
    uint32_t *w2_dst_sol = (uint32_t *)memalign(65536u, 65536u);
    uint32_t *w2_dst_hw  = (uint32_t *)memalign(65536u, 65536u);
    uint32_t *w2_dst_ppu = (uint32_t *)memalign(65536u, 65536u);

    uint32_t *w3_src     = (uint32_t *)memalign(65536u, 2097152u);
    uint32_t *w3_dst_sol = (uint32_t *)memalign(65536u, 2097152u);
    uint32_t *w3_dst_hw  = (uint32_t *)memalign(65536u, 2097152u);
    uint32_t *w3_dst_ppu = (uint32_t *)memalign(65536u, 2097152u);

    float *saxpy_consts  = (float *)memalign(128u, 128u);

    if (!w1_src || !w1_dst_sol || !w1_dst_hw || !w1_dst_spu ||
        !w2_src || !w2_dst_sol || !w2_dst_hw || !w2_dst_ppu ||
        !w3_src || !w3_dst_sol || !w3_dst_hw || !w3_dst_ppu || !saxpy_consts) {
        FILE *f = fopen(CB_REPORT_PATH, "w");
        if (f) {
            fprintf(f, "{\"status\":\"error\",\"reason\":\"memalign_failed\"}\n");
            fclose(f);
        }
        return 1;
    }

    for (uint32_t i = 0; i < 4u; ++i) {
        saxpy_consts[i] = 2.0f;
        saxpy_consts[4u + i] = 1.5f;
    }
    seed_u32_array(w1_src, W1_WORDS, 3u);
    seed_f32_dyadic(w2_src, W2_WORDS);
    seed_f32_dyadic(w3_src, W3_WORDS);

    write_stage("spu_start");
    const bool spu_ok = spu_start_group();
    write_stage(spu_ok ? "w1" : "w1_no_spu");

    /* ============================================================================
     * W1: Tiny Scalar Control (128 B = 32 u32 words)
     *     Solver (:ppu) vs Handwritten lwzu/stwu (:ppu) vs Naive SPU-Offload (:spu)
     * ============================================================================ */
    double w1_sol_ns[CB_RUNS] = { 0 }, w1_hw_ns[CB_RUNS] = { 0 }, w1_spu_ns[CB_RUNS] = { 0 };
    double w1_spu_dec_ns[CB_RUNS] = { 0 };
    bool w1_parity_hw = false, w1_parity_spu = false, w1_spu_ok = false;
    uint32_t w1_hash = 0u;

    if (spu_ok) {
        w1_spu_ok = spu_load_slot(0u, cb_w1_naive_spu_words,
                                  (uint32_t)(sizeof(cb_w1_naive_spu_words) / 4u),
                                  (uint32_t)(uintptr_t)w1_src, (uint32_t)(uintptr_t)w1_dst_spu);
    }
    /* Warmup */
    for (uint32_t k = 0; k < 16u; ++k) {
        cb_ppu_w1_sol(w1_src, w1_dst_sol);
        cb_ppu_w1_hw(w1_src, w1_dst_hw);
    }
    if (w1_spu_ok) {
        uint64_t dt = 0; uint32_t dec = 0;
        w1_spu_ok = spu_run_slots(1u, &dt, &dec);
    }
    /* 5x interleaved measured runs */
    for (uint32_t r = 0; r < CB_RUNS; ++r) {
        uint64_t t0 = tb_now();
        for (uint32_t k = 0; k < CB_W1_PPU_BATCH; ++k) {
            cb_ppu_w1_sol(w1_src, w1_dst_sol);
        }
        uint64_t t1 = tb_now();
        w1_sol_ns[r] = ticks_to_ns((double)(t1 - t0) / (double)CB_W1_PPU_BATCH);

        t0 = tb_now();
        for (uint32_t k = 0; k < CB_W1_PPU_BATCH; ++k) {
            cb_ppu_w1_hw(w1_src, w1_dst_hw);
        }
        t1 = tb_now();
        w1_hw_ns[r] = ticks_to_ns((double)(t1 - t0) / (double)CB_W1_PPU_BATCH);

        if (w1_spu_ok) {
            uint64_t sum_wall = 0ull, sum_dec = 0ull;
            for (uint32_t k = 0; k < CB_W1_SPU_BATCH; ++k) {
                uint64_t wt = 0; uint32_t dt = 0;
                if (!spu_run_slots(1u, &wt, &dt)) {
                    w1_spu_ok = false;
                    break;
                }
                sum_wall += wt;
                sum_dec += dt;
            }
            if (w1_spu_ok) {
                w1_spu_ns[r] = ticks_to_ns((double)sum_wall / (double)CB_W1_SPU_BATCH);
                w1_spu_dec_ns[r] = ticks_to_ns((double)sum_dec / (double)CB_W1_SPU_BATCH);
            }
        }
    }
    w1_parity_hw = compare_u32(w1_dst_sol, w1_dst_hw, W1_WORDS);
    w1_parity_spu = w1_spu_ok && compare_u32(w1_dst_sol, w1_dst_spu, W1_WORDS);
    w1_hash = fnv1a_u32(w1_dst_sol, W1_WORDS);
    {
        char msg[160];
        snprintf(msg, sizeof(msg), "cellbench: W1 done parity_hw=%d parity_spu=%d hash=0x%08x\n",
                 (int)w1_parity_hw, (int)w1_parity_spu, (unsigned)w1_hash);
        tty_log(msg);
    }
    write_stage("w2");

    /* ============================================================================
     * W2: 64 KiB SIMD Vector SAXPY (16,384 f32 = 4,096 quadwords)
     *     Solver (:spu 4x-unrolled) vs Handwritten (:spu 8x-unrolled) vs Naive PPU VMX
     * ============================================================================ */
    double w2_sol_ns[CB_RUNS] = { 0 }, w2_hw_ns[CB_RUNS] = { 0 }, w2_ppu_ns[CB_RUNS] = { 0 };
    double w2_sol_dec_ns[CB_RUNS] = { 0 }, w2_hw_dec_ns[CB_RUNS] = { 0 };
    bool w2_parity_hw = false, w2_parity_ppu = false, w2_ok = spu_ok;
    uint32_t w2_hash = 0u;

    /* Warmup */
    cb_ppu_w2_vmx((const float *)w2_src, (float *)w2_dst_ppu, saxpy_consts);
    if (w2_ok) {
        uint64_t wt = 0; uint32_t dt = 0;
        w2_ok = spu_load_slot(0u, cb_w2_sol_spu_words, (uint32_t)(sizeof(cb_w2_sol_spu_words) / 4u),
                              (uint32_t)(uintptr_t)w2_src, (uint32_t)(uintptr_t)w2_dst_sol) &&
                spu_run_slots(1u, &wt, &dt);
    }
    /* 5x interleaved runs (reload each SPU kernel outside the timed window) */
    for (uint32_t r = 0; r < CB_RUNS && w2_ok; ++r) {
        memset(w2_dst_sol, 0, 65536u);
        if (!spu_load_slot(0u, cb_w2_sol_spu_words, (uint32_t)(sizeof(cb_w2_sol_spu_words) / 4u),
                           (uint32_t)(uintptr_t)w2_src, (uint32_t)(uintptr_t)w2_dst_sol)) {
            w2_ok = false; break;
        }
        uint64_t wt = 0; uint32_t dt = 0;
        if (!spu_run_slots(1u, &wt, &dt)) { w2_ok = false; break; }
        w2_sol_ns[r] = ticks_to_ns((double)wt);
        w2_sol_dec_ns[r] = ticks_to_ns((double)dt);

        memset(w2_dst_hw, 0, 65536u);
        if (!spu_load_slot(0u, cb_w2_hw_spu_words, (uint32_t)(sizeof(cb_w2_hw_spu_words) / 4u),
                           (uint32_t)(uintptr_t)w2_src, (uint32_t)(uintptr_t)w2_dst_hw)) {
            w2_ok = false; break;
        }
        if (!spu_run_slots(1u, &wt, &dt)) { w2_ok = false; break; }
        w2_hw_ns[r] = ticks_to_ns((double)wt);
        w2_hw_dec_ns[r] = ticks_to_ns((double)dt);

        memset(w2_dst_ppu, 0, 65536u);
        __asm__ volatile("sync" ::: "memory");
        uint64_t t0 = tb_now();
        cb_ppu_w2_vmx((const float *)w2_src, (float *)w2_dst_ppu, saxpy_consts);
        uint64_t t1 = tb_now();
        w2_ppu_ns[r] = ticks_to_ns((double)(t1 - t0));
    }
    w2_parity_hw = w2_ok && compare_u32(w2_dst_sol, w2_dst_hw, W2_WORDS);
    w2_parity_ppu = w2_ok && compare_u32(w2_dst_sol, w2_dst_ppu, W2_WORDS);
    w2_hash = fnv1a_u32(w2_dst_sol, W2_WORDS);
    {
        char msg[160];
        snprintf(msg, sizeof(msg), "cellbench: W2 done ok=%d parity_hw=%d parity_ppu=%d hash=0x%08x\n",
                 (int)w2_ok, (int)w2_parity_hw, (int)w2_parity_ppu, (unsigned)w2_hash);
        tty_log(msg);
    }
    write_stage("w3");

    /* ============================================================================
     * W3: 2 MiB Tiled SIMD Streaming (> 256 KiB SPU LS!)
     *     Solver (6x SPU double-buffered ping-pong) vs Handwritten (6x SPU 8x ping-pong)
     *     vs Naive PPU VMX (full 2 MiB thrashing 512 KiB L2!)
     * ============================================================================ */
    double w3_sol_ns[CB_RUNS] = { 0 }, w3_hw_ns[CB_RUNS] = { 0 }, w3_ppu_ns[CB_RUNS] = { 0 };
    double w3_sol_dec_ns[CB_RUNS] = { 0 }, w3_hw_dec_ns[CB_RUNS] = { 0 };
    bool w3_parity_hw = false, w3_parity_ppu = false, w3_ok = spu_ok;
    uint32_t w3_hash = 0u;

    /* Warmup PPU & 6x SPU */
    cb_ppu_w3_vmx((const float *)w3_src, (float *)w3_dst_ppu, saxpy_consts);
    if (w3_ok) {
        for (uint32_t s = 0; s < CB_SPU_COUNT; ++s) {
            if (!spu_load_slot(s, cb_w3_sol_spu_ptrs[s], cb_w3_sol_spu_lens[s],
                               (uint32_t)(uintptr_t)w3_src, (uint32_t)(uintptr_t)w3_dst_sol)) {
                w3_ok = false; break;
            }
        }
        uint64_t wt = 0; uint32_t dt = 0;
        if (w3_ok && !spu_run_slots(CB_SPU_COUNT, &wt, &dt)) { w3_ok = false; }
    }
    for (uint32_t r = 0; r < CB_RUNS && w3_ok; ++r) {
        memset(w3_dst_sol, 0, 2097152u);
        for (uint32_t s = 0; s < CB_SPU_COUNT; ++s) {
            if (!spu_load_slot(s, cb_w3_sol_spu_ptrs[s], cb_w3_sol_spu_lens[s],
                               (uint32_t)(uintptr_t)w3_src, (uint32_t)(uintptr_t)w3_dst_sol)) {
                w3_ok = false; break;
            }
        }
        if (!w3_ok) break;
        uint64_t wt = 0; uint32_t dt = 0;
        if (!spu_run_slots(CB_SPU_COUNT, &wt, &dt)) { w3_ok = false; break; }
        w3_sol_ns[r] = ticks_to_ns((double)wt);
        w3_sol_dec_ns[r] = ticks_to_ns((double)dt);

        memset(w3_dst_hw, 0, 2097152u);
        for (uint32_t s = 0; s < CB_SPU_COUNT; ++s) {
            if (!spu_load_slot(s, cb_w3_hw_spu_ptrs[s], cb_w3_hw_spu_lens[s],
                               (uint32_t)(uintptr_t)w3_src, (uint32_t)(uintptr_t)w3_dst_hw)) {
                w3_ok = false; break;
            }
        }
        if (!w3_ok) break;
        if (!spu_run_slots(CB_SPU_COUNT, &wt, &dt)) { w3_ok = false; break; }
        w3_hw_ns[r] = ticks_to_ns((double)wt);
        w3_hw_dec_ns[r] = ticks_to_ns((double)dt);

        memset(w3_dst_ppu, 0, 2097152u);
        __asm__ volatile("sync" ::: "memory");
        uint64_t t0 = tb_now();
        cb_ppu_w3_vmx((const float *)w3_src, (float *)w3_dst_ppu, saxpy_consts);
        uint64_t t1 = tb_now();
        w3_ppu_ns[r] = ticks_to_ns((double)(t1 - t0));
    }
    w3_parity_hw = w3_ok && compare_u32(w3_dst_sol, w3_dst_hw, W3_WORDS);
    w3_parity_ppu = w3_ok && compare_u32(w3_dst_sol, w3_dst_ppu, W3_WORDS);
    w3_hash = fnv1a_u32(w3_dst_sol, W3_WORDS);
    {
        char msg[160];
        snprintf(msg, sizeof(msg), "cellbench: W3 done ok=%d parity_hw=%d parity_ppu=%d hash=0x%08x\n",
                 (int)w3_ok, (int)w3_parity_hw, (int)w3_parity_ppu, (unsigned)w3_hash);
        tty_log(msg);
    }
    write_stage("w4_rsx_init");

    /* ============================================================================
     * W4: Mixed-Domain Cell Frame (PPU prep + SPU 64 KiB + RSX Clear + RSX NV0039
     *     64 KiB GDDR3 Copy + Surgical Backend Semaphore) vs Handwritten vs
     *     Naive Unbatched + Real PPU Direct GDDR3 Readback Cliff!
     * ============================================================================ */
    double w4_sol_ns[CB_RUNS] = { 0 }, w4_hw_ns[CB_RUNS] = { 0 }, w4_naive_ns[CB_RUNS] = { 0 };
    double w4_gddr3_rb_ns[CB_RUNS] = { 0 };
    bool w4_rsx_ok = false, w4_parity = false;
    uint32_t w4_rsx_copy_word0 = 0u;
    void *rsx_io = memalign(1024u * 1024u, 1024u * 1024u);
    gcmContextData *rsx_ctx = NULL;
    if (rsx_io && rsxInit(&rsx_ctx, 0x10000u, 1024u * 1024u, rsx_io) == 0 && rsx_ctx != NULL) {
        write_stage("w4_rsx_inited");
        uint32_t *rt0 = (uint32_t *)rsxMemalign(64u, 262144u);     /* 256x256x4 in GDDR3 */
        uint32_t *rt_z = (uint32_t *)rsxMemalign(64u, 262144u);    /* separate depth in GDDR3 */
        uint32_t *rt_src = (uint32_t *)rsxMemalign(64u, 65536u);   /* 64 KiB copy src in GDDR3 */
        uint32_t *rt_sol = (uint32_t *)rsxMemalign(64u, 65536u);   /* 64 KiB copy dst in GDDR3 */
        uint32_t *rt_hw = (uint32_t *)rsxMemalign(64u, 65536u);
        uint32_t *rt_naive = (uint32_t *)rsxMemalign(64u, 65536u);
        uint32_t *xdr_tmp = (uint32_t *)memalign(128u, 65536u);
        u32 off_rt0 = 0, off_rtz = 0, off_src = 0, off_sol = 0, off_hw = 0;
        if (rt0 && rt_z && rt_src && rt_sol && rt_hw && rt_naive && xdr_tmp &&
            rsxAddressToOffset(rt0, &off_rt0) == 0 &&
            rsxAddressToOffset(rt_z, &off_rtz) == 0 &&
            rsxAddressToOffset(rt_src, &off_src) == 0 &&
            rsxAddressToOffset(rt_sol, &off_sol) == 0 &&
            rsxAddressToOffset(rt_hw, &off_hw) == 0) {
            for (uint32_t i = 0; i < 16384u; ++i) {
                rt_src[i] = 0xAA000000u + i;
                rt_sol[i] = 0u;
                rt_hw[i] = 0u;
                rt_naive[i] = 0u;
            }
            __asm__ volatile("sync" ::: "memory");
            gcmSurface surf;
            memset(&surf, 0, sizeof(surf));
            surf.colorFormat = GCM_SURFACE_A8R8G8B8;
            surf.colorTarget = GCM_SURFACE_TARGET_0;
            for (uint32_t m = 0; m < 4u; ++m) {
                surf.colorLocation[m] = GCM_LOCATION_RSX;
                surf.colorOffset[m] = off_rt0;
                surf.colorPitch[m] = 64u;
            }
            surf.colorPitch[0] = 256u * 4u;
            surf.depthFormat = GCM_SURFACE_ZETA_Z24S8;
            surf.depthLocation = GCM_LOCATION_RSX;
            surf.depthOffset = off_rtz;
            surf.depthPitch = 256u * 4u;
            surf.type = GCM_SURFACE_TYPE_LINEAR;
            surf.antiAlias = GCM_SURFACE_CENTER_1;
            surf.width = 256u;
            surf.height = 256u;
            surf.x = 0u;
            surf.y = 0u;

            tty_log("cellbench: w4 before label_ptr\n");
            const u8 LABEL_IDX = 64u;
            volatile u32 *label_ptr = gcmGetLabelAddress(LABEL_IDX);
            u32 label_val = 100u;
            *label_ptr = 0u;
            __asm__ volatile("sync" ::: "memory");

            /* Warmup RSX clear + NV0039 local->local copy + backend semaphore */
            tty_log("cellbench: w4 SetSurface\n");
            rsxSetSurface(rsx_ctx, &surf);
            rsxSetScissor(rsx_ctx, 0u, 0u, 256u, 256u);
            rsxSetColorMask(rsx_ctx, GCM_COLOR_MASK_R | GCM_COLOR_MASK_G | GCM_COLOR_MASK_B | GCM_COLOR_MASK_A);
            rsxSetColorMaskMrt(rsx_ctx, 0u);
            tty_log("cellbench: w4 ClearSurface\n");
            rsxSetClearColor(rsx_ctx, 0xFF224466u);
            rsxClearSurface(rsx_ctx, GCM_CLEAR_R | GCM_CLEAR_G | GCM_CLEAR_B | GCM_CLEAR_A);
            tty_log("cellbench: w4 TransferData\n");
            rsxSetTransferDataMode(rsx_ctx, GCM_TRANSFER_LOCAL_TO_LOCAL);
            rsxSetTransferDataFormat(rsx_ctx, 4096, 4096, 4096u, 16u, 1u, 1u);
            rsxSetTransferDataOffset(rsx_ctx, off_sol, off_src);
            label_val++;
            tty_log("cellbench: w4 BackendLabel+Flush\n");
            rsxSetWriteBackendLabel(rsx_ctx, LABEL_IDX, label_val);
            rsxFlushBuffer(rsx_ctx);
            write_stage("w4_rsx_wait_warmup");
            uint64_t deadline = tb_now() + g_tb_hz * CB_TIMEOUT_SEC;
            while (*label_ptr != label_val && tb_now() < deadline) {}
            w4_rsx_ok = (*label_ptr == label_val);
            write_stage(w4_rsx_ok ? "w4_runs" : "w4_rsx_timeout");

            /* 5x interleaved runs of W4 */
            for (uint32_t r = 0; r < CB_RUNS && w4_rsx_ok && spu_ok; ++r) {
                /* Preload Solver SPU kernel outside timed frame */
                if (!spu_load_slot(0u, cb_w2_sol_spu_words, (uint32_t)(sizeof(cb_w2_sol_spu_words) / 4u),
                                   (uint32_t)(uintptr_t)w2_src, (uint32_t)(uintptr_t)w2_dst_sol)) {
                    w4_rsx_ok = false; break;
                }
                const uint32_t seq_s = g_spu_seq++;
                const uint32_t msg_s = (CB_SPU_CMD_RUN << 24) | (seq_s & 0x00FFFFFFu);
                label_val++;
                __asm__ volatile("sync" ::: "memory");
                uint64_t t0 = tb_now();
                /* Async overlap: kick SPU 64 KiB + queue RSX clear/NV0039/backend-sem + run PPU prep! */
                (void)sysSpuThreadWriteMb(g_spu_threads[0], msg_s);
                rsxSetSurface(rsx_ctx, &surf);
                rsxSetClearColor(rsx_ctx, 0xFF224466u);
                rsxClearSurface(rsx_ctx, GCM_CLEAR_R | GCM_CLEAR_G | GCM_CLEAR_B | GCM_CLEAR_A);
                rsxSetTransferDataMode(rsx_ctx, GCM_TRANSFER_LOCAL_TO_LOCAL);
                rsxSetTransferDataFormat(rsx_ctx, 4096, 4096, 4096u, 16u, 1u, 1u);
                rsxSetTransferDataOffset(rsx_ctx, off_sol, off_src);
                rsxSetWriteBackendLabel(rsx_ctx, LABEL_IDX, label_val);
                rsxFlushBuffer(rsx_ctx);
                cb_ppu_w4_sol(w1_src, w1_dst_sol);
                deadline = t0 + g_tb_hz * CB_TIMEOUT_SEC;
                while ((g_spu_acks[0].seq != seq_s || *label_ptr != label_val) && tb_now() < deadline) {}
                uint64_t t1 = tb_now();
                if (g_spu_acks[0].seq != seq_s || *label_ptr != label_val) { w4_rsx_ok = false; break; }
                w4_sol_ns[r] = ticks_to_ns((double)(t1 - t0));

                /* Handwritten optimal frame: 8x-unrolled SPU + lwzu/stwu PPU + RSX clear/NV0039/sem */
                if (!spu_load_slot(0u, cb_w2_hw_spu_words, (uint32_t)(sizeof(cb_w2_hw_spu_words) / 4u),
                                   (uint32_t)(uintptr_t)w2_src, (uint32_t)(uintptr_t)w2_dst_hw)) {
                    w4_rsx_ok = false; break;
                }
                const uint32_t seq_h = g_spu_seq++;
                const uint32_t msg_h = (CB_SPU_CMD_RUN << 24) | (seq_h & 0x00FFFFFFu);
                label_val++;
                __asm__ volatile("sync" ::: "memory");
                t0 = tb_now();
                (void)sysSpuThreadWriteMb(g_spu_threads[0], msg_h);
                rsxSetSurface(rsx_ctx, &surf);
                rsxSetClearColor(rsx_ctx, 0xFF224466u);
                rsxClearSurface(rsx_ctx, GCM_CLEAR_R | GCM_CLEAR_G | GCM_CLEAR_B | GCM_CLEAR_A);
                rsxSetTransferDataMode(rsx_ctx, GCM_TRANSFER_LOCAL_TO_LOCAL);
                rsxSetTransferDataFormat(rsx_ctx, 4096, 4096, 4096u, 16u, 1u, 1u);
                rsxSetTransferDataOffset(rsx_ctx, off_hw, off_src);
                rsxSetWriteBackendLabel(rsx_ctx, LABEL_IDX, label_val);
                rsxFlushBuffer(rsx_ctx);
                cb_ppu_w4_hw(w1_src, w1_dst_hw);
                deadline = t0 + g_tb_hz * CB_TIMEOUT_SEC;
                while ((g_spu_acks[0].seq != seq_h || *label_ptr != label_val) && tb_now() < deadline) {}
                t1 = tb_now();
                if (g_spu_acks[0].seq != seq_h || *label_ptr != label_val) { w4_rsx_ok = false; break; }
                w4_hw_ns[r] = ticks_to_ns((double)(t1 - t0));

                /* Naive unbatched frame: PPU prep + PPU VMX 64 KiB + RSX clear + bounded sync +
                 * REAL PPU direct uncached 64 KiB GDDR3 readback + writeback! */
                label_val++;
                __asm__ volatile("sync" ::: "memory");
                t0 = tb_now();
                cb_ppu_w4_sol(w1_src, w1_dst_sol);
                cb_ppu_w2_vmx((const float *)w2_src, (float *)w2_dst_ppu, saxpy_consts);
                rsxSetSurface(rsx_ctx, &surf);
                rsxSetClearColor(rsx_ctx, 0xFF224466u);
                rsxClearSurface(rsx_ctx, GCM_CLEAR_R | GCM_CLEAR_G | GCM_CLEAR_B | GCM_CLEAR_A);
                rsxSetWriteBackendLabel(rsx_ctx, LABEL_IDX, label_val);
                rsxFlushBuffer(rsx_ctx);
                deadline = tb_now() + g_tb_hz * CB_TIMEOUT_SEC;
                while (*label_ptr != label_val && tb_now() < deadline) {}
                if (*label_ptr != label_val) { w4_rsx_ok = false; break; }
                uint64_t rb0 = tb_now();
                /* Real Cell PPE direct uncached readback of 64 KiB from RSX GDDR3 VRAM! */
                const volatile uint32_t *vram_src = (const volatile uint32_t *)rt_src;
                for (uint32_t i = 0; i < 16384u; ++i) {
                    xdr_tmp[i] = vram_src[i];
                }
                uint64_t rb1 = tb_now();
                memcpy(rt_naive, xdr_tmp, 65536u);
                t1 = tb_now();
                w4_gddr3_rb_ns[r] = ticks_to_ns((double)(rb1 - rb0));
                w4_naive_ns[r] = ticks_to_ns((double)(t1 - t0));
            }
            if (w4_rsx_ok) {
                w4_rsx_copy_word0 = ((const volatile uint32_t *)rt_sol)[0];
                w4_parity = (w4_rsx_copy_word0 == 0xAA000000u) &&
                            (((const volatile uint32_t *)rt_sol)[16383] == 0xAA003FFFu) &&
                            (((const volatile uint32_t *)rt_hw)[0] == 0xAA000000u) &&
                            (((const volatile uint32_t *)rt_hw)[16383] == 0xAA003FFFu) &&
                            (xdr_tmp[0] == 0xAA000000u) &&
                            (xdr_tmp[16383] == 0xAA003FFFu) &&
                            compare_u32(w1_dst_sol, w1_dst_hw, 16u) &&
                            compare_u32(w2_dst_sol, w2_dst_hw, W2_WORDS);
            }
        }
        if (xdr_tmp) free(xdr_tmp);
        if (rt_naive) rsxFree(rt_naive);
        if (rt_hw) rsxFree(rt_hw);
        if (rt_sol) rsxFree(rt_sol);
        if (rt_src) rsxFree(rt_src);
        if (rt_z) rsxFree(rt_z);
        if (rt0) rsxFree(rt0);
    }

    /* ============================================================================
     * W5: Native C99 lower_cell_dispatch Runtime Dispatcher on Real 3.2 GHz PPE
     * ============================================================================ */
    write_stage("w5");
    uint32_t rt_verify_mask = 0u;
    double w5_pick_ns[CB_RUNS] = { 0 }, w5_dag_ns[CB_RUNS] = { 0 };
    volatile uint32_t rt_sink32 = 0u;
    volatile uint64_t rt_sink64 = 0ull;
    g_trap_jmp_armed = true;
    if (setjmp(g_trap_jmp) == 0) {
        (void)kit_cb_rt_init();
        rt_verify_mask = kit_cb_rt_verify_all();
        /* Warmup */
        for (uint32_t k = 0; k < 100u; ++k) {
            rt_sink32 ^= kit_cb_rt_pick(1u, 4096ull, 65536ull, 0u, 0u);
            rt_sink64 ^= kit_cb_rt_solve_frame();
        }
        for (uint32_t r = 0; r < CB_RUNS; ++r) {
            uint32_t acc32 = 0u;
            uint64_t t0 = tb_now();
            for (uint32_t k = 0; k < CB_W5_BATCH; ++k) {
                acc32 += kit_cb_rt_pick(1u, 4096ull, 65536ull, 0u, 0u);
            }
            uint64_t t1 = tb_now();
            rt_sink32 = acc32;
            w5_pick_ns[r] = ticks_to_ns((double)(t1 - t0) / (double)CB_W5_BATCH);

            uint64_t acc64 = 0ull;
            t0 = tb_now();
            for (uint32_t k = 0; k < CB_W5_BATCH; ++k) {
                acc64 += kit_cb_rt_solve_frame();
            }
            t1 = tb_now();
            rt_sink64 = acc64;
            w5_dag_ns[r] = ticks_to_ns((double)(t1 - t0) / (double)CB_W5_BATCH);
        }
    }
    g_trap_jmp_armed = false;

    /* Clean SPU shutdown before writing final report */
    write_stage("spu_stop");
    spu_stop_group();

    /* Compute medians & bandwidths */
    const double m_w1_sol = median5(w1_sol_ns), m_w1_hw = median5(w1_hw_ns), m_w1_spu = median5(w1_spu_ns);
    const double m_w2_sol = median5(w2_sol_ns), m_w2_hw = median5(w2_hw_ns), m_w2_ppu = median5(w2_ppu_ns);
    const double m_w2_sol_dec = median5(w2_sol_dec_ns), m_w2_hw_dec = median5(w2_hw_dec_ns);
    const double m_w3_sol = median5(w3_sol_ns), m_w3_hw = median5(w3_hw_ns), m_w3_ppu = median5(w3_ppu_ns);
    const double m_w3_sol_dec = median5(w3_sol_dec_ns), m_w3_hw_dec = median5(w3_hw_dec_ns);
    const double m_w4_sol = median5(w4_sol_ns), m_w4_hw = median5(w4_hw_ns), m_w4_naive = median5(w4_naive_ns);
    const double m_gddr3_rb = median5(w4_gddr3_rb_ns);
    const double m_w5_pick = median5(w5_pick_ns), m_w5_dag = median5(w5_dag_ns);

    const double w3_sol_gbps = (m_w3_sol > 0.0) ? ((4.0 * 1024.0 * 1024.0) / m_w3_sol) : 0.0;
    const double w3_hw_gbps  = (m_w3_hw > 0.0)  ? ((4.0 * 1024.0 * 1024.0) / m_w3_hw)  : 0.0;
    const double w3_ppu_gbps = (m_w3_ppu > 0.0) ? ((4.0 * 1024.0 * 1024.0) / m_w3_ppu) : 0.0;
    const double gddr3_rb_mbps = (m_gddr3_rb > 0.0) ? ((65536.0 * 1000.0) / m_gddr3_rb) : 0.0;

    FILE *f = fopen(CB_REPORT_PATH, "w");
    if (f) {
        fprintf(f, "{\n");
        fprintf(f, "  \"status\": \"done\",\n");
        fprintf(f, "  \"timebase_hz\": %llu,\n", (unsigned long long)g_tb_hz);
        fprintf(f, "  \"spu_group_ok\": %s,\n", spu_ok ? "true" : "false");
        fprintf(f, "  \"rsx_ok\": %s,\n", w4_rsx_ok ? "true" : "false");
        fprintf(f, "  \"ctil_trap_hit\": %u,\n", (unsigned)g_trap_hit);
        fprintf(f, "  \"w1_tiny_scalar_128b\": {\n");
        fprintf(f, "    \"parity_hw\": %s, \"parity_spu\": %s, \"fnv1a\": \"0x%08x\",\n",
                w1_parity_hw ? "true" : "false", w1_parity_spu ? "true" : "false", (unsigned)w1_hash);
        fprintf(f, "    \"pred_sol_ns\": %u, \"pred_hw_ns\": %u, \"pred_naive_spu_ns\": %u,\n",
                CELLBENCH_PRED_W1_SOL_NS, CELLBENCH_PRED_W1_HW_NS, CELLBENCH_PRED_W1_SPU_NS);
        fprintf(f, "    \"sol_ns\": "); write_double_array(f, w1_sol_ns); fprintf(f, ", \"sol_med_ns\": %.2f,\n", m_w1_sol);
        fprintf(f, "    \"hw_ns\": "); write_double_array(f, w1_hw_ns); fprintf(f, ", \"hw_med_ns\": %.2f,\n", m_w1_hw);
        fprintf(f, "    \"naive_spu_ns\": "); write_double_array(f, w1_spu_ns); fprintf(f, ", \"naive_spu_med_ns\": %.2f,\n", m_w1_spu);
        fprintf(f, "    \"naive_spu_dec_ns\": "); write_double_array(f, w1_spu_dec_ns); fprintf(f, "\n  },\n");

        fprintf(f, "  \"w2_simd_64k\": {\n");
        fprintf(f, "    \"ok\": %s, \"parity_hw\": %s, \"parity_ppu\": %s, \"fnv1a\": \"0x%08x\",\n",
                w2_ok ? "true" : "false", w2_parity_hw ? "true" : "false",
                w2_parity_ppu ? "true" : "false", (unsigned)w2_hash);
        fprintf(f, "    \"pred_sol_ns\": %u, \"pred_hw_ns\": %u, \"pred_ppu_ns\": %u,\n",
                CELLBENCH_PRED_W2_SOL_NS, CELLBENCH_PRED_W2_HW_NS, CELLBENCH_PRED_W2_PPU_NS);
        fprintf(f, "    \"sol_ns\": "); write_double_array(f, w2_sol_ns); fprintf(f, ", \"sol_med_ns\": %.2f,\n", m_w2_sol);
        fprintf(f, "    \"sol_dec_ns\": "); write_double_array(f, w2_sol_dec_ns); fprintf(f, ", \"sol_dec_med_ns\": %.2f,\n", m_w2_sol_dec);
        fprintf(f, "    \"hw_ns\": "); write_double_array(f, w2_hw_ns); fprintf(f, ", \"hw_med_ns\": %.2f,\n", m_w2_hw);
        fprintf(f, "    \"hw_dec_ns\": "); write_double_array(f, w2_hw_dec_ns); fprintf(f, ", \"hw_dec_med_ns\": %.2f,\n", m_w2_hw_dec);
        fprintf(f, "    \"ppu_ns\": "); write_double_array(f, w2_ppu_ns); fprintf(f, ", \"ppu_med_ns\": %.2f\n  },\n", m_w2_ppu);

        fprintf(f, "  \"w3_simd_2m_tiled_6spu\": {\n");
        fprintf(f, "    \"ok\": %s, \"parity_hw\": %s, \"parity_ppu\": %s, \"fnv1a\": \"0x%08x\",\n",
                w3_ok ? "true" : "false", w3_parity_hw ? "true" : "false",
                w3_parity_ppu ? "true" : "false", (unsigned)w3_hash);
        fprintf(f, "    \"pred_sol_ns\": %u, \"pred_hw_ns\": %u, \"pred_ppu_ns\": %u,\n",
                CELLBENCH_PRED_W3_SOL_NS, CELLBENCH_PRED_W3_HW_NS, CELLBENCH_PRED_W3_PPU_NS);
        fprintf(f, "    \"sol_ns\": "); write_double_array(f, w3_sol_ns); fprintf(f, ", \"sol_med_ns\": %.2f, \"sol_gbps\": %.2f,\n", m_w3_sol, w3_sol_gbps);
        fprintf(f, "    \"sol_dec_ns\": "); write_double_array(f, w3_sol_dec_ns); fprintf(f, ", \"sol_dec_med_ns\": %.2f,\n", m_w3_sol_dec);
        fprintf(f, "    \"hw_ns\": "); write_double_array(f, w3_hw_ns); fprintf(f, ", \"hw_med_ns\": %.2f, \"hw_gbps\": %.2f,\n", m_w3_hw, w3_hw_gbps);
        fprintf(f, "    \"hw_dec_ns\": "); write_double_array(f, w3_hw_dec_ns); fprintf(f, ", \"hw_dec_med_ns\": %.2f,\n", m_w3_hw_dec);
        fprintf(f, "    \"ppu_ns\": "); write_double_array(f, w3_ppu_ns); fprintf(f, ", \"ppu_med_ns\": %.2f, \"ppu_gbps\": %.2f\n  },\n", m_w3_ppu, w3_ppu_gbps);

        fprintf(f, "  \"w4_mixed_ppu_spu_rsx\": {\n");
        fprintf(f, "    \"ok\": %s, \"parity\": %s, \"copy_word0\": \"0x%08x\",\n",
                w4_rsx_ok ? "true" : "false", w4_parity ? "true" : "false", (unsigned)w4_rsx_copy_word0);
        fprintf(f, "    \"pred_sol_ns\": %u, \"pred_hw_ns\": %u, \"pred_naive_ns\": %u, \"pred_gddr3_rb_ns\": %u,\n",
                CELLBENCH_PRED_W4_SOL_NS, CELLBENCH_PRED_W4_HW_NS, CELLBENCH_PRED_W4_NAIVE_NS, CELLBENCH_PRED_GDDR3_RB_NS);
        fprintf(f, "    \"sol_ns\": "); write_double_array(f, w4_sol_ns); fprintf(f, ", \"sol_med_ns\": %.2f,\n", m_w4_sol);
        fprintf(f, "    \"hw_ns\": "); write_double_array(f, w4_hw_ns); fprintf(f, ", \"hw_med_ns\": %.2f,\n", m_w4_hw);
        fprintf(f, "    \"naive_ns\": "); write_double_array(f, w4_naive_ns); fprintf(f, ", \"naive_med_ns\": %.2f,\n", m_w4_naive);
        fprintf(f, "    \"gddr3_rb_64k_ns\": "); write_double_array(f, w4_gddr3_rb_ns);
        fprintf(f, ", \"gddr3_rb_64k_med_ns\": %.2f, \"gddr3_rb_mbps\": %.2f\n  },\n", m_gddr3_rb, gddr3_rb_mbps);

        fprintf(f, "  \"w5_rt_dispatcher_ppe\": {\n");
        fprintf(f, "    \"verify_mask\": \"0x%05x\", \"verify_all_19_ok\": %s,\n",
                (unsigned)rt_verify_mask, (rt_verify_mask == 0x7FFFFu) ? "true" : "false");
        fprintf(f, "    \"pick_domain_ns\": "); write_double_array(f, w5_pick_ns); fprintf(f, ", \"pick_domain_med_ns\": %.2f,\n", m_w5_pick);
        fprintf(f, "    \"solve_dag_ns\": "); write_double_array(f, w5_dag_ns); fprintf(f, ", \"solve_dag_med_ns\": %.2f\n  }\n", m_w5_dag);
        fprintf(f, "}\n");
        fflush(f);
        fclose(f);
    }

    free(saxpy_consts);
    free(w3_dst_ppu); free(w3_dst_hw); free(w3_dst_sol); free(w3_src);
    free(w2_dst_ppu); free(w2_dst_hw); free(w2_dst_sol); free(w2_src);
    free(w1_dst_spu); free(w1_dst_hw); free(w1_dst_sol); free(w1_src);
    if (rsx_io) free(rsx_io);

    tty_log("cellbench: done, returning to XMB\n");
    return 0;
}
