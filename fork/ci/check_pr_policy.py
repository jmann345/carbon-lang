#!/usr/bin/env python3
"""Checks a pull request against the fork's caps and its refresh rule."""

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
# that the pull request brings. Where the merge base gives a path a diff
# driver, git tests the content again: a file it then takes as binary fails
# the run. Trunk marks nothing binary today: an image
# counts one source line for each newline byte in it, and a pull request that
# needs a large one lands the attribute line in a pull request before it.
#
# The size cap is lifted for a pull request that carries the label
# `owner-waiver`: an upstream-sync merge, or another change that cannot be
# made smaller. Setting the label starts no run: re-run the lint job after it
# is set.
#
# Two more caps are checked when the step names the pull request
# (`GITHUB_REPOSITORY`, `PR_NUMBER`). The pull request, its labels and the
# open pull requests against its base branch are then read with `gh api`:
#
#   - Age: the run starts at most 168 hours after the pull request was
#     created. More commits cannot clear this, and neither can the label: the
#     work continues in a new pull request, cut smaller.
#   - In flight: fewer than 4 older pull requests are open against the base
#     branch and not past the age cap. Drafts count, and the order is the
#     pull request number, which nothing changes later. A pull request that
#     changes only record or harness files is not held by this cap; a moved
#     file counts under its old name and under its new one.
#
# The refresh rule holds back a pull request that changes nothing but the
# tracked scoreboard and the records that go with it (`RECORDS`). `Fork CI`
# fails on any failing program that is not marked as a known failure, and the
# oracle guard on a program that is deleted, newly skipped or newly marked, so
# a row that is missing from the tracked scoreboard loses nothing. Such a pull
# request passes when
#
#   - a program that passes in the tracked scoreboard does not in the new one:
#     the guard compares every later run with the tracked file; or
#   - the new scoreboard is at least 13 days newer than the tracked one.
#
# The output holds one result for each rule. When the diff or the facts
# cannot be read, it holds that alone and no cap is evaluated. Without the
# name of a pull request (a run by hand) the age and in-flight caps are not
# evaluated.
#
# Not covered:
#   - what a line is: git counts the text that ends in a newline, so a file
#     that has only CR line ends counts 1, and so does a submodule link;
#   - how much golden test data a pull request adds: every file in a
#     `testdata` directory under `toolchain/` is uncounted, of any type and
#     any size;
#   - a scoreboard refresh that also changes any file outside `RECORDS`, and
#     whether the scoreboard's `generated` time is true;
#   - who set the label: the agents post under the owner's account, so this
#     holds that the waiver is a visible act on the pull request, not that
#     the owner made it;
#   - an edit of this step in the workflow file, which the oracle guard's
#     trailer and the review have to catch;
#   - whether a file named `*_test.*` is a test, and generated files that are
#     not listed above;
#   - a clone's own `$GIT_DIR/info/attributes`, which also decides what git
#     takes as binary. A fresh clone in CI has none;
#   - the time between the last run and the merge, the age of a branch before
#     its pull request is opened, and work on a branch that has no pull
#     request;
#   - the same work opened again as a new pull request, which starts a new
#     168 hours: the new one names the one it continues, and its review asks
#     what was cut (Step 0 of the review skill).
#
# Usage:
#   check_pr_policy.py [--repo DIR] --check BASE HEAD

import argparse
import io
import json
import os
import re
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any

SOURCE_LINE_CAP = 400
TEST_LINE_CAP = 1200
WAIVER_LABEL = "owner-waiver"
SCOREBOARD = "fork/conformance/out/scoreboard.json"
UNCOUNTED_FILES = frozenset({"MODULE.bazel.lock", SCOREBOARD})
RECORDS = frozenset(
    {
        SCOREBOARD,
        "fork/STATUS.md",
        "fork/decision-log.md",
        "fork/gap-analysis.md",
    }
)
REFRESH_DAYS = 13
GOLDEN_ROOT = "toolchain/"
TEST_PREFIX = "fork/conformance/programs/"
TEST_NAME_RE = re.compile(r".+_test\..+")
# Read below the `.gitattributes` of the merge base: a path that those say
# nothing about is text.
TEXT_UNLESS_MARKED = "* diff\n"
AGE_CAP_HOURS = 168
IN_FLIGHT_CAP = 4
# A pull request that changes nothing else is not held by the in-flight cap:
# the records and the harness must always be repairable. The list is the
# record files directly under `fork/`, `AGENTS.md`, `CLAUDE.md`, the developer
# kit, and the harness files that `check_oracle_integrity.py` protects outside
# `fork/ci/`. This file
# runs alone, from the base revision, and imports nothing of the repository,
# so the list is a copy: a test holds that every path the guard protects is
# in it.
HARNESS_FILES = frozenset(
    {
        ".github/workflows/fork_ci.yaml",
        "AGENTS.md",
        "CLAUDE.md",
        "fork/LESSONS.md",
        "fork/ORCHESTRATION.md",
        "fork/README.md",
        "fork/STATUS.md",
        "fork/conformance/out/scoreboard.json",
        "fork/conformance/runner.py",
        "fork/decision-log.md",
        "fork/gap-analysis.md",
        "fork/process.md",
        "fork/rulebook.md",
    }
)
HARNESS_PREFIXES = ("fork/ci/", "fork/devkit/", ".claude/", ".agents/")
# The size of a page of the GitHub API, and the largest it allows.
PAGE_SIZE = 100
TIME_FORMAT = "%Y-%m-%dT%H:%M:%SZ"


@dataclass(frozen=True)
class Pull:
    """An open pull request, as far as the caps read it."""

    number: int
    created_at: datetime
    draft: bool


@dataclass(frozen=True)
class Facts:
    """What the caps read beside the diff."""

    now: datetime
    number: int
    created_at: datetime
    # Whether the pull request carries the waiver label.
    waived: bool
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
    golden = path.startswith(GOLDEN_ROOT) and "testdata" in parts[:-1]
    if golden or path in UNCOUNTED_FILES:
        return "uncounted"
    if path.startswith(TEST_PREFIX) or TEST_NAME_RE.fullmatch(parts[-1]):
        return "test"
    return "source"


def git_failure(done: subprocess.CompletedProcess[str]) -> str:
    """Return what a failed git command said, and the usual causes."""
    return (
        f"git said: {done.stderr.strip() or f'exit status {done.returncode}'}\n"
        "The usual causes: a clone that does not hold the merge base (fetch "
        "the whole history of both branches), and a git older than 2.41, "
        "which has no `--attr-source`."
    )


def added_lines(
    repo: Path, base: str, head: str
) -> tuple[dict[str, int], int, list[str]] | str:
    """Return the lines added per path, the number of binary files and the
    old names of the moved files.

    One diff, from the merge base of `base` and `head` to `head`. A file
    that the merge base marks binary counts 0. A moved file counts under
    its new name. Returns the cause when the diff cannot be read.
    """
    found = git(repo, ["merge-base", base, head])
    if found.returncode != 0:
        return git_failure(found)
    merge_base = found.stdout.strip()
    with tempfile.TemporaryDirectory() as tmp:
        unmarked = Path(tmp) / "attributes"
        unmarked.write_text(TEXT_UNLESS_MARKED, "utf-8")
        # The merge base decides what is binary: not the bytes of a file,
        # and not the pull request's `.gitattributes`.
        attributes = [
            "-c",
            f"core.attributesFile={unmarked}",
            f"--attr-source={merge_base}",
        ]
        stat = git(
            repo,
            [*attributes, "diff", "--numstat", "-z", "-M", "--no-ext-diff"]
            + ["--no-textconv", merge_base, head],
        )
        if stat.returncode != 0:
            return git_failure(stat)
        lines: dict[str, int] = {}
        binary: list[str] = []
        moved_from: list[str] = []
        fields = iter(stat.stdout.split("\0"))
        for entry in fields:
            if not entry:
                continue
            added, _, path = entry.split("\t", 2)
            if not path:
                # A moved file: the old name and the new one follow.
                moved_from.append(next(fields, ""))
                path = next(fields, "")
            # A binary file has `-` for its counts.
            lines[path] = int(added) if added.isdigit() else 0
            if not added.isdigit():
                binary.append(path)
        if not binary:
            return lines, 0, moved_from
        # A diff driver that the merge base gives a path makes git test the
        # content after all. Only `binary` or `-diff` there counts.
        marked = git(
            repo, [*attributes, "check-attr", "-z", "diff", "--", *binary]
        )
    if marked.returncode != 0:
        return git_failure(marked)
    # Each answer is a path, the attribute and its value.
    values = marked.stdout.split("\0")[2::3]
    if len(values) != len(binary):
        return "git check-attr did not answer for every binary file"
    by_content = [
        path for path, value in zip(binary, values) if value != "unset"
    ]
    if by_content:
        return (
            "git took these files as binary by their content, and the merge "
            f"base does not mark them binary: {', '.join(by_content)}\n"
            "One of two causes. The `.gitattributes` of the merge base "
            "gives the path a diff driver or `!diff`, so git tests the "
            "content: remove the NUL bytes. Or the merge base marks the "
            "file binary under the name this pull request moves it away "
            "from: keep the name. In both cases a pull request that lands "
            "first can mark the new paths `binary`."
        )
    return lines, len(binary), moved_from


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


def parse_time(text: Any) -> datetime:
    """Return a GitHub timestamp (`2026-12-07T08:09:10Z`) as a UTC time."""
    if not isinstance(text, str) or not text.endswith("Z"):
        raise FactsError(f"not a UTC timestamp: {text!r}")
    try:
        parsed = datetime.strptime(text, TIME_FORMAT)
    except ValueError as error:
        raise FactsError(f"not a UTC timestamp: {text!r}") from error
    return parsed.replace(tzinfo=timezone.utc)


def hours_old(created_at: datetime, now: datetime) -> int:
    return int((now - created_at).total_seconds() // 3600)


def expired(created_at: datetime, now: datetime) -> bool:
    """Return True if a pull request created then is past the age cap now."""
    return now - created_at > timedelta(hours=AGE_CAP_HOURS)


def age_rule(facts: Facts) -> tuple[bool, str]:
    """Return `(ok, message)` for the age cap."""
    created = facts.created_at.strftime(TIME_FORMAT)
    limit = facts.created_at + timedelta(hours=AGE_CAP_HOURS)
    if not expired(facts.created_at, facts.now):
        return (
            True,
            f"age: OK (created {created}; a run that starts after "
            f"{limit.strftime(TIME_FORMAT)} fails this cap)",
        )
    return (
        False,
        f"BLOCKED (expired): this pull request was created at {created}, "
        f"{hours_old(facts.created_at, facts.now)} hours ago. A pull request "
        f"has {AGE_CAP_HOURS} hours to land.\n"
        "What to do next: close it. Decide what the smallest next step of "
        "this work is and open a new pull request for that step alone; it "
        "names this one and needs its own review. If this one stayed open "
        "because new problems kept turning up, each of them is a pull "
        "request of its own. More commits here cannot clear this, and no "
        "label does. Past its time this pull request holds no `Touches:` "
        "lock (rulebook R8).",
    )


def harness_only(paths: list[str]) -> bool:
    """Return True if every changed path is a record or harness file.

    `paths` holds every name the diff touches: a deleted file, and both
    names of a moved one.
    """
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
        f"{hours_old(pull.created_at, facts.now)} h old"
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
        "What to do next: if one of them is yours, land it or close it, "
        "then re-run this job; one of yours that waits for this pull "
        "request can be closed until this one lands, and a reopened pull "
        "request keeps its number. If none is yours, review one of them or "
        "ask on it: do not push to another agent's branch (rulebook R7) "
        "and do not close another agent's pull request. Do not add work to "
        "this pull request while it waits.",
    )


def scoreboard(repo: Path, commit: str) -> tuple[datetime, set[str]] | None:
    """Return when the scoreboard that `commit` tracks was generated and the
    programs that pass in it, or None if it cannot be read."""
    shown = git(repo, ["show", f"{commit}:{SCOREBOARD}"])
    try:
        data = json.loads(shown.stdout)
        made = datetime.fromisoformat(data["generated"])
        rows = data["programs"]
        passing = {row["path"] for row in rows if row["status"] == "PASS"}
    except (KeyError, TypeError, ValueError):
        return None
    return made if made.tzinfo else made.replace(tzinfo=timezone.utc), passing


def refresh_rule(
    repo: Path, base: str, head: str, paths: list[str]
) -> tuple[bool, str]:
    """Return `(ok, message)` for a pull request that refreshes the records."""
    if SCOREBOARD not in paths or set(paths) - RECORDS:
        return True, "refresh: OK (not a scoreboard-only change)"
    new, old = scoreboard(repo, head), scoreboard(repo, base)
    if new is None:
        return False, f"BLOCKED (refresh): {SCOREBOARD} cannot be read."
    if old is None:
        return True, "refresh: OK (the tracked scoreboard cannot be read)"
    if old[1] - new[1]:
        return True, "refresh: OK (a program that passed no longer does)"
    if new[0] - old[0] >= timedelta(days=REFRESH_DAYS):
        return True, "refresh: OK (the tracked scoreboard is old enough)"
    return (
        False,
        "BLOCKED (refresh): this pull request changes only the tracked "
        "scoreboard and records, the tracked one is less than "
        f"{REFRESH_DAYS} days older than the new one, and every program that "
        "passes in it still does.\n"
        "What to do next: close it. A program that is missing from the "
        "tracked scoreboard still fails the gate when it fails. The next "
        "owner digest refreshes the file. A status or decision that must be "
        "recorded goes in the pull request that makes it, or in one that "
        "leaves the scoreboard alone.",
    )


def facts_from(pull: Any, open_pulls: Any, now: datetime) -> Facts:
    """Return the facts in two responses of the GitHub API."""
    try:
        return Facts(
            now=now,
            number=int(pull["number"]),
            created_at=parse_time(pull["created_at"]),
            waived=any(
                label["name"] == WAIVER_LABEL for label in pull["labels"]
            ),
            # Keyed by number: a list that shifts between two pages can
            # hold a pull request twice.
            open_pulls=tuple(
                {
                    int(other["number"]): Pull(
                        int(other["number"]),
                        parse_time(other["created_at"]),
                        bool(other.get("draft")),
                    )
                    for other in open_pulls
                }.values()
            ),
        )
    except (AttributeError, KeyError, TypeError, ValueError) as error:
        raise FactsError(f"malformed facts: {error!r}") from error


def gh_api(path: str) -> Any:
    """Return the parsed response of `gh api PATH`."""
    try:
        # GitHub answers in UTF-8, whatever the locale of the runner is.
        done = subprocess.run(
            ["gh", "api", path],
            capture_output=True,
            encoding="utf-8",
            errors="replace",
            check=False,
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


def fetch_facts(slug: str, number: str, now: datetime) -> Facts:
    """Read the pull request and the open pull requests against its base."""
    pull = gh_api(f"repos/{slug}/pulls/{number}")
    try:
        base = pull["base"]["ref"]
    except (KeyError, TypeError) as error:
        raise FactsError("the pull request has no base branch") from error
    if not isinstance(base, str) or not base:
        raise FactsError("the pull request has no base branch")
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
    return facts_from(pull, open_pulls, now)


def check(
    repo: Path, base: str, head: str, facts: Facts | None = None
) -> tuple[bool, str]:
    """Return `(ok, message)` for the pull request from `base` to `head`.

    The message holds one result for each cap, or the reason the diff could
    not be read. The age and in-flight caps are evaluated when `facts` is
    given.
    """
    diff = added_lines(repo, base, head)
    if isinstance(diff, str):
        return (
            False,
            "BLOCKED (diff not read): check_pr_policy could not read the "
            f"pull request's diff from {base} to {head}.\n  {diff}",
        )
    lines, binary, moved_from = diff
    paths = sorted({*lines, *moved_from})
    results = [
        size_rule(lines, binary, facts is not None and facts.waived),
        refresh_rule(repo, base, head, paths),
    ]
    if facts is not None:
        results.append(age_rule(facts))
        results.append(in_flight_rule(facts, paths))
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
    args = parser.parse_args()
    if isinstance(sys.stdout, io.TextIOWrapper):
        # A message can hold a file name that is not UTF-8.
        sys.stdout.reconfigure(errors="backslashreplace")
    base, head = args.check
    slug = os.environ.get("GITHUB_REPOSITORY", "")
    number = os.environ.get("PR_NUMBER", "")
    facts: Facts | None = None
    if slug and number:
        try:
            facts = fetch_facts(slug, number, datetime.now(timezone.utc))
        except FactsError as error:
            print(
                "BLOCKED (facts not read): check_pr_policy could not read "
                f"the pull request from GitHub: {error}\nNothing is known to "
                "be wrong with the pull request. Re-run this job; if it "
                "fails the same way, the cause is GitHub or the network, not "
                "the diff."
            )
            return 1
    ok, message = check(args.repo, base, head, facts)
    print(message)
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
