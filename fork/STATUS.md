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

Last updated: 2026-12-15

## Baseline & Upstream Sync

| Field | Value |
| --- | --- |
| Upstream merge-base | `7a3608bab` (2026-11-14), merged into `trunk` as `6f2f6ec1e` on 2026-12-07 (PR 89, which holds the commits of PR 73) |
| Upstream `trunk` tip | `50b740eec` (2026-12-15), 124 commits after the merge-base (`git rev-list --count`, observed 2026-12-15) |
| Authoritative CI gate | GitHub-hosted `.github/workflows/fork_ci.yaml` (`Gate Result`); it is the only active workflow, the other 14 are `disabled_manually` (API, 2026-12-14) |
| Branch protection (`trunk`) | Ruleset enabled (API, 2026-12-14): `Gate Result` required on an up-to-date branch, merge commits only, no deletion, no force push |
| Pull-request policy | The size, age and in-flight caps of rulebook R4, checked by the lint job with the base revision's `fork/ci/check_pr_policy.py` |
| Tracked baseline (`fork/conformance/out/scoreboard.json`) | `226 PASS / 0 FAIL / 15 SKIP` over 241 programs (generated 2026-11-30). Behind `trunk` by three programs (226 → 230 PASS, 15 → 14 SKIP): refresh owed |
| Measured on the tree of `trunk` `ff7346992` | `230 PASS / 0 FAIL / 14 SKIP` over 244 programs and 95 of 95 Bazel tests, in the gate run of PR 106 at `ac56703c2` (job `152398922121`, 2026-12-15), whose tree `trunk` merged unchanged |
| `deep-verify`, Linux | Green in run `49494340309` on `trunk` `9cd3a1c47` (job `152368466815`, 2026-12-15): ASan 88 of 88 tests, `-c opt` 55 of 55 tests, `--optimize=speed` conformance `229 / 0 / 14` |
| `deep-verify`, macOS | Green in run `49229241459` on `trunk` `1e8949210`, the merge of PR 99 (job `151449003558`, 52 of 52 tests, 2026-12-14). No later `trunk` commit is measured: the macOS job got no hosted runner in run `49242727170` (two attempts), in run `49260265373` on `trunk` `6be1c8418` (job `151552205060`, cancelled) and in run `49494340309` on `trunk` `9cd3a1c47` (job `152368467406`, cancelled after 15 minutes with no step run) |
| `autoupdate` | In use on pull-request branches. Since PR 108 (`5d09cf0bf`) the job also prints the patch, gzip-compressed and base64-encoded with its SHA-256, into the job log, and the Bazel job prints the scoreboard the same way, so a session that cannot download artifacts reads them from `actions/jobs/<id>/logs` (`fork/process.md`). The author applies the patch unedited |
| Gap-analysis table (`fork/gap-analysis.md`) | **37 DONE / 17 PARTIAL / 2 MISSING / 0 DESIGN-ONLY** |
| Last biweekly owner digest | 2026-12-15 (covers 2026-12-01 to 2026-12-15), in the description of PR 110, which set this line. Next cycle: 2026-12-29 |

## Active Strategic Lanes (Reference Only — Open PR `Touches:` Is the Lock)

| PR / Branch | Scope / Lane | State |
| --- | --- | --- |
| PR 109 (`dev/pointer-equality`) | `T*` implements `Core.EqWith(Self)`, continuing closed PR 81 | Design Gate `APPROVE` on 2026-12-15; builtins added after PR 106 landed, expected output being generated |

Landed on 2026-12-15: PR 107 (`9e397d44e`), PR 108 (`5d09cf0bf`), PR 105
(`9cd3a1c47`) and PR 106 (`ff7346992`). The 14 pull requests opened from
2026-12-01 to 2026-12-06 (74, 75, 76, 79 to 88 and 90) were closed unmerged on
2026-12-15, past the 168-hour age cap; work still wanted is cut again under the
caps (action 7).

## Prioritized Next Actions

1.  **Assignment through `Core.AssignWith`:** steps 1 (PR 101), 2 (PR 105) and
    3 (PR 106) landed. Next: symbolic and template-dependent operands,
    decided when the generic gets its types. Until then an assignment to a C++
    class in a checked generic is performed directly, while the same statement
    in concrete code calls `operator=`. Then `Core.AssignWith` as a core
    interface kind. Code Review 2 of PR 105
    left three follow-ups: point the aggregate error at the operand, report
    one error rather than two on a `const` left operand, and test `*p = *q` on
    a forward-declared C++ class.
2.  **Pointer equality:** land PR 109.
3.  **Refresh the tracked baseline:** `scoreboard.json` from a `trunk` run,
    read from the job log (PR 108). The file is protected, so the commit needs
    an `ALLOW-ORACLE-CHANGE:` trailer.
4.  **Upstream sync step 2:** merge the 124 commits after `7a3608bab` (observed
    2026-12-15). The merge was recorded as adding `benchmarks.yaml`, which
    rulebook R9 requires to be listed and disabled. `fork/tools/carbonbuild/` is
    still in the tree; step 1 was to retire it. Needs the owner-waiver label
    and a session whose repository scope includes `carbon-language/carbon-lang`.
5.  **macOS:** run `deep-verify` on a `trunk` later than `1e8949210` until its
    macOS job gets a runner.
6.  **Root blockers (nothing out of scope, R1):**
    -   Exporting Carbon operator overloads to C++ (`W-054`, MISSING): solve
        Clang Sema lookup isolation cleanly instead of parking.
    -   Fresh post-`bound` safe-Carbon design (`F-013`): resolve or isolate the
        C++-boundary aliasing policy cleanly behind a modular boundary.
    -   C++ interop depth: open overload sets beyond ADL `swap` (the
        inheritance, `swap`, concept and non-type generic work is in action 7).
    -   Generics & variadics depth: cross-library templates (`W-250`),
        multi-pack/class-pack variadics (`W-013`), `template constraint`
        requirements.
    -   Multi-OS & shallow-bullet hardening: real macOS/Windows verification and
        `.diff.cpp` oracle backfill.
7.  **Cut again from the closed pull requests,** each as a new pull request
    from `trunk` under the caps, with a conformance program first and a Design
    Gate before any code under `toolchain/` or `core/`. The closed branch is a
    reference, not a base. In order:
    -   PR 80: `Core.Swap` and C++ ADL and member `swap`.
    -   PR 82: C++ multiple, virtual and diamond inheritance conversions.
    -   PR 83: deducing template arguments through deferred generic class
        calls.
    -   PR 84: exporting Carbon operator overloads to C++ (action 6, `W-054`).
    -   PR 85: exporting non-type integer and `bool` generic parameters to C++
        templates.
    -   PR 86: exporting Carbon interfaces and constraints as C++20 concepts.
    -   PR 87: `match` and refutable bindings on template-dependent choices and
        `Int(N)`.
    -   PR 88: the `Core.Match` protocol and matching on `Core.Optional`.
    -   PR 74: building, caching and linking the Core library archive in
        `carbon link`.
    -   PR 75: packaging the CMake modules and `CarbonConfig.cmake`.
    -   PR 76: the 15 C++17 differential conformance oracles and the stress
        test, in batches of at most 1,200 test lines, each with a Code Review.

    PR 79 continues as PRs 101, 105 and 106, and PR 81 as PR 109. PR 90 landed
    as PRs 94 to 96, 98, 100 and 103; its blockers check is cut again only if
    wanted.
