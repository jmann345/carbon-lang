#!/usr/bin/env python3
"""Run upstream's own golden tests, unmodified, on the fork's compiler.

The fork edits upstream's golden files when its output differs, so a green test
run doesn't show how far the fork is from upstream. This check does. It puts
the `testdata` directories of the last merged upstream commit into the
checkout, lets the compiler write its own output into them, and compares the
messages with `fork/upstream_tests.txt`, which holds each known difference:

    <file> text <hash of the messages that differ>
    <file> errors +<DiagnosticId>*<n> -<DiagnosticId>*<n> # <reason>
    <file> unwritten # <reason>

`text`: messages differ, but not which errors there are. `errors`: other errors
than upstream's, with a reason, counted for each source line, so that one which
moves to another line is both `+` and `-`. `unwritten`: the output differs, and
the file says that no command may update it (`NOAUTOUPDATE`). A difference that
is not in the record, or a record without a difference, fails.

Files where only the dumped or generated code differs are counted and not
judged: the fork's own golden files and the conformance suite cover that.

The command that updates the golden files runs in the checkout, which has to be
clean and is restored afterwards:

    check_upstream_tests.py [--write] -- python3 -B fork/devkit/kit.py update

`--write` updates the record; a new `errors` line gets the reason `TODO`, which
the check refuses.
"""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

import argparse
import collections
import hashlib
import re
import subprocess
import sys
from pathlib import Path

RECORD = "fork/upstream_tests.txt"
HEADER = """\
# Part of the Carbon Language project, under the Apache License v2.0 with LLVM
# Exceptions. See /LICENSE for license information.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# How the output of the fork's compiler differs from upstream's golden tests.
# Written by fork/ci/check_upstream_tests.py --write, except for the reasons.
"""
NEEDS_REASON = ("errors", "unwritten")
UNWRITTEN = re.compile(r"^`(.+)` is NOAUTOUPDATE and its output doesn't", re.M)
DIAGNOSTIC = re.compile(r"CHECK:STDERR:.*\[([A-Z]\w+)\]\s*$")


def git(*args: str) -> str:
    return subprocess.check_output(["git", *args], text=True)


def upstream_commit() -> str:
    """Return the upstream commit that the fork merged last."""
    found = git(
        "log", "-1", "--merges", "--grep=^Merge upstream", "--format=%P"
    ).split()
    if len(found) != 2:
        sys.exit("No merge of upstream in the history: fetch all of it")
    return found[1]


def testdata(commit: str) -> list[str]:
    """Return the directories with golden tests of a commit."""
    files = git("ls-tree", "-r", "--name-only", commit, "--", "toolchain")
    found = re.findall(r"^(.*?/testdata)/", files, re.M)
    return sorted(set(found))


def describe(diff: str) -> str:
    """Return the kind of a file's difference, from a diff with all lines."""
    errors: collections.Counter[str] = collections.Counter()
    # The messages between two lines of source belong to the second one.
    here: collections.Counter[str] = collections.Counter()
    messages = []
    for line in [*diff.splitlines(), " end"]:
        if "// CHECK:" not in line and not line.startswith(("+++", "---")):
            for name, n in here.items():
                if n:
                    errors["+-"[n < 0] + name] += abs(n)
            here.clear()
        if line[:1] not in "+-" or "CHECK:STDERR:" not in line:
            continue
        # Otherwise only the position of a message changed.
        if "[[@LINE" not in line:
            messages.append(line)
        if found := DIAGNOSTIC.search(line):
            here[found[1]] += 1 if line[0] == "+" else -1
    if errors:
        found = (f"{name}*{n}" for name, n in sorted(errors.items()))
        return "errors " + " ".join(found)
    if messages:
        digest = hashlib.sha256("\n".join(messages).encode()).hexdigest()
        return f"text {digest[:12]}"
    return "code"


def parse(text: str) -> dict[str, tuple[str, str]]:
    """Return the kind and the reason for each file of a record."""
    record = {}
    for line in text.splitlines():
        if line and not line.startswith("#"):
            entry, _, reason = line.partition(" # ")
            file, _, kind = entry.partition(" ")
            record[file] = (kind, reason.strip())
    return record


def compare(
    record: dict[str, tuple[str, str]], found: dict[str, str]
) -> list[str]:
    """Return what is wrong with the record."""
    problems = []
    for file in sorted(record.keys() | found.keys()):
        old, reason = record.get(file, ("no difference", ""))
        new = found.get(file, "no difference")
        if old != new:
            problems.append(f"{file}: recorded: {old}; now: {new}")
        elif new.startswith(NEEDS_REASON) and reason in ("", "TODO"):
            problems.append(f"{file}: the record gives no reason")
    return problems


def render(record: dict[str, tuple[str, str]], found: dict[str, str]) -> str:
    lines = []
    for file, kind in sorted(found.items()):
        old, reason = record.get(file, ("", ""))
        if kind.startswith(NEEDS_REASON):
            kind += f" # {reason if old == kind and reason else 'TODO'}"
        lines.append(f"{file} {kind}\n")
    return HEADER + "".join(lines)


def measure(commit: str, command: list[str]) -> dict[str, str]:
    """Return the kind of difference for each upstream file that has one."""
    if git("status", "--porcelain", "--", "toolchain"):
        sys.exit("toolchain/ has uncommitted changes, which this would lose")
    ours, theirs = testdata("HEAD"), testdata(commit)
    try:
        git("rm", "-rq", "--", *ours)
        git("checkout", commit, "--", *theirs)
        done = subprocess.run(
            command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True
        )
        if done.returncode:
            # The compiler crashed, and the tests after that did not run.
            print(done.stdout)
            sys.exit(f"The update failed with exit code {done.returncode}")
        names = git("diff", "--name-only", "--", *theirs).splitlines()
        found = {f: describe(git("diff", "-U999999", "--", f)) for f in names}
        return found | dict.fromkeys(
            UNWRITTEN.findall(done.stdout), "unwritten"
        )
    finally:
        git("rm", "-rqf", "--ignore-unmatch", "--", *theirs)
        git("checkout", "HEAD", "--", *ours)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    parser.add_argument("command", nargs="+", help="updates the golden files")
    options = parser.parse_args()
    path = Path(RECORD)
    record = parse(path.read_text("utf-8")) if path.exists() else {}
    commit = upstream_commit()
    found = measure(commit, options.command)
    if not found:
        # The fork has features that upstream lacks, so this is no result.
        sys.exit("No file differs: the command did not update the tests")
    kinds = collections.Counter(k.split()[0] for k in found.values())
    print(f"Upstream {commit[:12]}: {dict(sorted(kinds.items()))}")
    found = {f: k for f, k in found.items() if k != "code"}
    if options.write:
        path.write_text(render(record, found), "utf-8")
        return 0
    problems = compare(record, found)
    if problems:
        print("\n".join(problems))
        print(f"{RECORD} is out of date: explain or fix each difference.")
    return bool(problems)


if __name__ == "__main__":
    sys.exit(main())
