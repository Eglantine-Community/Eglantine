/* SPDX-License-Identifier: GPL-3.0-or-later
   mach.h: the machines of a source tree, read at run time from src/sys/<machine>/machine.cmake and README.md. */
#ifndef GUI_MACH_H
#define GUI_MACH_H

#include <stddef.h>

#include "cmk.h"

typedef struct {
	char name[32];     /* the folder under src/sys */
	char title[96];    /* README.md's first heading: the long name */
	char sname[64];    /* XSPE_MACHINE_NAME: the short name, or "" */
	char maker[32];    /* XSPE_MACHINE_MAKER, or "" */
	char kind[16];     /* XSPE_MACHINE_KIND: home, handheld, computer, arcade, phone, program, chip, or "" */
	char gpus[96];     /* XSPE_MACHINE_GPUS: the GPU hosts it is described for (src/files.cmake: none is vk) */
	char modes[3][4];  /* XSPE_MACHINE_MODES: hle, mle, lle; the first is the default */
	int nmodes;
	char refused[512]; /* machine.cmake's FATAL_ERROR (a skeleton), or "" */
	int group;         /* its group of machines (mach_groups), -1 before they are read */
	int kind_known;    /* 0 when cmake/kinds.cmake does not declare its kind: it is in the last group */
} MachInfo;

/* a group of machines for a front end: the kinds of cmake/kinds.cmake with the same words */
typedef struct {
	char title[48]; /* XSPE_MACHINE_KIND_GROUP_<kind> */
	char icon[16];  /* XSPE_MACHINE_KIND_ICON_<kind>: console, handheld, arcade, computer, phone, chip */
	char kinds[96]; /* its kinds, apart by spaces */
	int n;          /* its machines */
} MachGroup;

/* the groups of SRC's cmake/kinds.cmake that have machines of M (N of them), in the order of
   XSPE_MACHINE_KINDS; each machine's group into its group -> their count into *OUT (malloc'd), or 0 when the file
   declares none (then each machine's group is -1) */
int mach_groups(const char *src, MachInfo *m, int n, MachGroup **out);

/* the parts of a machine's board for the Kit manager's picture of it (board.c), all of them read from the tree:
   PART_CPU the main CPU's model (XSPE_MACHINE_CPU); PART_COPRO the guests' other models (XSPE_<ISA>_MODELS, or the
   guest's name); PART_CHIP the devices on the chip: the Lisp files of the machine's own device areas
   (sys/<machine>/...) and of a dev/<x> area whose <x> those files' first lines name (dev/soc/tegra for the Switch,
   whose soc.lisp says "the Switch's Tegra X1");
   PART_MEM a memory: a file whose name has "ram" or "mem"; PART_CTRL the rest of the hardware: the other device
   areas, else the machine folder's own Lisp files that are not the run's (main, loop, sched, show...) */
enum { PART_CPU, PART_COPRO, PART_CHIP, PART_MEM, PART_CTRL };

/* where a part sits on the chip (board.c's floor plan), read from the words of its file's first line (for a
   processor its model's file, or its ISA's README heading): ROLE_MEMC a memory controller ("memory controller",
   "RDRAM interface"), ROLE_GPU ("GPU", "RDP", "graphics", "shader"), ROLE_DISPLAY ("display", "panel",
   "video", "scan"), ROLE_CPU ("CPU", "processor", "core"), ROLE_IO the rest; the first that matches in that
   order */
enum { ROLE_CPU, ROLE_GPU, ROLE_MEMC, ROLE_DISPLAY, ROLE_IO };

typedef struct {
	char name[24]; /* upper case: the model, the file's name, the area's last part */
	int kind;
	int role;
	char about[112]; /* the words of its file's first line after " - " (the tooltip), or "" */
	int on; /* 0: a device this mode does not model (device areas outside lle) */
	char file[160]; /* its Lisp under src/ (dev/soc/tegra/mc.lisp, isa/mips/model/vr4300.lisp), or "" */
} MachPart;

typedef struct {
	MachPart *v;
	int n, cap;
	char machine[32];
	char chip[24]; /* the chip's maker, from the dev/<x> area that the README names (TEGRA), or "" */
} MachParts;

void mach_parts_free(MachParts *p);

/* the machines of SRC, sorted by name: their count (0: none, or no tree) */
int mach_list(const char *src, MachInfo **out);
/* the text of the Components pane for MACHINE in MODE (NULL: its first); the kit's name into kit; the board's
   parts into *parts when it is not NULL */
char *mach_describe(const char *src, const char *machine, const char *mode, char *kit, unsigned long kitsize,
		    MachParts *parts);

/* the kit's file name after the CMake files ran, kit.<console>.<model>.<mode> in lower case, as cmake/kit.cmake
   names the binary (docs/run.md): the model is XSPE_MACHINE_CPU, else the first model of the first guest's
   XSPE_<ISA>_MODELS, else that guest's name */
void mach_kit_name(Cmk *m, const char *machine, char *out, size_t size);

#endif
