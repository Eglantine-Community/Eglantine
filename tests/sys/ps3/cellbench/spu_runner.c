/* spu_runner.c - Persistent SPU worker executing cellplan.lisp & handwritten SPU binaries
 * natively in Local Store at 0x2000, timed with the 79.8 MHz hardware SPU decrementer.
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#include <spu_intrinsics.h>
#include <spu_mfcio.h>
#include <stdalign.h>
#include <stdint.h>
#include <sys/spu_thread.h>

#define CB_SPU_CMD_EXIT   0u
#define CB_SPU_CMD_LOAD   1u
#define CB_SPU_CMD_RUN    2u

#define CB_KERNEL_LS_ADDR 0x2000u
#define CB_KERNEL_MAX_B   0x2000u
#define CB_DMA_TAG        3u

typedef struct {
    uint32_t kernel_ea;
    uint32_t kernel_bytes;
    uint32_t seq;
    uint32_t pad;
} CbSpuJob;

typedef struct {
    uint32_t seq;
    uint32_t dec_ticks;
    uint32_t status;
    uint32_t pad;
} CbSpuAck;

extern void spu_call_kernel(uint32_t ls_entry_addr);

static alignas(128) CbSpuJob g_job;
static alignas(128) CbSpuAck g_ack;

static void dma_wait_tag(uint32_t tag) {
    mfc_write_tag_mask(1u << tag);
    (void)mfc_read_tag_status_all();
}

int main(uint64_t job_base_ea, uint64_t ack_base_ea, uint64_t slot_id, uint64_t unused) {
    (void)unused;
    const uint64_t my_job_ea = job_base_ea + slot_id * 128ull;
    const uint64_t my_ack_ea = ack_base_ea + slot_id * 128ull;

    for (;;) {
        const uint32_t msg = spu_read_in_mbox();
        const uint32_t cmd = msg >> 24;
        const uint32_t seq = msg & 0x00FFFFFFu;

        if (cmd == CB_SPU_CMD_EXIT) {
            g_ack.seq = seq;
            g_ack.dec_ticks = 0u;
            g_ack.status = 99u;
            mfc_put(&g_ack, my_ack_ea, 16u, CB_DMA_TAG, 0, 0);
            dma_wait_tag(CB_DMA_TAG);
            break;
        }
        if (cmd == CB_SPU_CMD_LOAD) {
            mfc_get(&g_job, my_job_ea, 16u, CB_DMA_TAG, 0, 0);
            dma_wait_tag(CB_DMA_TAG);
            uint32_t sz = (g_job.kernel_bytes + 15u) & ~15u;
            if (sz > 0u && sz <= CB_KERNEL_MAX_B) {
                mfc_get((void *)(uintptr_t)CB_KERNEL_LS_ADDR, (uint64_t)g_job.kernel_ea,
                        sz, CB_DMA_TAG, 0, 0);
                dma_wait_tag(CB_DMA_TAG);
                g_ack.status = 1u;
            } else {
                g_ack.status = 0xBAD00001u;
            }
            g_ack.seq = seq;
            g_ack.dec_ticks = 0u;
            mfc_put(&g_ack, my_ack_ea, 16u, CB_DMA_TAG, 0, 0);
            dma_wait_tag(CB_DMA_TAG);
        } else if (cmd == CB_SPU_CMD_RUN) {
            const uint32_t dec_start = 0x7FFFFFFFu;
            spu_write_decrementer(dec_start);
            spu_call_kernel(CB_KERNEL_LS_ADDR);
            const uint32_t dec_end = spu_read_decrementer();
            g_ack.seq = seq;
            g_ack.dec_ticks = dec_start - dec_end;
            g_ack.status = 2u;
            mfc_put(&g_ack, my_ack_ea, 16u, CB_DMA_TAG, 0, 0);
            dma_wait_tag(CB_DMA_TAG);
        }
    }
    spu_thread_exit(0);
    return 0;
}
