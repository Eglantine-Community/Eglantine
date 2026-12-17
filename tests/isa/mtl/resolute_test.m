/* resolute_test.m - Metal 4 MRC resolute verification test (mtl_resolute).
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Exercises offscreen Metal 4 presenter open, MTLStorageModePrivate color
 * target, MTLStorageModeMemoryless depth target, MTLStorageModeShared upload
 * ring, MTL4RenderPassDescriptor clear pass, MTL4ArgumentTable / depth-stencil
 * / sampler creation, pass barrier, pixel readback, PPM dump, and MRC cleanup.
 *
 * resolute_test [--mtl-capture FILE] [PPM]
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#import "metal_priv.h"
#include "setting.h"

/* the settings a kit's platform keeps (common/setting.h), as present.m reads them: --mtl-capture's FILE */
static const char *t_capture;

const char *CTIL_N(setting)(const char *name)
{
	return !strcmp(name, "MTL_CAPTURE") ? t_capture : NULL;
}

const char *CTIL_N(setting_said)(const char *name)
{
	return !strcmp(name, "MTL_CAPTURE") ? "--mtl-capture" : name;
}

int main(int argc, char **argv)
{
	if (argc > 2 && !strcmp(argv[1], "--mtl-capture")) {
		t_capture = argv[2];
		argv += 2;
		argc -= 2;
	}
	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	if (CTIL_N(host_mtlp_open)(64, 64, 2) != 0) {
		fprintf(stderr, "host_mtlp_open failed\n");
		[pool drain];
		return 1;
	}

	uint64_t dev = CTIL_N(host_mtlp_device)();
	if (!dev || !CTIL_N(host_mtlp_queue)() || !CTIL_N(host_mtlp_residency_set)()) {
		fprintf(stderr, "missing device/queue/residency_set\n");
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}
	if (CTIL_N(host_mtlp_in_flight)() != 3 || CTIL_N(host_mtlp_upload_size)() < 1024u * 1024u ||
	    CTIL_N(host_mtlp_upload_buffer)(0) == 0) {
		fprintf(stderr, "upload ring check failed\n");
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}

	CTIL_N(host_mtlp_put32)(16, 0x12345678u);
	if (CTIL_N(host_mtlp_get)(16, 4) != 0x12345678u) {
		fprintf(stderr, "upload ring put32/get mismatch\n");
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}

	uint32_t color_img = CTIL_N(host_mtlp_image)(64, 64, MTLPixelFormatRGBA8Unorm);
	uint32_t depth_img = CTIL_N(host_mtlp_image_memoryless)(64, 64, MTLPixelFormatDepth32Float);
	if (!color_img || !depth_img) {
		fprintf(stderr, "image allocation failed (color=%u depth=%u)\n", color_img, depth_img);
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}

	uint64_t arg_tbl = CTIL_N(host_mtl_device_new_argument_table_with_descriptor_error)(dev, 0, 0);
	if (!arg_tbl) {
		fprintf(stderr, "newArgumentTableWithDescriptor failed\n");
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}

	MtlDepthStencilDesc ds_desc;
	memset(&ds_desc, 0, sizeof ds_desc);
	ds_desc.depthTestEnabled = 1;
	ds_desc.depthWriteEnabled = 1;
	ds_desc.depthCompareFunction = MTLCompareFunctionLessEqual;
	uint64_t ds_state =
		CTIL_N(host_mtl_device_new_depth_stencil_state_with_descriptor)(dev, (uint64_t)(uintptr_t)&ds_desc);
	if (!ds_state) {
		fprintf(stderr, "newDepthStencilStateWithDescriptor failed\n");
		CTIL_N(host_mtlp_release)(arg_tbl);
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}

	MtlSamplerDesc samp_desc;
	memset(&samp_desc, 0, sizeof samp_desc);
	samp_desc.minFilter = MTLSamplerMinMagFilterLinear;
	samp_desc.magFilter = MTLSamplerMinMagFilterLinear;
	samp_desc.mipFilter = MTLSamplerMipFilterNotMipmapped;
	samp_desc.maxAnisotropy = 1;
	samp_desc.sAddressMode = MTLSamplerAddressModeClampToEdge;
	samp_desc.tAddressMode = MTLSamplerAddressModeClampToEdge;
	samp_desc.rAddressMode = MTLSamplerAddressModeClampToEdge;
	samp_desc.normalizedCoordinates = 1;
	samp_desc.lodMaxClamp = 0.25f;
	samp_desc.compareFunction = MTLCompareFunctionNever;
	samp_desc.supportArgumentBuffers = 1;
	uint64_t samp_state =
		CTIL_N(host_mtl_device_new_sampler_state_with_descriptor)(dev, (uint64_t)(uintptr_t)&samp_desc);
	if (!samp_state) {
		fprintf(stderr, "newSamplerStateWithDescriptor failed\n");
		CTIL_N(host_mtlp_release)(ds_state);
		CTIL_N(host_mtlp_release)(arg_tbl);
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}

	uint64_t cb = CTIL_N(host_mtlp_frame_begin)();
	if (!cb) {
		fprintf(stderr, "host_mtlp_frame_begin failed\n");
		CTIL_N(host_mtlp_release)(samp_state);
		CTIL_N(host_mtlp_release)(ds_state);
		CTIL_N(host_mtlp_release)(arg_tbl);
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}

	MtlRenderPassColorDesc color_att;
	memset(&color_att, 0, sizeof color_att);
	color_att.texture = CTIL_N(host_mtlp_image_handle)(color_img);
	color_att.loadAction = MTLLoadActionClear;
	color_att.storeAction = MTLStoreActionStore;
	color_att.storageMode = MTLStorageModePrivate;
	color_att.clearColor = MTLClearColorMake(1.0, 64.0 / 255.0, 128.0 / 255.0, 1.0);

	MtlRenderPassDepthDesc depth_att;
	memset(&depth_att, 0, sizeof depth_att);
	depth_att.texture = CTIL_N(host_mtlp_image_handle)(depth_img);
	depth_att.loadAction = MTLLoadActionClear;
	depth_att.storeAction = MTLStoreActionDontCare;
	depth_att.storageMode = MTLStorageModeMemoryless;
	depth_att.clearDepth = 1.0;

	MtlRenderPassDesc rp_desc;
	memset(&rp_desc, 0, sizeof rp_desc);
	rp_desc.renderTargetWidth = 64;
	rp_desc.renderTargetHeight = 64;
	rp_desc.renderTargetArrayLength = 1;
	rp_desc.defaultRasterSampleCount = 1;
	rp_desc.colorAttachmentCount = 1;
	rp_desc.colorAttachments = (uint64_t)(uintptr_t)&color_att;
	rp_desc.depthAttachment = (uint64_t)(uintptr_t)&depth_att;

	uint64_t enc = CTIL_N(host_mtl_4_command_buffer_render_command_encoder_with_descriptor)(
		cb, (uint64_t)(uintptr_t)&rp_desc);
	if (!enc) {
		fprintf(stderr, "renderCommandEncoderWithDescriptor failed\n");
		CTIL_N(host_mtlp_release)(samp_state);
		CTIL_N(host_mtlp_release)(ds_state);
		CTIL_N(host_mtlp_release)(arg_tbl);
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}
	CTIL_N(host_mtl_4_render_command_encoder_set_depth_stencil_state)(enc, ds_state);
	CTIL_N(host_mtl_4_render_command_encoder_set_argument_table_at_stages)(enc, arg_tbl,
										MTLRenderStageVertex |
											MTLRenderStageFragment);
	CTIL_N(host_mtl_4_command_encoder_end_encoding)(enc);
	CTIL_N(host_mtlp_pass_barrier)();

	if (CTIL_N(host_mtlp_frame_end)(color_img) != 0) {
		fprintf(stderr, "host_mtlp_frame_end failed\n");
		CTIL_N(host_mtlp_release)(samp_state);
		CTIL_N(host_mtlp_release)(ds_state);
		CTIL_N(host_mtlp_release)(arg_tbl);
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}

	uint32_t px = CTIL_N(host_mtlp_pixel)(10, 10);
	if (px != 0xFF4080FFu) {
		fprintf(stderr, "pixel mismatch: got 0x%08X, expected 0xFF4080FF\n", px);
		CTIL_N(host_mtlp_release)(samp_state);
		CTIL_N(host_mtlp_release)(ds_state);
		CTIL_N(host_mtlp_release)(arg_tbl);
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}

	if (argc > 1 && CTIL_N(host_mtlp_dump)(argv[1]) != 0) {
		fprintf(stderr, "host_mtlp_dump failed\n");
		CTIL_N(host_mtlp_release)(samp_state);
		CTIL_N(host_mtlp_release)(ds_state);
		CTIL_N(host_mtlp_release)(arg_tbl);
		CTIL_N(host_mtlp_close)();
		[pool drain];
		return 1;
	}

	CTIL_N(host_mtlp_image_free)(depth_img);
	CTIL_N(host_mtlp_image_free)(color_img);
	CTIL_N(host_mtlp_release)(samp_state);
	CTIL_N(host_mtlp_release)(ds_state);
	CTIL_N(host_mtlp_release)(arg_tbl);
	CTIL_N(host_mtlp_close)();
	[pool drain];
	printf("mtl_resolute ok\n");
	return 0;
}
