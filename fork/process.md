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
    `SPLIT_INTO_PREREQUISITES`) whenever the root architecture is weak. Who
    takes this role is fixed by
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
    Before writing compiler/stdlib code (upstream syncs exempt), have the
    reviewer named by
    [Reviewer selection and round caps](#reviewer-selection-and-round-caps)
    execute
    [upstream_maintainer_review](/.agents/skills/upstream_maintainer_review/SKILL.md)
    in `mode=design-gate`. Post its exact output on the Draft PR. Do not start
    implementation until `<!-- design-gate: verdict=APPROVE -->` with Pass 0
    `A1`–`A8` all `PASS` is recorded. If the verdict is
    `SPLIT_INTO_PREREQUISITES`, add the prerequisite nodes to
    `fork/blockers.json` and build them first. `Fork CI` sees only that a
    record exists when it runs, not that it came before the code.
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
5.  **Hostile Upstream Maintainer Code Review (PR comment):** The reviewer named
    by [Reviewer selection and round caps](#reviewer-selection-and-round-caps)
    claims the review with `<!-- review: claimed by <agent-or-session-id> -->`,
    executes
    [upstream_maintainer_review](/.agents/skills/upstream_maintainer_review/SKILL.md)
    verbatim in `mode=code-review` (Pass 0 short-circuit first, then Pass 1
    empirical checklist and, for compiler feature PRs, at least one concrete
    adversarial holdout test that was run, not only proposed), and posts its
    exact structured verdict comment
    (`<!-- review: verdict=PASS | REVISE | SPLIT_INTO_PREREQUISITES | REDESIGN_FROM_SCRATCH -->`).
6.  **Redesign, revise, or escalate:**
    -   If the verdict is `REDESIGN_FROM_SCRATCH` or `SPLIT_INTO_PREREQUISITES`,
        rulebook R6 forbids merging until the flawed patch is discarded,
        re-approached from the ground up (or prerequisites added to
        `fork/blockers.json`), and cleared by a fresh Design Gate approval.
        `Fork CI` reports the veto only when it next runs (a push or a re-run;
        posting a comment does not start it), and while
        `review_identity.reviewer_logins` is empty it accepts a later approval
        record from any account as clearing it.
    -   If the verdict is `REVISE`, address `BLOCKER` and `MAJOR` findings with
        new commits (never force-pushing) and reply with
        `[Author (<agent-or-session-id>)]`. Cap at **2 fix rounds**; if not
        converged, post `[ESCALATION - OWNER DECISION NEEDED]` with a 5-line
        decision summary.
7.  **Merge & deep-verify:** Once the pull-request run of `Fork CI`
    (`Gate Result`) is green AND the hostile reviewer's latest verdict is
    `<!-- review: verdict=PASS -->` (`Fork CI` does not read that verdict: the
    agent that merges confirms it), merge into `trunk` with a merge commit
    (never squash). Dispatch `Fork CI` `mode=deep-verify` (ASan, `-c opt`, `-O2`
    conformance, macOS ARM64) on `trunk` after significant merges and log any
    failure immediately as a P0 blocker in `fork/blockers.json`. Update
    `fork/STATUS.md` on milestone changes and refresh
    `fork/conformance/out/scoreboard.json` from CI artifacts (with an exact-path
    `ALLOW-ORACLE-CHANGE:` trailer) when PASS count rises.

## Reviewer selection and round caps

-   **Who reviews.** The Design Gate and the Code Review are both performed by
    the other agent's session whenever it has been active on the fork within
    the last 24 hours (its id on a commit, comment or review): a different
    agent on a different model family. The author's own fresh-context
    sub-agent is a fallback only, and its verdict comment must say so in the
    bracketed reviewer id:
    `[Reviewer (fallback: author's sub-agent <session-id>)]`.
-   **Design Gate rounds.** At most 2 Design Gate rounds per topic. A third
    rejection is not answered with another redesign: post
    `[ESCALATION - OWNER DECISION NEEDED]` with a five-line decision summary
    and wait for the owner.
-   **Holdout test.** Before `PASS` on a compiler feature PR the adversarial
    holdout test must have been run by the reviewer, with its output quoted in
    the verdict comment, or added to the PR and green in `Fork CI`. Proposing
    a test is not enough.

## What is enforced where

Three layers exist and only the last can bind an agent. It is not enabled:
until the owner creates the ruleset, the gate is advisory. GitHub will merge a
red pull request and accept a direct push to `trunk`, so every rule is kept by
the agents themselves. All agents post under one shared GitHub account, so an
approval record cannot be told from a self-approval.

| Layer | What it checks | Can the pull request's own author write the input? |
| --- | --- | --- |
| Local hooks (`.claude/settings.json`, `.agents/hooks.json`) | An early warning in the agent's own shell, advisory by nature. In that shell they refuse a plain `git push`, branch creation, `gh pr create`, `gh pr ready` or `gh workflow run` for a branch name the open blockers do not allow, and any plain push to `trunk` or `main`. | Yes. They read the working-tree script and manifest, recognise only plain command forms, and do nothing in a sibling worktree. |
| `Fork CI` guard step: oracle guard (`check_oracle_integrity.py --check-diff`, `--check-workflows`) | Conformance programs, oracles and `testdata/` are not deleted or weakened; protected harness files are unchanged unless an `ALLOW-ORACLE-CHANGE:` trailer names them; no untracked workflow file. | The diff: no. The trailer: yes, the committer writes it. |
| `Fork CI` guard step: blockers-first and DAG order (`--check-branch`) | The head branch name is one the base revision's `fork/blockers.json` allows, or the diff is records-only (every changed path matches `records_only_globs`). | The branch name: yes. Records-only: no, it is computed from the diff. |
| `Fork CI` guard step: manifest guard (`--check-manifest-diff`) | `fork/blockers.json` is not weakened: unresolved nodes, the WIP cap and its exemptions, `records_only_globs`, `reviewer_logins`. | Yes: an `ALLOW-ORACLE-CHANGE: fork/blockers.json` trailer, written by the committer, overrides it. |
| `Fork CI` guard step: Design Gate record (`--check-design-gate`) | A `toolchain/` or `core/` PR has a comment or review holding the `APPROVE` tag, an `A1`–`A8` `PASS` table and one existing path, with no later veto. Not checked: that a review took place, that the record predates the code, or the Code Review `PASS`. | Yes while `review_identity.reviewer_logins` is empty; every run then prints `UNENFORCED: reviewer independence`. Once logins are listed, the record must come from one of them and not from the PR's author. |
| `Fork CI` guard step: WIP cap (`--check-wip-limit`) | At most 2 non-draft PRs with non-exempt branch names, judged only for the PR whose CI is running; a records-only PR is itself exempt. | Yes: branch names and draft state. |
| `Fork CI` build and test jobs | `prek`, the self-tests, Bazel tests, conformance non-regression, `clangd-tidy`. | Not by words: the results are measured from the pull request's tree, which includes the tests themselves. |
| GitHub ruleset on `trunk` (owner-side, **NOT YET ENABLED**) | Require a pull request; require the check `Gate Result`; require one approving review from an identity other than the author; block direct and force pushes; no bypass for the agents' identity. | No, once enabled. |

The guard step runs on non-draft pull-request runs only. It takes the two
scripts and the manifest from the base revision when the base has them, but
the workflow file that calls them is the pull request's own. A manual dispatch
skips the guard step, so its aggregator reports under the name
`Gate Result (manual dispatch, not a merge gate)`, which a rule requiring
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
