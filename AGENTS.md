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

## Review Lifecycle (Every Pull Request)

-   Before writing code under `toolchain/` or `core/`, get a Design Gate from a
    fresh-context reviewer and post it on the pull request.
-   Before merge, get a Code Review of the current diff from a fresh-context
    reviewer and post it. A changed diff needs a new one.
-   Never execute the review skill in your own context. Spawn the
    `upstream-maintainer-review` subagent (or an equivalent fresh sub-agent)
    with only the mode and the pull-request number; post its output verbatim.
-   `Gate Result` is required by the `trunk` ruleset and fails without these
    records. When it fails for that reason, do what its message says.

## Read First (Every Session)

Read these four short files before taking action (under 500 lines total):

1.  [fork/STATUS.md](/fork/STATUS.md) — current `trunk` SHA, upstream
    merge-base, CI scoreboard, active PR lane locks, and next priorities.
2.  [fork/rulebook.md](/fork/rulebook.md) — the 10 mandatory rules
    (upstream-first, conformance as regression net only, real CI gate,
    anti-Goodhart, blockers-first, WIP cap, Design Gate, and PR size limits).
3.  [fork/LESSONS.md](/fork/LESSONS.md) — upstream Carbon engineering idioms
    versus fork anti-patterns, plus toolchain traps.
4.  [fork/process.md](/fork/process.md) — separated Architect → Hostile Upstream
    Maintainer → Implementer → Hostile Code Review lifecycle and merge rules.

The fresh-context reviewer, never the author, executes
[upstream_maintainer_review](/.agents/skills/upstream_maintainer_review/SKILL.md)
verbatim. For active fork design decisions (`F-001` through `F-021`), see
[fork/decision-log.md](/fork/decision-log.md).

## General Instructions

-   **Scope from design docs, not conformance `SKIP`s**: `fork/conformance/` is
    a regression net only. Scope every compiler/stdlib PR from `/docs/design/`,
    `/proposals/`, and real compiler invariants, after checking
    `python3 -B fork/ci/check_blockers_first.py --status`.
-   **Communication**: Be concise, technical, and evidence-backed. Every report
    ends with what you measured, what you did not measure, and what is open.
-   **Verification**: Always run relevant checks. Never claim a result you did
    not measure. Never use the owner's machine for heavy C++/LLVM/Bazel builds;
    use GitHub-hosted CI (`.github/workflows/fork_ci.yaml`, with optional
    untested GCP Cloud Build fallback in
    [fork/ci/README.md](/fork/ci/README.md)).
-   **Pre-push lint**: Run non-Bazel `prek` (skipping `fix-cc-deps`,
    `check-build-graph`, `check-bazel-mod-deps`, and `forbid-llvm-googletest`),
    `python3 -B fork/conformance/runner.py --self-test`,
    `python3 -B fork/ci/check_oracle_integrity.py --self-test`, and
    `python3 -B fork/ci/check_blockers_first.py --self-test` before every push.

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
