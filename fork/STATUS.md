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
| Upstream merge-base | `7a3608bab` (2026-11-14), merged into `trunk` by PR 73 on 2026-12-07 |
| Upstream `trunk` tip | Last observed `89dedca86` on 2026-11-26 (38 commits ahead then). Not observed since: the distance today is unmeasured |
| Authoritative CI gate | GitHub-hosted `.github/workflows/fork_ci.yaml` (`Gate Result`); it is the only active workflow, the other 14 are `disabled_manually` (API, 2026-12-14) |
| Branch protection (`trunk`) | Ruleset enabled (API, 2026-12-14): `Gate Result` required on an up-to-date branch, merge commits only, no deletion, no force push |
| Pull-request policy | Checked by the lint job with the base revision's `fork/ci/check_pr_policy.py`: at most 400 added source lines and 1,200 added test lines, at most 168 hours open, at most 4 older pull requests in flight (open and within the age cap, drafts included; one that changes only record or harness files is exempt) |
| Tracked baseline (`fork/conformance/out/scoreboard.json`) | `226 PASS / 0 FAIL / 15 SKIP` over 241 programs (generated 2026-11-30). Behind `trunk` by one program: refresh owed |
| Measured on the tree of `trunk` `6be1c8418` | `227 PASS / 0 FAIL / 15 SKIP` over 242 programs; 51 of 56 bullets PASS and 5 SKIP; 95 of 95 Bazel tests (job `151527838193`, 2026-12-14) |
| `deep-verify` | Run `49242727170` on `trunk` `c49e286ac` (2026-12-14). Linux job green: ASan 88 tests, `-c opt` 55 tests, `--optimize=speed` conformance `226 / 0 / 15`. macOS job: GitHub cancelled it twice for lack of a hosted runner, so macOS is unmeasured since PR 99 fixed its 3 failing tests |
| `autoupdate` | In use on pull-request branches; its patch artifact is applied by the author |
| Gap-analysis table (`fork/gap-analysis.md`) | **37 DONE / 17 PARTIAL / 2 MISSING / 0 DESIGN-ONLY** |
| Last biweekly owner digest | None sent; the 2026-12-01 cycle was missed |

## Active Strategic Lanes (Reference Only — Open PR `Touches:` Is the Lock)

| PR / Branch | Scope / Lane | State |
| --- | --- | --- |
| PR 105 (`dev/assign-cpp-operator`) | Assignment step 2: assignment to an imported C++ class, struct or union calls the `operator=` that Clang selects | Draft; Design Gate `APPROVE` on 2026-12-14 |
| PR 106 (`dev/assign-builtin-impls`) | Assignment step 3: `Core.AssignWith` impls for the built-in types | Draft; Design Gate `APPROVE` on 2026-12-14; lands after PR 105 |
| PRs 74, 75, 76, 79 to 88 and 90 (14 in all) | Opened 2026-12-01 to 2026-12-06, before the size and age checks | Past 168 hours: they hold no `Touches:` lock and fail the age check. Each is closed by its author or the owner; work still wanted is cut again under the caps |

## Prioritized Next Actions

1.  **Assignment through `Core.AssignWith`:** step 1 landed as PR 101
    (`4464db7c2`). Land PR 105, then PR 106. After them: `Core.AssignWith` as a
    core interface kind, then template-dependent and symbolic operands.
2.  **Refresh the tracked baseline:** `scoreboard.json` from a `trunk` run
    (`227 / 0 / 15` over 242 programs). The file is protected, so the commit
    needs an `ALLOW-ORACLE-CHANGE:` trailer.
3.  **Upstream sync step 2:** observe upstream's tip again, then merge the
    commits after `7a3608bab` (on 2026-11-26: 38 commits, with an LLVM roll and
    a diagnostics rewrite). This needs a session whose repository scope
    includes `carbon-language/carbon-lang`. `fork/tools/carbonbuild/` is still
    in the tree; step 1 was to retire it.
4.  **macOS:** run `deep-verify` again on a later `trunk` until the macOS job
    gets a runner.
5.  **Root blockers (nothing out of scope, R1):**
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
