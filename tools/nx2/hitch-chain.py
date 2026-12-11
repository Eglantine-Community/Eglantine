#!/usr/bin/env python3
# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

"""Audit a hitch capture and join accepted presents by NVN submission sequence."""

import argparse
from bisect import bisect_right
from collections import Counter, defaultdict
import csv
from dataclasses import dataclass
import json
import math
from pathlib import Path
import struct


RECORD = struct.Struct('<QQQHHI8Q')
MAGIC = b'EDHITCH1'
UNREGISTERED_EVENT = 65527
LANE_FOOTER, CADENCE, REVISION, BUILD, CONFIG, ANCHOR, LANE_HEADER, FOOTER = range(65528, 65536)
WAIT_BEGIN, SIGNAL_ENTER, SIGNAL_LOCKED, SELECTED = 1, 2, 3, 4
WAIT_END, RUNNABLE, SWITCH, RESUMED, SVC_RETURN = 6, 7, 8, 9, 10
SCHEDULER_LOCK = 12
NVN_WAIT, NVN_SLEEP, NVN_SELECTED, NVN_RESUME = 100, 102, 103, 104
NVN_WAKE, NVN_WAKE_LOCKED = 108, 109
PRESENT_API, PRESENT_SEQUENCE, REPLAY_PUSHED = 110, 113, 120
QUEUE_ACCEPTED, GPU_OBSERVED, PREFIX_PUBLISHED, FINISH_READY = 123, 127, 133, 134
QUEUE_COALESCED, REPLAY_POP, COMPLETION_DISPATCH = 146, 148, 149
SPARSE_WAIT_BEGIN, SPARSE_WAIT_END = 152, 153
IMPORT_BEGIN, IMPORT_END = 156, 157
PIPELINE_DEMAND, TEXTURE_WORK = 161, 162
PRESENTER_PUSH, NOTIFY_BEGIN, NOTIFY_END, UNLOCK_BEGIN, UNLOCK_END, WAIT_ARMED, WAIT_RETURN, POP = range(200, 208)
WSI_BEGIN, WSI_RESULT = 213, 214
FASTMEM, FASTMEM_BACKING_ERROR = 300, 301
JOIN_EVENTS = {
    WAIT_BEGIN, SIGNAL_ENTER, SIGNAL_LOCKED, SELECTED, WAIT_END, RUNNABLE, SWITCH, RESUMED,
    SVC_RETURN, SCHEDULER_LOCK, NVN_WAIT, NVN_SLEEP, NVN_SELECTED, NVN_RESUME, NVN_WAKE,
    NVN_WAKE_LOCKED, PRESENT_API, PRESENT_SEQUENCE, REPLAY_PUSHED, QUEUE_ACCEPTED, GPU_OBSERVED,
    PREFIX_PUBLISHED, FINISH_READY, QUEUE_COALESCED, REPLAY_POP, COMPLETION_DISPATCH, SPARSE_WAIT_BEGIN,
    SPARSE_WAIT_END, IMPORT_BEGIN, IMPORT_END, PIPELINE_DEMAND, TEXTURE_WORK, PRESENTER_PUSH,
    NOTIFY_BEGIN, NOTIFY_END, UNLOCK_BEGIN, UNLOCK_END, WAIT_ARMED, WAIT_RETURN, POP,
    WSI_BEGIN, WSI_RESULT,
}


@dataclass(frozen=True, slots=True)
class Event:
    ns: int
    ordinal: int
    lane: int
    kind: int
    data: tuple


def records(path):
    with path.open('rb') as stream:
        if stream.read(len(MAGIC)) != MAGIC:
            raise ValueError('Unsupported hitch capture header')
        while chunk := stream.read(RECORD.size * 4096):
            if len(chunk) % RECORD.size:
                raise ValueError('Truncated hitch record')
            for ns, ordinal, lane, kind, reserved16, reserved32, *data in RECORD.iter_unpack(chunk):
                if reserved16 or reserved32:
                    raise ValueError('Nonzero reserved hitch record fields')
                yield Event(ns, ordinal, lane, kind, tuple(data))


def read_capture(path, windows):
    lanes, lane_ends, anchors, info = {}, {}, {}, {}
    tallies, ordinals, event_counts = Counter(), Counter(), Counter()
    indexed = defaultdict(list)
    footer = None
    starts = [left for left, _ in windows]
    for event in records(path):
        if footer is not None:
            raise ValueError('Records follow the capture footer')
        a, b, *_ = event.data
        if event.kind == LANE_HEADER:
            if not event.lane or event.lane in lanes:
                raise ValueError('Invalid lane header')
            lanes[event.lane] = a
        elif event.kind == LANE_FOOTER:
            if event.lane not in lanes or event.lane in lane_ends:
                raise ValueError('Invalid lane footer')
            lane_ends[event.lane] = (a, b)
        elif event.kind == ANCHOR:
            if a not in (0, 1) or a in anchors:
                raise ValueError('Invalid clock anchor')
            anchors[a] = event.data[1:6]
        elif event.kind == FOOTER:
            footer = (a, b)
        elif event.kind == UNREGISTERED_EVENT:
            info.setdefault('unregistered_by_event', {})[a] = dict(
                count=b, first_tid=event.data[2], first_ns=event.data[3])
        elif event.kind in (REVISION, BUILD):
            key = 'revision' if event.kind == REVISION else 'build'
            info[key] = struct.pack('<8Q', *event.data).rstrip(b'\0').decode('utf-8', errors='replace')
        elif event.kind == CONFIG:
            info['pid'], info['run_start_utc_ns'], info['platform'], *_ = event.data
        else:
            if (event.lane not in lanes or event.lane in lane_ends
                    or event.ordinal <= ordinals[event.lane]):
                raise ValueError('Invalid lane event ordering')
            tallies[event.lane] += 1
            ordinals[event.lane] = event.ordinal
            event_counts[event.kind] += 1
            if event.kind == CADENCE:
                info.setdefault('cadence_hz', []).append([event.ns, a, b])
            elif event.kind == FASTMEM:
                info.setdefault('guest_memory', []).append(
                    dict(backing_bytes=a, address_space_bytes=b,
                         fastmem=bool(event.data[2]), fallback=bool(event.data[3])))
            elif event.kind == FASTMEM_BACKING_ERROR:
                info.setdefault('fastmem_backing_errors', []).append(event.data[2])
            if event.kind in JOIN_EVENTS and not (event.kind == SWITCH and event.data[2] == 0):
                window = bisect_right(starts, event.ns) - 1
                if window >= 0 and event.ns <= windows[window][1]:
                    indexed[event.kind].append(event)
    complete = footer is not None and footer[0] == len(lanes) == len(lane_ends) and len(anchors) == 2
    drops = {}
    for lane, (attempts, lost) in lane_ends.items():
        if tallies[lane] + lost != attempts or ordinals[lane] > attempts:
            raise ValueError(f'Invalid loss counters for trace lane {lane}')
        if lost:
            drops[lane] = lost
    info.update(complete=complete, unregistered_events=footer[1] if footer else None,
                lane_os_tids=lanes, dropped=drops, anchors=anchors, event_counts=event_counts)
    return info, indexed


def accepted(run, start_marker, end_marker):
    marks = {}
    for line in (run / 'route.jsonl').read_text(encoding='utf-8').splitlines():
        entry = json.loads(line)
        marks[entry['event']] = entry['perf_counter_ns']
    start, end = marks[start_marker], marks[end_marker]
    with (run / 'host-present.csv').open(newline='', encoding='utf-8') as source:
        rows = list(csv.DictReader(source))
    complete = bool(rows) and rows[-1]['event'] == 'end'
    selected = [(int(row['steady_ns']), int(row['sequence']), int(row['nvn_seq'] or 0))
                for row in rows if row['event'] == 'present' and row['kind'] == 'real'
                and start <= int(row['steady_ns']) < end]
    gaps = [(following[0] - current[0], current, following)
            for current, following in zip(selected, selected[1:])]
    ordered = sorted(ms for ms, *_ in gaps)
    percentile = lambda p: ordered[math.ceil(len(ordered) * p) - 1] / 1e6 if ordered else None
    duration = (end - start) / 1e9
    return dict(window_s=duration, start_ns=start, end_ns=end, frames=len(selected),
                accepted_fps=len(selected) / duration, median_ms=percentile(.50),
                p95_ms=percentile(.95), p99_ms=percentile(.99), worst_ms=percentile(1),
                over_50_ms=sum(gap > 50_000_000 for gap in ordered),
                at_least_100_ms=sum(gap >= 100_000_000 for gap in ordered),
                host_timing_footer=complete, host_drops=int(rows[-1]['dropped_total']) if rows else None), gaps


def group(events, key):
    grouped = defaultdict(list)
    for event in events:
        grouped[key(event.data)].append(event)
    return grouped


def unique(events):
    return events[0] if len(events) == 1 else None


def capture_windows(gaps):
    windows = []
    for _, previous, frame in gaps:
        start, end = max(0, previous[0] - 500_000_000), frame[0] + 100_000_000
        if windows and start <= windows[-1][1]:
            windows[-1] = (windows[-1][0], max(windows[-1][1], end))
        else:
            windows.append((start, end))
    return windows


def ordered_delta(earlier, later, cross_lane_uncertainty_ns=0):
    if earlier is None or later is None:
        return None
    if later.ns - earlier.ns > (cross_lane_uncertainty_ns if earlier.lane != later.lane else 0):
        return (later.ns - earlier.ns) / 1e6
    if earlier.ns == later.ns and earlier.lane == later.lane and earlier.ordinal < later.ordinal:
        return 0
    return None


def signal_chains(gaps, indexed, uncertainty_ns=0):
    def elapsed(earlier, later):
        return ordered_delta(earlier, later, uncertainty_ns)

    sequences = group(indexed[PRESENT_SEQUENCE], lambda d: d[2])
    calls = group(indexed[PRESENT_API], lambda d: d[:2])
    pushes = group(indexed[REPLAY_PUSHED], lambda d: d[:2])
    dequeued = group(indexed[REPLAY_POP], lambda d: d[:2])
    waits = group(indexed[WAIT_BEGIN], lambda d: d[:2])
    selected = group(indexed[SELECTED], lambda d: d[:3])
    enters = group(indexed[SIGNAL_ENTER], lambda d: d[:3])
    locked = group(indexed[SIGNAL_LOCKED], lambda d: d[:3])
    lock_holds = group(indexed[SCHEDULER_LOCK], lambda d: d[0])
    phases = {kind: group(indexed[kind], lambda d: d[:3])
              for kind in (WAIT_END, RUNNABLE, SWITCH, RESUMED, SVC_RETURN)}
    logical = group(indexed[NVN_WAIT], lambda d: d[0])
    nvn_sleeps = defaultdict(list)
    for sleep in indexed[NVN_SLEEP]:
        wait = unique(logical[sleep.data[0]])
        if wait:
            nvn_sleeps[(*wait.data[6:8], sleep.data[2])].append(sleep)
    chosen = group(indexed[NVN_SELECTED], lambda d: d[1:4])
    wakes = group(indexed[NVN_WAKE], lambda d: d[0])
    wake_locks = group(indexed[NVN_WAKE_LOCKED], lambda d: d[0])
    nvn_returns = group(indexed[NVN_RESUME], lambda d: d[:2])
    gpu = group(indexed[GPU_OBSERVED], lambda d: d[:2])
    accepted_segments = group(indexed[QUEUE_ACCEPTED], lambda d: d[:2])
    coalesced = group(indexed[QUEUE_COALESCED], lambda d: d[:3])
    prefix = group(indexed[PREFIX_PUBLISHED], lambda d: d[:2])
    finish = group(indexed[FINISH_READY], lambda d: d[:2])
    observer_entry = group(indexed[COMPLETION_DISPATCH], lambda d: d[:2])
    pipeline = group(indexed[PIPELINE_DEMAND], lambda d: d[:2])
    textures = group(indexed[TEXTURE_WORK], lambda d: d[:2])
    sparse_returns = group(indexed[SPARSE_WAIT_END], lambda d: d[:6])
    import_returns = group(indexed[IMPORT_END], lambda d: d[:6])
    sparse_waits = group(indexed[SPARSE_WAIT_BEGIN], lambda d: d[:2])
    imports = group(indexed[IMPORT_BEGIN], lambda d: d[1:3])

    def flight_work(recorder, sequence):
        key = (recorder, sequence)
        return dict(
            pipeline_demands_ms=[(e.ns - e.data[2]) / 1e6 for e in pipeline[key]],
            texture_recording_ms=[(e.ns - e.data[2]) / 1e6 for e in textures[key]],
            sparse_waits_ms=[elapsed(e, unique(sparse_returns[e.data[:6]])) for e in sparse_waits[key]],
            pool_import_ms=[elapsed(e, unique(import_returns[e.data[:6]])) for e in imports[key]])

    def nvn_dependency(wait_id):
        sleep = unique(nvn_sleeps[wait_id])
        if not sleep:
            return None
        wait = unique(logical[sleep.data[0]])
        selected_wait = unique(chosen[wait_id])
        wake = unique(wakes[selected_wait.data[0]]) if selected_wait else None
        resume = unique(nvn_returns[sleep.data[:2]])
        reason, recorder, _, target = wait.data[1:5]
        observation = unique([e for e in gpu[recorder, target]
                              if wake and e.ns <= wake.ns and e.data[7]])
        def matches_terminal(candidate):
            if not observation or not candidate.data[7] or candidate.data[5] != observation.data[4]:
                return False
            if candidate.data[6] == observation.data[5]:
                return True
            segment_id = (recorder, target, candidate.data[4])
            joined = unique(coalesced[segment_id])
            return bool(joined and joined.data[3:5] == (observation.data[5], candidate.data[6]))
        terminal = unique([e for e in accepted_segments[recorder, target] if matches_terminal(e)])
        observed_on_worker = unique([e for e in observer_entry[recorder, target]
                                     if observation and e.lane == observation.lane and e.ns <= observation.ns
                                     and e.data[2] == observation.data[5]])
        published = unique([e for e in prefix[recorder, target] + finish[recorder, target]
                            if wake and e.ns <= wake.ns])
        return dict(logical_id=wait.data[0], sleep_generation=sleep.data[1],
                    reason=reason, recorder=recorder, target=target,
                    sleep_to_resume_ms=elapsed(sleep, resume),
                    wake_source=wake.data[1] if wake else None,
                    wake_value=wake.data[2] if wake else None,
                    wake_lock_ms=elapsed(wake, unique(wake_locks[wake.data[0]])) if wake else None,
                    terminal_to_observer_dispatch_ms=elapsed(terminal, observed_on_worker),
                    terminal_to_host_gpu_observation_ms=elapsed(terminal, observation),
                    host_gpu_observation_to_publication_ms=elapsed(observation, published),
                    publication_to_wake_ms=elapsed(published, wake),
                    target_flight_work=flight_work(recorder, target) if recorder and target else None)

    def preceding_wait(actor, cutoff, lower_bound):
        if not actor or not cutoff:
            return None
        candidates = []
        for candidate in waits[actor]:
            done = unique(phases[WAIT_END][candidate.data[:3]])
            resumed = unique(phases[RESUMED][candidate.data[:3]])
            if done and resumed and lower_bound < resumed.ns < cutoff.ns:
                candidates.append((resumed, candidate, done))
        if not candidates:
            return None
        latest = max(item[0].ns for item in candidates)
        match = unique([item for item in candidates if item[0].ns == latest])
        if not match:
            return None
        resumed, candidate, done = match
        return dict(wait_id=candidate.data[:3], type=candidate.data[3], begin_ns=candidate.ns,
                    end_ns=done.ns, resumed_ns=resumed.ns,
                    resume_to_signal_enter_ms=elapsed(resumed, cutoff),
                    nvn=nvn_dependency(candidate.data[:3]))

    def observed_lock_owners(enter, acquired):
        if not enter or not acquired or acquired.ns - enter.ns <= uncertainty_ns:
            return []
        lock, generation = acquired.data[3:5]
        overlaps = []
        for hold in lock_holds[lock]:
            _, earlier, process, thread, held, release_before, release_after, _ = hold.data
            overlap = min(release_before, acquired.ns) - max(held, enter.ns)
            if earlier < generation and overlap > uncertainty_ns:
                overlaps.append(dict(generation=earlier, owner=[process, thread], lane=hold.lane,
                                     held_from_ns=held, release_bracket_ns=[release_before, release_after],
                                     minimum_overlap_ms=overlap / 1e6))
        return sorted(overlaps, key=lambda row: row['minimum_overlap_ms'], reverse=True)[:3]

    def upstream_waits(signal_id, signal_entry, interval_start):
        chain = []
        seen = set()
        while signal_id and signal_entry and len(chain) < 4:
            candidates = []
            for candidate in waits[signal_id[:2]]:
                key = candidate.data[:3]
                end = unique(phases[WAIT_END][key])
                if end and interval_start < end.ns <= signal_entry.ns and candidate.ns < end.ns:
                    overlap = end.ns - max(interval_start, candidate.ns)
                    candidates.append((overlap, candidate, end, key))
            if not candidates:
                break
            longest = max(item[0] for item in candidates)
            match = unique([item for item in candidates if item[0] == longest])
            if not match or match[3] in seen:
                break
            duration, candidate, end, key = match
            seen.add(key)
            selected_wait = unique(selected[key])
            chain.append(dict(wait_id=key, type=candidate.data[3], begin_ns=candidate.ns, end_ns=end.ns,
                              overlap_ms=duration / 1e6, nvn=nvn_dependency(key),
                              resolved_by=selected_wait.data[3:6] if selected_wait else None))
            signal_id = selected_wait.data[3:6] if selected_wait else ()
            signal_entry = unique(enters[signal_id]) if signal_id else None
            interval_start = max(interval_start, candidate.ns)
        return chain
    presenter_push = group(indexed[PRESENTER_PUSH], lambda d: (d[3], d[2]))
    handoffs = {kind: group(indexed[kind], lambda d: d[:2])
                for kind in (NOTIFY_BEGIN, NOTIFY_END, UNLOCK_BEGIN, UNLOCK_END,
                             WAIT_ARMED, WAIT_RETURN, POP, WSI_BEGIN, WSI_RESULT)}
    for duration, previous, frame in gaps:
        previous_ns, _, previous_seq = previous
        frame_ns, ordinal, sequence = frame
        result = dict(host_ordinal=ordinal, nvn_seq=sequence, accepted_ns=frame_ns,
                      duration_ms=duration / 1e6, guest_waits=[], coverage='unknown')
        seam = unique(sequences[sequence])
        prior = unique(sequences[previous_seq])
        api = unique(calls[seam.data[:2]]) if seam else None
        prior_api = unique(calls[prior.data[:2]]) if prior else None
        pushed = unique(pushes[(seam.data[0], sequence)]) if seam else None
        if seam:
            result['recorder'] = seam.data[0]
            result['closing_flight_work'] = flight_work(seam.data[0], sequence)
        if api:
            result['present_api_ns'] = api.ns
            result['api_after_previous_accepted_ms'] = (api.ns - previous_ns) / 1e6
        if pushed:
            result['replay_pushed_ns'] = pushed.ns
            result['replay_push_to_accepted_ms'] = (frame_ns - pushed.ns) / 1e6
            result['replay_push_to_pop_ms'] = elapsed(
                pushed, unique(dequeued[(pushed.data[0], sequence)]))
        if seam and (push := unique(presenter_push[(seam.data[0], sequence)])):
            slot = push.data[:2]
            stamped = {kind: unique(handoffs[kind][slot])
                       for kind in (NOTIFY_BEGIN, NOTIFY_END, UNLOCK_BEGIN, UNLOCK_END, POP)}
            pop = stamped[POP]
            if pop and pop.data[3:5] == push.data[4:6]:
                wait = (slot[0], pop.data[2])
                armed = unique(handoffs[WAIT_ARMED][wait])
                returned = unique(handoffs[WAIT_RETURN][wait])
                wsi = unique(handoffs[WSI_RESULT][slot])
                wsi_start = unique(handoffs[WSI_BEGIN][slot])
                result['presenter'] = dict(
                    id=slot, push_ns=push.ns, dequeue_ns=pop.ns, consumer_lane=pop.lane,
                    unlock_end_ns=stamped[UNLOCK_END].ns if stamped[UNLOCK_END] else None,
                    drain_waiters_on_push=push.data[7],
                    empty_when_armed=armed.data[2] == 0 if armed else None,
                    push_to_notify_ms=elapsed(push, stamped[NOTIFY_BEGIN]),
                    notify_ms=elapsed(stamped[NOTIFY_BEGIN], stamped[NOTIFY_END]),
                    notify_end_to_unlock_begin_ms=elapsed(stamped[NOTIFY_END], stamped[UNLOCK_BEGIN]),
                    unlock_end_to_wait_return_ms=elapsed(stamped[UNLOCK_END], returned),
                    push_to_pop_ms=elapsed(push, pop),
                    pop_to_wsi_ms=elapsed(pop, wsi_start),
                    wsi_ms=elapsed(wsi_start, wsi),
                    wsi_result=wsi.data[5] if wsi else None,
                    wsi_to_host_record_ms=(frame_ns - wsi.ns) / 1e6 if wsi and wsi.ns <= frame_ns else None)
        if api and prior_api and prior_api.data[2:4] == api.data[2:4]:
            result['guest_call_interval_ms'] = elapsed(prior_api, api)
            for wait in waits[api.data[2:4]]:
                end = unique(phases[WAIT_END][wait.data[:3]])
                resumed = unique(phases[RESUMED][wait.data[:3]])
                if not end or end.ns <= prior_api.ns or wait.ns >= api.ns:
                    continue
                edge = unique(selected[wait.data[:3]])
                signal_id = edge.data[3:6] if edge else ()
                enter = unique(enters[signal_id])
                acquired = unique(locked[signal_id])
                ready = [r for r in phases[RUNNABLE][wait.data[:3]] if r.ns >= end.ns]
                switch = [r for r in phases[SWITCH][wait.data[:3]] if not ready or r.ns >= ready[0].ns]
                event = dict(wait_id=wait.data[:3], type=wait.data[3], begin_ns=wait.ns,
                             end_ns=end.ns, overlap_ms=(min(end.ns, api.ns) -
                                                       max(wait.ns, prior_api.ns)) / 1e6,
                             reason=end.data[3], signal_id=signal_id or None,
                             signal_lock_ms=elapsed(enter, acquired),
                             observed_scheduler_lock_owners=observed_lock_owners(enter, acquired),
                             signal_end_to_guest_resume_ms=elapsed(end, resumed),
                             runnable_lane=ready[0].lane if len(ready) == 1 else None,
                             switch_lane=switch[0].lane if len(switch) == 1 else None,
                             nvn=nvn_dependency(wait.data[:3]),
                             signaler_previous_wait=preceding_wait(signal_id[:2], enter, wait.ns),
                             longest_upstream_waits=upstream_waits(signal_id, enter, wait.ns))
                result['guest_waits'].append(event)
        yield result


def add_thread_samples(filename, gaps, lanes):
    targets = []
    for gap in gaps:
        presenter = gap.get('presenter', {})
        if presenter.get('unlock_end_ns') and presenter.get('consumer_lane') in lanes:
            targets.append((presenter, lanes[presenter['consumer_lane']]))
    samples = defaultdict(list)
    with filename.open(encoding='utf-8') as stream:
        for line in stream:
            begin, end, threads = json.loads(line)
            for thread in threads:
                tid, birth, state, wait_reason, switches, cpu_ticks = thread
                for presenter, target_tid in targets:
                    if (tid == target_tid and presenter['unlock_end_ns'] <= begin <= end
                            <= presenter['dequeue_ns']):
                        samples[presenter['dequeue_ns']].append(
                            (begin, end, birth, state, wait_reason, switches, cpu_ticks))
    for presenter, _ in targets:
        rows = samples[presenter['dequeue_ns']]
        if not rows or len({r[2] for r in rows}) != 1:
            continue
        # Windows thread state 1 is Ready. Compare switch counters only within one incarnation.
        # The bracket covers when each snapshot may have been taken.
        states = Counter(row[3] for row in rows)
        best_ready_ms = 0
        first_ready = None
        for row in rows:
            if row[3] != 1:
                first_ready = None
            elif first_ready is None or first_ready[5] != row[5]:
                first_ready = row
            else:
                best_ready_ms = max(best_ready_ms, (row[0] - first_ready[1]) / 1e6)
        presenter['sampled_os_state'] = dict(states=states, snapshots=len(rows),
                                            minimum_ready_no_switch_ms=best_ready_ms)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('run', type=Path)
    parser.add_argument('--trace', type=Path)
    parser.add_argument('--thread-states', type=Path)
    parser.add_argument('--window', choices=('title', 'course', 'sustained', 'short'), default='title')
    parser.add_argument('--min-gap-ms', type=float, default=100)
    parser.add_argument('--write', type=Path)
    args = parser.parse_args()
    windows = {'title': ('title_window_start', 'title_window_end'),
               'course': ('drive_input_begin', 'long_course_end'),
               'sustained': ('sustained_drive_start', 'sustained_drive_end'),
               'short': ('drive_input_begin', 'drive_input_released')}
    summary, gaps = accepted(args.run, *windows[args.window])
    report = {'run': args.run.name, 'host_present': summary}
    eligible = [gap for gap in gaps if gap[0] >= args.min_gap_ms * 1e6]
    if args.trace:
        trace, indexed = read_capture(args.trace, capture_windows(eligible))
        uncertainty = max((2 * math.ceil(1e9 / frequency)
                           for _, _, _, frequency, _ in trace['anchors'].values() if frequency), default=0)
        analyzed = list(signal_chains(eligible, indexed, uncertainty))
        if args.thread_states:
            add_thread_samples(args.thread_states, analyzed, trace['lane_os_tids'])
        exact_stream = (trace['complete'] and not trace['dropped'] and trace['unregistered_events'] == 0
                        and summary['host_timing_footer'] and summary['host_drops'] == 0)
        coverage = dict(
            clean_capture=exact_stream,
            eligible=len(eligible),
            linked_guest_api=sum('present_api_ns' in gap for gap in analyzed),
            linked_presenter_pop=sum('presenter' in gap for gap in analyzed),
            linked_driver_result=sum(gap.get('presenter', {}).get('wsi_to_host_record_ms') is not None
                                     for gap in analyzed))
        report.update(trace=trace, cross_lane_uncertainty_ns=uncertainty,
                      coverage=coverage, gaps=analyzed)
    else:
        report['gaps'] = [{'duration_ms': duration / 1e6, 'host_ordinal': frame[1],
                           'nvn_seq': frame[2]} for duration, _, frame in eligible]
    report['gaps'].sort(key=lambda gap: gap['duration_ms'], reverse=True)
    output = json.dumps(report, indent=2)
    if args.write:
        args.write.write_text(output + '\n', encoding='utf-8')
    print(output)


if __name__ == '__main__':
    main()
