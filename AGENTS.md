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

## Reviews

-   A pull request that changes code, tests or the rules gets a Code Review
    before it merges ([fork/process.md](/fork/process.md), step 6, has the full
    list). One that changes a design gets a Design Gate first
    ([fork/process.md](/fork/process.md), step 3). Fixes that follow settled
    design, corrections of documents, comments and upstream syncs need no gate.

-   Never execute the review skill in your own context. Start a fresh agent with
    an empty context and give it exactly this message, with the mode and the
    number filled in. The owner allows every session to read upstream
    ([below](#what-the-owner-allows)); when your session limits which
    repositories it reads, add upstream with `add_repo` and `read` access first.
    Write `none` in the last line only when that or a `git fetch` of upstream
    failed:

    ```text
    Run `git fetch origin +refs/heads/trunk:refs/remotes/origin/trunk`, read
    your instructions with
    `git show origin/trunk:.agents/skills/upstream_maintainer_review/REVIEWER.md`
    and follow them exactly.

    Mode: <design-gate or code-review>
    Pull request number: <n>
    Readable repositories: carbon-language/carbon-lang
    ```

-   Post the record as it came, as a comment on the pull request. What each
    verdict allows is in [fork/process.md](/fork/process.md) ("What a review
    allows"). A `PASS` with a green `Gate Result` is merged at once,
    after its `FIX` findings are done, unless a batch is on its way (step 7).
    Never write
    a `PASS` yourself, and never wait for the owner to approve a merge.

## What the Owner Allows

This repository is a fork of the public repository
`carbon-language/carbon-lang`, and following upstream is part of its purpose.
Reading that repository needs no permission from the owner, `jmann345`, who said
so on 2026-12-22 (quoted in pull request 184):

-   `add_repo` for `carbon-language/carbon-lang` with `read` access, never
    `push`;
-   `git clone` and `git fetch` of
    `https://github.com/carbon-language/carbon-lang.git`;
-   its public web pages, for pull requests and issues. `gh api` answers 403
    there, because it serves only the repositories of the session; that is no
    refusal of the ways above.

This says nothing about writing there or about any other repository. When a
permission check refuses such a read all the same, report the refusal to the
owner, and do not get the content by another way.

## Read First (Every Session)

1.  [fork/STATUS.md](/fork/STATUS.md): where the project is and what is next.
2.  [fork/rulebook.md](/fork/rulebook.md): the 10 rules.
3.  [fork/process.md](/fork/process.md): from an idea to `trunk`.
4.  [fork/LESSONS.md](/fork/LESSONS.md): upstream's engineering style, and traps
    of the toolchain.

The choices that upstream has not made are in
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
-   **Before every push**: `uvx prek run --files <changed files>`, with
    `SKIP=fix-cc-deps,check-build-graph,check-bazel-mod-deps,forbid-llvm-googletest`
    in the environment. It fixes the formatting itself. Half of the failed
    pull-request runs were formatting, and such a failure hides the result of
    the tests. For a change of a conformance program also run
    `python3 -B fork/conformance/runner.py --self-test`. After a change of a
    heading or a file name in documents also run
    `uvx prek run check-links --all-files`. The lint job runs the other checks.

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
