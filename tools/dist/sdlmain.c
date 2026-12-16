/* SPDX-License-Identifier: GPL-3.0-or-later
   sdlmain.c: the entry of the xmb GUI where SDL 3 must own it (Android, iOS), for tools/dist/dist.sh. SDL_main.h
   makes this main SDL's: on iOS, SDL's own main starts UIKit and then calls it; on Android, SDLActivity calls it
   from Java [SDL3-MAIN]. dist.sh compiles tools/gui/xmb.c with -Dmain=xspe_gui_main, so that xmb.c is not
   changed. On the other systems dist.sh does not use this file.

   On mobile targets an app starts with no arguments, read-only root CWD, and unset XDG/HOME/TMPDIR. Point them at
   the app's writable internal storage directory and pass --src <storage>/src so libgit2 can clone and update the
   source tree cleanly, and keep Android in landscape orientation so SDL_CreateWindow does not override the
   manifest's sensorLandscape back to FULL_SENSOR. */
#define _POSIX_C_SOURCE 200809L
#include <SDL3/SDL.h>
#include <SDL3/SDL_main.h>

#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

int xspe_gui_main(int argc, char **argv);

#if defined(SDL_PLATFORM_ANDROID)
/* xcc's C library: the APK's assets/xcc/libc (dist.sh, the names in assets/xcc/libc.txt), copied at each start (some
   200 KB, so an update's library replaces the last) to DATA/xcc/libc, which the app's builds give xcc as
   XCC_LIBC_DIR: xcc reads the library from a folder, and an app's assets are no files. xcc itself, cbcaot_a64 and its
   runtime are the APK's lib/arm64-v8a, where an app may run its programs. An APK without xcc has no libc.txt */
static void unpack_xcc_libc(const char *data)
{
	char dir[PATH_MAX], path[PATH_MAX], asset[PATH_MAX];
	size_t n = 0;
	char *list = SDL_LoadFile("xcc/libc.txt", &n);
	if (!list)
		return;
	snprintf(dir, sizeof dir, "%s/xcc", data);
	mkdir(dir, 0700);
	snprintf(dir, sizeof dir, "%s/xcc/libc", data);
	mkdir(dir, 0700);
	for (char *name = strtok(list, "\n"); name; name = strtok(NULL, "\n")) {
		size_t m = 0;
		snprintf(asset, sizeof asset, "xcc/libc/%s", name);
		void *b = SDL_LoadFile(asset, &m);
		if (!b) {
			SDL_Log("xspe: the APK's %s does not read: %s", asset, SDL_GetError());
			continue;
		}
		snprintf(path, sizeof path, "%s/%s", dir, name);
		FILE *f = fopen(path, "wb");
		if (!f || fwrite(b, 1, m, f) != m)
			SDL_Log("xspe: xcc's library file %s does not write", path);
		if (f)
			fclose(f);
		SDL_free(b);
	}
	SDL_free(list);
	setenv("XCC_LIBC_DIR", dir, 1);
}
#endif

static int get_storage_dir(char *out, size_t size)
{
	out[0] = 0;
#if defined(SDL_PLATFORM_ANDROID)
	const char *p = SDL_GetAndroidInternalStoragePath();
	if (p && p[0]) {
		snprintf(out, size, "%s", p);
		return 1;
	}
#elif defined(SDL_PLATFORM_IOS)
	char *p = SDL_GetPrefPath("dev.xspe", "xspe");
	if (p && p[0]) {
		snprintf(out, size, "%s", p);
		SDL_free(p);
		size_t n = strlen(out);
		while (n > 1 && out[n - 1] == '/')
			out[--n] = 0;
		return 1;
	}
	if (p)
		SDL_free(p);
#endif
	return 0;
}

int main(int argc, char *argv[])
{
#if defined(SDL_PLATFORM_ANDROID)
	if (!getenv("SDL_ORIENTATIONS"))
		SDL_SetHint(SDL_HINT_ORIENTATIONS, "LandscapeLeft LandscapeRight");
#endif
	char data[PATH_MAX], cfg[PATH_MAX], tmp[PATH_MAX], src[PATH_MAX];
	int have_src = 0;
	for (int i = 1; i < argc; i++)
		if (!strcmp(argv[i], "--src"))
			have_src = 1;

	int add_src = 0;
	if (get_storage_dir(data, sizeof data)) {
		const char *h = getenv("HOME");
		if (!h || !h[0] || !strcmp(h, "/"))
			setenv("HOME", data, 1);
		snprintf(cfg, sizeof cfg, "%s/config", data);
		mkdir(cfg, 0700);
		if (!getenv("XDG_CONFIG_HOME"))
			setenv("XDG_CONFIG_HOME", cfg, 1);
		snprintf(tmp, sizeof tmp, "%s/tmp", data);
		mkdir(tmp, 0700);
		if (!getenv("TMPDIR"))
			setenv("TMPDIR", tmp, 1);
#if defined(SDL_PLATFORM_ANDROID)
		unpack_xcc_libc(data);
#endif
		(void)chdir(data);
		if (!have_src) {
			snprintf(src, sizeof src, "%s/src", data);
			add_src = 1;
		}
	}

	if (!add_src)
		return xspe_gui_main(argc, argv);

	int base = argc > 0 ? argc : 1;
	char **v = malloc(((size_t)base + 3) * sizeof *v);
	if (!v)
		return 1;
	v[0] = argc > 0 ? argv[0] : (char *)"xspe";
	v[1] = (char *)"--src";
	v[2] = src;
	for (int i = 1; i < argc; i++)
		v[i + 2] = argv[i];
	v[base + 2] = NULL;
	int rc = xspe_gui_main(base + 2, v);
	free(v);
	return rc;
}
