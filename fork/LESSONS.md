<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Engineering Lessons & Toolchain Gotchas

Keep this file under 150 lines. Prune obsolete lessons; never turn this file
into an append-only diary.

## Upstream Engineering Style versus Fork Anti-Patterns

A side-by-side audit of 520 upstream commits (`99cda60df..89dedca86`) against
early fork work revealed one recurring failure mode: **additive bolt-on bias**
(avoiding refactors of existing upstream files by stacking parallel state and
narrow feature gates). Follow upstream's **data-model-first** pattern instead:

1.  **Refactor shared abstractions; do not bolt on parallel stacks.**
    -   _Upstream (`c6b54b57e`, `StructPattern`):_ Recognized that
        `StructLiteral`, `StructTypeLiteral`, and `StructPattern` share
        field-stack and duplicate-name logic; extracted
        `toolchain/check/struct.{h,cpp}`, reused
        `Context::struct_type_fields_stack_` (0 new `Context` fields), kept
        `SemIR::StructPattern` a 2-field instruction, and handled `let`, `var`,
        parameters, and `match` uniformly.
    -   _Anti-pattern (early fork `W-077`):_ Added a duplicate
        `struct_pattern_names_stack_` in `Context`, invented 5 bespoke
        diagnostics, added a 3rd field to `SemIR::StructPattern`, and gated
        everything to `match` `case` only — colliding directly with upstream 5
        weeks later.
2.  **Route through shared deferred-action machinery; do not pre-filter.**
    -   _Upstream (`dbf02ad10`, `AddrOfAction`):_ 56 lines across 3 files, using
        `ActionExprCategory(ExprCategory::Dependent)` and unconditional
        `HandleAction<SemIR::AddrOfAction>`.
    -   _Anti-pattern (early fork `TP-1`):_ Used `ExprCategory::Value`, added an
        ad-hoc `IsOpaqueTemplateDependentType` pre-filter to minimize golden
        diffs, and diverged from `IsCallPerformable` (forcing a partial revert
        in `TP-2`).
3.  **Fix the underlying semantic model or trait hierarchy, not local
    symptoms.**
    -   _Upstream (`d50576ca1`, `GlobalRef`; `05a7ecbd3`, `Destroy`):_ Solved
        global `let`s language-wide with `GlobalRef` and lexical scope-walking;
        split `Core.Destroy` into `SubobjectDestroy & DestroyImpl` instead of
        special-casing destruction inside the compiler.
    -   _Good fork precedent (`handle_question.cpp`, `?` operator):_ Desugared
        onto existing SemIR machinery with 0 lowering changes. Its first version
        read the type of its operand outside the action machinery, and returned
        an error value without a diagnostic where a template hid that type: the
        statement vanished. An early exit that returns `ErrorInst` names the
        diagnostic that came before it, or checks that there is one.
4.  **Ship C++ unit tests and invariants, not only golden snapshots.**
    -   Upstream pairs compiler changes with `*_test.cpp` unit tests and
        verifiers (such as the SemIR SSA verifier `c2d9cde67` and `StableStack`
        `30318f87f`). New compiler data structures and invariants belong under
        `bazel test`.
5.  **Avoid long narrative justifications.**
    -   If a workaround requires a multi-paragraph explanation for why
        surprising code is safe, simplify or fix the root cause instead.

## What the Reviews Find

24 of the 40 Code Reviews of the pull requests 215 to 252 ended in `REVISE`.
Nearly all of the blockers have one of the first three shapes:

1.  **An axis that nobody varied.** It is not the number of programs: PR 245 ran
    1,370 of them, with 44 kinds of declarations in Carbon, and PR 249 ran 360.
    But 245 always used the name in the same few ways in C++, and no class in
    249 had a field with a protected constructor. The reviewer varied that. So
    list the axes first, from what the code can meet: what is declared, how it
    is used, where from, what its parts are, what the other language does with
    it. PR 252, the successor of 245, took the kinds of C++ name lookup as its
    axis, and 103 uses find what both reviews of 245 had found.
2.  **Two pieces of code that have to agree.** The orphan check and impl lookup
    (PR 243), a filter in front of the importer and the importer (PR 220), the
    key of a variable and its identity (PR 238). Let them share one function. A
    function that predicts what another part will do is a defect.
3.  **A flag for who asks, where the question is what for.** PR 231 set a flag
    while it completed a class itself, and Clang made the same lookup on its
    own. Ask for the state that decides, in one place.
4.  **Code with an error in it.** PR 657 had 4,836 generated programs and PR 659
    had 2,592, and none had a wrong result. But none had a misspelled type in a
    pattern or a misspelled name in a field, and each of these crashed the
    compiler. The type of an expression or a pattern can be `ErrorInst`, so
    `types().GetAs` needs a reason why it isn't, and `TryGetAsIfValid` needs
    none.

A generated program that fails on `trunk` and on the head proves nothing until
you have read its error. In PR 238, 48 of 124 never compiled because of a slip
in the generator, and these were all the programs of one axis.

An error that is new needs the most care: it rejects what somebody else wrote.
If the check can't be sure, keep the answer of `trunk` (PR 243), with a `TODO`
and a known-failure program for what stays wrong.

## Toolchain & Harness Gotchas

-   **`Core.PrintStr` does not link under `compile` + `link`.** Its body lives
    in `core/io.impl.carbon`, linked only by `carbon build` or Bazel
    `carbon_binary`. Use `Core.Print` / `Core.PrintChar` or `Cpp.std.cout` in
    conformance programs.
-   **Pass `--output-last-input-only` to `carbon compile`.** Default compile
    includes Core as extra compilation units; do not blindly copy
    `--no-include-carbon-core`.
-   **Derive syntax from working code** (`examples/advent2024/`,
    `toolchain/*/testdata/`, `fork/conformance/programs/`), never from design
    docs alone — parts of `docs/design/` remain unimplemented.
-   **First `carbon link` builds runtimes on demand** (takes minutes on a cold
    cache); always keep generous link timeouts in harnesses.
-   **Parallel conformance runs need private `--out` directories** so
    scoreboards do not clobber each other.
-   **`Fork CI` runs conformance without Clang's assertions.** That toolchain is
    a `-c opt` build. The devkit and the golden tests have the assertions, and
    Carbon's own `CHECK`s are in both. So a crash by an assertion of Clang or
    LLVM is no known failure: the program passes in CI. It can give wrong
    metadata or code silently there, so look at what it gives without the
    assertion, and pin the repair with a golden test. The result of a local run
    says "by an assertion that the toolchain of the gate does not have".
-   **`CONFORMANCE-BULLET` strings must match `fork/gap-analysis.md` exactly.**
    Verify with `python3 -B fork/conformance/runner.py --self-test` before every
    commit touching conformance programs or the gap table.
-   **Bidirectional divergence tests:** When Carbon and C++ semantics diverge by
    design (such as exported `overload fn` resolution under `F-009`), assert
    both sides in one program instead of adding a `.diff.cpp` oracle that would
    hide the divergence.
-   **Golden autoupdate fixpoint:** Because SemIR names embed source line
    numbers (`%x.locNN`), adding or removing `CHECK` lines above source code can
    require another pass; `kit.py update` repeats it until nothing changes.
-   **Markdown lint hazards (`rumdl` + `check-google-doc-style`):** Never let
    `#NNNN`, `*`, `+`, `-`, or `N.` start a wrapped prose line (reflow can turn
    it into a heading or list item). Wrap literal commands containing words
    flagged by Google doc style inside `<!-- google-doc-style-ignore -->` and
    `<!-- google-doc-style-resume -->` markers.
-   **Differential `.diff.cpp` oracles are excluded from `clangd-tidy`** because
    they are compiled at runtime by the conformance runner, not Bazel.
-   **Read CI outputs from the job log when artifacts are out of reach.** A
    session whose network blocks the artifact download host can still read
    `actions/jobs/<id>/logs`; since PR 108 the autoupdate patch and the
    scoreboard are printed there with their SHA-256. Check the hash before
    applying, and take the second marker pair: the first is the script echo.
-   **Commit or record a helper's work as it goes.** A helper session can stop
    mid-task, at a usage limit or otherwise. A finding that lives only in its
    working tree is lost or must be checked again from scratch.
