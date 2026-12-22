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
    Draft PR `Touches:` lists, include a clear session or lane identifier in
    every PR body and in every comment they write themselves (a review record
    is posted verbatim and carries none), implement clean upstream-style PRs,
    delegate every review to a fresh-context reviewer, and keep
    `fork/STATUS.md` accurate on milestone changes.
-   **The owner:** Sets strategic direction, owns branch rulesets and optional
    GCP infrastructure, and resolves `[ESCALATION - OWNER DECISION NEEDED]`
    deadlocks.

## End-to-End PR Lifecycle

1.  **Claim a lane:** Pull `trunk`, inspect open PRs' `Touches:` lines (the live
    file lock — do not edit `fork/STATUS.md` in parallel PRs just to claim a
    lock), cut `dev/<topic>` from `trunk`, and open a Draft PR listing
    `Touches:`, your agent/session id, and a concise plan (under 100 lines) in
    the PR body. Do not commit `fork/*/plan.md` files. Opening the PR, as a
    draft too, starts the 168 hours of rulebook R4. While 4 older PRs are open
    and within their time, `Fork CI` fails a new one unless it changes only
    record or harness files (`fork/ci/check_pr_policy.py` lists them), and its
    168 hours run meanwhile: do not open a PR that would fail this way. A PR
    past its 168 hours has no `Touches:` lock, cannot pass a new run of
    `Fork CI` and is not merged on an earlier green one, whether or not a run
    has reported `BLOCKED (expired)` (a draft runs no job). Its author closes
    it and continues in a new, smaller PR that names it. No review record
    carries over: the new PR needs its own Design Gate and Code Review, and
    the fix rounds of R6 start anew. A PR that waits for the owner (an
    escalation, the waiver label of an upstream sync) is closed the same way
    when its time runs out and opened anew once the owner has answered.
2.  **Design brief and Design Gate (before code under `toolchain/` or
    `core/`):** Put a design brief in the Draft PR body, as a section headed
    `## Design brief`: the invariant the change establishes, the data model,
    the upstream evidence it follows (`docs/design/`, `proposals/`, upstream
    code or tests) and the split into small PRs. Give what follows it in the
    description, the closing section of rulebook R10 included, a `##` heading
    of its own, so that it is outside the section. Then get a Design Gate from
    the fresh-context reviewer ([Who reviews](#who-reviews)) in
    `mode=design-gate` and post its output verbatim as a PR comment. The
    record quotes that section, and the quoted text is the approved design.
    Write no compiler or library code before
    `<!-- design-gate: verdict=APPROVE -->`: after any other verdict, revise
    the brief in the same Draft PR and ask again (rulebook R6 caps the gates
    that do not approve at 2). A change to that section after `APPROVE` needs
    a new gate; an edit of the description outside it, such as the `Touches:`
    line or the closing section, needs none. Upstream-sync merges need no
    Design Gate. Code under `toolchain/` or `core/` is, for this gate, every
    file there other than documentation (`*.md`).
3.  **Implement & self-check:** Follow [fork/rulebook.md](/fork/rulebook.md) and
    [fork/LESSONS.md](/fork/LESSONS.md). Keep every PR under the size cap of
    rulebook R4 (400 added source lines and 1,200 added test lines, checked
    by `Fork CI`; an upstream sync needs the owner's waiver label), include
    C++ unit tests for compiler
    invariants and conformance programs (with `.diff.cpp` oracles where
    applicable), run the golden tests and the conformance suite with
    `fork/devkit/kit.py`, and run non-Bazel `prek` (skipping `fix-cc-deps`,
    `check-build-graph`, `check-bazel-mod-deps`, and `forbid-llvm-googletest`),
    `python3 -B fork/conformance/runner.py --self-test`,
    `python3 -B fork/ci/check_oracle_integrity.py --self-test`,
    `python3 -B fork/ci/check_pr_policy.py --check origin/trunk HEAD`,
    `uv run --script fork/ci/check_gate_wiring.py`, and
    `uv run --script fork/ci/check_gate_wiring_test.py` before pushing.
4.  **CI verification:** Mark the PR ready for review (on a Draft PR `Fork CI`
    starts a run in which every job is skipped, and no check is named `Gate
    Result`) so GitHub-hosted `.github/workflows/fork_ci.yaml` runs `Gate
    Result` (`lint`, full Bazel tests, monotonic conformance against base
    `scoreboard.json`, diff-scoped `clangd-tidy`). If goldens need updating,
    run `fork/devkit/kit.py update` — never hand-edit `CHECK` lines. Where that
    cannot run, dispatch `Fork CI` with `mode=autoupdate` and apply its
    `autoupdate.patch`. A session that cannot reach the
    artifact store reads the same bytes from the job log: the job prints the
    patch, and the Bazel job prints `scoreboard.json`, as gzip then base64
    between a `BEGIN` and an `END` line, with the SHA-256 of the file above
    them. Check the decoded file against that SHA-256 before using it.
5.  **Code Review (PR comment):** Get a Code Review from the fresh-context
    reviewer ([Who reviews](#who-reviews)) in `mode=code-review` and post its
    output verbatim as a PR comment. The reviewer executes
    [upstream_maintainer_review](/.agents/skills/upstream_maintainer_review/SKILL.md):
    an architectural veto pass first, then the checklist, and, when the PR's own
    changes touch a file under `toolchain/` or `core/` other than documentation,
    a holdout test that it runs itself on the PR's head with
    `fork/devkit/kit.py`. Start it when the lint job is done, while the rest of
    the gate runs. The record starts with
    `<!-- review: verdict=PASS | REVISE | SPLIT_INTO_PREREQUISITES | REDESIGN_FROM_SCRATCH -->`,
    a `Reviewed-Head:` line and a `Skill-Blob:` line. It covers the PR's own
    diff at that head, and a later head that descends from it and at which the
    own diff has the same `git patch-id --verbatim` (the skill's Step 3 gives
    the command, which is the whole rule). A later head with another id needs a
    new review. A merge of `trunk` can change the id without any conflict, so
    compute it after a merge.
6.  **Fix, redesign or escalate:**
    -   `REVISE`: address `BLOCKER` and `MAJOR` findings with new commits
        (never force-pushing or rewriting history), reply with
        `[Author (<agent-or-session-id>)]`, and get a new review of the new
        diff. If the PR has not converged after **2 fix rounds**, stop and
        post an `[ESCALATION - OWNER DECISION NEEDED]` comment summarizing the
        trade-off in 5 lines (and flag it in the owner's active chat or digest;
        do not rely on `@jmann345` self-mentions). The first `REVISE` of a PR
        that only asks for a holdout test, because the reviewer's tool could not
        build the head, is not a fix round.
    -   `SPLIT_INTO_PREREQUISITES` or `REDESIGN_FROM_SCRATCH`: the diff that
        was reviewed does not merge, and it is not patched into shape. Land
        the prerequisites the verdict names as their own PRs, or discard the
        approach and start again from the design brief, with a new Design
        Gate where step 2 requires one. What is then left in this PR, or
        replaces it, gets a new Code Review, and its `PASS` counts like any
        other ("Which `PASS` counts" below).
7.  **Merge:** Once `Fork CI` (`Gate Result`) is green AND the latest review
    record on the PR is a `PASS` that counts ("Which `PASS` counts" below),
    merge into `trunk` with a merge commit (never squash). What a change needs
    in `fork/STATUS.md`, `fork/decision-log.md` or `fork/gap-analysis.md` goes
    in the PR that makes it. These three files and the generated
    table of `fork/conformance/README.md` are not part of a `Touches:` lock: the
    PR that lands second keeps both entries. No PR follows to refresh
    `fork/conformance/out/scoreboard.json`, because a program that is missing
    from it still fails the gate when it fails, unless it is a known failure:
    the biweekly digest refreshes it, and `Fork CI` fails an earlier PR that
    does nothing else. A PR that withdraws, renames or removes a passing program
    carries the refreshed file itself (from its gate run's
    `conformance-scoreboard` artifact, with an exact-path `ALLOW-ORACLE-CHANGE:`
    trailer): every later gate run compares against it.

## Who reviews

The Design Gate and the Code Review are always performed by a freshly spawned
agent with an empty context. The agents share one GitHub account and often one
conversation history with the work, so the separation that makes a review worth
having is the reviewer's empty context.

-   **Starting the reviewer.** In whatever tool the author works, the author
    starts a fresh agent with an empty context and gives it the delegation
    message of [AGENTS.md](/AGENTS.md) ("Reviews"), with the mode and the PR
    number filled in, the last line changed to `none` where that file says so,
    and nothing added. No agent that wrote, planned or discussed the change
    executes the skill in its own context.
-   **What the reviewer reads.** Its instructions
    ([REVIEWER.md](/.agents/skills/upstream_maintainer_review/REVIEWER.md)) and
    the skill, both as they are on `trunk`, and the PR, which it fetches
    itself. The PR's description, commits and earlier comments come from the
    author, and so does the checkout the reviewer runs in: it treats them as
    claims and reads the procedure from `trunk`, so a PR that edits the
    procedure is reviewed under the one that has landed.
-   **Posting.** The delegating agent posts the returned text verbatim, with
    nothing of its own added and nothing edited or shortened (a footer that
    the posting tool appends is not part of the record). It posts every record
    that comes back. It asks again only after something changed that the last
    record judged: the diff, the description, a check that had not finished,
    or a Design Gate `APPROVE` that the last Code Review found missing and
    that is now posted. A reviewer that returns no record has not reviewed,
    and another is started.
-   **Which `PASS` counts.** The latest review record on the PR, when it is a
    fresh-context reviewer's `PASS` that covers the head, its `Skill-Blob` is
    a blob the skill had on `trunk`, and, where the skill requires a holdout
    test, its holdout section gives the test that was run. Design Gate
    records and Code Review records are both review records: after a Design
    Gate record that is posted later than that `PASS`, whatever its verdict,
    the PR needs a new Code Review before it merges. Any agent may post a
    blocking record at any time, a comment that starts with a `REVISE`,
    `SPLIT_INTO_PREREQUISITES` or `REDESIGN_FROM_SCRATCH` tag and gives its
    findings. It blocks the merge until it is addressed and a newer
    fresh-context `PASS` that covers the head follows. No agent writes a
    `PASS` itself.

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
The PR's description says which upstream commit it merges. Where a conflict is
not resolved to upstream's side, the merge commit's message gives the reason,
path by path. A sync is over the size cap of rulebook R4: ask the owner for the
label `owner-waiver` when the PR is opened, because the Bazel job waits for the
`lint` job, which fails until the label is set.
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
    takeaways (pruning stale lines to stay under 150 lines), refreshing
    `fork/conformance/out/scoreboard.json` from a gate run of its own branch
    (`mode=gate`, because a PR of only `.md` files runs no Bazel job), and
    updating the `Last biweekly owner digest` date in
    [fork/STATUS.md](/fork/STATUS.md).
