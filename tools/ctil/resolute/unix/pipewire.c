/* pipewire.c - the unix resolute's PipeWire audio device: the audio state's ring kept by the host, each period stored
 * by the mixer into a buffer of a pw_stream [PW-STREAM] (docs/audio.md, "Hosts").
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * A thread loop and a playback stream (media.type Audio, media.category Playback, media.role Game), its target
 * KIT_AUDIO_DEV when set (target.object), connected with PW_STREAM_FLAG_AUTOCONNECT (the session manager links
 * it), MAP_BUFFERS (the buffers' memory mapped for us) and RT_PROCESS (the process callback on the graph's own
 * real-time thread, no hop to the loop); not INACTIVE: the stream gets its buffers only once it runs (PipeWire
 * 1.6.9: none while paused, measured), and the mixer needs them to begin its first period, so the graph runs it
 * from the open, silence until the first buffer is queued, and underruns are counted from the ring's first fill
 * (pwo_start). Its format is the ring's
 * (s16le, s16be, s8, u8: the stream's converter takes any to the graph's), 2 channels FL FR, the rate; its
 * node.latency asks the graph's quantum to be the ring's period over the rate, and SPA_PARAM_Buffers asks buffers
 * of one period each, the ring's periods and two of them.
 *
 * The frames: the host keeps the ring (the switch audio-store; src/lib/audout.lisp). The mixer runs on its own
 * thread, not in the process callback (it is the machine's thread, and it waits); so the buffers go round ahead of
 * the graph, as stream.h allows ("dequeue, process and queue a buffer from a helper thread"): at each period's
 * start the mixer has the host begin it, pw_stream_dequeue_buffer gives a free buffer of the stream, and the mixer
 * stores each frame into its memory (HOST-AUDIO-STORE, inline: pcmput.h); at its end the chunk is set and
 * pw_stream_queue_buffer queues it. Both calls are the stream's lock-free queues (a spa_ringbuffer of buffer ids,
 * one writer a side: the mixer's thread dequeues and queues, the graph's thread pops the queued and gives back the
 * played; stream.c queue_pop, queue_push [PW-STREAM]), no lock and no system call. The graph's real-time thread
 * then takes a queued buffer each cycle into the stream's port (impl_node_process_output), and the converter reads
 * it there: no copy of ours anywhere. The process callback is called only for a cycle that finds no buffer queued
 * (stream.c: ask_more, the "no more buffers" case): it counts an underrun, one atomic add, and does nothing else.
 *
 * The ring is the stream's queued buffers: the frames given back are those committed less those still queued
 * (pw_stream_get_time_n's queued: the sizes of the buffers queued and not yet taken, a seqlock read, no system
 * call). The buffer in the port and the one being filled are the two more the stream has. The mixer with the ring
 * full waits here, a period's time at most between looks: the graph's clock (a device's, or a null sink's timer)
 * paces the machine, and nothing is dropped.
 *
 * Built only with XSPE_AUDIO_HOST=pipewire (CTIL_AUDIO_PIPEWIRE).
 */
#define _GNU_SOURCE       /* PipeWire's headers */
#if defined(__FreeBSD__)
#define __BSD_VISIBLE 1
#endif
#include "pipewire.h"

#include <pipewire/pipewire.h>
#include <spa/param/audio/format-utils.h>
#include <spa/param/buffers.h>
#include <spa/pod/builder.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#define LOOP(o) ((struct pw_thread_loop *)(o)->loop)
#define STREAM(o) ((struct pw_stream *)(o)->stream)

static const enum spa_audio_format pwo_sfmt[4] = { SPA_AUDIO_FORMAT_S16_LE, SPA_AUDIO_FORMAT_S16_BE,
						   SPA_AUDIO_FORMAT_S8, SPA_AUDIO_FORMAT_U8 };
static const char *const pwo_fmt_name[4] = { "s16le", "s16be", "s8", "u8" };

static uint64_t pwo_now_us(void)
{
	struct timespec ts;
	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (uint64_t)ts.tv_sec * 1000000u + (uint64_t)ts.tv_nsec / 1000u;
}

static void pwo_sleep_us(uint64_t us)
{
	struct timespec ts;
	if (us < 1000)
		us = 1000;
	ts.tv_sec = (time_t)(us / 1000000u);
	ts.tv_nsec = (long)(us % 1000000u) * 1000;
	nanosleep(&ts, NULL);
}

static void pwo_state(void *u, enum pw_stream_state old, enum pw_stream_state state, const char *error)
{
	struct pwo_out *o = u;
	(void)old;
	o->state = (int)state;
	if (state == PW_STREAM_STATE_ERROR)
		snprintf(o->why, sizeof o->why, "the stream: %s", error ? error : "an error");
	pw_thread_loop_signal(LOOP(o), false);
}

/* the format agreed: the buffers asked, one period each (the loop's thread) */
static void pwo_param(void *u, uint32_t id, const struct spa_pod *param)
{
	struct pwo_out *o = u;
	uint8_t buf[256];
	struct spa_pod_builder b = SPA_POD_BUILDER_INIT(buf, sizeof buf);
	const struct spa_pod *params[1];
	if (id != SPA_PARAM_Format || !param)
		return;
	params[0] = spa_pod_builder_add_object(&b, SPA_TYPE_OBJECT_ParamBuffers, SPA_PARAM_Buffers,
					       SPA_PARAM_BUFFERS_buffers, SPA_POD_CHOICE_RANGE_Int((int)o->asked, 3, 64),
					       SPA_PARAM_BUFFERS_blocks, SPA_POD_Int(1),
					       SPA_PARAM_BUFFERS_size, SPA_POD_CHOICE_RANGE_Int((int)o->frag, (int)o->frag,
												 INT32_MAX),
					       SPA_PARAM_BUFFERS_stride, SPA_POD_Int((int)o->bpf));
	pw_stream_update_params(STREAM(o), params, 1);
}

static void pwo_add_buffer(void *u, struct pw_buffer *b)
{
	struct pwo_out *o = u;
	(void)b;
	o->nbuf++;
	pw_thread_loop_signal(LOOP(o), false);
}

static void pwo_remove_buffer(void *u, struct pw_buffer *b)
{
	struct pwo_out *o = u;
	(void)b;
	o->nbuf--;
}

/* the graph's real-time thread, a cycle that found no buffer queued: counted, nothing else (no lock, no
   allocation, no system call) */
static void pwo_process(void *u)
{
	struct pwo_out *o = u;
	if (atomic_load_explicit(&o->active, memory_order_relaxed))
		atomic_fetch_add_explicit(&o->underruns, 1, memory_order_relaxed);
}

static const struct pw_stream_events pwo_events = {
	PW_VERSION_STREAM_EVENTS,
	.state_changed = pwo_state,
	.param_changed = pwo_param,
	.add_buffer = pwo_add_buffer,
	.remove_buffer = pwo_remove_buffer,
	.process = pwo_process,
};

/* the stream at RATE (the loop locked) -> 0, or -1 */
static int pwo_stream(struct pwo_out *o, unsigned rate, unsigned period)
{
	struct pw_properties *props;
	uint8_t buf[1024];
	struct spa_pod_builder b = SPA_POD_BUILDER_INIT(buf, sizeof buf);
	const struct spa_pod *params[1];
	struct spa_audio_info_raw info;
	uint64_t until;
	props = pw_properties_new(PW_KEY_MEDIA_TYPE, "Audio", PW_KEY_MEDIA_CATEGORY, "Playback", PW_KEY_MEDIA_ROLE,
				  "Game", PW_KEY_APP_NAME, "xspe", PW_KEY_NODE_NAME, "xspe", NULL);
	pw_properties_setf(props, PW_KEY_NODE_LATENCY, "%u/%u", period, rate);
	if (o->name[0])
		pw_properties_set(props, PW_KEY_TARGET_OBJECT, o->name);
	o->nbuf = 0;
	o->stream = pw_stream_new_simple(pw_thread_loop_get_loop(LOOP(o)), "xspe", props, &pwo_events, o);
	if (!o->stream) {
		snprintf(o->why, sizeof o->why, "pw_stream_new_simple failed");
		return -1;
	}
	memset(&info, 0, sizeof info);
	info.format = pwo_sfmt[o->fmt];
	info.rate = rate;
	info.channels = 2;
	info.position[0] = SPA_AUDIO_CHANNEL_FL;
	info.position[1] = SPA_AUDIO_CHANNEL_FR;
	params[0] = spa_format_audio_raw_build(&b, SPA_PARAM_EnumFormat, &info);
	o->state = PW_STREAM_STATE_CONNECTING;
	if (pw_stream_connect(STREAM(o), PW_DIRECTION_OUTPUT, PW_ID_ANY,
			      PW_STREAM_FLAG_AUTOCONNECT | PW_STREAM_FLAG_MAP_BUFFERS | PW_STREAM_FLAG_RT_PROCESS,
			      params, 1) < 0) {
		snprintf(o->why, sizeof o->why, "pw_stream_connect failed");
		return -1;
	}
	/* linked and running (the session manager found it a sink), its buffers given, 3 s at most */
	until = pwo_now_us() + 3000000u;
	while ((o->state == PW_STREAM_STATE_CONNECTING || o->nbuf == 0) && o->state != PW_STREAM_STATE_ERROR &&
	       o->state != PW_STREAM_STATE_UNCONNECTED && pwo_now_us() < until)
		pw_thread_loop_timed_wait(LOOP(o), 1);
	if (o->state == PW_STREAM_STATE_ERROR || o->state == PW_STREAM_STATE_UNCONNECTED)
		return -1;
	if (o->state == PW_STREAM_STATE_CONNECTING || o->nbuf == 0) {
		snprintf(o->why, sizeof o->why, "the stream was not linked, or got no buffers, in 3 s (no server, or no "
			 "session manager)");
		return -1;
	}
	if (o->nbuf < 3) {
		snprintf(o->why, sizeof o->why, "the stream got %d buffers for the %u asked: 3 at least are needed",
			 o->nbuf, o->asked);
		return -1;
	}
	/* the ring: the buffers the stream got, less the one in the graph's port and the one being filled */
	o->frags = (unsigned)o->nbuf - 2;
	o->bytes = o->frag * o->frags;
	o->rate = rate;
	return 0;
}

int pwo_open(struct pwo_out *o, const char *dev, unsigned fmt, unsigned rate, unsigned period, unsigned periods)
{
	memset(o, 0, sizeof *o);
	snprintf(o->name, sizeof o->name, "%s", dev ? dev : "");
	o->fmt = fmt > PWO_FMT_U8 ? PWO_FMT_S16LE : fmt;
	o->bpf = (o->fmt >= PWO_FMT_S8 ? 1 : 2) * 2;
	o->channels = 2;
	o->frag = period * o->bpf;
	o->frags = periods < 2 ? 2 : periods > 62 ? 62 : periods;   /* the stream has 64 buffers at most */
	o->asked = o->frags + 2;
	o->bytes = o->frag * o->frags;
	pw_init(NULL, NULL);
	if (!(o->loop = pw_thread_loop_new("xspe-audio", NULL))) {
		snprintf(o->why, sizeof o->why, "pw_thread_loop_new failed");
		return -1;
	}
	pw_thread_loop_lock(LOOP(o));
	if (pw_thread_loop_start(LOOP(o)) < 0) {
		snprintf(o->why, sizeof o->why, "pw_thread_loop_start failed");
		pw_thread_loop_unlock(LOOP(o));
		goto fail;
	}
	if (pwo_stream(o, rate ? rate : 48000, period) != 0) {
		pw_thread_loop_unlock(LOOP(o));
		goto fail;
	}
	pw_thread_loop_unlock(LOOP(o));
	return 0;
fail: {
	char why[sizeof o->why];
	memcpy(why, o->why, sizeof why);
	pwo_close(o);
	memcpy(o->why, why, sizeof why);
	return -1;
}
}

int pwo_set_rate(struct pwo_out *o, unsigned rate)
{
	int r;
	if (rate == o->rate)
		return 0;
	pw_thread_loop_lock(LOOP(o));
	pw_stream_destroy(STREAM(o));
	o->stream = NULL;
	o->started = 0;
	atomic_store(&o->active, 0);
	r = pwo_stream(o, rate, o->frag / o->bpf);
	pw_thread_loop_unlock(LOOP(o));
	return r;
}

/* the stream ended (the loop's state, read without the lock: an int the loop writes) -> 1, stalled and said */
static int pwo_ended(struct pwo_out *o)
{
	if (o->state != PW_STREAM_STATE_ERROR && o->state != PW_STREAM_STATE_UNCONNECTED)
		return 0;
	o->stalled = 1;
	if (!o->why[0])
		snprintf(o->why, sizeof o->why, "the stream ended");
	return 1;
}

/* never blocks: the stream's queue of free buffers, lock-free; the wait for room is pwo_wait's */
void *pwo_begin(struct pwo_out *o, unsigned bytes)
{
	struct pw_buffer *b;
	struct spa_data *d;
	if (!o->stream || o->stalled || pwo_ended(o))
		return NULL;
	if (!(b = pw_stream_dequeue_buffer(STREAM(o))))
		return NULL;
	d = &b->buffer->datas[0];
	if (!d->data || d->maxsize < bytes) {
		snprintf(o->why, sizeof o->why, "the stream's buffer holds %u bytes, less than a period of %u",
			 (unsigned)d->maxsize, bytes);
#if XSPE_PW_HAS_STREAM_RETURN_BUFFER
		pw_stream_return_buffer(STREAM(o), b);
#else
		/* a libpipewire without pw_stream_return_buffer (cmake/switch.cmake): the buffer goes back queued, empty */
		if (d->chunk)
			d->chunk->size = 0;
		pw_stream_queue_buffer(STREAM(o), b);
#endif
		return NULL;
	}
	o->cur = b;
	o->cur_data = d->data;
	return d->data;
}

int pwo_commit(struct pwo_out *o, unsigned bytes)
{
	struct pw_buffer *b = o->cur;
	struct spa_data *d;
	if (!b)
		return -1;
	d = &b->buffer->datas[0];
	d->chunk->offset = 0;
	d->chunk->stride = (int32_t)o->bpf;
	d->chunk->size = bytes;
	b->size = bytes / o->bpf;   /* frames: what pw_stream_get_time_n's queued counts */
	o->cur = NULL;
	o->cur_data = NULL;
	return pw_stream_queue_buffer(STREAM(o), b) < 0 ? -1 : 0;
}

/* the ring full: from now a cycle with no buffer queued is an underrun (the stream runs from the open) */
int pwo_start(struct pwo_out *o)
{
	atomic_store(&o->active, 1);
	o->started = 1;
	return 0;
}

uint64_t pwo_taken(struct pwo_out *o, uint64_t committed)
{
	struct pw_time t;
	uint64_t held;
	if (!o->stream || o->stalled || pwo_ended(o))
		return committed;
	memset(&t, 0, sizeof t);
	pw_stream_get_time_n(STREAM(o), &t, sizeof t);
	held = t.queued > 0 ? (uint64_t)t.queued * o->bpf : 0;
	return held > committed ? 0 : committed - held;
}

uint64_t pwo_wait(struct pwo_out *o, uint64_t want, uint64_t committed, unsigned timeout_ms)
{
	uint64_t at, last, since = pwo_now_us(), period_us = (uint64_t)o->frag / o->bpf * 1000000u / o->rate;
	if (!o->stream)
		return committed;
	if (!o->started)
		pwo_start(o);
	/* a graph may take nothing for a while as it reconfigures for a new node (a quantum change, a suspended
	   sink resumed): ten seconds at least before a stall, as pulse.c */
	if (timeout_ms < 10000)
		timeout_ms = 10000;
	at = last = pwo_taken(o, committed);
	while (at < want && !o->stalled) {
		/* asleep for the bytes still to go, a period's time at most, 1 ms at least */
		uint64_t us = (want - at) / o->bpf * 1000000u / o->rate;
		pwo_sleep_us(us > period_us ? period_us : us);
		at = pwo_taken(o, committed);
		if (at != last) {
			last = at;
			since = pwo_now_us();
		} else if ((pwo_now_us() - since) / 1000u > timeout_ms) {
			o->stalled = 1;
			snprintf(o->why, sizeof o->why, "the graph took nothing for %u ms", timeout_ms);
		}
	}
	return o->stalled ? committed : at;
}

int pwo_write(struct pwo_out *o, const void *p, size_t n)
{
	const uint8_t *b = p;
	unsigned queued = 0;
	while (n > 0 && !o->stalled) {
		size_t c = n < o->frag ? n : o->frag;
		void *d;
		c -= c % o->bpf;
		if (!c)
			break;
		uint64_t since = pwo_now_us(), period_us = (uint64_t)o->frag / o->bpf * 1000000u / o->rate;
		/* blocks here, explicitly: asleep a quarter period between tries, 4 s at most */
		while (!(d = pwo_begin(o, (unsigned)c))) {
			if (o->stalled || pwo_ended(o))
				return -1;
			if ((pwo_now_us() - since) / 1000u > 4000) {
				o->stalled = 1;
				snprintf(o->why, sizeof o->why, "the graph took nothing for 4000 ms");
				return -1;
			}
			pwo_sleep_us(period_us / 4);
		}
		memcpy(d, b, c);
		pwo_commit(o, (unsigned)c);
		if (!o->started && ++queued >= o->frags)
			pwo_start(o);
		b += c;
		n -= c;
	}
	return o->stalled ? -1 : 0;
}

int pwo_delay(struct pwo_out *o)
{
	struct pw_time t;
	int64_t frames;
	memset(&t, 0, sizeof t);
	if (!o->stream || pw_stream_get_time_n(STREAM(o), &t, sizeof t) < 0 || !t.rate.denom)
		return -1;
	/* the graph's delay, in ticks of t.rate, to the device; and what the stream's converter holds */
	frames = t.delay * (int64_t)o->rate * t.rate.num / t.rate.denom + (int64_t)t.buffered;
	return frames < 0 ? 0 : (int)frames * (int)o->bpf;
}

/* none: a buffer comes back free on the graph's real-time thread, which signals nothing (a descriptor written there
   would be a system call on it); the wait is a timer, the frames still to go at the rate */
int pwo_wait_fds(struct pwo_out *o, struct pollfd *p, int max)
{
	(void)o, (void)p, (void)max;
	return 0;
}

int pwo_driver_underruns(struct pwo_out *o)
{
	return (int)atomic_load(&o->underruns);
}

void pwo_describe(const struct pwo_out *o, char *s, size_t n)
{
	struct pw_time t;
	memset(&t, 0, sizeof t);
	if (o->stream)
		pw_stream_get_time_n(STREAM(o), &t, sizeof t);
	snprintf(s, n, "node xspe%s%s: %s stereo at %u Hz, node.latency %u/%u, %d buffers of a period (%u asked), the "
		 "ring %u of them (%.1f ms), the graph's quantum %u frames, each period stored by the mixer into a "
		 "dequeued buffer", o->name[0] ? " to " : "", o->name, pwo_fmt_name[o->fmt], o->rate, o->frag / o->bpf,
		 o->rate, o->nbuf, o->asked, o->frags, 1000.0 * (double)(o->bytes / o->bpf) / o->rate, (unsigned)t.size);
}

void pwo_close(struct pwo_out *o)
{
	if (o->loop) {
		pw_thread_loop_lock(LOOP(o));
		if (o->stream)
			pw_stream_destroy(STREAM(o));
		pw_thread_loop_unlock(LOOP(o));
		pw_thread_loop_stop(LOOP(o));
		pw_thread_loop_destroy(LOOP(o));
	}
	o->loop = o->stream = NULL;
	o->cur = NULL;
	o->cur_data = NULL;
}
