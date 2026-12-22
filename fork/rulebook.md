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

-   **R1. Upstream-first, data-model-first, nothing out of scope.** No
    direction drift from upstream Carbon. Compiler infrastructure, verifiers,
    diagnostics, performance, and root language/interop blockers are all in
    scope when built with upstream's clean abstractions and unit tests so merges
    stay painless. Refactor shared abstractions instead of bolting on parallel
    state; adopt upstream's version whenever work overlaps. Never stall on an
    unsettled upstream binary decision: separate clean mechanism from policy
    behind a narrow swappable boundary, log it in `fork/decision-log.md` (naming
    the shipping default), ship with tests, and prune the unused side when
    upstream settles.
-   **R2. Real CI gate required to merge.** No PR merges to `trunk` without
    green `Fork CI` (`.github/workflows/fork_ci.yaml`: `Gate Result` aggregating
    `lint`, `toolchain-gate` and `tidy` — `prek`, `check_oracle_integrity.py`,
    Bazel tests across `//toolchain/...`, `//core/...`, `//common/...`,
    `//examples/...`, `//integration_tests/...`, and `//testing/...` with libc++
    and LLVM assertions, monotonic conformance non-regression pinning
    `--verify-llvm-ir`, and diff-scoped `clangd-tidy`). The `trunk` ruleset (id
    28912188, active since 2026-12-07, recorded in
    [fork/ci/trunk_ruleset.json](/fork/ci/trunk_ruleset.json)) enforces it: a
    pull request and the check `Gate Result` on a branch that is up to date with
    `trunk`, merge commits only, no direct push, force push or deletion, no
    bypass. Only a pull-request run of a non-draft PR reports `Gate Result`; a
    draft run and a manual dispatch do not. The job that reports it is generated
    from the policy table in `fork/ci/check_gate_wiring.py`, which fails `lint`
    when the workflow's copy differs. `deep-verify` (`--config=asan`, `-c opt`,
    `--optimize=speed`, `macos-26`) and `autoupdate` are unmeasured until their
    first live run on `trunk`. Never self-approve a degraded local build.
-   **R3. Mechanically enforced anti-Goodhart and bullet graduation bar.**
    `fork/ci/check_oracle_integrity.py` runs from the base revision when present
    and hard-fails on: deleted/moved/symlinked conformance programs or
    `.diff.cpp` oracles, edited `.diff.cpp` bodies, adding `// SKIP:` or
    `// KNOWN-FAIL:` to a program that had to pass, altering a known failure's
    status or `EXPECT-*`/`BUILD-SCRIPT`/`COMPILE-ARGS`/`CONFORMANCE-BULLET`,
    deleting/downgrading `testdata/` files or `// ---` splits, adding
    `NOAUTOUPDATE`/`SET-CHECK-SUBSET`, unauthorized edits to protected harness
    files, untracked `.github/workflows/*.yaml` files, or any monotonic
    scoreboard regression. Legitimate oracle changes require exact-path (or
    existing `dir/`) `ALLOW-ORACLE-CHANGE:` git trailers on non-merge commits
    (no blanket tokens), audited in the Code Review. Never hand-edit golden
    `CHECK` lines — use `kit.py update` (R9). Whoever confirms a defect
    adds a program with the right result, marked `// KNOWN-FAIL:` until it is
    fixed ([README](/fork/conformance/README.md)), and sets its bullet to
    `PARTIAL`; never write around a defect. A `MISSING`/`PARTIAL` bullet
    graduates to `DONE` only with no known failure, at least 3 non-trivial
    runtime programs, at least 1 `.diff.cpp` oracle (or bidirectional interop
    test), negative diagnostic `file_test` coverage, and clean
    `--optimize=speed` execution (plus multi-OS verification where claimed).
-   **R4. Small, orthogonal PRs with real unit tests.** A PR adds at most 400
    source lines and 1,200 test lines: `Fork CI` fails above that
    (`fork/ci/check_pr_policy.py` says what is counted). Split a PR instead of
    growing it. A change that cannot be made smaller, an upstream-sync merge
    for one, needs the label `owner-waiver`, which only the owner sets: ask
    with an `[ESCALATION - OWNER DECISION NEEDED]` comment, and re-run the
    `lint` job once the label is set (setting it starts no run). A PR has 168
    hours from its creation to land, and `Fork CI` fails a new one while 4
    older ones are in flight, drafts included (the same script; a PR past its
    time is closed and continued in a new, smaller one). Do not stack
    multi-PR queues. Add C++ `*_test.cpp` unit tests for
    new compiler invariants alongside `file_test` and conformance coverage.
-   **R5. Keep compiler source free of fork paperwork.** Never add `D-xxx`,
    `W-nnn`/`W-nnnn`, `F-nnn`, or `fork/.../plan.md` citations inside
    `toolchain/` or `core/` source comments. Write concise architectural
    comments matching upstream Carbon style.
-   **R6. Fresh-context reviews, with anti-spiral caps.** Put plans in the PR
    description (at most 100 lines); do not commit `fork/*/plan.md` files. The
    Design Gate (before code under `toolchain/` or `core/`; upstream-sync
    merges need none) and the Code Review (before merge) are performed by a
    freshly spawned agent with an empty context that executes
    [upstream_maintainer_review](/.agents/skills/upstream_maintainer_review/SKILL.md),
    never by an agent that wrote, planned or discussed the change. Every
    record that comes back is posted verbatim, a new review is asked for only
    after something changed that the last record judged, and no agent writes
    a `PASS` itself ([fork/process.md](/fork/process.md), "Who reviews"). A PR
    merges only when the latest review record is a fresh-context `PASS` that
    covers its head. After a Design Gate that does not `APPROVE`, no code is
    written until a revised brief is approved; after a Code Review of
    `SPLIT_INTO_PREREQUISITES` or `REDESIGN_FROM_SCRATCH`, the diff that was
    reviewed does not merge: the verdict is followed, not patched around, and
    what results needs a new `PASS` like any other diff. Cap the Design Gate
    at 2 rounds per topic, counting the gates that did not `APPROVE`, and the
    Code Review at 2 fix rounds; past either cap, stop and post an
    `[ESCALATION - OWNER DECISION NEEDED]` comment with a 5-line summary.
-   **R7. Clean git and branch hygiene.** Cut a short-lived `dev/<topic>` branch
    from `trunk` and open a PR against `trunk`. Never push directly to `trunk`
    or another agent's branch. Use merge commits only — never squash, rebase,
    amend, or force-push pushed PR history.
-   **R8. Disjoint lane locking.** Open PRs' `Touches:` lines are the live file
    lock, except for the generated table of `fork/conformance/README.md` and for
    `fork/STATUS.md`, `fork/decision-log.md` and `fork/gap-analysis.md`, which
    every PR may add to; a PR past the 168 hours of R4 holds none. Before
    writing code, check open PRs to confirm no active PR owns the files you
    need, then open a Draft PR listing `Touches:` paths to claim your lane.
-   **R9. Compile in the session, never on the owner's machine; keep upstream
    workflows untouched.** `fork/devkit/kit.py` compiles and tests the toolchain
    in a session ([AGENTS.md](/AGENTS.md), "Local Compiler"); never start a
    `Fork CI` run to learn what the compiler does. Bazel and builds of LLVM run
    only on GitHub-hosted `Fork CI`. Never edit upstream workflow files under
    `.github/workflows/` — silence them with `gh workflow disable`, and list one
    that a sync adds in `fork/ci/tracked_workflows.txt` and disable it at once.
-   **R10. Measure honestly; no model names in prose or code.** Every count,
    SHA, and `file:line` must be exact and directly observed. End every report
    and PR summary with what was measured, what was not measured, and what is
    open. Do not put AI model names in code, docs, PR prose, or commit bodies
    (automated tool attribution trailers such as `Co-Authored-By:` are exempt).
