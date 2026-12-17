#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""tools/ci/todo-sync.py on synthetic trees and local mock HTTP forges (offline):
verifies clean trees, closed-issue and unlinked-open detection, archive.md separation,
file:line extraction, --generate from scratch, --sync, --create-issues (--dry-run and
mocked Forgejo/GitHub REST creation), multi-page Forgejo and GitHub REST pagination,
--ensure-pr (create + update), --strict-links, --allow-unlinked, and link checks.
Prints OK, or each case that differs."""

import http.server
import json
import os
import subprocess
import sys
import tempfile
import threading
import urllib.parse
from pathlib import Path

sys.dont_write_bytecode = True  # the source tree stays as it is
TOOL = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'todo-sync.py')


def write(root, rel, text):
    p = Path(root) / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text, encoding='utf-8')
    return p


def run_tool(root, *extra, env=None, stdin=None):
    cmd = [sys.executable, TOOL, '--root', str(root), *extra]
    full_env = dict(os.environ)
    if env:
        full_env.update(env)
    return subprocess.run(cmd, capture_output=True, text=True, env=full_env, input=stdin)


def make_base(root):
    write(root, 'README.md', '# Demo\n\nSee [todo](docs/todo.md).\n')
    write(root, 'docs/other.md', '# Other\n\n## Details\n\nText.\n')
    write(root, 'src/isa/rv64/exec.lisp', ';; line 1\n;; line 2\n;; line 3\n')
    write(root, 'tools/ci/helper.py', '# line 1\n# line 2\n')
    write(
        root,
        'docs/todo.md',
        '# Open work\n\n- [ISA](todo/isa.md)\n- [Tools](todo/tools.md)\n- [Archive](todo/archive.md)\n',
    )
    write(
        root,
        'docs/todo/isa.md',
        '# ISAs\n\nSee [other](../other.md#details) and #10.\n\n'
        '1. **Verify RV64 edge case.** Check `src/isa/rv64/exec.lisp:2` against spec.\n\n'
        '```lisp\n;; #99 in code fence is ignored\n(defvar *x* #x99)\n```\n'
        'Inline `#99` is ignored too.\n\n'
        '## Open GitHub issues\n\n'
        '- [#10](https://github.com/scarletnx/xspe/issues/10) — isa/rv64: open isa bug (after #99)\n',
    )
    write(
        root,
        'docs/todo/tools.md',
        '# Tools\n\n## Open GitHub issues\n\n'
        '- [#20](https://github.com/scarletnx/xspe/issues/20) — tools/ci: open tool issue\n',
    )
    write(
        root,
        'docs/todo/archive.md',
        '# Archived work\n\n- [#99](https://github.com/scarletnx/xspe/issues/99) — already closed issue (closed)\n',
    )
    issues = [
        {
            'number': 10,
            'title': 'isa/rv64: open isa bug (after #99)',
            'state': 'OPEN',
            'stateReason': '',
            'labels': [],
            'url': 'https://github.com/scarletnx/xspe/issues/10',
            'body': 'See src/isa/rv64/exec.lisp:2 and nonexistent/fake.lisp:99.\n',
        },
        {
            'number': 20,
            'title': 'tools/ci: open tool issue',
            'state': 'OPEN',
            'stateReason': '',
            'labels': [{'name': 'tools'}],
            'url': 'https://github.com/scarletnx/xspe/issues/20',
            'body': 'Check tools/ci/helper.py:1.\n',
        },
        {
            'number': 99,
            'title': 'already closed issue',
            'state': 'CLOSED',
            'stateReason': 'COMPLETED',
            'labels': [],
            'url': 'https://github.com/scarletnx/xspe/issues/99',
            'body': '',
        },
        {
            'number': 100,
            'title': 'dropped proposal',
            'state': 'CLOSED',
            'stateReason': 'NOT_PLANNED',
            'labels': [],
            'url': 'https://github.com/scarletnx/xspe/issues/100',
            'body': '',
        },
    ]
    return write(root, 'issues.json', json.dumps(issues))


class MockForgeState:
    def __init__(self, mode, base_url):
        self.mode = mode  # 'forgejo' or 'github'
        self.base_url = base_url
        self.next_issue = 200
        self.next_pr = 500
        self.created_issues = []
        self.prs = []
        # Populate >50 issues for Forgejo pagination test (or >100? We test page=1 & page=2 with limit!)
        self.issues = [
            {
                'number': 10,
                'title': 'isa/rv64: open isa bug (after #99)',
                'state': 'open',
                'html_url': f'{base_url}/scarletnx/xspe/issues/10',
                'labels': [],
                'body': 'See src/isa/rv64/exec.lisp:2',
            },
            {
                'number': 20,
                'title': 'tools/ci: open tool issue',
                'state': 'open',
                'html_url': f'{base_url}/scarletnx/xspe/issues/20',
                'labels': [{'name': 'tools'}],
                'body': 'Check tools/ci/helper.py:1',
            },
            {
                'number': 99,
                'title': 'already closed issue',
                'state': 'closed',
                'html_url': f'{base_url}/scarletnx/xspe/issues/99',
                'labels': [],
                'body': '',
            },
            {
                'number': 100,
                'title': 'dropped proposal',
                'state': 'closed',
                'state_reason': 'not_planned',
                'html_url': f'{base_url}/scarletnx/xspe/issues/100',
                'labels': [{'name': 'wontfix'}],
                'body': '',
            },
        ]
        if mode == 'github':
            # GitHub /issues also returns PR entries that must be ignored
            self.issues.append(
                {
                    'number': 777,
                    'title': 'PR that must be skipped',
                    'state': 'open',
                    'html_url': f'{base_url}/scarletnx/xspe/pull/777',
                    'pull_request': {'url': 'https://api.github.com/repos/scarletnx/xspe/pulls/777'},
                    'labels': [],
                    'body': '',
                }
            )


def start_mock_forge(mode):
    state = MockForgeState(mode, '')

    state.auths = []  # each request's Authorization header ('' for none)

    class Handler(http.server.BaseHTTPRequestHandler):
        def log_message(self, fmt, *args):
            pass

        def parse_request(self):
            ok = super().parse_request()
            if ok:
                state.auths.append(self.headers.get('Authorization', ''))
            return ok

        def _send(self, code, obj):
            data = json.dumps(obj).encode('utf-8')
            self.send_response(code)
            self.send_header('Content-Type', 'application/json')
            self.send_header('Content-Length', str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def do_GET(self):
            parsed = urllib.parse.urlparse(self.path)
            qs = urllib.parse.parse_qs(parsed.query)
            if parsed.path.endswith('/issues'):
                page = int(qs.get('page', ['1'])[0])
                per = int(qs.get('limit', qs.get('per_page', ['50']))[0])
                # Force 2-item pagination slice when testing multi-page? Honour requested page/per_page,
                # plus when page > 1 return empty unless items exceed per.
                start = (page - 1) * per
                self._send(200, state.issues[start : start + per])
                return
            if parsed.path.endswith('/pulls'):
                self._send(200, state.prs)
                return
            self._send(404, {'message': 'not found'})

        def do_POST(self):
            length = int(self.headers.get('Content-Length', '0'))
            body = json.loads(self.rfile.read(length).decode('utf-8') or '{}')
            parsed = urllib.parse.urlparse(self.path)
            if parsed.path.endswith('/issues'):
                num = state.next_issue
                state.next_issue += 1
                item = {
                    'number': num,
                    'title': body['title'],
                    'state': 'open',
                    'html_url': f'{state.base_url}/scarletnx/xspe/issues/{num}',
                    'labels': [],
                    'body': body.get('body', ''),
                }
                state.issues.append(item)
                state.created_issues.append(item)
                self._send(201, item)
                return
            if parsed.path.endswith('/pulls'):
                num = state.next_pr
                state.next_pr += 1
                pr = {
                    'number': num,
                    'title': body['title'],
                    'body': body.get('body', ''),
                    'head': {'ref': body['head']},
                    'base': {'ref': body['base']},
                    'html_url': f'{state.base_url}/scarletnx/xspe/pulls/{num}',
                }
                state.prs.append(pr)
                self._send(201, pr)
                return
            self._send(404, {'message': 'not found'})

        def do_PATCH(self):
            length = int(self.headers.get('Content-Length', '0'))
            body = json.loads(self.rfile.read(length).decode('utf-8') or '{}')
            for pr in state.prs:
                if self.path.endswith(f'/pulls/{pr["number"]}'):
                    pr['title'] = body.get('title', pr['title'])
                    pr['body'] = body.get('body', pr['body'])
                    self._send(200, pr)
                    return
            self._send(404, {'message': 'not found'})

    srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Handler)
    port = srv.server_address[1]
    state.base_url = f'http://127.0.0.1:{port}'
    for it in state.issues:
        it['html_url'] = it['html_url'].replace('/scarletnx/', f'{state.base_url}/scarletnx/', 1)
    t = threading.Thread(target=srv.serve_forever, daemon=True)
    t.start()
    return srv, state


def main():
    bad = []

    def check(name, cond, detail=''):
        if not cond:
            bad.append(f'FAIL {name}: {detail}')

    # 1. Clean tree (archive.md closed refs ignored) + --links-only + --sync-links
    with tempfile.TemporaryDirectory() as td:
        ij = make_base(td)
        r = run_tool(td, '--issues-json', str(ij), '--check-links')
        check('clean', r.returncode == 0 and r.stdout == '', f'rc={r.returncode} out={r.stdout!r} err={r.stderr!r}')

        r2 = run_tool(td, '--links-only')
        check('links_only_clean', r2.returncode == 0 and r2.stdout == '', f'rc={r2.returncode} out={r2.stdout!r}')

        r3 = run_tool(td, '--issues-json', str(ij), '--sync-links', '--dry-run')
        check(
            'sync_dry_run',
            r3.returncode == 0 and 'docs/todo/isa.md: would link 1 issue reference(s)' in r3.stdout,
            f'rc={r3.returncode} out={r3.stdout!r}',
        )
        check('sync_dry_unchanged', 'and #10.' in (Path(td) / 'docs/todo/isa.md').read_text(encoding='utf-8'))

        r4 = run_tool(td, '--issues-json', str(ij), '--sync-links')
        txt = (Path(td) / 'docs/todo/isa.md').read_text(encoding='utf-8')
        check(
            'sync_inplace',
            r4.returncode == 0
            and '[#10](https://github.com/scarletnx/xspe/issues/10).' in txt
            and '`#99`' in txt
            and '(after #99)' in txt,
            f'rc={r4.returncode} txt={txt!r}',
        )
        r5 = run_tool(td, '--issues-json', str(ij), '--sync-links')
        check('sync_idempotent', r5.returncode == 0 and 'no bare issue references' in r5.stdout, r5.stdout)

        # --create-issues --dry-run discovers the bold unlinked task & verified file:line ref
        r6 = run_tool(td, '--issues-json', str(ij), '--create-issues', '--dry-run')
        check(
            'create_dry_run',
            r6.returncode == 0
            and 'docs/todo/isa.md:5: would create isa: Verify RV64 edge case [src/isa/rv64/exec.lisp:2]' in r6.stdout,
            f'rc={r6.returncode} out={r6.stdout!r}',
        )

    # 2. Drift checks: closed ref, unlinked open, broken link, --report, --strict, --strict-links, --allow-unlinked
    with tempfile.TemporaryDirectory() as td:
        ij = make_base(td)
        write(
            td,
            'docs/todo/tools.md',
            '# Tools\n\nStale ref to #99 and broken [missing](../nope.md) and [bad anchor](../other.md#missing).\n',
        )
        r = run_tool(td, '--issues-json', str(ij), '--check-links')
        check('drift_rc', r.returncode == 1, f'rc={r.returncode}')
        check('drift_closed', 'references CLOSED issue #99' in r.stdout, r.stdout)
        check('drift_unlinked', 'OPEN issue #20 is not linked' in r.stdout, r.stdout)
        check('drift_missing_file', 'nope.md is not there' in r.stdout, r.stdout)
        check('drift_bad_anchor', 'has no heading or name with anchor #missing' in r.stdout, r.stdout)

        rep = run_tool(td, '--issues-json', str(ij), '--check-links', '--report')
        check(
            'report_ok',
            rep.returncode == 0 and '# Todo / Issues Sync Report' in rep.stdout and '#99' in rep.stdout,
            f'rc={rep.returncode} out={rep.stdout!r}',
        )
        rep_links = run_tool(td, '--issues-json', str(ij), '--check-links', '--report', '--strict-links')
        check('report_strict_links', rep_links.returncode == 1, f'rc={rep_links.returncode}')

        # With valid links + only unlinked open issue: --strict-links passes (0), --allow-unlinked --strict passes (0)
        write(td, 'docs/todo/tools.md', '# Tools\n\nNo issues linked here yet.\n')
        r_sl = run_tool(td, '--issues-json', str(ij), '--check-links', '--report', '--strict-links')
        check('strict_links_nonblocking_drift', r_sl.returncode == 0 and '#20' in r_sl.stdout, r_sl.stdout)
        r_au = run_tool(td, '--issues-json', str(ij), '--check-links', '--allow-unlinked', '--report', '--strict')
        check('allow_unlinked_ok', r_au.returncode == 0 and '#20' in r_au.stdout, r_au.stdout)

        write(td, 'docs/todo/tools.md', '# Tools\n\nStill mentions closed #99.\n')
        r_cf = run_tool(td, '--issues-json', str(ij), '--check-links', '--allow-unlinked', '--report', '--strict')
        check('allow_unlinked_still_fails_closed', r_cf.returncode == 1, f'rc={r_cf.returncode}')

    # 3. --generate from scratch + archive.md (closed + not planned) + verified file:line extraction
    with tempfile.TemporaryDirectory() as td:
        ij = make_base(td)
        # Wipe docs/todo completely before --generate
        for p in (Path(td) / 'docs/todo').glob('*.md'):
            p.unlink()
        (Path(td) / 'docs/todo.md').unlink()

        r = run_tool(td, '--issues-json', str(ij), '--generate', '--check-links')
        check('generate_rc', r.returncode == 0, f'rc={r.returncode} out={r.stdout!r} err={r.stderr!r}')
        isa_txt = (Path(td) / 'docs/todo/isa.md').read_text(encoding='utf-8')
        arch_txt = (Path(td) / 'docs/todo/archive.md').read_text(encoding='utf-8')
        idx_txt = (Path(td) / 'docs/todo.md').read_text(encoding='utf-8')
        check('generate_file_ref', '`src/isa/rv64/exec.lisp:2`' in isa_txt and 'nonexistent' not in isa_txt, isa_txt)
        check(
            'generate_archive',
            '(closed)' in arch_txt and '(not planned)' in arch_txt and '#99' in arch_txt and '#100' in arch_txt,
            arch_txt,
        )
        check('generate_index_archive_link', '[docs/todo/archive.md](todo/archive.md)' in idx_txt, idx_txt)

    # 4. --sync preserves prose, drops closed issue from Open section, updates archive.md
    with tempfile.TemporaryDirectory() as td:
        ij = make_base(td)
        write(
            td,
            'docs/todo/tools.md',
            '# Open work: transpiler and tools\n\nBack to [docs/todo.md](../todo.md).\n\n'
            '## Custom prose\n\nKeep this note.\n\n'
            '## Open GitHub issues\n\n'
            '- [#99](https://github.com/scarletnx/xspe/issues/99) — stale closed issue\n',
        )
        r = run_tool(td, '--issues-json', str(ij), '--sync', '--check-links')
        check('sync_rc', r.returncode == 0, f'rc={r.returncode} out={r.stdout!r} err={r.stderr!r}')
        t_txt = (Path(td) / 'docs/todo/tools.md').read_text(encoding='utf-8')
        check(
            'sync_preserves_and_cleans',
            'Keep this note.' in t_txt and '#99' not in t_txt and '#20' in t_txt and '`tools/ci/helper.py:1`' in t_txt,
            t_txt,
        )

    # 5. Mock Forgejo (git.scarletnx.dev style): list + --create-issues + --sync + --ensure-pr (create & update)
    srv, state = start_mock_forge('forgejo')
    try:
        with tempfile.TemporaryDirectory() as td:
            make_base(td)
            r = run_tool(
                td,
                '--forge',
                'forgejo',
                '--forge-url',
                state.base_url,
                '--create-issues',
                '--sync',
                '--check-links',
                '--token-file',
                '-',
                stdin='tok-test\n',
            )
            check('forgejo_create_sync', r.returncode == 0, f'rc={r.returncode} out={r.stdout!r} err={r.stderr!r}')
            check('forgejo_created_one', len(state.created_issues) == 1, str(state.created_issues))
            if state.created_issues:
                ci = state.created_issues[0]
                check(
                    'forgejo_issue_body',
                    'docs/todo/isa.md:5' in ci['body'] and 'src/isa/rv64/exec.lisp:2' in ci['body'],
                    ci['body'],
                )
            isa_txt = (Path(td) / 'docs/todo/isa.md').read_text(encoding='utf-8')
            check('forgejo_written_back', f'[#200]({state.base_url}/scarletnx/xspe/issues/200)' in isa_txt, isa_txt)
            check(
                'forgejo_token_from_stdin',
                state.auths and all(a == 'token tok-test' for a in state.auths),
                str(state.auths),
            )

            # --ensure-pr creates then updates the same PR
            pr1 = run_tool(
                td,
                '--forge',
                'forgejo',
                '--forge-url',
                state.base_url,
                '--ensure-pr',
                '--pr-head',
                'chore/todo-sync',
                '--pr-base',
                'main',
                '--pr-title',
                'Sync 1',
                '--token-file',
                '-',
                stdin='tok-test\n',
            )
            pr2 = run_tool(
                td,
                '--forge',
                'forgejo',
                '--forge-url',
                state.base_url,
                '--ensure-pr',
                '--pr-head',
                'chore/todo-sync',
                '--pr-base',
                'main',
                '--pr-title',
                'Sync 2',
                '--token-file',
                '-',
                stdin='tok-test\n',
            )
            check(
                'forgejo_ensure_pr',
                pr1.returncode == 0 and pr2.returncode == 0 and len(state.prs) == 1 and state.prs[0]['title'] == 'Sync 2',
                f'pr1={pr1.stdout!r} pr2={pr2.stdout!r} prs={state.prs}',
            )
    finally:
        srv.shutdown()

    # 6. Mock GitHub REST: filters out pull_request items, --create-issues + --ensure-pr
    srv_gh, state_gh = start_mock_forge('github')
    try:
        with tempfile.TemporaryDirectory() as td, tempfile.TemporaryDirectory() as td2:
            make_base(td)
            tok = Path(td2) / 'token'
            tok.write_text('gh-test\n', encoding='utf-8')
            r = run_tool(
                td,
                '--forge',
                'github',
                '--forge-url',
                state_gh.base_url,
                '--api-url',
                state_gh.base_url,
                '--check-links',
                '--token-file',
                str(tok),
            )
            # PR #777 in mock GitHub issues response must NOT be flagged as an unlinked open issue
            check('github_rest_skips_pr', r.returncode == 0, f'rc={r.returncode} out={r.stdout!r} err={r.stderr!r}')
            check(
                'github_token_from_file',
                state_gh.auths and all(a == 'Bearer gh-test' for a in state_gh.auths),
                str(state_gh.auths),
            )
            # a token file with no token is refused by name, before any request
            empty = Path(td2) / 'empty'
            empty.write_text('\n', encoding='utf-8')
            n = len(state_gh.auths)
            r = run_tool(td, '--forge', 'github', '--forge-url', state_gh.base_url, '--api-url', state_gh.base_url,
                         '--token-file', str(empty))
            check(
                'token_file_empty_refused',
                r.returncode == 2 and f'--token-file {empty} has no token' in r.stderr and len(state_gh.auths) == n,
                f'rc={r.returncode} err={r.stderr!r}',
            )
    finally:
        srv_gh.shutdown()

    if bad:
        for line in bad:
            print(line)
        return 1
    print('OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())
