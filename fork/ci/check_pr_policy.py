#!/usr/bin/env python3
"""Checks a pull request against the fork's size cap."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# Fork CI runs this script on every pull request, from the base revision's
# copy when the base has one, so a pull request cannot raise the cap that
# judges it. It fails when the pull request's own changes hold more than 400
# source lines or more than 1,200 test lines (rulebook R4).
#
# What is counted: the lines added plus the lines deleted, file by file.
#
#   - Not counted: a path with a `testdata` directory in it,
#     `MODULE.bazel.lock`, `fork/conformance/out/scoreboard.json` (generated
#     or regenerated), a binary file, and a file that the change deletes.
#   - Test lines: a file named `*_test.*`, and every path under
#     `fork/conformance/programs/`.
#   - Source lines: everything else, prose included.
#
# The own changes are the diff from the merge base with the base branch to
# the head, so merging the base branch in adds nothing. When the branch
# merged commits from elsewhere (an upstream sync, or another branch), those
# commits are not the pull request's own: the count is then the sum of the
# diffs of the branch's own non-merge commits, on its first-parent line.
#
# Not covered:
#   - what a merge commit itself changes (a conflict resolution);
#   - whether a file named `*_test.*` is a test, and lines in generated files
#     that are not listed above;
#   - in a pull request with a merge from elsewhere, a line that two of its
#     own commits change is counted twice.
#
# A failure says how to get under the cap: by splitting. Nothing in a pull
# request raises the cap for itself.
#
# Usage:
#   check_pr_policy.py [--repo DIR] --check BASE HEAD

import argparse
import re
import subprocess
from pathlib import Path

SOURCE_LINE_CAP = 400
TEST_LINE_CAP = 1200
UNCOUNTED_FILES = frozenset(
    {"MODULE.bazel.lock", "fork/conformance/out/scoreboard.json"}
)
TEST_PREFIX = "fork/conformance/programs/"
TEST_NAME_RE = re.compile(r".+_test\..+")


def git(repo: Path, args: list[str]) -> subprocess.CompletedProcess[str]:
    """Run git; a git that cannot be started has failed."""
    try:
        return subprocess.run(
            ["git", "-C", str(repo), *args],
            capture_output=True,
            text=True,
            # A file name need not be UTF-8.
            errors="surrogateescape",
            check=False,
        )
    except OSError as error:
        return subprocess.CompletedProcess(args, 127, "", str(error))


def kind(path: str) -> str:
    """Return "uncounted", "test" or "source" for a changed path."""
    parts = path.split("/")
    if "testdata" in parts[:-1] or path in UNCOUNTED_FILES:
        return "uncounted"
    if path.startswith(TEST_PREFIX) or TEST_NAME_RE.fullmatch(parts[-1]):
        return "test"
    return "source"


def changed_lines(repo: Path, old: str, new: str) -> dict[str, int] | None:
    """Return added plus deleted lines per path from `old` to `new`.

    A file that the change deletes is left out, and a binary file counts 0.
    Returns None when git fails.
    """
    # `--no-renames`: a moved file is a deleted path and an added one.
    # `-z`: names as they are, whatever bytes they hold.
    common = ["--no-renames", "-z", old, new]
    deleted = git(repo, ["diff", "--name-only", "--diff-filter=D", *common])
    stat = git(repo, ["diff", "--numstat", *common])
    if deleted.returncode != 0 or stat.returncode != 0:
        return None
    gone = {name for name in deleted.stdout.split("\0") if name}
    lines: dict[str, int] = {}
    for entry in stat.stdout.split("\0"):
        if not entry:
            continue
        added, removed, path = entry.split("\t", 2)
        if path in gone:
            continue
        # A binary file has `-` for both counts.
        lines[path] = sum(int(n) for n in (added, removed) if n.isdigit())
    return lines


def own_changes(
    repo: Path, base: str, head: str
) -> tuple[dict[str, int], int] | None:
    """Return the pull request's own changed lines per path.

    The second value is the number of commits that came in by a merge from
    somewhere other than the base branch; they are not counted. Returns None
    when git fails.
    """
    merge_base = git(repo, ["merge-base", base, head])
    reachable = git(repo, ["rev-list", f"{base}..{head}"])
    own = git(repo, ["rev-list", "--first-parent", f"{base}..{head}"])
    if 0 != merge_base.returncode + reachable.returncode + own.returncode:
        return None
    foreign = set(reachable.stdout.split()) - set(own.stdout.split())
    if not foreign:
        lines = changed_lines(repo, merge_base.stdout.strip(), head)
        return None if lines is None else (lines, 0)
    commits = git(
        repo, ["rev-list", "--first-parent", "--no-merges", f"{base}..{head}"]
    )
    if commits.returncode != 0:
        return None
    total: dict[str, int] = {}
    for commit in commits.stdout.split():
        lines = changed_lines(repo, f"{commit}^", commit)
        if lines is None:
            return None
        for path, count in lines.items():
            total[path] = total.get(path, 0) + count
    return total, len(foreign)


def size_rule(lines: dict[str, int], foreign: int) -> tuple[bool, str]:
    """Return `(ok, message)` for the size cap."""
    totals = {"source": 0, "test": 0, "uncounted": 0}
    for path, count in lines.items():
        totals[kind(path)] += count
    merged = (
        f"; {foreign} commit(s) that a merge from outside the base branch "
        "brings are not counted"
        if foreign
        else ""
    )
    counts = (
        f"{totals['source']} source lines (the cap is {SOURCE_LINE_CAP}) "
        f"and {totals['test']} test lines (the cap is {TEST_LINE_CAP})"
    )
    if totals["source"] <= SOURCE_LINE_CAP and totals["test"] <= TEST_LINE_CAP:
        return (
            True,
            f"size: OK ({counts}; {totals['uncounted']} lines not "
            f"counted{merged})",
        )
    largest = sorted(
        (
            (count, path)
            for path, count in lines.items()
            if kind(path) != "uncounted"
        ),
        key=lambda item: (-item[0], item[1]),
    )[:5]
    return (
        False,
        f"BLOCKED (size): this pull request's own changes hold {counts}.\n"
        "  largest: "
        + ", ".join(f"{path} {count}" for count, path in largest)
        + "\n"
        f"  not counted: {totals['uncounted']} lines under testdata/ "
        "directories, in MODULE.bazel.lock and "
        f"fork/conformance/out/scoreboard.json; deleted files{merged}\n"
        "What to do next: split it. Cut out the part that can land first (a "
        "refactoring, a prerequisite, the support code of the tests), land "
        "it as its own pull request and merge trunk into this branch: lines "
        "that have landed leave this count. If the pull request grew because "
        "a review finding or a newly found problem needed a fix, that fix is "
        "the part to cut out. Nothing in this pull request can raise the cap.",
    )


def check(repo: Path, base: str, head: str) -> tuple[bool, str]:
    """Return `(ok, message)` for the pull request from `base` to `head`."""
    changes = own_changes(repo, base, head)
    if changes is None:
        return (
            False,
            "BLOCKED (diff not read): check_pr_policy could not read the "
            f"pull request's diff from {base} to {head}.",
        )
    return size_rule(*changes)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--repo", type=Path, default=Path(__file__).resolve().parents[2]
    )
    parser.add_argument(
        "--check", nargs=2, metavar=("BASE", "HEAD"), required=True
    )
    args = parser.parse_args()
    ok, message = check(args.repo, *args.check)
    print(message)
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
