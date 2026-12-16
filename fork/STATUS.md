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

Last updated: 2026-12-16

## Baseline & Upstream Sync

| Field | Value |
| --- | --- |
| Upstream merge-base | `7a3608bab` (2026-11-14), merged into `trunk` as `6f2f6ec1e` on 2026-12-07 (PR 89, which holds the commits of PR 73) |
| Upstream `trunk` tip | `d100d97d5` (2026-12-15), 125 commits after the merge-base (`git fetch` of upstream `trunk`, observed by the Design Gate 3 record of PR 112, comment 7739575071) |
| Authoritative CI gate | GitHub-hosted `.github/workflows/fork_ci.yaml` (`Gate Result`); it is the only active workflow, the other 14 are `disabled_manually` (API, 2026-12-14) |
| Branch protection (`trunk`) | Ruleset enabled (API, 2026-12-14): `Gate Result` required on an up-to-date branch, merge commits only, no deletion, no force push |
| Pull-request policy | The size, age and in-flight caps of rulebook R4, checked by the lint job with the base revision's `fork/ci/check_pr_policy.py` |
| Tracked baseline (`fork/conformance/out/scoreboard.json`) | `236 PASS / 0 FAIL / 12 SKIP` over 248 programs, from the gate run `49777821893` on the head `4d7fc0f7e` of PR 122, whose tree `trunk` `a6aaeb358` merged unchanged (Bazel job `153353670901`, generated 2026-12-16T11:14:56Z, SHA-256 `24dfe0f2…`), read from the job log; the program added since the last refresh is PR 120's `interop/cpp_assign_template_diff.carbon` |
| Measured on `trunk` `a6aaeb358` | `236 PASS / 0 FAIL / 12 SKIP` over 248 programs and 95 of 95 Bazel tests, in the gate run `49777821893` on the same tree (job `153353670901`, 2026-12-16); 51 of 56 gap-analysis bullets PASS |
| `deep-verify`, Linux | Green in run `49494340309` on `trunk` `9cd3a1c47` (job `152368466815`, 2026-12-15): ASan 88 of 88 tests, `-c opt` 55 of 55 tests, `--optimize=speed` conformance `229 / 0 / 14` |
| `deep-verify`, macOS | Green in run `49229241459` on `trunk` `1e8949210`, the merge of PR 99 (job `151449003558`, 52 of 52 tests, 2026-12-14). No later `trunk` commit is measured: the macOS job got no hosted runner in run `49242727170` (two attempts), in run `49260265373` on `trunk` `6be1c8418` (job `151552205060`, cancelled) and in run `49494340309` on `trunk` `9cd3a1c47` (job `152368467406`, cancelled after 15 minutes with no step run) |
| `autoupdate` | In use on pull-request branches. Since PR 108 (`5d09cf0bf`) the job also prints the patch, gzip-compressed and base64-encoded with its SHA-256, into the job log, and the Bazel job prints the scoreboard the same way, so a session that cannot download artifacts reads them from `actions/jobs/<id>/logs` (`fork/process.md`). The author applies the patch unedited |
| Gap-analysis table (`fork/gap-analysis.md`) | **37 DONE / 17 PARTIAL / 2 MISSING / 0 DESIGN-ONLY** |
| Last biweekly owner digest | 2026-12-15 (covers 2026-12-01 to 2026-12-15), in the description of PR 110, which set this line. Next cycle: 2026-12-29 |

## Active Strategic Lanes (Reference Only — Open PR `Touches:` Is the Lock)

| PR / Branch | Scope / Lane | State |
| --- | --- | --- |
| None open | Next lane: test the three witness builders on an uninstantiated C++ class template specialization (action 2) | Not started |

Landed on 2026-12-15: PR 107 (`9e397d44e`), PR 108 (`5d09cf0bf`), PR 105
(`9cd3a1c47`), PR 106 (`ff7346992`), PR 110 (`27125a296`), PR 109 (`30ac10653`),
PR 111 (`065de6b38`), PR 112 (`0b6686afe`), PR 113 (`efbd06eff`), PR 114
(`770fde569`) and PR 115 (`5f6674835`). Landed on 2026-12-16: PR 118
(`80460c210`), PR 119 (`662f71def`), PR 120 (`66701a559`), PR 121 (`f26c75974`),
PR 122 (`a6aaeb358`), PR 123 (`3dad49397`), PR 124 (`dc6213110`), PR 125
(`5f5f9fa0b`), PR 126 (`1c0f37a4e`) and PR 127 (`0bdfd724b`). The 14
pull requests opened from 2026-12-01 to 2026-12-06 (74, 75, 76, 79 to 88 and
90) were closed unmerged on 2026-12-15, past the 168-hour age cap; work still
wanted is cut again under the caps (action 6). PR 116 (closed 2026-12-15) and
PR 117 (closed 2026-12-16) were closed unmerged; their work landed as PRs 118
to 120.

## Prioritized Next Actions

1.  **Assignment through `Core.AssignWith`:** steps 1 (PR 101), 2 (PR 105) and
    3 (PR 106) landed. PR 114 makes `Core.AssignWith` a core interface kind,
    so a checked generic that requires `Core.Assign` or `Core.AssignWith(U)`
    accepts a C++ class and calls the `operator=` that C++ selects for a
    `const` value: copy assignment for a class with the usual ones, or a
    template `operator=`. A generic without that constraint still assigns a
    C++ class directly (F-022). PR 120 decides an assignment with
    template-dependent operands per specific, and destroys the temporaries
    that this delayed action makes in a cleanup scope of its own. Follow-up:
    upstream's other delayed actions make temporaries while a specific is
    formed, where no cleanup scope is open, so those temporaries are never
    destroyed; give delayed actions one cleanup scope. Tested (PR 122,
    `toolchain/lower/testdata/template/var_param_storage_dependent.carbon`): an
    initializer that depends on the template, such as `T.Make()`, and reaches a
    by-value parameter of the call that a conversion builds lowers to the same
    calls as the concrete statement, apart from destruction, for a C++ by-value
    constructor with a move-only and with a copy-only argument type and for
    `ImplicitAs.Convert(var self: Self)`, also from inside another template's
    specific and for two specifics of one template
    (`var_param_storage_dependent_holdout_lowering.carbon`); an invalid
    conversion gets one error, at instantiation
    (`var_param_storage_dependent_holdout.carbon`). Untested: whether concrete
    code, when the lookup for the operands as written finds no candidate,
    reaches the witness built for a value operand. PR 124 makes the type-based
    `LookupCppOperator` a call of `LookupCppOperatorForOperands` with the
    `AsMappedPRValue` category, so `operators.cpp` has one type-based lookup.
    PR 125 diagnoses an ambiguous one-operand C++ operator with Clang's unary
    message, where `FindClangOperator` read a second operand before
    (`toolchain/check/testdata/interop/cpp/operators/ambiguous_unary.carbon`,
    concrete and through `Core.Negate`, also prefix `++` concrete, `--` through
    `Core.Dec` and an ambiguity among built-in candidates). PR 126 reports one
    error, not two, when an erroneous witness, such as an ambiguous C++
    operator, meets a `where` rewrite or equivalence on its interface; a
    mismatch that does not read the erroneous witness is still reported
    (`ambiguous_unary.carbon`, `type_based_lookup_holdout.carbon`). PR 127
    reports one error for an assignment to a left operand that is not
    assignable, and tests `*p = *q` on a forward-declared C++ class
    (`toolchain/check/testdata/interop/cpp/operators/assign.carbon`). PR 128
    adds the note "argument passed here" when initializing a `var`
    parameter fails, which covers a C++ `T&&` parameter such as that of the
    implicit move `operator=`: the struct-literal error on a C++ aggregate
    stays at the class and now also marks the right operand (F-027).
    Untested and open: when initializing a `var` parameter of an imported
    function fails, the error has no source line of its own; the note marks
    the argument (`function/call/fail_var_param_note_holdout.carbon`).
2.  **Witness builders on incomplete C++ classes:** PR 112 landed. The
    three upstream builders that read members of a class that nothing
    completes (`BuildCppUnsafeDerefWitness`, `BuildDefaultWitness`,
    `BuildCppSubobjectDestroyWitness` in `toolchain/check/cpp/impl_lookup.cpp`)
    need a test on an uninstantiated class template specialization.
3.  **Upstream sync step 2:** merge the 125 commits after `7a3608bab` (observed
    2026-12-15). The merge was recorded as adding `benchmarks.yaml`, which
    rulebook R9 requires to be listed and disabled. `fork/tools/carbonbuild/` is
    still in the tree; step 1 was to retire it. Needs the owner-waiver label
    and a session whose repository scope includes `carbon-language/carbon-lang`.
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
    -   Exporting Carbon operator overloads to C++ (`W-054`, MISSING): solve
        Clang Sema lookup isolation cleanly instead of parking.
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
    -   PR 83: deducing template arguments through deferred generic class
        calls.
    -   PR 84: exporting Carbon operator overloads to C++ (action 5, `W-054`).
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

    PR 79 continues as PRs 101, 105 and 106, PR 81 as PR 109, and PR 80 in
    part as PR 111. PR 90 landed as PRs 94 to 96, 98, 100 and 103; its
    blockers check is cut again only if wanted.
