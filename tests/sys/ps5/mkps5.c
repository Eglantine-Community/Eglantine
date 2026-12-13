/* mkps5.c - a PS5 executable of our own: an ELF and the same wrapped in a SELF.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * The fixture of the ps5 machine's tests (tests/sys/ps5): nothing in it
 * comes from a console or a game. It writes DIR/eboot.elf, a 64-bit
 * little-endian x86-64 ELF of type ET_SCE_DYNEXEC with what the Orbis
 * loader (src/os/orbis) reads, DIR/eboot.bin, the same in a SELF
 * container with the PS5's magic, and DIR/eboot4.bin, the same with the
 * PS4's magic, which the PS5 also loads (src/sys/ps5/params.lisp), in the
 * PS4's format of the dynamic section:
 *
 *   file    vaddr   what
 *   0x0000          the ELF header, four program headers
 *   0x1000  0x0000  PT_LOAD R X: the code at the entry point, 0
 *   0x2000  0x4000  PT_LOAD R W: the import's slot (the GOT)
 *   0x3000          PT_DYNAMIC: the Orbis dynamic tags (DT_SCE_...)
 *   0x3800          PT_SCE_DYNLIBDATA: string table, symbols, JMPREL
 *
 * and DIR/eboot5.elf, DIR/eboot5.bin (with the PS5's magic), the same in
 * the PS5's format (src/os/orbis/module.lisp): no PT_SCE_DYNLIBDATA, the
 * dynamic section and the tables in a PT_LOAD segment with no access
 * flags, named by the standard tags as addresses from the base and by the
 * _1 module and library tags:
 *
 *   0x3000  0x8000  PT_LOAD (no flags), PT_DYNAMIC: the dynamic tags
 *   0x3800  0x8800  in the same segment: string table, symbols, JMPREL
 *
 * The code keeps the exit function the kernel passes in RSI, calls the
 * imported sceAgcInit of libSceAgc through its slot (call [rip + slot]),
 * and exits with its result (mov edi, eax; call the exit function). The
 * symbol is named "kW3GLb7QfPg#B#B", the NID of sceAgcInit
 * (src/sys/ps5/hle/agc.lisp), the library and module of id 1; a JUMP_SLOT
 * relocation binds the slot.
 *
 * The SELF: a 32-byte header (the magic's bytes 54 14 F5 EE or 4F 15 3D
 * 1D, version 0,
 * the segment count at offset 0x18), one 32-byte entry per program header
 * with bytes (flags bit 11 "blocked" and the header's index in bits 20-31,
 * the offset of its bytes in the SELF, their size twice), then the ELF's
 * headers and the segments' bytes. The layouts are those
 * src/os/orbis/self.lisp reads (after shadPS4's src/core/loader/elf.h
 * and AnyPS5's tools/unwrap_self.py, facts only). No signature, digest or
 * extended information: the loader reads none of them.
 *
 * usage: mkps5 DIR
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum {
    SIZE = 0x4000,      /* the ELF file */
    TEXT = 0x1000,      /* file offsets */
    DATA = 0x2000,
    DYN = 0x3000,
    LIB = 0x3800,
    DATA_VADDR = 0x4000,
    DYN_VADDR = 0x8000,     /* the PS5's format: the dynamic section's segment */
    LIB_VADDR = 0x8800,
    NPH = 4
};

static uint8_t elf[SIZE];

static void put16(uint8_t *p, uint64_t v)
{
    p[0] = (uint8_t)v;
    p[1] = (uint8_t)(v >> 8);
}

static void put32(uint8_t *p, uint64_t v)
{
    put16(p, v);
    put16(p + 2, v >> 16);
}

static void put64(uint8_t *p, uint64_t v)
{
    put32(p, v);
    put32(p + 4, v >> 32);
}

static void phdr(int i, uint32_t type, uint32_t flags, uint64_t off, uint64_t vaddr, uint64_t filesz,
                 uint64_t memsz, uint64_t align)
{
    uint8_t *p = elf + 0x40 + 0x38 * i;
    put32(p, type);
    put32(p + 4, flags);
    put64(p + 8, off);
    put64(p + 16, vaddr);
    put64(p + 24, vaddr);
    put64(p + 32, filesz);
    put64(p + 40, memsz);
    put64(p + 48, align);
}

static int dyn_n;

static void dyn(uint64_t tag, uint64_t value)
{
    put64(elf + DYN + 16 * dyn_n, tag);
    put64(elf + DYN + 16 * dyn_n + 8, value);
    dyn_n++;
}

/* a library or module entry's value: its name's offset, version, id */
static uint64_t libval(uint32_t name, uint32_t version, uint32_t id)
{
    return (uint64_t)name | (uint64_t)version << 32 | (uint64_t)id << 48;
}

static void make_elf(int ps5)
{
    static const char strtab[] = "\0libSceAgc\0kW3GLb7QfPg#B#B\0eboot";
    const uint32_t s_lib = 1, s_sym = 11, s_mod = 27;
    const uint32_t strsz = sizeof strtab, symtab = 0x40, jmprel = 0x80, libsz = 0x98;
    uint8_t *t = elf + TEXT, *l = elf + LIB;
    int32_t disp = DATA_VADDR - 9;
    /* the PS5's format: the tables at their addresses from the base */
    const uint64_t at = ps5 ? LIB_VADDR : 0;

    memset(elf, 0, sizeof elf);
    dyn_n = 0;

    /* the header: ELFCLASS64, ELFDATA2LSB, EV_CURRENT, ELFOSABI_FREEBSD */
    memcpy(elf, "\177ELF\2\1\1\11", 8);
    put16(elf + 16, 0xFE10);    /* ET_SCE_DYNEXEC */
    put16(elf + 18, 62);        /* EM_X86_64 */
    put32(elf + 20, 1);
    put64(elf + 24, 0);         /* the entry */
    put64(elf + 32, 0x40);
    put16(elf + 52, 0x40);
    put16(elf + 54, 0x38);
    put16(elf + 56, NPH);
    put16(elf + 58, 0x40);
    phdr(0, 1, 5, TEXT, 0, 0x1000, 0x1000, 0x4000);
    phdr(1, 1, 6, DATA, DATA_VADDR, 0x10, 0x1000, 0x4000);
    if (ps5) {
        phdr(2, 1, 0, DYN, DYN_VADDR, 0x1000, 0x1000, 0x4000);
        phdr(3, 2, 6, DYN, DYN_VADDR, 0x100, 0x100, 8);
    } else {
        phdr(2, 2, 6, DYN, 0, 0x100, 0x100, 8);
        phdr(3, 0x61000000, 4, LIB, 0, libsz, libsz, 16);
    }

    /* the code: mov rbx, rsi; call [rip + disp32] to the slot; mov edi, eax; call rbx; jmp $ */
    memcpy(t, "\x48\x89\xF3\xFF\x15", 5);
    put32(t + 5, (uint32_t)disp);
    memcpy(t + 9, "\x89\xC7\xFF\xD3\xEB\xFE", 6);

    /* the dynamic library data: strings, then two symbols, then one relocation */
    memcpy(l, strtab, strsz);
    put32(l + symtab + 24, s_sym);  /* symbol 1: global function, undefined */
    l[symtab + 24 + 4] = 0x12;
    put64(l + jmprel, DATA_VADDR);  /* R_X86_64_JUMP_SLOT of symbol 1 */
    put64(l + jmprel + 8, (uint64_t)1 << 32 | 7);

    if (ps5) {
        dyn(0x05, at);                  /* DT_STRTAB */
        dyn(0x0A, strsz);               /* DT_STRSZ */
        dyn(0x06, at + symtab);         /* DT_SYMTAB */
        dyn(0x6100003F, 48);            /* DT_SCE_SYMTABSZ */
        dyn(0x17, at + jmprel);         /* DT_JMPREL */
        dyn(0x02, 24);                  /* DT_PLTRELSZ */
        dyn(0x61000043, libval(s_mod, 1, 0));   /* DT_SCE_MODULE_INFO_1 */
        dyn(0x61000045, libval(s_lib, 1, 1));   /* DT_SCE_NEEDED_MODULE_1 */
        dyn(0x61000049, libval(s_lib, 1, 1));   /* DT_SCE_IMPORT_LIB_1 */
    } else {
        dyn(0x61000035, 0);             /* DT_SCE_STRTAB */
        dyn(0x61000037, strsz);         /* DT_SCE_STRSZ */
        dyn(0x61000039, symtab);        /* DT_SCE_SYMTAB */
        dyn(0x6100003F, 48);            /* DT_SCE_SYMTABSZ */
        dyn(0x61000029, jmprel);        /* DT_SCE_JMPREL */
        dyn(0x6100002D, 24);            /* DT_SCE_PLTRELSZ */
        dyn(0x6100000D, libval(s_mod, 1, 0));   /* DT_SCE_MODULE_INFO */
        dyn(0x6100000F, libval(s_lib, 1, 1));   /* DT_SCE_NEEDED_MODULE */
        dyn(0x61000015, libval(s_lib, 1, 1));   /* DT_SCE_IMPORT_LIB */
    }
    dyn(0, 0);
}

static int write_file(const char *dir, const char *name, const uint8_t *p, size_t n)
{
    char path[4096];
    FILE *f;
    snprintf(path, sizeof path, "%s/%s", dir, name);
    f = fopen(path, "wb");
    if (!f || fwrite(p, 1, n, f) != n || fclose(f) != 0) {
        fprintf(stderr, "mkps5: cannot write %s\n", path);
        return 1;
    }
    return 0;
}

static int write_self(const char *dir, const char *name, const uint8_t magic[4])
{
    /* header, NPH segment entries, the ELF's headers, then the segments' bytes */
    enum { HDR = 0x20, ENT = 0x20, EHDRS = 0x40 + 0x38 * NPH };
    size_t at = HDR + ENT * NPH + EHDRS, size;
    uint8_t *self;
    int i, r;

    size = at + SIZE;
    self = calloc(1, size);
    if (!self)
        return 1;
    memcpy(self, magic, 4);
    self[4] = 0;                /* version */
    self[5] = 1;                /* mode */
    self[6] = 1;                /* endian */
    self[7] = 0x12;             /* attributes */
    put16(self + 0x0C, HDR + ENT * NPH);
    put32(self + 0x10, (uint32_t)size);
    put16(self + 0x18, NPH);
    memcpy(self + HDR + ENT * NPH, elf, EHDRS);
    for (i = 0; i < NPH; i++) {
        uint8_t *ph = elf + 0x40 + 0x38 * i, *e = self + HDR + ENT * i;
        uint64_t off = ph[8] | (uint64_t)ph[9] << 8 | (uint64_t)ph[10] << 16;
        uint64_t filesz = ph[32] | (uint64_t)ph[33] << 8 | (uint64_t)ph[34] << 16;
        at = (at + 15) & ~(size_t)15;
        put64(e, (uint64_t)i << 20 | 0x800);
        put64(e + 8, at);
        put64(e + 16, filesz);
        put64(e + 24, filesz);
        memcpy(self + at, elf + off, filesz);
        at += filesz;
    }
    r = write_file(dir, name, self, at);
    free(self);
    return r;
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "usage: mkps5 DIR\n");
        return 2;
    }
    static const uint8_t ps5[4] = {0x54, 0x14, 0xF5, 0xEE}, ps4[4] = {0x4F, 0x15, 0x3D, 0x1D};
    make_elf(0);
    if (write_file(argv[1], "eboot.elf", elf, SIZE) || write_self(argv[1], "eboot.bin", ps5)
        || write_self(argv[1], "eboot4.bin", ps4))
        return 1;
    make_elf(1);
    return write_file(argv[1], "eboot5.elf", elf, SIZE) || write_self(argv[1], "eboot5.bin", ps5);
}
