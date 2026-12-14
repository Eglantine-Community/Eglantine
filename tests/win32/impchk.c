/* impchk.c - each import of a Windows program, looked up on the Windows it runs on (XSPE_PLATFORM=win32's kits).
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 *   impchk PROGRAM.EXE
 *
 * Reads PROGRAM's import table from the file (no load: a program that Windows refuses is still read), loads each DLL
 * it names and asks GetProcAddress for each name and ordinal. Prints one line for each import Windows does not have
 * ("missing DLL!name") and a total; the exit status is the number missing (0: Windows loads it). A kit for Windows 98
 * is checked so on Windows 98 itself, where its loader would only say "linked to a missing export".
 * Runs on Windows 95 and later: kernel32 and msvcrt.dll alone.
 * Compile: i686-w64-mingw32-gcc -O2 -mcrtdll=msvcrt-os -D_WIN32_WINNT=0x0400 -o IMPCHK.EXE impchk.c */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static unsigned char *img;
static long img_n;

/* the file offset of RVA, through the section table */
static unsigned char *at(IMAGE_NT_HEADERS32 *nt, DWORD rva)
{
	IMAGE_SECTION_HEADER *s = IMAGE_FIRST_SECTION(nt);
	unsigned i;
	for (i = 0; i < nt->FileHeader.NumberOfSections; i++) {
		DWORD size = s[i].Misc.VirtualSize > s[i].SizeOfRawData ? s[i].Misc.VirtualSize : s[i].SizeOfRawData;
		if (rva >= s[i].VirtualAddress && rva < s[i].VirtualAddress + size) {
			DWORD off = rva - s[i].VirtualAddress + s[i].PointerToRawData;
			return off < (DWORD)img_n ? img + off : NULL;
		}
	}
	return NULL;
}

int main(int argc, char **argv)
{
	FILE *f;
	IMAGE_DOS_HEADER *dos;
	IMAGE_NT_HEADERS32 *nt;
	IMAGE_IMPORT_DESCRIPTOR *d;
	unsigned total = 0, missing = 0;
	if (argc != 2) {
		fprintf(stderr, "impchk PROGRAM.EXE\n");
		return 255;
	}
	f = fopen(argv[1], "rb");
	if (!f) {
		fprintf(stderr, "impchk: %s: cannot open it\n", argv[1]);
		return 255;
	}
	fseek(f, 0, SEEK_END);
	img_n = ftell(f);
	fseek(f, 0, SEEK_SET);
	img = malloc((size_t)img_n);
	if (!img || fread(img, 1, (size_t)img_n, f) != (size_t)img_n) {
		fprintf(stderr, "impchk: %s: cannot read it\n", argv[1]);
		return 255;
	}
	fclose(f);
	dos = (IMAGE_DOS_HEADER *)img;
	nt = (IMAGE_NT_HEADERS32 *)(img + dos->e_lfanew);
	if (dos->e_magic != IMAGE_DOS_SIGNATURE || nt->Signature != IMAGE_NT_SIGNATURE ||
	    nt->OptionalHeader.Magic != IMAGE_NT_OPTIONAL_HDR32_MAGIC) {
		fprintf(stderr, "impchk: %s: not a 32-bit PE program\n", argv[1]);
		return 255;
	}
	printf("impchk: %s: subsystem %u.%u, OS %u.%u\n", argv[1], nt->OptionalHeader.MajorSubsystemVersion,
	       nt->OptionalHeader.MinorSubsystemVersion, nt->OptionalHeader.MajorOperatingSystemVersion,
	       nt->OptionalHeader.MinorOperatingSystemVersion);
	d = (IMAGE_IMPORT_DESCRIPTOR *)at(nt, nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress);
	for (; d && d->Name; d++) {
		const char *dll = (const char *)at(nt, d->Name);
		DWORD *thunk = (DWORD *)at(nt, d->OriginalFirstThunk ? d->OriginalFirstThunk : d->FirstThunk);
		HMODULE h = LoadLibraryA(dll);
		unsigned n = 0, gone = 0;
		for (; thunk && *thunk; thunk++, n++) {
			char ord[16];
			const char *name;
			FARPROC p;
			if (*thunk & IMAGE_ORDINAL_FLAG32) {
				sprintf(ord, "#%lu", (unsigned long)(*thunk & 0xFFFFu));
				name = ord;
				p = h ? GetProcAddress(h, (LPCSTR)(ULONG_PTR)(*thunk & 0xFFFFu)) : NULL;
			} else {
				name = (const char *)at(nt, *thunk) + 2;
				p = h ? GetProcAddress(h, name) : NULL;
			}
			if (!p) {
				printf("missing %s!%s\n", dll, name);
				gone++;
			}
		}
		printf("%s: %u imports, %u missing%s\n", dll, n, gone, h ? "" : " (the DLL is not here)");
		total += n;
		missing += gone;
	}
	printf("impchk: %u imports, %u missing\n", total, missing);
	return (int)missing;
}
