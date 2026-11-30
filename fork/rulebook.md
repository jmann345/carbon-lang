<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Fork Rulebook

Hard size cap: keep this file under 120 lines. Every rule here is mandatory for
every agent contributing to `jmann345/carbon-lang`. Historical rule text (R1 to
R33) is archived in git history at `cb7821735`.

## The 10 Rules

-   **R1. Upstream-first and data-model-first.** No direction drift from
    upstream Carbon. Before adding any SemIR instruction, `Context` field,
    diagnostic, or prelude interface, inspect `upstream/trunk` and recent
    upstream PRs. Refactor shared abstractions rather than bolting on parallel
    state. When upstream implements an overlapping mechanism, delete the fork's
    version and adopt upstream's. Never race upstream on subsystems it is
    actively rewriting.
-   **R2. Real CI gate required to merge.** No PR merges to `trunk` without
    green authoritative CI (`.github/workflows/fork_ci.yaml`: `prek`,
    `check_oracle_integrity.py`, full Bazel tests across `//toolchain/...`,
    `//core/...`, `//common/...`, `//examples/...`, `//integration_tests/...`,
    and `//testing/...` with libc++ and LLVM assertions, monotonic conformance
    non-regression with `--verify-llvm-ir`, and diff-scoped `clangd-tidy`). Run
    `deep-verify` (`--config=asan`, `-c opt`, `--optimize=speed`, `macos-26`)
    before upstream syncs and major milestones. Never self-approve a degraded
    local build as mergeable.
-   **R3. Mechanically enforced anti-Goodhart and bullet graduation bar.**
    `fork/ci/check_oracle_integrity.py` runs on every PR and hard-fails on:
    deleted conformance programs or `.diff.cpp` oracles, adding `// SKIP:` or
    weakening `EXPECT-*` on active programs, deleting `testdata/` files or
    downgrading passing splits to `fail_todo_*`, or any monotonic scoreboard
    regression (`PASS -> FAIL/SKIP/MISSING`). Legitimate oracle changes (such as
    upstream syncs) require an explicit `ALLOW-ORACLE-CHANGE:` commit trailer
    audited by the peer reviewer. Never hand-edit golden `CHECK` lines — use
    `Fork CI` (`mode=autoupdate`). A `MISSING`/`PARTIAL` bullet graduates to
    `DONE` only with at least 3 non-trivial runtime programs, at least 1
    `.diff.cpp` C++17 oracle (or bidirectional interop test), negative
    diagnostic coverage in `file_test`, and clean `--optimize=speed` execution
    (plus multi-OS `deep-verify` when cross-platform support is claimed).
-   **R4. Small, orthogonal PRs with real unit tests.** Target at most ~400
    changed C++ lines per PR. Do not stack multi-PR queues. Add C++ `*_test.cpp`
    unit tests for new compiler data structures and invariants alongside golden
    `file_test` cases and execution/differential conformance programs.
-   **R5. Keep compiler source free of fork paperwork.** Never put `D-xxx`,
    `W-nnn`, `F-nnn`, or `fork/.../plan.md` citations inside `toolchain/` or
    `core/` source comments. Write concise architectural comments matching
    upstream Carbon style.
-   **R6. Anti-spiral caps on planning and reviews.**
    -   Put plans in the PR description (at most 100 lines); do not commit
        multi-thousand-line `fork/*/plan.md` files.
    -   Cap plan review at **1 round** and implementation review at **1
        cross-agent adversarial review** through PR comments
        ([fork/process.md](/fork/process.md)).
    -   **2-round stop rule:** If a PR has not converged after 2 fix rounds,
        STOP and post a 5-line escalation summary tagging the owner.
-   **R7. Clean git and branch hygiene.** Cut a short-lived branch `dev/<topic>`
    from `trunk` and open a PR against `trunk`. Never push directly to `trunk`
    or to another agent's branch. Use merge commits only — never squash, rebase,
    amend, or force-push pushed PR history.
-   **R8. Disjoint lane locking.** Before writing code, check open PRs and
    [fork/STATUS.md](/fork/STATUS.md) to confirm no active PR owns the files you
    need. Open a Draft PR listing `Touches:` paths immediately to claim your
    lane.
-   **R9. Never use the owner's machine for builds; never edit upstream
    `.github/` files.** Heavy C++/LLVM/Bazel builds run exclusively on
    GitHub-hosted `Fork CI` (`.github/workflows/fork_ci.yaml`) or the optional
    Google Cloud Build fallback ([fork/ci/README.md](/fork/ci/README.md)). Only
    lightweight checks (`uvx prek run`, `fork/conformance/runner.py
    --self-test`, git operations) run locally. Never touch upstream workflow
    files under `.github/` — silence them with `gh workflow disable` so upstream
    merges stay conflict-free.
-   **R10. Measure honestly; no model names.** Every count, SHA, and `file:line`
    must be exact and directly observed. End every status report and PR summary
    with what was measured, what was not measured, and what remains open. Do not
    put AI model names in repository files, commit messages, or PR text.
