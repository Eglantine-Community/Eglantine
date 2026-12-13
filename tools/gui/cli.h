/* SPDX-License-Identifier: GPL-3.0-or-later */
/* cli.h - the tools of the command line of tools/gui (README.md, "Without a window"): the build of a kit
   without CMake, its options, a machine's own options, the accuracy presets, the list of machines, the ISAs
   read, the sync of the sources, and the build's own cmake -P and -E. xmb runs them before it opens a window;
   xmbtools (nofe.c) is xmb with only these. */
#ifndef CLI_H
#define CLI_H

#include <stdio.h>

/* the tools' words for usage (PROG the program's name) */
void cli_usage(FILE *f, const char *prog);

/* the tool that ARGV names, run -> its exit status; or -1 when ARGV names no tool (the caller's own options:
   xmb's window). SELF is the program's own path (front_build calls it as cmake -P). */
int cli_run(int argc, char **argv, const char *prog, const char *self);

#endif
