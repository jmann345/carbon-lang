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
        entirely onto existing SemIR machinery with 0 new SemIR instructions and
        0 lowering changes.
4.  **Ship C++ unit tests and invariants, not only golden snapshots.**
    -   Upstream pairs compiler changes with `*_test.cpp` unit tests and
        verifiers (such as the SemIR SSA verifier `c2d9cde67` and `StableStack`
        `30318f87f`). New compiler data structures and invariants belong under
        `bazel test`.
5.  **Avoid long narrative justifications.**
    -   If a workaround requires a multi-paragraph explanation for why
        surprising code is safe, simplify or fix the root cause instead.
6.  **Treat `fork/conformance/` as a regression net, never the work target.**
    -   Reverse-engineering a PR to un-skip one conformance file breeds
        benchmark-maxxing, temporary shims, and detours around missing compiler
        prerequisites. Scope from `docs/design/`, `proposals/`, and real
        compiler invariants, and pass an isolated Design Gate before coding.

## Toolchain & Harness Gotchas

-   **C++20 range-for temporary lifetime traps (ASan):** Never iterate
    `llvm::reverse(FnReturningTemporary())` directly in a range-for loop — bind
    the returned container to a local variable first or ASan fires
    `stack-use-after-scope`.
-   **Cross-OS integer ABI assumptions (Linux versus macOS ARM64):** `i64` maps
    to the target's `int64_t` (`long` on Linux x86_64, `long long` on macOS
    ARM64). Never write `7L` in C++ interop tests expecting an exact match for
    Carbon `i64`; use a portable `int64_t` / `__INT64_TYPE__` expression.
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
-   **`CONFORMANCE-BULLET` strings must match `fork/gap-analysis.md` exactly.**
    Verify with `python3 -B fork/conformance/runner.py --self-test` before every
    commit touching conformance programs or the gap table.
-   **Bidirectional divergence tests:** When Carbon and C++ semantics diverge by
    design (such as exported `overload fn` resolution under `F-009`), assert
    both sides in one program instead of adding a `.diff.cpp` oracle that would
    hide the divergence.
-   **Golden autoupdate fixpoint:** Because SemIR names embed source line
    numbers (`%x.locNN`), adding or removing `CHECK` lines above source code can
    require a second autoupdate pass; verify `bazel test
    //toolchain/testing:file_test` is clean.
-   **Markdown lint hazards (`rumdl` + `check-google-doc-style`):** Never let
    `#NNNN`, `*`, `+`, `-`, or `N.` start a wrapped prose line (reflow can turn
    it into a heading or list item). Wrap literal commands containing words
    flagged by Google doc style inside `<!-- google-doc-style-ignore -->` and
    `<!-- google-doc-style-resume -->` markers.
-   **Differential `.diff.cpp` oracles are excluded from `clangd-tidy`** because
    they are compiled at runtime by the conformance runner, not Bazel.
