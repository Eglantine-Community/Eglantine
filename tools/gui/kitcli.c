/* SPDX-License-Identifier: GPL-3.0-or-later */
/* kitcli.c - kitcli, the tools of tools/gui without a window (cli.h): no X11, no SDL, the system's cc only */
#include "port.h"
#include "cli.h"
#include "front.h"

#include <stdio.h>
#include <string.h>

int main(int argc, char **argv)
{
	char self[PATH_MAX];
	self_path(argv[0], self, sizeof self);
	if (argc < 2 || !strcmp(argv[1], "--help") || !strcmp(argv[1], "-h")) {
		printf("usage:\n");
		cli_usage(stdout, "kitcli");
		return argc < 2 ? 2 : 0;
	}
	int rc = cli_run(argc, argv, "kitcli", self);
	if (rc == -1) {
		fprintf(stderr, "kitcli: no tool named (--build, --options, --list, ...)\nusage:\n");
		cli_usage(stderr, "kitcli");
		return 2;
	}
	return rc;
}
