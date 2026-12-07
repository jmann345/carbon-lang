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

Last updated: 2026-12-07

## Baseline & Upstream Sync

| Field | Value |
| --- | --- |
| Upstream merge-base | `7a3608bab` (2026-11-14) |
| Upstream `trunk` tip (observed) | `faeef144a` (2026-12-05; 81 commits ahead) |
| Authoritative CI gate | GitHub-hosted `.github/workflows/fork_ci.yaml` (`Gate Result`, free/unlimited 16 GB RAM on public repositories; all 23 legacy/upstream workflows `disabled_manually`; optional untested GCP backup in `fork/ci/`) |
| Hosted Bazel CI baseline (`scoreboard.json`) | `226 PASS / 0 FAIL / 15 SKIP` over 241 programs, 51/56 bullets, 95/95 Bazel tests + diff-scoped `clangd-tidy` over 336 C++ files passing on the tree that merged upstream `7a3608bab` (GitHub Actions run `47715739394`, 2026-12-06) |
| Unmeasured CI modes | `deep-verify` (`--config=asan`, `-c opt`, `--optimize=speed`, `macos-26`) and `autoupdate` have not yet executed on `trunk` |
| Branch protection (`trunk`) | **Owner action pending:** enable a GitHub Ruleset on `trunk` requiring `Gate Result`, blocking direct pushes, and allowing merge commits only (R2 enforced by convention until enabled) |
| Gap-analysis table (`fork/gap-analysis.md`) | **37 DONE / 17 PARTIAL / 2 MISSING / 0 DESIGN-ONLY** |
| Last biweekly owner digest | 2026-12-01 (covers 2026-11-17 to 2026-12-01; delivered in owner chat and in the digest PR's description; next cycle: 2026-12-15) |

## Active Strategic Lanes (Reference Only — Open PR `Touches:` Is the Lock)

| PR / Branch | Scope / Lane | State |
| --- | --- | --- |
| Upstream sync step 2 (no PR yet) | Merge the upstream commits after `7a3608bab` (LLVM roll to `c03c4571b1b`, the diagnostics-model rewrite); step 1 landed as `6f2f6ec1e` (PR 89) | In preparation |

## Prioritized Next Actions

1.  **Enable the `trunk` ruleset and smoke-test the dispatch modes:** PR 72
    landed on 2026-12-01 (`089e16aff`). Owner enables a `trunk` ruleset
    requiring `Gate Result`, no direct pushes, merge commits only. Run `Fork CI`
    (`deep-verify` and `autoupdate`) once on `trunk`.
2.  **Land Upstream Sync Step 2:** Step 1 (`7a3608bab`) landed on 2026-12-07
    as `6f2f6ec1e` (PR 89). Step 2 merges the upstream commits after it (81 at
    `faeef144a`: the LLVM roll and the diagnostics-model rewrite among them),
    adding and disabling `benchmarks.yaml`. Open feature PRs written before
    step 1 landed must merge `trunk` first. Retire `fork/tools/carbonbuild/`
    now that step 1 is green under `Fork CI`.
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
