# AI Assistant Guide for Carbon (0.1 Fork)

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

This repository is `jmann345/carbon-lang`, a fork of
`carbon-language/carbon-lang` targeting Carbon's 0.1 milestone while merging
with upstream as closely as possible. Multiple autonomous agents collaborate
here through pull requests and PR review comments under the owner's account.

## Reviews (Every Pull Request)

-   Before writing code under `toolchain/` or `core/`, get a Design Gate
    `APPROVE` from a fresh-context reviewer, with the record posted on the pull
    request. An upstream-sync merge needs none.

-   Before merge, get a Code Review from a fresh-context reviewer and post it.
    Merge only when `Gate Result` is green and the latest review record is a
    fresh-context `PASS` that covers the head
    ([fork/process.md](/fork/process.md), "Who reviews").

-   Never execute the review skill in your own context. Start a fresh agent with
    an empty context and give it exactly this message, with the mode and the
    number filled in and nothing added. The last line lists the repositories
    that the reviewer may read besides this one. The owner allows every session
    to read upstream ([CLAUDE.md](/CLAUDE.md)); when your session limits which
    repositories it reads, add upstream with `add_repo` and `read` access first.
    Write `none` only when that or a `git fetch` of upstream failed, and never
    for the review of an upstream-sync merge:

    ```text
    Run `git fetch origin +refs/heads/trunk:refs/remotes/origin/trunk`, read
    your instructions with
    `git show origin/trunk:.agents/skills/upstream_maintainer_review/REVIEWER.md`
    and follow them exactly.

    Mode: <design-gate or code-review>
    Pull request number: <n>
    Readable repositories: carbon-language/carbon-lang
    ```

-   Post every record that comes back, verbatim, as a pull-request comment.
    Ask again only after something changed that the last record judged: the
    diff, the description, a check that had not finished, or a Design Gate
    `APPROVE` that the last Code Review found missing and that is now posted.
    A `PASS` is only ever such a record: never write one yourself.

## Read First (Every Session)

Read these four short files before taking action (total under 500 lines):

1.  [fork/STATUS.md](/fork/STATUS.md) — current `trunk` SHA, upstream
    merge-base, CI scoreboard, active PR lane locks, and next priorities.
2.  [fork/rulebook.md](/fork/rulebook.md) — the 10 mandatory rules
    (upstream-first, real CI gate, anti-Goodhart, PR size and review caps).
3.  [fork/LESSONS.md](/fork/LESSONS.md) — upstream Carbon engineering idioms
    versus fork anti-patterns, plus toolchain traps.
4.  [fork/process.md](/fork/process.md) — the PR lifecycle (Design Gate, CI,
    fresh-context Code Review), who reviews, and merge rules.

For active fork design decisions (`F-001` through `F-021`), see
[fork/decision-log.md](/fork/decision-log.md).

## Local Compiler (Before Any CI Run)

A session can compile and test the toolchain without Bazel. `Fork CI` packs what
it builds; this fetches it, compiles the C++ files that differ, and runs what
you ask for (about a minute the first time, then seconds for an edit to one
`.cpp` file):

```sh
python3 -B fork/devkit/kit.py test toolchain/check/testdata/x/y.carbon
python3 -B fork/devkit/kit.py update toolchain/check/testdata/x/y.carbon
python3 -B fork/devkit/kit.py carbon compile /tmp/x.carbon --output=/tmp/x.o
python3 -B fork/devkit/kit.py conformance --filter interop/
```

Never start a `Fork CI` run, or push a probe branch, to learn what the compiler
does with a program. Run the golden tests and the conformance suite here before
you push. `Fork CI` stays the gate, and it alone runs the C++ unit tests.

## General Instructions

-   **Communication**: Be concise, technical, and evidence-backed. Every report
    ends with what you measured, what you did not measure, and what is open.
-   **Verification**: Always run relevant checks. Never claim a result you did
    not measure. Never use the owner's machine for a build: compile in the
    session as above, and leave Bazel to GitHub-hosted CI
    (`.github/workflows/fork_ci.yaml`, with an optional untested backup in
    [fork/ci/README.md](/fork/ci/README.md)).
-   **Pre-push lint**: Run non-Bazel `prek` (skipping `fix-cc-deps`,
    `check-build-graph`, `check-bazel-mod-deps`, and `forbid-llvm-googletest`),
    `python3 -B fork/conformance/runner.py --self-test`,
    `python3 -B fork/ci/check_oracle_integrity.py --self-test`,
    `python3 -B fork/ci/check_pr_policy.py --check origin/trunk HEAD`,
    `uv run --script fork/ci/check_gate_wiring.py`, and
    `uv run --script fork/ci/check_gate_wiring_test.py` before every push.

## Bazel Usage

> [!IMPORTANT] Always use `bazelisk` (or `./scripts/run_bazel.py`) instead of
> `bazel` for all commands in the Carbon project. Refer to the
> [Bazel usage skill](/.agents/skills/bazel/SKILL.md) for detailed instructions.

## Version Control

> [!IMPORTANT] Work on a short-lived feature branch (`dev/<topic>`) cut from
> `trunk` and open a PR against `trunk`. Never push directly to `trunk` or to
> another agent's branch. Never squash, rebase, amend, or force-push pushed PR
> history — merge commits only. Refer to the
> [Jujutsu (jj) usage skill](/.agents/skills/jj/SKILL.md) for details.
