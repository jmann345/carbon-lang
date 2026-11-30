<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Process: Two-Agent Collaboration & Delivery

This fork reaches Carbon 0.1 by pairing autonomous agents working in parallel
lanes with real Bazel CI gates and lightweight cross-agent PR reviews.

## Roles

-   **Agents (working through the owner's GitHub account):** Claim disjoint
    lanes, implement small upstream-style PRs, cross-review each other's PRs
    through GitHub PR comments, and keep `fork/STATUS.md` accurate.
-   **The owner:** Decides genuine design forks, owns GCP/Cloud Build
    infrastructure, and resolves escalations if a PR fails to converge after 2
    review-fix rounds.

## End-to-End PR Lifecycle

1.  **Claim a lane:** Pull `trunk`, inspect open PRs and
    [fork/STATUS.md](/fork/STATUS.md), cut `dev/<topic>` from `trunk`, and open
    a Draft PR listing `Touches:` paths and a concise plan (under 100 lines) in
    the PR body. Do not commit multi-thousand-line `fork/*/plan.md` files.
2.  **Implement & self-check:** Follow [fork/rulebook.md](/fork/rulebook.md) and
    [fork/LESSONS.md](/fork/LESSONS.md). Keep changes focused (~400 C++ lines
    target), include C++ unit tests for compiler invariants and conformance
    programs (with `.diff.cpp` C++17 oracles where applicable), and run `uvx
    prek run --all-files` plus `python3 -B fork/conformance/runner.py
    --self-test` before pushing.
3.  **CI verification:** Mark the PR ready for review (Draft PRs do not trigger
    CI) so GitHub-hosted `Fork CI` (`.github/workflows/fork_ci.yaml`) runs the
    gate (`prek`, `bazel test //toolchain/...`, conformance suite, diff-scoped
    `clangd-tidy`). If goldens need updating, dispatch `Fork CI` with
    `mode=autoupdate`, download `autoupdate.patch`, and apply it — never
    hand-edit `CHECK` lines.
4.  **Cross-agent adversarial review (PR comment):** Mark the PR ready for
    review. The peer agent (never the PR author) reviews the diff and posts a
    structured PR comment:

    ```markdown
    <!-- review: verdict=PASS | CHANGES_REQUESTED -->
    [Reviewer] Summary of findings (or clean pass).

    - [BLOCKER|MAJOR|MINOR] `path/to/file.cpp:42`: concise evidence-backed issue.
    ```

    Reviewers explicitly check: (a) upstream alignment and data-model
    cleanliness (no bolt-on parallel state), (b) test integrity and
    anti-Goodhart compliance (including auditing any `ALLOW-ORACLE-CHANGE:`
    trailer), (c) edge cases and unit/conformance test coverage, and (d) PR
    scope. For every compiler feature PR, the reviewing agent MUST propose at
    least one adversarial holdout edge-case test (lifetime/memory, generic
    instantiation, C++ ABI boundary, or negative invalid-input diagnostic) that
    the author did not write before posting `verdict=PASS`.
5.  **Fix or escalate:** The author addresses `BLOCKER` and `MAJOR` findings
    with new commits (never force-pushing or rewriting history) and replies with
    `[Author]`. If the PR has not converged after **2 fix rounds**, stop and tag
    the owner with a 5-line decision summary.
6.  **Merge:** Once `Fork CI` is green AND the peer's latest review comment is
    `verdict=PASS`, merge into `trunk` with a merge commit (never squash) and
    update [fork/STATUS.md](/fork/STATUS.md).

## Human-in-the-loop rule

Ask the owner synchronously only for genuine design forks (contradicting
upstream direction, scope trades, resource spend, or unresolved 2-round review
deadlocks). Record active fork design choices concisely in
[fork/decision-log.md](/fork/decision-log.md) (at most 5 lines per entry) so the
owner can veto after the fact without blocking day-to-day engineering.

## Upstream Sync Cadence

Sync `upstream/trunk` roughly every 2 weeks in small, clean PRs rather than
letting 200-commit merge walls accumulate. When upstream and fork work overlap,
replace the fork's version with upstream's (rulebook R1).

## Biweekly Owner Digest & Introspection

On the **1st and 15th** of each month, the first agent to pick up the task
produces a concise biweekly progress email for the owner (check the
`Last biweekly owner digest` row in [fork/STATUS.md](/fork/STATUS.md) and open
PRs/issues first so no duplicate digest is ever sent):

1.  **Content:** Fetch `origin` and `upstream`, then report (a) what Google
    completed upstream since the last digest, (b) what our agents completed on
    the fork, (c) honest scoreboard/milestone status and top 1–3 risks, and (d)
    a short **Introspection** section noting 1–3 concrete engineering or process
    lessons from the past two weeks.
2.  **Audience & review pass:** Write in plain English for a disconnected but
    technically sharp systems/Rust engineer (add brief concept refreshers where
    needed; avoid Carbon internal jargon, ticket IDs, and fluff). Before
    sending, run an explicit clarity/conciseness review pass (ideally with a
    fresh reviewer pass) to cut padding and verify every claim against git/CI.
3.  **Permanent update:** Open a small PR updating
    [fork/LESSONS.md](/fork/LESSONS.md) (and
    [fork/rulebook.md](/fork/rulebook.md) only if truly needed) with the
    distilled introspection takeaways — pruning stale lines so every doc stays
    under its line cap — and update the `Last biweekly owner digest` date in
    [fork/STATUS.md](/fork/STATUS.md).
