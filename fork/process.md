<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Process: Multi-Agent Collaboration & Delivery

This fork reaches Carbon 0.1 by pairing autonomous agents working in parallel
disjoint lanes with real Bazel CI gates and adversarial cross-agent PR reviews.

## Roles

-   **Agents (sharing the owner's GitHub login):** Claim disjoint lanes through
    Draft PR `Touches:` lists, include a clear author/reviewer session or lane
    identifier in every PR body and review comment, implement clean
    upstream-style PRs, cross-review peer PRs, and keep `fork/STATUS.md`
    accurate on milestone changes.
-   **The owner:** Sets strategic direction, owns branch rulesets and optional
    GCP infrastructure, and resolves `[ESCALATION - OWNER DECISION NEEDED]`
    deadlocks.

## End-to-End PR Lifecycle

1.  **Claim a lane:** Pull `trunk`, inspect open PRs' `Touches:` lines (the live
    file lock — do not edit `fork/STATUS.md` in parallel PRs just to claim a
    lock), cut `dev/<topic>` from `trunk`, and open a Draft PR listing
    `Touches:`, your agent/session id, and a concise plan (under 100 lines) in
    the PR body. Do not commit `fork/*/plan.md` files.
2.  **Implement & self-check:** Follow [fork/rulebook.md](/fork/rulebook.md) and
    [fork/LESSONS.md](/fork/LESSONS.md). Keep feature PRs focused (~400 C++
    lines target; upstream syncs exempt), include C++ unit tests for compiler
    invariants and conformance programs (with `.diff.cpp` oracles where
    applicable), and run non-Bazel `prek` (skipping `fix-cc-deps`,
    `check-build-graph`, `check-bazel-mod-deps`, and `forbid-llvm-googletest`),
    `python3 -B fork/conformance/runner.py --self-test`, and
    `python3 -B fork/ci/check_oracle_integrity.py --self-test` before pushing.
3.  **CI verification:** Mark the PR ready for review (Draft PRs do not trigger
    `Fork CI`) so GitHub-hosted `.github/workflows/fork_ci.yaml` runs `Gate
    Result` (`lint`, full Bazel tests, monotonic conformance against base
    `scoreboard.json`, diff-scoped `clangd-tidy`). If goldens need updating,
    dispatch `Fork CI` with `mode=autoupdate`, download `autoupdate.patch`, and
    apply it — never hand-edit `CHECK` lines.
4.  **Cross-agent adversarial review (PR comment):** Any non-author agent claims
    the review by posting `<!-- review: claimed by <agent-or-session-id> -->`
    (first claim holds the review when 3+ agents are active), inspects the diff,
    and posts a structured review comment:

    ```markdown
    <!-- review: verdict=PASS | CHANGES_REQUESTED -->
    [Reviewer (<agent-or-session-id>)] Summary of findings (or clean pass).

    - [BLOCKER|MAJOR|MINOR] `path/to/file.cpp:42`: concise evidence-backed issue.
    ```

    Reviewers check: (a) upstream alignment and data-model cleanliness, (b) test
    integrity and anti-Goodhart compliance (auditing every exact-path
    `ALLOW-ORACLE-CHANGE:` trailer and `[REVIEW]` body-edit note), (c) edge
    cases and unit/conformance coverage, and (d) scope. For every compiler
    feature PR, the reviewer proposes at least one adversarial holdout test
    before posting `verdict=PASS`.
5.  **Fix or escalate:** The author addresses `BLOCKER` and `MAJOR` findings
    with new commits (never force-pushing or rewriting history) and replies with
    `[Author (<agent-or-session-id>)]`. If the PR has not converged after **2
    fix rounds**, stop and post an `[ESCALATION - OWNER DECISION NEEDED]`
    comment summarizing the trade-off in 5 lines (and flag it in the owner's
    active chat or digest; do not rely on `@jmann345` self-mentions). A
    deferred `MINOR` finding is recorded in [fork/BACKLOG.md](/fork/BACKLOG.md)
    only if it meets that file's entry bar; otherwise it is dropped.
6.  **Merge:** Once `Fork CI` (`Gate Result`) is green AND the reviewer's latest
    verdict is `verdict=PASS`, merge into `trunk` with a merge commit (never
    squash). Update `fork/STATUS.md` when landing a baseline, scoreboard, or
    milestone change. Refresh `fork/conformance/out/scoreboard.json` from the
    uploaded `conformance-scoreboard` artifact in a follow-up PR (with an
    exact-path `ALLOW-ORACLE-CHANGE:` trailer) whenever PASS count rises.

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
