/* mkxsx.c - Xbox Series X|S executables of our own: PE32+ images that import the console's DLLs.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * The fixtures of the xsx machine's tests (tests/sys/xsx): nothing in them
 * comes from a console, a game or Microsoft. Each is an x86-64 PE32+ image
 * ([PECOFF]) with its ImageBase at 140000000h, above the 4 GiB the loader
 * maps, so the loader must rebase it with its base relocations:
 *
 *   rva     file    what
 *   0x0000  0x0000  the MS-DOS header (e_lfanew 40h), "PE\0\0", the COFF header, the PE32+
 *                   optional header, three section headers
 *   0x1000  0x1000  .text: the code, the entry at its start
 *   0x2000  0x2000  .idata: the import descriptors, the lookup tables, the IAT, the names
 *   0x3000  0x3000  .data: a 64-bit pointer to .text (a DIR64 relocation), scratch
 *   0x4000  0x4000  .reloc: one block of base relocations
 *
 * The code follows Microsoft's x64 convention ([MSX64ABI]): arguments in
 * RCX, RDX, R8, R9, 32 bytes of home space, RSP + 8 a multiple of 16 at a
 * call. Each check that fails returns its own code from the entry (the
 * program's exit code); every check passed returns 42.
 *
 *   xload.exe: XGameRuntimeInitialize() is S_OK; XMemAlloc(64, 0) is not NULL and its memory is zero;
 *              XMemFree of it; an unknown export of xgameruntime.dll returns 0; xaudio2_9.dll's
 *              ordinal 4 (a stub) returns 0; the .data pointer equals the rebased .text.
 *   xmem.exe:  XMemSetAllocationHooks(f, NULL) is E_INVALIDARG; XMemGetAllocationHooks(&a, &f) is
 *              S_OK; a(32, 0) (the default allocator, called through its pointer) is not NULL; the
 *              block freed with f and a(32, 0) again gives the same block (first fit); XMemGetAll-
 *              ocationHooks(NULL, &f) is E_POINTER.
 *   xvirt.exe: XMemGetPageSize's sizes; XMemVirtualAlloc reserves 30000h bytes of 64 KiB pages,
 *              64 KiB aligned, which XMemVirtualQuery says are reserved; two physical pages
 *              allocated and mapped there; the first one mapped again at the third granule
 *              (XMemMapPhysicalPagesScatter) shows the first's write; a mapped page is not freed;
 *              the working set counts the two pages; unmapped, the granule reads zero; the pages
 *              freed; a commit of the second granule (MEM_COMMIT, XMemFlags 3); the reservation
 *              released (MEM_FREE); XMemTransferMemory lowers the title's limit by 2 MiB;
 *              no tools memory; the default allocator's large and small blocks.
 *   xtask.exe: a Manual queue's callback runs when dispatched (and only then), a delayed one when
 *              its time comes; a bad port is E_INVALIDARG; a terminate with WAIT delivers what is
 *              queued canceled, a submit after it is E_ABORT; an Immediate queue runs it in the
 *              submit; the process's queue runs it after the submit; XAsyncRun's work and completion
 *              routine; a provider's Begin, E_PENDING, one schedule (a second is E_UNEXPECTED), its
 *              DoWork when its Manual queue is dispatched, its Cleanup; the offline user (added,
 *              its local id, its gamertag and a small buffer); the device type, the analytics
 *              version, the sandbox, the locale, the title id's E_POINTER.
 *   xlife.exe: InitializeApiImplEx is S_OK; the app state notifications' tokens (A9900001h up, shared by
 *              the two kinds, a null routine 87); XMemAllocatePhysical's errors, its id, the statistics,
 *              XMemMapVirtual's errors and its mapping (a write shows through a second mapping), the
 *              title's memory, a mapped allocation not freed, XMemUnmapVirtual, XMemFreePhysical.
 *   xuser.exe: the offline user; the gamer picture (70 bytes, the PNG signature, a small buffer asked
 *              again, no user E_INVALIDARG); the token and signature in 8-bit and 16-bit text (the
 *              sizes, the header, its two addresses set into the copy, the first characters); a
 *              resolve with no UI and a null url; a sign-out deferral and its reused slot; change
 *              events' tokens 1 and 2 and Unregister.
 *
 * usage: mkxsx DIR
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define IMAGE_SIZE 0x5000
static uint8_t img[IMAGE_SIZE];
static uint32_t pc;                 /* the next code byte's rva */

static void w16(uint32_t at, uint16_t v) { img[at] = v; img[at + 1] = v >> 8; }
static void w32(uint32_t at, uint32_t v) { w16(at, v); w16(at + 2, v >> 16); }
static void w64(uint32_t at, uint64_t v) { w32(at, (uint32_t)v); w32(at + 4, (uint32_t)(v >> 32)); }
static void put(const char *bytes, int n) { memcpy(img + pc, bytes, n); pc += n; }
static void b1(uint8_t v) { img[pc++] = v; }
static void d32(uint32_t v) { w32(pc, v); pc += 4; }

/* call [rip + slot] */
static void call_slot(uint32_t slot) { b1(0xFF); b1(0x15); d32(slot - (pc + 4)); }
/* the failure block: mov eax, code; add rsp, 40; ret (10 bytes) */
static void fail(uint32_t code) { b1(0xB8); d32(code); put("\x48\x83\xC4\x28\xC3", 5); }
/* jcc over the failure block: return CODE unless the condition (the opcode JCC, short form) holds */
static void unless(uint8_t jcc, uint32_t code) { b1(jcc); b1(10); fail(code); }

#define JZ 0x74
#define JNZ 0x75

/* registers by number; the helpers below emit 64-bit forms */
enum { RAX, RCX, RDX, RBX, RSP, RBP, RSI, RDI, R8, R9 };
static void rex(int r, int b) { b1(0x48 | (r >= 8 ? 4 : 0) | (b >= 8 ? 1 : 0)); }
/* mov r, imm64 */
static void movi(int r, uint64_t v) { rex(0, r); b1(0xB8 + (r & 7)); w64(pc, v); pc += 8; }
/* lea r, [rip + rva] */
static void lea(int r, uint32_t rva) { rex(r, 0); b1(0x8D); b1(0x05 | (r & 7) << 3); d32(rva - (pc + 4)); }
/* mov r, [rip + rva] */
static void ld(int r, uint32_t rva) { rex(r, 0); b1(0x8B); b1(0x05 | (r & 7) << 3); d32(rva - (pc + 4)); }
/* mov [rip + rva], r */
static void st(uint32_t rva, int r) { rex(r, 0); b1(0x89); b1(0x05 | (r & 7) << 3); d32(rva - (pc + 4)); }
/* add r, imm32 */
static void addi(int r, uint32_t v) { rex(0, r); b1(0x81); b1(0xC0 | (r & 7)); d32(v); }
/* cmp rax, imm32 (sign-extended) */
static void cmpi(uint32_t v) { b1(0x48); b1(0x3D); d32(v); }
/* cmp rax, r */
static void cmpr(int r) { rex(r, 0); b1(0x39); b1(0xC0 | (r & 7) << 3); }
/* cmp rax, [rip + rva] */
static void cmpm(uint32_t rva) { b1(0x48); b1(0x3B); b1(0x05); d32(rva - (pc + 4)); }
/* mov rax, [rax + disp32] */
static void ldx(uint32_t disp) { b1(0x48); b1(0x8B); b1(0x80); d32(disp); }
/* mov eax, [rax + disp32] (zero-extended) */
static void ldx32(uint32_t disp) { b1(0x8B); b1(0x80); d32(disp); }
/* mov qword [rax], rcx */
static void stx(void) { put("\x48\x89\x08", 3); }
/* mov qword [rsp + 32], imm32: the 5th argument */
static void arg5(uint32_t v) { put("\x48\xC7\x44\x24\x20", 5); d32(v); }
/* movzx eax, al */
static void bool_eax(void) { put("\x0F\xB6\xC0", 3); }
/* return CODE unless eax equals V */
static void want32(uint32_t v, uint32_t code) { b1(0x3D); d32(v); unless(JZ, code); }
/* return CODE unless rax equals V (imm32, sign-extended) */
static void want(uint32_t v, uint32_t code) { cmpi(v); unless(JZ, code); }
/* call the import slot with up to four integer arguments */
static void call4(uint32_t slot, uint64_t a, uint64_t b, uint64_t c, uint64_t d)
{
    movi(RCX, a); movi(RDX, b); movi(R8, c); movi(R9, d); call_slot(slot);
}

/* the imports: (dll, name or NULL, ordinal) */
struct imp { const char *dll; const char *name; int ordinal; uint32_t slot; };

static void headers(void)
{
    memset(img, 0, sizeof img);
    img[0] = 'M'; img[1] = 'Z';
    w32(0x3C, 0x40);
    memcpy(img + 0x40, "PE\0\0", 4);
    uint32_t c = 0x44;
    w16(c, 0x8664); w16(c + 2, 4); w16(c + 16, 240); w16(c + 18, 0x0022);
    uint32_t o = c + 20;
    w16(o, 0x20B);
    w32(o + 16, 0x1000);                       /* AddressOfEntryPoint */
    w32(o + 20, 0x1000);
    w64(o + 24, 0x140000000ull);               /* ImageBase */
    w32(o + 32, 0x1000); w32(o + 36, 0x1000);  /* SectionAlignment, FileAlignment */
    w16(o + 40, 10); w16(o + 48, 10);
    w32(o + 56, IMAGE_SIZE); w32(o + 60, 0x1000);
    w16(o + 68, 3);                            /* the console subsystem */
    w16(o + 70, 0x0160);                       /* high-entropy VA, dynamic base, NX compatible */
    w64(o + 72, 0x100000); w64(o + 80, 0x1000); w64(o + 88, 0x100000); w64(o + 96, 0x1000);
    w32(o + 108, 16);
    uint32_t s = o + 240;
    static const char *names[4] = { ".text", ".idata", ".data", ".reloc" };
    static const uint32_t flags[4] = { 0x60000020, 0xC0000040, 0xC0000040, 0x42000040 };
    for (int i = 0; i < 4; i++) {
        uint32_t h = s + 40 * i;
        memcpy(img + h, names[i], strlen(names[i]));
        w32(h + 8, 0x1000); w32(h + 12, 0x1000 * (i + 1)); w32(h + 16, 0x1000); w32(h + 20, 0x1000 * (i + 1));
        w32(h + 36, flags[i]);
    }
}

/* the import directory at 0x2000 for IMPS (grouped by dll, in order); sets each slot's rva */
static void imports(struct imp *imps, int n)
{
    uint32_t o = 0x44 + 20;
    int ndll = 0;
    for (int i = 0; i < n; i++)
        if (i == 0 || strcmp(imps[i].dll, imps[i - 1].dll) != 0) ndll++;
    uint32_t desc = 0x2000, lookup = 0x2000 + 20 * (ndll + 1), iat = lookup + 8 * (n + ndll),
             str = iat + 8 * (n + ndll);
    w32(o + 112 + 8 * 1, desc); w32(o + 112 + 8 * 1 + 4, 20 * (ndll + 1));
    w32(o + 112 + 8 * 12, iat); w32(o + 112 + 8 * 12 + 4, 8 * (n + ndll));
    for (int i = 0; i < n; i++) {
        if (i == 0 || strcmp(imps[i].dll, imps[i - 1].dll) != 0) {
            if (i > 0) { lookup += 8; iat += 8; }  /* the previous dll's terminating entries */
            w32(desc, lookup); w32(desc + 12, str); w32(desc + 16, iat);
            desc += 20;
            strcpy((char *)img + str, imps[i].dll);
            str += (uint32_t)strlen(imps[i].dll) + 2 & ~1u;
        }
        uint64_t e;
        if (imps[i].name) {
            e = str;
            w16(str, 0);
            strcpy((char *)img + str + 2, imps[i].name);
            str += (uint32_t)strlen(imps[i].name) + 4 & ~1u;
        } else {
            e = (1ull << 63) | (uint64_t)imps[i].ordinal;
        }
        w64(lookup, e); w64(iat, e);
        imps[i].slot = iat;
        lookup += 8; iat += 8;
    }
}

/* the .data pointer to .text, and its DIR64 relocation */
static void relocs(void)
{
    uint32_t o = 0x44 + 20;
    w64(0x3000, 0x140001000ull);
    w32(0x4000, 0x3000); w32(0x4004, 12); w16(0x4008, (10 << 12) | 0); w16(0x400A, 0);
    w32(o + 112 + 8 * 5, 0x4000); w32(o + 112 + 8 * 5 + 4, 12);
}

/* the end: lea rax, [rip + .text]; cmp rax, [rip + 0x3000]; unless equal 99; eax 42 */
static void finish(void)
{
    b1(0x48); b1(0x8D); b1(0x05); d32(0x1000 - (pc + 4));
    b1(0x48); b1(0x3B); b1(0x05); d32(0x3000 - (pc + 4));
    unless(JZ, 99);
    b1(0xB8); d32(42);
    put("\x48\x83\xC4\x28\xC3", 5);
}

static int save(const char *dir, const char *name)
{
    char path[4096];
    snprintf(path, sizeof path, "%s/%s", dir, name);
    FILE *f = fopen(path, "wb");
    if (!f || fwrite(img, 1, sizeof img, f) != sizeof img || fclose(f) != 0) {
        fprintf(stderr, "mkxsx: cannot write %s\n", path);
        return 1;
    }
    return 0;
}

static int xload(const char *dir)
{
    struct imp imps[] = {
        { "xgameruntime.dll", "XGameRuntimeInitialize", 0, 0 },
        { "xgameruntime.dll", "XMemAlloc", 0, 0 },
        { "xgameruntime.dll", "XMemFree", 0, 0 },
        { "xgameruntime.dll", "XNoSuchExportForTheTest", 0, 0 },
        { "xaudio2_9.dll", NULL, 4, 0 },
    };
    headers();
    imports(imps, 5);
    relocs();
    pc = 0x1000;
    put("\x48\x83\xEC\x28", 4);                       /* sub rsp, 40 */
    call_slot(imps[0].slot);
    put("\x85\xC0", 2); unless(JZ, 1);                /* S_OK */
    b1(0xB9); d32(64); put("\x31\xD2", 2);            /* ecx 64, edx 0 */
    call_slot(imps[1].slot);
    put("\x48\x85\xC0", 3); unless(JNZ, 2);           /* not NULL */
    put("\x48\x89\x44\x24\x20", 5);                   /* mov [rsp + 32], rax */
    put("\x48\x83\x38\x00", 4); unless(JZ, 3);        /* its first qword is 0 */
    put("\x48\x83\x78\x38\x00", 5); unless(JZ, 4);    /* its last qword is 0 */
    put("\x48\x8B\x4C\x24\x20\x31\xD2", 7);           /* rcx the block, edx 0 */
    call_slot(imps[2].slot);
    b1(0xB8); d32(0x77);                              /* eax 77h: the unknown import must clear it */
    call_slot(imps[3].slot);
    put("\x48\x85\xC0", 3); unless(JZ, 5);
    b1(0xB8); d32(0x77);
    call_slot(imps[4].slot);                          /* the stub by ordinal: 0 */
    put("\x48\x85\xC0", 3); unless(JZ, 6);
    finish();
    return save(dir, "xload.exe");
}

static int xmem(const char *dir)
{
    struct imp imps[] = {
        { "xgameruntime.dll", "XMemSetAllocationHooks", 0, 0 },
        { "xgameruntime.dll", "XMemGetAllocationHooks", 0, 0 },
    };
    headers();
    imports(imps, 2);
    relocs();
    pc = 0x1000;
    put("\x48\x83\xEC\x28", 4);
    /* XMemSetAllocationHooks(&scratch, NULL): E_INVALIDARG */
    b1(0x48); b1(0x8D); b1(0x0D); d32(0x3100 - (pc + 4));  /* lea rcx, [rip + 0x3100] */
    put("\x31\xD2", 2);
    call_slot(imps[0].slot);
    b1(0x3D); d32(0x80070057); unless(JZ, 1);              /* cmp eax, E_INVALIDARG */
    /* XMemGetAllocationHooks(0x3100, 0x3108): S_OK */
    b1(0x48); b1(0x8D); b1(0x0D); d32(0x3100 - (pc + 4));
    b1(0x48); b1(0x8D); b1(0x15); d32(0x3108 - (pc + 4));  /* lea rdx, [rip + 0x3108] */
    call_slot(imps[1].slot);
    put("\x85\xC0", 2); unless(JZ, 2);
    /* a(32, 0) */
    b1(0xB9); d32(32); put("\x31\xD2", 2);
    call_slot(0x3100);
    put("\x48\x85\xC0", 3); unless(JNZ, 3);
    b1(0x48); b1(0x89); b1(0x05); d32(0x3110 - (pc + 4));  /* mov [rip + 0x3110], rax */
    /* f(block, 0) */
    put("\x48\x89\xC1\x31\xD2", 5);                        /* mov rcx, rax; edx 0 */
    call_slot(0x3108);
    /* a(32, 0) again: the same block */
    b1(0xB9); d32(32); put("\x31\xD2", 2);
    call_slot(0x3100);
    b1(0x48); b1(0x3B); b1(0x05); d32(0x3110 - (pc + 4));  /* cmp rax, [rip + 0x3110] */
    unless(JZ, 4);
    /* XMemGetAllocationHooks(NULL, 0x3108): E_POINTER */
    put("\x31\xC9", 2);
    b1(0x48); b1(0x8D); b1(0x15); d32(0x3108 - (pc + 4));
    call_slot(imps[1].slot);
    b1(0x3D); d32(0x80004003); unless(JZ, 5);
    finish();
    return save(dir, "xmem.exe");
}

static int xvirt(const char *dir)
{
    struct imp imps[] = {
        { "xgameruntime.dll", "XMemGetPageSize", 0, 0 },
        { "xgameruntime.dll", "XMemVirtualQuery", 0, 0 },
        { "xgameruntime.dll", "XMemAllocatePhysicalPages", 0, 0 },
        { "xgameruntime.dll", "XMemMapPhysicalPages", 0, 0 },
        { "xgameruntime.dll", "XMemMapPhysicalPagesScatter", 0, 0 },
        { "xgameruntime.dll", "XMemFreePhysicalPages", 0, 0 },
        { "xgameruntime.dll", "XMemGetWorkingSetStatistics", 0, 0 },
        { "xgameruntime.dll", "XMemUnmapPhysicalPages", 0, 0 },
        { "xgameruntime.dll", "XMemVirtualFree", 0, 0 },
        { "xgameruntime.dll", "XMemTransferMemory", 0, 0 },
        { "xgameruntime.dll", "XMemIsToolsMemAvailable", 0, 0 },
        { "xgameruntime.dll", "XMemAllocDefault", 0, 0 },
        { "xgameruntime.dll", "XMemFreeDefault", 0, 0 },
        { "xmem.dll", "XMemVirtualAlloc", 0, 0 },
    };
    enum { PAGESIZE, QUERY, ALLOCPP, MAPPP, SCATTER, FREEPP, WSSTATS, UNMAPPP, VFREE, TRANSFER, TOOLS,
           ALLOCDEF, FREEDEF, VALLOC };
    /* .data: P the reservation, N the page count, PAGES two page numbers, ADDRS one address, Q a
       query's XMEM_MEMORY_BASIC_INFORMATION, WS the working set statistics, B1 B2 two heap blocks */
    const uint32_t P = 0x3100, N = 0x3120, PAGES = 0x3130, ADDRS = 0x3140, Q = 0x3200, WS = 0x3300,
                   B1 = 0x3400, B2 = 0x3408;
    headers();
    imports(imps, 14);
    relocs();
    pc = 0x1000;
    put("\x48\x83\xEC\x28", 4);
    /* the page sizes of the XMem flags */
    call4(imps[PAGESIZE].slot, 0x20000000, 0, 0, 0); want(0x10000, 1);
    call4(imps[PAGESIZE].slot, 0x40000000, 0, 0, 0); want(0x400000, 2);
    /* P = XMemVirtualAlloc(NULL, 30000h, MEM_RESERVE | the 64 KiB pages, 0, PAGE_READWRITE) */
    arg5(4); call4(imps[VALLOC].slot, 0, 0x30000, 0x20402000, 0);
    put("\x48\x85\xC0", 3); unless(JNZ, 3);
    st(P, RAX);
    put("\xA9\xFF\xFF\x00\x00", 5); unless(JZ, 4);          /* test eax, FFFFh */
    /* XMemVirtualQuery(NULL, P, Q): reserved, 30000h bytes, from P */
    movi(RCX, 0); ld(RDX, P); lea(R8, Q); call_slot(imps[QUERY].slot); want(1, 5);
    lea(RAX, Q); ldx32(0x20); want(0x2000, 6);
    lea(RAX, Q); ldx(0x18); want(0x30000, 7);
    lea(RAX, Q); ldx(0x08); cmpm(P); unless(JZ, 8);
    /* two physical pages */
    movi(RAX, 2); st(N, RAX);
    movi(RCX, 0); lea(RDX, N); lea(R8, PAGES); call_slot(imps[ALLOCPP].slot); want(1, 9);
    ld(RAX, PAGES); put("\x48\x85\xC0", 3); unless(JNZ, 10);
    /* mapped at P: XMemMapPhysicalPages(P, 2, PAGES) is P */
    ld(RCX, P); movi(RDX, 2); lea(R8, PAGES); call_slot(imps[MAPPP].slot); cmpm(P); unless(JZ, 11);
    /* a write through P; the first page mapped again at P + 20000h (scatter); the write shows there */
    ld(RAX, P); movi(RCX, 0x1234); stx();
    ld(RAX, P); addi(RAX, 0x20000); st(ADDRS, RAX);
    lea(RCX, ADDRS); movi(RDX, 1); lea(R8, PAGES); call_slot(imps[SCATTER].slot); want(1, 12);
    ld(RAX, P); ldx(0x20000); want(0x1234, 13);
    /* a mapped page is not freed */
    movi(RCX, 2); lea(RDX, PAGES); call_slot(imps[FREEPP].slot); want(0, 14);
    /* the working set: two physical pages */
    movi(RCX, 0); lea(RDX, WS); call_slot(imps[WSSTATS].slot); want(1, 15);
    lea(RAX, WS); ldx32(0x24); want(2, 16);
    /* every mapping unmapped: P's bytes are its own again, zero (nothing copied) */
    ld(RCX, P); movi(RDX, 3); call_slot(imps[UNMAPPP].slot); want(1, 17);
    ld(RAX, P); ldx(0); want(0, 18);
    movi(RCX, 2); lea(RDX, PAGES); call_slot(imps[FREEPP].slot); want(1, 19);
    /* a commit of the second granule */
    ld(RCX, P); addi(RCX, 0x10000); movi(RDX, 0x10000); movi(R8, 0x1000); movi(R9, 0); arg5(4);
    call_slot(imps[VALLOC].slot);
    ld(RCX, P); addi(RCX, 0x10000); cmpr(RCX); unless(JZ, 20);
    movi(RCX, 0); ld(RDX, P); addi(RDX, 0x10000); lea(R8, Q); call_slot(imps[QUERY].slot);
    lea(RAX, Q); ldx32(0x20); want(0x1000, 21);
    lea(RAX, Q); ldx(0x30); want(3, 22);
    /* released: free */
    ld(RCX, P); movi(RDX, 0); movi(R8, 0x8000); call_slot(imps[VFREE].slot); bool_eax(); want(1, 23);
    movi(RCX, 0); ld(RDX, P); lea(R8, Q); call_slot(imps[QUERY].slot);
    lea(RAX, Q); ldx32(0x20); want(0x10000, 24);
    /* 1 byte transferred is 2 MiB less of the title's limit */
    call4(imps[TRANSFER].slot, 0, 1, 0, 0); want(1, 25);
    movi(RCX, 0); lea(RDX, WS); call_slot(imps[WSSTATS].slot);
    lea(RAX, WS); ldx(0); movi(RCX, 0x280000000ull + 0xE0000000ull - 0x200000); cmpr(RCX); unless(JZ, 26);
    call4(imps[TOOLS].slot, 0, 0, 0, 0); want(0, 27);
    /* the default allocator: a large block and a small one, zeroed, freed */
    call4(imps[ALLOCDEF].slot, 5000, 0, 0, 0); put("\x48\x85\xC0", 3); unless(JNZ, 28); st(B1, RAX);
    ldx(4992); want(0, 29);
    call4(imps[ALLOCDEF].slot, 16, 0, 0, 0); put("\x48\x85\xC0", 3); unless(JNZ, 30); st(B2, RAX);
    ld(RCX, B1); movi(RDX, 0); call_slot(imps[FREEDEF].slot);
    ld(RCX, B2); movi(RDX, 0); call_slot(imps[FREEDEF].slot);
    finish();
    return save(dir, "xvirt.exe");
}

static int xtask(const char *dir)
{
    struct imp imps[] = {
        { "xgameruntime.dll", "XTaskQueueCreate", 0, 0 },
        { "xgameruntime.dll", "XTaskQueueSubmitCallback", 0, 0 },
        { "xgameruntime.dll", "XTaskQueueSubmitDelayedCallback", 0, 0 },
        { "xgameruntime.dll", "XTaskQueueDispatch", 0, 0 },
        { "xgameruntime.dll", "XTaskQueueTerminate", 0, 0 },
        { "xgameruntime.dll", "XTaskQueueIsTerminated", 0, 0 },
        { "xgameruntime.dll", "XTaskQueueCloseHandle", 0, 0 },
        { "xgameruntime.dll", "XTaskQueueGetCurrentProcessTaskQueue", 0, 0 },
        { "xgameruntime.dll", "XAsyncRun", 0, 0 },
        { "xgameruntime.dll", "XAsyncGetStatus", 0, 0 },
        { "xgameruntime.dll", "XAsyncBegin", 0, 0 },
        { "xgameruntime.dll", "XAsyncSchedule", 0, 0 },
        { "xgameruntime.dll", "XUserAddAsync", 0, 0 },
        { "xgameruntime.dll", "XUserAddResult", 0, 0 },
        { "xgameruntime.dll", "XUserGetLocalId", 0, 0 },
        { "xgameruntime.dll", "XUserGetGamertag", 0, 0 },
        { "xgameruntime.dll", "XUserCloseHandle", 0, 0 },
        { "xgameruntime.dll", "XSystemGetDeviceType", 0, 0 },
        { "xgameruntime.dll", "XSystemGetAnalyticsInfo", 0, 0 },
        { "xgameruntime.dll", "XSystemGetXboxLiveSandboxId", 0, 0 },
        { "xgameruntime.dll", "XPackageGetUserLocale", 0, 0 },
        { "xgameruntime.dll", "XGameGetXboxTitleId", 0, 0 },
    };
    enum { CREATE, SUBMIT, DELAYED, DISPATCH, TERMINATE, ISTERM, CLOSE, PROCQ, RUN, STATUS, BEGIN, SCHEDULE,
           UADD, URESULT, ULOCALID, UGAMERTAG, UCLOSE, DEVTYPE, ANALYTICS, SANDBOX, LOCALE, TITLEID, NIMP };
    /* .data: Q a queue, C1 the callback's count and canceled flag, B1 B2 B3 XAsyncBlocks, PC the
       provider's count of each operation, WC the work function's and the completion routine's counts,
       U a user, BUF a buffer, USED its size */
    const uint32_t Q = 0x3100, C1 = 0x3200, B1 = 0x3300, PC = 0x3400, WC = 0x3500, B2 = 0x3600,
                   B3 = 0x3700, U = 0x3800, BUF = 0x3900, USED = 0x39F0;
    /* the guest functions the HLE calls */
    const uint32_t CBA = 0x1F00, WORK = 0x1F20, DONE = 0x1F40, PROVIDER = 0x1F60;
    headers();
    imports(imps, NIMP);
    relocs();
    pc = CBA;                                     /* (ctx, canceled): [ctx] + 1, [ctx + 8] canceled */
    put("\x48\xFF\x01\x48\x89\x51\x08\xC3", 8);
    pc = WORK;                                    /* (block): [block.context] + 1; S_OK */
    put("\x48\x8B\x41\x08\x48\xFF\x00\x31\xC0\xC3", 10);
    pc = DONE;                                    /* (block): [block.context + 8] + 1 */
    put("\x48\x8B\x41\x08\x48\xFF\x40\x08\xC3", 9);
    pc = PROVIDER;                                /* (op, data): [data.context + 8 op] + 1; S_OK */
    put("\x48\x8B\x42\x18\x48\xFF\x04\xC8\x31\xC0\xC3", 11);
    pc = 0x1000;
    put("\x48\x83\xEC\x28", 4);
    /* a Manual queue: a callback runs when dispatched */
    movi(RCX, 0); movi(RDX, 0); lea(R8, Q); call_slot(imps[CREATE].slot); want32(0, 1);
    ld(RCX, Q); movi(RDX, 0); lea(R8, C1); lea(R9, CBA); call_slot(imps[SUBMIT].slot); want32(0, 2);
    ld(RAX, C1); want(0, 3);
    ld(RCX, Q); movi(RDX, 0); movi(R8, 0); call_slot(imps[DISPATCH].slot); bool_eax(); want(1, 4);
    ld(RAX, C1); want(1, 5);
    ld(RCX, Q); movi(RDX, 0); movi(R8, 0); call_slot(imps[DISPATCH].slot); bool_eax(); want(0, 6);
    /* a delayed one: not due at once, due within 100 ms */
    lea(RAX, CBA); put("\x48\x89\x44\x24\x20", 5);   /* the 5th argument */
    ld(RCX, Q); movi(RDX, 0); movi(R8, 50); lea(R9, C1); call_slot(imps[DELAYED].slot);
    ld(RCX, Q); movi(RDX, 0); movi(R8, 0); call_slot(imps[DISPATCH].slot); bool_eax(); want(0, 7);
    ld(RCX, Q); movi(RDX, 0); movi(R8, 100); call_slot(imps[DISPATCH].slot); bool_eax(); want(1, 8);
    ld(RAX, C1); want(2, 9);
    ld(RCX, Q); movi(RDX, 2); lea(R8, C1); lea(R9, CBA); call_slot(imps[SUBMIT].slot); want32(0x80070057, 10);
    /* terminated with WAIT: the queued callback delivered canceled; no submit after */
    ld(RCX, Q); movi(RDX, 0); lea(R8, C1); lea(R9, CBA); call_slot(imps[SUBMIT].slot);
    ld(RCX, Q); movi(RDX, 1); movi(R8, 0); movi(R9, 0); call_slot(imps[TERMINATE].slot); want32(0, 11);
    ld(RAX, C1); want(3, 12);
    lea(RAX, C1); ldx(8); want(1, 13);
    ld(RCX, Q); movi(RDX, 0); lea(R8, C1); lea(R9, CBA); call_slot(imps[SUBMIT].slot); want32(0x80004004, 14);
    ld(RCX, Q); call_slot(imps[ISTERM].slot); bool_eax(); want(1, 15);
    ld(RCX, Q); call_slot(imps[CLOSE].slot);
    /* an Immediate queue runs it in the submit */
    movi(RCX, 3); movi(RDX, 3); lea(R8, Q); call_slot(imps[CREATE].slot);
    ld(RCX, Q); movi(RDX, 0); lea(R8, C1); lea(R9, CBA); call_slot(imps[SUBMIT].slot);
    ld(RAX, C1); want(4, 16);
    ld(RCX, Q); call_slot(imps[CLOSE].slot);
    /* the process's queue: thread-pool ports, run by the HLE */
    lea(RCX, Q); call_slot(imps[PROCQ].slot); bool_eax(); want(1, 17);
    ld(RCX, Q); movi(RDX, 0); lea(R8, C1); lea(R9, CBA); call_slot(imps[SUBMIT].slot);
    ld(RAX, C1); want(5, 18);
    ld(RCX, Q); call_slot(imps[CLOSE].slot);
    /* XAsyncRun on the process's queue: the work, then the completion routine */
    lea(RAX, WC); st(B1 + 8, RAX); lea(RAX, DONE); st(B1 + 16, RAX);
    lea(RCX, B1); lea(RDX, WORK); call_slot(imps[RUN].slot); want32(0, 19);
    lea(RCX, B1); movi(RDX, 1); call_slot(imps[STATUS].slot); want32(0, 20);
    ld(RAX, WC); want(1, 21);
    lea(RAX, WC); ldx(8); want(1, 22);
    /* a provider on a Manual queue: Begin, pending, scheduled once, DoWork when dispatched, Cleanup */
    movi(RCX, 0); movi(RDX, 0); lea(R8, Q); call_slot(imps[CREATE].slot);
    ld(RAX, Q); st(B2, RAX);
    lea(RAX, PROVIDER); put("\x48\x89\x44\x24\x20", 5);
    lea(RCX, B2); lea(RDX, PC); movi(R8, 0x99); movi(R9, 0); call_slot(imps[BEGIN].slot); want32(0, 23);
    ld(RAX, PC); want(1, 24);
    lea(RCX, B2); movi(RDX, 0); call_slot(imps[STATUS].slot); want32(0x8000000A, 25);
    lea(RCX, B2); movi(RDX, 0); call_slot(imps[SCHEDULE].slot); want32(0, 26);
    lea(RCX, B2); movi(RDX, 0); call_slot(imps[SCHEDULE].slot); want32(0x8000FFFF, 27);
    ld(RCX, Q); movi(RDX, 0); movi(R8, 0); call_slot(imps[DISPATCH].slot); bool_eax(); want(1, 28);
    lea(RAX, PC); ldx(8); want(1, 29);
    lea(RAX, PC); ldx(32); want(1, 30);
    lea(RCX, B2); movi(RDX, 0); call_slot(imps[STATUS].slot); want32(0, 31);
    ld(RCX, Q); call_slot(imps[CLOSE].slot);
    /* the offline user */
    movi(RCX, 0); lea(RDX, B3); call_slot(imps[UADD].slot); want32(0, 32);
    lea(RCX, B3); lea(RDX, U); call_slot(imps[URESULT].slot); want32(0, 33);
    ld(RAX, U); put("\x48\x85\xC0", 3); unless(JNZ, 34);
    ld(RCX, U); lea(RDX, U + 8); call_slot(imps[ULOCALID].slot); want32(0, 35);
    ld(RAX, U + 8); want(1, 36);
    lea(RAX, USED); put("\x48\x89\x44\x24\x20", 5);
    ld(RCX, U); movi(RDX, 0); movi(R8, 16); lea(R9, BUF); call_slot(imps[UGAMERTAG].slot); want32(0, 37);
    ld(RAX, USED); want(5, 38);
    lea(RAX, USED); put("\x48\x89\x44\x24\x20", 5);
    ld(RCX, U); movi(RDX, 0); movi(R8, 2); lea(R9, BUF); call_slot(imps[UGAMERTAG].slot); want32(0x8007007A, 39);
    ld(RCX, U); call_slot(imps[UCLOSE].slot);
    /* the system, the package, the title */
    call_slot(imps[DEVTYPE].slot); want32(7, 40);
    lea(RCX, BUF); call_slot(imps[ANALYTICS].slot); lea(RCX, BUF); cmpr(RCX); unless(JZ, 41);
    lea(RAX, BUF); ldx32(0); want(10, 42);
    movi(RCX, 16); lea(RDX, BUF); lea(R8, USED); call_slot(imps[SANDBOX].slot); want32(0, 43);
    ld(RAX, USED); want(7, 44);
    movi(RCX, 16); lea(RDX, BUF); call_slot(imps[LOCALE].slot); want32(0, 45);
    movi(RCX, 0); call_slot(imps[TITLEID].slot); want32(0x80004003, 46);
    finish();
    if (pc > CBA) {
        fprintf(stderr, "mkxsx: xtask.exe's code runs into its callbacks\n");
        return 1;
    }
    return save(dir, "xtask.exe");
}

/* xlife.exe: the SDK library's start and end, the app state notifications, XMem's physical allocations by id */
static int xlife(const char *dir)
{
    struct imp imps[] = {
        { "xgameruntime.dll", "InitializeApiImplEx", 0, 0 },
        { "xgameruntime.dll", "UninitializeApiImpl", 0, 0 },
        { "xgameruntime.dll", "RegisterAppStateChangeNotification", 0, 0 },
        { "xgameruntime.dll", "RegisterAppConstrainedChangeNotification", 0, 0 },
        { "xgameruntime.dll", "XThreadAssertNotTimeSensitive", 0, 0 },
        { "xgameruntime.dll", "XMemAllocatePhysical", 0, 0 },
        { "xgameruntime.dll", "XMemFreePhysical", 0, 0 },
        { "xgameruntime.dll", "XMemMapVirtual", 0, 0 },
        { "xgameruntime.dll", "XMemUnmapVirtual", 0, 0 },
        { "xgameruntime.dll", "XMemGetPhysicalMemoryStats", 0, 0 },
        { "xgameruntime.dll", "XMemGetTitleMemoryInfo", 0, 0 },
    };
    enum { INIT, UNINIT, REGSTATE, REGCONSTR, ASSERTTS, ALLOC, FREE, MAP, UNMAP, STATS, INFO };
    /* .data: ID the allocation, VA its mapping, R1 R2 two registrations, S the statistics, T the title's memory */
    const uint32_t ID = 0x3100, VA = 0x3108, R1 = 0x3110, R2 = 0x3118, S = 0x3200, T = 0x3300;
    const uint32_t INVALID = 0x80070057, POINTER = 0x80004003;
    headers();
    imports(imps, 11);
    relocs();
    pc = 0x1000;
    put("\x48\x83\xEC\x28", 4);
    /* InitializeApiImplEx(build, revision, flags) is S_OK; the title's XMem calls follow it */
    call4(imps[INIT].slot, 0x2900, 1, 0, 0); want(0, 1);
    /* a registration is a token from A9900001h up, shared by the two kinds; a null routine is 87 */
    movi(RCX, 1); movi(RDX, 0); lea(R8, R1); call_slot(imps[REGSTATE].slot); want32(0, 2);
    ld(RAX, R1); movi(RCX, 0xA9900001u); cmpr(RCX); unless(JZ, 3);
    movi(RCX, 1); movi(RDX, 0); lea(R8, R2); call_slot(imps[REGCONSTR].slot); want32(0, 4);
    ld(RAX, R2); movi(RCX, 0xA9900002u); cmpr(RCX); unless(JZ, 5);
    movi(RCX, 0); movi(RDX, 0); lea(R8, R2); call_slot(imps[REGSTATE].slot); want32(87, 6);
    movi(RCX, 1); movi(RDX, 0); movi(R8, 0); call_slot(imps[REGSTATE].slot); want32(87, 7);
    call4(imps[ASSERTTS].slot, 0, 0, 0, 0);
    /* XMemAllocatePhysical: a size of 0, a null out pointer: E_INVALIDARG; 20000h bytes of 64 KiB pages: an id */
    movi(RCX, 0); movi(RDX, 0x10000); movi(R8, 1); lea(R9, ID); call_slot(imps[ALLOC].slot); want32(INVALID, 8);
    movi(RCX, 0x20000); movi(RDX, 0x10000); movi(R8, 1); movi(R9, 0); call_slot(imps[ALLOC].slot); want32(INVALID, 9);
    movi(RCX, 0x20000); movi(RDX, 0x10000); movi(R8, 1); lea(R9, ID); call_slot(imps[ALLOC].slot); want32(0, 10);
    ld(RAX, ID); put("\x48\x85\xC0", 3); unless(JNZ, 11);
    /* the statistics: 20000h bytes, one allocation, nothing mapped */
    lea(RCX, S); call_slot(imps[STATS].slot); want32(0, 12);
    lea(RAX, S); ldx(0); want(0x20000, 13);
    lea(RAX, S); ldx(8); want(1, 14);
    lea(RAX, S); ldx(16); want(0, 15);
    movi(RCX, 0); call_slot(imps[STATS].slot); want32(POINTER, 16);
    /* XMemMapVirtual(id, offset, size, write-combined, &VA): an id of 0, a size that is no multiple of 64 KiB, a
       range past the allocation: E_INVALIDARG; the whole run mapped */
    movi(RCX, 0); movi(RDX, 0); movi(R8, 0x20000); movi(R9, 0);
    lea(RAX, VA); put("\x48\x89\x44\x24\x20", 5); call_slot(imps[MAP].slot); want32(INVALID, 17);
    ld(RCX, ID); movi(RDX, 0); movi(R8, 0x30000); movi(R9, 0);
    lea(RAX, VA); put("\x48\x89\x44\x24\x20", 5); call_slot(imps[MAP].slot); want32(INVALID, 18);
    ld(RCX, ID); movi(RDX, 0); movi(R8, 0x20000); movi(R9, 0);
    lea(RAX, VA); put("\x48\x89\x44\x24\x20", 5); call_slot(imps[MAP].slot); want32(0, 19);
    ld(RAX, VA); put("\x48\x85\xC0", 3); unless(JNZ, 20);
    /* a write through the mapping, read back from a second mapping of the second page */
    ld(RAX, VA); addi(RAX, 0x10000); movi(RCX, 0x1234); stx();
    ld(RCX, ID); movi(RDX, 0x10000); movi(R8, 0x10000); movi(R9, 0);
    lea(RAX, R1); put("\x48\x89\x44\x24\x20", 5); call_slot(imps[MAP].slot); want32(0, 21);
    ld(RAX, R1); ldx(0); want(0x1234, 22);
    ld(RCX, R1); call_slot(imps[UNMAP].slot); want32(0, 23);
    /* the statistics: 20000h mapped bytes in one mapping; the title's memory is 13.5 GiB less the allocation */
    lea(RCX, S); call_slot(imps[STATS].slot); want32(0, 24);
    lea(RAX, S); ldx(16); want(0x20000, 25);
    lea(RAX, S); ldx(24); want(1, 26);
    lea(RCX, T); call_slot(imps[INFO].slot); want32(0, 27);
    lea(RAX, T); ldx(0); movi(RCX, 0x360000000ull); cmpr(RCX); unless(JZ, 28);
    lea(RAX, T); ldx(8); want(0x20000, 29);
    lea(RAX, T); ldx(24); movi(RCX, 0x360000000ull - 0x20000); cmpr(RCX); unless(JZ, 30);
    /* an allocation still mapped is not freed; an address that is no mapping is not unmapped; then both are done */
    ld(RCX, ID); call_slot(imps[FREE].slot); want32(INVALID, 31);
    ld(RCX, VA); addi(RCX, 0x10); call_slot(imps[UNMAP].slot); want32(INVALID, 32);
    ld(RCX, VA); call_slot(imps[UNMAP].slot); want32(0, 33);
    ld(RCX, VA); call_slot(imps[UNMAP].slot); want32(INVALID, 34);
    ld(RCX, ID); call_slot(imps[FREE].slot); want32(0, 35);
    ld(RCX, ID); call_slot(imps[FREE].slot); want32(INVALID, 36);
    movi(RCX, 0); call_slot(imps[FREE].slot); want32(INVALID, 37);
    lea(RCX, S); call_slot(imps[STATS].slot);
    lea(RAX, S); ldx(0); want(0, 38);
    call_slot(imps[UNINIT].slot);
    finish();
    return save(dir, "xlife.exe");
}

/* xuser.exe: XUser's gamer picture, token and signature (both encodings), resolves, sign-out deferral, change events */
static void zero_slot(uint8_t disp) { put("\x48\xC7\x44\x24", 4); b1(disp); d32(0); }
static void arg_addr(uint8_t disp, uint32_t rva) { lea(RAX, rva); put("\x48\x89\x44\x24", 4); b1(disp); }

static int xuser(const char *dir)
{
    struct imp imps[] = {
        { "xgameruntime.dll", "XUserAddAsync", 0, 0 },
        { "xgameruntime.dll", "XUserAddResult", 0, 0 },
        { "xgameruntime.dll", "XUserGetGamerPictureAsync", 0, 0 },
        { "xgameruntime.dll", "XUserGetGamerPictureResultSize", 0, 0 },
        { "xgameruntime.dll", "XUserGetGamerPictureResult", 0, 0 },
        { "xgameruntime.dll", "XUserGetTokenAndSignatureAsync", 0, 0 },
        { "xgameruntime.dll", "XUserGetTokenAndSignatureResultSize", 0, 0 },
        { "xgameruntime.dll", "XUserGetTokenAndSignatureResult", 0, 0 },
        { "xgameruntime.dll", "XUserGetTokenAndSignatureUtf16Async", 0, 0 },
        { "xgameruntime.dll", "XUserGetTokenAndSignatureUtf16ResultSize", 0, 0 },
        { "xgameruntime.dll", "XUserGetTokenAndSignatureUtf16Result", 0, 0 },
        { "xgameruntime.dll", "XUserResolveIssueWithUiAsync", 0, 0 },
        { "xgameruntime.dll", "XUserResolveIssueWithUiResult", 0, 0 },
        { "xgameruntime.dll", "XUserGetSignOutDeferral", 0, 0 },
        { "xgameruntime.dll", "XUserCloseSignOutDeferralHandle", 0, 0 },
        { "xgameruntime.dll", "XUserRegisterForChangeEvent", 0, 0 },
        { "xgameruntime.dll", "XUserUnregisterForChangeEvent", 0, 0 },
    };
    enum { ADD, ADDRES, PICA, PICSZ, PICRES, TOKA, TOKSZ, TOKRES, TOK16A, TOK16SZ, TOK16RES, RESA, RESRES,
           DEFGET, DEFCLOSE, EVREG, EVUNREG };
    /* .data: USER the user's handle, SZ and USED sizes, DEF a deferral, TOK a token, BLK the async blocks (40h
       bytes each, B0..B6), BUF a result buffer of 100h bytes */
    const uint32_t USER = 0x3100, SZ = 0x3108, USED = 0x3110, DEF = 0x3118, TOK = 0x3120, BLK = 0x3200, BUF = 0x3600;
    const uint32_t INVALID = 0x80070057, SMALL = 0x8007007A;
    const uint32_t B0 = BLK, B1 = BLK + 0x40, B2 = BLK + 0x80, B3 = BLK + 0xC0, B4 = BLK + 0x100, B5 = BLK + 0x140,
                   B6 = BLK + 0x180;
    headers();
    imports(imps, 17);
    relocs();
    pc = 0x1000;
    put("\x48\x83\xEC\x28", 4);
    /* the user */
    movi(RCX, 0); lea(RDX, B0); call_slot(imps[ADD].slot); want32(0, 1);
    lea(RCX, B0); lea(RDX, USER); call_slot(imps[ADDRES].slot); want32(0, 2);
    ld(RAX, USER); put("\x48\x85\xC0", 3); unless(JNZ, 3);
    /* the gamer picture: 70 bytes, whatever the size; a small buffer is asked again; no user is E_INVALIDARG */
    ld(RCX, USER); movi(RDX, 1); lea(R8, B1); call_slot(imps[PICA].slot); want32(0, 4);
    lea(RCX, B1); lea(RDX, SZ); call_slot(imps[PICSZ].slot); want32(0, 5);
    ld(RAX, SZ); want(70, 6);
    lea(RCX, B1); movi(RDX, 10); lea(R8, BUF); lea(R9, USED); call_slot(imps[PICRES].slot); want32(SMALL, 7);
    lea(RCX, B1); movi(RDX, 256); lea(R8, BUF); lea(R9, USED); call_slot(imps[PICRES].slot); want32(0, 8);
    ld(RAX, USED); want(70, 9);
    lea(RAX, BUF); ldx(0); movi(RCX, 0x0A1A0A0D474E5089ull); cmpr(RCX); unless(JZ, 10);   /* the PNG signature */
    movi(RCX, 0); movi(RDX, 1); lea(R8, B2); call_slot(imps[PICA].slot); want32(INVALID, 11);
    /* the token and signature, 8-bit: header 32 + token 43 + signature 21 bytes */
    put("\x48\x83\xEC\x30", 4);
    ld(RCX, USER); movi(RDX, 0); movi(R8, 0); movi(R9, 0);
    zero_slot(0x20); zero_slot(0x28); zero_slot(0x30); zero_slot(0x38); arg_addr(0x40, B3);
    call_slot(imps[TOKA].slot);
    put("\x48\x83\xC4\x30", 4); want32(0, 12);
    lea(RCX, B3); lea(RDX, SZ); call_slot(imps[TOKSZ].slot); want32(0, 13);
    ld(RAX, SZ); want(96, 14);
    put("\x48\x83\xEC\x30", 4);
    lea(RCX, B3); movi(RDX, 256); lea(R8, BUF); lea(R9, TOK); arg_addr(0x20, USED);
    call_slot(imps[TOKRES].slot);
    put("\x48\x83\xC4\x30", 4); want32(0, 15);
    ld(RAX, USED); want(96, 16);
    lea(RAX, BUF); ldx(0); want(43, 17);
    lea(RAX, BUF); ldx(8); want(21, 18);
    lea(RAX, BUF); ldx(16); lea(RCX, BUF); addi(RCX, 32); cmpr(RCX); unless(JZ, 19);
    lea(RAX, BUF); ldx(24); lea(RCX, BUF); addi(RCX, 75); cmpr(RCX); unless(JZ, 20);
    ld(RAX, TOK); lea(RCX, BUF); cmpr(RCX); unless(JZ, 21);
    lea(RAX, BUF); ldx(32); movi(RCX, 0x7820302E334C4258ull); cmpr(RCX); unless(JZ, 22);   /* "XBL3.0 x" */
    lea(RAX, BUF); ldx(41); movi(RCX, 0x3030303039303030ull); cmpr(RCX); unless(JZ, 23);   /* "00090000" */
    /* the same in UTF-16: header 32 + 2 * 43 + 2 * 21 bytes */
    put("\x48\x83\xEC\x30", 4);
    ld(RCX, USER); movi(RDX, 0); movi(R8, 0); movi(R9, 0);
    zero_slot(0x20); zero_slot(0x28); zero_slot(0x30); zero_slot(0x38); arg_addr(0x40, B4);
    call_slot(imps[TOK16A].slot);
    put("\x48\x83\xC4\x30", 4); want32(0, 24);
    lea(RCX, B4); lea(RDX, SZ); call_slot(imps[TOK16SZ].slot); want32(0, 25);
    ld(RAX, SZ); want(160, 26);
    put("\x48\x83\xEC\x30", 4);
    lea(RCX, B4); movi(RDX, 256); lea(R8, BUF); lea(R9, TOK); arg_addr(0x20, USED);
    call_slot(imps[TOK16RES].slot);
    put("\x48\x83\xC4\x30", 4); want32(0, 27);
    lea(RAX, BUF); ldx(32); movi(RCX, 0x0033004C00420058ull); cmpr(RCX); unless(JZ, 28);  /* "XBL3" as 16-bit units */
    lea(RAX, BUF); ldx(24); lea(RCX, BUF); addi(RCX, 118); cmpr(RCX); unless(JZ, 29);
    /* a resolve with UI: no UI, S_OK; a null url is E_INVALIDARG */
    ld(RCX, USER); lea(RDX, BUF); lea(R8, B5); call_slot(imps[RESA].slot); want32(0, 30);
    lea(RCX, B5); call_slot(imps[RESRES].slot); want32(0, 31);
    ld(RCX, USER); movi(RDX, 0); lea(R8, B6); call_slot(imps[RESA].slot); want32(INVALID, 32);
    /* the sign-out deferral: a handle; closed, its slot is the next one given */
    lea(RCX, DEF); call_slot(imps[DEFGET].slot); want32(0, 33);
    ld(RAX, DEF); put("\x48\x85\xC0", 3); unless(JNZ, 34);
    st(SZ, RAX);
    ld(RCX, DEF); call_slot(imps[DEFCLOSE].slot);
    lea(RCX, DEF); call_slot(imps[DEFGET].slot); want32(0, 35);
    ld(RAX, DEF); cmpm(SZ); unless(JZ, 36);
    /* the change events: tokens 1, 2; a null callback is E_INVALIDARG; Unregister is true for a given token */
    movi(RCX, 0); movi(RDX, 0); movi(R8, 1); lea(R9, TOK); call_slot(imps[EVREG].slot); want32(0, 37);
    ld(RAX, TOK); want(1, 38);
    movi(RCX, 0); movi(RDX, 0); movi(R8, 1); lea(R9, TOK); call_slot(imps[EVREG].slot); want32(0, 39);
    ld(RAX, TOK); want(2, 40);
    movi(RCX, 0); movi(RDX, 0); movi(R8, 0); lea(R9, TOK); call_slot(imps[EVREG].slot); want32(INVALID, 41);
    movi(RCX, 2); movi(RDX, 0); call_slot(imps[EVUNREG].slot); bool_eax(); want(1, 42);
    movi(RCX, 5); movi(RDX, 0); call_slot(imps[EVUNREG].slot); bool_eax(); want(0, 43);
    movi(RCX, 0); movi(RDX, 0); call_slot(imps[EVUNREG].slot); bool_eax(); want(0, 44);
    finish();
    return save(dir, "xuser.exe");
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "usage: mkxsx DIR\n");
        return 2;
    }
    return xload(argv[1]) | xmem(argv[1]) | xvirt(argv[1]) | xtask(argv[1]) | xlife(argv[1]) | xuser(argv[1]);
}
