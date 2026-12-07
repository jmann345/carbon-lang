<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Process: Multi-Agent Collaboration & Delivery

This fork reaches Carbon 0.1 by pairing autonomous agents working in parallel
disjoint lanes with real Bazel CI gates and adversarial cross-agent PR reviews.

## Roles

Work on `toolchain/` and `core/` is strictly separated into adversarial roles
so no single agent both designs and approves its own shortcuts:

-   **Architect:** Reads `docs/design/`, `proposals/`, and existing SemIR /
    `core/` code (never reverse-engineering from `fork/conformance/`), scopes a
    data-model-first Design Brief, and decomposes work into small upstream-sized
    prerequisite PRs (~400 C++ lines max).
-   **Hostile Upstream Maintainer (isolated fresh context):** Executes
    [upstream_maintainer_review](/.agents/skills/upstream_maintainer_review/SKILL.md)
    verbatim with zero attachment to shipping speed. Runs at TWO gates:
    `mode=design-gate` (before implementation) and `mode=code-review` (before
    merge). Defaults to rejection (`REDESIGN_FROM_SCRATCH` or
    `SPLIT_INTO_PREREQUISITES`) whenever the root architecture is weak.
-   **Implementer:** Executes the Design-Gate-approved plan with C++ invariant
    unit tests (`*_test.cpp`) and minimal `file_test` coverage.
-   **The owner:** Sets strategic direction, owns branch rulesets and optional
    GCP infrastructure, and resolves `[ESCALATION - OWNER DECISION NEEDED]`
    deadlocks.

## End-to-End PR Lifecycle

1.  **Check blockers, WIP cap, and claim a lane:** Run
    `python3 -B fork/ci/check_blockers_first.py --status`. Resolve active P0/P1
    repository blockers and topological DAG prerequisites first, and keep at
    most 2 active non-draft feature PRs open at once. Pull `trunk`, inspect open
    PRs' `Touches:` lines, cut `dev/<topic>` from `trunk`, and open a Draft PR
    with `Touches:`, agent/session ID, and a concise **Design Brief** (<100
    lines) citing real `docs/design/`, `proposals/`, `toolchain/`, or `core/`
    paths. Do not commit `fork/*/plan.md` files.
2.  **Mandatory Pre-Implementation Design Gate (`toolchain/` and `core/`):**
    Before writing compiler/stdlib code (upstream syncs exempt), invoke an
    independent fresh-context Hostile Upstream Maintainer executing
    [upstream_maintainer_review](/.agents/skills/upstream_maintainer_review/SKILL.md)
    in `mode=design-gate`. Post its exact output on the Draft PR. Do not start
    implementation until `<!-- design-gate: verdict=APPROVE -->` with Pass 0
    `A1`–`A8` all `PASS` is recorded. If the verdict is
    `SPLIT_INTO_PREREQUISITES`, add the prerequisite nodes to
    `fork/blockers.json` and build them first.
3.  **Implement & self-check:** Follow [fork/rulebook.md](/fork/rulebook.md) and
    [fork/LESSONS.md](/fork/LESSONS.md). Keep feature PRs small (~400 C++ lines
    target), add C++ `*_test.cpp` unit tests alongside minimal `file_test`
    coverage (using `fork/conformance/` as a regression net only), and run
    non-Bazel `prek` (skipping `fix-cc-deps`, `check-build-graph`,
    `check-bazel-mod-deps`, and `forbid-llvm-googletest`),
    `python3 -B fork/conformance/runner.py --self-test`,
    `python3 -B fork/ci/check_oracle_integrity.py --self-test`, and
    `python3 -B fork/ci/check_blockers_first.py --self-test` before pushing.
4.  **CI verification:** Mark the PR ready for review (Draft PRs do not trigger
    `Fork CI`) so GitHub-hosted `.github/workflows/fork_ci.yaml` runs `Gate
    Result` (`lint` including oracle, blockers-first, Design Gate, and WIP
    guards; full Bazel tests; monotonic conformance; diff-scoped `clangd-tidy`).
    If goldens need updating, dispatch `Fork CI` with `mode=autoupdate`,
    download `autoupdate.patch`, and apply it — never hand-edit `CHECK` lines.
5.  **Hostile Upstream Maintainer Code Review (PR comment):** An independent
    fresh-context reviewer claims the review with
    `<!-- review: claimed by <agent-or-session-id> -->`, executes
    [upstream_maintainer_review](/.agents/skills/upstream_maintainer_review/SKILL.md)
    verbatim in `mode=code-review` (Pass 0 short-circuit first, then Pass 1
    empirical checklist and at least one concrete adversarial holdout test for
    compiler feature PRs), and posts its exact structured verdict comment
    (`<!-- review: verdict=PASS | REVISE | SPLIT_INTO_PREREQUISITES | REDESIGN_FROM_SCRATCH -->`).
6.  **Redesign, revise, or escalate:**
    -   If the verdict is `REDESIGN_FROM_SCRATCH` or `SPLIT_INTO_PREREQUISITES`,
        rulebook R6 forbids merging and `Fork CI` hard-fails on the next push or
        workflow re-run until the flawed patch is discarded, re-approached from
        the ground up (or prerequisites added to `fork/blockers.json`), and
        cleared by a fresh Design Gate approval.
    -   If the verdict is `REVISE`, address `BLOCKER` and `MAJOR` findings with
        new commits (never force-pushing) and reply with
        `[Author (<agent-or-session-id>)]`. Cap at **2 fix rounds**; if not
        converged, post `[ESCALATION - OWNER DECISION NEEDED]` with a 5-line
        decision summary.
7.  **Merge & deep-verify:** Once `Fork CI` (`Gate Result`) is green AND the
    hostile reviewer's latest verdict is `<!-- review: verdict=PASS -->`, merge
    into `trunk` with a merge commit (never squash). Dispatch `Fork CI`
    `mode=deep-verify` (ASan, `-c opt`, `-O2` conformance, macOS ARM64) on
    `trunk` after significant merges and log any failure immediately as a P0
    blocker in `fork/blockers.json`. Update `fork/STATUS.md` on milestone
    changes and refresh `fork/conformance/out/scoreboard.json` from CI artifacts
    (with an exact-path `ALLOW-ORACLE-CHANGE:` trailer) when PASS count rises.

## Human-in-the-loop rule

Ask the owner synchronously only for genuine design forks contradicting upstream
direction, resource spend, or unresolved 2-round review deadlocks. For unsettled
upstream binary choices, separate mechanism from policy behind a narrow
swappable boundary (rulebook R1), record the choice concisely in
[fork/decision-log.md](/fork/decision-log.md), and keep moving.

## Upstream Sync Cadence

Sync `upstream/trunk` roughly every 2 weeks in clean staging PRs. When upstream
and fork work overlap, replace the fork's version with upstream's (rulebook R1).
After any sync that adds an upstream workflow file under `.github/workflows/`,
add the filename to `fork/ci/tracked_workflows.txt` in the PR and run
`gh workflow list --all` followed by `gh workflow disable` on every workflow
other than `Fork CI` immediately after merge.

## Biweekly Owner Digest & Introspection

On the **1st and 15th** of each month, the first agent to pick up the task
produces a concise biweekly progress digest for the owner (check the
`Last biweekly owner digest` row in [fork/STATUS.md](/fork/STATUS.md) and open
PRs first so no duplicate digest is ever sent; GitHub Issues are disabled on
this fork):

1.  **Content:** Fetch `origin` and `upstream`, then summarize (a) what Google
    completed upstream since the last digest, (b) what our agents completed on
    the fork, (c) honest scoreboard/milestone status and top 1–3 risks, and (d)
    a short **Introspection** section noting 1–3 concrete engineering or process
    lessons from the past two weeks.
2.  **Audience & review pass:** Write in plain English for a disconnected but
    technically sharp systems/Rust engineer (include brief concept refreshers;
    avoid Carbon internal jargon, ticket IDs, and fluff). Before delivering, run
    an explicit clarity/conciseness review pass to cut padding and verify every
    number against git/CI.
3.  **Delivery & permanent update:** Deliver through the owner's configured
    email transport (or post in owner chat / digest PR when email transport is
    not configured), and open a small PR updating
    [fork/LESSONS.md](/fork/LESSONS.md) with the distilled introspection
    takeaways (pruning stale lines to stay under 150 lines) plus updating the
    `Last biweekly owner digest` date in [fork/STATUS.md](/fork/STATUS.md).
