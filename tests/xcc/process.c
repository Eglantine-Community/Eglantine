/* SPDX-License-Identifier: GPL-3.0-or-later */
/* process.c: the POSIX calls of xcc's library (tools/xcc/libc/proc.c, pthread.c, B3 to B9) in an executable of
 * xcc -o: strdup and fseeko, the pthread types of one thread, sigaction and a handler that runs, fork, pipes,
 * dup2, poll, waitpid's status, kill, stat, a directory's names, futimens, sysconf, getcwd, sigsetjmp. Argument 1
 * is an empty directory of its own, and exec.cmake runs it there. Each line is what the test (exec.cmake) wants;
 * the status is 0. */
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <pthread.h>
#include <setjmp.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

static volatile sig_atomic_t got;
static int forks;

static void on_usr1(int s) { got = s; }
static void prep(void) { forks += 1; }
static void parent(void) { forks += 10; }
static void *never(void *p) { return p; }

int
main(int argc, char **argv)
{
	char path[512], buf[64], cwd[4096], small[2], *d;
	struct sigaction sa, old;
	struct pollfd pf;
	struct stat st;
	pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
	pthread_cond_t c = PTHREAD_COND_INITIALIZER;
	pthread_attr_t at;
	pthread_t t;
	sigjmp_buf jb;
	sigset_t set;
	volatile int jumps = 0;
	int fd[2], s, n, found = 0;
	pid_t pid;
	FILE *f;
	DIR *dir;
	struct dirent *e;

	if (argc != 2)
		return 2;
	/* B6: strdup, strndup */
	d = strdup("posix");
	printf("strdup %s %s\n", d, strndup("abcdef", 3));
	free(d);
	/* B5: fseeko, ftello */
	snprintf(path, sizeof path, "%s/file", argv[1]);
	f = fopen(path, "w+");
	fputs("0123456789", f);
	fseeko(f, (off_t)4, SEEK_SET);
	printf("fseeko %c %lld\n", fgetc(f), (long long)ftello(f));
	fclose(f);
	/* B3: the pthread types and one thread */
	pthread_attr_init(&at);
	pthread_attr_setdetachstate(&at, PTHREAD_CREATE_DETACHED);
	n = pthread_mutex_lock(&m);
	printf("pthread lock %d", n);
	n = pthread_mutex_trylock(&m);
	printf(" trylock %s", n == EBUSY ? "EBUSY" : "?");
	n = pthread_mutex_unlock(&m);
	printf(" unlock %d signal %d create %s\n", n, pthread_cond_signal(&c),
	       pthread_create(&t, &at, never, NULL) == EAGAIN ? "EAGAIN" : "?");
	pthread_attr_destroy(&at);
	pthread_atfork(prep, parent, NULL);
	/* B4: sigaction, its sets, and a handler that runs */
	sigemptyset(&set);
	sigaddset(&set, SIGUSR1);
	memset(&sa, 0, sizeof sa);
	sa.sa_handler = on_usr1;
	sigemptyset(&sa.sa_mask);
	sigaction(SIGUSR1, &sa, NULL);
	kill(getpid(), SIGUSR1);
	sigaction(SIGUSR1, NULL, &old);
	printf("signal member %d got %d same %d\n", sigismember(&set, SIGUSR1), (int)got, old.sa_handler == on_usr1);
	signal(SIGPIPE, SIG_IGN);
	/* B9: fork, a pipe, dup2, poll and the child's status */
	pipe(fd);
	pid = fork();
	if (pid == 0) {
		dup2(fd[1], 1);
		printf("child %d\n", getppid() > 1);
		fflush(stdout);
		exit(5);
	}
	pf.fd = fd[0];
	pf.events = POLLIN;
	n = poll(&pf, 1, 10000);
	s = (int)read(fd[0], buf, sizeof buf - 1);
	buf[s > 0 ? s : 0] = 0;
	waitpid(pid, &s, 0);
	printf("fork poll %d %s exited %d status %d atfork %d\n", n, buf[0] == 'c' ? "read" : "-", WIFEXITED(s),
	       WEXITSTATUS(s), forks);
	/* a child that a signal ends */
	pid = fork();
	if (pid == 0) {
		prctl(PR_SET_PDEATHSIG, SIGTERM, 0, 0, 0);
		read(fd[0], buf, 1); /* no one writes: it waits for the signal */
		_exit(1);
	}
	kill(pid, SIGTERM);
	waitpid(pid, &s, 0);
	printf("kill signaled %d signal %d\n", WIFSIGNALED(s), WTERMSIG(s));
	/* B8: stat, the directory's names, futimens, sysconf */
	stat(path, &st);
	dir = opendir(argv[1]);
	while ((e = readdir(dir)) != NULL)
		found += strcmp(e->d_name, "file") == 0;
	closedir(dir);
	s = open(path, 0);
	printf("stat size %lld reg %d dir found %d touch %d cpus %d alarm %u\n", (long long)st.st_size,
	       S_ISREG(st.st_mode), found, futimens(s, NULL), sysconf(_SC_NPROCESSORS_ONLN) >= 1, alarm(0));
	close(s);
	/* getcwd: the directory it runs in, argument 1's last name; a buffer too small; none */
	d = strrchr(argv[1], '/');
	n = getcwd(cwd, sizeof cwd) == cwd && d != NULL && strcmp(strrchr(cwd, '/'), d) == 0;
	s = getcwd(small, sizeof small) == NULL && errno == ERANGE;
	printf("getcwd here %d erange %d einval %d\n", n, s, getcwd(cwd, 0) == NULL && errno == EINVAL);
	/* sigsetjmp and siglongjmp */
	if (sigsetjmp(jb, 1) == 0) {
		jumps++;
		siglongjmp(jb, 3);
	}
	printf("sigsetjmp %d\n", jumps);
	return stat("/nonexistent/x", &st) == -1 && errno == ENOENT ? 0 : 9;
}
