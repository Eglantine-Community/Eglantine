/* SPDX-License-Identifier: GPL-3.0-or-later
   sync.h: source-tree synchronisation (auto-clone into src/ and fast-forward pull of origin/main) via libgit2,
   with a graceful offline/no-libgit2 fallback for minimal or MS-DOS builds. */
#ifndef GUI_SYNC_H
#define GUI_SYNC_H

#include <stddef.h>

#define XSPE_SYNC_DEFAULT_URL "https://github.com/scarletnx/xspe.git"
#define XSPE_SYNC_DEFAULT_BRANCH "main"

typedef enum {
	SYNC_OK = 0,           /* cloned or fast-forwarded cleanly */
	SYNC_UP_TO_DATE = 1,   /* already up to date (or existing non-git tree) */
	SYNC_ERR = -1,         /* network, git, or filesystem error */
	SYNC_DIRTY = -2,       /* tracked files modified locally; refusing to clobber */
	SYNC_DIVERGED = -3,    /* local branch diverged from origin/<branch>; cannot fast-forward */
	SYNC_UNAVAILABLE = -4  /* built without libgit2 and tree is absent */
} SyncResult;

typedef struct {
	const char *stage;     /* short label: "Fetching", "Checking out", ... */
	unsigned int done;
	unsigned int total;
	size_t bytes;
} SyncProgress;

/* return non-zero from the callback to cancel the operation */
typedef int (*SyncProgressFn)(void *ctx, const SyncProgress *p);

typedef struct {
	SyncResult code;
	int updated;           /* 1 when cloned or HEAD moved forward */
	char head[16];         /* short commit SHA (12 hex chars), or "" */
	char prev_head[16];    /* previous short commit SHA before update, or "" */
	char msg[512];         /* human-readable status or error message */
} SyncStatus;

/* 1 when compiled with libgit2 support, 0 otherwise */
int xspe_sync_supported(void);

/* 1 when DIR is a git repository */
int xspe_sync_is_repo(const char *dir);

/* short commit SHA of DIR's HEAD into OUT -> 1 on success, 0 otherwise */
int xspe_sync_head(const char *dir, char *out, size_t size);

/* clone URL (NULL -> XSPE_SYNC_DEFAULT_URL) into DIR on BRANCH (NULL -> "main") */
SyncResult xspe_sync_clone(const char *url, const char *dir, const char *branch, SyncProgressFn cb, void *ctx,
			   SyncStatus *st);

/* fetch origin and fast-forward DIR to origin/BRANCH (NULL -> "main"); refuses dirty tracked files or divergence */
SyncResult xspe_sync_update(const char *dir, const char *branch, SyncProgressFn cb, void *ctx, SyncStatus *st);

/* if DIR is missing/empty, clone URL into it; if DIR is a git repo, fast-forward update it; if DIR already holds a
   non-git xspe source tree, leave it intact and report SYNC_UP_TO_DATE */
SyncResult xspe_sync_ensure(const char *url, const char *dir, const char *branch, SyncProgressFn cb, void *ctx,
			    SyncStatus *st);

#endif
