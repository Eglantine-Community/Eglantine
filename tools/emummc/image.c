/* SPDX-License-Identifier: GPL-3.0-or-later */
/* image.c - the image's extents written as an Android sparse image ([SIMG]: a 28-byte header, magic ED26FF3Ah,
   version 1.0, 4 KiB blocks; chunks with a 12-byte header, RAW CAC1h and DONT_CARE CAC3h): what no extent and no
   non-zero block of the base image covers is DONT_CARE, which src/dev/storage/sdcard reads as zeros. */
#include "image.h"

#include <stdlib.h>
#include <string.h>

#define BLK 4096u
#define RAW_MAX (16u << 20) /* the bytes of one RAW chunk at most */

static extent *img_add(image *img)
{
    if (img->n == img->cap) {
        img->cap = img->cap ? 2 * img->cap : 64;
        img->e = realloc(img->e, img->cap * sizeof *img->e);
    }
    extent *e = &img->e[img->n++];
    memset(e, 0, sizeof *e);
    return e;
}

static void img_key(extent *e, const uint8_t *key, uint64_t xbase)
{
    if (key) {
        e->enc = 1;
        memcpy(e->key, key, 32);
        e->xbase = xbase;
    }
}

void img_mem(image *img, uint64_t off, uint8_t *buf, uint64_t len, const uint8_t *key, uint64_t xbase)
{
    extent *e = img_add(img);
    e->off = off;
    e->len = len;
    e->mem = buf;
    img_key(e, key, xbase);
}

void img_file(image *img, uint64_t off, const char *path, uint64_t foff, uint64_t fn, uint64_t len,
              const uint8_t *key, uint64_t xbase)
{
    extent *e = img_add(img);
    e->off = off;
    e->len = len;
    e->path = path;
    e->foff = foff;
    e->fn = fn;
    img_key(e, key, xbase);
}

static patch *img_find_patch(image *img, uint64_t off)
{
    for (size_t i = 0; i < img->np; i++)
        if (img->p[i].off == off)
            return &img->p[i];
    return NULL;
}

int img_read_base(image *img, uint64_t off, void *buf, size_t n)
{
    uint8_t *b = buf;
    memset(b, 0, n);
    if (off < img->base_size) {
        size_t m = off + n > img->base_size ? (size_t)(img->base_size - off) : n;
        if (fseeko(img->base, (off_t)off, SEEK_SET) || fread(b, 1, m, img->base) != m)
            return -1;
    }
    for (size_t i = 0; i < img->np; i++) {
        uint64_t s = img->p[i].off;
        if (s + 512 <= off || s >= off + n)
            continue;
        uint64_t lo = s > off ? s : off, hi = s + 512 < off + n ? s + 512 : off + n;
        memcpy(b + (lo - off), img->p[i].d + (lo - s), (size_t)(hi - lo));
    }
    return 0;
}

uint8_t *img_patch(image *img, uint64_t off)
{
    patch *p = img_find_patch(img, off);
    if (p)
        return p->d;
    uint8_t d[512];
    if (img_read_base(img, off, d, sizeof d))
        return NULL;
    if (img->np == img->pcap) {
        img->pcap = img->pcap ? 2 * img->pcap : 16;
        img->p = realloc(img->p, img->pcap * sizeof *img->p);
    }
    p = &img->p[img->np++];
    p->off = off;
    memcpy(p->d, d, 512);
    return p->d;
}

static int ext_cmp(const void *a, const void *b)
{
    const extent *x = a, *y = b;
    return x->off < y->off ? -1 : x->off > y->off;
}

typedef struct {
    FILE *f;
    uint32_t chunks;
    uint64_t at; /* the image bytes written */
} simg_out;

static void put16(uint8_t *p, uint32_t v) { p[0] = (uint8_t)v; p[1] = (uint8_t)(v >> 8); }
static void put32(uint8_t *p, uint32_t v) { put16(p, v & 0xFFFF); put16(p + 2, v >> 16); }

static int chunk(simg_out *o, uint32_t type, uint64_t bytes, const uint8_t *data)
{
    uint8_t h[12] = {0};
    put16(h, type);
    put32(h + 4, (uint32_t)(bytes / BLK));
    put32(h + 8, 12 + (data ? (uint32_t)bytes : 0));
    if (fwrite(h, 1, 12, o->f) != 12 || (data && fwrite(data, 1, (size_t)bytes, o->f) != bytes))
        return -1;
    o->chunks++;
    o->at += bytes;
    return 0;
}

static int gap_to(simg_out *o, uint64_t off)
{
    while (o->at < off) {
        uint64_t n = off - o->at;
        if (n > 0xFFFFF000ull)
            n = 0xFFFFF000ull;
        if (chunk(o, 0xCAC3, n, NULL))
            return -1;
    }
    return 0;
}

/* an extent's bytes LO..LO+N (relative to it; N a multiple of 4000h when encrypted) */
static int ext_bytes(image *img, const extent *e, FILE **cur, const char **curp, uint64_t lo, uint8_t *buf,
                     size_t n)
{
    if (e->mem)
        memcpy(buf, e->mem + lo, n);
    else if (e->path) {
        memset(buf, 0, n);
        if (lo < e->fn) {
            size_t m = lo + n > e->fn ? (size_t)(e->fn - lo) : n;
            if (*curp != e->path) {
                if (*cur)
                    fclose(*cur);
                *cur = fopen(e->path, "rb");
                *curp = e->path;
            }
            if (!*cur || fseeko(*cur, (off_t)(e->foff + lo), SEEK_SET) || fread(buf, 1, m, *cur) != m)
                return -1;
        }
    } else if (img_read_base(img, e->off + lo, buf, n))
        return -1;
    if (e->enc) {
        xts128 x;
        xts128_init(&x, e->key);
        xts128_enc(&x, (e->off + lo - e->xbase) / 0x4000, 0x4000, buf, n);
    }
    return 0;
}

static int img_prepare(image *img, char *err, size_t errn)
{
    /* the base image's non-zero (or patched) blocks, as extents read through the patches */
    if (img->base) {
        uint8_t *b = malloc(BLK);
        uint64_t run = 0;
        int in = 0;
        for (uint64_t off = 0; off < img->base_size; off += BLK) {
            if (img_read_base(img, off, b, BLK)) {
                snprintf(err, errn, "cannot read the base image");
                free(b);
                return -1;
            }
            int nz = 0;
            for (unsigned i = 0; i < BLK && !nz; i++)
                nz = b[i] != 0;
            if (nz && !in) {
                run = off;
                in = 1;
            } else if (!nz && in) {
                img_add(img)->off = run;
                img->e[img->n - 1].len = off - run;
                in = 0;
            }
        }
        if (in) {
            img_add(img)->off = run;
            img->e[img->n - 1].len = (img->base_size - run + BLK - 1) / BLK * BLK;
        }
        free(b);
    }
    qsort(img->e, img->n, sizeof *img->e, ext_cmp);
    for (size_t i = 0; i < img->n; i++) {
        const extent *e = &img->e[i];
        if (e->off % BLK || e->len % BLK || (e->enc && ((e->off - e->xbase) % 0x4000 || e->len % 0x4000))) {
            snprintf(err, errn, "extent %llx+%llx is not aligned", (unsigned long long)e->off,
                     (unsigned long long)e->len);
            return -1;
        }
        if ((i && img->e[i - 1].off + img->e[i - 1].len > e->off) || e->off + e->len > img->size) {
            snprintf(err, errn, "extent %llx+%llx overlaps another or the end", (unsigned long long)e->off,
                     (unsigned long long)e->len);
            return -1;
        }
    }
    return 0;
}

int img_write_raw(image *img, const char *out, char *err, size_t errn)
{
    if (img_prepare(img, err, errn))
        return -1;
    FILE *f = fopen(out, "wb");
    uint8_t *buf = malloc(RAW_MAX);
    FILE *cur = NULL;
    const char *curp = NULL;
    if (!f || !buf) {
        snprintf(err, errn, "cannot write %s", out);
        return -1;
    }
    for (size_t i = 0; i < img->n; i++) {
        const extent *e = &img->e[i];
        for (uint64_t lo = 0; lo < e->len; lo += RAW_MAX) {
            size_t n = e->len - lo > RAW_MAX ? RAW_MAX : (size_t)(e->len - lo);
            if (ext_bytes(img, e, &cur, &curp, lo, buf, n) || fseeko(f, (off_t)(e->off + lo), SEEK_SET) ||
                fwrite(buf, 1, n, f) != n) {
                snprintf(err, errn, "cannot write %s", out);
                return -1;
            }
        }
    }
    if (cur)
        fclose(cur);
    free(buf);
    /* the size: the last byte written */
    uint8_t z = 0;
    if (fseeko(f, (off_t)(img->size - 1), SEEK_SET) || fwrite(&z, 1, 1, f) != 1 || fclose(f)) {
        snprintf(err, errn, "cannot write %s", out);
        return -1;
    }
    return 0;
}

int img_write_simg(image *img, const char *out, char *err, size_t errn)
{
    if (img_prepare(img, err, errn))
        return -1;
    simg_out o = {fopen(out, "wb"), 0, 0};
    if (!o.f) {
        snprintf(err, errn, "cannot write %s", out);
        return -1;
    }
    uint8_t h[28] = {0};
    if (fwrite(h, 1, 28, o.f) != 28)
        goto fail;
    uint8_t *buf = malloc(RAW_MAX);
    FILE *cur = NULL;
    const char *curp = NULL;
    for (size_t i = 0; i < img->n; i++) {
        const extent *e = &img->e[i];
        if (gap_to(&o, e->off))
            goto fail;
        for (uint64_t lo = 0; lo < e->len; lo += RAW_MAX) {
            size_t n = e->len - lo > RAW_MAX ? RAW_MAX : (size_t)(e->len - lo);
            if (ext_bytes(img, e, &cur, &curp, lo, buf, n)) {
                snprintf(err, errn, "cannot read %s", e->path ? e->path : "the base image");
                goto fail;
            }
            if (chunk(&o, 0xCAC1, n, buf))
                goto fail;
        }
    }
    if (cur)
        fclose(cur);
    free(buf);
    if (gap_to(&o, img->size))
        goto fail;
    put32(h, 0xED26FF3Au);
    put16(h + 4, 1);
    put16(h + 6, 0);
    put16(h + 8, 28);
    put16(h + 10, 12);
    put32(h + 12, BLK);
    put32(h + 16, (uint32_t)(img->size / BLK));
    put32(h + 20, o.chunks);
    if (fseeko(o.f, 0, SEEK_SET) || fwrite(h, 1, 28, o.f) != 28 || fclose(o.f))
        goto fail2;
    return 0;
fail:
    fclose(o.f);
fail2:
    if (!err[0])
        snprintf(err, errn, "cannot write %s", out);
    return -1;
}
