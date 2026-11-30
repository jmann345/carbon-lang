<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Fork Status

Keep this file under 150 lines. Replace stale entries in place; never turn this
file into an append-only journal (git log holds history).

Last updated: 2026-11-30

## Baseline & Upstream Sync

| Field | Value |
| --- | --- |
| Integration branch (`trunk`) | `cb7821735` (2026-11-23) |
| Upstream merge-base | `c1e83b0b7` (2026-10-05) |
| Upstream `trunk` tip (observed) | `89dedca86` (2026-11-26; 235 commits ahead) |
| Authoritative CI gate | GitHub-hosted `.github/workflows/fork_ci.yaml` (free/unlimited 16 GB RAM on public repositories; upstream workflows disabled with `gh workflow disable`; optional GCP backup in `fork/ci/`) |
| Last hosted scoreboard (`scoreboard.json`) | `131 PASS / 0 FAIL / 19 SKIP` (2026-10-06, stale) |
| Last container-measured scoreboard | `226 PASS / 0 FAIL / 15 SKIP` over 241 programs, 51/56 bullets (unverified by Bazel/libc++/LLVM assertions) |
| Gap-analysis table (`fork/gap-analysis.md`) | **37 DONE / 17 PARTIAL / 2 MISSING / 0 DESIGN-ONLY** |
| Last biweekly owner digest | Not yet sent (next cycle: 2026-12-01) |

## Active Lanes & File Locks

Before starting work, claim a lane in a Draft PR and add a row here so agents
never edit overlapping files concurrently.

| PR / Branch | Scope / Lane | Touched Subsystems (Lock) | State |
| --- | --- | --- | --- |
| `dev/ci-and-governance-reset` | GitHub-hosted `fork_ci.yaml` + oracle integrity guard + lean governance reset + `dominance_test_helpers.h` upstream fix | `.github/workflows/fork_*.yaml`, `fork/ci/`, `fork/conformance/runner.py`, `AGENTS.md`, `fork/*.md`, `docs/design/` (4 link fixes), `toolchain/sem_ir/dominance_test_helpers.h` | Open (PR 72) |
| `claude/carbon-fork-0-1-ua3` | Superseded by full sync to `89dedca86` | `fork/upstream/ua3-plan.md` | Superseded — do not merge |

## Prioritized Next Actions

1.  **Land PR 72 and lock the fresh authoritative scoreboard:** Actions is
    re-enabled and all 22 legacy/upstream workflows are disabled by way of
    `gh workflow disable` (only `fork_ci.yaml` is active; PR 53 is closed).
    Merge PR 72 once `Fork CI` and peer review pass, run `Fork CI` (`gate` and
    `deep-verify`) on `trunk`, and commit the fresh `scoreboard.json` so the
    monotonic ratchet enforces the real ~226-PASS floor.
2.  **Upstream Sync to `89dedca86` (Phase 1):** Advance directly from
    `c1e83b0b7` to current upstream `trunk` (`89dedca86` or newer). Replace
    overlapping fork implementations with upstream's (`StructPattern`
    `c6b54b57e`, `AddrOfAction` `dbf02ad10`, `GlobalRef` `d50576ca1`, `Destroy`/`SubobjectDestroy`
    `05a7ecbd3`, `OperandDependence` `4286832b4`, `Core.Array` `947c1eb52`).
    Retire `fork/tools/carbonbuild/` once `Fork CI` is proven green.
3.  **Exporting Carbon operator overloads to C++ (`W-054`, MISSING):** Design a
    clean export mechanism that does not leak into Carbon's own Clang Sema
    lookup (solving why `OX-1` parked).
4.  **C++ interop & generics gaps (PARTIAL bullets):** Divide into disjoint
    parallel lanes after upstream sync:
    -   Lane A: C++ interop gaps (assignment operator import, multiple/virtual
        inheritance export, open overload sets / ADL `swap`, C++20 concept
        export, non-type generic export).
    -   Lane B: Generics & variadics depth (cross-library templates `W-250`,
        multi-pack / class-pack variadics `W-013`, `template constraint`
        requirements) and a concise post-`bound` safe-Carbon design document.
5.  **Cross-platform verification & shallow-bullet hardening:** Replace
    single-test proxies (such as Linux-only `project/run_exit_code.carbon` for
    Windows/macOS installs) with real multi-platform build verification and C++
    unit tests.
