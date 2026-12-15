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

Last updated: 2026-12-14

## Baseline & Upstream Sync

| Field | Value |
| --- | --- |
| Upstream merge-base | `7a3608bab` (2026-11-14), merged into `trunk` as `6f2f6ec1e` on 2026-12-07 (PR 89, which holds the commits of PR 73) |
| Upstream `trunk` tip | `faeef144a`, 81 commits ahead, observed on 2026-12-07 and recorded in the description of PR 78. The Design Gate records on PR 105 and PR 106 name `fc59adb92` (2026-12-12) as the tip their reviewers fetched on 2026-12-14, with no count. This refresh observed nothing of upstream: the distance today is unmeasured |
| Authoritative CI gate | GitHub-hosted `.github/workflows/fork_ci.yaml` (`Gate Result`); it is the only active workflow, the other 14 are `disabled_manually` (API, 2026-12-14) |
| Branch protection (`trunk`) | Ruleset enabled (API, 2026-12-14): `Gate Result` required on an up-to-date branch, merge commits only, no deletion, no force push |
| Pull-request policy | The size, age and in-flight caps of rulebook R4, checked by the lint job with the base revision's `fork/ci/check_pr_policy.py` |
| Tracked baseline (`fork/conformance/out/scoreboard.json`) | `226 PASS / 0 FAIL / 15 SKIP` over 241 programs (generated 2026-11-30). Behind `trunk` by one program: refresh owed |
| Measured on the tree of `trunk` `6be1c8418` | `227 PASS / 0 FAIL / 15 SKIP` over 242 programs; 51 of 56 bullets PASS and 5 SKIP; 95 of 95 Bazel tests (job `151527838193`, 2026-12-14) |
| `deep-verify`, Linux | Green in run `49242727170` on `trunk` `c49e286ac` (2026-12-14): ASan 88 tests, `-c opt` 55 tests, `--optimize=speed` conformance `226 / 0 / 15` |
| `deep-verify`, macOS | Green in run `49229241459` on `trunk` `1e8949210`, the merge of PR 99 (job `151449003558`, 52 of 52 tests, 2026-12-14). No later `trunk` commit is measured: the macOS job got no hosted runner in run `49242727170` (two attempts) and in run `49260265373` on `trunk` `6be1c8418` (job `151552205060`, cancelled) |
| `autoupdate` | In use on pull-request branches: green with an `autoupdate-patch` artifact in run `49243699811` on `dev/assign-interface` and run `49262121176` on `dev/assign-cpp-operator` (2026-12-14). The author applies the patch |
| Gap-analysis table (`fork/gap-analysis.md`) | **37 DONE / 17 PARTIAL / 2 MISSING / 0 DESIGN-ONLY** |
| Last biweekly owner digest | 2026-12-01 (covers 2026-11-17 to 2026-12-01), posted in the owner's chat and in the description of PR 78. PR 78 was closed unmerged on 2026-12-14, so its `fork/LESSONS.md` section did not land. Next cycle: 2026-12-15 |

## Active Strategic Lanes (Reference Only — Open PR `Touches:` Is the Lock)

| PR / Branch | Scope / Lane | State |
| --- | --- | --- |
| PR 105 (`dev/assign-cpp-operator`) | Assignment step 2: assignment to an imported C++ class, struct or union calls the `operator=` that Clang selects | Design Gate `APPROVE` on 2026-12-14 |
| PR 106 (`dev/assign-builtin-impls`) | Assignment step 3: `Core.AssignWith` impls for the built-in types | Design Gate `APPROVE` on 2026-12-14; lands after PR 105 |
| PRs 74, 75, 76, 79 to 88 and 90 (14 in all) | Opened 2026-12-01 to 2026-12-06, before the size and age checks | Past 168 hours: they hold no `Touches:` lock and fail the age check. Each is closed by its author or the owner; work still wanted is cut again under the caps |

## Prioritized Next Actions

1.  **Assignment through `Core.AssignWith`:** step 1 landed as PR 101
    (`4464db7c2`). Land PR 105, then PR 106. After them: `Core.AssignWith` as a
    core interface kind, then template-dependent and symbolic operands.
2.  **Refresh the tracked baseline:** `scoreboard.json` from a `trunk` run
    (`227 / 0 / 15` over 242 programs). The file is protected, so the commit
    needs an `ALLOW-ORACLE-CHANGE:` trailer.
3.  **Upstream sync step 2:** observe upstream's tip again, then merge the
    commits after `7a3608bab` (on 2026-12-07: 81 commits, with an LLVM roll and
    a diagnostics rewrite). The merge was recorded as adding `benchmarks.yaml`,
    which rulebook R9 requires to be listed and disabled. This needs a session
    whose repository scope includes `carbon-language/carbon-lang`.
    `fork/tools/carbonbuild/` is still in the tree; step 1 was to retire it.
4.  **macOS:** run `deep-verify` on a `trunk` later than `1e8949210` until its
    macOS job gets a runner.
5.  **Owner digest for 2026-12-15:** it covers 2026-12-01 to 2026-12-15. Its
    lessons are written anew: the `fork/LESSONS.md` section of PR 78 is out of
    date and is not continued. Its upstream part needs the same session scope
    as action 3; without it the digest says that upstream was not observed.
6.  **Root blockers (nothing out of scope, R1):**
    -   Exporting Carbon operator overloads to C++ (`W-054`, MISSING): solve
        Clang Sema lookup isolation cleanly instead of parking.
    -   Fresh post-`bound` safe-Carbon design (`F-013`): resolve or isolate the
        C++-boundary aliasing policy cleanly behind a modular boundary.
    -   C++ interop depth: multiple/virtual inheritance export, open overload
        sets / ADL `swap`, C++20 concept export, non-type generic export.
    -   Generics & variadics depth: cross-library templates (`W-250`),
        multi-pack/class-pack variadics (`W-013`), `template constraint`
        requirements.
    -   Multi-OS & shallow-bullet hardening: real macOS/Windows verification and
        `.diff.cpp` oracle backfill.
