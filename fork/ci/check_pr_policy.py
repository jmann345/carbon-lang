#!/usr/bin/env python3
"""Checks a pull request against the fork's size cap."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# Fork CI runs this script on every pull request, from the base revision's
# copy when the base has one. It fails when the pull request adds more than
# 400 source lines or more than 1,200 test lines (rulebook R4).
#
# There is one count: the lines that one diff adds, from the merge base with
# the base branch to the head, file by file. Whatever the head holds that the
# base branch does not is in that diff, however it got there: a commit of the
# branch, a merge of another branch, a change inside a merge commit.
#
#   - Deleted lines count nothing, and a file that only moved (as git detects
#     it) counts only the lines changed in it.
#   - Not counted: a path under `toolchain/` with a `testdata` directory in
#     it (golden test data, which the oracle guard watches),
#     `MODULE.bazel.lock` and `fork/conformance/out/scoreboard.json`
#     (generated), and a file that the merge base marks binary.
#   - Test lines: a file named `*_test.*`, and every path under
#     `fork/conformance/programs/`.
#   - Source lines: everything else, prose included.
#
# A file is binary only when the `.gitattributes` of the merge base marks it
# (`binary` or `-diff`). Every other file is counted as text whatever bytes
# it holds, so a NUL byte hides nothing, and neither does a `.gitattributes`
# that the pull request brings. Trunk marks nothing binary today: an image
# counts one source line for each newline byte in it, and a pull request that
# needs a large one lands the attribute line in a pull request before it.
#
# The cap is lifted for a pull request that carries the label `owner-waiver`:
# an upstream-sync merge, or another change that cannot be made smaller. The
# label is read with `gh api` when the step names the pull request
# (`GITHUB_REPOSITORY`, `PR_NUMBER`), and only when a cap is exceeded. Setting
# the label starts no run: re-run the lint job after it is set.
#
# Not covered:
#   - what a line is: git counts the text that ends in a newline, so a file
#     that has only CR line ends counts 1, and so does a submodule link;
#   - how much golden test data a pull request adds: every file in a
#     `testdata` directory under `toolchain/` is uncounted, of any type and
#     any size;
#   - who set the label: the agents post under the owner's account, so this
#     holds that the waiver is a visible act on the pull request, not that
#     the owner made it;
#   - an edit of this step in the workflow file, which the oracle guard's
#     trailer and the review have to catch;
#   - whether a file named `*_test.*` is a test, and generated files that are
#     not listed above.
#
# Usage:
#   check_pr_policy.py [--repo DIR] --check BASE HEAD

import argparse
import json
import os
import re
import subprocess
import tempfile
from collections.abc import Callable
from pathlib import Path

SOURCE_LINE_CAP = 400
TEST_LINE_CAP = 1200
WAIVER_LABEL = "owner-waiver"
UNCOUNTED_FILES = frozenset(
    {"MODULE.bazel.lock", "fork/conformance/out/scoreboard.json"}
)
GOLDEN_ROOT = "toolchain/"
TEST_PREFIX = "fork/conformance/programs/"
TEST_NAME_RE = re.compile(r".+_test\..+")
# Read below the `.gitattributes` of the merge base: a path that those say
# nothing about is text.
TEXT_UNLESS_MARKED = "* diff\n"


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
    golden = path.startswith(GOLDEN_ROOT) and "testdata" in parts[:-1]
    if golden or path in UNCOUNTED_FILES:
        return "uncounted"
    if path.startswith(TEST_PREFIX) or TEST_NAME_RE.fullmatch(parts[-1]):
        return "test"
    return "source"


def added_lines(
    repo: Path, base: str, head: str
) -> tuple[dict[str, int], int] | str:
    """Return the lines added per path and the number of binary files.

    One diff, from the merge base of `base` and `head` to `head`. A file
    that the merge base marks binary counts 0. Returns what git said when
    git fails.
    """
    found = git(repo, ["merge-base", base, head])
    if found.returncode != 0:
        return found.stderr.strip() or "the two commits have no merge base"
    merge_base = found.stdout.strip()
    with tempfile.TemporaryDirectory() as tmp:
        unmarked = Path(tmp) / "attributes"
        unmarked.write_text(TEXT_UNLESS_MARKED, "utf-8")
        stat = git(
            repo,
            [
                # The merge base decides what is binary: not the bytes of a
                # file, and not the pull request's `.gitattributes`.
                "-c",
                f"core.attributesFile={unmarked}",
                f"--attr-source={merge_base}",
                "diff",
                "--numstat",
                "-z",
                "-M",
                "--no-ext-diff",
                "--no-textconv",
                merge_base,
                head,
            ],
        )
    if stat.returncode != 0:
        return stat.stderr.strip() or f"git diff exited {stat.returncode}"
    lines: dict[str, int] = {}
    binary = 0
    fields = iter(stat.stdout.split("\0"))
    for entry in fields:
        if not entry:
            continue
        added, _, path = entry.split("\t", 2)
        if not path:
            # A moved file: the old name and the new one follow.
            next(fields, "")
            path = next(fields, "")
        # A binary file has `-` for its counts.
        lines[path] = int(added) if added.isdigit() else 0
        binary += not added.isdigit()
    return lines, binary


def size_rule(
    lines: dict[str, int], binary: int, waived: bool
) -> tuple[bool, str]:
    """Return `(ok, message)` for the size cap."""
    totals = {"source": 0, "test": 0, "uncounted": 0}
    for path, count in lines.items():
        totals[kind(path)] += count
    counts = (
        f"{totals['source']} added source lines (the cap is "
        f"{SOURCE_LINE_CAP}) and {totals['test']} added test lines (the cap "
        f"is {TEST_LINE_CAP})"
    )
    if totals["source"] <= SOURCE_LINE_CAP and totals["test"] <= TEST_LINE_CAP:
        return (
            True,
            f"size: OK ({counts}; {totals['uncounted']} lines not counted; "
            f"binary files: {binary})",
        )
    if waived:
        return (
            True,
            f"size: WAIVED by the label `{WAIVER_LABEL}` ({counts})",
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
        f"BLOCKED (size): this pull request holds {counts}.\n"
        "  largest: "
        + ", ".join(f"{path} {count}" for count, path in largest)
        + "\n"
        f"  not counted: {totals['uncounted']} lines of golden test data "
        "under toolchain/, MODULE.bazel.lock and "
        f"fork/conformance/out/scoreboard.json; binary files: {binary}\n"
        "What to do next: split it. Cut out the part that can land first (a "
        "refactoring, a prerequisite, the support code of the tests), land "
        "it as its own pull request and merge trunk into this branch: lines "
        "that have landed leave this count. If the pull request grew because "
        "a review finding or a newly found problem needed a fix, that fix is "
        "the part to cut out. A change that cannot be made smaller (an "
        "upstream-sync merge) needs the owner: ask in a comment that starts "
        f"`[ESCALATION - OWNER DECISION NEEDED]` for the label "
        f"`{WAIVER_LABEL}` on this pull request. Setting the label starts "
        "no run: re-run the lint job once it is set.",
    )


def has_waiver(slug: str, number: str) -> bool | None:
    """Return whether the pull request carries the label; None if unread."""
    try:
        done = subprocess.run(
            ["gh", "api", f"repos/{slug}/pulls/{number}"],
            capture_output=True,
            text=True,
            check=False,
        )
        if done.returncode != 0:
            return None
        labels = json.loads(done.stdout)["labels"]
        if not isinstance(labels, list):
            return None
        return any(label["name"] == WAIVER_LABEL for label in labels)
    except (OSError, ValueError, KeyError, TypeError):
        return None


def check(
    repo: Path,
    base: str,
    head: str,
    waiver: Callable[[], bool | None] = lambda: False,
) -> tuple[bool, str]:
    """Return `(ok, message)` for the pull request from `base` to `head`.

    `waiver` says whether the pull request carries the label, or None when
    the labels cannot be read. It is asked only when a cap is exceeded.
    """
    diff = added_lines(repo, base, head)
    if isinstance(diff, str):
        return (
            False,
            "BLOCKED (diff not read): check_pr_policy could not read the "
            f"pull request's diff from {base} to {head}.\n"
            f"  git said: {diff}\n"
            "The usual causes: a clone that does not hold the merge base "
            "(fetch the whole history of both branches), and a git older "
            "than 2.40, which has no `--attr-source`.",
        )
    lines, binary = diff
    ok, message = size_rule(lines, binary, waived=False)
    if ok:
        return ok, message
    waived = waiver()
    if waived is None:
        message += (
            "\nThe labels of the pull request could not be read, so a "
            "waiver was not looked for. Re-run this job."
        )
    elif waived:
        return size_rule(lines, binary, waived=True)
    return ok, message


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--repo", type=Path, default=Path(__file__).resolve().parents[2]
    )
    parser.add_argument(
        "--check", nargs=2, metavar=("BASE", "HEAD"), required=True
    )
    args = parser.parse_args()
    base, head = args.check
    slug = os.environ.get("GITHUB_REPOSITORY", "")
    number = os.environ.get("PR_NUMBER", "")

    def waiver() -> bool | None:
        # Without the pull request's name there is no label to read.
        return has_waiver(slug, number) if slug and number else False

    ok, message = check(args.repo, base, head, waiver)
    print(message)
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
