"""Run every Catch2 test in its own process and list the ones that fail."""

import argparse
import concurrent.futures
import os
import re
import subprocess
import sys
import xml.etree.ElementTree as ElementTree

ALL_SKIPPED = 4


def list_tests(executable):
    listing = subprocess.run(
        [executable, "--list-tests", "--reporter", "xml"],
        capture_output=True, check=True, encoding="utf-8", errors="replace",
    ).stdout
    root = ElementTree.fromstring(listing[listing.index("<?xml"):])
    return [case.findtext("Name") for case in root.iter("TestCase")]


def run_test(executable, name, timeout):
    pattern = re.sub(r'([\\,\[\]"*~])', r"\\\1", name)
    try:
        result = subprocess.run(
            [executable, pattern, "--warn", "UnmatchedTestSpec"],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
            encoding="utf-8", errors="replace", timeout=timeout,
        )
    except subprocess.TimeoutExpired:
        return name, f"no result after {timeout} s", ""
    if result.returncode in (0, ALL_SKIPPED):
        return name, None, ""
    return name, f"exit code {result.returncode}", result.stdout


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable")
    parser.add_argument("--jobs", type=int, default=os.cpu_count() or 1)
    parser.add_argument("--timeout", type=int, default=300)
    parser.add_argument("--output-limit", type=int, default=8000)
    args = parser.parse_args()

    names = list_tests(args.executable)
    if not names:
        sys.exit("no tests found")
    with concurrent.futures.ThreadPoolExecutor(args.jobs) as pool:
        results = pool.map(lambda name: run_test(args.executable, name, args.timeout), names)
        failures = [result for result in results if result[1] is not None]

    for name, reason, output in failures:
        print(f"::group::{name} ({reason})")
        print(output[:args.output_limit])
        print("::endgroup::")
    lines = [f"{len(failures)} of {len(names)} tests fail when run on their own."]
    lines += [f"- {name} ({reason})" for name, reason, _ in failures]
    print("\n".join(lines))
    if summary := os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(summary, "a", encoding="utf-8") as file:
            file.write("\n".join(lines) + "\n")
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()
