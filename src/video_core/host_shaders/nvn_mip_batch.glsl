// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// The first word of each job is its first workgroup. Unused entries start at UINT_MAX.
#ifdef NVN_MIP_BATCH
uint MipBatchLayer(uint group, uvec4 jobs[NVN_MIP_BATCH]) {
    uint layer = uint(group >= jobs[1].x) + uint(group >= jobs[2].x) + uint(group >= jobs[3].x);
#if NVN_MIP_BATCH == 8
    layer += uint(group >= jobs[4].x) + uint(group >= jobs[5].x) + uint(group >= jobs[6].x) +
             uint(group >= jobs[7].x);
#endif
    return layer;
}
#endif

#ifdef NVN_ASTC_BC_ATLAS
struct AtlasJob {
    uvec4 range; // First decode group, first encode group, width, height.
    uvec4 data;  // ASTC byte offset, tile height, BC offset in 8-byte units, scratch origin.
};

layout(binding = 2, std430) readonly restrict buffer AtlasJobs {
    AtlasJob atlas_jobs[];
};

AtlasJob FindAtlasJob(uint group, uint job_count, uint phase) {
    uint first = 0;
    uint end = job_count;
    while (end - first > 1u) {
        const uint middle = (first + end) / 2u;
        if (atlas_jobs[middle].range[phase] <= group) {
            first = middle;
        } else {
            end = middle;
        }
    }
    return atlas_jobs[first];
}

ivec3 AtlasOrigin(uint packed) {
    return ivec3(packed & 2047u, (packed >> 11u) & 2047u, packed >> 22u);
}
#endif

uvec2 MipBatchInvocation(uint group, uint first_group, uint columns) {
    const uint groups_per_row = (columns + 7u) / 8u;
    const uint local_group = group - first_group;
    return uvec2(local_group % groups_per_row, local_group / groups_per_row) * 8u +
           gl_LocalInvocationID.xy;
}
