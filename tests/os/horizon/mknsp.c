/* SPDX-License-Identifier: GPL-3.0-or-later */
/* mknsp - the synthetic dumps the tests of src/os/horizon/loader/dump.lisp read: no key and no content of a
   console or of a game. The keys are made up (byte i of key K is K*16+i), the ExeFS is the fixtures' (mkfix.cmake:
   main.npdm, rtld, main, subsdk0), the RomFS two files laid out as src/os/horizon/fs/romfs.lisp builds a folder's.

     mknsp EXEFS OUT

   writes into OUT:
     nsp.keys       header_key, key_area_key_application_03 and titlekek_03, as Lockpick_RCM names them, and two
                    other lines (upper case, spaces, a CR) that a reader steps over
     derive.keys    no derived key: master_key_00 and _03 and the sources they are made from ([HACTOOL] pki.c)
     nohdr.keys     no header_key and nothing to make it
     wrong.keys     a header_key that is not the one the headers are encrypted with
     notkek.keys    no titlekek_03 and nothing to make it
     title.keys     the program's rights ID and its title key, encrypted
     wrongtk.keys   the same rights ID with another title key
     game.nsp       the program's NCA (title 0100000000001234, master key generation 3, a rights ID: its title key in
                    the common ticket beside it), a second program's (title ...1235, the bigger), a Control NCA
     notik.nsp      the program's NCA without its ticket: title.keys has its key
     personal.nsp   with a personalized ticket in place of the common one
     game.xci       a gamecard's: its root HFS0's "secure" partition holds the program's NCA, its key in the key area
     keyarea.xci    the same after a card key area of 1000h bytes
     update.nsp     an update's Program NCA of the same title (and its ticket): its ExeFS adds subsdk1, its RomFS is
                    the base's section through a relocation table where they are the same (the IVFC levels and the
                    two files' data differ), its own bytes in two runs of AES-CTR-EX generations (5 and 9)
     sparse.nsp     the program's NCA made sparse (and its ticket): of its RomFS section it holds only the parts
                    update.nsp reads, of its ExeFS all, each part away from its place in the section
     sparse0.nsp    the same holding none of its ExeFS, as a game whose update holds it
     sparsenotik.nsp  sparse.nsp without its ticket
     romfs.bin      the program's RomFS as it reads, decrypted
     romfs-upd.bin  the RomFS with the update laid over it
   The NCAs are named by a digit 32 times (a: the program, b: the second program, c: the Control NCA, d: the
   gamecard's program, e: the update's, f and g: the sparse programs), not by their SHA-256 as a dump's are, so
   that no name follows the fixtures' bytes. Every hash is right: ScarletNX's extraction (hactool) reads these dumps back.
   The NCAs are NCA3s: the header AES-XTS (sectors of 200h, the big-endian tweak), the sections AES-CTR (the counter's
   upper half the section header's 8 bytes at 140h reversed, then the offset in the NCA / 16), as [SWITCHBREW] "NCA"
   and [HACTOOL] nca.c have them. The ciphers are tools/emummc's (crypt.c), checked by the test tools_emummc. */
#include "crypt.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define PFS_BLOCK 0x1000 /* an ExeFS's hash block */
#define IVFC_LOG2 14      /* a RomFS's IVFC blocks: 4000h bytes */

static void w16(uint8_t *p, uint32_t v) { p[0] = (uint8_t)v; p[1] = (uint8_t)(v >> 8); }
static void w32(uint8_t *p, uint32_t v) { w16(p, v & 0xFFFF); w16(p + 2, v >> 16); }
static void w64(uint8_t *p, uint64_t v) { w32(p, (uint32_t)v); w32(p + 4, (uint32_t)(v >> 32)); }

static void key_of(int k, uint8_t *out, int n)
{
    for (int i = 0; i < n; i++)
        out[i] = (uint8_t)(k * 16 + i);
}

static void die(const char *what, const char *path)
{
    fprintf(stderr, "mknsp: %s %s\n", what, path);
    exit(1);
}

/* a growing buffer */
typedef struct {
    uint8_t *b;
    size_t n, cap;
} buf;

static void put(buf *o, const void *p, size_t n)
{
    if (o->n + n > o->cap) {
        o->cap = (o->n + n) * 2 + 4096;
        o->b = realloc(o->b, o->cap);
        if (!o->b)
            die("out of memory", "");
    }
    if (p)
        memcpy(o->b + o->n, p, n);
    else
        memset(o->b + o->n, 0, n);
    o->n += n;
}

static void pad_to(buf *o, size_t align)
{
    while (o->n % align)
        put(o, NULL, 1);
}

static uint8_t *slurp(const char *path, size_t *n)
{
    FILE *f = fopen(path, "rb");
    if (!f)
        die("cannot read", path);
    fseek(f, 0, SEEK_END);
    long k = ftell(f);
    fseek(f, 0, SEEK_SET);
    uint8_t *b = malloc((size_t)k + 1);
    if (fread(b, 1, (size_t)k, f) != (size_t)k)
        die("cannot read", path);
    fclose(f);
    *n = (size_t)k;
    return b;
}

static void spit(const char *dir, const char *name, const void *p, size_t n)
{
    char path[1024];
    snprintf(path, sizeof path, "%s/%s", dir, name);
    FILE *f = fopen(path, "wb");
    if (!f || fwrite(p, 1, n, f) != n || fclose(f))
        die("cannot write", path);
}

/* ---- a partition: PFS0 or HFS0 ---- */

typedef struct {
    const char *name;
    const uint8_t *data;
    size_t size;
} file;

static buf partition(int hfs, const file *fs, int n)
{
    buf o = {0}, names = {0};
    size_t esz = hfs ? 0x40 : 0x18;
    for (int i = 0; i < n; i++)
        put(&names, fs[i].name, strlen(fs[i].name) + 1);
    pad_to(&names, 0x20);
    uint8_t h[16] = {0};
    memcpy(h, hfs ? "HFS0" : "PFS0", 4);
    w32(h + 4, (uint32_t)n);
    w32(h + 8, (uint32_t)names.n);
    put(&o, h, 16);
    uint64_t off = 0;
    size_t name_at = 0;
    for (int i = 0; i < n; i++) {
        uint8_t e[0x40] = {0};
        w64(e, off);
        w64(e + 8, fs[i].size);
        w32(e + 16, (uint32_t)name_at);
        if (hfs) {
            uint32_t hashed = fs[i].size < 0x200 ? (uint32_t)fs[i].size : 0x200;
            w32(e + 20, hashed);
            sha256(fs[i].data, hashed, e + 32);
        }
        put(&o, e, esz);
        name_at += strlen(fs[i].name) + 1;
        off += fs[i].size;
    }
    put(&o, names.b, names.n);
    for (int i = 0; i < n; i++)
        put(&o, fs[i].data, fs[i].size);
    free(names.b);
    return o;
}

/* ---- a RomFS as src/os/horizon/fs/romfs.lisp builds the folder {a.txt, b/c.txt} ---- */

static uint32_t romfs_hash(uint32_t parent, const char *name)
{
    uint32_t h = parent ^ 123456789u;
    for (const char *c = name; *c; c++)
        h = ((h >> 5) | (h << 27)) ^ (uint8_t)*c;
    return h;
}

static buf make_romfs(const char *a, const char *c)
{
    /* folders: the root (table offset 0), b (18h); files: a.txt (0), b/c.txt (28h); three buckets each */
    uint8_t m[0xEC];
    memset(m, 0, sizeof m);
    const uint32_t dhash = 0x50, dtab = 0x5C, fhash = 0x90, ftab = 0x9C, end = 0xEC, data = 0x200;
    memset(m + dhash, 0xFF, 12);
    memset(m + fhash, 0xFF, 12);
    size_t alen = strlen(a), clen = strlen(c);
    uint64_t aat = 0, cat = (alen + 15) & ~(size_t)15;
    /* the files, in order, each into the head of its bucket */
    struct { uint32_t off, parent; const char *name; uint64_t at, size; } f[2] = {
        {0x00, 0x00, "a.txt", aat, alen}, {0x28, 0x18, "c.txt", cat, clen}};
    for (int i = 0; i < 2; i++) {
        uint8_t *e = m + ftab + f[i].off;
        uint32_t b = romfs_hash(f[i].parent, f[i].name) % 3;
        w32(e, f[i].parent);
        w32(e + 4, 0xFFFFFFFF);
        w64(e + 8, f[i].at);
        w64(e + 16, f[i].size);
        memcpy(e + 24, m + fhash + 4 * b, 4);
        w32(m + fhash + 4 * b, f[i].off);
        w32(e + 28, 5);
        memcpy(e + 32, f[i].name, 5);
    }
    /* the folders: the root (its first folder b, its first file a.txt), then b (its file c.txt) */
    struct { uint32_t off, parent, child, file; const char *name; } d[2] = {
        {0x00, 0x00, 0x18, 0x00, ""}, {0x18, 0x00, 0xFFFFFFFF, 0x28, "b"}};
    for (int i = 0; i < 2; i++) {
        uint8_t *e = m + dtab + d[i].off;
        uint32_t b = romfs_hash(d[i].parent, d[i].name) % 3;
        w32(e, d[i].parent);
        w32(e + 4, 0xFFFFFFFF);
        w32(e + 8, d[i].child);
        w32(e + 12, d[i].file);
        memcpy(e + 16, m + dhash + 4 * b, 4);
        w32(m + dhash + 4 * b, d[i].off);
        w32(e + 20, (uint32_t)strlen(d[i].name));
        memcpy(e + 24, d[i].name, strlen(d[i].name));
    }
    uint64_t hdr[10] = {0x50, dhash, 12, dtab, 0x34, fhash, 12, ftab, 0x50, data};
    for (int i = 0; i < 10; i++)
        w64(m + 8 * i, hdr[i]);
    buf o = {0};
    put(&o, m, end);
    pad_to(&o, data);
    put(&o, a, alen);
    put(&o, NULL, cat - alen);
    put(&o, c, clen);
    return o;
}

/* ---- keys ---- */

static uint8_t header_key[32], kak3[16], titlekek3[16], master0[16], master3[16];
static uint8_t kek_src[16], key_src[16], kak_src[16], tkek_src[16], hkek_src[16], hkey_src[32];

static void dec16(const uint8_t key[16], const uint8_t *in, uint8_t *out)
{
    aes128 a;
    aes128_init(&a, key);
    memcpy(out, in, 16);
    aes128_dec(&a, out);
}

/* [HACTOOL] pki.c generate_kek: MASTER decrypts the KEK source, that decrypts SRC, that decrypts the key source */
static void kek(const uint8_t *src, const uint8_t *master, uint8_t *out)
{
    uint8_t k1[16], k2[16];
    dec16(master, kek_src, k1);
    dec16(k1, src, k2);
    dec16(k2, key_src, out);
}

static void make_keys(void)
{
    key_of(20, master0, 16);
    key_of(21, master3, 16);
    key_of(22, kek_src, 16);
    key_of(23, key_src, 16);
    key_of(24, kak_src, 16);
    key_of(25, tkek_src, 16);
    key_of(26, hkek_src, 16);
    key_of(27, hkey_src, 32);
    kek(kak_src, master3, kak3);
    dec16(master3, tkek_src, titlekek3);
    uint8_t hkek[16];
    kek(hkek_src, master0, hkek);
    dec16(hkek, hkey_src, header_key);
    dec16(hkek, hkey_src + 16, header_key + 16);
}

static void hex(FILE *f, const uint8_t *p, int n)
{
    for (int i = 0; i < n; i++)
        fprintf(f, "%02x", p[i]);
}

static void key_line(FILE *f, const char *name, const uint8_t *p, int n)
{
    fprintf(f, "%s = ", name);
    hex(f, p, n);
    fprintf(f, "\n");
}

static FILE *keys_file(const char *dir, const char *name)
{
    char path[1024];
    snprintf(path, sizeof path, "%s/%s", dir, name);
    FILE *f = fopen(path, "w");
    if (!f)
        die("cannot write", path);
    return f;
}

static void write_keys(const char *dir)
{
    uint8_t other[16], wrong[32];
    key_of(30, other, 16);
    key_of(31, wrong, 32);
    FILE *f = keys_file(dir, "nsp.keys");
    fprintf(f, "  TSEC_KEY   =  ");
    hex(f, other, 16);
    fprintf(f, "  \r\n");
    key_line(f, "header_key", header_key, 32);
    key_line(f, "key_area_key_application_03", kak3, 16);
    key_line(f, "titlekek_03", titlekek3, 16);
    fprintf(f, "header_key_source = 00\n");
    fclose(f);
    f = keys_file(dir, "derive.keys");
    key_line(f, "master_key_00", master0, 16);
    key_line(f, "master_key_03", master3, 16);
    key_line(f, "aes_kek_generation_source", kek_src, 16);
    key_line(f, "aes_key_generation_source", key_src, 16);
    key_line(f, "key_area_key_application_source", kak_src, 16);
    key_line(f, "titlekek_source", tkek_src, 16);
    key_line(f, "header_kek_source", hkek_src, 16);
    key_line(f, "header_key_source", hkey_src, 32);
    fclose(f);
    f = keys_file(dir, "nohdr.keys");
    key_line(f, "key_area_key_application_03", kak3, 16);
    key_line(f, "titlekek_03", titlekek3, 16);
    fclose(f);
    f = keys_file(dir, "wrong.keys");
    key_line(f, "header_key", wrong, 32);
    key_line(f, "key_area_key_application_03", kak3, 16);
    key_line(f, "titlekek_03", titlekek3, 16);
    fclose(f);
    f = keys_file(dir, "notkek.keys");
    key_line(f, "header_key", header_key, 32);
    key_line(f, "key_area_key_application_03", kak3, 16);
    fclose(f);
}

/* ---- NCAs ---- */

typedef struct {
    buf plain;        /* the section's bytes as they read */
    int hash;         /* 2 a PFS0, 3 a RomFS */
    uint64_t at;      /* the PFS0's or the RomFS's offset in the section */
    uint64_t size;
    uint8_t master[32];               /* the PFS0's hash table's SHA-256, or the IVFC level 1's */
    uint64_t table_size;              /* a PFS0's hash table's bytes */
    uint64_t level_at[6], level_size[6];  /* a RomFS's IVFC levels */
    uint8_t ctr[8];   /* the section header's counter bytes at 140h */
    /* an update's (AES-CTR-EX): its data's runs (offset, generation), then its tables at TABLES */
    int ex;
    uint64_t tables, reloc_n, sub_n, sub_at;
    uint64_t run_at[4], run_end;
    uint32_t run_gen[4];
    int runs;
    uint64_t rel[64][3]; /* its relocation entries: virtual offset, physical offset, storage */
} section;

typedef struct {
    uint64_t title;
    uint8_t type;
    const uint8_t *rights; /* NULL: the key area's */
    const uint8_t *key;    /* the sections' AES-CTR key */
    section *s[2];
} nca_spec;

/* the counter of the block at offset X of the NCA, of section S, GEN in its bytes 4 to 7 when EX */
static void counter(const section *s, uint64_t x, int ex, uint32_t gen, uint8_t c[16])
{
    for (int i = 0; i < 8; i++)
        c[i] = s->ctr[7 - i];
    if (ex) {
        c[4] = (uint8_t)(gen >> 24);
        c[5] = (uint8_t)(gen >> 16);
        c[6] = (uint8_t)(gen >> 8);
        c[7] = (uint8_t)gen;
    }
    for (int i = 0; i < 8; i++)
        c[15 - i] = (uint8_t)((x >> 4) >> (8 * i));
}

/* the NCA of N, its header not yet encrypted (SEAL) */
static buf make_nca_plain(const nca_spec *n)
{
    buf o = {0};
    put(&o, NULL, 0xC00);
    uint64_t start[2] = {0}, end[2] = {0};
    for (int i = 0; i < 2; i++) {
        if (!n->s[i])
            continue;
        start[i] = o.n;
        put(&o, n->s[i]->plain.b, n->s[i]->plain.n);
        pad_to(&o, 0x200);
        end[i] = o.n;
    }
    uint8_t *h = o.b;
    memcpy(h + 0x200, "NCA3", 4);
    h[0x205] = n->type;
    h[0x206] = 2;
    h[0x220] = 4; /* the larger, less one: generation 3 */
    w64(h + 0x208, o.n);
    w64(h + 0x210, n->title);
    if (n->rights)
        memcpy(h + 0x230, n->rights, 16);
    else {
        aes128 a;
        aes128_init(&a, kak3);
        memcpy(h + 0x320, n->key, 16);
        aes128_enc(&a, h + 0x320);
    }
    aes128 ck;
    aes128_init(&ck, n->key);
    for (int i = 0; i < 2; i++) {
        section *s = n->s[i];
        if (!s)
            continue;
        w32(h + 0x240 + 0x10 * i, (uint32_t)(start[i] / 0x200));
        w32(h + 0x244 + 0x10 * i, (uint32_t)(end[i] / 0x200));
        uint8_t *fh = h + 0x400 + 0x200 * i;
        w16(fh, 2);
        fh[2] = s->hash == 2 ? 1 : 0;
        fh[3] = (uint8_t)s->hash;
        fh[4] = s->ex ? 4 : 3;
        if (s->hash == 2) {
            memcpy(fh + 8, s->master, 32);
            w32(fh + 0x28, PFS_BLOCK);
            w32(fh + 0x2C, 2);
            w64(fh + 0x38, s->table_size);
            w64(fh + 0x40, s->at);
            w64(fh + 0x48, s->size);
        } else {
            memcpy(fh + 8, "IVFC", 4);
            w32(fh + 0xC, 0x20000);
            w32(fh + 0x10, 0x20);
            w32(fh + 0x14, 7);
            for (int l = 0; l < 6; l++) {
                w64(fh + 0x18 + 0x18 * l, s->level_at[l]);
                w64(fh + 0x20 + 0x18 * l, s->level_size[l]);
                w32(fh + 0x28 + 0x18 * l, IVFC_LOG2);
            }
            memcpy(fh + 0xC8, s->master, 32);
        }
        memcpy(fh + 0x140, s->ctr, 8);
        uint8_t *d = o.b + start[i], c[16];
        uint64_t len = end[i] - start[i];
        if (!s->ex) {
            counter(s, start[i], 0, 0, c);
            aes128_ctr(&ck, c, d, len);
        } else {
            w64(fh + 0x100, s->tables);
            w64(fh + 0x108, 0x8000);
            memcpy(fh + 0x110, "BKTR", 4);
            w32(fh + 0x114, 1);
            w32(fh + 0x118, (uint32_t)s->reloc_n);
            w64(fh + 0x120, s->sub_at);
            w64(fh + 0x128, 0x8000);
            memcpy(fh + 0x130, "BKTR", 4);
            w32(fh + 0x134, 1);
            w32(fh + 0x138, (uint32_t)s->sub_n);
            /* the data's runs, each of its generation; past the last (and the tables) the section's own counter */
            for (int r = 0; r < s->runs; r++) {
                uint64_t a = s->run_at[r], b = r + 1 < s->runs ? s->run_at[r + 1] : s->run_end;
                counter(s, start[i] + a, 1, s->run_gen[r], c);
                aes128_ctr(&ck, c, d + a, b - a);
            }
            counter(s, start[i] + s->run_end, 0, 0, c);
            aes128_ctr(&ck, c, d + s->run_end, len - s->run_end);
        }
        sha256(fh, 0x200, h + 0x280 + 0x20 * i);
    }
    return o;
}

/* the header of the NCA O encrypted with header_key */
static void seal(buf *o)
{
    xts128 x;
    xts128_init(&x, header_key);
    xts128_enc(&x, 0, 0x200, o->b, 0xC00);
}

static buf make_nca(const nca_spec *n)
{
    buf o = make_nca_plain(n);
    seal(&o);
    return o;
}

static uint32_t r32(const uint8_t *p) { return p[0] | p[1] << 8 | p[2] << 16 | (uint32_t)p[3] << 24; }

/* N made sparse ([SWITCHBREW] "NCA", SparseInfo; [EDEN] fssystem_nca_file_system_driver.cpp, CreateSparseStorage):
   the NCA make_nca makes, its header's sections where they are there, of which the file holds only some parts: of
   section 1 those the update's section UPD reads from it (its relocation entries of storage 0), of section 0 all
   when EXEFS_HELD, else none. A section's parts are packed from its data's offset (section 1's first, so that no
   part lies at its place), each the bytes it had in the full NCA: it decrypts with the counter of its place in the
   section. Then its table (an L1 node and one entry set of relocation entries: virtual offset, offset in the data,
   storage 0 held or 1 not), AES-CTR with the counter of its place in the NCA, generation 2 << 16 in the counter's
   bytes 4 to 7. A section of no part has no table, its data's offset the file's end. */
static buf make_sparse_nca(const nca_spec *n, int exefs_held, const section *upd)
{
    buf full = make_nca_plain(n);
    uint8_t *h = full.b;
    aes128 ck;
    aes128_init(&ck, n->key);
    buf o = {0};
    put(&o, NULL, 0xC00);
    for (int pass = 0; pass < 2; pass++) {
        int i = 1 - pass;
        uint8_t *fh = h + 0x400 + 0x200 * i;
        uint64_t start = (uint64_t)r32(h + 0x240 + 0x10 * i) * 0x200, size = r32(h + 0x244 + 0x10 * i) * 0x200ull - start;
        uint64_t e[64][3];
        uint64_t ne = 0;
        if (i == 1)
            for (; ne < upd->reloc_n; ne++) {
                e[ne][0] = upd->rel[ne][0];
                e[ne][2] = upd->rel[ne][2] == 0 ? 0 : 1;
            }
        else if (exefs_held) {
            e[0][0] = 0;
            e[0][2] = 0;
            ne = 1;
        }
        memset(fh + 0x148, 0, 0x30);
        memcpy(fh + 0x158, "BKTR", 4);
        w32(fh + 0x15C, 1);
        w32(fh + 0x160, (uint32_t)ne);
        w16(fh + 0x170, 2);
        if (ne == 0)
            continue;
        pad_to(&o, 0x200);
        uint64_t data = o.n, held = 0;
        for (uint64_t k = 0; k < ne; k++) {
            uint64_t a = e[k][0], b = k + 1 < ne ? e[k + 1][0] : size;
            e[k][1] = e[k][2] == 0 ? held : 0;
            if (e[k][2] == 0) {
                put(&o, full.b + start + a, b - a);
                held += b - a;
            }
        }
        pad_to(&o, 0x200);
        uint64_t table = o.n - data;
        uint8_t node[0x8000];
        memset(node, 0, sizeof node);
        w32(node + 4, 1);
        w64(node + 8, size);
        w32(node + 0x4004, (uint32_t)ne);
        w64(node + 0x4008, size);
        for (uint64_t k = 0; k < ne; k++) {
            w64(node + 0x4010 + 0x14 * k, e[k][0]);
            w64(node + 0x4018 + 0x14 * k, e[k][1]);
            w32(node + 0x4020 + 0x14 * k, (uint32_t)e[k][2]);
        }
        uint8_t c[16];
        for (int b = 0; b < 8; b++)
            c[b] = fh[0x147 - b];
        c[4] = 0;
        c[5] = 2;
        c[6] = 0;
        c[7] = 0;
        for (int b = 0; b < 8; b++)
            c[15 - b] = (uint8_t)((o.n >> 4) >> (8 * b));
        aes128_ctr(&ck, c, node, sizeof node);
        put(&o, node, sizeof node);
        w64(fh + 0x148, table);
        w64(fh + 0x150, sizeof node);
        w64(fh + 0x168, data);
    }
    for (int i = 0; i < 2; i++) {
        uint8_t *fh = h + 0x400 + 0x200 * i;
        if (r32(fh + 0x160) == 0)
            w64(fh + 0x168, o.n);
        sha256(fh, 0x200, h + 0x280 + 0x20 * i);
    }
    w64(h + 0x208, o.n);
    memcpy(o.b, h, 0xC00);
    free(full.b);
    seal(&o);
    return o;
}

/* an NCA's file name: 32 hex digits, as a dump's (whose are the first 16 bytes of the NCA's SHA-256), here the
   digit D 32 times, so that the names do not follow the fixtures' bytes (the assembler's and linker's versions) */
static void nca_name(char d, const char *suffix, char out[64])
{
    memset(out, d, 32);
    snprintf(out + 32, 32, "%s", suffix);
}

static section exefs_section(const char *dir, int extra)
{
    static const char *names[] = {"main.npdm", "rtld", "main", "subsdk0"};
    file fs[5];
    uint8_t *data[5];
    char path[1024];
    for (int i = 0; i < 4; i++) {
        snprintf(path, sizeof path, "%s/%s", dir, names[i]);
        data[i] = slurp(path, &fs[i].size);
        fs[i].name = names[i];
        fs[i].data = data[i];
    }
    int n = 4;
    if (extra) {
        fs[4] = fs[3];
        fs[4].name = "subsdk1";
        n = 5;
    }
    buf p = partition(0, fs, n);
    section s = {0};
    /* HierarchicalSha256: the hash table at 0, a SHA-256 of each block of the PFS0 (the last one as long as it is),
       the master hash the table's */
    size_t blocks = (p.n + PFS_BLOCK - 1) / PFS_BLOCK;
    if (blocks * 32 > 0x200)
        die("the ExeFS is too big for the hash table's 200h bytes:", dir);
    put(&s.plain, NULL, 0x200);
    for (size_t b = 0; b < blocks; b++) {
        size_t k = p.n - b * PFS_BLOCK < PFS_BLOCK ? p.n - b * PFS_BLOCK : PFS_BLOCK;
        sha256(p.b + b * PFS_BLOCK, k, s.plain.b + 32 * b);
    }
    s.table_size = blocks * 32;
    sha256(s.plain.b, s.table_size, s.master);
    put(&s.plain, p.b, p.n);
    s.hash = 2;
    s.at = 0x200;
    s.size = p.n;
    for (int i = 0; i < 8; i++)
        s.ctr[i] = (uint8_t)(0x11 * (i + 1));
    for (int i = 0; i < 4; i++)
        free(data[i]);
    free(p.b);
    return s;
}

static section romfs_section(const buf *romfs)
{
    /* HierarchicalIntegrity: six levels, the sixth the RomFS, each level before it the SHA-256s of the next one's
       blocks of 2^IVFC_LOG2 bytes (the last block padded with zeros); the master hash the first level's block's;
       each level at a multiple of the block size */
    section s = {0};
    const uint64_t bs = (uint64_t)1 << IVFC_LOG2;
    uint64_t size[6];
    size[5] = romfs->n;
    for (int l = 4; l >= 0; l--)
        size[l] = (size[l + 1] + bs - 1) / bs * 32;
    uint64_t at = 0;
    for (int l = 0; l < 6; l++) {
        s.level_at[l] = at;
        s.level_size[l] = size[l];
        at += (size[l] + bs - 1) / bs * bs;
    }
    put(&s.plain, NULL, at);
    memcpy(s.plain.b + s.level_at[5], romfs->b, romfs->n);
    uint8_t *block = malloc(bs);
    for (int l = 5; l >= 0; l--)
        for (uint64_t o = 0; o < size[l]; o += bs) {
            memset(block, 0, bs);
            memcpy(block, s.plain.b + s.level_at[l] + o, size[l] - o < bs ? size[l] - o : bs);
            sha256(block, bs, l > 0 ? s.plain.b + s.level_at[l - 1] + o / bs * 32 : s.master);
        }
    free(block);
    pad_to(&s.plain, 0x200);
    s.hash = 3;
    s.at = s.level_at[5];
    s.size = romfs->n;
    for (int i = 0; i < 8; i++)
        s.ctr[i] = (uint8_t)(0x21 + 0x10 * i);
    return s;
}

/* the update's section 1: the section that reads NEW (its IVFC levels and the RomFS), made of the base's section 1
   where they are the same and of the update's own data where they differ (each run of 10h-byte pieces), as a
   relocation table says; the update's data in two runs of the counter table, generations 5 and 9; then the tables
   (see the header) */
static section update_section(const section *base, const buf *newromfs)
{
    section s = romfs_section(newromfs), v = s;
    s.plain = (buf){0};
    const uint64_t n = v.plain.n;
    if (base->plain.n != n)
        die("the update's RomFS section is not as long as the base's", "");
    uint64_t rel[64][3], nrel = 0;
    for (uint64_t o = 0; o < n; o += 0x10) {
        int diff = memcmp(base->plain.b + o, v.plain.b + o, 0x10) != 0;
        if (nrel == 0 || rel[nrel - 1][2] != (uint64_t)diff) {
            if (nrel == 64)
                die("the update differs in too many places", "");
            rel[nrel][0] = o;
            rel[nrel][1] = diff ? s.plain.n : o;
            rel[nrel][2] = (uint64_t)diff;
            memcpy(s.rel[nrel], rel[nrel], sizeof rel[nrel]);
            nrel++;
        }
        if (diff)
            put(&s.plain, v.plain.b + o, 0x10);
    }
    free(v.plain.b);
    /* two runs, the second from the middle of the data */
    s.run_at[0] = 0;
    s.run_gen[0] = 5;
    s.run_at[1] = s.plain.n / 0x20 * 0x10;
    s.run_gen[1] = 9;
    s.run_end = s.plain.n;
    s.runs = 2;
    pad_to(&s.plain, 0x200);
    s.tables = s.plain.n;
    /* the relocation table: its L1 node, then one entry set */
    uint8_t node[0x4000];
    memset(node, 0, sizeof node);
    w32(node + 4, 1);
    w64(node + 8, n);
    put(&s.plain, node, sizeof node);
    memset(node, 0, sizeof node);
    w32(node + 4, (uint32_t)nrel);
    w64(node + 8, n);
    for (uint64_t i = 0; i < nrel; i++) {
        w64(node + 0x10 + 0x14 * i, rel[i][0]);
        w64(node + 0x18 + 0x14 * i, rel[i][1]);
        w32(node + 0x20 + 0x14 * i, (uint32_t)rel[i][2]);
    }
    put(&s.plain, node, sizeof node);
    /* the counter table */
    memset(node, 0, sizeof node);
    w32(node + 4, 1);
    w64(node + 8, s.run_end);
    put(&s.plain, node, sizeof node);
    memset(node, 0, sizeof node);
    w32(node + 4, 2);
    w64(node + 8, s.run_end);
    for (int r = 0; r < 2; r++) {
        w64(node + 0x10 + 0x10 * r, s.run_at[r]);
        w32(node + 0x10 + 0x10 * r + 0xC, s.run_gen[r]);
    }
    put(&s.plain, node, sizeof node);
    for (int i = 0; i < 8; i++)
        s.ctr[i] = (uint8_t)(0x31 + 0x10 * i);
    s.ex = 1;
    s.reloc_n = nrel;
    s.sub_n = 2;
    s.sub_at = s.tables + 0x8000;
    return s;
}

/* a common ticket (signature 10004h, RSA-2048) of RIGHTS holding KEY encrypted with titlekek_03; PERSONAL: of type
   1, a personalized one */
static buf ticket(const uint8_t rights[16], const uint8_t key[16], int personal)
{
    uint8_t t[0x2C0];
    memset(t, 0, sizeof t);
    w32(t, 0x10004);
    uint8_t *b = t + 4 + 0x100 + 0x3C;
    memcpy(b, "Root-CA00000003-XS00000020", 26);
    aes128 a;
    aes128_init(&a, titlekek3);
    memcpy(b + 0x40, key, 16);
    aes128_enc(&a, b + 0x40);
    b[0x140] = 2;
    b[0x141] = (uint8_t)personal;
    memcpy(b + 0x160, rights, 16);
    buf o = {0};
    put(&o, t, sizeof t);
    return o;
}

static void rights_of(uint64_t title, uint8_t r[16])
{
    memset(r, 0, 16);
    for (int i = 0; i < 8; i++)
        r[i] = (uint8_t)(title >> (56 - 8 * i));
    r[15] = 3;
}

static void rights_name(const uint8_t r[16], const char *suffix, char out[64])
{
    for (int i = 0; i < 16; i++)
        snprintf(out + 2 * i, 3, "%02x", r[i]);
    snprintf(out + 32, 32, "%s", suffix);
}

static buf xci(const file *secure, int n, int keyarea)
{
    buf sec = partition(1, secure, n);
    file empty_upd = {"update", (const uint8_t *)"", 0};
    buf upd = partition(1, &empty_upd, 0);
    file root[2] = {{"update", upd.b, upd.n}, {"secure", sec.b, sec.n}};
    buf r = partition(1, root, 2);
    buf o = {0};
    if (keyarea)
        put(&o, NULL, 0x1000);
    uint8_t h[0x200];
    memset(h, 0, sizeof h);
    memcpy(h + 0x100, "HEAD", 4);
    h[0x10D] = 0xFA;
    w64(h + 0x130, 0x200);
    w64(h + 0x138, 0x10 + 2 * 0x40 + 0x20);
    sha256(r.b, 0x10 + 2 * 0x40 + 0x20, h + 0x140);
    put(&o, h, sizeof h);
    put(&o, r.b, r.n);
    free(sec.b);
    free(upd.b);
    free(r.b);
    return o;
}

int main(int argc, char **argv)
{
    if (argc != 3) {
        fprintf(stderr, "usage: mknsp EXEFS OUT\n");
        return 2;
    }
    const char *out = argv[2];
    make_keys();
    write_keys(out);
    const uint64_t title = 0x0100000000001234ull;
    uint8_t tk[16], ctrkey[16], rights[16], urights[16], utk[16];
    key_of(40, tk, 16);
    key_of(41, ctrkey, 16);
    key_of(42, utk, 16);
    rights_of(title, rights);
    rights_of(title | 0x800, urights);
    buf romfs = make_romfs("the first file", "c");
    buf romfs2 = make_romfs("THE FIRST FILE", "C");
    spit(out, "romfs.bin", romfs.b, romfs.n);
    spit(out, "romfs-upd.bin", romfs2.b, romfs2.n);
    section ex = exefs_section(argv[1], 0), rs = romfs_section(&romfs);
    /* the program, its title key in the ticket; another program of the title after it, bigger; a Control NCA */
    nca_spec prog = {title, 0, rights, tk, {&ex, &rs}};
    buf p = make_nca(&prog);
    section ex2 = exefs_section(argv[1], 1);
    nca_spec prog2 = {title + 1, 0, NULL, ctrkey, {&ex2, &rs}};
    buf p2 = make_nca(&prog2);
    nca_spec ctrl = {title, 2, NULL, ctrkey, {&rs, NULL}};
    buf c = make_nca(&ctrl);
    buf tik = ticket(rights, tk, 0), ptik = ticket(rights, tk, 1);
    char np[64], np2[64], nc[64], nt[64], ncert[64];
    nca_name('a', ".nca", np);
    nca_name('b', ".nca", np2);
    nca_name('c', ".nca", nc);
    rights_name(rights, ".tik", nt);
    rights_name(rights, ".cert", ncert);
    static const uint8_t cert[0x40] = {1};
    file nsp[5] = {{nc, c.b, c.n}, {np2, p2.b, p2.n}, {np, p.b, p.n}, {nt, tik.b, tik.n}, {ncert, cert, sizeof cert}};
    buf o = partition(0, nsp, 5);
    spit(out, "game.nsp", o.b, o.n);
    free(o.b);
    o = partition(0, nsp, 3);
    spit(out, "notik.nsp", o.b, o.n);
    free(o.b);
    nsp[3].data = ptik.b;
    o = partition(0, nsp, 4);
    spit(out, "personal.nsp", o.b, o.n);
    free(o.b);
    /* the gamecard's: the key area's key */
    nca_spec card = {title, 0, NULL, ctrkey, {&ex, &rs}};
    buf g = make_nca(&card);
    char ng[64];
    nca_name('d', ".nca", ng);
    file secure[2] = {{nc, c.b, c.n}, {ng, g.b, g.n}};
    o = xci(secure, 2, 0);
    spit(out, "game.xci", o.b, o.n);
    free(o.b);
    o = xci(secure, 2, 1);
    spit(out, "keyarea.xci", o.b, o.n);
    free(o.b);
    /* the update */
    section uex = exefs_section(argv[1], 1), urs = update_section(&rs, &romfs2);
    nca_spec upd = {title, 0, urights, utk, {&uex, &urs}};
    buf u = make_nca(&upd);
    buf utik = ticket(urights, utk, 0);
    char nu[64], nut[64];
    nca_name('e', ".nca", nu);
    rights_name(urights, ".tik", nut);
    file un[2] = {{nu, u.b, u.n}, {nut, utik.b, utik.n}};
    o = partition(0, un, 2);
    spit(out, "update.nsp", o.b, o.n);
    free(o.b);
    /* the program made sparse for that update: its ExeFS held, or not (the update's runs) */
    buf sp = make_sparse_nca(&prog, 1, &urs), sp0 = make_sparse_nca(&prog, 0, &urs);
    char nf[64], ng0[64];
    nca_name('f', ".nca", nf);
    nca_name('g', ".nca", ng0);
    file sn[2] = {{nf, sp.b, sp.n}, {nt, tik.b, tik.n}};
    o = partition(0, sn, 2);
    spit(out, "sparse.nsp", o.b, o.n);
    free(o.b);
    o = partition(0, sn, 1);
    spit(out, "sparsenotik.nsp", o.b, o.n);
    free(o.b);
    sn[0] = (file){ng0, sp0.b, sp0.n};
    o = partition(0, sn, 2);
    spit(out, "sparse0.nsp", o.b, o.n);
    free(o.b);
    /* title.keys: the program's title key, as a ticket holds it */
    FILE *f = keys_file(out, "title.keys");
    aes128 a;
    aes128_init(&a, titlekek3);
    uint8_t enc[16];
    memcpy(enc, tk, 16);
    aes128_enc(&a, enc);
    hex(f, rights, 16);
    fprintf(f, " = ");
    hex(f, enc, 16);
    fprintf(f, "\n");
    fclose(f);
    /* wrongtk.keys: a title key for it that is not the one */
    f = keys_file(out, "wrongtk.keys");
    enc[0] ^= 1;
    hex(f, rights, 16);
    fprintf(f, " = ");
    hex(f, enc, 16);
    fprintf(f, "\n");
    fclose(f);
    printf("mknsp: game.nsp %zu bytes, update.nsp %zu bytes\n", p.n, u.n);
    return 0;
}
