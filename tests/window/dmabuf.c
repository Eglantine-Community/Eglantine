/* dmabuf.c - Vulkan on x11_raw with no WSI (tests/window/dmabuf.cmake): images exported as dma-bufs (vkdmabuf.c),
 * made pixmaps by DRI3 PixmapFromBuffers and shown by PresentPixmap with a sync file as the acquire fence
 * (win_dmabuf_import, win_dmabuf_show), the window's pixels read back.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Says what it could not run, and exits 77 (skipped) then: a device without the export extensions (lavapipe has
 * no VK_EXT_external_memory_dma_buf nor VK_EXT_image_drm_format_modifier), a server without DRI3 (Xvfb). The import
 * is still asked on a server without DRI3, which must refuse it.
 */
#define _XOPEN_SOURCE 700 /* struct timespec and nanosleep under -std=c99, as tests/audio/oss.c */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include <xcb/xcb.h>

#include "window.h"
#include "vkdmabuf.c"

uint64_t CTIL_N(host_real_usec)(void) { return 1; }
/* the settings a kit's platform keeps (common/setting.h): none given here */
const char *CTIL_N(setting)(const char *name) { (void)name; return NULL; }

static void sleep_ms(int ms)
{
	struct timespec t = { 0, ms * 1000000L };
	nanosleep(&t, NULL);
}

static uint32_t read_pixel(uint32_t x, uint32_t y)
{
	xcb_connection_t *c = xcb_connect(NULL, NULL);
	xcb_window_t win = (xcb_window_t)(uintptr_t)CTIL_N(win_native)(0, CTIL_WIN_NATIVE_XCB_WINDOW);
	xcb_get_image_reply_t *r = xcb_get_image_reply(c, xcb_get_image(c, XCB_IMAGE_FORMAT_Z_PIXMAP, win, (int16_t)x,
		(int16_t)y, 1, 1, ~0u), NULL);
	uint32_t v = 0;
	if (r && xcb_get_image_data_length(r) >= 4)
		memcpy(&v, xcb_get_image_data(r), 4);
	free(r);
	xcb_disconnect(c);
	return v & 0xFFFFFF;
}

int main(void)
{
	VkInstanceCreateInfo ci;
	VkApplicationInfo app;
	VkInstance inst;
	VkPhysicalDevice pd[4];
	VkPhysicalDeviceProperties props;
	uint32_t npd = 4, n, k;
	char missing[512];
	int dri3, devok, fails = 0;
	setvbuf(stdout, NULL, _IONBF, 0);
	if (!CTIL_N(win_available)()) {
		printf("skipped: no X server\n");
		return 77;
	}
	if (CTIL_N(win_open)(0, 320, 240, CTIL_WIN_OPEN_VULKAN)) {
		printf("FAIL: open\n");
		return 1;
	}
	CTIL_N(host_win_pump)();
	memset(&app, 0, sizeof app);
	app.sType = VK_STRUCTURE_TYPE_APPLICATION_INFO;
	app.apiVersion = VK_API_VERSION_1_2;
	memset(&ci, 0, sizeof ci);
	ci.sType = VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO;
	ci.pApplicationInfo = &app;
	if (vkCreateInstance(&ci, NULL, &inst) != VK_SUCCESS || vkEnumeratePhysicalDevices(inst, &npd, pd) < 0 || !npd) {
		printf("skipped: no Vulkan device\n");
		return 77;
	}
	vkGetPhysicalDeviceProperties(pd[0], &props);
	devok = vkdb_supported(pd[0], missing, sizeof missing);
	printf("device %s: %s%s\n", props.deviceName, devok ? "exports dma-bufs" : "missing ", devok ? "" : missing);
	/* the server's side: an import with no DRI3 is refused (any fd: it is never sent) */
	dri3 = CTIL_N(win_dmabuf_import)(0, 0, 0, 320, 240, 1280, 0, VKDB_FOURCC_XR24, VKDB_MOD_LINEAR) == 0;
	printf("server: %s\n", dri3 ? "DRI3 + Present: the import taken" : "no DRI3: the import refused");
	if (!devok || !dri3) {
		printf("skipped: compiled only (%s%s%s)\n", devok ? "" : "the device has no dma-buf export",
		       !devok && !dri3 ? "; " : "", dri3 ? "" : "the server has no DRI3");
		CTIL_N(win_close)(0);
		return 77;
	}
	{
		/* the whole path: a device with the extensions, two buffers, each cleared to a colour, shown with its
		   submit's sync file, the window read back */
		const char *const *ext = vkdb_device_extensions(&n);
		float prio = 1;
		VkDeviceQueueCreateInfo qi;
		VkDeviceCreateInfo di;
		VkDevice dev;
		VkQueue q;
		VkCommandPool pool;
		VkCommandPoolCreateInfo pi;
		VkCommandBufferAllocateInfo ai;
		VkCommandBuffer cb;
		VkExportSemaphoreCreateInfo xs;
		VkSemaphoreCreateInfo si;
		VkSemaphore sem;
		struct vkdb_buf b[2];
		static const uint32_t colour[2] = { 0x2050A0, 0xC03010 };   /* R G B as the server gives them back */
		memset(&qi, 0, sizeof qi);
		qi.sType = VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO;
		qi.queueCount = 1;
		qi.pQueuePriorities = &prio;
		memset(&di, 0, sizeof di);
		di.sType = VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO;
		di.queueCreateInfoCount = 1;
		di.pQueueCreateInfos = &qi;
		di.enabledExtensionCount = n;
		di.ppEnabledExtensionNames = ext;
		if (vkCreateDevice(pd[0], &di, NULL, &dev) != VK_SUCCESS) {
			printf("FAIL: vkCreateDevice with the export extensions\n");
			return 1;
		}
		vkGetDeviceQueue(dev, 0, 0, &q);
		memset(&pi, 0, sizeof pi);
		pi.sType = VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO;
		pi.flags = VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT;
		vkCreateCommandPool(dev, &pi, NULL, &pool);
		memset(&ai, 0, sizeof ai);
		ai.sType = VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO;
		ai.commandPool = pool;
		ai.commandBufferCount = 1;
		vkAllocateCommandBuffers(dev, &ai, &cb);
		memset(&xs, 0, sizeof xs);
		xs.sType = VK_STRUCTURE_TYPE_EXPORT_SEMAPHORE_CREATE_INFO;
		xs.handleTypes = VK_EXTERNAL_SEMAPHORE_HANDLE_TYPE_SYNC_FD_BIT;
		memset(&si, 0, sizeof si);
		si.sType = VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO;
		si.pNext = &xs;
		vkCreateSemaphore(dev, &si, NULL, &sem);
		for (k = 0; k < 2; k++) {
			VkCommandBufferBeginInfo bi;
			VkImageMemoryBarrier ib;
			VkClearColorValue cc;
			VkImageSubresourceRange range = { VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1 };
			VkSubmitInfo sub;
			uint64_t msc0;
			int fd = -1, t;
			uint32_t got;
			if (vkdb_make(pd[0], dev, 320, 240, &b[k]) ||
			    CTIL_N(win_dmabuf_import)(0, k, b[k].fd, 320, 240, b[k].stride, b[k].offset, b[k].fourcc,
						      b[k].modifier)) {
				printf("FAIL: buffer %u\n", k);
				return 1;
			}
			memset(&bi, 0, sizeof bi);
			bi.sType = VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO;
			vkBeginCommandBuffer(cb, &bi);
			memset(&ib, 0, sizeof ib);
			ib.sType = VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER;
			ib.newLayout = VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL;
			ib.srcQueueFamilyIndex = ib.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
			ib.image = b[k].image;
			ib.subresourceRange = range;
			ib.dstAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT;
			vkCmdPipelineBarrier(cb, VK_PIPELINE_STAGE_TOP_OF_PIPE_BIT, VK_PIPELINE_STAGE_TRANSFER_BIT, 0, 0, NULL,
					     0, NULL, 1, &ib);
			cc.float32[0] = (colour[k] >> 16 & 0xFF) / 255.0f;
			cc.float32[1] = (colour[k] >> 8 & 0xFF) / 255.0f;
			cc.float32[2] = (colour[k] & 0xFF) / 255.0f;
			cc.float32[3] = 1;
			vkCmdClearColorImage(cb, b[k].image, VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL, &cc, 1, &range);
			/* to the foreign queue (the server's) [VK-DMABUF] */
			ib.oldLayout = VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL;
			ib.newLayout = VK_IMAGE_LAYOUT_GENERAL;
			ib.srcAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT;
			ib.dstAccessMask = 0;
			ib.srcQueueFamilyIndex = 0;
			ib.dstQueueFamilyIndex = VK_QUEUE_FAMILY_FOREIGN_EXT;
			vkCmdPipelineBarrier(cb, VK_PIPELINE_STAGE_TRANSFER_BIT, VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT, 0, 0,
					     NULL, 0, NULL, 1, &ib);
			vkEndCommandBuffer(cb);
			memset(&sub, 0, sizeof sub);
			sub.sType = VK_STRUCTURE_TYPE_SUBMIT_INFO;
			sub.commandBufferCount = 1;
			sub.pCommandBuffers = &cb;
			sub.signalSemaphoreCount = 1;
			sub.pSignalSemaphores = &sem;
			vkQueueSubmit(q, 1, &sub, VK_NULL_HANDLE);
			if (vkdb_sync_fd(dev, sem, &fd))
				fd = -1;
			msc0 = CTIL_N(host_win_stamp)(0, CTIL_WIN_STAMP_MSC);
			CTIL_N(win_dmabuf_show)(0, k, fd);
			for (t = 0; t < 200 && CTIL_N(host_win_stamp)(0, CTIL_WIN_STAMP_MSC) <= msc0; t++) {
				CTIL_N(host_win_pump)();
				sleep_ms(5);
			}
			vkQueueWaitIdle(q);
			got = read_pixel(10, 10);
			printf("buffer %u: shown at MSC %llu, pixel %06x, cleared %06x\n", k,
			       (unsigned long long)CTIL_N(host_win_stamp)(0, CTIL_WIN_STAMP_MSC), got, colour[k]);
			fails += got != colour[k];
		}
		for (k = 0; k < 2; k++)
			vkdb_free(dev, &b[k]);
		vkDestroySemaphore(dev, sem, NULL);
		vkDestroyCommandPool(dev, pool, NULL);
		vkDestroyDevice(dev, NULL);
	}
	vkDestroyInstance(inst, NULL);
	CTIL_N(win_close)(0);
	printf("dma-buf on x11_raw: %s\n", fails ? "FAILED" : "ok");
	return fails != 0;
}
