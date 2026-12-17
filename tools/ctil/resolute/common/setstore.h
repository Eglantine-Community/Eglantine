/* setstore.h - setting.h's store, and the host interfaces that read it (src/run/hosts.lisp:
 * host-setting-given, host-setting-byte). Included by the platform resolute once (unix.c, win32.c), which defines
 * the ones that set a setting (host-arg-setting, host-setting-fresh-dir, host-setting-set) with CTIL_N(setting_put).
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * A table of SETTINGS_MAX settings, index 0 none, each a name, the option that gave it and the offset of its value
 * in a pool of SETTING_POOL bytes (offset 0 none). A value set again takes new bytes of the pool: a run sets a
 * handful, once each. */
#include <stdio.h>
#include <string.h>
#include "setting.h"

#define SETTINGS_MAX 64u        /* the settings a run holds */
#define SETTING_NAME_MAX 40u    /* a name's bytes, its 0 included */
#define SETTING_POOL 65536u     /* the values' bytes, each one's 0 included */

static struct {
	char name[SETTING_NAME_MAX];
	uint32_t value;     /* the offset of its value in setting_pool */
	const char *option; /* the option that gave it (the command line's string), NULL when the run set it */
} setting_table[SETTINGS_MAX + 1u];
static uint32_t setting_count;
static char setting_pool[SETTING_POOL];
static uint32_t setting_pool_used = 1u;

/* the index of the setting NAME in setting_table, 0 when it has none */
static uint32_t setting_index(const char *name)
{
	uint32_t i;
	for (i = 1u; i <= setting_count; i++)
		if (!strcmp(setting_table[i].name, name))
			return i;
	return 0u;
}

const char *CTIL_N(setting)(const char *name)
{
	uint32_t i = setting_index(name);
	const char *v = i ? setting_pool + setting_table[i].value : NULL;
	return v && *v ? v : NULL;
}

const char *CTIL_N(setting_said)(const char *name)
{
	uint32_t i = setting_index(name);
	return i && setting_table[i].option ? setting_table[i].option : name;
}

int32_t CTIL_N(setting_put)(const char *name, const char *option, const char *value)
{
	size_t n = strlen(name), v = strlen(value);
	uint32_t i = setting_index(name);
	if (n >= SETTING_NAME_MAX) {
		fprintf(stderr, CTIL_NAME ": the setting %s: a name of %zu bytes, and the store takes %u\n", name, n,
			SETTING_NAME_MAX - 1u);
		return -1;
	}
	if (!i && setting_count == SETTINGS_MAX) {
		fprintf(stderr, CTIL_NAME ": the setting %s: the store holds %u settings, all taken\n", name, SETTINGS_MAX);
		return -1;
	}
	if (v >= SETTING_POOL - setting_pool_used) {
		fprintf(stderr, CTIL_NAME ": the setting %s: a value of %zu bytes, and the store has %u left of %u\n", name,
			v, SETTING_POOL - setting_pool_used - 1u, SETTING_POOL);
		return -1;
	}
	if (!i) {
		i = ++setting_count;
		memcpy(setting_table[i].name, name, n + 1u);
	}
	memcpy(setting_pool + setting_pool_used, value, v + 1u);
	setting_table[i].value = setting_pool_used;
	setting_table[i].option = option;
	setting_pool_used += (uint32_t)v + 1u;
	return 0;
}

uint8_t CTIL_N(host_setting_given)(const char *name)
{
	return CTIL_N(setting)(name) != NULL;
}

int32_t CTIL_N(host_setting_byte)(const char *name, uint32_t k)
{
	const char *v = CTIL_N(setting)(name);
	if (v == NULL)
		return -2;
	return k < strlen(v) ? (int32_t)(unsigned char)v[k] : -1;
}
