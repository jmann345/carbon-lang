<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Fork Status

Keep this file under 150 lines. Replace stale entries in place; never turn this
file into an append-only journal (git log holds history). Update this file only
when landing baseline, scoreboard, or milestone transitions — open PRs'
`Touches:` lines are the live file lock (rulebook R8).

Last updated: 2026-12-01

## Baseline & Upstream Sync

| Field | Value |
| --- | --- |
| Upstream merge-base | `c1e83b0b7` (2026-10-05) |
| Upstream `trunk` tip (observed) | `89dedca86` (2026-11-26; 235 commits ahead) |
| Authoritative CI gate | GitHub-hosted `.github/workflows/fork_ci.yaml` (`Gate Result`, free/unlimited 16 GB RAM on public repositories; all 23 legacy/upstream workflows `disabled_manually`; optional untested GCP backup in `fork/ci/`) |
| Hosted Bazel CI baseline (`scoreboard.json`) | `226 PASS / 0 FAIL / 15 SKIP` over 241 programs, 51/56 bullets, 90/90 Bazel tests + diff-scoped `clangd-tidy` passing (GitHub Actions runs `46374707870` and `46547173145`, 2026-11-30) |
| Unmeasured CI modes | `deep-verify` (`--config=asan`, `-c opt`, `--optimize=speed`, `macos-14`) and `autoupdate` have not yet executed on `trunk` |
| Branch protection (`trunk`) | **Owner action pending:** enable a GitHub Ruleset on `trunk` requiring `Gate Result`, blocking direct pushes, and allowing merge commits only (R2 enforced by convention until enabled) |
| Gap-analysis table (`fork/gap-analysis.md`) | **37 DONE / 17 PARTIAL / 2 MISSING / 0 DESIGN-ONLY** |
| Last biweekly owner digest | 2026-12-01 (covers 2026-11-17 to 2026-12-01; delivered in owner chat and in the digest PR's description; next cycle: 2026-12-15) |

## Active Strategic Lanes (Reference Only — Open PR `Touches:` Is the Lock)

| PR / Branch | Scope / Lane | State |
| --- | --- | --- |
| PR 72 (`dev/ci-and-governance-reset`) | GitHub-hosted `fork_ci.yaml`, hardened `check_oracle_integrity.py`, fresh hosted `scoreboard.json`, upstream workflow restoration, lean governance reset, `dominance_test_helpers.h` fix | Open (addressing round-1 peer review) |
| PR 73 (`dev/upstream-sync-7a3608bab`) | Upstream sync step 1 of 2: merge `7a3608bab` (197 of 235 commits, conflicts resolved; adopts upstream `StructPattern`, `AddrOfAction`, `GlobalRef`, `Destroy`/`SubobjectDestroy`/`DestroyImpl`, `OperandDependence`, `Core.Array`) | Draft (waits for PR 72 merge, then Fork CI + peer review) |
| `claude/carbon-fork-0-1-ua3` | Plan-only branch superseded by PR 73 | Superseded — do not merge |

## Prioritized Next Actions

1.  **Land PR 72 and enable `trunk` ruleset:** Complete round-2 peer review and
    green `Fork CI` (`Gate Result`) on PR 72 (which locks the hosted 226-PASS
    `scoreboard.json` baseline). Owner enables `trunk` ruleset requiring `Gate
    Result`, no direct pushes, merge commits only. Run `Fork CI` (`deep-verify`
    and `autoupdate` smoke check) on `trunk` once landed.
2.  **Land Upstream Sync Step 1 (PR 73, `7a3608bab`) and Step 2 (`89dedca86`):**
    Merge `trunk` into PR 73, declare exact-path `ALLOW-ORACLE-CHANGE:`
    trailers, add `dependabot_pr_description.yaml` (already disabled) to
    `tracked_workflows.txt`, update `deep-verify-macos` to `macos-26` (upstream
    rolled macOS in step 1), and gate under `Fork CI` + peer review. Then merge
    the remaining 38 commits (LLVM roll + diagnostics rewrite) as step 2 (adding
    and disabling `benchmarks.yaml`). Retire `fork/tools/carbonbuild/` once step
    1 is green under `Fork CI`.
3.  **Address root blockers (nothing out of scope, R1):**
    -   Exporting Carbon operator overloads to C++ (`W-054`, MISSING): solve
        Clang Sema lookup isolation cleanly instead of parking.
    -   Fresh post-`bound` safe-Carbon design (`F-013`): resolve or isolate the
        C++-boundary aliasing policy cleanly behind a modular boundary.
    -   C++ interop depth: assignment operator import, multiple/virtual
        inheritance export, open overload sets / ADL `swap`, C++20 concept
        export, non-type generic export.
    -   Generics & variadics depth: cross-library templates (`W-250`),
        multi-pack/class-pack variadics (`W-013`), `template constraint`
        requirements.
    -   Multi-OS & shallow-bullet hardening: real macOS/Windows verification and
        `.diff.cpp` oracle backfill.
