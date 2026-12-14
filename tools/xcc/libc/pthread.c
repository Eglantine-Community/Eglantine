/* SPDX-License-Identifier: GPL-3.0-or-later */
/*
 * pthread.c: <pthread.h> ([POSIX]) for a program of one thread. The
 * bitcode has no sys call that starts a thread, so pthread_create gives
 * EAGAIN, POSIX's error for "the system lacked the necessary resources to
 * create another thread", and says so on stderr one time (B3 in
 * tools/xcc/README.md). A program that falls back to work on its one
 * thread (ctil's pool) runs as it is. A mutex is a word: 1 locked, 0 not;
 * with one thread, a lock of a locked mutex or a wait on a condition can
 * never end, so each is said and the program ends with status 134 (as
 * abort), not a hang.
 */
#include <errno.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int __xcc_atfork(void (*prepare)(void), void (*parent)(void), void (*child)(void));

int
pthread_create(pthread_t *restrict t, const pthread_attr_t *restrict a, void *(*f)(void *), void *restrict arg)
{
	static int said;

	(void)t, (void)a, (void)f, (void)arg;
	if (!said) {
		said = 1;
		fputs("xcc libc: pthread_create: the bitcode starts no thread (tools/xcc/README.md, B3): EAGAIN\n",
		    stderr);
	}
	return EAGAIN;
}

/* no thread but this one: none to join or detach */
int pthread_join(pthread_t t, void **r) { (void)t, (void)r; return ESRCH; }
int pthread_detach(pthread_t t) { (void)t; return ESRCH; }
pthread_t pthread_self(void) { return 1; }
int pthread_equal(pthread_t a, pthread_t b) { return a == b; }

int pthread_attr_init(pthread_attr_t *a) { memset(a, 0, sizeof *a); return 0; }
int pthread_attr_destroy(pthread_attr_t *a) { (void)a; return 0; }

int
pthread_attr_setdetachstate(pthread_attr_t *a, int s)
{
	if (s != PTHREAD_CREATE_JOINABLE && s != PTHREAD_CREATE_DETACHED)
		return EINVAL;
	a->__size[0] = (char)s;
	return 0;
}

int pthread_attr_setstacksize(pthread_attr_t *a, size_t n) { (void)a, (void)n; return 0; }

static _Noreturn void
never_ends(const char *what)
{
	fprintf(stderr, "xcc libc: %s, and this program has one thread: it would wait for ever (tools/xcc/README.md, "
	    "B3)\n", what);
	fflush(stderr);
	_Exit(134);
}

int pthread_mutex_init(pthread_mutex_t *restrict m, const pthread_mutexattr_t *restrict a)
{
	(void)a;
	memset(m, 0, sizeof *m);
	return 0;
}

int pthread_mutex_destroy(pthread_mutex_t *m) { return m->__size[0] ? EBUSY : 0; }

int
pthread_mutex_lock(pthread_mutex_t *m)
{
	if (m->__size[0])
		never_ends("pthread_mutex_lock of a mutex that is locked");
	m->__size[0] = 1;
	return 0;
}

int
pthread_mutex_trylock(pthread_mutex_t *m)
{
	if (m->__size[0])
		return EBUSY;
	m->__size[0] = 1;
	return 0;
}

int
pthread_mutex_unlock(pthread_mutex_t *m)
{
	if (!m->__size[0])
		return EPERM;
	m->__size[0] = 0;
	return 0;
}

int pthread_cond_init(pthread_cond_t *restrict c, const pthread_condattr_t *restrict a)
{
	(void)a;
	memset(c, 0, sizeof *c);
	return 0;
}

int pthread_cond_destroy(pthread_cond_t *c) { (void)c; return 0; }

int
pthread_cond_wait(pthread_cond_t *restrict c, pthread_mutex_t *restrict m)
{
	(void)c, (void)m;
	never_ends("pthread_cond_wait");
}

int
pthread_cond_timedwait(pthread_cond_t *restrict c, pthread_mutex_t *restrict m, const struct timespec *restrict t)
{
	(void)c, (void)m, (void)t;
	never_ends("pthread_cond_timedwait (the bitcode has no sleep)");
}

/* no thread waits: nothing to wake */
int pthread_cond_signal(pthread_cond_t *c) { (void)c; return 0; }
int pthread_cond_broadcast(pthread_cond_t *c) { (void)c; return 0; }

int
pthread_once(pthread_once_t *o, void (*f)(void))
{
	if (*o == PTHREAD_ONCE_INIT) {
		*o = 1;
		f();
	}
	return 0;
}

/* fork (proc.c) runs them */
int
pthread_atfork(void (*prepare)(void), void (*parent)(void), void (*child)(void))
{
	return __xcc_atfork(prepare, parent, child);
}
