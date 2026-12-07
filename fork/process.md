<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Process: Multi-Agent Collaboration & Delivery

This fork reaches Carbon 0.1 by pairing autonomous agents working in parallel
disjoint lanes with real Bazel CI gates and adversarial PR reviews performed by
fresh-context reviewers.

## Roles

-   **Agents (sharing the owner's GitHub login):** Claim disjoint lanes through
    Draft PR `Touches:` lists, include a clear author/reviewer session or lane
    identifier in every PR body and review comment, implement clean
    upstream-style PRs, delegate every review to a fresh-context reviewer, and
    keep `fork/STATUS.md` accurate on milestone changes.
-   **The owner:** Sets strategic direction, owns branch rulesets and optional
    GCP infrastructure, and resolves `[ESCALATION - OWNER DECISION NEEDED]`
    deadlocks.

## End-to-End PR Lifecycle

1.  **Claim a lane:** Pull `trunk`, inspect open PRs' `Touches:` lines (the live
    file lock — do not edit `fork/STATUS.md` in parallel PRs just to claim a
    lock), cut `dev/<topic>` from `trunk`, and open a Draft PR listing
    `Touches:`, your agent/session id, and a concise plan (under 100 lines) in
    the PR body. Do not commit `fork/*/plan.md` files.
2.  **Design brief and Design Gate (before code under `toolchain/` or
    `core/`):** Put a design brief in the Draft PR body: the invariant the
    change establishes, the data model, the upstream evidence it follows
    (`docs/design/`, `proposals/`, upstream code or tests) and the split into
    small PRs. Then get a Design Gate from the fresh-context reviewer
    ([Who reviews](#who-reviews)) in `mode=design-gate` and post its output
    verbatim as a PR comment. Write no compiler or library code before
    `<!-- design-gate: verdict=APPROVE -->`. Upstream-sync merges need no
    Design Gate.
3.  **Implement & self-check:** Follow [fork/rulebook.md](/fork/rulebook.md) and
    [fork/LESSONS.md](/fork/LESSONS.md). Keep feature PRs focused (~400 C++
    lines target; upstream syncs exempt), include C++ unit tests for compiler
    invariants and conformance programs (with `.diff.cpp` oracles where
    applicable), and run non-Bazel `prek` (skipping `fix-cc-deps`,
    `check-build-graph`, `check-bazel-mod-deps`, and `forbid-llvm-googletest`),
    `python3 -B fork/conformance/runner.py --self-test`,
    `python3 -B fork/ci/check_oracle_integrity.py --self-test`,
    `uv run --script fork/ci/check_gate_wiring.py`, and
    `uv run --script fork/ci/check_gate_wiring_test.py` before pushing.
4.  **CI verification:** Mark the PR ready for review (on a Draft PR `Fork CI`
    starts a run in which every job is skipped, and no check is named `Gate
    Result`) so GitHub-hosted `.github/workflows/fork_ci.yaml` runs `Gate
    Result` (`lint`, full Bazel tests, monotonic conformance against base
    `scoreboard.json`, diff-scoped `clangd-tidy`). If goldens need updating,
    dispatch `Fork CI` with `mode=autoupdate`, download `autoupdate.patch`, and
    apply it — never hand-edit `CHECK` lines.
5.  **Code Review (PR comment):** Get a Code Review of the current diff from the
    fresh-context reviewer ([Who reviews](#who-reviews)) in `mode=code-review`
    and post its output verbatim as a PR comment. The reviewer executes
    [upstream_maintainer_review](/.agents/skills/upstream_maintainer_review/SKILL.md):
    an architectural veto pass first, then the checklist, and for a diff under
    `toolchain/` or `core/` a holdout test that was run, not only proposed. The
    record starts with
    `<!-- review: verdict=PASS | REVISE | SPLIT_INTO_PREREQUISITES | REDESIGN_FROM_SCRATCH -->`
    and a `Reviewed-Head:` line. It holds for that head: any later change to the
    PR's own diff needs a new review.
6.  **Fix, redesign or escalate:**
    -   `REVISE`: address `BLOCKER` and `MAJOR` findings with new commits
        (never force-pushing or rewriting history), reply with
        `[Author (<agent-or-session-id>)]`, and get a new review of the new
        diff. If the PR has not converged after **2 fix rounds**, stop and
        post an `[ESCALATION - OWNER DECISION NEEDED]` comment summarizing the
        trade-off in 5 lines (and flag it in the owner's active chat or digest;
        do not rely on `@jmann345` self-mentions).
    -   `SPLIT_INTO_PREREQUISITES` or `REDESIGN_FROM_SCRATCH`: the PR does not
        merge. Do not patch it into shape. Land the prerequisites the verdict
        names as their own PRs, or discard the approach and start again from
        the design brief, with a new Design Gate where step 2 requires one.
7.  **Merge:** Once `Fork CI` (`Gate Result`) is green AND the latest review
    verdict is `PASS` for the current diff, merge into `trunk` with a merge
    commit (never squash). Update `fork/STATUS.md` when landing a baseline,
    scoreboard, or milestone change. Refresh
    `fork/conformance/out/scoreboard.json` from the uploaded
    `conformance-scoreboard` artifact in a follow-up PR (with an exact-path
    `ALLOW-ORACLE-CHANGE:` trailer) whenever PASS count rises.

## Who reviews

The Design Gate and the Code Review are always performed by a freshly spawned
agent with an empty context. The agents share one GitHub account and often one
conversation history with the work, so the separation that makes a review worth
having is the reviewer's empty context.

-   **In Claude Code:** spawn the `upstream-maintainer-review` subagent
    ([.claude/agents/upstream-maintainer-review.md](/.claude/agents/upstream-maintainer-review.md)).
-   **In any other tool:** spawn a fresh sub-agent with an empty context and
    give it only the path of the skill file.
-   **Its only inputs** are the mode and the PR number. It fetches the PR
    itself, so nothing the author says can steer it.
-   **The delegating agent** posts the returned text verbatim, without editing
    or shortening it. No agent that wrote, planned or discussed the change
    executes the skill in its own context.
-   **Any agent** may add its own review at any time. A `REVISE`,
    `SPLIT_INTO_PREREQUISITES` or `REDESIGN_FROM_SCRATCH` from anyone blocks
    the merge until it is addressed and a newer `PASS` for the current diff
    follows.

These rules are process text today: nothing in `Fork CI` reads the records yet.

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
