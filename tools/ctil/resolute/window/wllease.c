/* wllease.c - wayland_lease's `display' way on wayland_raw's connection: a connector that the compositor leases
 * to us (wp_drm_lease_device_v1 [DRMLEASE]). winwlraw.c includes it when CTIL_WINDOW_WAYLAND_LEASE is defined;
 * winlease.c drives the leased connector by KMS (winkms.c).
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * What the session keeps: a compositor offers for lease only the connectors that it does not show its desktop on
 * (a head-mounted display, or a connector that its configuration sets aside) *(unverified: wlroots offers the
 * outputs marked non-desktop, from memory of its drm-lease code)*. The lease's DRM fd sees only the leased connector,
 * its CRTC and its planes, and the kernel refuses an ioctl on any other object (kmsat.c). So the lease touches no
 * output of the session. We never open a card ourselves: the compositor stays the DRM master of the device.
 *
 * The connect (winwlraw.c's, its two round trips): each wp_drm_lease_device_v1 bound (LEASE_DEVS at most), its
 * drm_fd closed (the lease's fd is the one used), its connectors (name, connector_id) and done read. The way
 * `lease' holds when a connector is offered that --wl-lease names (a name such as DP-2), else any. The open
 * (wle_lease): a lease of that connector asked (create_lease_request, request_connector, submit), and lease_fd or
 * finished (refused, said) waited for, 2 s at most. A build that compiled no `lease' way binds no lease device.
 */

#ifndef HC_WAYLAND_LEASE_DISPLAY_LEASE
#define HC_WAYLAND_LEASE_DISPLAY_LEASE 1
#define HC_WAYLAND_LEASE_DISPLAY_TOPLEVEL 2
#endif
#ifndef HOSTISA_WAYLAND_LEASE_DISPLAY
#define HOSTISA_WAYLAND_LEASE_DISPLAY 0
#endif
/* the lease's code compiled: the build chose it, or the run chooses */
#define WLE_CAN (HOSTISA_WAYLAND_LEASE_DISPLAY != HC_WAYLAND_LEASE_DISPLAY_TOPLEVEL)
/* the run shows by the lease: a constant where the build chose */
#define WLE_ON                                                                                                       \
	(HOSTISA_WAYLAND_LEASE_DISPLAY ? HOSTISA_WAYLAND_LEASE_DISPLAY == HC_WAYLAND_LEASE_DISPLAY_LEASE                \
				       : way_display == HC_WAYLAND_LEASE_DISPLAY_LEASE)

static uint32_t way_display;

enum { LEASE_DEVS = 4, LEASE_CONNS = 16 };

static struct {
	uint32_t dev[LEASE_DEVS], ndev;
	uint32_t conn[LEASE_CONNS], conn_dev[LEASE_CONNS], conn_id[LEASE_CONNS], conn_gone[LEASE_CONNS], nconn;
	char conn_name[LEASE_CONNS][32];
	uint32_t lease, finished, lost_said;
	int lease_fd;
	char name[32];       /* the connector leased */
} wle = { .lease_fd = -1 };

static int round_trip(void);

static void wle_reset(void)
{
	if (wle.lease_fd >= 0)
		close(wle.lease_fd);
	memset(&wle, 0, sizeof wle);
	wle.lease_fd = -1;
}

/* a global of the registry: a lease device bound */
static void wle_global(const uint32_t *p, const char *name)
{
	uint32_t *q;
	if (!WLE_CAN || strcmp(name, "wp_drm_lease_device_v1") || wle.ndev >= LEASE_DEVS)
		return;
	q = wl_req(g_registry, WL_REGISTRY_BIND, 1 + wl_str_words(name) + 2);
	wle.dev[wle.ndev] = wl_next_id();
	q[0] = p[0];
	q = wl_put_str(q + 1, name);
	q[0] = 1;
	q[1] = wle.dev[wle.ndev++];
}

/* an event of a lease object -> 1 (taken), or 0 */
static int wle_event(uint32_t id, uint32_t op, const uint32_t *p, uint32_t words)
{
	uint32_t k;
	if (!WLE_CAN || !id)
		return 0;
	for (k = 0; k < wle.ndev; k++)
		if (id == wle.dev[k]) {
			if (op == WP_DRM_LEASE_DEVICE_V1_DRM_FD) {
				int fd = wl_take_fd();   /* a non-master fd of the device: the lease's fd is the one used */
				if (fd >= 0)
					close(fd);
			} else if (op == WP_DRM_LEASE_DEVICE_V1_CONNECTOR && words >= 1 && wle.nconn < LEASE_CONNS) {
				wle.conn_dev[wle.nconn] = k;
				wle.conn[wle.nconn++] = p[0];
			}
			return 1;
		}
	for (k = 0; k < wle.nconn; k++)
		if (id == wle.conn[k]) {
			if (op == WP_DRM_LEASE_CONNECTOR_V1_NAME && words >= 1)
				snprintf(wle.conn_name[k], sizeof wle.conn_name[k], "%s", wl_get_str(p, words));
			else if (op == WP_DRM_LEASE_CONNECTOR_V1_CONNECTOR_ID && words >= 1)
				wle.conn_id[k] = p[0];
			else if (op == WP_DRM_LEASE_CONNECTOR_V1_WITHDRAWN)
				wle.conn_gone[k] = 1;
			return 1;
		}
	if (wle.lease && id == wle.lease) {
		if (op == WP_DRM_LEASE_V1_LEASE_FD)
			wle.lease_fd = wl_take_fd();
		else if (op == WP_DRM_LEASE_V1_FINISHED)
			wle.finished = 1;
		return 1;
	}
	return 0;
}

/* the connector offered that --wl-lease names (else the first) -> its index, or -1 (said when SAY) */
static int wle_offered(int say)
{
	const char *want = CTIL_N(setting)("WL_LEASE");
	uint32_t k;
	for (k = 0; k < wle.nconn; k++)
		if (!wle.conn_gone[k] && wle.conn_id[k] && (!want || !*want || !strcmp(want, wle.conn_name[k])))
			return (int)k;
	if (!say)
		return -1;
	if (!wle.ndev) {
		fprintf(stderr, "window: wayland_lease: the compositor has no wp_drm_lease_device_v1: it leases nothing\n");
		return -1;
	}
	if (want && *want)
		fprintf(stderr, "window: wayland_lease: the compositor offers no connector %s (--wl-lease) for lease; it "
			"offers:", want);
	else
		fprintf(stderr, "window: wayland_lease: the compositor offers no connector for lease (it leases none of "
			"its desktop's):");
	for (k = 0; k < wle.nconn; k++)
		if (!wle.conn_gone[k])
			fprintf(stderr, " %s", wle.conn_name[k]);
	fprintf(stderr, "%s\n", wle.nconn ? "" : " none");
	return -1;
}

#if WLE_CAN
/* the connector offered leased -> the lease's DRM fd with *CONN its connector id, or -1 said */
static int wle_lease(uint32_t *conn)
{
	int at = wle_offered(1);
	uint64_t until;
	if (at < 0)
		return -1;
	snprintf(wle.name, sizeof wle.name, "%s", wle.conn_name[at]);
	{
		uint32_t req = wl_next_id();
		wl_req(wle.dev[wle.conn_dev[at]], WP_DRM_LEASE_DEVICE_V1_CREATE_LEASE_REQUEST, 1)[0] = req;
		wl_req(req, WP_DRM_LEASE_REQUEST_V1_REQUEST_CONNECTOR, 1)[0] = wle.conn[at];
		wle.lease = wl_next_id();
		wl_req(req, WP_DRM_LEASE_REQUEST_V1_SUBMIT, 1)[0] = wle.lease;   /* the request is destroyed by its submit */
	}
	if (wl_flush())
		return -1;
	until = CTIL_N(win_now_ns)() + 2000000000u;
	while (wle.lease_fd < 0 && !wle.finished && !failed && !WL.lost && CTIL_N(win_now_ns)() < until)
		wl_read_wait(100);
	if (wle.lease_fd < 0) {
		fprintf(stderr, "window: wayland_lease: the lease of %s was %s\n", wle.name,
			wle.finished ? "refused (finished)" : "not answered in 2 s");
		return -1;
	}
	*conn = wle.conn_id[at];
	return wle.lease_fd;
}

/* the lease ended: the connector back to the compositor, the connectors' objects destroyed (the lease's fd is
   kmsat's to close) */
static void wle_end(void)
{
	uint32_t k;
	if (wle.lease && !WL.lost) {
		wl_req(wle.lease, WP_DRM_LEASE_V1_DESTROY, 0);
		for (k = 0; k < wle.nconn; k++)
			wl_req(wle.conn[k], WP_DRM_LEASE_CONNECTOR_V1_DESTROY, 0);
		wl_flush();
	}
	wle.lease = wle.nconn = wle.finished = 0;
	wle.lease_fd = -1;
}

/* the connection read, never waiting -> 1 once the compositor ended the lease (said once) */
static int wle_pump(void)
{
	if (!wle.lease)
		return 0;
	wl_read();
	if ((wle.finished || failed || WL.lost) && !wle.lost_said) {
		wle.lost_said = 1;
		fprintf(stderr, "window: wayland_lease: the compositor ended the lease of %s: the window closes\n", wle.name);
		return 1;
	}
	return 0;
}
#endif
