/* frameloop.c - the command-ISA prototype's frame loop (docs/hostisa.md, "The prototype"): a software
 * rasterizer's picture shown on an X11 window through MIT-SHM pixmaps and Present, on Xvfb.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Modes:
 *   calibrate  the commands' costs, printed as the rows of src/hostisa/window/x11_xcb.lisp
 *   block      the fixed order with the wait in place: the frame, the raster, PresentPixmap at the next
 *              vblank, then xcb_wait_for_special_event for its CompleteNotify (a FIFO swapchain's way)
 *   thread     today's order (vulkan/present.c's display thread, run-loop's pace-wait): the machine's thread
 *              runs a frame when its virtual clock allows (pace: a sleep), hands the picture over; a thread
 *              of its own presents it and waits for the vblank
 *   sched      the solver's table (hostisa_x11.h, made by tests/hostisa/x11.lisp): its steps in order, its
 *              wait's way, its start before the vblank
 *
 * Work: the guest's frame is a spin of -g us (with -j us of jitter, and -G us every other -P frames: a
 * scene that costs more), the mixer's period -a us of spin, the raster a real fill of the picture. The
 * guest samples its input at its frame's start: the latency is from there to the CompleteNotify's UST
 * (the vblank that showed it). Xvfb's vblank is Present's fake one: a server timer every 16667 us, on
 * the server's CLOCK_MONOTONIC (the same clock as ours).
 *
 * Output: one line of totals (latency mean/p50/p99, vblanks that showed an old frame, the machine
 * thread's time blocked in the API, its time asleep by plan, its work).
 */
#define _GNU_SOURCE
#include <errno.h>
#include <poll.h>
#include <pthread.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <sys/ipc.h>
#include <sys/shm.h>

#include <xcb/xcb.h>
#include <xcb/shm.h>
#include <xcb/present.h>

#ifdef HOSTISA_TABLE
#include HOSTISA_TABLE
#endif

#define W 640
#define H 480
#define NPIC 2
#define MAXF 20000

static xcb_connection_t *conn;
static xcb_window_t win;
static xcb_special_event_t *special;
static uint32_t eid;
struct pic { int shmid; uint32_t *pix; xcb_shm_seg_t seg; xcb_pixmap_t pixmap; volatile int busy; };
static struct pic pics[NPIC];

static uint64_t now_ns(void)
{
	struct timespec ts;
	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (uint64_t)ts.tv_sec * 1000000000ull + (uint64_t)ts.tv_nsec;
}

static void spin_until(uint64_t t) { while (now_ns() < t) ; }

/* the accounts of the machine's thread */
static uint64_t acct_blocked, acct_idle, acct_work, acct_polls;

static void sleep_until(uint64_t t)
{
	struct timespec ts;
	ts.tv_sec = (time_t)(t / 1000000000ull);
	ts.tv_nsec = (long)(t % 1000000000ull);
	while (clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &ts, NULL) == EINTR)
		;
}

/* ---- the frames' records */
struct rec { uint64_t t_in, issued, ust, aimed; uint64_t msc, target; int done; };
static struct rec recs[MAXF];
static uint32_t nrec;
static uint64_t last_ust, last_msc, refresh_ns = 16666667;
static uint32_t ncomplete;
static uint64_t msc0, ust0;
static int64_t offs[32];
static uint32_t noff;

/* the time of vblank MSC by the feedback */
static uint64_t vblank_at(uint64_t msc)
{
	int64_t m = INT64_MAX;
	for (uint32_t i = 0; i < noff && i < 32; i++)
		if (offs[i] < m)
			m = offs[i];
	if (m == INT64_MAX)
		m = 0;
	return ust0 + (msc - msc0) * refresh_ns + (uint64_t)m;
}
static int64_t skew;           /* the vblank a present of target N lands on, less N */

static void on_event(xcb_generic_event_t *ev)
{
	xcb_present_generic_event_t *ge = (void *)ev;
	if (ge->evtype == XCB_PRESENT_EVENT_COMPLETE_NOTIFY) {
		xcb_present_complete_notify_event_t *c = (void *)ev;
		uint64_t ust = c->ust * 1000ull;
		if (c->kind == XCB_PRESENT_COMPLETE_KIND_PIXMAP && c->serial >= 1 && c->serial <= nrec) {
			struct rec *r = &recs[c->serial - 1];
			r->ust = ust;
			r->msc = c->msc;
			r->done = 1;
		}
		/* the refresh's feedback: the period over the longest baseline there is (a stamp's lateness over
		   its span), the phase the lower envelope of the last stamps (a stamp is never early) */
		if (!msc0) {
			msc0 = c->msc;
			ust0 = ust;
		} else if (c->msc >= msc0 + 30) {
			refresh_ns = (ust - ust0) / (c->msc - msc0);
		}
		{
			int64_t off = (int64_t)(ust - ust0) - (int64_t)((c->msc - msc0) * refresh_ns);
			offs[noff++ % 32] = off;
		}
		if (c->msc >= last_msc) {
			last_ust = ust;
			last_msc = c->msc;
		}
		ncomplete++;
	} else if (ge->evtype == XCB_PRESENT_EVENT_IDLE_NOTIFY) {
		xcb_present_idle_notify_event_t *i = (void *)ev;
		for (int k = 0; k < NPIC; k++)
			if (pics[k].pixmap == i->pixmap)
				pics[k].busy = 0;
	}
	free(ev);
}

/* the events there are, without waiting */
static void drain(void)
{
	xcb_generic_event_t *ev;
	while ((ev = xcb_poll_for_special_event(conn, special)) != NULL)
		on_event(ev);
	while ((ev = xcb_poll_for_event(conn)) != NULL)
		free(ev);
	acct_polls++;
}

/* block in the API for one special event */
static void wait_one(void)
{
	uint64_t t = now_ns();
	xcb_generic_event_t *ev = xcb_wait_for_special_event(conn, special);
	acct_blocked += now_ns() - t;
	if (ev)
		on_event(ev);
}

/* the multiplexed wait: the connection's fd and a deadline, one ppoll */
static void mux_until(uint64_t deadline)
{
	for (;;) {
		uint64_t t;
		struct pollfd p;
		struct timespec ts;
		drain();
		t = now_ns();
		if (t >= deadline)
			return;
		p.fd = xcb_get_file_descriptor(conn);
		p.events = POLLIN;
		ts.tv_sec = (time_t)((deadline - t) / 1000000000ull);
		ts.tv_nsec = (long)((deadline - t) % 1000000000ull);
		ppoll(&p, 1, &ts, NULL);
		acct_idle += now_ns() - t;
	}
}

static int setup(void)
{
	const xcb_setup_t *s;
	xcb_screen_t *scr;
	uint32_t v[2];
	conn = xcb_connect(NULL, NULL);
	if (xcb_connection_has_error(conn)) {
		fprintf(stderr, "frameloop: no X display\n");
		return -1;
	}
	s = xcb_get_setup(conn);
	scr = xcb_setup_roots_iterator(s).data;
	win = xcb_generate_id(conn);
	v[0] = scr->black_pixel;
	v[1] = 0;
	xcb_create_window(conn, 24, win, scr->root, 0, 0, W, H, 0, XCB_WINDOW_CLASS_INPUT_OUTPUT, scr->root_visual,
			  XCB_CW_BACK_PIXEL, v);
	xcb_map_window(conn, win);
	for (int k = 0; k < NPIC; k++) {
		struct pic *p = &pics[k];
		p->shmid = shmget(IPC_PRIVATE, W * H * 4, IPC_CREAT | 0600);
		p->pix = shmat(p->shmid, NULL, 0);
		shmctl(p->shmid, IPC_RMID, NULL);
		p->seg = xcb_generate_id(conn);
		xcb_shm_attach(conn, p->seg, (uint32_t)p->shmid, 0);
		p->pixmap = xcb_generate_id(conn);
		xcb_shm_create_pixmap(conn, p->pixmap, win, W, H, 24, p->seg, 0);
	}
	eid = xcb_generate_id(conn);
	xcb_present_select_input(conn, eid, win,
		XCB_PRESENT_EVENT_MASK_COMPLETE_NOTIFY | XCB_PRESENT_EVENT_MASK_IDLE_NOTIFY);
	special = xcb_register_for_special_xge(conn, &xcb_present_id, eid, NULL);
	free(xcb_get_input_focus_reply(conn, xcb_get_input_focus(conn), NULL));
	return 0;
}

/* the vblank now: a NotifyMSC for the next one, waited for */
static void sync_vblank(void)
{
	uint32_t before = ncomplete;
	xcb_present_notify_msc(conn, win, 0, 0, 0, 0);
	xcb_flush(conn);
	while (ncomplete == before)
		wait_one();
}

/* ---- the work */
static uint32_t g_us = 6000, j_us = 0, g2_us = 0, p_frames = 0, a_us = 500;
static uint32_t rng = 12345;
static uint32_t rnd(void) { rng = rng * 1103515245u + 12345u; return rng >> 8; }

static uint64_t guest_ns(uint32_t f)
{
	uint64_t g = g_us;
	if (p_frames && g2_us && (f / p_frames) % 2 == 1)
		g = g2_us;
	if (j_us)
		g = g - j_us + rnd() % (2 * j_us + 1);
	return g * 1000ull;
}

static void guest(uint32_t f) { uint64_t t = now_ns(); spin_until(t + guest_ns(f)); acct_work += now_ns() - t; }
static void mix(void) { uint64_t t = now_ns(); spin_until(t + a_us * 1000ull); acct_work += now_ns() - t; }

static void raster(struct pic *p, uint32_t f)
{
	uint64_t t = now_ns();
	for (uint32_t y = 0; y < H; y++)
		for (uint32_t x = 0; x < W; x++)
			p->pix[y * W + x] = ((x + f) & 0xFF) | ((y + f) & 0xFF) << 8 | (f & 0xFF) << 16;
	acct_work += now_ns() - t;
}

/* a free picture: block in the API until one is idle */
static struct pic *pic_free(uint32_t f)
{
	struct pic *p = &pics[f % NPIC];
	drain();
	while (p->busy)
		wait_one();
	return p;
}

static void present(struct pic *p, uint32_t serial, uint64_t target)
{
	p->busy = 1;
	xcb_present_pixmap(conn, win, p->pixmap, serial, 0, 0, 0, 0, 0, 0, 0, 0, target, 0, 0, 0, NULL);
	xcb_flush(conn);
}

/* ---- the modes */
static uint32_t nframes = 600;
static int fl_debug; /* -d 1: each frame's aim against its vblank said */

static void run_block(void)
{
	sync_vblank();
	for (uint32_t f = 0; f < nframes; f++) {
		struct rec *r = &recs[nrec++];
		struct pic *p;
		r->t_in = now_ns();
		guest(f);
		mix();
		p = pic_free(f);
		raster(p, f);
		r->target = last_msc + 1;
		present(p, nrec, 0);
		r->issued = now_ns();
		while (!r->done)
			wait_one();
	}
}

/* today's: the machine paced by its virtual clock, a display thread does the waiting */
static pthread_mutex_t hlock = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t hcond = PTHREAD_COND_INITIALIZER, hfree = PTHREAD_COND_INITIALIZER;
static uint32_t hput, htaken, hstop;

static void *show_thread(void *arg)
{
	(void)arg;
	for (;;) {
		uint32_t serial;
		pthread_mutex_lock(&hlock);
		while (!hstop && hput == htaken)
			pthread_cond_wait(&hcond, &hlock);
		if (hstop && hput == htaken) {
			pthread_mutex_unlock(&hlock);
			return NULL;
		}
		htaken = serial = hput;
		pthread_mutex_unlock(&hlock);
		{
			struct rec *r = &recs[serial - 1];
			struct pic *p = &pics[(serial - 1) % NPIC];
			r->target = last_msc + 1;
			present(p, serial, 0);
			r->issued = now_ns();
			while (!r->done) {
				xcb_generic_event_t *ev = xcb_wait_for_special_event(conn, special);
				if (ev)
					on_event(ev);
			}
			pthread_mutex_lock(&hlock);
			pthread_cond_broadcast(&hfree);
			pthread_mutex_unlock(&hlock);
		}
	}
}

static void run_thread(void)
{
	pthread_t th;
	uint64_t start, period = 16666667;
	sync_vblank();
	pthread_create(&th, NULL, show_thread, NULL);
	start = now_ns() + 3000000;      /* the pace's clock: its own phase, not the display's */
	for (uint32_t f = 0; f < nframes; f++) {
		struct rec *r;
		struct pic *p = &pics[f % NPIC];
		uint64_t due = start + f * period, t = now_ns();
		if (due > t + 2000000) {             /* pace-wait: the slack is 2 ms */
			sleep_until(due - 2000000);
			acct_idle += now_ns() - t;
		}
		r = &recs[nrec];
		r->t_in = now_ns();
		guest(f);
		mix();
		t = now_ns();
		pthread_mutex_lock(&hlock);
		while (p->busy)
			pthread_cond_wait(&hfree, &hlock);
		pthread_mutex_unlock(&hlock);
		acct_blocked += now_ns() - t;
		raster(p, f);
		pthread_mutex_lock(&hlock);
		nrec++;
		hput = nrec;
		pthread_cond_signal(&hcond);
		pthread_mutex_unlock(&hlock);
	}
	pthread_mutex_lock(&hlock);
	hstop = 1;
	pthread_cond_signal(&hcond);
	pthread_mutex_unlock(&hlock);
	pthread_join(th, NULL);
}

#ifdef HOSTISA_TABLE
/* the solver's table: steps in order, the frame anchored HOSTISA_LEAD_NS before the vblank it aims at */
static int feedback;

static void run_sched(void)
{
	uint64_t lead = HOSTISA_LEAD_NS, crit_avg = 0;
	uint64_t next_vbl, target;
	sync_vblank();
	for (uint32_t f = 0; f < nframes; f++) {
		struct rec *r = &recs[nrec++];
		struct pic *p = NULL;
		uint64_t t0 = 0;
		/* the vblank this frame aims at: the first one its lead can still make */
		drain();
		target = last_msc + 1;
		next_vbl = vblank_at(target);
		while (next_vbl < now_ns() + lead)
			next_vbl = vblank_at(++target);
		for (uint32_t s = 0; s < HOSTISA_NSTEPS; s++) {
			const struct hostisa_step *st = &hostisa_frame[s];
			switch (st->op) {
			case HS_START:
				if (HOSTISA_ANCHORED)
					mux_until(next_vbl - lead);
				r->t_in = t0 = now_ns();
				break;
			case HS_GUEST: guest(f); break;
			case HS_MIX: mix(); break;
			case HS_RASTER: p = pic_free(f); raster(p, f); break;
			case HS_PRESENT:
				r->target = target;
				r->aimed = next_vbl;
				present(p, nrec, HOSTISA_ANCHORED ? target : 0);
				r->issued = now_ns();
				if (feedback) {
					uint64_t crit = r->issued - t0;
					/* up at once, down slowly: a heavier frame is the next frame's lead */
					crit_avg = crit > crit_avg ? crit : (crit_avg * 7 + crit) / 8;
					lead = crit_avg + HOSTISA_LATCH_NS + HOSTISA_MARGIN_NS;
				}
				break;
			case HS_WAIT:
				if (st->way == HW_BLOCK)
					while (!r->done)
						wait_one();
				else if (st->way == HW_POLL)
					drain();
				/* HW_MUX: the next frame's HS_START waits with the deadline */
				break;
			}
		}
	}
	/* the last frames' events */
	while (ncomplete < nrec + 1 && recs[nrec - 1].done == 0)
		wait_one();
}
#endif

/* ---- calibration: the rows of the back end's table */
static int cmp64(const void *a, const void *b)
{
	uint64_t x = *(const uint64_t *)a, y = *(const uint64_t *)b;
	return x < y ? -1 : x > y;
}

static uint64_t med(uint64_t *v, int n, uint64_t *p99, uint64_t *mad)
{
	uint64_t m;
	qsort(v, (size_t)n, sizeof *v, cmp64);
	m = v[n / 2];
	if (p99)
		*p99 = v[n * 99 / 100];
	if (mad) {
		uint64_t d[1024];
		for (int i = 0; i < n; i++)
			d[i] = v[i] > m ? v[i] - m : m - v[i];
		qsort(d, (size_t)n, sizeof *d, cmp64);
		*mad = d[n / 2];
	}
	return m;
}

static void *wake_thread(void *arg)
{
	uint64_t *v = arg;
	for (int i = 0; i < 200; i++) {
		pthread_mutex_lock(&hlock);
		while (hput == htaken)
			pthread_cond_wait(&hcond, &hlock);
		htaken = hput;
		v[i] = now_ns() - v[i];
		pthread_mutex_unlock(&hlock);
	}
	return NULL;
}

static void calibrate(void)
{
	enum { N = 200 };
	uint64_t v[N], p99, mad, m;
	pthread_t th;
	sync_vblank();
	/* PresentPixmap + flush on the calling thread */
	for (int i = 0; i < N; i++) {
		struct pic *p = pic_free((uint32_t)i);
		uint64_t t = now_ns();
		struct rec *r = &recs[nrec++];
		present(p, nrec, 0);
		v[i] = now_ns() - t;
		r->issued = t;
		while (!r->done)
			wait_one();
	}
	m = med(v, N, &p99, &mad);
	printf("(present-pixmap :cpu %llu :mad %llu :p99 %llu)\n", (unsigned long long)m, (unsigned long long)mad,
	       (unsigned long long)p99);
	/* the wait's wake-up: from the vblank's UST to the blocked thread's return */
	{
		int n = 0;
		for (int i = 0; i < N; i++) {
			struct pic *p = pic_free((uint32_t)i);
			struct rec *r = &recs[nrec++];
			present(p, nrec, 0);
			while (!r->done)
				wait_one();
			v[n++] = now_ns() - r->ust;
		}
		m = med(v, n, &p99, &mad);
		printf("(wait-complete :after %llu :mad %llu :p99 %llu)\n", (unsigned long long)m,
		       (unsigned long long)mad, (unsigned long long)p99);
	}
	/* an empty poll of the connection */
	for (int i = 0; i < N; i++) {
		uint64_t t = now_ns();
		drain();
		v[i] = now_ns() - t;
	}
	m = med(v, N, &p99, &mad);
	printf("(poll-events :cpu %llu :mad %llu :p99 %llu)\n", (unsigned long long)m, (unsigned long long)mad,
	       (unsigned long long)p99);
	/* the multiplexed wait's lateness: a ppoll to a deadline 2 ms away */
	for (int i = 0; i < N; i++) {
		uint64_t d = now_ns() + 2000000;
		mux_until(d);
		v[i] = now_ns() - d;
	}
	m = med(v, N, &p99, &mad);
	printf("(mux-wait :late %llu :mad %llu :p99 %llu)\n", (unsigned long long)m, (unsigned long long)mad,
	       (unsigned long long)p99);
	/* the target's skew: the vblank a PresentPixmap of target N lands on, less N (Xvfb's copies: 1) */
	{
		int64_t sk[20];
		for (int i = 0; i < 20; i++) {
			struct pic *p = pic_free((uint32_t)i);
			struct rec *r;
			uint64_t tg;
			drain();
			tg = last_msc + 2;
			r = &recs[nrec++];
			present(p, nrec, tg);
			while (!r->done)
				wait_one();
			sk[i] = (int64_t)(r->msc - tg);
		}
		qsort(sk, 20, sizeof *sk, cmp64);
		skew = sk[10];
		printf("(present-target-skew :msc %lld)\n", (long long)skew);
	}
	/* a kernel wait's CPU on the waiting thread: its thread CPU time over sleeps of 200 us */
	{
		struct timespec a, b;
		clock_gettime(CLOCK_THREAD_CPUTIME_ID, &a);
		for (int i = 0; i < N; i++)
			sleep_until(now_ns() + 200000);
		clock_gettime(CLOCK_THREAD_CPUTIME_ID, &b);
		printf("(kernel-wait :cpu %lld)\n",
		       (((long long)b.tv_sec - a.tv_sec) * 1000000000ll + (b.tv_nsec - a.tv_nsec)) / N);
	}
	/* the latest issue that still makes the vblank: PresentPixmap issued D before the vblank aimed at (the
	   deadline's own lateness taken off: D is measured from the issue) */
	static const uint64_t ds[] = { 12000000, 11000000, 10500000, 10000000, 9500000, 9000000, 8500000, 8000000, 2000000,
				       500000 };
	for (uint32_t di = 0; di < sizeof ds / sizeof ds[0]; di++) {
		uint64_t d = ds[di];
		int made = 0;
		uint64_t dmin = ~0ull, dmax = 0;
		for (int i = 0; i < 20; i++) {
			struct pic *p = pic_free((uint32_t)i);
			struct rec *r;
			uint64_t vb, tg, ti;
			drain();
			tg = last_msc + 1;
			vb = vblank_at(tg);
			while (vb < now_ns() + d + 1000000)
				vb = vblank_at(++tg);
			mux_until(vb - d - 140000);
			spin_until(vb - d);
			r = &recs[nrec++];
			r->target = tg;
			ti = now_ns();
			present(p, nrec, tg - (uint64_t)skew);
			while (!r->done)
				wait_one();
			made += r->msc == tg;
			if (vb - ti < dmin) dmin = vb - ti;
			if (vb - ti > dmax) dmax = vb - ti;
			if (fl_debug)
				printf("  d %llu: msc - aimed %lld, ust - aimed %lld us\n", (unsigned long long)d,
				       (long long)(r->msc - tg), ((long long)r->ust - (long long)vb) / 1000);
		}
		printf("(issue-before-vblank :ns %llu :made %d/20 :issued %llu..%llu)\n", (unsigned long long)d, made,
		       (unsigned long long)dmin, (unsigned long long)dmax);
	}
	/* a helper thread's hand-off: a condition signalled to the other's wake */
	pthread_create(&th, NULL, wake_thread, v);
	for (int i = 0; i < N; i++) {
		sleep_until(now_ns() + 200000);
		pthread_mutex_lock(&hlock);
		v[i] = now_ns();
		hput++;
		pthread_cond_signal(&hcond);
		pthread_mutex_unlock(&hlock);
	}
	pthread_join(th, NULL);
	m = med(v, N, &p99, &mad);
	printf("(helper-handoff :latency %llu :mad %llu :p99 %llu)\n", (unsigned long long)m,
	       (unsigned long long)mad, (unsigned long long)p99);
	/* the raster's fill, a pixel */
	for (int i = 0; i < 50; i++) {
		uint64_t t = now_ns();
		raster(&pics[0], (uint32_t)i);
		v[i] = now_ns() - t;
	}
	m = med(v, 50, NULL, NULL);
	printf("(raster :ns %llu :pixels %u)\n", (unsigned long long)m, W * H);
	printf("(refresh :ns %llu)\n", (unsigned long long)refresh_ns);
}

/* ---- the totals */
static void report(const char *mode)
{
	static uint64_t lat[MAXF];
	uint64_t sum = 0, p50, p99;
	uint32_t n = 0, repeats = 0, late = 0;
	uint64_t prev_msc = 0;
	for (uint32_t i = 0; i < nrec; i++) {
		struct rec *r = &recs[i];
		if (!r->done || i < 10)
			continue;
		lat[n] = r->ust - r->t_in;
		sum += lat[n++];
		if (prev_msc && r->msc > prev_msc + 1)
			repeats += (uint32_t)(r->msc - prev_msc - 1);
		if (r->target && r->msc > r->target) {
			late++;
			if (fl_debug)
				printf("  late: frame %u msc %llu target %+lld, issued %lld us before the vblank aimed at, "
				       "%lld us after the frame's start; ust - aimed %lld us\n", i,
				       (unsigned long long)r->msc, (long long)(r->msc - r->target),
				       ((long long)r->aimed - (long long)r->issued) / 1000,
				       ((long long)r->issued - (long long)r->t_in) / 1000,
				       ((long long)r->ust - (long long)r->aimed) / 1000);
		}
		if (r->msc > prev_msc)
			prev_msc = r->msc;
	}
	if (!n) {
		printf("%s: no frames\n", mode);
		return;
	}
	p50 = med(lat, (int)n, &p99, NULL);
	printf("%-6s frames %u  latency mean %.2f p50 %.2f p99 %.2f ms  repeated vblanks %u  late %u  "
	       "blocked %.1f ms  idle %.1f ms  work %.1f ms  polls %llu  refresh %.3f ms\n",
	       mode, n, sum / n / 1e6, p50 / 1e6, p99 / 1e6, repeats, late, acct_blocked / 1e6, acct_idle / 1e6,
	       acct_work / 1e6, (unsigned long long)acct_polls, refresh_ns / 1e6);
}

int main(int argc, char **argv)
{
	const char *mode = argc > 1 ? argv[1] : "block";
	for (int i = 2; i + 1 < argc; i += 2) {
		uint32_t x = (uint32_t)strtoul(argv[i + 1], NULL, 0);
		if (!strcmp(argv[i], "-d")) fl_debug = (int)x;
		else if (!strcmp(argv[i], "-f")) nframes = x < MAXF ? x : MAXF - 1;
		else if (!strcmp(argv[i], "-g")) g_us = x;
		else if (!strcmp(argv[i], "-j")) j_us = x;
		else if (!strcmp(argv[i], "-G")) g2_us = x;
		else if (!strcmp(argv[i], "-P")) p_frames = x;
		else if (!strcmp(argv[i], "-a")) a_us = x;
#ifdef HOSTISA_TABLE
		else if (!strcmp(argv[i], "-F")) feedback = (int)x;
#endif
	}
	if (setup())
		return 1;
	if (!strcmp(mode, "calibrate"))
		calibrate();
	else if (!strcmp(mode, "block"))
		run_block(), report(mode);
	else if (!strcmp(mode, "thread"))
		run_thread(), report(mode);
#ifdef HOSTISA_TABLE
	else if (!strcmp(mode, "sched"))
		run_sched(), report(feedback ? "sched+F" : "sched");
#endif
	else {
		fprintf(stderr, "frameloop: mode %s?\n", mode);
		return 2;
	}
	xcb_disconnect(conn);
	return 0;
}
