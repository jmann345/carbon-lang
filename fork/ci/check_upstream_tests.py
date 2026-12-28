#!/usr/bin/env python3
"""Run upstream's own golden tests, unmodified, on the fork's compiler.

The fork edits upstream's golden files when its output differs, so a green test
run doesn't show how far the fork is from upstream. This check does. It puts
the `testdata` directories of the last merged upstream commit into the
checkout, lets the compiler write its own output into them, and compares all of
it but generated code with `fork/upstream_tests.txt`, which holds each known
difference:

    <file> <hash> text
    <file> <hash> errors +<DiagnosticId>*<n> -<DiagnosticId>*<n> # <reason>

The hash is one of every line of output that differs, with the source lines
that it stands above and points to, so any other difference in a recorded file
fails too. `text`: output differs, but no error with a `[DiagnosticId]` appears
or vanishes. The errors of the language server have none. `errors`: other
errors than upstream's, with a reason, counted for each source line, so that
one which moves to another line is both `+` and `-`. A difference that is not
in the record, or a record without a difference, fails. So does any difference
in a file that no command may update (`NOAUTOUPDATE`), and a test that cannot
run.

Whether a test succeeds is not compared: the fork's own golden tests do that.

Files where only the dumped or generated code differs are counted and not
judged: the fork's own golden files and the conformance suite cover that.

The command that updates the golden files runs in the checkout, which has to be
clean and is restored afterwards:

    check_upstream_tests.py [--write] -- python3 -B fork/devkit/kit.py update

`--write` updates the record; the reason of an `errors` line that is new or
changed starts with `TODO`, which the check refuses.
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
# What `file_test` prints for a file that no command may update, and for a test
# that it cannot run. It exits with 0 all the same.
PROBLEM = re.compile(
    r"^\S+/testdata/\S+: |is NOAUTOUPDATE and its output doesn't match"
)
# Standard output is a dump of generated code in these tests. In all others it
# is compared too: it is what the language server or the formatter answers, for
# example.
DUMPS = (
    "toolchain/check/",
    "toolchain/driver/testdata/compile/optimize/",
    "toolchain/driver/testdata/compile/target_cpu.carbon",
    "toolchain/driver/testdata/stdin.carbon",
    "toolchain/lower/",
)
POSITION = re.compile(r"\[\[@LINE([+-]\d+)?\]\]")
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


def messages(file: str, text: str) -> dict[int, list[str]]:
    """Return the output above each source line, by the number of the line.

    An update changes only `CHECK` lines, so the numbers of two versions agree.
    The position in a message is relative to its `CHECK` line, and becomes the
    number of the source line that it means.
    """
    is_dump = file.startswith(DUMPS)
    lines = text.splitlines()
    sources = []
    source = 0
    for line in lines:
        sources.append(source)
        source += "// CHECK:" not in line
    found: dict[int, list[str]] = collections.defaultdict(list)
    for i, line in enumerate(lines):
        if "// CHECK:" in line and not (is_dump and "// CHECK:STDOUT:" in line):
            found[sources[i]].append(
                POSITION.sub(
                    lambda m, i=i: f"[[{sources[i + int(m[1] or 0)]}]]", line
                )
            )
    return found


def describe(file: str, old: str, new: str) -> str:
    """Return the kind of the difference between two versions of a file."""
    before, after = messages(file, old), messages(file, new)
    errors: collections.Counter[str] = collections.Counter()
    changed = []
    for source in sorted(before.keys() | after.keys()):
        lines = before.get(source, []), after.get(source, [])
        if lines[0] == lines[1]:
            continue
        changed.append((source, *lines))
        lost, gained = (
            collections.Counter(
                m[1] for line in side if (m := DIAGNOSTIC.search(line))
            )
            for side in lines
        )
        errors.update({f"-{name}": n for name, n in (lost - gained).items()})
        errors.update({f"+{name}": n for name, n in (gained - lost).items()})
    if not changed:
        return "code"
    digest = hashlib.sha256(repr(changed).encode()).hexdigest()[:12]
    if not errors:
        return f"{digest} text"
    counts = (f"{name}*{n}" for name, n in sorted(errors.items()))
    return f"{digest} errors {' '.join(counts)}"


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
        elif " errors " in new and (not reason or reason.startswith("TODO")):
            problems.append(f"{file}: the record gives no reason")
    return problems


def render(record: dict[str, tuple[str, str]], found: dict[str, str]) -> str:
    lines = []
    for file, kind in sorted(found.items()):
        old, reason = record.get(file, ("", ""))
        if " errors " in kind:
            if old != kind:
                reason = f"TODO {reason}".strip()
            kind += f" # {reason or 'TODO'}"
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
        if problems := [
            x for x in done.stdout.split("\n") if PROBLEM.search(x)
        ]:
            sys.exit("\n".join(problems))
        names = git("diff", "--name-only", "--", *theirs).splitlines()
        return {
            name: describe(
                name,
                git("show", f"{commit}:{name}"),
                Path(name).read_text("utf-8"),
            )
            for name in names
        }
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
    kinds = collections.Counter(
        next(n for n in ("errors", "text", "code") if n in k.split())
        for k in found.values()
    )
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
