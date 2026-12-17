/* asiostub.c - an ASIO driver of our own for the ASIO host's tests (tests/audio/asio.c, under wine): a COM in-process
 * server, no device. It plays its double buffers into a file instead of a DAC, on a timer thread that calls the
 * host's bufferSwitch at the buffer's rate.
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Its classes are one a sample type, each registered (DllRegisterServer, `wine regsvr32 asiostub.dll`) as its own
 * driver, HKEY_LOCAL_MACHINE\SOFTWARE\ASIO\xspe stub <type>: Int16LSB, Int24LSB, Int32LSB, Float32LSB, Int32LSB24 and
 * Float64LSB. IASIO as the host's asio.h declares it ([ASIO-SDK]'s iasiodrv.h order).
 *
 * At each switch (index i, the first 0, then alternating) the half 1 - i starts to sound, as the SDK's scheme has
 * it: the stub appends that half to ASIOSTUB_OUT, frame by frame (each channel's sample bytes in turn), then calls
 * the host. Settings (the environment): ASIOSTUB_OUT, the file; ASIOSTUB_CHANNELS, 1 or 2 outputs (2);
 * ASIOSTUB_RATE (48000); ASIOSTUB_READY 0 refuses outputReady (1); ASIOSTUB_RESET N asks the host for a reset
 * (kAsioResetRequest) at the N-th switch; ASIOSTUB_STALL N stops switching after N. At the release it appends a line
 * to ASIOSTUB_LOG: the switches, the outputReady calls, the time info used, the messages answered.
 */
#include "asio.h"

#include <objbase.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* the classes: {7A5E0C10-55A8-4B5B-9F1D-3C5E0A6B00xx}, xx the sample type */
static const struct { asio_long type; const char *name; } stub_types[] = {
	{ ASIOST_INT16LSB, "Int16LSB" }, { ASIOST_INT24LSB, "Int24LSB" }, { ASIOST_INT32LSB, "Int32LSB" },
	{ ASIOST_FLOAT32LSB, "Float32LSB" }, { ASIOST_INT32LSB24, "Int32LSB24" }, { ASIOST_FLOAT64LSB, "Float64LSB" },
};
#define STUB_N (int)(sizeof stub_types / sizeof stub_types[0])

static void stub_clsid(asio_long type, CLSID *c)
{
	static const CLSID base = { 0x7A5E0C10, 0x55A8, 0x4B5B, { 0x9F, 0x1D, 0x3C, 0x5E, 0x0A, 0x6B, 0x00, 0x00 } };
	*c = base;
	c->Data4[7] = (unsigned char)type;
}

static int stub_which(const CLSID *c)
{
	int i;
	for (i = 0; i < STUB_N; i++) {
		CLSID k;
		stub_clsid(stub_types[i].type, &k);
		if (IsEqualGUID(c, &k))
			return i;
	}
	return -1;
}

static HMODULE stub_module;
static LONG stub_objects;

/* V, the value of one of the stub's variables, as a number, else DFLT */
static unsigned stub_number(const char *v, unsigned dflt)
{
	return v && *v ? (unsigned)strtoul(v, NULL, 10) : dflt;
}

/* ---- the driver ---- */

struct stub {
	asio_iface base;
	LONG refs;
	int which;
	asio_long type;
	unsigned width, chans, rate;
	asio_long size;
	void *buf[2][2];        /* [channel][half] */
	asio_callbacks cb;
	int has_buffers, timeinfo;
	volatile LONG running;
	HANDLE thread;
	FILE *out;
	unsigned long switches, ready_calls, reset_at, stall_at, messages;
	char err[124];
};

static unsigned stub_width(asio_long type)
{
	switch (type) {
	case ASIOST_INT16LSB: return 2;
	case ASIOST_INT24LSB: return 3;
	case ASIOST_FLOAT64LSB: return 8;
	default: return 4;
	}
}

static DWORD WINAPI stub_clock(void *arg)
{
	struct stub *s = (struct stub *)arg;
	LARGE_INTEGER f, t0, now;
	asio_time tm;
	unsigned long j;
	QueryPerformanceFrequency(&f);
	QueryPerformanceCounter(&t0);
	for (j = 1; __atomic_load_n(&s->running, __ATOMIC_ACQUIRE); j++) {
		asio_long index = (asio_long)((j - 1) & 1);
		unsigned half = 1u - (unsigned)index, c;
		asio_long i;
		LONGLONG due = t0.QuadPart + (LONGLONG)((double)j * s->size / s->rate * f.QuadPart);
		for (;;) {
			QueryPerformanceCounter(&now);
			if (now.QuadPart >= due || !__atomic_load_n(&s->running, __ATOMIC_ACQUIRE))
				break;
			Sleep((DWORD)((due - now.QuadPart) * 1000 / f.QuadPart) > 1 ? 1 : 0);
		}
		if (!__atomic_load_n(&s->running, __ATOMIC_ACQUIRE) || (s->stall_at && j > s->stall_at))
			break;
		/* the half that sounds from now: into the file, as a DAC would take it */
		if (s->out)
			for (i = 0; i < s->size; i++)
				for (c = 0; c < s->chans; c++)
					fwrite((unsigned char *)s->buf[c][half] + (size_t)i * s->width, 1, s->width, s->out);
		s->switches = j;
		if (s->reset_at && j == s->reset_at)
			s->cb.asio_message(kAsioResetRequest, 0, NULL, NULL);
		if (s->timeinfo) {
			memset(&tm, 0, sizeof tm);
			tm.speed = 1;
			tm.sample_rate = s->rate;
			s->cb.buffer_switch_time_info(&tm, index, 0);
		} else {
			s->cb.buffer_switch(index, 0);
		}
	}
	return 0;
}

#define SELF struct stub *s = (struct stub *)self

static HRESULT ASIO_STDCALL stub_qi(asio_iface *self, const GUID *iid, void **out)
{
	SELF;
	CLSID me;
	stub_clsid(s->type, &me);
	if (IsEqualGUID(iid, &IID_IUnknown) || IsEqualGUID(iid, &me)) {
		*out = self;
		InterlockedIncrement(&s->refs);
		return S_OK;
	}
	*out = NULL;
	return E_NOINTERFACE;
}

static ULONG ASIO_STDCALL stub_add_ref(asio_iface *self)
{
	SELF;
	return (ULONG)InterlockedIncrement(&s->refs);
}

static asio_error ASIO_THISCALL stub_stop(asio_iface *self);
static asio_error ASIO_THISCALL stub_dispose(asio_iface *self);

static ULONG ASIO_STDCALL stub_release(asio_iface *self)
{
	SELF;
	LONG r = InterlockedDecrement(&s->refs);
	if (r == 0) {
		const char *log = getenv("ASIOSTUB_LOG");
		stub_stop(self);
		stub_dispose(self);
		if (s->out)
			fclose(s->out);
		if (log && *log) {
			FILE *f = fopen(log, "a");
			if (f) {
				fprintf(f, "%s: %lu switches, %lu outputReady, time info %s, %lu messages\n",
					stub_types[s->which].name, s->switches, s->ready_calls, s->timeinfo ? "yes" : "no",
					s->messages);
				fclose(f);
			}
		}
		free(s);
		InterlockedDecrement(&stub_objects);
	}
	return (ULONG)r;
}

static asio_bool ASIO_THISCALL stub_init(asio_iface *self, void *sys)
{
	SELF;
	const char *path = getenv("ASIOSTUB_OUT");
	(void)sys;
	s->chans = stub_number(getenv("ASIOSTUB_CHANNELS"), 2) == 1 ? 1 : 2;
	s->rate = stub_number(getenv("ASIOSTUB_RATE"), 48000);
	s->reset_at = stub_number(getenv("ASIOSTUB_RESET"), 0);
	s->stall_at = stub_number(getenv("ASIOSTUB_STALL"), 0);
	if (path && *path && !(s->out = fopen(path, "ab"))) {
		snprintf(s->err, sizeof s->err, "cannot open ASIOSTUB_OUT");
		return 0;
	}
	return 1;
}

static void ASIO_THISCALL stub_name(asio_iface *self, char *name)
{
	SELF;
	snprintf(name, 32, "stub %s", stub_types[s->which].name);
}

static asio_long ASIO_THISCALL stub_version(asio_iface *self)
{
	(void)self;
	return 1;
}

static void ASIO_THISCALL stub_error(asio_iface *self, char *str)
{
	SELF;
	snprintf(str, 124, "%s", s->err);
}

static asio_error ASIO_THISCALL stub_start(asio_iface *self)
{
	SELF;
	if (!s->has_buffers)
		return ASE_InvalidMode;
	if (s->running)
		return ASE_OK;
	s->timeinfo = s->cb.asio_message(kAsioSelectorSupported, kAsioSupportsTimeInfo, NULL, NULL) == 1 &&
		      s->cb.asio_message(kAsioSupportsTimeInfo, 0, NULL, NULL) == 1;
	s->messages += 2;
	s->running = 1;
	s->thread = CreateThread(NULL, 0, stub_clock, s, 0, NULL);
	return s->thread ? ASE_OK : ASE_HWMalfunction;
}

static asio_error ASIO_THISCALL stub_stop(asio_iface *self)
{
	SELF;
	if (!s->running)
		return ASE_OK;
	__atomic_store_n(&s->running, 0, __ATOMIC_RELEASE);
	if (GetCurrentThreadId() != GetThreadId(s->thread))
		WaitForSingleObject(s->thread, INFINITE);
	CloseHandle(s->thread);
	s->thread = NULL;
	return ASE_OK;
}

static asio_error ASIO_THISCALL stub_channels(asio_iface *self, asio_long *in, asio_long *out)
{
	SELF;
	*in = 0;
	*out = (asio_long)s->chans;
	return ASE_OK;
}

static asio_error ASIO_THISCALL stub_latencies(asio_iface *self, asio_long *in, asio_long *out)
{
	SELF;
	*in = s->size;
	*out = s->size;         /* the host writes the half that sounds from the next switch */
	return ASE_OK;
}

static asio_error ASIO_THISCALL stub_buffer_size(asio_iface *self, asio_long *min, asio_long *max, asio_long *pref,
						  asio_long *gran)
{
	(void)self;
	*min = 64;
	*max = 4096;
	*pref = 256;
	*gran = -1;
	return ASE_OK;
}

static asio_error ASIO_THISCALL stub_can_rate(asio_iface *self, double rate)
{
	SELF;
	return rate == s->rate ? ASE_OK : ASE_NoClock;
}

static asio_error ASIO_THISCALL stub_get_rate(asio_iface *self, double *rate)
{
	SELF;
	*rate = s->rate;
	return ASE_OK;
}

static asio_error ASIO_THISCALL stub_set_rate(asio_iface *self, double rate)
{
	SELF;
	return rate == s->rate ? ASE_OK : ASE_NoClock;
}

static asio_error ASIO_THISCALL stub_clocks(asio_iface *self, void *clocks, asio_long *n)
{
	(void)self;
	(void)clocks;
	*n = 0;
	return ASE_OK;
}

static asio_error ASIO_THISCALL stub_set_clock(asio_iface *self, asio_long ref)
{
	(void)self;
	return ref == 0 ? ASE_OK : ASE_InvalidParameter;
}

static asio_error ASIO_THISCALL stub_position(asio_iface *self, void *pos, void *stamp)
{
	(void)self;
	memset(pos, 0, 8);
	memset(stamp, 0, 8);
	return ASE_SPNotAdvancing;
}

static asio_error ASIO_THISCALL stub_channel_info(asio_iface *self, asio_channel_info *ci)
{
	SELF;
	if (ci->is_input || ci->channel < 0 || ci->channel >= (asio_long)s->chans)
		return ASE_InvalidParameter;
	ci->is_active = s->has_buffers;
	ci->channel_group = 0;
	ci->type = s->type;
	snprintf(ci->name, sizeof ci->name, "out %ld", (long)ci->channel);
	return ASE_OK;
}

static asio_error ASIO_THISCALL stub_create(asio_iface *self, asio_buffer_info *bi, asio_long n, asio_long size,
					    asio_callbacks *cb)
{
	SELF;
	asio_long k;
	if (s->has_buffers || n < 1 || n > (asio_long)s->chans || size < 64 || size > 4096 || (size & (size - 1)))
		return ASE_InvalidMode;
	s->size = size;
	s->width = stub_width(s->type);
	for (k = 0; k < n; k++) {
		unsigned h;
		if (bi[k].is_input || bi[k].channel_num != k)
			return ASE_InvalidParameter;
		for (h = 0; h < 2; h++) {
			/* not zeroed: the host's silence must be its own */
			s->buf[k][h] = malloc((size_t)size * s->width);
			memset(s->buf[k][h], 0x5A, (size_t)size * s->width);
			bi[k].buffers[h] = s->buf[k][h];
		}
	}
	s->chans = (unsigned)n;
	s->cb = *cb;
	s->has_buffers = 1;
	return ASE_OK;
}

static asio_error ASIO_THISCALL stub_dispose(asio_iface *self)
{
	SELF;
	unsigned c;
	if (!s->has_buffers)
		return ASE_InvalidMode;
	stub_stop(self);
	for (c = 0; c < 2; c++) {
		free(s->buf[c][0]);
		free(s->buf[c][1]);
		s->buf[c][0] = s->buf[c][1] = NULL;
	}
	s->has_buffers = 0;
	return ASE_OK;
}

static asio_error ASIO_THISCALL stub_panel(asio_iface *self)
{
	(void)self;
	return ASE_NotPresent;
}

static asio_error ASIO_THISCALL stub_future(asio_iface *self, asio_long sel, void *opt)
{
	(void)self;
	(void)sel;
	(void)opt;
	return ASE_InvalidParameter;
}

static asio_error ASIO_THISCALL stub_ready(asio_iface *self)
{
	SELF;
	if (!stub_number(getenv("ASIOSTUB_READY"), 1))
		return ASE_NotPresent;
	s->ready_calls++;
	return ASE_OK;
}

static const asio_vtbl stub_vtbl = {
	stub_qi, stub_add_ref, stub_release, stub_init, stub_name, stub_version, stub_error, stub_start, stub_stop,
	stub_channels, stub_latencies, stub_buffer_size, stub_can_rate, stub_get_rate, stub_set_rate, stub_clocks,
	stub_set_clock, stub_position, stub_channel_info, stub_create, stub_dispose, stub_panel, stub_future, stub_ready,
};

/* ---- the class factory and the DLL's entries ---- */

typedef struct factory factory;
typedef struct factory_vtbl {
	HRESULT (STDMETHODCALLTYPE *qi)(factory *self, REFIID iid, void **out);
	ULONG (STDMETHODCALLTYPE *add_ref)(factory *self);
	ULONG (STDMETHODCALLTYPE *release)(factory *self);
	HRESULT (STDMETHODCALLTYPE *create)(factory *self, IUnknown *outer, REFIID iid, void **out);
	HRESULT (STDMETHODCALLTYPE *lock)(factory *self, BOOL lock);
} factory_vtbl;
struct factory {
	const factory_vtbl *v;
	int which;
};

static HRESULT STDMETHODCALLTYPE fac_qi(factory *self, REFIID iid, void **out)
{
	if (IsEqualGUID(iid, &IID_IUnknown) || IsEqualGUID(iid, &IID_IClassFactory)) {
		*out = self;
		return S_OK;
	}
	*out = NULL;
	return E_NOINTERFACE;
}

static ULONG STDMETHODCALLTYPE fac_ref(factory *self)
{
	(void)self;
	return 2;
}

static HRESULT STDMETHODCALLTYPE fac_create(factory *self, IUnknown *outer, REFIID iid, void **out)
{
	struct stub *s;
	CLSID me;
	*out = NULL;
	if (outer)
		return CLASS_E_NOAGGREGATION;
	stub_clsid(stub_types[self->which].type, &me);
	/* the ASIO convention: the driver's CLSID asked as the interface */
	if (!IsEqualGUID(iid, &me) && !IsEqualGUID(iid, &IID_IUnknown))
		return E_NOINTERFACE;
	if (!(s = (struct stub *)calloc(1, sizeof *s)))
		return E_OUTOFMEMORY;
	s->base.v = &stub_vtbl;
	s->refs = 1;
	s->which = self->which;
	s->type = stub_types[self->which].type;
	InterlockedIncrement(&stub_objects);
	*out = s;
	return S_OK;
}

static HRESULT STDMETHODCALLTYPE fac_lock(factory *self, BOOL lock)
{
	(void)self;
	(void)lock;
	return S_OK;
}

static const factory_vtbl fac_vtbl = { fac_qi, fac_ref, fac_ref, fac_create, fac_lock };
static factory factories[STUB_N];

HRESULT WINAPI DllGetClassObject(REFCLSID clsid, REFIID iid, void **out)
{
	int w = stub_which(clsid);
	if (w < 0)
		return CLASS_E_CLASSNOTAVAILABLE;
	factories[w].v = &fac_vtbl;
	factories[w].which = w;
	return fac_qi(&factories[w], iid, out);
}

HRESULT WINAPI DllCanUnloadNow(void)
{
	return stub_objects ? S_FALSE : S_OK;
}

static void stub_guid_string(const CLSID *c, char *s, size_t n)
{
	snprintf(s, n, "{%08lX-%04X-%04X-%02X%02X-%02X%02X%02X%02X%02X%02X}", (unsigned long)c->Data1, c->Data2, c->Data3,
		 c->Data4[0], c->Data4[1], c->Data4[2], c->Data4[3], c->Data4[4], c->Data4[5], c->Data4[6], c->Data4[7]);
}

static LONG stub_set(HKEY root, const char *key, const char *value, const char *data)
{
	HKEY k;
	LONG e = RegCreateKeyExA(root, key, 0, NULL, 0, KEY_WRITE, NULL, &k, NULL);
	if (e != ERROR_SUCCESS)
		return e;
	e = RegSetValueExA(k, value, 0, REG_SZ, (const BYTE *)data, (DWORD)strlen(data) + 1);
	RegCloseKey(k);
	return e;
}

HRESULT WINAPI DllRegisterServer(void)
{
	char path[MAX_PATH], guid[64], key[256];
	int i;
	if (!GetModuleFileNameA(stub_module, path, sizeof path))
		return E_FAIL;
	for (i = 0; i < STUB_N; i++) {
		CLSID c;
		stub_clsid(stub_types[i].type, &c);
		stub_guid_string(&c, guid, sizeof guid);
		snprintf(key, sizeof key, "CLSID\\%s\\InprocServer32", guid);
		if (stub_set(HKEY_CLASSES_ROOT, key, NULL, path) || stub_set(HKEY_CLASSES_ROOT, key, "ThreadingModel", "Apartment"))
			return E_FAIL;
		snprintf(key, sizeof key, "SOFTWARE\\ASIO\\xspe stub %s", stub_types[i].name);
		if (stub_set(HKEY_LOCAL_MACHINE, key, "CLSID", guid) ||
		    stub_set(HKEY_LOCAL_MACHINE, key, "Description", stub_types[i].name))
			return E_FAIL;
	}
	return S_OK;
}

HRESULT WINAPI DllUnregisterServer(void)
{
	char guid[64], key[256];
	int i;
	for (i = 0; i < STUB_N; i++) {
		CLSID c;
		stub_clsid(stub_types[i].type, &c);
		stub_guid_string(&c, guid, sizeof guid);
		snprintf(key, sizeof key, "CLSID\\%s", guid);
		RegDeleteTreeA(HKEY_CLASSES_ROOT, key);
		snprintf(key, sizeof key, "SOFTWARE\\ASIO\\xspe stub %s", stub_types[i].name);
		RegDeleteTreeA(HKEY_LOCAL_MACHINE, key);
	}
	return S_OK;
}

BOOL WINAPI DllMain(HINSTANCE inst, DWORD why, void *reserved)
{
	(void)reserved;
	if (why == DLL_PROCESS_ATTACH)
		stub_module = inst;
	return TRUE;
}
