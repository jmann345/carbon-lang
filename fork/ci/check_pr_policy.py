#!/usr/bin/env python3
"""Checks a pull request against the fork's size, age and in-flight caps."""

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
# Two more caps are checked when the script is told which pull request it
# judges (in Fork CI, by `GITHUB_REPOSITORY` and `PR_NUMBER`; the facts are
# read with `gh api`):
#
#   - Age: the run starts at most 168 hours after the pull request was
#     created. More commits cannot clear this: the work continues in a new
#     pull request, cut smaller.
#   - In flight: fewer than 4 older pull requests are open against the base
#     branch and not past the age cap. Drafts count, and the order is the
#     pull request number, which nothing changes later. A pull request that
#     changes only record or harness files is not held by this cap.
#
# Not covered by these two: the time between the last run and the merge, a
# branch's age before its pull request is opened, and work on branches that
# have no pull request.
#
# Usage:
#   check_pr_policy.py [--repo DIR] --check BASE HEAD [--facts JSON]

import argparse
import json
import os
import re
import subprocess
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any

SOURCE_LINE_CAP = 400
TEST_LINE_CAP = 1200
UNCOUNTED_FILES = frozenset(
    {"MODULE.bazel.lock", "fork/conformance/out/scoreboard.json"}
)
TEST_PREFIX = "fork/conformance/programs/"
TEST_NAME_RE = re.compile(r".+_test\..+")
AGE_CAP_HOURS = 168
IN_FLIGHT_CAP = 4
# A pull request that changes nothing else is not held by the in-flight cap:
# the records and the harness must always be repairable.
HARNESS_FILES = frozenset(
    {
        ".github/workflows/fork_ci.yaml",
        "AGENTS.md",
        "fork/BACKLOG.md",
        "fork/LESSONS.md",
        "fork/README.md",
        "fork/STATUS.md",
        "fork/decision-log.md",
        "fork/process.md",
        "fork/rulebook.md",
    }
)
HARNESS_PREFIXES = ("fork/ci/", ".claude/", ".agents/")
# The size of a page of the GitHub API, and the largest it allows.
PAGE_SIZE = 100


@dataclass(frozen=True)
class Pull:
    """An open pull request, as far as the caps read it."""

    number: int
    created_at: datetime
    draft: bool


@dataclass(frozen=True)
class Facts:
    """What the age and in-flight caps read beside the diff."""

    now: datetime
    number: int
    created_at: datetime
    # The open pull requests against the same base branch.
    open_pulls: tuple[Pull, ...]


class FactsError(Exception):
    """The pull request's facts could not be read."""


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


def parse_time(text: Any) -> datetime:
    """Return a GitHub timestamp (`2026-12-07T08:09:10Z`) as a UTC time."""
    if not isinstance(text, str) or not text.endswith("Z"):
        raise FactsError(f"not a UTC timestamp: {text!r}")
    try:
        parsed = datetime.strptime(text, "%Y-%m-%dT%H:%M:%SZ")
    except ValueError as error:
        raise FactsError(f"not a UTC timestamp: {text!r}") from error
    return parsed.replace(tzinfo=timezone.utc)


def expired(created_at: datetime, now: datetime) -> bool:
    """Return True if a pull request created then is past the age cap now."""
    return now - created_at > timedelta(hours=AGE_CAP_HOURS)


def age_rule(facts: Facts) -> tuple[bool, str]:
    """Return `(ok, message)` for the age cap."""
    created = facts.created_at.strftime("%Y-%m-%dT%H:%M:%SZ")
    limit = (facts.created_at + timedelta(hours=AGE_CAP_HOURS)).strftime(
        "%Y-%m-%dT%H:%M:%SZ"
    )
    if not expired(facts.created_at, facts.now):
        return (
            True,
            f"age: OK (created {created}; a run that starts after {limit} "
            "fails this cap)",
        )
    hours = int((facts.now - facts.created_at).total_seconds() // 3600)
    return (
        False,
        f"BLOCKED (expired): this pull request was created at {created}, "
        f"{hours} hours ago. A pull request has {AGE_CAP_HOURS} hours to "
        "land.\n"
        "What to do next: close it. Decide what the smallest next step of "
        "this work is and open a new pull request for that step alone; it "
        "needs its own review. If this one stayed open because new problems "
        "kept turning up, each of them is a pull request of its own. More "
        "commits here cannot clear this.",
    )


def harness_only(paths: list[str]) -> bool:
    """Return True if every changed path is a record or harness file."""
    return bool(paths) and all(
        path in HARNESS_FILES or path.startswith(HARNESS_PREFIXES)
        for path in paths
    )


def in_flight_rule(facts: Facts, paths: list[str]) -> tuple[bool, str]:
    """Return `(ok, message)` for the cap on pull requests in flight."""
    older = sorted(
        (
            pull
            for pull in facts.open_pulls
            if pull.number < facts.number
            and not expired(pull.created_at, facts.now)
        ),
        key=lambda pull: pull.number,
    )
    if len(older) < IN_FLIGHT_CAP:
        return (
            True,
            f"in flight: OK ({len(older)} older pull request(s) open and "
            f"within the age cap; the cap is {IN_FLIGHT_CAP})",
        )
    if harness_only(paths):
        return (
            True,
            f"in flight: OK (changes only record or harness files; "
            f"{len(older)} older pull requests are in flight)",
        )
    listed = "\n".join(
        f"  #{pull.number}  {'draft' if pull.draft else 'ready'}  "
        f"{int((facts.now - pull.created_at).total_seconds() // 3600)} h old"
        for pull in older
    )
    return (
        False,
        f"BLOCKED (in flight): {len(older)} pull requests older than this "
        f"one are open and within the age cap. At most {IN_FLIGHT_CAP} are "
        f"in flight at once.\n{listed}\n"
        f"This pull request is #{facts.number}. It passes once fewer than "
        f"{IN_FLIGHT_CAP} of them remain: one stops counting when it merges, "
        f"is closed, or is {AGE_CAP_HOURS} hours old.\n"
        "What to do next: help one of them land (review it, fix its failing "
        "check), or close one that is abandoned, then re-run this job. Do "
        "not add work to this pull request while it waits.",
    )


def facts_from(data: Any, now: datetime) -> Facts:
    """Return the facts held in `{"pull": {...}, "open": [...]}`."""
    try:
        pull = data["pull"]
        return Facts(
            now=now,
            number=int(pull["number"]),
            created_at=parse_time(pull["created_at"]),
            open_pulls=tuple(
                Pull(
                    int(other["number"]),
                    parse_time(other["created_at"]),
                    bool(other.get("draft")),
                )
                for other in data["open"]
            ),
        )
    except (KeyError, TypeError, ValueError) as error:
        raise FactsError(f"malformed facts: {error!r}") from error


def gh_api(path: str) -> Any:
    """Return the parsed response of `gh api PATH`."""
    try:
        done = subprocess.run(
            ["gh", "api", path], capture_output=True, text=True, check=False
        )
    except OSError as error:
        raise FactsError(f"`gh` could not be run: {error}") from error
    if done.returncode != 0:
        raise FactsError(
            f"`gh api {path}` failed: {done.stderr.strip() or done.stdout}"
        )
    try:
        return json.loads(done.stdout)
    except ValueError as error:
        raise FactsError(f"`gh api {path}` did not print JSON") from error


def fetch_facts(slug: str, number: int, now: datetime) -> Facts:
    """Read the pull request and the open pull requests against its base."""
    pull = gh_api(f"repos/{slug}/pulls/{number}")
    try:
        base = pull["base"]["ref"]
    except (KeyError, TypeError) as error:
        raise FactsError("the pull request has no base branch") from error
    open_pulls: list[Any] = []
    page = 1
    while True:
        batch = gh_api(
            f"repos/{slug}/pulls?state=open&base={base}"
            f"&per_page={PAGE_SIZE}&page={page}"
        )
        if not isinstance(batch, list):
            raise FactsError("the list of open pull requests is not a list")
        open_pulls.extend(batch)
        if len(batch) < PAGE_SIZE:
            break
        page += 1
    return facts_from({"pull": pull, "open": open_pulls}, now)


def check(
    repo: Path, base: str, head: str, facts: Facts | None = None
) -> tuple[bool, str]:
    """Return `(ok, message)` for the pull request from `base` to `head`.

    Every cap is evaluated, and the message holds one result for each. The
    age and in-flight caps are evaluated when `facts` is given.
    """
    changes = own_changes(repo, base, head)
    if changes is None:
        return (
            False,
            "BLOCKED (diff not read): check_pr_policy could not read the "
            f"pull request's diff from {base} to {head}.",
        )
    results = [size_rule(*changes)]
    if facts is not None:
        results.append(age_rule(facts))
        results.append(in_flight_rule(facts, sorted(changes[0])))
    return (
        all(ok for ok, _ in results),
        "\n".join(message for _, message in results),
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--repo", type=Path, default=Path(__file__).resolve().parents[2]
    )
    parser.add_argument(
        "--check", nargs=2, metavar=("BASE", "HEAD"), required=True
    )
    parser.add_argument(
        "--facts",
        type=Path,
        metavar="JSON",
        help='read {"pull": ..., "open": [...]} from a file, not from GitHub',
    )
    args = parser.parse_args()
    now = datetime.now(timezone.utc)
    slug = os.environ.get("GITHUB_REPOSITORY", "")
    number = os.environ.get("PR_NUMBER", "")
    facts: Facts | None = None
    try:
        if args.facts is not None:
            facts = facts_from(json.loads(args.facts.read_text("utf-8")), now)
        elif slug and number:
            facts = fetch_facts(slug, int(number), now)
    except (FactsError, OSError, ValueError) as error:
        print(
            "BLOCKED (facts not read): check_pr_policy could not read the "
            f"pull request's facts: {error}\nNothing is known to be wrong "
            "with the pull request. Re-run this job; if it fails the same "
            "way, the cause is GitHub or the network, not the diff."
        )
        return 1
    base, head = args.check
    ok, message = check(args.repo, base, head, facts)
    print(message)
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
