// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <initializer_list>
#include <new>
#include <span>
#include <stdexcept>
#include <utility>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "video_core/texture_cache/dirty_layers.h"
#include "video_core/texture_cache/image_base.h"
#include "video_core/texture_cache/layer_upload.h"
#include "video_core/texture_cache/util.h"

using VideoCommon::DirtyLayerList;
using VideoCommon::ImageBase;
using VideoCommon::ImageFlagBits;
using VideoCommon::ImageInfo;
using VideoCommon::ImageType;
using VideoCommon::MergeDirtyLayers;
using VideoCommon::NullImageParams;
using VideoCommon::UploadDirtyLayers;
using VideoCommon::UploadsImageByLayer;
using VideoCore::Surface::PixelFormat;

namespace {

std::vector<u64> Bitmap(u32 num_layers, std::initializer_list<u32> layers) {
    std::vector<u64> bitmap((num_layers + 63) / 64);
    for (const u32 layer : layers) {
        bitmap[layer / 64] |= u64{1} << (layer % 64);
    }
    return bitmap;
}

void MarkLayer(std::vector<u64>& bitmap, bool& cpu_modified, u32 num_layers, u32 layer) {
    if (cpu_modified && bitmap.empty()) {
        return;
    }
    if (!cpu_modified) {
        cpu_modified = true;
        bitmap.assign((num_layers + 63) / 64, 0);
    }
    bitmap[layer / 64] |= u64{1} << (layer % 64);
}

ImageInfo PlainArrayInfo() {
    ImageInfo info;
    info.format = PixelFormat::BC7_UNORM;
    info.type = ImageType::e2D;
    info.size = {512, 512, 1};
    info.resources.levels = 1;
    info.resources.layers = 128;
    info.layer_stride = VideoCommon::CalculateLayerStride(info);
    return info;
}

ImageBase MakeImage(const ImageInfo& info) {
    ImageBase image{NullImageParams{}};
    image.info = info;
    image.guest_size_bytes = VideoCommon::CalculateGuestSizeInBytes(info);
    return image;
}

}

TEST_CASE("Dirty layers: a subset is uploaded and the bitmap taken",
          "[video_core][texture_cache][dirty_layers]") {
    auto bitmap = Bitmap(70, {1, 3, 65});
    bool cpu_modified = false;
    std::vector<u32> uploaded;
    const bool result = UploadDirtyLayers(
        bitmap, 70, [&] { return cpu_modified && bitmap.empty(); },
        [&](std::span<const u32> layers) { uploaded.assign(layers.begin(), layers.end()); });
    CHECK(result);
    CHECK(uploaded == std::vector<u32>{1, 3, 65});
    CHECK(bitmap.empty());
}

TEST_CASE("Dirty layers: none or all of them leave the upload to the whole image",
          "[video_core][texture_cache][dirty_layers]") {
    for (const bool all : {false, true}) {
        auto bitmap = all ? Bitmap(3, {0, 1, 2}) : Bitmap(3, {});
        bool cpu_modified = false;
        bool called = false;
        const bool result = UploadDirtyLayers(
            bitmap, 3, [&] { return cpu_modified && bitmap.empty(); },
            [&](std::span<const u32>) { called = true; });
        CHECK_FALSE(result);
        CHECK_FALSE(called);
        CHECK(bitmap.empty());
    }
}

TEST_CASE("Dirty layers: a write during a successful upload stays for the next refresh",
          "[video_core][texture_cache][dirty_layers]") {
    auto bitmap = Bitmap(8, {2, 5});
    bool cpu_modified = false;
    const bool result = UploadDirtyLayers(
        bitmap, 8, [&] { return cpu_modified && bitmap.empty(); },
        [&](std::span<const u32>) { MarkLayer(bitmap, cpu_modified, 8, 6); });
    CHECK(result);
    CHECK(cpu_modified);
    CHECK(bitmap == Bitmap(8, {6}));
}

TEST_CASE("Dirty layers: an upload that fails keeps its layers for the retry",
          "[video_core][texture_cache][dirty_layers]") {
    SECTION("No write during the upload") {
        auto bitmap = Bitmap(8, {2, 5});
        bool cpu_modified = false;
        CHECK_THROWS_AS(UploadDirtyLayers(
                            bitmap, 8, [&] { return cpu_modified && bitmap.empty(); },
                            [](std::span<const u32>) { throw std::bad_alloc{}; }),
                        std::bad_alloc);
        CHECK(bitmap == Bitmap(8, {2, 5}));
        cpu_modified = true;
        std::vector<u32> uploaded;
        CHECK(UploadDirtyLayers(
            bitmap, 8, [&] { return cpu_modified && bitmap.empty(); },
            [&](std::span<const u32> layers) { uploaded.assign(layers.begin(), layers.end()); }));
        CHECK(uploaded == std::vector<u32>{2, 5});
    }
    SECTION("A layer written during the upload is kept too") {
        auto bitmap = Bitmap(8, {2, 5});
        bool cpu_modified = false;
        CHECK_THROWS_AS(
            UploadDirtyLayers(
                bitmap, 8, [&] { return cpu_modified && bitmap.empty(); },
                [&](std::span<const u32>) {
                    MarkLayer(bitmap, cpu_modified, 8, 6);
                    throw std::bad_alloc{};
                }),
            std::bad_alloc);
        CHECK(bitmap == Bitmap(8, {2, 5, 6}));
    }
    SECTION("The whole image marked dirty during the upload stays whole") {
        auto bitmap = Bitmap(8, {2, 5});
        bool cpu_modified = false;
        CHECK_THROWS_AS(
            UploadDirtyLayers(
                bitmap, 8, [&] { return cpu_modified && bitmap.empty(); },
                [&](std::span<const u32>) {
                    cpu_modified = true;
                    bitmap.clear();
                    throw std::bad_alloc{};
                }),
            std::bad_alloc);
        CHECK(bitmap.empty());
    }
}

TEST_CASE("Dirty layers: any exception gives the layers back",
          "[video_core][texture_cache][dirty_layers]") {
    auto bitmap = Bitmap(8, {1, 4});
    bool cpu_modified = false;
    CHECK_THROWS_AS(UploadDirtyLayers(
                        bitmap, 8, [&] { return cpu_modified && bitmap.empty(); },
                        [](std::span<const u32>) { throw std::runtime_error{"lost"}; }),
                    std::runtime_error);
    CHECK(bitmap == Bitmap(8, {1, 4}));
}

TEST_CASE("Dirty layers: a bitmap shorter than the layers",
          "[video_core][texture_cache][dirty_layers]") {
    std::vector<u64> bitmap{u64{1} << 3};
    CHECK(DirtyLayerList(bitmap, 70) == std::vector<u32>{3});
    std::vector<u64> into{1};
    std::vector<u64> words{2, 4};
    MergeDirtyLayers(into, words);
    CHECK(into == std::vector<u64>{3, 4});
}

TEST_CASE("Layer uploads: a plain 2D color array of 32 MiB uploads only dirty layers",
          "[video_core][texture_cache][layer_upload]") {
    const ImageInfo info = PlainArrayInfo();
    const ImageBase image = MakeImage(info);
    REQUIRE(image.guest_size_bytes == (u64{32} << 20));
    CHECK(UploadsImageByLayer(image));

    ImageBase smaller = image;
    smaller.guest_size_bytes -= 1;
    CHECK_FALSE(UploadsImageByLayer(smaller));

    for (const ImageFlagBits excluded :
         {ImageFlagBits::Converted, ImageFlagBits::TrimmedLevels,
          ImageFlagBits::AsynchronousDecode, ImageFlagBits::Rescaled}) {
        ImageBase blocked = image;
        blocked.flags = excluded;
        CHECK_FALSE(UploadsImageByLayer(blocked));
    }
    for (const ImageFlagBits excluded :
         {ImageFlagBits::Unbacked, ImageFlagBits::Sparse, ImageFlagBits::Remapped}) {
        ImageBase blocked = image;
        blocked.flags = excluded;
        CHECK_FALSE(UploadsImageByLayer(blocked));
    }

    ImageBase sparse_layers = image;
    sparse_layers.flags = ImageFlagBits::SparseLayers;
    CHECK(UploadsImageByLayer(sparse_layers));

    ImageBase modified = image;
    modified.info.num_samples = 2;
    CHECK_FALSE(UploadsImageByLayer(modified));
    modified = image;
    modified.info.size.depth = 2;
    CHECK_FALSE(UploadsImageByLayer(modified));
    modified = image;
    modified.info.type = ImageType::e1D;
    CHECK_FALSE(UploadsImageByLayer(modified));
    modified = image;
    modified.info.type = ImageType::e3D;
    CHECK_FALSE(UploadsImageByLayer(modified));
    modified = image;
    modified.info.resources.layers = 1;
    CHECK_FALSE(UploadsImageByLayer(modified));
    modified = image;
    modified.info.layer_stride += 256;
    CHECK_FALSE(UploadsImageByLayer(modified));
    modified = image;
    modified.info.is_sparse = true;
    CHECK_FALSE(UploadsImageByLayer(modified));
    modified = image;
    modified.info.format = PixelFormat::D32_FLOAT;
    CHECK_FALSE(UploadsImageByLayer(modified));
}

TEST_CASE("Layer uploads: accelerated arrays keep their 64 MiB floor",
          "[video_core][texture_cache][layer_upload]") {
    ImageBase accelerated = MakeImage(PlainArrayInfo());
    accelerated.flags = ImageFlagBits::AcceleratedUpload;
    accelerated.guest_size_bytes = (u64{64} << 20) - 1;
    CHECK_FALSE(UploadsImageByLayer(accelerated));
    accelerated.guest_size_bytes = u64{64} << 20;
    CHECK(UploadsImageByLayer(accelerated));

    accelerated.flags = ImageFlagBits::AcceleratedUpload | ImageFlagBits::Remapped;
    CHECK_FALSE(UploadsImageByLayer(accelerated));
    accelerated.flags = ImageFlagBits::AcceleratedUpload | ImageFlagBits::Sparse;
    CHECK_FALSE(UploadsImageByLayer(accelerated));
    accelerated.flags = ImageFlagBits::AcceleratedUpload | ImageFlagBits::Unbacked;
    CHECK_FALSE(UploadsImageByLayer(accelerated));
}
