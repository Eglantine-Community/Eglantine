/* SPDX-License-Identifier: GPL-3.0-or-later
   tests/pathtest.c: port.h's path syntax, as POSIX and as Windows and MS-DOS read it, on any system: the root of
   each path and its split into the folder and the last name (front.c's resolve_src_path, default_src_for; sync.c's
   url_local). make check runs it. */
#include "../port.h"

#include <stdio.h>
#include <string.h>

static const struct {
	int dos;
	const char *path;
	size_t root;
	const char *parent, *name;
} cases[] = {
	{0, "src", 0, "", "src"},
	{0, "sub/dir", 0, "sub", "dir"},
	{0, "sub/dir/", 0, "sub", "dir"},
	{0, "sub//dir//", 0, "sub", "dir"},
	{0, "/dir", 1, "/", "dir"},
	{0, "/a/b", 1, "/a", "b"},
	{0, "/", 1, "/", ""},
	{0, "./x", 0, ".", "x"},
	{0, "sub\\dir", 0, "", "sub\\dir"},
	{0, "C:\\dir", 0, "", "C:\\dir"},
	{0, "C:/dir", 0, "C:", "dir"},
	{1, "src", 0, "", "src"},
	{1, "sub\\dir", 0, "sub", "dir"},
	{1, "sub\\dir\\", 0, "sub", "dir"},
	{1, "sub/dir", 0, "sub", "dir"},
	{1, "a\\b/c", 0, "a\\b", "c"},
	{1, "C:\\dir", 3, "C:\\", "dir"},
	{1, "C:\\a\\b", 3, "C:\\a", "b"},
	{1, "C:/dir", 3, "C:/", "dir"},
	{1, "c:dir", 2, "c:", "dir"},
	{1, "C:\\", 3, "C:\\", ""},
	{1, "\\dir", 1, "\\", "dir"},
	{1, "/dir", 1, "/", "dir"},
	{1, ".\\x", 0, ".", "x"},
	{1, "git@host:org/repo", 0, "git@host:org", "repo"},
	{1, "1:x", 0, "", "1:x"},
};

int main(void)
{
	int bad = 0;
	size_t n = sizeof cases / sizeof cases[0];
	for (size_t i = 0; i < n; i++) {
		const char *p = cases[i].path;
		size_t parent, name, end = path_split(p, cases[i].dos, &parent, &name);
		size_t root = path_root(p, cases[i].dos);
		char gp[64], gn[64];
		snprintf(gp, sizeof gp, "%.*s", (int)parent, p);
		snprintf(gn, sizeof gn, "%.*s", (int)(end - name), p + name);
		if (root != cases[i].root || strcmp(gp, cases[i].parent) || strcmp(gn, cases[i].name)) {
			printf("FAIL %s \"%s\": root %zu folder \"%s\" name \"%s\", want root %zu folder \"%s\" name \"%s\"\n",
			       cases[i].dos ? "dos" : "posix", p, root, gp, gn, cases[i].root, cases[i].parent, cases[i].name);
			bad++;
		}
	}
	if (bad)
		return 1;
	printf("path: %zu cases split as POSIX and as Windows read them\n", n);
	return 0;
}
