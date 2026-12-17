/* setting.h - the settings a run was given, as the resolutes read them (src/run/hosts.lisp, docs/run.md).
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * A setting is an option of the binary's command line, declared once in the Lisp: (:setting "--fs-root" "FS_ROOT"
 * "DIR" "what") of define-options (src/run/cli.lisp). The parse hands the option's value to the platform
 * (host_arg_setting), which keeps it here under the setting's NAME; the run may set one itself
 * (host_setting_fresh_dir, host_setting_set). A resolute reads it by that name: CTIL_N(setting)("FS_ROOT"), not
 * from the environment (CLAUDE.md, "No getenv"). The platform copies each into the environment too (setting_keep)
 * while resolutes still read theirs there (tools/ci/getenv-left.txt): the copy goes with the last of them.
 *
 * The platform resolute defines these once a build: setstore.h, which unix.c and win32.c include. */
#ifndef CTIL_SETTING_H
#define CTIL_SETTING_H
#include <stdint.h>
#include "ctilrt.h"

/* the value the setting NAME was given, or NULL when it was given none or an empty one */
const char *CTIL_N(setting)(const char *name);
/* how a message names the setting NAME: the option that gave it ("--tty"), else NAME (the run set it, or none) */
const char *CTIL_N(setting_said)(const char *name);
/* the setting NAME becomes VALUE (copied), given by OPTION (the command line's own string, kept) or by the run
 * (NULL) -> 0, or -1 after saying why the store does not take it */
int32_t CTIL_N(setting_put)(const char *name, const char *option, const char *value);
#endif
