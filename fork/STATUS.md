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

Last updated: 2026-12-22

## Baseline & Upstream Sync

| Field | Value |
| --- | --- |
| Upstream merge-base | `7a3608bab` (2026-11-14), merged into `trunk` as `6f2f6ec1e` on 2026-12-07 (PR 89, which holds the commits of PR 73) |
| Upstream `trunk` tip | `d100d97d5` (2026-12-15), 125 commits after the merge-base (`git fetch` of upstream `trunk`, observed by the Design Gate 3 record of PR 112, comment 7739575071) |
| Authoritative CI gate | GitHub-hosted `.github/workflows/fork_ci.yaml` (`Gate Result`); it is the only active workflow, the other 14 are `disabled_manually` (API, 2026-12-14) |
| Branch protection (`trunk`) | Ruleset enabled (API, 2026-12-14): `Gate Result` required on an up-to-date branch, merge commits only, no deletion, no force push |
| Pull-request policy | The size, age and in-flight caps of rulebook R4, checked by the lint job with the base revision's `fork/ci/check_pr_policy.py` |
| Tracked baseline (`fork/conformance/out/scoreboard.json`) | `253 PASS / 0 FAIL / 7 SKIP` over 260 programs, from the gate run `50957851169` on the head `65ff6d7fc` of PR 178, whose merge into `58049a363` is the merge `trunk` `10f1c1e9d` records (Bazel job `157313347561`, generated 2026-12-22T03:27:19Z, SHA-256 `f2bd3871…`), read from the job log; the change since the last refresh is PR 178's new program `interop/cpp_concept_export_satisfied.carbon`, which passes, and the new SKIP reason of `interop/cpp_concept_export_predicate.carbon` |
| Measured on `trunk` `10f1c1e9d` | `253 PASS / 0 FAIL / 7 SKIP` over 260 programs and 95 of 95 Bazel tests, in the gate run `50957851169` on the same merge (job `157313347561`, 2026-12-22); 53 of 56 gap-analysis bullets PASS |
| `deep-verify`, Linux | Green in run `49494340309` on `trunk` `9cd3a1c47` (job `152368466815`, 2026-12-15): ASan 88 of 88 tests, `-c opt` 55 of 55 tests, `--optimize=speed` conformance `229 / 0 / 14` |
| `deep-verify`, macOS | Green in run `49229241459` on `trunk` `1e8949210`, the merge of PR 99 (job `151449003558`, 52 of 52 tests, 2026-12-14). No later `trunk` commit is measured: the macOS job got no hosted runner in run `49242727170` (two attempts), in run `49260265373` on `trunk` `6be1c8418` (job `151552205060`, cancelled) and in run `49494340309` on `trunk` `9cd3a1c47` (job `152368467406`, cancelled after 15 minutes with no step run) |
| `autoupdate` | In use on pull-request branches. Since PR 108 (`5d09cf0bf`) the job also prints the patch, gzip-compressed and base64-encoded with its SHA-256, into the job log, and the Bazel job prints the scoreboard the same way, so a session that cannot download artifacts reads them from `actions/jobs/<id>/logs` (`fork/process.md`). The author applies the patch unedited |
| Gap-analysis table (`fork/gap-analysis.md`) | **21 DONE / 34 PARTIAL / 1 MISSING / 0 DESIGN-ONLY** |
| Last biweekly owner digest | 2026-12-15 (covers 2026-12-01 to 2026-12-15), in the description of PR 110, which set this line. Next cycle: 2026-12-29 |

## Active Strategic Lanes (Reference Only — Open PR `Touches:` Is the Lock)

| PR / Branch | Scope / Lane | State |
| --- | --- | --- |
| PR 188 `dev/cpp-export-extend-impl-members` | Let C++ call the methods of an interface that a Carbon class extends (`extend impl`) as members of the class (PR 86's fourth slice) | Design Gate approved in round 2 (comment 7946875654); Code Review pending |

Landed from 2026-12-15 to 2026-12-22: PRs 105 to 115, 118 to 149, 151 to 161,
165 to 185 and 187 (merge commits in `git log --first-parent trunk`). The 14
pull requests opened from 2026-12-01 to 2026-12-06 (74, 75, 76, 79 to 88 and 90)
were closed unmerged on 2026-12-15, past the 168-hour age cap; work still wanted
is cut again under the caps (action 6). PR 116 (closed 2026-12-15) and PR 117
(closed 2026-12-16) were closed unmerged; their work landed as PRs 118 to 120.
PR 150 was closed unmerged on 2026-12-19 after its Design Gate; its work is
redone as PR 151. PRs 162 to 164 were probes for a clang-format check failure in
PR 161; they were closed unmerged on 2026-12-20.

## Prioritized Next Actions

1.  **Assignment through `Core.AssignWith`:** landed in PRs 101, 105, 106, 114,
    120, 122 to 128 and 130 (`git log`; decisions F-022 to F-027). Open:
    upstream's other delayed actions make temporaries while a specific is
    formed, and those temporaries are never destroyed (lowering probe runs
    49988548125 and 50013439355). PR 131 gave the actions a cleanup scope of
    their own, which fixed a crash when a caller's statement forms the specific;
    PR 132 destroys them where concrete code would, apart from an action in a
    pack expansion and a specific formed while imports are processed. PR 132
    also fixed a double destroy in concrete code: a `return` in a function with
    `-> auto` destroyed its temporaries twice, a bug upstream still has (F-029).
    When the lookup for the operands as written finds no viable candidate,
    concrete code calls the `operator=` that C++ selects for a value operand,
    ahead of a Carbon impl, and a deleted, inaccessible or ambiguous selection
    for a value is an error (PR 130, F-023). Open: a Carbon impl of a core
    interface for a C++ class loses to any C++ impl. Through that fallback, and
    in a generic, a C++ class's compound assignments, `++` and `--` act on the
    object itself, a non-const lvalue to C++ (PR 144, F-030). When initializing
    a `var` parameter of an imported function fails, the error has no source
    line of its own; the note marks the argument
    (`function/call/fail_var_param_note_holdout.carbon`).
2.  **Witness builders on incomplete C++ classes:** PR 112 and PR 129 landed.
    Every C++ witness builder that reads a class's members completes the class
    first, so a class template specialization that nothing instantiated works
    and a class that cannot be completed implements none of those interfaces
    (F-028,
    `toolchain/check/testdata/interop/cpp/impls/incomplete_class.carbon`).
3.  **Upstream sync step 2:** merge the 125 commits after `7a3608bab` (observed
    2026-12-15). The merge was recorded as adding `benchmarks.yaml`, which
    rulebook R9 requires to be listed and disabled. `fork/tools/carbonbuild/` is
    still in the tree; step 1 was to retire it. Needs the owner-waiver
    label. A session whose repository scope lacks `carbon-language/carbon-lang`
    adds it with `add_repo` and `read` access first ([CLAUDE.md](/CLAUDE.md)).
    Keep PR 126's golden for `fail_error_in_witness_table` in
    `toolchain/check/testdata/facet/validate_rewrite_constraints.carbon`: one
    error, where upstream also reports `ConversionFailureTypeToFacet`. Keep
    PR 127's goldens for an assignment to a left operand that is not
    assignable: one error, and no conversion of the right operand, where
    upstream also converts it (`index/fail_expr_category.carbon`,
    `interop/cpp/const/access.carbon` and
    `operators/builtin/fail_assignment_to_non_assignable.carbon` under
    `toolchain/check/testdata/`).
4.  **macOS:** run `deep-verify` on a `trunk` later than `1e8949210` until its
    macOS job gets a runner.
5.  **Root blockers (nothing out of scope, R1):**
    -   Exporting Carbon operator overloads to C++ (`W-054`, PARTIAL since
        PR 157 exported binary operators, PR 166 comparisons, PR 168 compound
        assignment, PR 170 unary operators and PR 172 `[]`): postfix `++` and
        `--`, a reference-returning `[]`, non-member operators, and default
        members such as `!=` remain.
    -   Fresh post-`bound` safe-Carbon design (`F-013`): resolve or isolate the
        C++-boundary aliasing policy cleanly behind a modular boundary.
    -   C++ interop depth: open overload sets beyond ADL `swap` (the
        inheritance, concept and non-type generic work is in action 6).
    -   Generics & variadics depth: cross-library templates (`W-250`),
        multi-pack/class-pack variadics (`W-013`), `template constraint`
        requirements.
    -   Multi-OS & shallow-bullet hardening: real macOS/Windows verification and
        `.diff.cpp` oracle backfill.
6.  **Cut again from the closed pull requests,** each as a new pull request
    from `trunk` under the caps, with a conformance program first and a Design
    Gate before any code under `toolchain/` or `core/`. The closed branch is a
    reference, not a base. In order:
    -   PR 80: member `swap` and a non-`void` or move-based fallback;
        `Core.Swap` through argument-dependent lookup landed as PR 111
        (decision F-026).
    -   PR 82: C++ multiple, virtual and diamond inheritance conversions.
        Slice 1, bases reached without virtual inheritance, landed as PR 145
        (decision F-031); slice 2, a public path through a virtual base, landed
        as PR 153 (F-032). Open: a virtual path through a Carbon class exported
        to C++, and a lowering case that re-enters Clang's base paths after
        such a class (`struct D : Carbon::W`, with `W` extending `Cpp.C` and
        `C : A, B`, converting `D*` to `B*`; Code Review round 3 of PR 145
        and the Design Gate of PR 153). PR 147
        fixed the crash, found then, in the C++ thunk export when a Carbon
        override reaches its C++ base through a `private` or ambiguous path.
        PR 148 fixed the lowering crash that followed, when the override's
        vtable thunk converts back through an imported C++ class. Open: a C++
        base at a non-zero offset on that path still stops at a
        `CARBON_FATAL` in `GetEnclosingAggregate`; the one way found by
        reading is a polymorphic base after a base whose type does not map.
        PR 149 fixed two crashes when a Carbon class overrides such an
        override again, across libraries and over several C++ bases. PR 151
        fixes calls through such a class's C++ vtable. Open: without
        `--share-cpp-ast`, a library that builds or extends such an imported
        class stops at a `CHECK` (`import.cpp:2479`, `import_ref.cpp:3501`).
    -   PR 83: deducing template arguments through deferred generic class
        calls, landed as PR 155 (F-033) for generic classes; generic
        interfaces stay open.
    -   PR 84: exporting Carbon operator overloads to C++ (action 5, `W-054`);
        binary operators landed as PR 157 (F-035), comparisons as PR 166
        (F-037), compound assignment as PR 168 (F-038), unary operators as
        PR 170 (F-039), `[]` as PR 172 (F-040).
    -   PR 85: exporting non-type integer and `bool` generic parameters to C++
        templates; functions landed as PR 161 (F-036), classes as PR 174
        (F-041).
    -   PR 86: exporting Carbon interfaces and constraints as C++20 concepts.
        The import program runs under C++20 since PR 176, interfaces and
        their aliases export as concepts since PR 178 (F-042), and named
        constraints since PR 180 (F-043), and C++ calls the methods of an
        extended impl as class members since PR 188 (F-044); members of
        separately declared impls are open.
    -   PR 87: `match` and refutable bindings on template-dependent choices and
        `Int(N)`.
    -   PR 88: the `Core.Match` protocol and matching on `Core.Optional`.
    -   PR 74: building, caching and linking the Core library archive in
        `carbon link`.
    -   PR 75: packaging the CMake modules and `CarbonConfig.cmake`.
    -   PR 76: the 15 C++17 differential conformance oracles and the stress
        test, in batches of at most 1,200 test lines, each with a Code Review.

    PR 79 continues as PRs 101, 105 and 106, PR 81 as PR 109, and PR 80 in
    part as PR 111. PR 90 landed as PRs 94 to 96, 98, 100 and 103; its
    blockers check is cut again only if wanted.
