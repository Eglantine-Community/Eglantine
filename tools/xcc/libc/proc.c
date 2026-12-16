/* SPDX-License-Identifier: GPL-3.0-or-later */
/*
 * proc.c: POSIX's calls of a process ([POSIX]) through the bitcode's sys
 * calls 14 to 32 (src/isa/cbc/sys.lisp, <xcc/sys.h>): fork, exec and wait, pipes
 * and descriptors, poll, signals and their sets, alarm, the parent's death
 * (Linux's prctl), the processors, stat and the names of a directory.
 * What the sys calls cannot do is refused with an errno, and said on stderr
 * one time (tools/xcc/README.md, B3 to B9).
 */
#include <dirent.h>
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/wait.h>
#include <unistd.h>
#include <xcc/sys.h>

/* a sys call's answer as POSIX gives it: -1 with errno set for a negative one */
static long long
proc_ret(long long r)
{
	if (r < 0) {
		errno = (int)-r;
		return -1;
	}
	return r;
}

/* what the library cannot do, on stderr one time for each NAME's slot */
static void
proc_say(int *said, const char *what)
{
	if (!*said) {
		*said = 1;
		fputs(what, stderr);
	}
}

/* ---- fork, with pthread_atfork's handlers (pthread.c) ---- */

#define ATFORK_MAX 16
static struct {
	void (*prepare[ATFORK_MAX])(void), (*parent[ATFORK_MAX])(void), (*child[ATFORK_MAX])(void);
	int n;
} g_atfork;

/* the handlers of pthread_atfork: prepare in the reverse order, parent and
 * child in the order given ([POSIX] pthread_atfork) -> 0, or ENOMEM past
 * ATFORK_MAX */
int
__xcc_atfork(void (*prepare)(void), void (*parent)(void), void (*child)(void))
{
	if (g_atfork.n == ATFORK_MAX)
		return ENOMEM;
	g_atfork.prepare[g_atfork.n] = prepare;
	g_atfork.parent[g_atfork.n] = parent;
	g_atfork.child[g_atfork.n] = child;
	g_atfork.n++;
	return 0;
}

/* the streams are flushed first, so that the child does not write again
 * what the parent's buffers held */
pid_t
fork(void)
{
	long long r;
	int i;

	for (i = g_atfork.n - 1; i >= 0; i--)
		if (g_atfork.prepare[i])
			g_atfork.prepare[i]();
	fflush(NULL);
	r = proc_ret(__xcc_sys(XCC_SYS_FORK, 0, 0, 0, 0, 0, 0));
	for (i = 0; i < g_atfork.n; i++) {
		void (*f)(void) = r == 0 ? g_atfork.child[i] : g_atfork.parent[i];

		if (f)
			f();
	}
	return (pid_t)r;
}

/* the options: WNOHANG only; another is EINVAL */
pid_t
waitpid(pid_t p, int *s, int o)
{
	if (o & ~WNOHANG) {
		errno = EINVAL;
		return -1;
	}
	return (pid_t)proc_ret(__xcc_sys(XCC_SYS_WAIT, p, (long long)(uintptr_t)s, o, 0, 0, 0));
}

pid_t wait(int *s) { return waitpid(-1, s, 0); }

int
pipe(int fd[2])
{
	return (int)proc_ret(__xcc_sys(XCC_SYS_PIPE, (long long)(uintptr_t)fd, 0, 0, 0, 0, 0));
}

int dup(int fd) { return (int)proc_ret(__xcc_sys(XCC_SYS_DUP, fd, 0, 0, 0, 0, 0)); }
int dup2(int a, int b) { return (int)proc_ret(__xcc_sys(XCC_SYS_DUP2, a, b, 0, 0, 0, 0)); }
int kill(pid_t p, int s) { return (int)proc_ret(__xcc_sys(XCC_SYS_KILL, p, s, 0, 0, 0, 0)); }
int raise(int s) { return kill(getpid(), s); }
pid_t getppid(void) { return (pid_t)__xcc_sys(XCC_SYS_GETPPID, 0, 0, 0, 0, 0, 0); }
unsigned alarm(unsigned s) { return (unsigned)__xcc_sys(XCC_SYS_ALARM, s, 0, 0, 0, 0, 0); }

/* struct pollfd is the sys call's entry: 8 bytes, the descriptor, the
 * events asked, the events that came */
int
poll(struct pollfd *f, nfds_t n, int t)
{
	return (int)proc_ret(__xcc_sys(XCC_SYS_POLL, (long long)(uintptr_t)f, (long long)n, t, 0, 0, 0));
}

/* Linux's prctl: PR_SET_PDEATHSIG only; another option is EINVAL */
int
prctl(int o, unsigned long a, unsigned long b, unsigned long c, unsigned long d)
{
	(void)b, (void)c, (void)d;
	if (o != PR_SET_PDEATHSIG) {
		errno = EINVAL;
		return -1;
	}
	return (int)proc_ret(__xcc_sys(XCC_SYS_PARENT_DEATH, (long long)a, 0, 0, 0, 0, 0));
}

/* _SC_NPROCESSORS_ONLN only; another name is EINVAL */
long
sysconf(int n)
{
	if (n != _SC_NPROCESSORS_ONLN) {
		errno = EINVAL;
		return -1;
	}
	return (long)__xcc_sys(XCC_SYS_CPUS, 0, 0, 0, 0, 0, 0);
}

/* the program at P in place of this one, with this process's environment:
 * returns only on failure ([POSIX] exec). execvp takes P as it is when it
 * has a '/', else each directory of PATH in turn */
int
execv(const char *p, char *const a[])
{
	fflush(NULL);
	return (int)proc_ret(__xcc_sys(XCC_SYS_EXEC, (long long)(uintptr_t)p, (long long)(uintptr_t)a, 0, 0, 0, 0));
}

int
execvp(const char *f, char *const a[])
{
	const char *path, *e;
	char full[4096];
	int err = ENOENT;
	size_t n, m;

	if (strchr(f, '/') != NULL)
		return execv(f, a);
	path = getenv("PATH");
	if (path == NULL)
		path = "/usr/bin:/bin";
	m = strlen(f);
	for (;;) {
		e = strchr(path, ':');
		n = e ? (size_t)(e - path) : strlen(path);
		if (n + m + 2 <= sizeof full) {
			memcpy(full, n ? path : ".", n ? n : 1);
			full[n ? n : 1] = '/';
			memcpy(full + (n ? n : 1) + 1, f, m + 1);
			execv(full, a);
			if (errno != ENOENT)
				err = errno;
		}
		if (e == NULL)
			break;
		path = e + 1;
	}
	errno = err;
	return -1;
}

/* ---- files and directories ---- */

mode_t umask(mode_t m) { return (mode_t)__xcc_sys(XCC_SYS_UMASK, m, 0, 0, 0, 0, 0); }

/* the working directory's path into B, N bytes with its ending zero: B, or NULL with errno (ERANGE where it does
 * not fit, EINVAL for no room at all). POSIX leaves a null B open; glibc's allocation for it is not done here */
char *
getcwd(char *b, size_t n)
{
	if (b == NULL || n == 0) {
		errno = EINVAL;
		return NULL;
	}
	return proc_ret(__xcc_sys(XCC_SYS_GETCWD, (long long)(uintptr_t)b, (long long)n, 0, 0, 0, 0)) < 0 ? NULL : b;
}

int
chmod(const char *p, mode_t m)
{
	return (int)proc_ret(__xcc_sys(XCC_SYS_CHMOD, (long long)(uintptr_t)p, m, 0, 0, 0, 0));
}

int
stat(const char *restrict p, struct stat *restrict b)
{
	return (int)proc_ret(__xcc_sys(XCC_SYS_STAT, (long long)(uintptr_t)p, (long long)(uintptr_t)b, 0, 0, 0, 0));
}

/* the times now (T NULL) only: given times are refused with ENOSYS */
int
futimens(int fd, const struct timespec t[2])
{
	static int said;

	if (t != NULL) {
		proc_say(&said, "xcc libc: futimens with given times: the sys call sets the times to now only "
		    "(tools/xcc/README.md, B8): ENOSYS\n");
		errno = ENOSYS;
		return -1;
	}
	return (int)proc_ret(__xcc_sys(XCC_SYS_TOUCH, fd, 0, 0, 0, 0, 0));
}

/* a directory: its names, all read at opendir (the sys call dir), given
 * one at a time; d_ino is 0 and d_type DT_UNKNOWN (0) */
struct __dirstream {
	char *names;
	size_t len, at;
	struct dirent ent;
};

DIR *
opendir(const char *p)
{
	DIR *d = calloc(1, sizeof *d);
	long long n, want = 4096;

	if (d == NULL)
		return NULL;
	for (;;) {
		d->names = malloc((size_t)want);
		if (d->names == NULL) {
			free(d);
			return NULL;
		}
		n = proc_ret(__xcc_sys(XCC_SYS_DIR, (long long)(uintptr_t)p, (long long)(uintptr_t)d->names, want, 0,
		    0, 0));
		if (n < 0) {
			free(d->names);
			free(d);
			return NULL;
		}
		if (n <= want)
			break;
		/* the names did not fit: once more with room for them, and for more that came since */
		free(d->names);
		want = n + n / 4 + 256;
	}
	d->len = (size_t)n;
	return d;
}

struct dirent *
readdir(DIR *d)
{
	size_t n;

	if (d->at >= d->len)
		return NULL;
	n = strlen(d->names + d->at);
	if (n >= sizeof d->ent.d_name)
		n = sizeof d->ent.d_name - 1;
	memcpy(d->ent.d_name, d->names + d->at, n);
	d->ent.d_name[n] = 0;
	d->at += strlen(d->names + d->at) + 1;
	return &d->ent;
}

int
closedir(DIR *d)
{
	free(d->names);
	free(d);
	return 0;
}

/* ---- signals ---- */

/* The handlers this program set: the sys call gives back the one before,
 * and sigaction asks without a change too. The sys call takes a handler's
 * address (a function of the image), 0 for SIG_DFL and 1 for SIG_IGN. A
 * handler runs on a state of its own, one at a time (tools/cbcaot/runtime.c):
 * there is no signal mask, so sa_mask is not kept, and SA_SIGINFO (a
 * handler of three arguments) is refused with ENOSYS */
static sighandler_t g_sig[32];

sighandler_t
signal(int s, sighandler_t h)
{
	long long r;

	if (s <= 0 || s >= 32) {
		errno = EINVAL;
		return SIG_ERR;
	}
	r = proc_ret(__xcc_sys(XCC_SYS_SIGNAL, s, (long long)(uintptr_t)h, 0, 0, 0, 0));
	if (r < 0)
		return SIG_ERR;
	g_sig[s] = h;
	return (sighandler_t)(uintptr_t)r;
}

int
sigaction(int s, const struct sigaction *restrict a, struct sigaction *restrict o)
{
	static int said;
	sighandler_t was;

	if (s <= 0 || s >= 32) {
		errno = EINVAL;
		return -1;
	}
	was = g_sig[s];
	if (a != NULL) {
		if (a->sa_flags & SA_SIGINFO) {
			proc_say(&said, "xcc libc: sigaction with SA_SIGINFO: a handler of three arguments is not run "
			    "(tools/xcc/README.md, B4): ENOSYS\n");
			errno = ENOSYS;
			return -1;
		}
		if (signal(s, a->sa_handler) == SIG_ERR)
			return -1;
	}
	if (o != NULL) {
		memset(o, 0, sizeof *o);
		o->sa_handler = was;
	}
	return 0;
}

int sigemptyset(sigset_t *m) { memset(m, 0, sizeof *m); return 0; }
int sigfillset(sigset_t *m) { memset(m, 0xFF, sizeof *m); return 0; }

static int
sig_bit(int s, unsigned long *bit)
{
	if (s <= 0 || s > 1024) {
		errno = EINVAL;
		return 0;
	}
	*bit = 1UL << ((s - 1) % 64);
	return 1;
}

int
sigaddset(sigset_t *m, int s)
{
	unsigned long b;

	if (!sig_bit(s, &b))
		return -1;
	m->__val[(s - 1) / 64] |= b;
	return 0;
}

int
sigdelset(sigset_t *m, int s)
{
	unsigned long b;

	if (!sig_bit(s, &b))
		return -1;
	m->__val[(s - 1) / 64] &= ~b;
	return 0;
}

int
sigismember(const sigset_t *m, int s)
{
	unsigned long b;

	if (!sig_bit(s, &b))
		return -1;
	return (m->__val[(s - 1) / 64] & b) != 0;
}

/* no interval timer reaches the program: refused with ENOSYS */
int
setitimer(int w, const struct itimerval *restrict v, struct itimerval *restrict o)
{
	static int said;

	(void)w, (void)v, (void)o;
	proc_say(&said, "xcc libc: setitimer: no sys call gives an interval timer (tools/xcc/README.md, B10): "
	    "ENOSYS\n");
	errno = ENOSYS;
	return -1;
}

/* POSIX's _exit: the end with no handlers and no flush, as _Exit ([POSIX]) */
_Noreturn void _exit(int s) { _Exit(s); }
