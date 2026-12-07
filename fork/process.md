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
    `SPLIT_INTO_PREREQUISITES`) whenever the root architecture is weak. Always
    a freshly spawned agent, never the author's own session:
    [Reviewer selection and round caps](#reviewer-selection-and-round-caps).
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
    Before writing compiler/stdlib code (upstream syncs exempt), spawn the
    fresh-context reviewer
    ([Reviewer selection and round caps](#reviewer-selection-and-round-caps))
    with only `mode=design-gate` and the PR number; it executes
    [upstream_maintainer_review](/.agents/skills/upstream_maintainer_review/SKILL.md).
    Post its exact output on the Draft PR. Do not start implementation until
    `<!-- design-gate: verdict=APPROVE -->` with Pass 0 `A1`–`A8` all `PASS` is
    recorded. If the verdict is `SPLIT_INTO_PREREQUISITES`, add the prerequisite
    nodes to `fork/blockers.json` and build them first. `Fork CI` sees only that
    a record exists when it runs, not that it came before the code.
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
    `Fork CI`) so GitHub-hosted `.github/workflows/fork_ci.yaml` runs
    `Gate Result` (`lint` including oracle, blockers-first, Design Gate, WIP and
    Code Review record guards; full Bazel tests; monotonic conformance;
    diff-scoped `clangd-tidy`). The first run on a new diff fails the Code
    Review record guard by design, and its message is the instruction for
    step 5. The Bazel job needs `lint`, so it runs once the record exists; for
    test results before the review, dispatch `Fork CI` with `mode=gate` on the
    branch. If goldens need updating, dispatch `Fork CI` with `mode=autoupdate`,
    download `autoupdate.patch`, and apply it — never hand-edit `CHECK` lines.
5.  **Hostile Upstream Maintainer Code Review (PR comment):** Spawn the
    fresh-context reviewer
    ([Reviewer selection and round caps](#reviewer-selection-and-round-caps))
    with only `mode=code-review` and the PR number. It executes
    [upstream_maintainer_review](/.agents/skills/upstream_maintainer_review/SKILL.md)
    verbatim (Pass 0 short-circuit first, then Pass 1 empirical checklist and,
    for a diff under `toolchain/` or `core/`, at least one concrete adversarial
    holdout test that was run, not only proposed) and returns the structured
    verdict
    (`<!-- review: verdict=PASS | REVISE | SPLIT_INTO_PREREQUISITES | REDESIGN_FROM_SCRATCH -->`
    with a `Reviewed-Head:` line). Post it verbatim as a PR comment, then re-run
    the failed job with the `rerun-failed-jobs` command the failure message
    prints. A `PASS` survives a clean merge of `trunk`; any change to the PR's
    own diff makes it stale, and the next run asks for a new review.
6.  **Redesign, revise, or escalate:**
    -   If the verdict is `REDESIGN_FROM_SCRATCH` or `SPLIT_INTO_PREREQUISITES`,
        rulebook R6 forbids merging until the flawed patch is discarded,
        re-approached from the ground up (or prerequisites added to
        `fork/blockers.json`), and cleared by a fresh Design Gate approval.
        `Fork CI` reports the veto only when it next runs (a push or a re-run;
        posting a comment does not start it), and it accepts a later approval
        record from any account as clearing it.
    -   If the verdict is `REVISE`, address `BLOCKER` and `MAJOR` findings with
        new commits (never force-pushing) and reply with
        `[Author (<agent-or-session-id>)]`. Cap at **2 fix rounds**; if not
        converged, post `[ESCALATION - OWNER DECISION NEEDED]` with a 5-line
        decision summary.
7.  **Merge & deep-verify:** Once the pull-request run of `Fork CI`
    (`Gate Result`) is green, which includes a Code Review `PASS` record for
    the current diff, and the branch is up to date with `trunk` (the ruleset
    requires both), merge into `trunk` with a merge commit (never squash).
    Dispatch `Fork CI` `mode=deep-verify` (ASan, `-c opt`, `-O2` conformance,
    macOS ARM64) on `trunk` after significant merges and log any failure
    immediately as a P0 blocker in `fork/blockers.json`. Update
    `fork/STATUS.md` on milestone changes and refresh
    `fork/conformance/out/scoreboard.json` from CI artifacts (with an exact-path
    `ALLOW-ORACLE-CHANGE:` trailer) when PASS count rises.

## Reviewer selection and round caps

-   **Who reviews.** The Design Gate and the Code Review are both always
    performed by a freshly spawned agent with an empty context that executes the
    skill: in Claude Code the `upstream-maintainer-review` subagent
    (`.claude/agents/`), in any other tool an equivalent fresh sub-agent given
    only the skill path. It gets only the mode and the PR number, and the
    delegating agent posts its output verbatim. No agent that wrote, planned or
    discussed the change executes the skill in its own context. The other agent
    may add its own review at any time. A `REVISE`, `REDESIGN_FROM_SCRATCH` or
    `SPLIT_INTO_PREREQUISITES` verdict from anyone blocks until it is addressed
    and superseded by a newer `PASS` (or `APPROVE`) for the current diff.
-   **Design Gate rounds.** At most 2 Design Gate rounds per topic. A third
    rejection is not answered with another redesign: post
    `[ESCALATION - OWNER DECISION NEEDED]` with a five-line decision summary
    and wait for the owner.
-   **Holdout test.** Before `PASS` on a compiler feature PR the adversarial
    holdout test must have been run by the reviewer, with its output quoted in
    the verdict comment, or added to the PR and green in `Fork CI`. Proposing
    a test is not enough.

## What is enforced where

Three layers exist and the last one binds. The `trunk` ruleset (id 28912188,
active since 2026-12-07, applied from
[fork/ci/trunk_ruleset.json](/fork/ci/trunk_ruleset.json)) refuses a merge
without a pull request and a green `Gate Result` on a branch that is up to date
with `trunk`, and refuses a direct push, a force push or a deletion of `trunk`,
with no bypass for anyone. It requires 0 approving reviews: all agents post
under one shared GitHub account, and the records the gate reads are comments.
The gate therefore catches a forgotten or stale review and a forgotten Design
Gate, not a fabricated one.

| Layer | What it checks | Can the pull request's own author write the input? |
| --- | --- | --- |
| Local hooks (`.claude/settings.json`, `.agents/hooks.json`) | An early warning in the agent's own shell, advisory by nature. In that shell they refuse a plain `git push`, branch creation, `gh pr create`, `gh pr ready` or `gh workflow run` for a branch name the open blockers do not allow, and any plain push to `trunk` or `main`. | Yes. They read the working-tree script and manifest, recognise only plain command forms, and do nothing in a sibling worktree. |
| `Fork CI` guard step: oracle guard (`check_oracle_integrity.py --check-diff`, `--check-workflows`) | Conformance programs, oracles and `testdata/` are not deleted or weakened; protected harness files are unchanged unless an `ALLOW-ORACLE-CHANGE:` trailer names them; no untracked workflow file. | The diff: no. The trailer: yes, the committer writes it. |
| `Fork CI` guard step: blockers-first and DAG order (`--check-branch`) | The head branch name is one the base revision's `fork/blockers.json` allows, or the diff is records-only (every changed path matches `records_only_globs`). | The branch name: yes. Records-only: no, it is computed from the diff. |
| `Fork CI` guard step: manifest guard (`--check-manifest-diff`) | `fork/blockers.json` is not weakened: unresolved nodes, the WIP cap and its exemptions, `records_only_globs`. | Yes: an `ALLOW-ORACLE-CHANGE: fork/blockers.json` trailer, written by the committer, overrides it. |
| `Fork CI` guard step: Design Gate record (`--check-design-gate`) | A `toolchain/` or `core/` PR has a comment or review holding the `APPROVE` tag, an `A1`–`A8` `PASS` table and one existing path, with no later veto. Not checked: that a review took place, that the record predates the code, or that it still fits the current diff. | Yes: any account can post the comment. |
| `Fork CI` guard step: Code Review record (`--check-review-record`) | Every PR that is not records-only has a comment or review holding the `PASS` tag, a `Reviewed-Head:` SHA, an `A1`–`A8` `PASS` table and, for a `toolchain/` or `core/` diff, a non-empty holdout section, with no later review verdict other than `PASS`. The reviewed commit must be an ancestor of the head with the same `git patch-id --stable` of the PR's own diff: a clean merge of `trunk` keeps the record, any change to the diff does not. | The words: yes, any account can post the comment. The staleness test: no, it is computed from the commits. |
| `Fork CI` guard step: WIP cap (`--check-wip-limit`) | At most 2 non-draft PRs with non-exempt branch names, judged only for the PR whose CI is running; a records-only PR is itself exempt. | Yes: branch names and draft state. |
| `Fork CI` build and test jobs | `prek`, the self-tests, Bazel tests, conformance non-regression, `clangd-tidy`. | Not by words: the results are measured from the pull request's tree, which includes the tests themselves. |
| GitHub ruleset on `trunk` (**active**, [fork/ci/trunk_ruleset.json](/fork/ci/trunk_ruleset.json)) | A pull request is required; the check `Gate Result` from GitHub Actions is required, on a branch that is up to date with `trunk`; merge commits only; no deletion and no force push of `trunk`; 0 approving reviews; no bypass for anyone. | No. |

The guard step runs on non-draft pull-request runs only. It takes the two
scripts and the manifest from the base revision when the base has them, but
the workflow file that calls them is the pull request's own. A manual dispatch
skips the guard step, so its aggregator reports under the name
`Gate Result (manual dispatch, not a merge gate)`, which the ruleset's required
`Gate Result` does not match.

Records-only means every changed path matches `records_only_globs`
(`fork/STATUS.md`, `fork/BACKLOG.md`, `fork/decision-log.md`). A pull request
that also touches `fork/LESSONS.md`, `fork/process.md`, `fork/rulebook.md`,
`fork/blockers.json`, `fork/ci/` or `fork/conformance/` is never records-only
and waits for the open blockers like any other. The hooks cannot see a diff,
so they still refuse a records-only branch by its name.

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
