/* SPDX-License-Identifier: GPL-3.0-or-later
   spawn.c: dos_run (spawn.h), MS-DOS's way to run a command: no fork(), so the command runs to its end with
   spawnvp(P_WAIT) ([DOSVGA]'s DJGPP, unverified), its output sent to a file through dup2 around it. Built only by
   `make dos`. */
#include "port.h"

#ifdef __DJGPP__
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <process.h>
#include <stdio.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#include "spawn.h"

int dos_run(char *const argv[], const char *dir, const char *out)
{
	char here[PATH_MAX];
	int saved[2] = {-1, -1}, fd = -1;
	if (!getcwd(here, sizeof here))
		here[0] = 0;
	fflush(stdout);
	fflush(stderr);
	if (out) {
		fd = open(out, O_WRONLY | O_CREAT | O_TRUNC, 0666);
		if (fd < 0) {
			fprintf(stderr, "%s: %s\n", out, strerror(errno));
			return 127 << 8;
		}
		saved[0] = dup(1), saved[1] = dup(2);
		dup2(fd, 1), dup2(fd, 2);
		close(fd);
	}
	int rc = -1;
	if (dir && *dir && chdir(dir)) {
		fprintf(stderr, "%s: %s\n", dir, strerror(errno));
	} else {
		rc = spawnvp(P_WAIT, argv[0], argv);
		if (rc < 0)
			fprintf(stderr, "%s: %s\n", argv[0], strerror(errno));
	}
	fflush(stdout);
	fflush(stderr);
	if (out) {
		dup2(saved[0], 1), dup2(saved[1], 2);
		close(saved[0]), close(saved[1]);
	}
	if (dir && *dir && here[0])
		chdir(here);
	return rc < 0 ? 127 << 8 : (rc & 0xff) << 8;
}
#else
typedef int spawn_unused; /* POSIX systems fork (build.c, cmk.c, proc.c) */
#endif
