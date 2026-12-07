# Historical Carbon Review Patterns (Anonymized)

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

This reference distills recurring review findings from an empirical audit of
hundreds of historical Carbon Language toolchain pull requests, inline review
comments, and rejected or abandoned PRs. All personal names, handles, emails,
fork URLs, and PR numbers have been stripped; only reusable compiler engineering
standards remain.

## 1. Ground-up architectural rejections

Upstream Carbon maintainers routinely close mechanically clean PRs — and entire
PR stacks — when the underlying model is the wrong shape.

-   **Wrong calling-convention / type representation:** A full stack adding
    SemIR, check, and lowering support for generic function pointers was closed
    despite clean mechanics because C++ interop cannot wrap an arbitrary C++
    function pointer in a Carbon thunk without losing its representation. The
    right design required C++-specific function pointer types carrying C++
    signatures rather than forcing Carbon signatures onto C++ pointers.
-   **Modeling a template construct as a non-template special case:** A PR
    implementing functions with positional parameters outside the template
    machinery was rejected from the ground up because the number and types of
    parameters are deduced at each call site — making positional parameters
    inherently a function template feature.
-   **Transitional `Core` definitions leaking future-breaking surface area:**
    When staging a `Core` interface behind a temporary `constraint`, constrain
    it strictly (for example, `extend require impls ImplTrait; require impls
    Base;` rather than exposing extra members) so callers cannot depend on
    members that will disappear when the final interface lands.
-   **Unsettled language semantics smuggled into compiler heuristics:** A PR
    suppressing unused-variable warnings for all non-trivially-destructible
    types was blocked because it guessed author intent and risked silently
    hiding costly accidental unused objects instead of requiring an explicit
    language design decision.
-   **Making better behavior the default instead of adding flags:** A PR adding
    a new marker/flag to dump desugared implicit locations was closed in favor
    of evaluating whether the simpler default behavior removes the flag and
    prevents unexpected elision altogether.
-   **Dropping low-ROI encapsulation or heavy test scaffolding:** Narrowly used
    internal structs (used in only two `.cpp` files) and complex test harnesses
    for small grammars were dropped after review showed maintenance cost
    outweighed marginal encapsulation or build-time gains.

## 2. Compiler, cross-IR, and memory invariants

-   **Cross-IR ID and location confusion:** Frequent review catches in
    cross-file evaluation and importing include:
    -   Comparing a local `InstBlockId` against a source `InstBlockId`.
    -   Passing a source `InstId` to a helper expecting a local `InstId` (or
        passing a local `InstId` into `GetConstantValue` when it expects source
        IDs).
    -   Passing source-file `LocId`s directly to a local-file diagnostic emitter
        without translating or wrapping the source location.
-   **Unloaded `ImportRef`s and broken caching contracts:**
    -   Verify whether `ImportId` on an `AbsoluteInstId` actually loads an
        unloaded `ImportRef` before dereferencing it.
    -   Unconditionally inserting into a map or value store breaks the contract
        that `ImportId` returns the same ID for the same input; cache lookups
        and deduplicate value-store entries.
    -   After calling `DoAllWork`, re-fetch local specific data because the
        initial lookup may have enqueued work and returned `None` placeholders.
-   **Error instructions and canonical recovery shapes:**
    -   Any SemIR instruction can theoretically be an error instruction; check
        for `Concrete` or `Error` rather than assuming non-symbolic implies
        valid `Concrete`.
    -   On parse error recovery (for example, a bodyless lambda), emit an
        `InvalidParse` placeholder and route through the normal finish handler
        so downstream passes always see the canonical tree shape.
-   **No side effects in `CHECK` macros and no vacuous asserts:**
    -   Never call `GetConstantValue` or other mutating/importing helpers inside
        `CHECK(...)` — check-disabled builds must not produce different SemIR.
    -   Never compute an expected type from the value being validated right
        before asserting `actual->getType() == expected`, which makes the assert
        vacuously true and hides real layout bugs.
-   **Lifetime and stack-safety traps:**
    -   Never rely on NRVO for correctness when a returned struct's small-buffer
        pointer would dangle if moved; accept a pointer to caller-owned storage
        instead.
    -   Never iterate `llvm::reverse(...)` or a range adapter over a temporary
        container returned by value in a C++20 range-for loop (ASan
        `stack-use-after-scope`).
    -   Use stable storage (`StableStack` or IDs) instead of holding raw
        pointers or spans into growing vectors/tables across re-entrant calls.
-   **Lazy allocation on diagnostic paths:** Avoid eagerly creating
    `ImportIRInst` entries along normal execution paths solely to build a
    `LocId` if no diagnostic is emitted; construct locations lazily or pass a
    lightweight file-location wrapper.

## 3. API minimalism, layering, and naming

-   **Reject mega-parameter "DRY" helpers and boolean switches:** Reviewers
    repeatedly push back against combining two short functions into one complex
    helper taking pointer-to-map arguments or `bool as_object` flags. Separate
    clean functions and `static` file-local helpers beat premature DRY.
-   **Stop bad names early:** Challenge misleading names (e.g., naming a helper
    `*Witness` when it does not represent a witness, or mixing `FnPtr` and
    `FunctionPtr` in diagnostics and code) before they propagate across the
    codebase. Use `Try*` prefixes when failure returns `None`/`std::nullopt`.
-   **Keep tool scripts decoupled from CI hosting:** Do not hardcode GitHub
    Actions workflow concepts or fixed suite allowlists into general benchmark
    or tooling Python scripts; pass configuration via CLI flags.
-   **Portable APIs with internal `#ifdef`s:** Keep `#ifdef` platform branches
    inside function bodies so header APIs stay visibly portable, and omit
    meaningless platform-specific enum initializers.
-   **Docstrings and constants:** Keep docstrings synchronized with exact array
    bounds, error-return values (`None` vs. sentinel), and semantics. Replace
    raw magic numbers (like `0x7f`) with named constants or brief explanations.

## 4. Performance and compiler-pass hygiene

-   **Fast-path before allocation:** In call evaluation, check whether the
    callee is compile-time-callable _before_ converting arguments or allocating
    a new `InstBlock`, because runtime calls are the common case.
-   **Import cached constants instead of re-evaluating:** When evaluating across
    IRs, import and cache the constant value via `ImportIRInst` rather than
    re-running `TryEvalTypedInst`, which becomes quadratic inside constant
    loops.
-   **Avoid extra passes solely for error recovery:** Do not add an upfront
    validation pass on the hot non-error path merely to avoid creating an unused
    AST/IR node along an error recovery path.
-   **Measure performance claims rigorously:** Performance PRs (such as hashing
    or vectorization tweaks) must verify actual end-to-end effects (including
    code-layout noise) and statically assert critical vectorization assumptions
    where feasible, rather than landing speculative micro-optimizations.

## 5. Testing, diagnostics, and PR discipline

-   **Catch tests that do not test what they claim:**
    -   Returning `X` tests an object _of type `X`_, not a `FacetType` or
        `TupleType` value (whose type is `type`).
    -   Testing that compile-time-only builtins cannot be destroyed misses the
        real invariant: verify that objects of those types cannot be _created_.
    -   Do not add redundant tests for sub-interfaces (e.g., `SubobjectDestroy`
        or `TrivialDestroy`) that cannot hold without the base interface when
        the base interface tests already cover them.
-   **Keep tests minimal, fast, and clean:**
    -   Eliminate duplicated test cases, repeated library wrappers, and heavy
        preludes; use `min_prelude/none` when redefining `Core`-like entities so
        tests do not collide with future prelude additions.
    -   Use minimal inline reproductions that avoid unrelated secondary errors
        (such as stray binding-pattern diagnostics).
    -   Whenever a test intentionally contains invalid code (for instance, to
        verify deferred template checking), document that intent explicitly.
-   **Diagnostic caret and cascade discipline:**
    -   Check every moved diagnostic caret so it stays on the offending token or
        correction site rather than drifting onto the previous token.
    -   Flag duplicate diagnostics emitted for one root mistake (leave a clear
        `TODO` if fixing the cascade is genuinely separate work).
    -   Investigate missing earlier errors (e.g., why a syntax mismatch did not
        fire before discarding declarations).
-   **PR hygiene:**
    -   Never open large multi-concern PRs that force reviewers to skim; split
        orthogonal utilities, test migrations, and core compiler changes into
        focused PRs.
    -   Never mention "CI passed" or "prek passed" in commit descriptions.
    -   Keep commit messages concise and focused on _why_; move long background
        context to PR comments.
    -   Never force-push during review; it breaks inline comment anchors and
        hides incremental diffs.
