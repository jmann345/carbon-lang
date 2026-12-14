<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Fork Decision Log (Active Summary)

Compact registry of active fork design decisions (`F-001` through `F-022`). Keep
each entry concise (under 5 lines). Full pre-reset historical transcripts and
deliberations are archived in git history at commit `cb7821735`.

## Governance & Process Decisions

-   **F-001 (2026-07-19):** Target Carbon's official 0.1 milestone
    (`docs/project/milestones.md#milestone-01`) staged by executable conformance
    programs (`fork/conformance/`).
-   **F-002 (2026-07-19, updated 2026-11-30):** Merge `upstream/trunk` regularly
    on a staging branch; when upstream and fork implementations overlap, replace
    the fork's code with upstream's (`fork/rulebook.md` R1).
-   **F-005 (2026-07-19, superseded 2026-11-30):** Heavy Bazel/LLVM CI moved off
    the owner's PC to GitHub-hosted `Fork CI` (`.github/workflows/fork_ci.yaml`,
    with optional Google Cloud Build fallback in `fork/ci/`). Never run heavy
    builds on the owner's machine.
-   **DR-0 (2026-10-21):** Direction drifts from upstream Carbon are not
    permitted. Fork spellings realign to upstream's recorded direction.

## Active Language & Interop Decisions

### F-006: Error handling — `Core.Result` + postfix `?` (`Core.Try`)

-   `Core.Result(T, E)` uses `Success` / `Failure` alternatives (realigned to
    upstream in PR 70), desugared through `Core.Try` with `ImplicitAs` error
    conversion (`toolchain/check/handle_question.cpp`, 0 new SemIR
    instructions).
-   C++ exception interop uses `--cpp-exceptions={auto,none}`, catching thunks
    returning `Core.Result(T, Cpp.Exception)`, and `carbon/expected.h`.
-   Design paper:
    [fork/design-sprint/error-handling.md](/fork/design-sprint/error-handling.md).

### F-007: Unions - Native `union` declaration (2026-07-19)

-   Native `union` declaration with all-offsets-zero `CustomLayoutType`,
    designated single-field initialization, `Core.UnformedInit`, whole-union
    byte copy, and bidirectional C++ `TagTypeKind::Union` import/export.
-   Payload-carrying `choice` sum types use hybrid discriminant +
    `CustomLayoutType` payload storage (0.1 scope: trivially
    copyable/destructible payloads).
-   Design paper: [fork/design-sprint/unions.md](/fork/design-sprint/unions.md).

### F-008: Threading and atomics C++ interop

-   Fixed concrete Carbon function export as C++ callables (`std::thread`),
    trivially-copyable class export (`std::atomic`), and specialization-typed
    globals. Memory-model contract lives in
    `docs/design/interoperability/threads_and_atomics.md`.
-   Design paper:
    [fork/design-sprint/threading-atomics.md](/fork/design-sprint/threading-atomics.md).

### F-009: Function overloading — Marked `overload fn`

-   Closed `overload fn` sets resolved in Carbon by declaration-order
    first-match (with upstream positional defaults) and exported to C++ under
    C++ best-viable overload rules (divergence tested bidirectionally).
-   Design paper:
    [fork/design-sprint/function-overloading.md](/fork/design-sprint/function-overloading.md).

### F-010: Template structural conformance — `template constraint`

-   `template constraint` method and associated-function requirements satisfied
    structurally by a type's own members without an explicit `impl` (including
    imported C++ methods).
-   Design paper:
    [fork/design-sprint/structural-conformance.md](/fork/design-sprint/structural-conformance.md).

### F-011: Combined match control flow — `if (let ...)` / `let ... else`

-   `if (let P = e)`, `while (let P = e)`, and `let P = e else { diverge }` (and
    `var` forms) share `toolchain/check/refutable_binding.{h,cpp}` with zero
    lowering changes.
-   Design paper: [fork/design-sprint/if-let.md](/fork/design-sprint/if-let.md).

### F-012 through F-021: Standard library & C++ interop mappings

-   **F-012 (Slices):** `Core.Slice(T)` and owning `Core.Buf(T)` with fail-stop
    bounds checks, `IndirectIndexWith.Ref`, and transparent `std::span` mapping.
    Note: fork destruction hooks will rebase onto upstream `05a7ecbd3`
    (`SubobjectDestroy` / `DestroyImpl`) during the upstream sync.
-   **F-013 (Safe Carbon design):** Held PR 53 (`SAFE-1/2/3`) abandoned after
    upstream removed `bound` (`bd116f5e8`); archived content stays at
    `claude/carbon-fork-0-1-safe` (`2407efa74`) and
    `claude/carbon-fork-0-1-safe-wip` (`4d31da703`). It stopped twice on
    C++-boundary aliasing/mutation semantics, which the fresh post-sync design
    must resolve or isolate behind a narrow policy boundary.
-   **F-014 (Strings):** Byte-wise `str` comparisons, `i64` indexing, `+`/`+=`,
    and owning `Core.StringBuf` (`docs/design/strings.md`).
-   **F-015 & F-016 (Optional & Adapter destruction):** `Core.Optional(T)`
    comparisons, checked `Get`, ownership/destruction, and adapters destroyed as
    their adapted type (`docs/design/optional.md`). Matching `Core.Optional`
    waits on upstream's `Core.Match` design.
-   **F-017, F-018, F-019:** Reserved and unused (operator export `OX-1` parked;
    variadics `VA-1/VA-2` and templates `TP-1/TP-2` follow upstream designs).
-   **F-020 (`std::optional` / `std::variant` interop):** Value conversion
    between `std::optional<T>` / `std::variant<Ts...>` and
    `Core.CppCompat.StdOptional` / `StdVariant1..8` for `match` / `if-let` /
    `let-else`.
-   **F-021 (C++ templates on symbolic Carbon types):** Per-specific
    instantiation of imported C++ templates on Carbon generic/template type
    arguments.

### F-022: Simple assignment — `Core.AssignWith` where an impl exists (2026-12-14)

-   Shipping default: `x = y` calls `Core.AssignWith(U).Op` when impl lookup at
    the statement finds an impl for the type of `x`, with `U` the type of `y`
    as written. Every other assignment is performed directly, as before.
    Upstream's design asks for an impl for every assignment and has not settled
    tuples, structs and classes (leads issue 686).
-   Consequences until pruned, each pinned by a split of
    `toolchain/check/testdata/operators/overloaded/assign.carbon`: a type with
    an impl for one right-hand type is assigned directly from any other; a
    checked generic that does not require `Core.AssignWith`, and a template,
    assign directly whatever type they are given; an assignment above its impl
    in the same file is direct and is not diagnosed.
-   Prune when built-in types have impls and an assignment with no impl is an
    error (`docs/design/assignment.md`, "Extensibility").
