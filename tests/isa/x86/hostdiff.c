/* SPDX-License-Identifier: GPL-3.0-or-later
 * Run hostdiff.lisp's encoded register instructions, one per call. Never
 * map writable code executable. The register layout is shared with hostrun.S.
 */
#include <cpuid.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifdef _WIN32
#include <windows.h>
#else
#include <sys/mman.h>
#endif

struct state {
	uint64_t g[8];
	unsigned char v[4][64];
	uint64_t flags;
	uint32_t csr, saved;
};

extern void __attribute__((sysv_abi)) host_run(void *, struct state *, unsigned);

/* The normal CPUID and XCR0 probe (cmake/hostcpu.c) plus extensions
 * the build does not select. [SDM] Vol. 2, CPUID leaves 7.0 and 7.1. */
static int supported(const char *features, const char *name)
{
	unsigned a, b, c, d, sub = 0, ebx, ecx, edx = 0;
	char key[64];
	snprintf(key, sizeof key, " %s ", name);
	if (strstr(features, key))
		return 1;
	if (!strcmp(name, "AVX1"))
		return strstr(features, " AVX ") != NULL;
	if (!strcmp(name, "AVX512"))
		return strstr(features, " AVX512F ") != NULL;
	if (!strstr(features, " AVX ") || __get_cpuid_max(0, NULL) < 7)
		return 0;
	__cpuid_count(7, 0, a, b, c, d);
	if (a)
		__cpuid_count(7, 1, sub, ebx, ecx, edx);
	if (!strcmp(name, "VPCLMULQDQ")) return c & (1u << 10);
	if (!strcmp(name, "AVX-NE-CONVERT")) return edx & (1u << 5);
	if (!strcmp(name, "SM3")) return sub & (1u << 1);
	if (!strcmp(name, "SM4")) return sub & (1u << 2);
	if (!strstr(features, " AVX512F "))
		return 0;
	if (!strcmp(name, "AVX512VNNI")) return c & (1u << 11);
	if (!strcmp(name, "AVX512BF16")) return sub & (1u << 5);
	if (!strcmp(name, "AVX512FP16")) return d & (1u << 23);
	if (!strcmp(name, "AVX512IFMA")) return b & (1u << 21);
	return 0;
}

static void check(int ok)
{
	if (!ok) {
		fputs("hostdiff: malformed case or executable memory unavailable\n", stderr);
		exit(2);
	}
}

static char *token(void)
{
	char *s = strtok(NULL, " \r\n");
	check(s != NULL);
	return s;
}

static uint64_t number(int base)
{
	char *end, *s = token();
	uint64_t n = strtoull(s, &end, base);
	check(!*end);
	return n;
}

static unsigned digit(char c)
{
	if (c >= '0' && c <= '9')
		return c - '0';
	check(c >= 'A' && c <= 'F');
	return c - 'A' + 10;
}

static void value(unsigned char *v, unsigned n)
{
	const char *s = token();
	size_t len = strlen(s);
	check(len <= 2 * n);
	memset(v, 0, n);
	for (size_t i = 0; i < len; i++)
		v[i / 2] |= digit(s[len - i - 1]) << (4 * (i % 2));
}

static void show(const unsigned char *v, unsigned n)
{
	while (n)
		printf("%02X", v[--n]);
}

static void execute(struct state *s, unsigned width, const char *hex)
{
	size_t len = strlen(hex) / 2;
	check(len && len <= 15 && 2 * len == strlen(hex));
#ifdef _WIN32
	DWORD old;
	unsigned char *p = VirtualAlloc(NULL, 16, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
	check(p != NULL);
#else
	unsigned char *p = mmap(NULL, 16, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
	check(p != MAP_FAILED);
#endif
	for (size_t i = 0; i < len; i++)
		p[i] = digit(hex[2 * i]) * 16 + digit(hex[2 * i + 1]);
	p[len] = 0xc3; /* RET */
#ifdef _WIN32
	check(VirtualProtect(p, 16, PAGE_EXECUTE_READ, &old));
#else
	check(!mprotect(p, 16, PROT_READ | PROT_EXEC));
#endif
	host_run(p, s, width);
#ifdef _WIN32
	check(VirtualFree(p, 0, MEM_RELEASE));
#else
	check(!munmap(p, 16));
#endif
}

static int compare(const char *name, int report)
{
	struct state s = {0};
	unsigned width = number(10);
	check(width == 128 || width == 256 || width == 512);
	s.csr = number(16);
	s.flags = number(16);
	char *imm = token(), *bytes = token();
	for (int i = 0; i < 8; i++)
		s.g[i] = number(16);
	for (int i = 0; i < 4; i++)
		value(s.v[i], 64);
	unsigned mx = number(16);
	struct state input = s;
	execute(&s, width, bytes);
	int diff = mx && mx != s.csr;
	char *slot;
	int outputs = 0;
	while ((slot = strtok(NULL, " \r\n"))) {
		outputs++;
		unsigned r = atoi(slot), bits = number(10);
		check(r <= 12 && bits && (r == 12 || bits % 8 == 0));
		unsigned n = r == 12 ? 8 : bits / 8;
		check(n && n <= (r < 8 ? 8 : 64));
		unsigned char got[64];
		value(got, n);
		uint64_t flags = s.flags & bits;
		const unsigned char *cpu = r < 8 ? (unsigned char *)&s.g[r] :
		                           r == 12 ? (unsigned char *)&flags : s.v[r - 8];
		if (memcmp(cpu, got, n))
			diff = 1;
		if (diff && report) {
			printf("DIFF %s %s imm=%s flags=%llX csr=%X", name, bytes, imm,
			       (unsigned long long)input.flags, input.csr);
			for (int i = 0; i < 8; i++)
				if (i != 4 && i != 5)
					printf(" g%d=%llX", i, (unsigned long long)input.g[i]);
			for (int i = 0; i < 4; i++) {
				printf(" v%d=", i);
				show(input.v[i], width / 8);
			}
			printf(" slot=%u CPU=", r);
			show(cpu, n);
			if (mx)
				printf("/%X", s.csr);
			printf(" got=");
			show(got, n);
			if (mx)
				printf("/%X", mx);
			putchar('\n');
			report = 0;
		}
	}
	check(outputs);
	return diff;
}

int main(int argc, char **argv)
{
	check(argc == 3);
	int count = atoi(argv[1]), forms = 0, skipped = 0, cases = 0, bad = 0, seen = 0, diff = 0;
	char line[4096], name[256] = "";
	int active = 0, known = 0, differences = 0;
	setvbuf(stdout, NULL, _IOLBF, 0);
	while (fgets(line, sizeof line, stdin)) {
		check(strchr(line, '\n') != NULL);
		if (line[0] != 'C') {
			check(!active || seen == count);
			active = 0;
			if (line[0] == 'S') {
				printf("SKIP %s", line + 2);
				skipped++;
				continue;
			}
			known = line[0] == 'K';
			check(known || line[0] == 'F');
			strtok(line, " ");
			snprintf(name, sizeof name, "%s", token());
			char *feature;
			while ((feature = strtok(NULL, " \r\n")))
				if (!supported(argv[2], feature))
					break;
			if (feature) {
				printf("SKIP %s CPUID/XCR0 %s\n", name, feature);
				skipped++;
				continue;
			}
			printf("RUN %s%s\n", name, known ? " (known difference)" : "");
			active = 1;
			seen = diff = 0;
			forms++;
		} else if (active) {
			strtok(line, " ");
			if (compare(name, !diff) && !diff) {
				diff = 1;
				differences++;
				if (!known)
					bad++;
			}
			seen++;
			cases++;
		}
	}
	check(!ferror(stdin) && forms && cases == forms * count);
	printf("%d forms, %d cases, %d skipped, %d differing forms, %d unexpected\n",
	       forms, cases, skipped, differences, bad);
	return bad != 0;
}
