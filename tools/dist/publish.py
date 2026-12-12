#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Publish xspe dist archives to rolling edge and daily nightly GitHub Releases.

Usage:
    python3 tools/dist/publish.py --repo OWNER/REPO --channel edge|nightly \\
        --sha FULL_SHA --artifacts DIR [--run-url URL] [--keep 14] [--dry-run]

Behaviour:
  - Scans DIR recursively for xspe-*.tar.gz and xspe-*.zip archives and writes
    SHA256SUMS.txt beside them.
  - channel=edge:
      Updates the rolling prerelease tagged "edge" (moving the tag to SHA,
      uploading the new archives + SHA256SUMS.txt, and removing stale archives
      from older commits). Never creates a tag named "main" or "master".
  - channel=nightly:
      Creates/updates a dated prerelease "nightly-YYYY-MM-DD-<short7>", prunes
      dated nightlies past --keep, and updates the rolling prerelease "nightly"
      to match the same commit and assets.
"""

from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

DATED_NIGHTLY_RE = re.compile(r"^nightly-\d{4}-\d{2}-\d{2}-[0-9a-f]{7,}$")
ARCHIVE_RE = re.compile(r"^xspe-[0-9a-f]+-([a-z0-9]+-[a-z0-9_]+)\.(tar\.gz|zip)$")

OS_GROUPS = [
    ("Linux", "linux-"),
    ("Windows", "windows-"),
    ("MS-DOS", "dos-"),
    ("macOS", "macos-"),
    ("Android", "android-"),
    ("iOS", "ios-"),
]


def run(cmd: list[str], *, check: bool = True, capture: bool = False) -> subprocess.CompletedProcess[str]:
    return subprocess.run(cmd, check=check, text=True, capture_output=capture)


def gh_json(args: list[str]) -> object:
    proc = run(["gh", *args], capture=True)
    return json.loads(proc.stdout) if proc.stdout.strip() else None


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def fmt_size(size: int) -> str:
    if size < 1024:
        return f"{size} B"
    if size < 1024 * 1024:
        return f"{size / 1024:.1f} KiB"
    return f"{size / (1024 * 1024):.1f} MiB"


def collect_archives(artifacts_dir: Path, stage_dir: Path) -> list[Path]:
    found: dict[str, Path] = {}
    for p in sorted(artifacts_dir.rglob("*")):
        if not p.is_file():
            continue
        if ARCHIVE_RE.match(p.name):
            found[p.name] = p
    staged: list[Path] = []
    for name in sorted(found):
        dst = stage_dir / name
        shutil.copy2(found[name], dst)
        staged.append(dst)
    return staged


def write_checksums(staged: list[Path], stage_dir: Path) -> Path:
    out = stage_dir / "SHA256SUMS.txt"
    lines = [f"{sha256_file(p)}  {p.name}" for p in staged]
    out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return out


def target_of(name: str) -> str:
    m = ARCHIVE_RE.match(name)
    return m.group(1) if m else name


def git_changes(checkout: Path, prev_sha: str | None, sha: str, limit: int = 25) -> list[str]:
    if not (checkout / ".git").exists():
        return []
    rev_range = f"{prev_sha}..{sha}" if prev_sha else sha
    proc = subprocess.run(
        ["git", "-C", str(checkout), "log", f"-n{limit}", "--no-merges", "--format=%h %s", rev_range],
        text=True,
        capture_output=True,
    )
    if proc.returncode != 0:
        return []
    return [ln for ln in proc.stdout.splitlines() if ln.strip()]


def build_notes(
    *,
    channel: str,
    tag: str,
    sha: str,
    date_str: str,
    staged: list[Path],
    run_url: str,
    changes: list[str],
) -> str:
    short7 = sha[:7]
    lines: list[str] = [
        f"Automated `{channel}` build of **xspe** from commit `{sha}` (`{short7}`, {date_str} UTC).",
        "",
    ]
    if run_url:
        lines.append(f"Workflow run: {run_url}")
        lines.append("")

    lines.append("## Archives")
    lines.append("")
    grouped: dict[str, list[Path]] = {label: [] for label, _ in OS_GROUPS}
    other: list[Path] = []
    for p in staged:
        tgt = target_of(p.name)
        placed = False
        for label, prefix in OS_GROUPS:
            if tgt.startswith(prefix):
                grouped[label].append(p)
                placed = True
                break
        if not placed:
            other.append(p)

    for label, _ in OS_GROUPS:
        items = grouped[label]
        if not items:
            continue
        lines.append(f"### {label} ({len(items)})")
        lines.append("")
        lines.append("| Target | Archive | Size |")
        lines.append("|---|---|---|")
        for p in items:
            lines.append(f"| `{target_of(p.name)}` | `{p.name}` | {fmt_size(p.stat().st_size)} |")
        lines.append("")

    if other:
        lines.append("### Other")
        lines.append("")
        for p in other:
            lines.append(f"- `{p.name}` ({fmt_size(p.stat().st_size)})")
        lines.append("")

    lines.append("Verify downloads with `sha256sum -c SHA256SUMS.txt`.")
    lines.append("")

    if changes:
        lines.append("## Recent changes")
        lines.append("")
        for c in changes:
            h, sep, subj = c.partition(" ")
            lines.append(f"- `{h}` {subj}" if sep else f"- {c}")
        lines.append("")

    return "\n".join(lines)


def get_release(repo: str, tag: str) -> dict | None:
    proc = subprocess.run(
        ["gh", "release", "view", tag, "--repo", repo, "--json", "tagName,targetCommitish,assets"],
        text=True,
        capture_output=True,
    )
    if proc.returncode != 0:
        return None
    return json.loads(proc.stdout)


def move_tag_if_exists(repo: str, tag: str, sha: str, dry_run: bool) -> None:
    if dry_run:
        print(f"[dry-run] update tag ref tags/{tag} -> {sha}")
        return
    # Update existing tag ref cleanly so rolling edge/nightly tags always point to the built commit
    subprocess.run(
        [
            "gh", "api", "--method", "PATCH",
            f"repos/{repo}/git/refs/tags/{tag}",
            "-f", f"sha={sha}",
            "-F", "force=true",
        ],
        text=True,
        capture_output=True,
    )


FORBIDDEN_TAGS = frozenset({"main", "master", "HEAD"})


def upsert_release(
    *,
    repo: str,
    tag: str,
    title: str,
    notes_file: Path,
    sha: str,
    assets: list[Path],
    prune_stale: bool,
    dry_run: bool,
) -> None:
    if tag in FORBIDDEN_TAGS:
        raise ValueError(f"publish.py: refusing to publish release tag {tag!r} (collides with branch/ref name)")
    existing = None if dry_run else get_release(repo, tag)
    new_names = {p.name for p in assets}

    if existing is None:
        cmd = [
            "gh", "release", "create", tag,
            "--repo", repo,
            "--target", sha,
            "--title", title,
            "--notes-file", str(notes_file),
            "--prerelease",
            "--latest=false",
            *[str(p) for p in assets],
        ]
        if dry_run:
            print(f"[dry-run] {' '.join(cmd)}")
            return
        run(cmd)
        return

    move_tag_if_exists(repo, tag, sha, dry_run)
    edit_cmd = [
        "gh", "release", "edit", tag,
        "--repo", repo,
        "--target", sha,
        "--title", title,
        "--notes-file", str(notes_file),
        "--prerelease",
        "--latest=false",
    ]
    upload_cmd = [
        "gh", "release", "upload", tag,
        "--repo", repo,
        "--clobber",
        *[str(p) for p in assets],
    ]
    if dry_run:
        print(f"[dry-run] {' '.join(edit_cmd)}")
        print(f"[dry-run] {' '.join(upload_cmd)}")
        return

    run(edit_cmd)
    run(upload_cmd)

    if prune_stale:
        for asset in existing.get("assets", []):
            aname = asset.get("name", "")
            if aname and aname not in new_names:
                subprocess.run(
                    ["gh", "release", "delete-asset", tag, aname, "--repo", repo, "--yes"],
                    text=True,
                    capture_output=True,
                )


def prune_dated_nightlies(repo: str, keep: int, dry_run: bool) -> None:
    if keep <= 0:
        return
    if dry_run:
        print(f"[dry-run] prune dated nightly releases beyond {keep}")
        return
    releases = gh_json(["release", "list", "--repo", repo, "--limit", "100", "--json", "tagName,publishedAt"])
    if not isinstance(releases, list):
        return
    dated = [r for r in releases if DATED_NIGHTLY_RE.match(r.get("tagName", ""))]
    dated.sort(key=lambda r: r.get("publishedAt", ""), reverse=True)
    for old in dated[keep:]:
        tag = old["tagName"]
        print(f"publish.py: pruning old nightly release {tag}")
        subprocess.run(
            ["gh", "release", "delete", tag, "--repo", repo, "--yes", "--cleanup-tag"],
            text=True,
            capture_output=True,
        )


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description="Publish xspe dist archives to GitHub Releases")
    ap.add_argument("--repo", required=True, help="GitHub repository (owner/name)")
    ap.add_argument("--channel", required=True, choices=["edge", "nightly"], help="Release channel")
    ap.add_argument("--sha", required=True, help="Full commit SHA")
    ap.add_argument("--artifacts", required=True, type=Path, help="Directory with downloaded dist artifacts")
    ap.add_argument("--checkout", type=Path, default=Path("."), help="Git checkout for commit history")
    ap.add_argument("--run-url", default="", help="Workflow run URL")
    ap.add_argument("--keep", type=int, default=14, help="Number of dated nightly releases to keep")
    ap.add_argument("--dry-run", action="store_true", help="Print actions without mutating GitHub Releases")
    args = ap.parse_args(argv)

    date_str = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
    short7 = args.sha[:7]

    with tempfile.TemporaryDirectory(prefix="xspe-publish-") as tmp:
        stage_dir = Path(tmp)
        staged = collect_archives(args.artifacts, stage_dir)
        if not staged:
            print(f"publish.py: no xspe-*.tar.gz or xspe-*.zip archives found under {args.artifacts}", file=sys.stderr)
            return 1
        checksums = write_checksums(staged, stage_dir)
        assets = [*staged, checksums]

        prev_sha = None
        if not args.dry_run:
            prev_rel = get_release(args.repo, args.channel)
            if prev_rel and prev_rel.get("targetCommitish") and prev_rel["targetCommitish"] != args.sha:
                prev_sha = prev_rel["targetCommitish"]
        changes = git_changes(args.checkout, prev_sha, args.sha)

        notes_file = stage_dir / "NOTES.md"
        if args.channel == "edge":
            tag = "edge"
            title = f"xspe edge ({short7})"
            notes_text = build_notes(
                channel="edge",
                tag=tag,
                sha=args.sha,
                date_str=date_str,
                staged=staged,
                run_url=args.run_url,
                changes=changes,
            )
            notes_file.write_text(notes_text, encoding="utf-8")
            if args.dry_run:
                print(notes_text)
            upsert_release(
                repo=args.repo,
                tag=tag,
                title=title,
                notes_file=notes_file,
                sha=args.sha,
                assets=assets,
                prune_stale=True,
                dry_run=args.dry_run,
            )
        else:
            dated_tag = f"nightly-{date_str}-{short7}"
            dated_title = f"xspe nightly {date_str} ({short7})"
            rolling_title = f"xspe nightly ({date_str} · {short7})"
            notes_text = build_notes(
                channel="nightly",
                tag=dated_tag,
                sha=args.sha,
                date_str=date_str,
                staged=staged,
                run_url=args.run_url,
                changes=changes,
            )
            notes_file.write_text(notes_text, encoding="utf-8")
            if args.dry_run:
                print(notes_text)
            upsert_release(
                repo=args.repo,
                tag=dated_tag,
                title=dated_title,
                notes_file=notes_file,
                sha=args.sha,
                assets=assets,
                prune_stale=True,
                dry_run=args.dry_run,
            )
            upsert_release(
                repo=args.repo,
                tag="nightly",
                title=rolling_title,
                notes_file=notes_file,
                sha=args.sha,
                assets=assets,
                prune_stale=True,
                dry_run=args.dry_run,
            )
            prune_dated_nightlies(args.repo, args.keep, args.dry_run)

    print(f"publish.py: published {len(staged)} archive(s) to {args.channel}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
