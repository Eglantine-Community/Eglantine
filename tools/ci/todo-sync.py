#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""todo-sync.py: bidirectional sync and audit between docs/todo/ and GitHub or Forgejo issues.

    tools/ci/todo-sync.py [--root DIR] [--repo OWNER/NAME]
                          [--forge auto|github|forgejo] [--forge-url URL] [--token-file FILE]
                          [--issues-json FILE | --links-only]
                          [--check-links] [--report] [--strict | --strict-links]
                          [--allow-unlinked]
                          [--sync-links] [--sync] [--generate]
                          [--create-issues] [--dry-run]
                          [--ensure-pr --pr-head BRANCH --pr-base BRANCH --pr-title TITLE]

Supports both GitHub (gh CLI or REST API) and Forgejo/Gitea (e.g. https://git.scarletnx.dev,
via /api/v1/repos/{owner}/{repo}/issues using stdlib urllib.request only). The forge is --forge-url's,
else the git origin remote's host; the REST token is --token-file's first line ('-': standard input),
else none (the forge's anonymous limits).

Modes:
- Default check: reports closed issues still referenced in active docs/todo/<area>.md and open
  issues not linked from docs/todo/<area>.md (docs/todo/archive.md is excluded from active checks).
- --check-links / --links-only: checks relative links and #anchor / #L<n> targets across docs/
  and README.md.
- --report: prints a Markdown drift summary (exits 0 unless --strict or --strict-links trips).
- --sync-links: formats bare #NNN references for known issues into Markdown links.
- --sync: non-destructively updates each area's ## Open GitHub issues section (adding unlinked
  open issues with verified in-tree file[:line] refs, dropping closed ones), links bare #NNN
  references, rebuilds docs/todo/archive.md (1-line summary per closed/not-planned issue), and
  ensures docs/todo.md links archive.md.
- --generate: rebuilds docs/todo/{isa,isel,gpu,host,sys,tools}.md, docs/todo/archive.md, and
  docs/todo.md from scratch from the forge's issues.
- --create-issues: finds bold task items in active docs/todo/<area>.md without an #NNN link,
  creates issues on the configured forge with in-tree file[:line] refs, and writes [#NNN](url)
  back into the item (use --dry-run to preview without creating issues or modifying files).
- --ensure-pr: creates or updates a pull request on GitHub or Forgejo for an auto-sync branch.

Exit 0 when clean; 1 when drift or broken links fail the requested mode; 2 on CLI/API error.
"""

import argparse
import bisect
import json
import os
import re
import shutil
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from urllib.parse import unquote

sys.dont_write_bytecode = True  # the source tree stays as it is

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_REPO = 'scarletnx/xspe'
DEFAULT_FORGE_URL = 'https://github.com'
DEFAULT_LIMIT = 1000

AREAS = (
    ('isa', 'ISAs', 'Open work: ISAs'),
    ('isel', 'Instruction selection & recompilers', 'Open work: instruction selection and recompilers'),
    ('gpu', 'GPUs, shaders & presentation', 'Open work: GPUs, shaders and presentation'),
    ('host', 'Host platforms, input, media & Android', 'Open work: host platforms, command ISAs, input, media and Android'),
    ('sys', 'Machines & system HLE/LLE', 'Open work: machines and system HLE/LLE'),
    ('tools', 'Transpiler & tools', 'Open work: transpiler and tools'),
)
AREA_NAMES = tuple(a[0] for a in AREAS)
AREA_TITLE = {a[0]: a[2] for a in AREAS}
AREA_LABEL = {a[0]: a[1] for a in AREAS}

FENCE = re.compile(r'^\s*(```|~~~)')
HEADING = re.compile(r'^(#{1,6})\s+(.*?)\s*#*\s*$')
CODE_SPAN = re.compile(r'(`+)(.+?)\1')
REFERENCE = re.compile(
    r'^ {0,3}\[[^\]]+\]:[ \t]*(<[^>]*>|\S+)[ \t]*(?:"[^"]*"|\'[^\']*\'|\([^)]*\))?[ \t]*$',
    re.M,
)
HTML_LINK = re.compile(r'\b(?:src|href)\s*=\s*"([^"]*)"')
HTML_ANCHOR = re.compile(r'<a\s[^>]*\bname\s*=\s*"([^"]+)"|\bid\s*=\s*"([^"]+)"')
SCHEME = re.compile(r'^[A-Za-z][A-Za-z0-9+.-]*:')
LINE_ANCHOR = re.compile(r'^L(\d+)(?:-L(\d+))?$')

# Issue reference in prose: #NNN not preceded by an identifier, path, anchor or entity char.
ISSUE_REF = re.compile(r'(?<![A-Za-z0-9_/#&-])#([1-9][0-9]*)\b')
# Canonical tracked-issue bullet: "- [#NNN](url) — <copied title>"
TRACKED_LINE = re.compile(r'^\s*[-*]\s+(?:\[#([1-9][0-9]*)\]\([^)]*\)|#([1-9][0-9]*))\s+[—–-]\s+')
LINKED_ISSUE = re.compile(r'\[#([1-9][0-9]*)\]\([^)]*\)')
# Bold task item in active todo prose (e.g. "1. **Task title.** ..." or "- **Task title:** ...")
TASK_ITEM_START = re.compile(r'^(\s*(?:\d+\.|[-*])\s+)\*\*([^*]+)\*\*(.*)$')
# In-tree file or file:line reference candidate
FILE_REF_CANDIDATE = re.compile(
    r'(?<![A-Za-z0-9_./:-])'
    r'((?:src|docs|tools|tests|cmake|\.github|\.claude)/[A-Za-z0-9_./+-]+|README\.md|CMakeLists\.txt)'
    r'(?::(\d+))?'
    r'(?![A-Za-z0-9_/+-])'
)


# ---- Markdown helpers ----
def prose_lines(text):
    """Lines of text with fenced code blocks and inline code spans blanked."""
    out, fenced = [], False
    for line in text.split('\n'):
        if FENCE.match(line):
            fenced = not fenced
            out.append('')
            continue
        out.append('' if fenced else CODE_SPAN.sub(lambda m: ' ' * len(m.group(0)), line))
    return out


def headings(text):
    """(line index, level, heading text) for each heading outside fenced code."""
    out, fenced = [], False
    for i, line in enumerate(text.split('\n')):
        if FENCE.match(line):
            fenced = not fenced
            continue
        m = None if fenced else HEADING.match(line)
        if m:
            out.append((i, len(m.group(1)), m.group(2)))
    return out


def slug(text, seen):
    """GitHub heading anchor slug."""
    text = re.sub(r'!?\[([^\]]*)\]\([^)]*\)', r'\1', text)
    text = re.sub(r'<[^>]+>', '', text)
    text = re.sub(r'[`*]', '', text)
    text = re.sub(r'(?<![A-Za-z0-9])_+|_+(?![A-Za-z0-9])', '', text)
    base = re.sub(r'[^\w\- ]', '', text.lower()).replace(' ', '-')
    n = seen.get(base, 0)
    seen[base] = n + 1
    return base if n == 0 else f'{base}-{n}'


def anchors(text):
    """Every heading and HTML anchor in a Markdown document."""
    seen, out = {}, set()
    for _, _, name in headings(text):
        out.add(slug(name, seen))
    for line in prose_lines(text):
        for m in HTML_ANCHOR.finditer(line):
            out.add(m.group(1) or m.group(2))
    return out


def md_links(text):
    """(1-based line number, target) for every Markdown and HTML link outside code."""
    lines = prose_lines(text)
    prose = '\n'.join(lines)
    starts = [0]
    for line in lines[:-1]:
        starts.append(starts[-1] + len(line) + 1)

    def number(offset):
        return bisect.bisect_right(starts, offset)

    out = []
    for m in re.finditer(r'\]\(', prose):
        i, depth = m.end(), 1
        while i < len(prose) and depth:
            depth += {'(': 1, ')': -1}.get(prose[i], 0)
            i += 1
        inner = prose[m.end() : i - 1].strip()
        if inner.startswith('<'):
            target = inner[1 : inner.find('>')] if '>' in inner else inner[1:]
        else:
            target = inner.split()[0] if inner.split() else ''
        out.append((number(m.start()), target))
    for m in REFERENCE.finditer(prose):
        out.append((number(m.start()), m.group(1).strip('<>')))
    for m in HTML_LINK.finditer(prose):
        out.append((number(m.start()), m.group(1)))
    return sorted(out)


def check_docs_links(root):
    """Check relative links and anchors in README.md and all docs/**/*.md."""
    docs = []
    readme = root / 'README.md'
    if readme.is_file():
        docs.append(readme)
    docs_dir = root / 'docs'
    if docs_dir.is_dir():
        docs += sorted((p for p in docs_dir.rglob('*.md') if p.is_file()), key=lambda p: p.parts)

    texts = {}

    def text_of(path):
        if path not in texts:
            texts[path] = path.read_text(encoding='utf-8', errors='replace')
        return texts[path]

    failures = []
    root_res = root.resolve()
    for doc in docs:
        rel = doc.relative_to(root).as_posix()
        for line, target in md_links(text_of(doc)):
            if not target or SCHEME.match(target) or target.startswith('//'):
                continue
            path, _, anchor = target.partition('#')
            path = unquote(path.split('?')[0])
            if path:
                dest = (root / path.lstrip('/')) if path.startswith('/') else (doc.parent / path)
                try:
                    dest.resolve().relative_to(root_res)
                except ValueError:
                    failures.append(f'{rel}:{line}: {target}: outside the checkout')
                    continue
                if not dest.exists():
                    failures.append(f'{rel}:{line}: {target}: {path} is not there')
                    continue
            else:
                dest = doc
            if not anchor:
                continue
            if dest.is_dir():
                failures.append(f'{rel}:{line}: {target}: #{anchor} on a folder, which has no anchors')
            elif dest.suffix.lower() == '.md':
                if anchor not in anchors(text_of(dest)):
                    where = 'this document' if dest == doc else dest.resolve().relative_to(root_res).as_posix()
                    failures.append(f'{rel}:{line}: {target}: {where} has no heading or name with anchor #{anchor}')
            else:
                m = LINE_ANCHOR.match(anchor)
                if not m:
                    failures.append(f'{rel}:{line}: {target}: #{anchor} on a non-Markdown file takes #L<n> alone')
                    continue
                count = len(text_of(dest).splitlines())
                last = int(m.group(2) or m.group(1))
                if last > count:
                    failures.append(f'{rel}:{line}: {target}: line {last} is past end of {path} ({count} lines)')
    return failures


def extract_file_refs(root, text, max_refs=4):
    """Extract verified in-tree file and file:line references from prose or issue body."""
    if not text:
        return []
    seen = []
    seen_set = set()
    line_counts = {}
    for m in FILE_REF_CANDIDATE.finditer(text):
        raw_path = m.group(1).rstrip('.,;:)')
        line_str = m.group(2)
        p = root / raw_path
        if not p.exists():
            continue
        if line_str and p.is_file():
            if raw_path not in line_counts:
                try:
                    line_counts[raw_path] = len(p.read_text(encoding='utf-8', errors='replace').splitlines())
                except OSError:
                    line_counts[raw_path] = 0
            line_no = int(line_str)
            ref = f'{raw_path}:{line_no}' if 1 <= line_no <= line_counts[raw_path] else raw_path
        else:
            ref = raw_path
        if ref not in seen_set:
            seen_set.add(ref)
            seen.append(ref)
            if len(seen) >= max_refs:
                break
    return seen


# ---- Forge resolution and API client (GitHub + Forgejo) ----
def detect_forge_url(root, explicit_url=None):
    """Determine forge base URL from the --forge-url flag or the git origin remote."""
    if explicit_url:
        return explicit_url.rstrip('/')
    try:
        r = subprocess.run(
            ['git', '-C', str(root), 'remote', 'get-url', 'origin'],
            capture_output=True,
            text=True,
            timeout=5,
        )
        if r.returncode == 0:
            url = r.stdout.strip()
            if url.startswith(('http://', 'https://')):
                parsed = urllib.parse.urlparse(url)
                if parsed.scheme and parsed.netloc:
                    return f'{parsed.scheme}://{parsed.netloc}'
            m = re.match(r'^[^@]+@([^:]+):', url)
            if m:
                return f'https://{m.group(1)}'
    except (OSError, subprocess.TimeoutExpired):
        pass
    return DEFAULT_FORGE_URL


def resolve_forge(forge_arg, forge_url):
    """Resolve 'auto' into 'github' or 'forgejo' from the forge URL host."""
    if forge_arg in ('github', 'forgejo'):
        return forge_arg
    host = urllib.parse.urlparse(forge_url).hostname or ''
    if host == 'github.com' or host.endswith('.github.com'):
        return 'github'
    return 'forgejo'


FORGE_TOKEN = ''  # --token-file's token; '' for none


def forge_token():
    """The REST token --token-file gave ('' for none: the forge's anonymous limits)."""
    return FORGE_TOKEN


def read_token_file(path):
    """The first line of PATH ('-': standard input), stripped; raises ValueError naming PATH when it has none."""
    if path == '-':
        line = sys.stdin.readline()
    else:
        with open(path, encoding='utf-8') as f:
            line = f.readline()
    if not line.strip():
        raise ValueError(f'--token-file {path} has no token on its first line')
    return line.strip()


def api_request(url, method='GET', token='', payload=None, forge='forgejo'):
    """Minimal stdlib JSON HTTP client for GitHub and Forgejo REST APIs."""
    headers = {
        'Accept': 'application/vnd.github+json' if forge == 'github' else 'application/json',
        'User-Agent': 'xspe-todo-sync/1.0',
    }
    if token:
        scheme = 'Bearer' if forge == 'github' else 'token'
        headers['Authorization'] = f'{scheme} {token}'
    data = None
    if payload is not None:
        data = json.dumps(payload).encode('utf-8')
        headers['Content-Type'] = 'application/json'
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            raw = resp.read().decode('utf-8', errors='replace')
            return json.loads(raw) if raw.strip() else {}
    except urllib.error.HTTPError as exc:
        body = exc.read().decode('utf-8', errors='replace')[:400]
        raise RuntimeError(f'HTTP {exc.code} on {method} {url}: {body}') from exc
    except (urllib.error.URLError, json.JSONDecodeError, OSError) as exc:
        raise RuntimeError(f'request failed on {method} {url}: {exc}') from exc


def normalize_issue(item, repo, forge_url):
    """Normalize a GitHub (gh or REST) or Forgejo issue JSON object."""
    num = int(item['number'])
    state = str(item.get('state', '')).upper()
    reason = str(item.get('stateReason') or item.get('state_reason') or '').upper()
    labels = [
        lbl['name'] if isinstance(lbl, dict) else str(lbl)
        for lbl in (item.get('labels') or [])
    ]
    if not reason and any(l.lower() in ('wontfix', 'not planned', 'not-planned', 'invalid') for l in labels):
        reason = 'NOT_PLANNED'
    url = str(item.get('url') or item.get('html_url') or f'{forge_url}/{repo}/issues/{num}')
    # GitHub REST returns api.github.com in 'url' and web URL in 'html_url'
    if item.get('html_url'):
        url = str(item['html_url'])
    return {
        'number': num,
        'title': str(item.get('title', '')).strip(),
        'state': state,
        'state_reason': reason,
        'url': url,
        'labels': labels,
        'body': str(item.get('body') or ''),
    }


def load_issues(repo, issues_json, limit, forge='github', forge_url=DEFAULT_FORGE_URL, api_url=None):
    """Load issues as dict[int, dict] from JSON snapshot, gh CLI, GitHub REST, or Forgejo REST."""
    if issues_json is not None:
        try:
            raw_list = json.loads(Path(issues_json).read_text(encoding='utf-8'))
        except (OSError, json.JSONDecodeError) as exc:
            raise RuntimeError(f'cannot read {issues_json}: {exc}') from exc
    elif forge == 'github' and not api_url and shutil.which('gh'):
        cmd = [
            'gh',
            'issue',
            'list',
            '--repo',
            repo,
            '--state',
            'all',
            '--limit',
            str(limit),
            '--json',
            'number,title,state,stateReason,labels,url,body',
        ]
        try:
            res = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
        except (OSError, subprocess.TimeoutExpired) as exc:
            raise RuntimeError(f'gh failed: {exc}') from exc
        if res.returncode != 0:
            err = (res.stderr or res.stdout).strip()
            raise RuntimeError(f'gh issue list exited {res.returncode}: {err}')
        try:
            raw_list = json.loads(res.stdout)
        except json.JSONDecodeError as exc:
            raise RuntimeError(f'gh returned invalid JSON: {exc}') from exc
    elif forge == 'github':
        base = (api_url or 'https://api.github.com').rstrip('/')
        tok = forge_token()
        raw_list = []
        page = 1
        per_page = min(100, max(1, limit))
        while len(raw_list) < limit:
            url = f'{base}/repos/{repo}/issues?state=all&per_page={per_page}&page={page}'
            batch = api_request(url, token=tok, forge='github')
            if not isinstance(batch, list) or not batch:
                break
            raw_list.extend(item for item in batch if 'pull_request' not in item)
            if len(batch) < per_page:
                break
            page += 1
    else:
        base = (api_url or f'{forge_url}/api/v1').rstrip('/')
        tok = forge_token()
        raw_list = []
        page = 1
        per_page = min(50, max(1, limit))
        while len(raw_list) < limit:
            url = f'{base}/repos/{repo}/issues?state=all&type=issues&limit={per_page}&page={page}'
            batch = api_request(url, token=tok, forge='forgejo')
            if not isinstance(batch, list) or not batch:
                break
            raw_list.extend(item for item in batch if not item.get('pull_request'))
            if len(batch) < per_page:
                break
            page += 1

    if not isinstance(raw_list, list):
        raise RuntimeError('issues payload must be a list of issue objects')
    issues = {}
    for item in raw_list:
        if 'pull_request' in item and item['pull_request']:
            continue
        norm = normalize_issue(item, repo, forge_url)
        issues[norm['number']] = norm
    return issues


def create_forge_issue(repo, title, body, forge='github', forge_url=DEFAULT_FORGE_URL, api_url=None):
    """Create a new issue on GitHub or Forgejo and return normalized issue dict."""
    if forge == 'github' and not api_url and shutil.which('gh'):
        cmd = ['gh', 'issue', 'create', '--repo', repo, '--title', title, '--body', body]
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
        if res.returncode != 0:
            raise RuntimeError(f'gh issue create failed ({res.returncode}): {(res.stderr or res.stdout).strip()}')
        url = res.stdout.strip().splitlines()[-1].strip()
        m = re.search(r'/issues/(\d+)$', url)
        if not m:
            raise RuntimeError(f'cannot parse issue number from gh output: {url!r}')
        return {
            'number': int(m.group(1)),
            'title': title,
            'state': 'OPEN',
            'state_reason': '',
            'url': url,
            'labels': [],
            'body': body,
        }
    if forge == 'github':
        base = (api_url or 'https://api.github.com').rstrip('/')
        tok = forge_token()
        created = api_request(
            f'{base}/repos/{repo}/issues',
            method='POST',
            token=tok,
            payload={'title': title, 'body': body},
            forge='github',
        )
        return normalize_issue(created, repo, forge_url)

    base = (api_url or f'{forge_url}/api/v1').rstrip('/')
    tok = forge_token()
    created = api_request(
        f'{base}/repos/{repo}/issues',
        method='POST',
        token=tok,
        payload={'title': title, 'body': body},
        forge='forgejo',
    )
    return normalize_issue(created, repo, forge_url)


def ensure_forge_pr(repo, head, base_branch, title, body, forge='github', forge_url=DEFAULT_FORGE_URL, api_url=None):
    """Create or update an open pull request from head -> base_branch on GitHub or Forgejo."""
    owner = repo.split('/', 1)[0]
    if forge == 'github' and not api_url and shutil.which('gh'):
        existing = subprocess.run(
            ['gh', 'pr', 'list', '--repo', repo, '--head', head, '--base', base_branch, '--state', 'open', '--json', 'number,url'],
            capture_output=True,
            text=True,
            timeout=60,
        )
        if existing.returncode == 0:
            prs = json.loads(existing.stdout or '[]')
            if prs:
                num = str(prs[0]['number'])
                upd = subprocess.run(
                    ['gh', 'pr', 'edit', num, '--repo', repo, '--title', title, '--body', body],
                    capture_output=True,
                    text=True,
                    timeout=60,
                )
                if upd.returncode != 0:
                    raise RuntimeError(f'gh pr edit failed: {(upd.stderr or upd.stdout).strip()}')
                return prs[0]['url']
        cr = subprocess.run(
            ['gh', 'pr', 'create', '--repo', repo, '--head', head, '--base', base_branch, '--title', title, '--body', body],
            capture_output=True,
            text=True,
            timeout=60,
        )
        if cr.returncode != 0:
            raise RuntimeError(f'gh pr create failed: {(cr.stderr or cr.stdout).strip()}')
        return cr.stdout.strip().splitlines()[-1].strip()

    if forge == 'github':
        base = (api_url or 'https://api.github.com').rstrip('/')
        tok = forge_token()
        q = urllib.parse.urlencode({'state': 'open', 'head': f'{owner}:{head}', 'base': base_branch})
        prs = api_request(f'{base}/repos/{repo}/pulls?{q}', token=tok, forge='github')
        if isinstance(prs, list) and prs:
            num = prs[0]['number']
            upd = api_request(
                f'{base}/repos/{repo}/pulls/{num}',
                method='PATCH',
                token=tok,
                payload={'title': title, 'body': body},
                forge='github',
            )
            return str(upd.get('html_url') or prs[0].get('html_url') or f'{forge_url}/{repo}/pull/{num}')
        cr = api_request(
            f'{base}/repos/{repo}/pulls',
            method='POST',
            token=tok,
            payload={'title': title, 'head': head, 'base': base_branch, 'body': body},
            forge='github',
        )
        return str(cr.get('html_url') or f'{forge_url}/{repo}/pull/{cr["number"]}')

    base = (api_url or f'{forge_url}/api/v1').rstrip('/')
    tok = forge_token()
    prs = api_request(f'{base}/repos/{repo}/pulls?state=open&limit=50', token=tok, forge='forgejo')
    if isinstance(prs, list):
        for pr in prs:
            h_ref = (pr.get('head') or {}).get('ref')
            b_ref = (pr.get('base') or {}).get('ref')
            if h_ref == head and b_ref == base_branch:
                num = pr['number']
                upd = api_request(
                    f'{base}/repos/{repo}/pulls/{num}',
                    method='PATCH',
                    token=tok,
                    payload={'title': title, 'body': body},
                    forge='forgejo',
                )
                return str(upd.get('html_url') or pr.get('html_url') or f'{forge_url}/{repo}/pulls/{num}')
    cr = api_request(
        f'{base}/repos/{repo}/pulls',
        method='POST',
        token=tok,
        payload={'title': title, 'head': head, 'base': base_branch, 'body': body},
        forge='forgejo',
    )
    return str(cr.get('html_url') or f'{forge_url}/{repo}/pulls/{cr["number"]}')


# ---- Todo parsing, classification, archive and generation ----
def todo_files(root, include_archive=False):
    """Active todo files: docs/todo.md and docs/todo/*.md (excluding archive.md by default)."""
    out = []
    index = root / 'docs' / 'todo.md'
    if index.is_file():
        out.append(index)
    todo_dir = root / 'docs' / 'todo'
    if todo_dir.is_dir():
        for p in sorted((x for x in todo_dir.glob('*.md') if x.is_file()), key=lambda x: x.name):
            if p.name == 'archive.md' and not include_archive:
                continue
            out.append(p)
    return out


def parse_todo_refs(root):
    """Return list of (rel_path, line_no, issue_num, snippet) across active docs/todo files."""
    refs = []
    for doc in todo_files(root, include_archive=False):
        rel = doc.relative_to(root).as_posix()
        raw_lines = doc.read_text(encoding='utf-8').split('\n')
        clean_lines = prose_lines('\n'.join(raw_lines))
        for idx, (raw, clean) in enumerate(zip(raw_lines, clean_lines), 1):
            if not clean.strip():
                continue
            tm = TRACKED_LINE.match(clean)
            if tm:
                num = int(tm.group(1) or tm.group(2))
                refs.append((rel, idx, num, raw.strip()))
                continue
            for m in ISSUE_REF.finditer(clean):
                refs.append((rel, idx, int(m.group(1)), raw.strip()))
    return refs


def classify_issue(issue):
    """Route an issue into one of the six docs/todo/<area>.md files."""
    labels = {l.lower() for l in issue.get('labels', [])}
    for area in AREA_NAMES:
        if area in labels or f'area:{area}' in labels:
            return area

    t = issue.get('title', '').lower()
    if any(k in t for k in ('isel', 'rec:', 'rec/', 'a32x86', 'spu, x86', 'rvSDG'.lower(), 'superoptimization', 'static ir')):
        return 'isel'
    if any(k in t for k in ('isa/', 'x86_enc', 'x86_semall', 'ppc:', 'sdmgen')):
        return 'isa'
    if any(
        k in t
        for k in (
            'gpu/', 'mtl', 'metal', 'wgpu', 'wgsl', 'adreno', 'rdna', 'i915', 'vk:',
            'vk_ops', 'vkcost', 'present', 'rsx:', 'ps4 gpu', 'gpu model', 'gpu goldens',
            'ps2 gs', 'gsvk', 'cost: port rx',
        )
    ):
        return 'gpu'
    if any(
        k in t
        for k in (
            'ctil', 'xcc', 'cbcaot', 'tools/', 'docs_check', 'docs/', 'claude_ste100',
            'kit_help_docs', 'cmake:', 'lower_sched', 'rec_spuenc',
        )
    ):
        return 'tools'
    if any(
        k in t
        for k in (
            'platform/', 'run:', 'bare metal', 'host', 'cost: cpu', 'dynamic generic target',
            'formal holes', 'hid_', 'isel_hostisa', 'non-x86 hosts', 'ia-32 host',
        )
    ):
        return 'host'
    return 'sys'


def format_open_issue_line(root, issue):
    """Format one open issue bullet with optional verified in-tree file[:line] refs."""
    n = issue['number']
    url = issue['url']
    title = issue['title']
    refs = extract_file_refs(root, f"{title}\n{issue.get('body', '')}", max_refs=3)
    if refs:
        suffix = ' (' + ', '.join(f'`{r}`' for r in refs) + ')'
    else:
        suffix = ''
    return f'- [#{n}]({url}) — {title}{suffix}'


def format_archive_line(issue):
    """Format a compact 1-line archive entry for a closed/not-planned issue."""
    n = issue['number']
    url = issue['url']
    title = issue['title']
    status = 'not planned' if issue.get('state_reason') == 'NOT_PLANNED' else 'closed'
    return f'- [#{n}]({url}) — {title} ({status})'


def render_archive(issues):
    """Render docs/todo/archive.md with 1-line summaries of closed/not-planned issues."""
    closed = sorted(
        (i for i in issues.values() if i['state'] == 'CLOSED'),
        key=lambda x: x['number'],
        reverse=True,
    )
    lines = [
        '<!-- SPDX-License-Identifier: GPL-3.0-or-later -->',
        '# Archived work (closed and not-planned issues)',
        '',
        'Back to [docs/todo.md](../todo.md).',
        '',
        'Compact one-line record of closed and not-planned issues kept separate from the active area files.',
        '',
    ]
    if closed:
        for item in closed:
            lines.append(format_archive_line(item))
    else:
        lines.append('None.')
    return '\n'.join(lines) + '\n'


def render_index(root):
    """Render docs/todo.md index linking all present area files and archive.md."""
    todo_dir = root / 'docs' / 'todo'
    lines = [
        '<!-- SPDX-License-Identifier: GPL-3.0-or-later -->',
        '# Open work and open decisions',
        '',
        'Items that are known and not done yet, each with what to do and why, split by area. When an item is done,',
        'remove it from its area file and say so in the commit that does it. `tools/ci/todo-sync.py` cross-checks',
        'and syncs these pages against GitHub or Forgejo (`git.scarletnx.dev`) issues and local links.',
        '',
        '| Area | File | Sections covered |',
        '|---|---|---|',
    ]
    for area, label, _ in AREAS:
        p = todo_dir / f'{area}.md'
        sections = []
        if p.is_file():
            seen = {}
            for _, level, name in headings(p.read_text(encoding='utf-8')):
                a = slug(name, seen)
                if level == 2 and name.strip().lower() != 'open github issues':
                    sections.append(f'[{name}](todo/{area}.md#{a})')
        sections.append(f'open {area} issues')
        lines.append(f'| {label} | [docs/todo/{area}.md](todo/{area}.md) | {", ".join(sections)} |')
    if (todo_dir / 'archive.md').is_file():
        lines.append(
            '| Archive | [docs/todo/archive.md](todo/archive.md) | Closed and not-planned issues (one-line summaries) |'
        )
    return '\n'.join(lines) + '\n'


def generate_todo_tree(root, issues, dry_run=False):
    """Rebuild docs/todo/{isa,isel,gpu,host,sys,tools}.md, archive.md, and docs/todo.md from scratch."""
    buckets = {a: [] for a in AREA_NAMES}
    for issue in sorted((i for i in issues.values() if i['state'] == 'OPEN'), key=lambda x: x['number']):
        buckets[classify_issue(issue)].append(issue)

    written = []
    todo_dir = root / 'docs' / 'todo'
    if not dry_run:
        todo_dir.mkdir(parents=True, exist_ok=True)

    for area in AREA_NAMES:
        lines = [
            '<!-- SPDX-License-Identifier: GPL-3.0-or-later -->',
            f'# {AREA_TITLE[area]}',
            '',
            'Back to [docs/todo.md](../todo.md).',
            '',
            '## Open GitHub issues',
            '',
        ]
        if buckets[area]:
            for item in buckets[area]:
                lines.append(format_open_issue_line(root, item))
        else:
            lines.append('None.')
        content = '\n'.join(lines) + '\n'
        p = todo_dir / f'{area}.md'
        written.append(f'docs/todo/{area}.md')
        if not dry_run:
            p.write_text(content, encoding='utf-8')

    archive_text = render_archive(issues)
    written.append('docs/todo/archive.md')
    if not dry_run:
        (todo_dir / 'archive.md').write_text(archive_text, encoding='utf-8')

    index_text = render_index(root) if not dry_run else ''
    written.append('docs/todo.md')
    if not dry_run:
        (root / 'docs' / 'todo.md').write_text(index_text, encoding='utf-8')
    return written


def sync_issue_links(root, issues, repo, forge_url=DEFAULT_FORGE_URL, dry_run=False):
    """Convert bare #NNN refs for known issues in active docs/todo*.md to Markdown links."""
    changed = []
    for doc in todo_files(root, include_archive=False):
        rel = doc.relative_to(root).as_posix()
        raw_text = doc.read_text(encoding='utf-8')
        lines = raw_text.split('\n')
        out_lines = []
        fenced = False
        file_updates = 0

        for line in lines:
            if FENCE.match(line):
                fenced = not fenced
                out_lines.append(line)
                continue
            if fenced:
                out_lines.append(line)
                continue

            prefix = line
            suffix = ''
            tm = TRACKED_LINE.match(line)
            if tm:
                prefix = line[: tm.end()]
                suffix = line[tm.end() :]

            protected = []

            def stash(m):
                protected.append(m.group(0))
                return f'\x00PROT{len(protected) - 1}\x00'

            work = CODE_SPAN.sub(stash, prefix)
            work = LINKED_ISSUE.sub(stash, work)

            def replace_ref(m):
                nonlocal file_updates
                num = int(m.group(1))
                if num not in issues:
                    return m.group(0)
                file_updates += 1
                url = issues[num].get('url') or f'{forge_url}/{repo}/issues/{num}'
                return f'[#{num}]({url})'

            work = ISSUE_REF.sub(replace_ref, work)
            work = re.sub(r'\x00PROT(\d+)\x00', lambda m: protected[int(m.group(1))], work)
            out_lines.append(work + suffix)

        if file_updates:
            changed.append((rel, file_updates))
            if not dry_run:
                doc.write_text('\n'.join(out_lines), encoding='utf-8')
    return changed


def sync_todo_tree(root, issues, repo, forge_url=DEFAULT_FORGE_URL, dry_run=False):
    """Non-destructively sync open issue sections, archive.md, links and docs/todo.md index."""
    todo_dir = root / 'docs' / 'todo'
    if not dry_run:
        todo_dir.mkdir(parents=True, exist_ok=True)

    # Preserve each existing open issue's current area file so manual routing stays stable.
    existing_area = {}
    section_re = re.compile(r'(?m)^## Open GitHub issues\s*$')
    for area in AREA_NAMES:
        p = todo_dir / f'{area}.md'
        if not p.is_file():
            continue
        text = p.read_text(encoding='utf-8')
        m = section_re.search(text)
        if not m:
            continue
        for line in text[m.end() :].splitlines():
            tm = TRACKED_LINE.match(line)
            if tm:
                n = int(tm.group(1) or tm.group(2))
                existing_area.setdefault(n, area)

    buckets = {a: [] for a in AREA_NAMES}
    for n, issue in sorted(issues.items()):
        if issue['state'] != 'OPEN':
            continue
        area = existing_area.get(n) or classify_issue(issue)
        buckets[area].append(issue)

    updated = []
    for area in AREA_NAMES:
        p = todo_dir / f'{area}.md'
        if p.is_file():
            text = p.read_text(encoding='utf-8')
            m = section_re.search(text)
            head = text[: m.start()].rstrip() if m else text.rstrip()
        else:
            head = f'<!-- SPDX-License-Identifier: GPL-3.0-or-later -->\n# {AREA_TITLE[area]}\n\nBack to [docs/todo.md](../todo.md).'
        issue_lines = ['## Open GitHub issues', '']
        if buckets[area]:
            issue_lines += [format_open_issue_line(root, i) for i in buckets[area]]
        else:
            issue_lines.append('None.')
        new_text = head + '\n\n' + '\n'.join(issue_lines) + '\n'
        if not p.is_file() or p.read_text(encoding='utf-8') != new_text:
            updated.append(f'docs/todo/{area}.md')
            if not dry_run:
                p.write_text(new_text, encoding='utf-8')

    archive_path = todo_dir / 'archive.md'
    archive_text = render_archive(issues)
    if not archive_path.is_file() or archive_path.read_text(encoding='utf-8') != archive_text:
        updated.append('docs/todo/archive.md')
        if not dry_run:
            archive_path.write_text(archive_text, encoding='utf-8')

    if not dry_run:
        link_updates = sync_issue_links(root, issues, repo, forge_url=forge_url, dry_run=False)
        for rel, _ in link_updates:
            if rel not in updated:
                updated.append(rel)
        index_path = root / 'docs' / 'todo.md'
        index_text = render_index(root)
        if not index_path.is_file() or index_path.read_text(encoding='utf-8') != index_text:
            updated.append('docs/todo.md')
            index_path.write_text(index_text, encoding='utf-8')

    return updated


def find_unlinked_tasks(root):
    """Find bold task items in active docs/todo/<area>.md that have no #NNN issue reference."""
    tasks = []
    todo_dir = root / 'docs' / 'todo'
    if not todo_dir.is_dir():
        return tasks

    for area in AREA_NAMES:
        p = todo_dir / f'{area}.md'
        if not p.is_file():
            continue
        lines = p.read_text(encoding='utf-8').split('\n')
        fenced = False
        in_open_issues = False
        i = 0
        while i < len(lines):
            line = lines[i]
            if FENCE.match(line):
                fenced = not fenced
                i += 1
                continue
            if fenced:
                i += 1
                continue
            hm = HEADING.match(line)
            if hm:
                in_open_issues = hm.group(2).strip().lower() == 'open github issues'
                i += 1
                continue
            if in_open_issues:
                i += 1
                continue
            m = TASK_ITEM_START.match(line)
            if not m:
                i += 1
                continue
            start_idx = i
            j = i + 1
            while j < len(lines):
                nxt = lines[j]
                if not nxt.strip():
                    break
                if HEADING.match(nxt) or TASK_ITEM_START.match(nxt) or FENCE.match(nxt):
                    break
                if re.match(r'^\s*(?:\d+\.|[-*])\s+', nxt) and len(nxt) - len(nxt.lstrip()) <= len(line) - len(line.lstrip()):
                    break
                j += 1
            block = '\n'.join(lines[start_idx:j])
            clean_block = '\n'.join(prose_lines(block))
            if not ISSUE_REF.search(clean_block):
                raw_title = m.group(2).strip().rstrip('.:')
                refs = extract_file_refs(root, block, max_refs=6)
                tasks.append(
                    {
                        'area': area,
                        'path': p,
                        'rel': p.relative_to(root).as_posix(),
                        'line': start_idx + 1,
                        'title': f'{area}: {raw_title}',
                        'raw_title': m.group(2),
                        'block': block,
                        'refs': refs,
                    }
                )
            i = j
    return tasks


def create_missing_issues(root, issues, repo, forge='github', forge_url=DEFAULT_FORGE_URL, api_url=None, dry_run=False):
    """Create forge issues for unlinked bold task items and annotate them with [#NNN](url)."""
    tasks = find_unlinked_tasks(root)
    created = []
    edits_by_file = {}

    for task in tasks:
        body_lines = [
            f'Tracked from `{task["rel"]}:{task["line"]}`.',
            '',
            task['block'],
        ]
        if task['refs']:
            body_lines += ['', 'Relevant files:'] + [f'- `{r}`' for r in task['refs']]
        body = '\n'.join(body_lines) + '\n'

        if dry_run:
            created.append({'task': task, 'issue': None})
            continue

        issue = create_forge_issue(repo, task['title'], body, forge=forge, forge_url=forge_url, api_url=api_url)
        issues[issue['number']] = issue
        created.append({'task': task, 'issue': issue})
        edits_by_file.setdefault(task['path'], []).append((task['line'], issue))

    if not dry_run:
        for path, edits in edits_by_file.items():
            lines = path.read_text(encoding='utf-8').split('\n')
            for lineno, issue in edits:
                idx = lineno - 1
                m = TASK_ITEM_START.match(lines[idx])
                if m:
                    lines[idx] = f'{m.group(1)}**{m.group(2)}** ([#{issue["number"]}]({issue["url"]})){m.group(3)}'
            path.write_text('\n'.join(lines), encoding='utf-8')
    return created


def analyse(root, issues):
    """Cross-check active todo refs against issues dict."""
    refs = parse_todo_refs(root)
    closed_refs = []
    referenced_numbers = set()
    for rel, lineno, num, snippet in refs:
        referenced_numbers.add(num)
        issue = issues.get(num)
        if issue is not None and issue['state'] == 'CLOSED':
            closed_refs.append((rel, lineno, num, issue['title'], snippet))

    unlinked_open = [
        issues[n]
        for n in sorted(issues)
        if issues[n]['state'] == 'OPEN' and n not in referenced_numbers
    ]
    return refs, closed_refs, unlinked_open


def format_report(refs, closed_refs, unlinked_open, link_failures, issues_checked=True):
    """Format a Markdown drift report."""
    out = ['# Todo / Issues Sync Report', '']
    if issues_checked:
        out.append(f'- Active todo issue references scanned: {len(refs)}')
        out.append(f'- Closed issues still referenced in active `docs/todo`: {len(closed_refs)}')
        out.append(f'- Open issues not linked in active `docs/todo`: {len(unlinked_open)}')
    if link_failures is not None:
        out.append(f'- Broken local links in `docs/` and `README.md`: {len(link_failures)}')

    if issues_checked:
        out += ['', '## Closed issues referenced in active docs/todo', '']
        if closed_refs:
            for rel, lineno, num, title, _ in closed_refs:
                out.append(f'- `{rel}:{lineno}` — #{num} ({title})')
        else:
            out.append('None.')

        out += ['', '## Open issues not linked in active docs/todo', '']
        if unlinked_open:
            for item in unlinked_open:
                out.append(f'- [#{item["number"]}]({item["url"]}) — {item["title"]}')
        else:
            out.append('None.')

    if link_failures is not None:
        out += ['', '## Broken local links', '']
        if link_failures:
            for f in link_failures:
                out.append(f'- `{f}`')
        else:
            out.append('None.')

    return '\n'.join(out) + '\n'


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--root', type=Path, default=ROOT, help="checkout root (default: this script's repo)")
    ap.add_argument('--repo', default=DEFAULT_REPO, help=f'repository owner/name (default: {DEFAULT_REPO})')
    ap.add_argument('--forge', choices=('auto', 'github', 'forgejo'), default='auto', help='issue forge (default: auto)')
    ap.add_argument('--forge-url', help='forge base URL (e.g. https://git.scarletnx.dev; default: the git origin remote\'s)')
    ap.add_argument('--token-file', help="the REST token: FILE's first line, '-' for standard input (default: none)")
    ap.add_argument('--api-url', help='explicit REST API base URL override (primarily for tests)')
    ap.add_argument('--issues-json', type=Path, help='read issues from a JSON snapshot instead of calling the forge')
    ap.add_argument('--limit', type=int, default=DEFAULT_LIMIT, help=f'issue fetch limit (default: {DEFAULT_LIMIT})')
    ap.add_argument('--check-links', action='store_true', help='check relative links and anchors in docs/ and README.md')
    ap.add_argument('--links-only', action='store_true', help='run only the local docs link check (no forge or JSON)')
    ap.add_argument('--report', action='store_true', help='print a Markdown summary report of drift')
    ap.add_argument('--sync-links', action='store_true', help='rewrite bare #NNN refs in active docs/todo*.md to URLs')
    ap.add_argument('--sync', action='store_true', help='non-destructively sync docs/todo/<area>.md, archive.md and todo.md')
    ap.add_argument('--generate', action='store_true', help='rebuild docs/todo/ and docs/todo.md from scratch from issues')
    ap.add_argument('--create-issues', action='store_true', help='create forge issues for unlinked bold task items')
    ap.add_argument('--dry-run', action='store_true', help='preview --sync-links / --sync / --generate / --create-issues')
    ap.add_argument('--strict', action='store_true', help='exit 1 on any drift even when --report is used')
    ap.add_argument('--strict-links', action='store_true', help='exit 1 on broken local links even when --report is used')
    ap.add_argument(
        '--allow-unlinked',
        action='store_true',
        help='report unlinked open issues without failing (still fails on closed refs and broken links)',
    )
    ap.add_argument('--ensure-pr', action='store_true', help='create or update a pull request on GitHub or Forgejo')
    ap.add_argument('--pr-head', help='with --ensure-pr: head branch name')
    ap.add_argument('--pr-base', default='main', help='with --ensure-pr: base branch name (default: main)')
    ap.add_argument('--pr-title', default='docs/todo: sync todo pages and archive with issues', help='PR title')
    ap.add_argument('--pr-body-file', type=Path, help='with --ensure-pr: Markdown file for the PR body')
    args = ap.parse_args(argv)

    mutating = args.sync_links or args.sync or args.generate or args.create_issues
    if args.dry_run and not mutating:
        ap.error('--dry-run requires --sync-links, --sync, --generate, or --create-issues')
    if args.links_only and (args.issues_json or mutating or args.ensure_pr):
        ap.error('--links-only cannot be combined with issue fetching, syncing, or --ensure-pr')
    if args.generate and args.sync:
        ap.error('--generate and --sync are mutually exclusive')

    global FORGE_TOKEN
    if args.token_file:
        try:
            FORGE_TOKEN = read_token_file(args.token_file)
        except (OSError, ValueError) as exc:
            ap.error(str(exc))
    root = args.root.resolve()
    forge_url = detect_forge_url(root, args.forge_url)
    forge = resolve_forge(args.forge, forge_url)

    if args.ensure_pr:
        if not args.pr_head:
            ap.error('--ensure-pr requires --pr-head')
        body = (
            args.pr_body_file.read_text(encoding='utf-8')
            if args.pr_body_file
            else 'Automated `docs/todo/` and issues sync generated by `tools/ci/todo-sync.py`.\n'
        )
        try:
            url = ensure_forge_pr(
                args.repo,
                args.pr_head,
                args.pr_base,
                args.pr_title,
                body,
                forge=forge,
                forge_url=forge_url,
                api_url=args.api_url,
            )
        except RuntimeError as exc:
            print(f'todo-sync: {exc}', file=sys.stderr)
            return 2
        print(url)
        return 0

    refs, closed_refs, unlinked_open = [], [], []
    issues_checked = not args.links_only

    if issues_checked:
        try:
            issues = load_issues(
                args.repo,
                args.issues_json,
                args.limit,
                forge=forge,
                forge_url=forge_url,
                api_url=args.api_url,
            )
        except RuntimeError as exc:
            print(f'todo-sync: {exc}', file=sys.stderr)
            return 2

        if args.create_issues:
            try:
                created = create_missing_issues(
                    root,
                    issues,
                    args.repo,
                    forge=forge,
                    forge_url=forge_url,
                    api_url=args.api_url,
                    dry_run=args.dry_run,
                )
            except RuntimeError as exc:
                print(f'todo-sync: {exc}', file=sys.stderr)
                return 2
            verb = 'would create' if args.dry_run else 'created'
            if created:
                for entry in created:
                    t = entry['task']
                    ref_txt = f" [{', '.join(t['refs'])}]" if t['refs'] else ''
                    if entry['issue']:
                        print(f'{t["rel"]}:{t["line"]}: {verb} #{entry["issue"]["number"]} {t["title"]}{ref_txt}')
                    else:
                        print(f'{t["rel"]}:{t["line"]}: {verb} {t["title"]}{ref_txt}')
            else:
                print('docs/todo: no unlinked task items to create issues for')

        if args.generate:
            written = generate_todo_tree(root, issues, dry_run=args.dry_run)
            verb = 'would write' if args.dry_run else 'wrote'
            print(f'docs/todo: {verb} {len(written)} file(s): {", ".join(written)}')
        elif args.sync:
            updated = sync_todo_tree(root, issues, args.repo, forge_url=forge_url, dry_run=args.dry_run)
            verb = 'would update' if args.dry_run else 'updated'
            if updated:
                print(f'docs/todo: {verb} {len(updated)} file(s): {", ".join(updated)}')
            else:
                print('docs/todo: already in sync')
        elif args.sync_links:
            changed = sync_issue_links(root, issues, args.repo, forge_url=forge_url, dry_run=args.dry_run)
            verb = 'would link' if args.dry_run else 'linked'
            if changed:
                for rel, count in changed:
                    print(f'{rel}: {verb} {count} issue reference(s)')
            else:
                print('docs/todo: no bare issue references to link')

        refs, closed_refs, unlinked_open = analyse(root, issues)

    link_failures = check_docs_links(root) if (args.check_links or args.links_only) else None
    has_drift = bool(closed_refs or link_failures or (unlinked_open and not args.allow_unlinked))

    if args.report:
        sys.stdout.write(format_report(refs, closed_refs, unlinked_open, link_failures, issues_checked))
        if args.strict and has_drift:
            return 1
        if args.strict_links and link_failures:
            return 1
        return 0

    if issues_checked:
        for rel, lineno, num, title, _ in closed_refs:
            print(f'{rel}:{lineno}: references CLOSED issue #{num}: {title}')
        for item in unlinked_open:
            print(f'docs/todo: OPEN issue #{item["number"]} is not linked: {item["title"]}')
    if link_failures:
        for f in link_failures:
            print(f)

    if has_drift:
        parts = []
        if closed_refs:
            parts.append(f'{len(closed_refs)} closed ref(s)')
        if unlinked_open and not args.allow_unlinked:
            parts.append(f'{len(unlinked_open)} unlinked open issue(s)')
        if link_failures:
            parts.append(f'{len(link_failures)} broken link(s)')
        print('todo-sync: ' + ', '.join(parts), file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
