<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Fork Rulebook

Hard size cap: keep this file under 120 lines. Every rule here is mandatory for
every agent contributing to `jmann345/carbon-lang`. Historical rules (`R1` to
`R33`) and legacy `fork/<lane>/plan.md` citations resolve in git history at
`git show cb7821735:<path>`.

## The 10 Rules

-   **R1. Upstream-first, data-model-first, conformance is a regression net
    only.** Scope work from `docs/design/`, `proposals/`, and real compiler
    invariants — never reverse-engineer a PR to un-skip a `fork/conformance/`
    file (`fork/conformance/` is a regression net only). Compiler
    infrastructure, verifiers, diagnostics, performance, and root
    language/interop blockers are all in scope. Build ugly foundational
    prerequisites first rather than detouring around missing mechanics; record
    prerequisites in `fork/blockers.json` and build them in logical order.
    Refactor shared abstractions instead of bolting on parallel state; adopt
    upstream's version whenever work overlaps. For an unsettled upstream binary
    choice, isolate policy behind a narrow swappable boundary, log it in
    `fork/decision-log.md`, and prune the unused side when upstream settles.
-   **R2. Real CI gate required to merge.** No PR merges to `trunk` without
    green `Fork CI` (`.github/workflows/fork_ci.yaml`: `Gate Result` aggregating
    `lint` and `toolchain-gate` — `prek`, `check_oracle_integrity.py`,
    `check_blockers_first.py` including Design Gate & WIP checks, Bazel tests
    across `//toolchain/...`, `//core/...`, `//common/...`, `//examples/...`,
    `//integration_tests/...`, and `//testing/...` with libc++ and LLVM
    assertions, monotonic conformance non-regression pinning `--verify-llvm-ir`,
    and diff-scoped `clangd-tidy`). Only the pull-request run counts: a manual
    dispatch reports `Gate Result (manual dispatch, not a merge gate)`. The
    active `trunk` ruleset
    ([fork/ci/trunk_ruleset.json](/fork/ci/trunk_ruleset.json)) requires a pull
    request and `Gate Result` on an up-to-date branch, merge commits only, with
    no bypass; the records the gate reads are comments, so it catches a
    forgotten or stale review, not a fabricated one
    ([fork/process.md](/fork/process.md), "What is enforced where"). Run
    `deep-verify` (`--config=asan`, `-c opt`, `--optimize=speed`, `macos-26`) on
    `trunk` after milestone merges and treat any `deep-verify` failure as a P0
    blocker. Never self-approve a degraded local build.
-   **R3. Anti-Goodhart, blockers-first, and Design Gate checks in CI.**
    `fork/ci/check_oracle_integrity.py` (from base revision) fails `Fork CI` on
    deleted/moved/symlinked conformance programs or `.diff.cpp` oracles, edited
    `.diff.cpp` bodies, adding `// SKIP:` or altering headers,
    deleting/downgrading `testdata/` splits, adding `NOAUTOUPDATE` or
    `SET-CHECK-SUBSET`, edits to protected harness/skill/hook files that carry
    no trailer, untracked workflows, or scoreboard regressions. Legitimate
    oracle edits need exact-path `ALLOW-ORACLE-CHANGE:` trailers on non-merge
    commits; the committer writes the trailer, so it marks the edit for audit
    and is nobody else's authorisation. Never hand-edit golden `CHECK` lines —
    use `Fork CI` (`mode=autoupdate`). `fork/ci/check_blockers_first.py` checks
    blockers-first and DAG order by head branch name (`fork/blockers.json`), a
    count of at most 2 active non-draft feature PRs, that every `toolchain/` or
    `core/` PR carries a Design Gate approval record, and that every PR that is
    not records-only carries a Code Review `PASS` record for its current diff;
    it cannot check who wrote a record or that the Design Gate came before the
    code. Its hook modes are an early warning in the agent's own shell, not
    enforcement. Every rule here binds whether or not a check can catch its
    breach.
-   **R4. Small, orthogonal PRs with real unit tests.** Target at most ~400
    changed C++ lines per feature PR (upstream-sync PRs exempt). Cap active
    non-draft feature WIP at 2 PRs — finish or park work before starting new
    features. Add C++ `*_test.cpp` unit tests for new compiler invariants
    alongside minimal `file_test` and conformance coverage.
-   **R5. Keep compiler source free of fork paperwork.** Never add `D-xxx`,
    `W-nnn`/`W-nnnn`, `F-nnn`, or `fork/.../plan.md` citations inside
    `toolchain/` or `core/` source comments. Write concise architectural
    comments matching upstream Carbon style.
-   **R6. Separated adversarial Design Gate and Code Review.** Put concise
    Design Briefs in the Draft PR body (at most 100 lines; never commit
    `fork/*/plan.md`). Every `toolchain/` or `core/` PR requires TWO isolated
    reviews executing `.agents/skills/upstream_maintainer_review/SKILL.md`: (1)
    `mode=design-gate` (`<!-- design-gate: verdict=APPROVE -->`) _before_
    implementation, and (2) `mode=code-review` (`<!-- review: verdict=PASS -->`)
    before merge; every other PR that is not records-only requires (2). Both are
    always performed by a freshly spawned agent with an empty context executing
    the skill, never in the author's own context; the author posts its output
    verbatim. The other agent may add its own review at any time, and a
    `REVISE`, `REDESIGN_FROM_SCRATCH` or `SPLIT_INTO_PREREQUISITES` verdict from
    anyone blocks until it is addressed and superseded by a newer `PASS` (or
    `APPROVE`) for the current diff. A code-review `PASS` on a compiler feature
    PR requires the adversarial holdout test to have been run by the reviewer
    with its output quoted, or added to the PR and green in `Fork CI`; proposing
    it is not enough. If the hostile reviewer issues `REDESIGN_FROM_SCRATCH` or
    `SPLIT_INTO_PREREQUISITES`, discard the patch and re-approach from the
    ground up. Cap Design Gate rounds at 2 per topic and fix rounds after
    `REVISE` at 2: a third Design Gate rejection, or an unconverged review, goes
    to the owner as `[ESCALATION - OWNER DECISION NEEDED]` with a five-line
    decision summary instead of another redesign.
-   **R7. Clean git and branch hygiene.** Cut a short-lived `dev/<topic>` branch
    from `trunk` and open a PR against `trunk`. Never push directly to `trunk`
    or another agent's branch. Use merge commits only — never squash, rebase,
    amend, or force-push pushed PR history.
-   **R8. Disjoint lane locking with abandoned-blocker takeover.** Open PRs'
    `Touches:` lines are the live file lock. Before writing code, check open PRs
    to confirm no active PR owns the files you need, then open a Draft PR
    listing `Touches:` paths to claim your lane. Exception: if a blocking PR has
    been idle or failing CI for >24 hours, its lock expires automatically — the
    next active agent must branch off it (preserving its history), resolve the
    blocker, and land it rather than stepping around it.
-   **R9. Never use the owner's machine for builds; keep upstream workflows
    untouched.** Heavy C++/LLVM/Bazel builds run exclusively on GitHub-hosted
    `Fork CI` (or optional Google Cloud Build backup in `fork/ci/README.md`).
    Only lightweight checks run locally. Never edit upstream workflow files
    under `.github/workflows/` — silence them with `gh workflow disable`, and
    after any upstream sync that adds a workflow, list it in
    `fork/ci/tracked_workflows.txt` and disable it immediately.
-   **R10. Measure honestly; no model names in prose or code.** Every count,
    SHA, and `file:line` must be exact and directly observed. End every report
    and PR summary with what was measured, what was not measured, and what is
    open. Do not put AI model names in code, docs, PR prose, or commit bodies
    (automated tool attribution trailers such as `Co-Authored-By:` are exempt).
