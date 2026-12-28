#!/usr/bin/env -S uv run --script
"""Checks that a compiler change fixes a root cause whose needs are met."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///

# `fork/causes.toml` lists the root causes that several known failures share,
# with those programs. A cause is open while one of its programs has a
# `// KNOWN-FAIL:` line; the list may name programs that pass by now. A known
# failure that it does not name is isolated.
#
# In every tree, each cause says what is wrong and where, its programs exist,
# and the causes that it needs are in the list, without a cycle.
#
# A pull request that adds a known failure names it in the list, under its cause
# or under `isolated`: somebody asked which one it is.
#
# In a pull request that changes the compiler (`toolchain/` or `core/`, without
# tests), one commit message has the trailer `Cause: <name>`, and
#   - the cause is in the list of the base: it was recorded, and reviewed,
#     before its fix;
#   - no cause that it needs, directly or not, is open;
#   - a program of the cause loses its `KNOWN-FAIL`, or a program that passes is
#     added;
#   - a new known failure of that cause shows that the cause is still there. So
#     a step towards the fix repairs more of them than it adds. Other defects
#     that it finds can be recorded with it;
#   - the list gets no new cause.
#
# `Cause: isolated` is for a defect that shares its cause with no other.
# `Cause: none` is for a change that no test can see: it changes no golden file
# and no conformance program.
#
# Upstream syncs and batches are exempt: a batch holds only pull requests that
# passed this check.
#
# Not covered: whether a cause is the true one, whether its needs are complete,
# and whether a defect is isolated. The review has to answer that.
#
# Usage:
#   check_causes.py [--repo DIR] --check BASE HEAD [--branch NAME]

import argparse
import re
import subprocess
import sys
import tomllib
from dataclasses import dataclass
from pathlib import Path
from typing import Any

LIST = "fork/causes.toml"
PROGRAMS = "fork/conformance/programs/"
COMPILER = ("toolchain/", "core/")
EXEMPT_BRANCHES = ("dev/upstream-sync-", "dev/batch-")
ISOLATED = "isolated"
NONE = "none"
FIELDS = {"what", "where", "needs", "programs"}
TRAILER_RE = re.compile(r"^Cause: *(\S+) *$", re.MULTILINE)


class CheckError(Exception):
    """The trees could not be read."""


@dataclass(frozen=True)
class Tree:
    """The causes and the conformance programs of one revision."""

    causes: dict[str, dict[str, Any]]
    # The cause of each program that the list names.
    listed: dict[str, str]
    # The cause of each known failure.
    failures: dict[str, str]
    # The programs that have to pass.
    passing: frozenset[str]


def git(repo: Path, *args: str) -> str:
    done = subprocess.run(
        ["git", "-C", str(repo), *args],
        capture_output=True,
        text=True,
        errors="surrogateescape",
        check=False,
    )
    if done.returncode != 0:
        raise CheckError(f"git {args[0]}: {done.stderr.strip()}")
    return done.stdout


def marked(repo: Path, revision: str, name: str) -> set[str]:
    """Return the programs that have a directive."""
    done = subprocess.run(
        ["git", "-C", str(repo), "grep", "-lz", f"^// {name}:", revision]
        + ["--", f"{PROGRAMS}*.carbon"],
        capture_output=True,
        text=True,
        check=False,
    )
    # The exit code is 1 when there is none.
    if done.returncode > 1:
        raise CheckError(f"git grep: {done.stderr.strip()}")
    found = done.stdout.split("\0")
    return {path.removeprefix(f"{revision}:") for path in found if path}


def read_tree(repo: Path, revision: str) -> Tree:
    causes: dict[str, dict[str, Any]] = {}
    if git(repo, "ls-tree", "--name-only", revision, "--", LIST):
        try:
            causes = tomllib.loads(git(repo, "show", f"{revision}:{LIST}"))
        except tomllib.TOMLDecodeError as error:
            raise CheckError(f"{LIST}: {error}") from error
    isolated = causes.pop(ISOLATED, {})
    listed = {
        PROGRAMS + program: name
        for name, cause in [*causes.items(), (ISOLATED, isolated)]
        for program in cause.get("programs", [])
    }
    failing = marked(repo, revision, "KNOWN-FAIL")
    failures = {path: listed.get(path, ISOLATED) for path in failing}
    programs = marked(repo, revision, "CONFORMANCE-BULLET")
    passing = programs - failing - marked(repo, revision, "SKIP")
    return Tree(causes, listed, failures, frozenset(passing))


def all_needs(causes: dict[str, dict[str, Any]], name: str) -> list[str]:
    """Return what a cause needs, directly or not, itself only in a cycle."""
    found: list[str] = []
    todo = [name]
    while todo:
        for need in causes.get(todo.pop(), {}).get("needs", []):
            if need not in found:
                found.append(need)
                todo.append(need)
    return found


def check_tree(tree: Tree) -> list[str]:
    errors = []
    for name, cause in tree.causes.items():
        if name == NONE:
            errors.append(f"{LIST}: `{name}` can't be the name of a cause")
        if set(cause) != FIELDS:
            errors.append(f"{LIST}: {name} needs {', '.join(sorted(FIELDS))}")
            continue
        if not (cause["what"] and cause["where"]):
            errors.append(f"{LIST}: {name} has to say what is wrong and where")
        needs = cause["needs"]
        if not isinstance(needs, list):
            errors.append(f"{LIST}: the needs of {name} are not a list")
            continue
        for need in needs:
            if need not in tree.causes:
                errors.append(f"{LIST}: {name} needs the unknown {need}")
    if errors:
        return errors
    for name in tree.causes:
        if name in all_needs(tree.causes, name):
            errors.append(f"{LIST}: {name} needs itself")
    errors += [
        f"{LIST}: there is no program {path}"
        for path in sorted(set(tree.listed) - set(tree.failures) - tree.passing)
    ]
    return errors


def is_test(path: str) -> bool:
    parts = path.split("/")
    return "testdata" in parts[:-1] or "_test." in parts[-1]


def check_change(repo: Path, base: str, head: str) -> list[str]:
    """Check a pull request; `base` is its merge base."""
    new = read_tree(repo, head)
    errors = check_tree(new)
    if errors:
        return errors
    old = read_tree(repo, base)
    added = sorted(set(new.failures) - set(old.failures))
    errors = [
        f"{path} is a new known failure. Name it in {LIST}, under the cause "
        f"that it shares with others or under `{ISOLATED}`."
        for path in added
        if path not in new.listed
    ]
    names = git(repo, "diff", "--name-only", "--no-renames", "-z", base, head)
    changed = [path for path in names.split("\0") if path]
    if not any(p.startswith(COMPILER) and not is_test(p) for p in changed):
        return errors

    messages = git(repo, "log", "--no-merges", "--format=%B", f"{base}..{head}")
    named = sorted(set(TRAILER_RE.findall(messages)))
    if len(named) != 1:
        return [
            "A change of the compiler needs one `Cause: <name>` trailer in its "
            f"commit messages, with a name from {LIST}, `{ISOLATED}` or "
            f"`{NONE}`. Found: {', '.join(named) or 'none at all'}."
        ]
    name = named[0]
    if name == NONE:
        seen = [
            path
            for path in changed
            if path.startswith(PROGRAMS)
            or (path.startswith(COMPILER) and "testdata" in path.split("/"))
        ]
        return [
            f"`Cause: {NONE}` is for a change that no test can see, and this "
            f"one changes {path}"
            for path in seen[:5]
        ]

    if name != ISOLATED:
        if name not in old.causes:
            return [
                f"{name} is not in {LIST} on the base. Record the cause and a "
                "program that shows it in a pull request of its own first."
            ]
        for need in all_needs(old.causes, name):
            still = sorted(p for p, c in new.failures.items() if c == need)
            if still:
                errors.append(
                    f"{name} needs {need}, which is still open: "
                    f"{len(still)} known failures, such as {still[0]}. Fix "
                    f"{need} first."
                )
    repaired = [
        path
        for path, cause in old.failures.items()
        if cause == name and path in new.passing
    ]
    if not repaired and not new.passing - old.passing - set(old.failures):
        errors.append(
            f"No known failure of {name} passes after this change, and no "
            "program that passes is added."
        )
    left = [path for path in added if new.failures[path] == name]
    if name != ISOLATED and left and len(left) >= len(repaired):
        errors.append(
            f"This change repairs {len(repaired)} known failures of {name} and "
            f"adds {len(left)}, such as {left[0]}, so the cause is still "
            "there. Fix those too, or record them first in a pull request of "
            "their own."
        )
    errors += [
        f"{cause} is a new cause in a change of the compiler. Record it in a "
        "pull request of its own first."
        for cause in sorted(set(new.causes) - set(old.causes))
    ]
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--repo", type=Path, default=Path(__file__).resolve().parents[2]
    )
    parser.add_argument(
        "--check", nargs=2, metavar=("BASE", "HEAD"), required=True
    )
    parser.add_argument("--branch", default="")
    args = parser.parse_args()
    if args.branch.startswith(EXEMPT_BRANCHES):
        print("OK: root causes (a sync or a batch).")
        return 0
    base, head = args.check
    try:
        merge_base = git(args.repo, "merge-base", base, head).strip()
        errors = check_change(args.repo, merge_base, head)
    except CheckError as error:
        errors = [str(error)]
    for error in errors:
        print(f"BLOCKED (root cause): {error}")
    if not errors:
        print("OK: root causes.")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
