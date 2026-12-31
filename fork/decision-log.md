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
    conversion (`toolchain/check/handle_question.cpp`). The blocks are always
    part of the function's body; what reads the result of `Branch` is an action,
    so that `?` works on an operand that depends on a template parameter.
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

-   Shipping default: `x = y` calls `Core.AssignWith(U).Op` only where impl
    lookup at the statement finds an impl; every other assignment is direct.
    Consequences: the fork-status note in `docs/design/assignment.md`. Prune
    when built-in types have impls and an assignment with no impl is an error.

### F-023: Simple assignment to an imported C++ class calls its `operator=` (2026-12-14)

-   Shipping default: `x = y` with `x` a class, struct or union imported from
    C++ and neither operand of a symbolic type calls the `operator=` that C++
    overload resolution selects. C++ decides which right operands are accepted:
    a conversion to the class that only a Carbon `ImplicitAs` impl provides is
    not applied (`y as Cpp.C` applies it), but see the PR 130 amendment for a
    right operand that C++ accepts only as a value. A right operand of tuple or
    struct type, a literal or an object, is offered to C++ as a braced list of
    its elements. A Carbon impl of `Core.AssignWith` for the pair is called only
    when C++ has no viable `operator=` for the operands, and without such an
    impl the statement is an error. A right operand of any other type that has
    no C++ mapping is an error at the C++ lookup, and no Carbon impl is reached
    from it. A field of such a type in an imported union is assigned the same
    way, which for a non-trivial `operator=` needs the field to be the active
    member, as in C++ (`docs/design/unions.md`, "Writes"). Assigned directly,
    with no `operator=` called: a C++ enum (its C++ candidates are built-in
    ones, which the operator import does not build for `=`); a Carbon class that
    adapts a C++ class; a Carbon struct, tuple or class that has a C++ member
    and is assigned as a whole; a symbolic right operand; and an assignment
    inside a generic or a template whose type parameter is later a C++ class,
    where the type of the left operand is symbolic or template-dependent at the
    statement. Prune when the direct path is gone.
-   Amended (2026-12-15, PR 114): `Core.AssignWith` is a core interface kind.
    A complete imported C++ class, struct or union `C` implements
    `Core.AssignWith(U)` when C++ overload resolution for `c = u`, with `c` a
    non-const lvalue of `C` and `u` a Carbon value of type `U` (a `const`
    prvalue for a class type), selects an `operator=`; `Op` calls it. So a
    checked generic that requires `Core.Assign` or `Core.AssignWith(U)`
    accepts `C` and calls that `operator=`, also from a temporary: the copy
    assignment where `C` declares the usual ones (concrete code move-assigns
    from a temporary), or a template `operator=` instantiated for
    `T = const C`. `C` and a class `U` are completed first, and a failed
    completion means no impl, with no diagnostic. A selected `operator=` that
    is deleted or inaccessible, and an ambiguity, are
    errors at every query of the impl, a speculative one included (C++'s
    `std::is_copy_assignable` answers `false` instead), as for the compound
    assignments. Access is checked from the scope of the first query, and
    the impl-lookup cache answers later queries with that result. No other
    type gets a C++ witness: a C++ enum, a pointer, a Carbon class exported
    to C++ and a Carbon type with a C++ member keep their Carbon or prelude
    impl, or none.
-   Amended (2026-12-16, PR 120): in a template, an assignment whose left
    operand has dependent category or whose operand type is
    template-dependent is decided per specific by an `AssignAction`, by the
    rules above and F-022 applied to the specific's operands, so a template
    given a C++ class calls its `operator=`. Only a checked generic that does
    not require `Core.AssignWith`, and a symbolic right operand, still assign
    a C++ class directly. A `const` left operand gets one error on
    instantiation, where concrete code reports two, because the specific
    attempts no direct assignment after the first.
-   Amended (2026-12-17, PR 130): the Carbon impl in the first bullet is reached
    only when C++ also has no viable `operator=` for a value right operand. When
    the lookup for the operands as written finds no viable candidate, the
    statement looks up `Core.AssignWith(U)`, and impl lookup selects the C++
    impl of the PR 114 amendment ahead of any Carbon impl, as it does for every
    core interface with a C++ impl (upstream code; the TODO in `LookupCppImpl`
    to compare type structures). So concrete code calls an `operator=(const
    U&&)` for a right operand that names a variable, which C++ rejects, and a
    deleted, inaccessible or ambiguous selection for a value is one error at the
    statement, in concrete code and when a generic is given the type, and the
    Carbon impl is not reached. Concrete code and a generic constrained by
    `Core.AssignWith(U)` call the same `operator=` there, and upstream's
    compound assignments have the same two steps (`BuildBinaryOperator`). Prune
    when upstream settles the TODO in `LookupCppImpl` to compare type
    structures; a golden that then flips is that question settling.

### F-024: Built-in types implement `Core.AssignWith` with a `primitive_assign` builtin (2026-12-15)

-   Shipping default: `Core.Int(N)`, `Core.UInt(N)`, `Core.Float(N)`, `bool`
    and every `T*` implement `Core.AssignWith(Self)` with a `final` impl and
    `Core.AssignWith(U)` for every `U: Core.ImplicitAs` to the type, each with
    the body `"primitive_assign"` (`(ref T, T) -> ()` for a type that supports
    a primitive copy, lowered to one `store`). So each satisfies `Core.Assign`.
    Invented here: the builtin's name and one builtin for all five families
    (after `"primitive_copy"`); `final` on the same-type impls only, so a
    library can add `i32 as Core.AssignWith(T)` and cannot change `i32 = i32`.
-   Amended 2026-12-27: `Core.Char` implements them the same way, so that
    `c += k` gets the default compound assignment of F-067 where `c = c + k`
    is valid (conformance types/char_compound_assign_default).
-   Still assigned directly: the C++-compatibility integer classes, the
    literal types and `type`; tuples, structs, choice types and classes
    without an impl, for which no accepted proposal states the rules
    (leads issue 686); and for the five families, a right operand that only a
    conversion built into the compiler accepts (`Base* = Derived*`), and code
    checked against a `Core` without `AssignWith` (the minimal preludes that
    tests use, and prelude libraries that do not import the assign library).
-   Rejected: a custom witness built in C++ for these types. Upstream's
    `LookupCustomWitness` builds witnesses only for destruction and the "fits
    in" constraints, and its C++ interop lookup builds a `Core.Copy` witness
    around `"primitive_copy"` for a C++ function-pointer type and for a C++
    enum (`toolchain/check/cpp/impl_lookup.cpp` at `7a3608bab`), types that
    have no Carbon library to hold an impl. These five families have such
    libraries, so the impls are written in the prelude.
-   Prune when upstream ships assignment impls for built-in types, or when an
    assignment with no impl is an error.

### F-025: Pointer equality — `T* as Core.EqWith(T*)` by address, not `final` (2026-12-15)

-   Shipping default: for every type `T`, the prelude implements
    `T* as Core.EqWith(T*)` (`core/prelude/operators/comparison.carbon`) on the
    runtime-only builtins `"pointer.eq"` and `"pointer.neq"`: `p == q` is true
    exactly when the two pointers hold the same address, reads neither pointee
    and is never a constant. Same type on both sides only: `T*` against
    `const T*` (a `fail_todo_` test until a later step) or a pointer to another
    type has no impl, and pointers have no `<`. Invented here: the rule and the
    two builtin names (after upstream's `pointer.is_null`); upstream's design
    has no pointer comparison, and its examples in `docs/design/classes.md`
    ("Alias") and `docs/design/generics/details.md` ("Is a derived class") use
    `==` on two pointers as identity.
-   Not `final`, which upstream's practice does not settle. For `final`: every
    parameterized `EqWith` impl of upstream's prelude is `final`
    (`core/prelude/types/int.carbon:93`, `uint.carbon:125`, `float.carbon:165`
    at upstream `50b740eec`), the reason `docs/design/optional.md` gives for
    the `Core.Optional` comparison impls. For non-final: upstream's blanket
    impls for `T*` are not `final` (`core/prelude/copy.carbon:46`,
    `default.carbon:30`, `operators/as.carbon:53` at `50b740eec`). Non-final
    keeps a library's `impl C* as Core.EqWith(C*)` for its own class valid and
    selected for `C*`, also in a checked generic over `T*` and inside
    `Core.Optional(C*)`. The library's impl must be declared in the same file
    before any use that looks up `C* as Core.EqWith(C*)`, such as `==` or `!=`
    on two `C*`; a use before it selects the prelude's impl and is diagnosed
    at that use (`fail_library_impl_after_use` in
    `toolchain/check/testdata/pointer/equality.carbon`). Consequence: every
    `Core.Optional(T*)` is matched by the prelude's `final` Optional
    comparison impl, so a library changes `==` on `Core.Optional(C*)` only
    through `impl C* as Core.EqWith(C*)`, and its
    `impl Core.Optional(C*) as Core.EqWith(Core.Optional(C*))` is the subsumed
    impl that p5337 makes an error.
-   Prune when upstream gives pointers an equality (adopt upstream's impl and
    builtins), or decides that a prelude `EqWith` impl for a built-in type is
    `final` (make this one `final`, which ends library pointer impls).

### F-026: `Core.Swap`, implemented by a C++ type through the `swap` that ADL finds (2026-12-15)

-   Shipping default: the prelude declares `interface Swap { fn Op(ref self,
    ref other: Self); }` (`core/prelude/swap.carbon`). A complete imported C++
    class or enumeration type `C` implements it when the unqualified call
    `swap(a, b)` on two lvalues of `C`, with the candidates that
    argument-dependent lookup alone finds, selects one viable function that
    returns `void`; `Op` calls that function. A deleted best candidate is an
    error at the use; no candidate, none viable, ambiguity, a non-`void`
    return, or an incomplete type (completion is attempted and its failure is
    silent) means no impl. A member `swap` is not consulted. Carbon types
    implement `Core.Swap` only with their own `impl`; there is no blanket impl.
-   Invented here, since upstream has no `Swap` interface and no rule for
    importing `swap` (`docs/design/README.md:3626`,
    `docs/design/generics/goals.md:605` at upstream `50b740eec` say only that
    `swap` will correspond to a Carbon interface): the name, home and
    signature; the `void` restriction (`std::ranges::swap` discards the
    result); and the absence of the move-exchange fallback of
    `std::ranges::swap`, which needs `Core.AssignWith` as a core interface kind
    (F-023).
-   No poison pill: `std::ranges::swap` adds a deleted
    `template<class T> void swap(T&, T&)` to the candidates, so that an
    unconstrained template found by ADL, such as `std::swap` when `std` is an
    associated namespace, is ambiguous with it, is not called, and the
    move-exchange is used instead. Here no such candidate is added, so that
    template is selected and called; for the types `std::swap` accepts, both
    paths move-exchange.
-   Same type on both sides (`Swap`, not `SwapWith(U)`): no 0.1 item needs a
    heterogeneous swap. If upstream chooses that shape, impls of `Core.Swap`
    change spelling.
-   Prune when upstream ships a swap interface or a rule for importing C++
    `swap` (adopt upstream's name and rule), or when a checked generic can
    move-assign a C++ class (add the move-exchange fallback and the poison
    pill). `Core.AssignWith` is a core interface kind since PR 114, but its
    C++ witness copy-assigns from a value, so it provides no move assignment
    for the fallback.

### F-027: A failed `var` parameter initialization also notes the argument (2026-12-16)

-   Shipping default: when a call initializes a `var` parameter, any diagnostic
    from that initialization gains the note "argument passed here"
    (`InCallArgForVarParam`) at the argument. The error itself stays at the
    parameter, where `var` parameter initialization reports it upstream. This
    covers a C++ `T&&` parameter, which is imported as a `var` parameter, so a
    failed implicit move `operator=` of an imported C++ aggregate, such as
    `a = {.x = 1, .y = 2};`, now points at its right operand. An argument
    with no location of its own, such as the parameter a thunk forwards, gets
    no note.
-   Upstream code gains a diagnostic note; no behaviour changes. A value or
    reference parameter already reports at the argument and is unchanged.
-   The note is `Info`, not a primary label at the argument, because the
    same scope also annotates diagnostics that are not about the argument's
    type, such as `StructuralRequirementUsed`.
-   Known redundancy: when the diagnostic is already reported at the
    argument, as `StructuralRequirementUsed` is for `VarParam(w.f)`, the note
    repeats the error's range.
-   Prune when upstream reports `var` parameter initialization diagnostics at
    the argument, or notes the call site itself.

### F-028: C++ witness builders complete the class before reading its members (2026-12-17)

-   Shipping default: `BuildCppUnsafeDerefWitness`, `BuildDefaultWitness` and
    `BuildCppSubobjectDestroyWitness` in `toolchain/check/cpp/impl_lookup.cpp`
    complete the C++ class first, as the range builders do (PR 112). A class
    template specialization that nothing has instantiated is instantiated and
    then implements `Core.CppUnsafeDeref`, `Core.Default` or
    `Core.SubobjectDestroy` as its members allow. A class that cannot be
    completed, such as one that is only declared, implements none of them,
    with no error of its own.
-   Upstream code gains the completion step. Upstream asserts in Clang's
    special member lookup on such a class for `Core.Default` and
    `Core.SubobjectDestroy`, and finds no `operator*` for `Core.CppUnsafeDeref`.
-   Coherence: `TryToCompleteType` is avoided where a type may become complete
    later. An imported C++ class's completeness is fixed once its headers are
    parsed, apart from template instantiation, which this call performs, so an
    earlier "no" cannot become a later "yes" for the same type.
-   Prune when upstream completes the class in those three builders. An
    upstream sync that also brings `BuildCppTrivialDestroyWitness` keeps the
    completion step in all three.

### F-029: A deduced return's conversion destroys only its own temporaries (2026-12-17)

-   Shipping default: `CompletePendingReturns` in
    `toolchain/check/return.cpp`, which converts each `return` of a function
    with `-> auto` once its return type is known, destroys only the
    temporaries that the conversion made (`AddAndDiscardTemporaryCleanups`,
    PR 132, `e57735e63`).
-   Upstream calls `AddAndDiscardScopeCleanups` there, in the merge base
    `7a3608bab` and in upstream `trunk` `1088a56` (2026-12-17, read with
    `git fetch`). It destroys the cleanups above the ambient depth of the
    scope around the conversion. A `let`'s temporary is below that depth and
    out of reach, but the temporaries of an earlier `return` in the same scope
    are not: `BuildPendingReturn` destroyed them without removing them from the
    stack. Upstream destroys them again, in the splice of the first pending
    `return`, and removes them. With one `return`, that is a second destroy on
    the same path: `return Cpp.C.Make().Get();` in a function with `-> auto`
    destroyed its temporary twice, in concrete code and in a template's
    specific (autoupdate run 50034364723). With several `return`s the destroy
    can land on another path (read, not measured). This is an upstream bug
    worth reporting.
-   The same holds where a `returned var` fixes the return type. In
    `fn F() -> auto { return Cpp.C.Make().Get(); returned var r: i32 = 0;
    return var; }`, the `return`'s temporary is destroyed twice on its one
    reachable path under upstream's call (autoupdate run 50055307440) and once
    under the fork's (run 50058290709): split
    `return_then_returned_var` of
    `lower/testdata/function/definition/deduced_return_destroy.carbon`.
    A `let`'s temporary is destroyed once per path under either call (the
    same file's two `let_before_*` splits).
-   The divergence is one call and a comment. Prune when upstream changes
    that call.

### F-030: C++ impls of `ref self` operator interfaces use a non-const lvalue object (2026-12-18)

-   Shipping default: `Core.Inc`, `Core.Dec` and `Core.AddAssignWith` to
    `Core.ModAssignWith`, whose `Op` takes `ref self`, are implemented by a
    class, struct or union imported from C++ through the operator that C++
    selects for a non-const lvalue object (`CppOperandCategory::NonConstLValue`,
    `toolchain/check/cpp/impl_lookup.cpp`, PR 144). The other operand stays a
    non-const prvalue. Any other `Self` keeps the prvalue object. A non-member
    that takes the class by `&` is viable, a member declared `&&` is not, and
    the object of a non-const member is passed by reference.
-   Upstream models the object as a prvalue (type-based `LookupCppOperator`;
    upstream `trunk` `eb019713b`,
    `toolchain/check/cpp/impl_lookup.cpp:302-345`). The object of a non-const
    member with no ref-qualifier is then passed by value
    (`ComputePassingModeForReferenceBinding`), so `c += u` through the impl
    called the operator on `acquire_value` of `c` (autoupdate run 49961573027),
    and a non-member taking `C&` was not viable (read, not measured).
-   `Core.Negate` and the arithmetic `*With` interfaces, whose `Op` takes `self`
    by value, keep the prvalue object, where a Carbon value is a `const` object
    to C++. Not changed here.
-   With a copyable class that has both an `&&` member subtraction and a
    conversion to `bool`, the fork selects the member on a private receiver
    before falling back to built-in subtraction. In
    `interop/cpp_operator_rvalue_bool`, subtracting 3 from the object numbered
    40 returns 237 and leaves the source at 40. Built-in subtraction after
    conversion to `true` would return −2. This records the existing behavior
    for direct calls, checked generics and templates (PR 476).
-   An enum imported from C++ is not a record, so it keeps the prvalue object,
    and a non-member `E& operator++(E&)` still does not implement `Core.Inc` for
    it in a generic. Not changed here.
-   Prune when upstream models the object of these interfaces as an lvalue.

### F-031: A C++ class converts to any base that C++ reaches without virtual inheritance (2026-12-18)

-   Shipping default: a derived-to-base conversion between two classes,
    structs or unions imported from C++ follows the path that Clang finds
    (`CXXRecordDecl::isDerivedFrom` with `CXXBasePaths`,
    `toolchain/check/cpp/base_path.cpp`, PR 145). It converts when the base
    is not ambiguous and no step of the path is a virtual base, and each step
    is the `base` field that import made for that base subobject. Access is
    not checked. A step from a Carbon class still follows its `extend base`.
    A path with a virtual step converts as F-032 says.
-   Upstream follows only the one base that import makes the Carbon base class,
    the unique base of the most preferred kind (polymorphic, then non-empty,
    then empty), and none when two bases tie (upstream `trunk` `eb019713b`,
    `toolchain/check/convert.cpp:1194`, `toolchain/check/cpp/import.cpp:766`).
    So it rejects a conversion to any other base, such as both bases of
    `struct C : A, B {}` with `A` and `B` non-empty.
-   The fork also rejects one conversion that upstream accepts: to a base that
    C++ calls ambiguous but that the preferred-base walk reaches. For
    `struct P : A { virtual void f(); }; struct B : A {}; struct E : P, B {};`,
    upstream converts `E` to `A` through `P`, and the fork reports
    `ConversionFailure`, as C++ rejects it.
-   Undoing a conversion, in the thunk for a Carbon override of a C++ virtual
    function, still follows the preferred-base walk, which is the path that the
    overridden function's class was reached by. There, C++ can call that class
    ambiguous when a virtual base holds a second copy of it.
-   Prune when upstream converts to bases other than the preferred one, and
    rejects an ambiguous base, by C++'s rules.

### F-032: A C++ class converts to a virtual base through a function Clang builds (2026-12-19)

-   Shipping default: when the path that Clang finds from one class imported
    from C++ to another has a virtual step, every class on every path that Clang
    records is imported from C++, and some recorded path to the base is public
    (the most accessible path decides, as in C++), the conversion calls `inline
    Base* _Nonnull F(Derived* _Nonnull p) noexcept { return p; }`, which Clang
    builds with internal linkage once per file and pair of classes
    (`GetOrBuildCppUpcastFunction`, `toolchain/check/cpp/base_path.cpp`, PR
    153). Clang's code reads the base's offset from the object's vtable.
    Pointers, references, values and member access all convert this way.
-   Access is checked on such a path only: a virtual base that only `private`
    or `protected` paths reach does not convert, as C++ rejects the implicit
    conversion, while a
    `private` non-virtual base still converts (F-031). The check keeps Sema
    from diagnosing an inaccessible conversion inside the built function.
-   A virtual path through a Carbon class exported to C++ does not convert.
-   Upstream rejects every conversion to a virtual base, with the TODO
    "Support derived-to-vbase conversions by generating a clang AST fragment"
    (upstream `toolchain/check/cpp/import.cpp`) and `fail_todo` goldens in
    `toolchain/check/testdata/interop/cpp/class/import/base.carbon`.
-   Prune when upstream converts to a virtual base, or when non-virtual paths
    check access too, which makes the two kinds of path agree.

### F-033: Deduction reads through a deferred generic class call (2026-12-19)

-   Shipping default: when a parameter's type is a template-dependent call that
    forms a generic class (`Holder(T)`, `Holder(T)*`, `Vec(N)`, `Core.Int(N)`),
    deduction matches the call's arguments against the argument type's
    specific, or against another such call on the same class
    (`DeductionContext::Deduce`, `toolchain/check/deduce.cpp`, PR 155). The
    call itself stays deferred, as upstream's `IsCallPerformable` defers it. A
    call that forms a generic interface is not read through: for `impl forall
    [template T: type] J(T) as K` that would accept a declaration that the
    checked form rejects, so such an impl keeps the checked form's
    `ImplUnusedBinding`.
-   This supersedes D-TP2-2's plan to wait for upstream and W-396's break
    condition (upstream's `deduce.cpp` deducing through a splice, which it
    does not as of upstream `43da41908`). Rulebook R1 has root language gaps in
    scope where upstream has not settled the mechanism; upstream has designed
    none here, so this is no second spelling of an upstream mechanism.
-   Prune when upstream's `deduce.cpp` deduces through a template-dependent
    splice or `call_action`: adopt upstream's case and drop this one.

### F-034: Carbon files and injected C++ have include locations in Clang (2026-12-20)

-   Shipping default: each Carbon file's Clang buffer, and the empty buffer
    that enters its module, is included at the start of Clang's main file, and
    each buffer that Carbon injects (`<inline c++>`, `<header import>`) is
    included at the Carbon location it comes from (`GetFileInfo` in
    `toolchain/check/cpp/location.cpp`, `InjectBuffer` and its callers in
    `generate_ast.cpp`, PR 158). Every pair of locations then has a common
    ancestor, so Clang can order them; before, sorting a Carbon candidate
    against a C++ one reached `llvm_unreachable`. Clang's incremental parser
    places its inputs at the start of the main file for the same reason
    (`clang/lib/Interpreter/IncrementalParser.cpp:132-148` at `c744694c6`);
    nesting a C++ buffer in its Carbon file is this fork's own step, so that
    locations order by source position and not by creation.
-   These include steps are not `#include`s, so diagnostic context leaves them
    out (`ClangImportCollector::emitIncludeLocation`); a real `#include` keeps
    its line.
-   Injected C++ is no longer in Clang's main file. Read in Clang at
    `c744694c6`: unused internal variables and unused `inline` internal
    functions no longer warn there (pinned in `unused_internal.carbon`);
    `-Wunreachable-code` and `-Wunused-macros` no longer run there;
    `-Wheader-hygiene`'s `using namespace` warning can fire there; the
    duplicated-global check no longer skips it; `ext_internal_in_extern_inline`
    takes its non-main-file wording; and module lookup for an `#include` there
    goes through the including file. Include-stack walks change too:
    `__INCLUDE_LEVEL__` is 2 in `inline Cpp` (pinned) and `__BASE_FILE__`
    names the main file.
-   Clang's order of candidate notes is not visible in tests: the renderer
    shows a file's spans in line order. What the tests pin is that sorting no
    longer crashes.
-   Prune when C++ is injected into the main file itself
    (`generate_ast.cpp`'s `TODO`), or when upstream gives these buffers
    include locations: adopt upstream's form.

### F-035: Carbon binary operator impls are C++ member operators (2026-12-20)

-   Shipping default: when Clang looks up one of the ten binary operator names
    (`+` to `>>`, interfaces `AddWith` to `RightShiftWith`) in an exported
    non-generic Carbon class, C++ sees the `Op` of every non-generic
    impl whose canonical `Self` is the class and whose interface is that
    operator's, as a public member (`ExportOperatorsToCpp` in
    `toolchain/check/cpp/export_operators.cpp`, PR 157). Clang asks again at
    each lookup, so C++ sees every impl above the code, as with functions. A
    template is instantiated at the end of the file, or at the first use that
    needs its result. A concept keeps its first answer for the same arguments.
-   Members are only the impls of the current IR and the class's IR. An impl
    elsewhere (such as the API file of an `.impl.carbon`),
    generic, or with an operand with no C++ type is not seen, with no
    diagnostic. Of impls whose members would have the same canonical unqualified
    C++ parameter types (`Cpp.T` and `const Cpp.T`, `Cpp.Num*` and
    `Core.Optional(Cpp.Num*)`, `i64` and `Cpp.long`), only the one with no
    top-level `const` operand is exported. If there is not exactly one, C++
    keeps the one that it used before the others were declared, or can't call
    any.
-   If the operands have exactly the types of an impl that C++ can't call, that
    is an error in C++. C++ gets a deleted function for these types alone, so it
    doesn't convert an operand for another impl. C++ can't call an impl with a
    result that has no C++ type, one that is only declared so far, a member that
    comes from a `default fn`, and some with the same C++ signature. The
    function is a template in the namespace of the class. So it hides nothing,
    and any other operator that is as good for these types wins. A concept or a
    `requires` that asks for such an operator is false, with no message.
-   Impls with the same C++ signature share this function. If Carbon's own C++
    lookup finds it, Carbon calls the impl that is for exactly these Carbon
    types, and ignores the function if none is. That is also so if the function
    is ambiguous with another template that is only a pack. In C++, this is an
    error.
-   Limits of that: for other operands, C++ doesn't know the impl. It can still
    convert them for another operator where this impl would be the better one
    (`interop/cpp_operator_converted_for_another.carbon`). `[]` has no such
    function, because it would have to be a member. A C++ operator template
    with a parameter pack doesn't always win: C++ takes it for as special as the
    function if its parameters are only a pack, or if both have a first
    parameter and a pack, as for `+=`. Then the use is ambiguous. One with a
    `volatile` parameter or operand can lose.
-   A file's C++ code may not declare a type that an impl in the file of the
    class needs, such as its result. C++ then finds the same operators as in a
    file that declares it, but it is an error to use this one. Limits, which
    `interop/cpp_operator_with_missing_*` has: each use of the operator is an
    error if the type is that of the operand, because C++ can't know here what
    converts to it. That needs one C++ syntax tree (`cpp-ast-per-file` in
    `fork/causes.toml`). The same is so if the type is in the interface of a
    constraint, in a field of type `T.(J.A)*`, in a class around the impl, in a
    method of a generic class that the result points to, or in a virtual
    function of an operand that is a class by value. If C++ can't call
    the impl in any file, a use with an operand that converts is only an error
    in the file without the type.
-   This file can't tell whether C++ can call such an impl in a file that
    declares the type: it can't if the result is a tuple. If another impl has
    the same C++ signature, and it depends on this which one C++ has, each use
    of the operator is an error
    (`interop/cpp_operator_with_missing_type_and_same_signature`). That is also
    so if C++ could call both, and would convert the operand for a third impl
    (`interop/cpp_operator_with_missing_result_and_same_signature`). In a
    `requires` or a concept, the answer is false instead, with no message
    (`interop/cpp_operator_with_missing_result_in_requires`). All of these need
    one C++ syntax tree, too. So does a result such as `Core.Optional(Cpp.Num)`,
    a generic class with a constraint. Its import is an error also in a file
    that declares `Num`
    (`interop/cpp_operator_with_generic_result_of_cpp_type`).
-   Limit: a result such as `str` only has a C++ type in a file that includes
    `<string_view>`. In another file, C++ doesn't know this impl for operands
    that convert, and can use another operator for them
    (`interop/cpp_operator_with_result_of_unincluded_header`).
-   Another file can have an impl for the class `X`, because the class `Own` of
    the other operand is there. That file has a member for it, as above. Each
    other file gets the template for operands of exactly these types, and it
    calls the impl. So it loses to each other operator that is as good, and a
    use only changes if C++ had none for these types. Where a template with a
    pack or a `volatile` parameter loses against it, as above, it also loses in
    the file of the impl, and both files call the impl. Such an impl is only
    looked for if C++ knows all classes that it names. A call of the function by
    its name, such as `operator+(x, own)`, only finds it after an operator `+`
    with an `X`.
-   Limits of that: only the file of the impl finds the operator for an object
    of a class derived from `X` or `Own`
    (`interop/cpp_operator_in_third_file_derived`), and only that file finds
    `[]` (`interop/cpp_subscript_in_third_file`). For an operator with
    `ref self`, a use is ambiguous if C++ can also convert the other operand for
    another operator (`interop/cpp_operator_in_third_file_ambiguous`).
-   If an impl is in the file of neither class, only this file finds the
    operator, as a member (F-052). C++ keeps one definition of a template from a
    header. If two such files use it with the same types, both get the operator
    of one of them (`interop/cpp_operator_of_one_file`).
-   The approved design (pull request 513) had a friend of `Own` there, which
    also takes such an object, and a member template for `[]`. A friend is as
    good as an operator that C++ code has for `X` and `Own`, or for a class
    derived from one of them. A program that uses such an operator would become
    ambiguous when the file of `Own` gets the impl. A member template hides the
    `[]` of a base class. In the design, the operator of the point above is a
    function that templates from headers don't find. This would be an error in
    programs that `trunk` gets right, with only one such file.
-   Carbon's C++ operator lookups (`FindClangOperator`) see the exports. When
    an export wins and C++ would pass every argument as is, Carbon uses its own
    impl lookup; otherwise it calls the winner. Ambiguities are diagnosed as in
    C++, so a new impl can make a Carbon use of a C++ operator ambiguous, and
    an export can win over a C++ operator that Carbon called before.
-   Limits, pinned in `export_binary.carbon`: an identity binding to an impl of
    another Carbon type (a `const` operand, an `AddWith(const Cpp.T)` impl
    alone, a hidden impl) sends Carbon to its own lookup, which may find another
    impl or none where `trunk` reached a C++ template; an export reached
    through a conversion beats a Carbon impl that C++ cannot see, so a new impl
    can change which impl a Carbon expression or impl lookup calls; impls reach
    a derived class only beside a C++ operand.
-   As a later overload in C++, a later impl can change what the same code means
    below it: it can be the better match, as in `x + 1.5` with an impl for `i32`
    and then one for `f64`, or make the use ambiguous.
-   A generic impl loses to a later impl that takes the operand through a C++
    conversion, because C++ only sees the second. If a Carbon expression above
    the later impl uses the generic one, that is an error, as for each impl that
    comes after a use which it matches: the same lookup has another result at
    the end of the file.
-   Limit: Carbon's impl lookup keeps a C++ operator that it found. If a
    constraint `T: Core.AddWith(U)` found one above a later impl that is the
    better match, Carbon still uses it below, and C++ uses the later one
    (`interop/cpp_operator_late_impl_after_constraint.carbon`).
-   Thunk names get `.<interface>.<fingerprint>`, from the impl's declaration.
-   Prune when upstream exports operators: adopt upstream's form.

### F-036: Integer and `bool` generic parameters are C++ non-type template parameters (2026-12-20)

-   Shipping default: a generic function's binding of type `bool`, `iN`, `uN`
    or a `Core.CppCompat` integer type exports as a `NonTypeTemplateParmDecl`
    of the mapped C++ type, at its own index (`ExportGenericBindings` in
    `toolchain/check/cpp/export.cpp`, PR 161). A binding of any other value
    type, such as `char` or a C++ enum, keeps the TODO. A C++ template
    argument becomes the Carbon constant of its C++ type, converted to the
    binding's type; C++ checks the range first.
-   The C++ thunk calls the Carbon function with the specific the template
    arguments made, as a `SpecificFunction`, and places the specific's
    arguments at the callee's binding patterns; `PerformCallToFunction` checks
    the arity of such a callee and skips deduction.
-   A generic class with such a binding exports since PR 174 (F-041).
-   Prune when upstream exports non-type parameters: adopt upstream's form.

### F-037: Carbon comparison impls are C++ member operators (2026-12-21)

-   Shipping default: `==` and `!=` export the `Equal` and `NotEqual` members
    of `Core.EqWith` impls, and `<`, `<=`, `>`, `>=` the `Less`,
    `LessOrEquivalent`, `Greater` and `GreaterOrEquivalent` members of
    `Core.OrderedWith` impls, under F-035's rules (`BinaryOperatorMembers` in
    `toolchain/check/cpp/operators.cpp`, PR 166). Thunk names get
    `.<interface>.<member>.<fingerprint>` for these members.
-   A member that an impl takes from the interface's `default fn` is not
    exported, because a thunk cannot yet call it with its own specific; today
    that is `EqWith.NotEqual`. C++20 then rewrites `a != b` to `!(a == b)`, and
    under Clang's default standard `a != b` is an error. Once the prelude makes
    `OrderedWith`'s members defaults over `Compare`, as the design says, an
    ordered operator that an impl does not write is not exported either.
-   An impl that writes `NotEqual` exports `operator!=` beside `operator==`, so
    C++20 uses that `operator==` neither reversed nor rewritten, for C++ callers
    and for Carbon's own C++ operator lookups alike. That is also so for the
    functions that other files get (F-035). With only `Equal` written, C++ uses
    the export reversed (`x == m` for `impl Meters as EqWith(Cpp.X)`) and
    rewritten (`x != m`). In a file that has neither class, this can win over
    the function for `x == m`, because it is a member
    (`interop/cpp_operator_in_third_file_equal_for_both`). Carbon's `x == m` and
    `x != m` then drop the reversed winner, which needs no conversion, and
    Carbon's own lookup on `Cpp.X` finds no impl; for `d == m` with `d` of a
    class derived from `X`, the reversed winner needs a conversion and Carbon
    reports the TODO `Rewriting operator== using operator== is not supported`. A
    reversed export can also beat a C++ `operator==(const X&, const Meters&)`
    that Carbon called before for `d == m` (`impl Meters as EqWith(Cpp.D)`); as
    with F-035's identity winners, Carbon then uses its own lookup, which is on
    the other operand and can never find the export's impl. With equal
    conversions, the C++ operator wins over the reversed export. Pinned in
    `export_comparison.carbon`.
-   Prune when upstream exports operators: adopt upstream's form.

### F-038: Carbon compound assignment impls are C++ member operators (2026-12-21)

-   Shipping default: `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=` and
    `>>=` export the `Op` of `Core.AddAssignWith` and its nine siblings under
    F-035's rules (`BinaryOperatorMembers` in
    `toolchain/check/cpp/operators.cpp`, PR 168). The export is the impl's own
    signature: `ref self` makes it a non-`const`, `&`-qualified member, and its
    result is `void`, where C++ convention returns `T&`. So C++ rejects it on a
    `const` object or a prvalue (`no viable overloaded '+='`), and chaining
    `(m += 1) += 2` or using the result `int r = (m += 2)` is a C++ error.
-   Carbon's own lookups for a Carbon `Self` model the object as a value, which
    the `&`-qualified export does not accept, so they never select a compound
    export: with `impl Meters as AddAssignWith(Cpp.X)`, Carbon's `m += x` after
    a C++ use calls the impl directly. A C++ class derived from an exported
    Carbon class reaches the export through its base, so Carbon's `d += n` on
    such a class calls the export; this is F-035's "impls reach a derived class
    only beside a C++ operand". Pinned in `export_compound_assign.carbon`.
-   Generic code reaches the export too: such a derived class satisfies a
    constraint `Core.AddAssignWith(i32)` by a C++ witness whose thunk converts
    to the base subobject (`export_compound_assign_holdout.carbon`; the
    conversion shows in the lowered IR of the `generic_derived_cpp_class`
    split of `export_compound_assign.carbon` in
    `toolchain/lower/testdata/interop/cpp/operators/`). Only
    `AddAssignWith` to `ModAssignWith` get such a witness, because
    `LookupCppImpl` covers no other compound interface; for `&=`, `|=`, `^=`,
    `<<=` and `>>=`, concrete Carbon code on the class works but a generic
    constraint finds no impl. That gap predates PR 168.
-   Prune when upstream exports operators: adopt upstream's form.

### F-039: Carbon unary operator impls are C++ member operators (2026-12-21)

-   Shipping default: `-`, `~`, `++` and `--` export the `Op` of `Core.Negate`,
    `Core.BitComplement`, `Core.Inc` and `Core.Dec` under F-035's rules
    (`OperatorMembers` in `toolchain/check/cpp/operators.cpp`, PR 170). C++
    names unary and binary minus alike, so one lookup of `operator-` exports
    both the `Negate` and the `SubWith` impls, and C++ picks by the number of
    operands.
-   The export is the impl's own signature. `Negate` and `BitComplement` take
    `self`, so they are `const` members returning `Result`. `Inc` and `Dec`
    take `ref self`, so they are a prefix `operator++()` and `operator--()`:
    non-`const`, `&`-qualified and returning `void`, as Carbon's `++a` is a
    statement with no value (`docs/design/assignment.md`). C++ `m++` and `m--`
    are errors, since no postfix form is exported.
-   Carbon's own lookups never select these exports, as in F-038. A C++ class
    derived from an exported Carbon class reaches them through its base, in
    concrete Carbon code and through a generic constraint on `Core.Negate`,
    `Core.Inc` or `Core.Dec`. `LookupCppImpl` builds no C++ witness for
    `Core.BitComplement`, so `^d` works on such a class only in concrete code.
    Pinned in `export_unary.carbon`.
-   Prune when upstream exports operators: adopt upstream's form.

### F-040: Carbon `IndexWith` impls are C++ `operator[]` (2026-12-21)

-   Shipping default: `[]` exports the `At` of each `Core.IndexWith(T)` impl
    under F-035's rules (`OperatorMembers` in
    `toolchain/check/cpp/operators.cpp`, PR 172), so impls with different
    subscript types are separate `operator[]` overloads. `At` takes `self` and
    returns `ElementType` by value, so each export is a `const` member returning
    a value, and C++ cannot assign through `r[i]`.
-   This follows the prelude (`core/prelude/operators/index.carbon`), whose
    `IndexWith` has only `At`. The design's `IndexWith` also has
    `Ref(ref self, ...) -> ref ElementType`
    (`docs/design/expressions/indexing.md`); a non-`const` `operator[]`
    returning `T&` is the expected follow-up once the prelude has it. Until
    then `GetClangOperatorKind` maps only `IndexWith.At`, and any other
    `IndexWith` member reaches its unsupported-interface diagnostic.
-   `IndirectIndexWith` is not exported: its `Ref` returns a reference, and
    the `IndexWith` that the prelude derives from it is a generic impl, which
    F-035 skips. A type with only `IndirectIndexWith` gives C++ no `operator[]`.
-   When the subscript type is a C++ class, Carbon's `r[x]` also runs a C++
    lookup, and F-035's rule decides: Carbon calls its own impl when C++ picks
    an export with identity conversions, and calls the export when C++ reaches
    it through a conversion. So with only `IndexWith(i32)` and a C++ `Key`
    that converts to `int`, Carbon's `r[key]` calls the `operator[](int)`
    export, where before this change it found no impl. A C++ class derived
    from an exported Carbon class reaches the exports through its base in
    concrete Carbon code. `LookupCppImpl` builds no C++ witness for
    `Core.IndexWith`, so a generic constraint on it finds no impl for such a
    class. Pinned in `export_subscript.carbon` and
    `export_subscript_holdout.carbon`.
-   Prune when upstream exports operators: adopt upstream's form.

### F-041: Integer and `bool` parameters of generic classes are C++ non-type template parameters (2026-12-21)

-   Shipping default: a generic class's binding exports exactly when a
    function's does (F-036), as a `NonTypeTemplateParmDecl` built by
    `ExportGenericBindings` (`toolchain/check/cpp/export.cpp`, PR 174). A
    specific's value argument becomes an integral C++ template argument of the
    binding's mapped type (`ExportClassSpecificToCpp`), and a C++ template
    argument becomes the Carbon specific as for functions, so `Carbon::Buf<3>`
    and Carbon's `Buf(3)` are one type whichever side names it first.
-   A specific that fails to monomorphize, such as `Buf(-1)` with an
    `array(i8, N)` field, is diagnosed by Carbon when C++ completes the class
    (``unable to monomorphize specific``), and its C++ class stays incomplete
    (`CarbonExternalASTSource::CompleteType` in
    `toolchain/check/cpp/generate_ast.cpp`). Clang then reports
    `implicit instantiation of undefined template`: two errors for one cause
    is the accepted cost. The class is never marked invalid, because Carbon's
    inline C++ runs Clang's code generation per top-level declaration and an
    invalid class there stops the compiler.
    Carbon diagnoses the specific once, and each C++ use that needs the class
    gets Clang's error.
-   A specific whose value argument is symbolic, such as `Buf(M)*` in a
    generic function's parameter, keeps a TODO
    (``failed to map specific value arg to C++``), so that function is not
    exported.
-   Upstream at the merge-base `7a3608bab` leaves this open: its
    `ExportClassSpecificToCpp` has `TODO: also handle non-type args`, and its
    `class/export/class.carbon` expects the invalid-bound error "during
    monomorphization triggered by the C++ code", which is what this does.
    Pinned in `class/export/non_type_generic.carbon`.
-   Prune when upstream exports non-type parameters: adopt upstream's form.

### F-042: Carbon interfaces are C++20 concepts (2026-12-22)

-   Shipping default: under C++20, a non-generic Carbon interface is a C++
    concept `Name<T>` in the C++ namespace of its own scope
    (`ExportFacetTypeAsConceptToCpp` in `toolchain/check/cpp/export.cpp`,
    PR 178). Its constraint calls a hidden `constexpr bool` helper template
    whose specialization for each type asks Carbon impl lookup, without
    diagnostics. This is the `interface I (nominal)` row of
    `docs/design/generics/template_constraints.md`; it follows F-010j's
    recommended side and does not decide it.
-   An alias of one or more such interfaces (`HasGet`, `HasGet & HasSet`) is a
    concept whose constraint is the conjunction of the interfaces'
    concept-ids, so C++ orders it against them by subsumption.
-   The answer for a type is computed when Clang first asks and kept, as C++
    caches a concept's satisfaction. An impl declared after that first use is
    not seen by later C++ uses, and nothing diagnoses it (pinned by
    `impl_after_first_query` in `interop/cpp/template/concept_export.carbon`).
-   Under C++17, the toolchain's default, and for template constraints
    (F-010i stays open), specifics of generic interfaces,
    rewrites and interfaces declared in a class, C++ lookup keeps the TODO
    `interop with unsupported type`; a generic interface itself is not
    found, as today. C++ cannot yet call an interface's members (`t.Get()`).
-   Upstream at the merge-base `7a3608bab` uses `clang::ConceptDecl` only to
    import C++ concepts (`toolchain/check/cpp/call.cpp:326`), and lists
    "named predicates into C++20 concepts" as a milestone
    (`docs/project/milestones.md:149` to `:150`).
-   Prune when upstream exports interfaces to C++: adopt upstream's form.

### F-043: Carbon named constraints are C++20 concepts (2026-12-22)

-   Shipping default: under C++20, a non-template, non-generic named
    constraint whose requirements are all on its own `Self` (`require impls
    I`, `require Self impls I`, `extend require impls I`) is a C++ concept
    `Name<T>` in the C++ namespace of its own scope
    (`TryGetConstraintConcept` in `toolchain/check/cpp/export.cpp`, PR 180).
    Its constraint is the conjunction of the concepts of what it requires
    (F-042's interface concepts and other named constraints' concepts), so C++
    orders it against them by subsumption, and satisfaction is Carbon impl
    lookup for each interface. One with no requirement is `true`, so it holds
    for every C++ type, even one that Carbon cannot import, for which an
    interface's concept is false.
-   A named constraint that requires something of another type, or has a
    rewrite, and template and generic named constraints, keep the TODO
    `interop with unsupported type`.
-   An interface's own `require` declarations are not part of its concept, so
    for `interface Z { extend require impls Y; }`, C++ does not see `Z<T>` as
    stricter than `Y<T>`, and overloads on both are ambiguous.
-   The fork's export design (`docs/design/generics/template_constraints.md`)
    has no row for a non-template named constraint; this is that row.
-   Prune when upstream exports named constraints to C++: adopt upstream's
    form.

### F-045: The C++ globals of a file are constructed before its Carbon variables are initialized (2026-12-23)

-   Shipping default: the initializers of a file's Carbon variables run after
    the constructors of all C++ globals of the file, at the same priority
    (`AddGlobalInit` in `toolchain/lower/context.cpp`), so they can use them.
    Upstream uses priority 0, which runs before all C++ constructors, and in a
    file that has both, the C++ constructors do not run.
-   A C++ initializer that uses a Carbon variable of the same file sees it
    before its initialization. Between files the link order decides, as in C++.
-   Prune when upstream orders the two: adopt upstream's order.

### F-046: Order of destruction of temporaries (2026-12-23)

-   Shipping default: the temporaries that the elements of an initializer were
    converted from are destroyed as C++ destroys them, relative to the object
    that is initialized. A `var` parameter and the cursor of a `for` are
    destroyed before them. A local `var` is destroyed after them
    (`PendingBlock::AddPendingCleanups` in `toolchain/check/pending_block.h`,
    PR 205; pinned by `types/class_destroy_order_diff`).
-   When temporaries die is in [ownership.md](/docs/design/ownership.md): those
    of a declaration at the end of its scope, where C++ ends them with the
    declaration.
-   Upstream leaves this open: `docs/design/values.md` at `428a0800c` has the
    open question "The lifetimes of temporaries is not yet specified." Its
    `PendingBlock` registers a `var` parameter with its storage, so only the
    temporaries of the first element outlive the parameter.
-   Prune when upstream specifies the lifetime of temporaries: adopt it.

### F-064: Temporaries that die together (2026-12-27)

-   Destroy all temporaries that die together in reverse order of completed
    initialization, as in C++. This includes temporaries made by conversions
    and operators. Their lifetimes stay the same. F-046 still places a `var`
    parameter and a `for` cursor before their initializer temporaries in
    destruction order, and a local `var` after them.
-   The checker orders adjacent call results within one lifetime by the call
    that initializes each object. This includes a `var` argument initialized
    by a call. Adding a qualifier does not make a new object. Registration
    order is preserved across other cleanups, including an aggregate
    initialized from a literal.
-   Registration can be too late. A literal can finish before a nested call
    in the next argument, but the outer call registers the literal after
    the nested call's argument (`types/cleanup_late_literal.carbon`).
-   Registration can also be too early relative to another argument. A
    field conversion can construct an object after the next argument was
    evaluated. Whether copying a generic field does so depends on the
    specific (`types/cleanup_literal_copy.carbon`).
-   If `?` exits in a later argument, the checker destroys the components of
    an earlier literal at their individual positions. On success the class
    they initialize can finish later, after a temporary used to compute
    another field (`error_handling/question_pending_class_argument.carbon`).
-   Before this change, the same call in
    `toolchain/check/testdata/operators/question_pending_objects.carbon`
    (lines 408–453) destroyed 3, 2, 1 on early return and 3, 1, 2 on success.
    `error_handling/question_destroys_pending_diff.carbon` compared nested
    calls with C++ only on early return because the orders differed on success.
-   The rule applies to ordinary cleanups and to the cleanups recorded
    within one delayed action, including a pack expansion. Ordering across
    actions and between actions and ordinary cleanups remains open. An
    initializer supplied by another action can also interrupt the ordering
    within a single action (`types/cleanup_from_another_action.carbon`).
-   The completion order of two arguments is that of
    [evaluation order](/docs/design/pattern_matching.md#evaluation-order): the
    earlier argument is converted before the later one is evaluated. The checker
    still converts the elements of a literal, the operands of an operator and
    what a `?` follows after the last one, and so do delayed actions. What this
    entry says about a late conversion describes that defect
    (`operand-conversions` in `fork/causes.toml`) and not a rule.
-   `docs/design/values.md` leaves temporary lifetimes open. Prune this entry
    and adopt upstream's order when upstream specifies it.

### F-047: `partial T` of a type parameter (2026-12-30)

-   Shipping default: `partial` can be applied to a type if only a specific
    tells what kind of type it is, such as a type parameter `T` or `T.Elem`
    (`CanBePartial` in `toolchain/check/handle_operator.cpp`). A specific in
    which that type is no `base` or `abstract` class isn't an error: `partial T`
    then has the representation and the destructor of `T`.
-   In a checked generic, the result of an expression that creates an object of
    type `partial T` doesn't convert to `T` or to an adapter of `T`, not even
    with `unsafe as`: only a specific tells whether a vtable pointer has to be
    stored. A template converts in each specific. A pointer, or an object that
    a variable holds, still converts with `unsafe as`.
-   For an adapter `Wrap` of `T`, a `partial Wrap(T)` still converts to
    `Wrap(T)`, and no vtable pointer is stored
    (`types/partial_completed_in_checked_generic`, and
    `types/partial_adapter_made_by_interface` for the result of an interface
    function).
-   A type has each qualifier once and in one order. `partial (partial C)`,
    which a specific can form, is `partial C`, and `partial (const C)` is
    `const (partial C)`, the only order that can be written (`EvalConstantInst`
    in `toolchain/check/eval_inst.cpp`). Limit: an `impl` for each `partial T`
    isn't found for that type in a specific
    (`generics/impl_for_partial_of_const_argument`).
-   `docs/design/classes.md` allows `partial` for a `base` or `abstract` class
    only. Proposal 7362 intends to relax that, and upstream's prelude has an
    impl for `partial T` as a comment, "uncomment when `partial` can be applied
    to all types".
-   Prune when upstream uncomments its impl: adopt upstream's rule.

### F-048: Objects of a file-scope declaration live until the end of the program (2026-12-23)

-   Shipping default: the objects that the initializer of a `let` or `var` at
    file scope or in a class creates have static storage. They live as long as
    the program and are not destroyed, as a file-scope `var` is not
    (`FunctionContext::CreateStorage` in
    `toolchain/lower/function_context.cpp`). That is the end of the scope of the
    declaration, where a function ends their lifetime too.
-   A file-scope `let` refers to its object and does not copy it, as a local one
    does. So the `let` of a class that is bound to a `var` shows a later change
    of the `var`, where it was a copy before. "Value expressions" in
    `docs/design/values.md` calls a use after such a change an error.
-   A `let` that is read before its initializer ran, from an earlier initializer
    of the file or of a file that is linked before it: if the address of its
    object is a constant, the read finds the object, which holds zeros, as a
    `var` does. If the initializer finds the address when it runs, the read
    uses a null pointer and the program crashes, as with a C++ reference. That
    is so for `let c: C = *GetPtr();`, for a `let` of a class that is bound to
    another `let`, also of the same file (`let d: C = c;`), and for a pointer
    inside the value of a tuple or struct. It was a zero before for a class
    alone.
-   Not decided here: whether file-scope objects are destroyed at the end of the
    program. That is one question for `var` and `let`.
-   Upstream leaves this open: `docs/design/values.md` has the open question
    "The lifetimes of temporaries is not yet specified.", and
    `docs/design/README.md` calls the semantics of declarations at file scope
    provisional. Its code puts the objects on the stack of `__global_init` and
    copies the object of a `let` byte by byte.
-   Prune when upstream specifies either: adopt it.

### F-049: A private or function-local Carbon entity has an ABI tag in C++ (2026-12-23)

-   Shipping default: a class, variable, function, interface or named constraint
    that is private to its library gets an ABI tag in C++, so Clang mangles
    `Carbon::C` as `_ZN6Carbon4Main1CB23private<fingerprint>E`. A C++ template
    or function that uses it then has another symbol than one that uses the
    private `C` of another library (`AddAbiTagIfNeeded` in
    `toolchain/check/cpp/export.cpp`). A member of a class has the tag of the
    class. The fingerprint is the one in Carbon's own names of private entities.
    An alias of a variable uses the pattern from the file that owns its storage.
-   What a function declares is in C++ in the namespace of the function's
    package, with the tag `local<fingerprint>`, and C++ code can't find it by
    its name. A function without a name is `<lambda>` there. C++ can't use what
    a generic function declares yet.
-   Rejected: internal linkage. Then each file that uses the entity has its own
    copy of the static members of a template.
-   The Microsoft C++ ABI has no such tags, so the two still share symbols
    there.
-   Prune when upstream mangles private entities in C++: adopt upstream's form.

### F-050: The size of a type is a multiple of its alignment (2026-12-23)

-   Shipping default: the object size of every type is a multiple of its
    alignment, as `sizeof` is in C++. So the elements of an array, of a slice
    and of a buffer and a C++ pointer step are the same distance apart
    (`ObjectLayout::size` in `toolchain/sem_ir/type_info.h`, PR 229). `i24` has
    4 bytes and `i96` has 16. Struct and tuple types follow the rule because a
    class can adapt them, and an adapter has the layout of the type that it
    adapts.
-   Nothing is placed in the tail padding of a Carbon class, by either language.
    The exported C++ class has an unnamed bit-field for each byte of it
    (`ExportTailPaddingToCpp` in `toolchain/check/cpp/export.cpp`), which is no
    member, but data that C++ doesn't share. One type trait sees it: a class
    without fields over a C++ class with tail padding has no standard layout.
-   [Empty Carbon classes](/docs/design/classes.md#empty-carbon-classes)
    (PR 620) have positive complete size and array stride. An empty base or
    a C++ `[[no_unique_address]]` member can overlap other data, which a copy
    must preserve. An ordinary field reserves its full size because C++ can
    write that many bytes. Exporting it as `[[no_unique_address]]` would lose
    that guarantee. On Linux x86-64 an empty field before an `i32` costs
    4 bytes including padding. The toolchain still gives the class size zero.
-   Not covered: C++ takes some adapters for empty classes, and can place a
    member over them (F-057).
-   **This overrides a choice of upstream.** Its pull request 7066 says: "We
    allow tail padding reuse for structs and tuple types (and by extension, for
    classes, since they use structs as their object representation), but not for
    arrays." Its 7071 uses "the Carbon-determined size and alignment for
    Carbon-defined classes, rather than allowing Clang to work one out for
    itself using the C++ rules". So a class with an `i64` and an `i32` has 12
    bytes there, 16 apart in an array, and C++ sees `sizeof` 12 and steps by 12
    over the same array. Neither text mentions that. Take the fork's side in a
    sync, also for the golden tests `interop/cpp/class/export/layout` (`sizeof`
    12 and 16, where the fork has 16 and 24) and `struct/layout`.
-   Why not pack the fields and give C++ the size 16: C++ may write `sizeof`
    bytes to a field, for example with placement new or `memcpy`, and would
    overwrite the next one. An `i96` of 12 bytes also has no LLVM type: LLVM's
    takes 16 on the targets that we have, so a class with a field after it
    stops the compiler.
-   Cost: a class with a padded field or base class can be larger, and golden
    output differs from upstream's where a type has padding at its end.
-   On Linux x86-64 this fork proposes that an
    [empty C++ base](/docs/design/interoperability/README.md#empty-c-bases-in-carbon-classes)
    retain its alignment and be allowed to overlap a field. Always
    reserving its complete size would put padding before the first member of
    some standard-layout classes. Always sharing would give distinct bases of
    the same type the same address. The choice depends on the subobjects at
    that address, including those reached through imports. Under this
    proposal the compiler would record the empty types at offset zero,
    check every field and protect a live field against a full-width C++
    return into the overlapping base. The
    [comparison with native C++](https://github.com/jmann345/carbon-lang/actions/runs/52737126605/job/163221264818)
    exposed both errors.
-   Prune when upstream makes `sizeof` of an exported class agree with the
    distance between the elements of an array: adopt its layout.

### F-051: A class that is not `abstract` implements every `abstract` function (2026-12-23)

-   Shipping default: a class that is not `abstract`, a `base class` included,
    is an error if it leaves an `abstract` function of its base without an
    `override fn` (`BuildVtable` in `toolchain/check/class.cpp`). A C++ function
    with `= 0` is an `abstract` one.
-   `docs/design/classes.md`, "Virtual modifier keywords": "Only abstract
    classes may have unimplemented abstract methods." The table below says that
    such a function "may not be mentioned if `D` is not final", which can be
    read as allowing it in a `base class`. The sentence decides, because an
    object of a `base class` can be made.
-   Upstream at `9a5a45307` has no such error. In its golden test
    `interop/cpp/class/import/abstract.carbon`, the split
    `derive_base_from_abstract` has a `base class` without the override. Here it
    has the override, `fail_derive_base_without_override` has the class as it
    was, and `todo_fail_derive_final_from_abstract` lost its `todo_`.
-   Prune when upstream diagnoses it: adopt its diagnostic and its splits.

### F-052: An `impl` in an impl file needs a name of that file (2026-12-23)

-   Shipping default: the orphan rule compares files and not libraries
    (`DiagnoseOrphanImpl` in `toolchain/check/impl_validation.cpp`). An `impl`
    in an impl file is an error if its type structure has only names of other
    files, the API file of the library included. "Orphan rule" in
    `docs/design/generics/details.md` (proposal 7140) says so.
-   The error needs certainty. If the type structure has a part that the check
    doesn't look into, such as a `==` constraint, or a name that belongs to no
    Carbon file, such as a C++ function, function pointer type or template, a
    name of the API file is enough, as before. Then other files can find a
    different `impl`, or none.
-   One exception, which the design rejects: the self type is a class that this
    file defines and the API file only declares. The design wants the `impl` to
    be declared in the API file and defined in the impl file, and the toolchain
    can't do that yet (`code_org/impl_declared_in_api_file`). Without the
    exception, such a class could have no destructor of its own. It is
    incomplete in other files, so they can't copy, pass or destroy an object of
    it.
-   Two `impl`s have no accepted form until then, neither in the API file nor in
    the impl file: for an interface that the API file only declares, and with a
    function that takes or returns such a class by value, such as a conversion
    to it.
-   What stays open: another file that looks up an `impl` for the incomplete
    class can find another one, for example a blanket `impl` of the API file
    (`code_org/impl_of_class_defined_in_impl_file`).
-   Not decided here: a C++ class counts as a name of every file that uses it,
    as upstream, so an `impl` for it is accepted in every file and library.
    `docs/design/README.md` has a TODO about a Carbon wrapper library for each
    C++ library.
-   The orphan check and impl lookup look at the same names
    (`VisitNamesInTypeStructure` in `toolchain/check/type_structure.cpp`): each
    entity in the self type and in the arguments of the interface, also in
    values and in the constraints of a facet type. Upstream's check knows
    classes, and interfaces and constraints only if they are generic, and its
    lookup misses named constraints and some lists of a facet type.
-   Upstream compares libraries. One upstream test needs that: the split
    `import_generic_with_different_specific.impl` in
    `impl/import_generic.carbon`, whose comment says "so they are allowed". It
    is `fail_...` here, with the same lines, and
    `import_generic_with_class_of_impl_file.impl` is the accepted form. In
    `impl/orphan.carbon` upstream has a TODO to reject what the exception
    accepts; that split is unchanged.
-   Prune the exception when an `impl` that the API file declares can be defined
    in the impl file. Prune the rest when upstream compares files: adopt
    upstream's version and its tests.

### F-053: The vtable pointer of an adapter's object that converts from `partial` (2026-12-29)

-   Shipping default: the conversion of an initializer from `partial A` to `A`,
    for an adapter `A`, stores the pointer to the vtable of the class at the end
    of the chain of adapters that starts at `A` (`GetAdaptedClassWithVptr` in
    `toolchain/check/convert.cpp`). The object of a base class that is an
    adapter gets this pointer when the field `base` is initialized, also in a
    `partial` object: no derived class stores one there.
-   `docs/design/classes.md` has the conversion in "Partial class type" and says
    in "Adapters" that the virtual functions are a part of the representation
    that an adapter shares. It does not name this case. If an adapter in the
    chain adapts a `partial` type or a `Core.MaybeUnformed(T)`, its object holds
    no complete object, and nothing is stored. The conversion from an adapter of
    `partial C` to `C` completes the object and stores the pointer, also in two
    steps through `partial C`.
-   Not done yet. The object then has the pointer that it had before, which is
    right if it was complete once, and otherwise null or that of a C++ class:
    -   a class that extends a C++ class. Clang emits its vtable, for which the
        file that lowers the store needs the C++ declaration
        (`interop/partial_adapter_over_cpp_base`);
    -   a class that is generic or in a function
        (`types/partial_adapter_of_generic_or_local_class`). Each file that uses
        its vtable emits it and lowers functions, which can call C++ functions
        that only another file has. For every other class, the store only adds a
        reference to the vtable (`DefiningFileOwnsVtable`);
    -   a checked generic in which only a specific tells at which class the
        chain ends (`types/partial_completed_in_checked_generic`). That needs a
        store in each specific;
    -   a constant, if the class inherits its pointer
        (`types/constant_object_of_derived_adapter_dispatches`). With the
        pointer, a virtual call would get the constant for the object of the
        base class, which is not a part of the constant for the whole object;
    -   an object that is a constant only in a specific, as for a call of an
        `eval fn` with a symbolic argument
        (`generics/partial_adapter_of_symbolic_constant`). The store is dropped
        while the constant is symbolic.
-   Prune when upstream completes such objects: adopt its rule.

### F-066: An exported override keeps the access of the base signature (2026-12-27)

-   Carbon looks up the base signature, even for a `private override fn`. Until
    upstream decides otherwise, an access keyword on the override does not
    change the access that C++ sees. Lookup in a C++ base accounts for
    inheritance and `using`. See `interop/cpp_export_override_access_keyword`.

### F-054: A name that C++ cannot have is hidden in C++ (2026-12-23)

-   Shipping default: a Carbon class or namespace can declare a name for
    something that is not exported to C++, such as an alias of a generic
    interface or of its function, a `let`, or a method with the name of the
    class. C++ finds a deleted function under that name, and where only a type
    or namespace can be meant, such as before a `::`, an undefined struct. So a
    use of the name is an error, except where C++ accepts an incomplete class,
    as in `struct Derived::Name* p;`. Before, C++ silently used what it found
    next: a member of a base class, of another base class of a derived C++
    class, or a name of an enclosing scope, where Carbon uses what it declares.
-   This is C++'s own rule, that a declaration hides those of the base classes
    and of the enclosing scopes. So a private or protected name hides them too,
    as a private method does, although Carbon code outside of the class goes on
    to the base class.
-   Under the name of the class itself, C++ finds the class, as in each class of
    C++. So a method with that name is not callable, and a derived C++ class can
    still name the class.
-   A lookup that is not a use, for example to detect a member, reports nothing
    new. `d.Base::Get()` still names the member of the base class. A name that
    Carbon does not declare is unknown as before (`no member named`).
-   Carbon code that uses the name through a C++ class derived from the Carbon
    class gets the error too, because Carbon asks Clang there. It called the
    member of the base class before.
-   C++ still looks in the namespaces of the arguments of an unqualified call
    `Name(x)`, because it does so if it finds a function. So C++ code in the
    `Carbon` namespace can silently call a function `Name` of the namespace of
    `x`, where a variable or type under that name would stop the lookup (known
    failure: `interop/cpp_hidden_name_found_by_argument`).
-   This holds for each name that is declared in the class or namespace, and for
    an alias of a function, a type or an interface in Carbon. Another alias can
    be of a field, or of something that C++ declares. A namespace-scope alias
    of a C++ free function under its own name now gives C++ the declarations
    that Carbon found when it first looked up the name in that file, including
    overloads and function templates. Later overloads do not join that set,
    even if they precede the alias. For other
    aliases, until an alias is exported as what it names, C++
    goes on after it, as before. It finds the same thing if that has the same
    name in a base class or an enclosing scope, and otherwise can silently use
    something else (known failures: `interop/cpp_alias_renamed_cpp_function`,
    `cpp_alias_of_other_field`, `cpp_alias_of_carbon_constant`).
-   Operators are not names of members in Carbon. They follow F-035.
-   Upstream at `9a5a45307` has the same defect, by its code. Prune when it
    exports these names, or declares something under them.

### F-056: The vtable of a Carbon class has the layout of C++ (2026-12-23)

-   Decision: the vtable of each class with a virtual function has the layout
    that C++ gives the class, also if the root of the hierarchy is a Carbon
    class and if no file of its library has `import Cpp`. A function that a
    class with a Carbon root introduces has two entries, one for calls and
    overrides in C++ and one for those in Carbon, because the two have different
    calling conventions. In each vtable one of them is the implementation, and
    the other calls it.
-   `docs/design/README.md`, "Inheritance", promises that classes of both
    languages can inherit from each other "even with virtual methods", and
    `docs/project/milestones.md` has "Type hierarchy roots in both C++ and
    Carbon" for 0.1. No design page has a format. The 32-bit offsets are a
    choice of upstream's toolchain (its pull requests 5231 and 5308), and C++
    code that called a virtual function of such a class crashed.
-   Rejected: methods that are not virtual for C++ (C++ could not derive from
    the class), and a second table in front of or behind the first. Two more
    need a patch of Clang, which upstream could make, but the fork would have to
    carry it: one entry with a calling convention of Carbon that Clang learns,
    and offsets that Clang reads for a Carbon root.
-   Not there yet: type information and an entry for the destructor in the
    vtables that Carbon defines, and two entries for a function that a Carbon
    class adds to a hierarchy with a C++ root.
-   Prune when upstream has a format that C++ can read: adopt it.

### F-057: C++ sees a choice, and an adapter of plain data, as bytes (2026-12-24)

-   Shipping default: the C++ class of a choice has one private member, an array
    that covers the whole object. So has that of an adapter whose destruction
    does nothing, whatever type it adapts, unless that is a C++ class that can't
    be copied by its bytes (`ExportObjectBytesToCpp` in
    `toolchain/check/cpp/export.cpp`), or a type for which the toolchain doesn't
    find out that the destruction does nothing, such as `Core.Optional(i32)`
    (`interop/cpp_adapter_of_optional`). C++ copies, passes and returns the
    bytes of such an object, also if it has a `Core.Copy` of its own. An `impl`
    of `Core.DestroyImpl` or `Core.Copy` for a tuple, struct or array type
    itself, or for a C++ class, is not looked at, so C++ does not use it.
-   Before, both were classes without data for C++. So every use by value was
    wrong, and nothing reported it: C++ got another alternative than the one
    that a Carbon function returned.
-   No page said what C++ sees of either. `docs/design/classes.md` says that an
    adapter "has the same data representation as its adapted type", and
    `docs/design/unions.md` counts a choice with trivially copyable members as
    trivially copyable. Upstream at `9a5a45307` exports neither.
-   The member has no name that code can use, so C++ cannot read a choice or get
    at the adapted object. Two type traits change: `std::is_empty` and
    `std::is_aggregate` are false. C++ also cannot copy an adapter in a constant
    expression any more, as for each exported class with fields.
    `std::has_unique_object_representations` stays false, because some of the
    bytes can be padding. For that, the array has vectors of one byte.
-   Until 2026-12-31, an adapter with a `Core.Copy` of its own was an empty
    class, too. An adapter of a number needs one to be copied at all, and C++
    got another number than the one that a Carbon function returned.
-   What C++ sees of an adapter depends on `Core.DestroyImpl` for the type that
    it adapts. So an `impl` of that for `Box(i32)` has to be declared before C++
    completes an adapter of `Box(i32)`; after it, it is an error.
-   Why bytes, also if the adapted type has a C++ type: a member of that type
    takes operations away from the adapter that it has today, such as the
    default constructor if a C++ class has none.
-   A union has such a member too if it has tail padding, so that C++ places
    nothing there (F-050). It is public, so that a union without private fields
    stays an aggregate.
-   An exported Carbon class is eligible for passing and returning in registers
    only when `IsTriviallyDestructible` holds. Otherwise C++ passes it by
    address so its destructor sees the object that the callee used
    (`toolchain/check/cpp/generate_ast.cpp`). Carbon copy constructors and
    `Core.Copy` do not yet affect that choice. An impl of `Core.Copy` can
    still appear after C++ completes the class, so two files could disagree
    on the calling convention.
-   Not covered, in this order:
    1.  Adapters of types that only C++ copies and destroys, such as
        `std::string`: a member of the adapted type, after PR 231
        (`interop/cpp_adapter_of_cpp_string`).
    2.  Copies in C++ of a Carbon object with a destructor or a `Core.Copy`, of
        an adapter or of a class with fields
        (`interop/cpp_copies_adapter_with_own_copy` and
        `cpp_copies_class_with_own_copy`).
    3.  The remaining adapters (`interop/cpp_destroys_adapter_field`,
        `cpp_adapter_of_destructible_abstract_base`,
        `cpp_adapter_of_tuple_with_destructor`,
        `cpp_adapter_of_tuple_with_own_destructor` and
        `cpp_adapter_of_cpp_class_with_carbon_destructor`).
-   Prune when upstream exports choices and adapters: adopt its form.

### F-062: A `while` loop whose condition is a template constant `true` exits only by `break` (2026-12-26)

-   Shipping default: when the condition of a `while` loop is a template
    constant equal to `true` (`docs/design/README.md`, "Expression phases": a
    value "available during type checking"), the loop branches straight to its
    body, and its exit block is made by the first reachable `break` that targets
    it (`BranchAndStartLoopBody` and the `break` handler in
    `toolchain/check/handle_loop_statement.cpp`). With no such `break`, the code
    after the loop is unreachable, so a function that ends in the loop needs no
    `return` after it. `true`, `not false` and `true and true` are such
    conditions, and so is the test of a `while (let ...)` whose pattern always
    matches, which already warns.
-   Not such a condition, on purpose: a symbolic constant, a `template`
    parameter included, because a generic's blocks are checked once at its
    definition and are the same for all of its specifics (proposal 538 keeps
    the checking of a definition independent of its specifics); a `let` of
    `true`; a call. These keep the exit, as before. `if` does not look at its
    condition, so a `break` under `if (false)` still makes the exit.
-   Before, the exit was always reachable, so `while (true) { ... return n; }`
    at the end of a function was "missing `return`".
-   Why: `docs/design/control_flow/return.md`, "Overview", requires a `return`
    only where "execution will reach the end of the function body", and
    `while (true)` is the design's own idiom for a loop that does not end:
    `docs/design/control_flow/loops.md` writes `for` with it, and so does
    `PrintFirstN` in `docs/design/README.md`. C and C++ compilers, Java (a
    "constant expression with value true") and Rust's `loop` treat it the same
    way.
-   The closest rule points the other way: for `match`,
    `docs/design/pattern_matching.md` makes "no attempt ... to determine the
    value of any guards", so a guard counts as possibly false when the
    statement decides exhaustiveness, and with it whether the code after the
    `match` is reachable. A loop condition differs in two ways. The rule here
    evaluates nothing: it reads the phase and value that checking already gave
    the condition, where a guard's value would have to be worked out. And a
    guard of a template constant is not an idiom that the design uses, while
    `while (true)` is. If upstream applies the guard rule to loops, prune this
    entry.
-   Upstream at `9a5a45307` has the same code as `trunk` before this, and no
    test, comment or proposal that asks for the exit to stay reachable.
-   The labels of the formatted SemIR follow the blocks: a `Branch` from the
    condition that does not follow a `BranchIf` from it in its block is
    `while.body`, and an exit made by a `break` is `while.done`
    (`BranchNames` in `toolchain/sem_ir/inst_namer.cpp`).
-   Prune when upstream decides it: adopt its rule and its tests.

### F-067: The default compound assignment also requires that the result can be destroyed (2026-12-27)

-   Decision: the prelude's five default compound assignments (`+=`, `-=`,
    `*=`, `/=`, `%=`, in `core/prelude/operators/arithmetic.carbon`) are the
    impl that `docs/design/assignment.md`, "Defaults", gives, with one more
    requirement: `.Result impls Destroy`.
-   Why: the body `self = self $ other;` makes a temporary of the operator's
    result and destroys it after the assignment, and in a generic body that
    needs the type to implement `Destroy`; without the requirement the impl
    does not check. The design's sketch was written before the toolchain
    required `Destroy` for a temporary of a generic type.
-   Effect: a type whose operator result cannot be destroyed gets no default,
    so `a $= b` stays an error for it, as before this decision.
-   Prune when upstream adds the defaults: adopt its impls.

### F-068: Impl lookup asks for a C++ candidate before deducing the Carbon candidates (2026-12-27)

-   Decision: for a concrete query on a type that C++ can answer,
    `EvalLookupSingleFinalWitness` (`toolchain/check/impl_lookup.cpp`) calls
    `LookupCppImpl` first and deduces the Carbon candidate `impl`s only when it
    finds nothing. Upstream deduces the Carbon candidates first and then lets
    the C++ candidate replace the result.
-   The result is the same: `LookupCppImpl` ignores the Carbon candidate's
    type structure (its TODO), so the C++ candidate always won. What changes
    is that a Carbon `impl` that would lose is neither deduced nor recorded
    as a poisoned query. Deducing it can instantiate C++ code that fails, as
    the default compound assignment of F-067 does for a C++ class with its own
    `operator+=` and an `operator=` that can't take the result of `+`
    (conformance interop/cpp_own_compound_assign_in_generic).
-   The poisoned query made the end-of-file recheck report a false conflict,
    "found `impl` ... which has a custom witness". Upstream's
    toolchain/check/testdata/impl/lookup/fail_poison_custom_witness.carbon
    expects that report for a C++ destructor beating a Carbon `impl`; here
    that split is renamed cpp_witness_preferred_over_impl and checks cleanly,
    and a new split, fail_cpp_class_completed_later, keeps the diagnostic
    tested for a C++ class completed after a query chose a Carbon `impl`.
-   Prune when upstream implements the type-structure TODO in
    `LookupCppImpl`: adopt its order and its test.

### F-069: The impl of `Core.Iterate` for `array(T, N)` is `final` (2026-12-27)

-   Decision: `core/prelude/iterate.carbon` declares the impl
    `array(T, N) as Iterate` `final`, as this fork already does for the
    `Slice(T)` impl, so that impl lookup in a generic body applies its
    `where .ElementType = T` and a loop over an `array(i32, N)` with a
    symbolic `N` gets `i32` (conformance generics/for_over_generic_array).
    Upstream at `428a0800c` declares it without `final`.
-   Cost: no library can specialize `Iterate` for an array type, such as
    `array(MyType, 3)`; no accepted proposal asks for that.
-   Prune when upstream applies an impl's rewrites in a symbolic query
    without `final`, or makes the impl `final` itself.

### F-070: A choice alternative can carry a tuple or a struct of admitted payload types (2026-12-27)

-   Decision: `IsInSliceChoicePayloadType` (`toolchain/check/type.cpp`), the
    one predicate behind the choice payload rule, admits a tuple or a struct
    whose elements it admits, to any depth, besides the scalar types, payload
    free choices, `Core.Optional` of a pointer and `()` it admitted before.
    Such a payload is trivially copyable and destructible, as the rule
    requires, so a choice still copies and destroys its payload as bytes.
-   With it, the usefulness key of a `match` arm gives an alternative's
    payload slot the alternative's payload element type in the scrutinee's
    specific (`BuildMatchCaseUsefulnessKey`, `pattern_match.cpp`), so a
    nested tuple or struct pattern in a payload is checked for usefulness
    like any other, whatever the order or subset of its struct fields.
-   Still rejected: a class, a `str` and every other payload that the rule
    does not admit (conformance types/choice_payload_tuple_and_str stays a
    known failure for its `str`).
-   Prune when upstream sets its own choice payload rule.

### F-071: A `bool` or choice position inside a tuple, struct or payload counts toward coverage (2026-12-27)

-   Decision: usefulness and exhaustiveness of `match` arms are computed over
    the arms' keys as a matrix (`UsefulnessKeyIsUseful`,
    `toolchain/check/handle_match.cpp`), so a union of arms can cover a value
    that no single arm subsumes through a `bool` or choice position inside a
    tuple, a struct or a choice payload. `(_: u8, true)` and `(_: u8, false)`,
    or `.Set(true)`, `.Set(false)` and `.Unset`, need no `default`; a later
    arm or `default` that they cover is diagnosed as never matching.
-   This follows docs/design/pattern_matching.md, which treats constant tuples
    and structs as tuple and struct patterns and `bool` like a choice. It
    replaces the earlier root-only coverage, which the toolchain notes listed
    as work item W-189.
-   An integer position stays open: constants never cover it.
-   The analysis gives up and answers "useful" past a fixed budget of
    subproblems. For a `case` arm or a `default` that can only miss a
    diagnostic, but a very large exhaustive set of arms without `default` is
    then reported as nonexhaustive (conformance
    control_flow/match_many_bool_arms_exhaustive, a known failure).
-   A `bool` constant counts toward coverage only at a position of type
    `bool`; matched against another type through `EqWith`, it is one value of
    an open domain.

### F-072: `auto` as the type of a `let` or `var` binding (2026-12-28)

-   Decision: `auto` as the whole type of a binding that is the whole pattern
    of a `let` or `var` declaration or of a `for` loop, or the whole
    subpattern of its `var`, takes the type of the initializer or of the
    loop's elements, as docs/design/README.md ("`auto`")
    and type_inference.md say: the precise type of the expression, so
    `let k: auto = 5;` gives a `Core.IntLiteral` binding, as
    `let k: Core.IntLiteral = 5;` does. The binding is built with type
    `auto` when its pattern is checked and its pattern, binding, entity name
    and, for a `var`, `var` pattern and storage get the initializer's type
    before the declaration's pattern match. The first, `auto`-typed pattern
    constants stay in the constant store, unused.
-   `HandleAutoTypeLiteral` recognizes the binding position by looking at the
    next parse node, as it already did for return types, which upstream's
    comment there calls a hack; adopting upstream's replacement removes this
    case too.
-   Upstream at `428a0800c` reports ``semantics TODO: `HandleAutoTypeLiteral` ``
    for any `auto` that is not a return type.
-   Not covered, and still a semantics TODO: a `returned var` whose type is
    `auto` (its type decides its storage, which is chosen before the
    initializer is checked), and `auto` nested in a type
    (`auto*`), in a parameter, in a class field, in a `match` arm or
    `let`-`else`, and in a tuple or struct pattern
    (`let (a: auto, b: i32) = ...`), which needs the pattern's type built
    after the initializer.
-   Prune when upstream implements `auto` bindings: adopt its rules.

### F-073: An impl uses the interface's `default let` for an associated constant it gives no value (2026-12-28)

-   Decision: when an impl definition starts, each associated constant that
    the impl declaration gives no value takes the interface's default
    (docs/design/generics/details.md, "Interface defaults"). The default is
    the interface's constant with the interface's arguments and the impl's
    `Self` substituted, entry by entry in declaration order, so a default
    can name an associated constant that a `where` clause or an earlier
    default gave a value (`default let Pointer: type = Element*;`). The
    interface's specific with that `Self` is not formed for this, because
    resolving it evaluates every default at once, before the table holds
    the values they name.
-   Only a `default let` gives impls a value: an initializer without
    `default` is not kept, so an impl that leaves that constant unset is
    still told to give it a value. Rejecting such an initializer in the
    interface is still the TODO that
    toolchain/check/testdata/interface/todo_define_not_default.carbon pins.
    `default let` without a value and a default that is not constant are
    diagnosed. `final let` stays a semantics TODO.
-   The defaults are filled in once the impl's body block is pushed, so
    their witness entries sit in the impl's block like the others.
-   Upstream at `428a0800c` reports ``semantics TODO: `interface modifier` ``
    for `default let`. Its test fail_todo_assoc_const_default.carbon is
    renamed assoc_const_default.carbon here, since it now checks cleanly.
-   An impl declaration with a `where` clause fills its witness table at the
    declaration, defaults included, so the clause can name a constant left to
    its default (`impl A as I where .U = .T*`, conformance
    generics/interface_default_let_in_where). The rewrites are applied in their
    usual order, and an entry that one of them reads before it has a value,
    through a default or an `eval fn` on `.Self`, is filled at that read from
    its own rewrite or default. So the order of the rewrites' ids no longer
    matters, and an entry that reads itself, through other entries, reports
    "accessing member from impl before it has a defined value".
-   Not covered: a use of a defaulted constant through an impl that is declared
    without a `where` clause and not yet defined (assoc_const_default_use.carbon
    split `fail_todo_use_before_impl_definition`), whose table is filled only at
    the definition. It reports "accessing member from impl before it has a
    defined value"; the design has the first declaration fix the values.
-   Prune when upstream implements `default let`: adopt its rules.

### F-074: `...and` and `...or` as a statement expansion over a `bool` variable (2026-12-28)

-   Decision: `...and E` and `...or E` parse as an expression whose operand is
    an operand of `and` or `or`, so `...and each n > 0` needs no parentheses,
    and which can itself be an operand of `and` or `or` (`x and ...and y`).
    Check builds them from what statement expansions already have: a `bool`
    variable `$R`, set to `true` for `...and` and `false` for `...or`, and a
    statement expansion whose element branches on `$R` and evaluates `E`
    into `$R` only while `$R` still has its first value. That is the design's
    "`$R = $R and` _expression_ ... terminated early"
    (docs/design/variadics.md, "Execution Semantics"): no operand is
    evaluated after the result is decided. The value of the expression is
    `$R` after the expansion.
-   In a tuple literal or call argument list, `...and` and `...or` start an
    element expression, not a `...` pack expansion element, and at the start
    of a statement they start an expression statement
    (`...and F(each x);`), not a statement expansion.
-   Not covered: `...and` or `...or` outside a function (a semantics TODO, as
    for other control-flow expressions there, W-036), and inside another pack
    expansion, which the design forbids.
-   Prune when upstream implements `...and` and `...or`: adopt its SemIR.

### F-075: An `override fn` cannot override a function with `var self` in 0.1 (2026-12-28)

-   Shipping default: an `override fn` of a `virtual` or `abstract` function
    that takes `var self` is an error. The function of the base class takes
    `self` or `ref self` instead. The override can still take `var self`: it
    makes the copy itself then, of the whole object.
-   `docs/design/classes.md`, "Virtual methods", does not name the combination.
    Before, the caller made the copy. It knows only the class that it calls the
    function on, so it copied that part of the object, and the vtable of this
    copy named the function of the base class. The override never ran, without
    an error.
-   Only the function that the vtable names knows the class that it has to copy.
    So for the support, the caller passes the object and the function makes the
    copy. Loading the vtable from the object alone is wrong: the override would
    read behind the end of a copy of the base class.
-   Not covered: a function with `self:? form(var Self)`, which is the same
    parameter, and an override in a C++ class. The function of the base class
    still runs there (known failures `types/virtual_method_form_var_self` and
    `interop/cpp_overrides_method_with_var_self`).
-   A `virtual` function with `var self` alone stays valid. It is right for each
    object while nothing overrides it, but it is of no use in a base class.
-   C++23 forbids more: a function with an explicit object parameter cannot be
    virtual.
-   Prune when upstream supports or forbids it: adopt its rule.

### F-076: A choice alternative can carry a pointer to the choice (2026-12-28)

-   Decision: the check that rejects a payload mentioning the choice being
    defined (`TypeContainsChoice`, `toolchain/check/handle_choice.cpp`) no
    longer looks through pointers. A pointer to the choice is complete while the
    choice is being defined, so a linked list such as `choice List { Empty,
    Link(head: i32, tail: List*) }`, a tree with two such pointers, a generic
    `L(T)` with `tail: L(T)*`, and a pointer inside a tuple payload are
    accepted. A pointer is in the trivial payload rule already.
-   A payload that holds the choice by value, directly or inside a tuple or
    struct, is still rejected with the semantics TODO, since the choice would
    contain itself.
-   Prune when upstream sets its own choice payload rule.

### F-077: Impl lookup applies p002687's termination rule (2026-12-28)

-   Decision: when impl lookup is about to consider an `impl` for a query, and
    an earlier entry of the impl lookup stack considered the same `impl`
    declaration for a query that the new one is strictly more complicated than,
    the `impl` is not considered and the lookup is diagnosed
    (docs/design/generics/details.md, "Termination rule";
    proposals/p002687-termination-algorithm-for-impl-selection.md). Strictly
    more complicated means that no key's count goes down and at least one goes
    up. With the acyclic rule this ends every lookup. Before, `impl forall [A:
    type where Optional(.Self) impls B] A as B` made the compiler recurse until
    it crashed.
-   The queries compared are the ones each `impl` was considered for, the self
    type and one interface, not the facet types the stack entries were pushed
    for. A `where` facet type's `impls` constraint is looked up inside its
    entry, so its entry's facet type is not the design's query.
-   Keys: each class, interface and named constraint by its declaration, `Int`,
    struct, each struct field name, tuple, array, pointer, `const`, `partial`,
    maybe-unformed, other concrete types and each symbolic type. An integer
    value counts its absolute value under its type. The components of tuples
    count under a key of their own, the design's variadic namespace; a pack
    segment of unknown arity counts as one. Other non-type values are left out,
    so queries that differ only in them are left to the acyclic rule.
-   An `impl` is identified by its `ImplId`, so two declarations stay distinct
    before either has a definition. The query's self is canonicalized first, so
    a facet value and its type count the same.
-   The diagnostic names both queries and, when it has one, the name of a base
    type whose count grew. Like the cycle diagnostic, it is given once per stack
    entry.
-   Not covered: variadic class parameters, which the fork does not support yet
    (variadics/fail_todo_va2.carbon), and the design's keys for choice options,
    which are not counted yet.
-   The first query of a monomorphization has no impl lookup stack entry, so
    there the rule starts counting from the second query, one step late
    (impl/lookup/termination.carbon split
    todo_monomorphization_counts_one_query_late).
-   Prune when upstream implements the termination rule: adopt its
    implementation (W-332).

### F-078: String literals in C++ calls and initializers (2026-12-28)

Preserve calls won by a C++ view candidate. On a miss retry direct zero-free
literals as arrays before Carbon fallbacks under the
[literal rules](/docs/design/interoperability/literals.md#string-literals).
Replace this rule when upstream specifies how C++ receives Carbon string
literals.

### F-079: Global variables of an imported library come first (2026-12-28)

-   Decision: when a program built by `carbon build` starts, the global
    variables of a library are initialized before those of a library that
    imports it, whatever the order on the command line. All files of a library
    count, also its implementation files.
-   Libraries can use each other: through imports in their implementation files,
    or if one declares a function of the other with `extern library`. They then
    have no order, and neither have the files of one library or libraries that
    don't use each other, also if they share a variable through C++. Programs
    must not depend on it. `carbon build` keeps the order of the command line
    where it can.
-   Upstream's design does not set an order: `docs/design/README.md` has, for
    now, no global variables at all. Prune when it does.

### F-081: Moving a completed value on assignment (2026-12-29)

-   The [move design](/docs/design/moves.md) gives direct replacement a
    compiler-provided constraint, `Core.Movable`, on the destination type.
    It entails destruction. A checked generic must establish the constraint
    in its definition.
-   A field needs a complete object's transfer. A base must preserve the
    enclosing object's dynamic type. A pointer that could designate either
    needs an operation valid for both.
-   A Carbon class whose parts can all move cannot opt out yet. This leaves
    address-sensitive classes such as a mutex without that guarantee.
-   [Upstream proposal #7640](https://github.com/carbon-language/carbon-lang/pull/7640)
    would restrict `MaybeUnformed(T)` to `T: UnformedInit`, with separate
    assignment and destruction rules for possibly unformed objects. The
    fork still takes `T: Destroy` and lacks those checks. Only a known empty
    slot gets first initialization. An untagged slot cannot authorize
    moving a possibly absent object by calling a constructor. Use an
    explicit active alternative for optional storage.
-   Support construction at the final address even for immovable payloads.
    Implement the proof and operation for replacement before switching
    [Optional](/docs/design/optional.md) to private choice storage. Begin
    enforcing the proof for types with an untagged slot, including today's
    Optional, only with that switch. An empty Optional is a live object.
    Keep the nullable pointer ABI.
-   The toolchain follows this in checked definitions that prove the
    constraint. It does not enforce the proof yet, because C++ objects that a
    constructor has to move and today's Optional cannot have it, and it still
    has [known assignment failures](/fork/causes.toml). No syntax for a move
    expression is added.
-   Replace this decision when upstream specifies the transfer in default
    replacement and the requirements on checked definitions.

### F-082: A definition can leave out `virtual` or `override` (2026-12-29)

-   Two accepted texts disagree about a function that is declared `virtual`,
    `abstract` or `override` in its class and defined outside of it. Proposal
    [#3762](/proposals/p003762-merging-forward-declarations.md#modifier-keywords)
    and
    [declaring_entities.md](/docs/design/declaring_entities.md#modifier-keywords)
    say that these modifiers must match between the two. An example in proposal
    [#3763](/proposals/p003763-matching-redeclarations.md#declaration-modifiers)
    defines a `virtual` function without the keyword and calls that valid.
    Upstream's compiler and its test `class/method/virtual.carbon` accept that
    too.
-   Decision: a redeclaration can leave the keyword out. If it has one, it has
    to be the one of the first declaration: `override fn Shape.Get` for a
    `virtual fn Get`, or `virtual fn Shape.Get` for a function without a
    keyword, is an error, which no text allows.
-   Prune when upstream checks it.

### F-083: A Carbon class with a constructor has a user-declared one in C++ (2026-12-30)

-   A function with the name of its class that returns `Self` is a constructor
    for C++. Upstream exports it when C++ looks for a constructor, and says
    nothing about the class before that. So `Carbon::Pair{1}` set the first
    field, or called `fn Pair(a: i32)`, depending on whether C++ code above it
    had used a constructor of the class.
-   Decision: for C++, such a class has a user-declared constructor from its
    first use on, also if C++ can't call it. It is no aggregate, and it has no
    implicit default constructor. A class without a constructor stays an
    aggregate with an implicit default constructor.
-   A class with a field or a base of such a class has a default constructor
    only if that one has, as in C++.
-   This breaks C++ code on purpose:
    `Carbon::Pair pair; pair = Carbon::Pair(1);` was accepted for a class
    without a constructor that can be called without arguments. The object had
    no value until the assignment.
-   Exported constructors stay `explicit`, as upstream has them. So
    `return {1};` is an error for a function that returns a `Carbon::Pair`.
-   A constructor that takes `ref Self`, and nothing else that needs an
    argument, is a copy constructor for C++, and there is no implicit one. So
    C++ can't copy a `const` object or a temporary, unless the constructor takes
    `ref` to a `const Self`. It is `explicit`: `Carbon::Pair b = a;` is an
    error.
-   Limits: C++ still learns of some constructors only when it looks for one,
    and the class is an aggregate before that. This is so for a constructor
    whose result depends on a template parameter and isn't written as `Self`
    (`interop/cpp_asks_before_constructor_of_template.carbon`), for one that can
    be a copy constructor, because its first parameter is a `ref` to a type that
    depends on a template parameter
    (`interop/cpp_asks_before_constructor_with_template_parameter.carbon`), or
    to `partial Self`, and for one with the result `auto`, if the class is
    generic
    (`interop/cpp_asks_before_deduced_constructor_of_generic.carbon`) or if C++
    uses the class before the function is defined
    (`interop/cpp_asks_before_deduced_constructor.carbon`).
-   Prune when upstream settles how C++ sees the constructors of a class.

### F-084: C++ converts the result of a conversion function (2026-12-30)

-   A C++ class with an `operator double` also converts to `int`: C++ calls the
    function and applies a standard conversion to the result. The design says
    that `ImplicitAs`
    ["corresponds to implicit conversions in C++"](/docs/design/README.md#operator-overloading-1),
    and doesn't mention this second conversion. Upstream accepts it, because
    Clang looks for the conversion function, but then it uses the result as if
    it had the other type. That gives a wrong value or a crash.
-   Decision: the whole conversion belongs to C++. A C++ object converts to
    another type if C++ converts it, and the value is that of C++, except for
    the limits below, also where Carbon has no such implicit conversion, as from
    `f64` to `i32`. Carbon's own implicit conversions are
    [lossless](/docs/design/expressions/implicit_conversions.md#lossless), and
    this one isn't.
-   With Carbon's rules for the result, programs that work would become errors,
    such as an `operator bool` for an `int` parameter. Carbon also has no
    conversion from `f64` to `i32` with `as` that could replace it.
-   Exception: if an `operator T*()` returns a null pointer, it still gets into
    a Carbon `T*`, as with upstream. Proposal
    [#6357](/proposals/p006357-c-interop-mapping-pointer-types.md#rationale)
    forbids that, and only a function that returns a `_Nonnull` pointer should
    convert to a `T*`. A change of its own will do this
    (`interop/cpp_conversion_function_to_null_pointer.carbon`).
-   Limits: if the conversion function returns an object of a derived class,
    Carbon converts it to its base (F-031, F-032). Where C++ then moves the base
    into a new object, Carbon copies it, as for the result of any C++ function
    (`interop/cpp_moves_base_of_temporary.carbon`). If the base can only be
    moved, that is an error
    (`interop/cpp_moves_move_only_base_of_temporary.carbon`). If the base has a
    constructor that takes the derived class, C++ calls it, and Carbon still
    copies the base, which can give another value
    (`interop/cpp_constructor_of_base_takes_derived.carbon`). Carbon's rules
    still apply to the argument of a constructor: an `f64` doesn't convert to a
    class with a constructor for `int`.
-   Prune when upstream says which conversions of C++ objects are implicit.

### F-085: C++ passes each part of a tuple or struct pattern on its own (2026-12-30)

-   `fn Area((width: i32, height: i32), {.scale = scale: i32})` has two
    parameters in Carbon. No design page says what C++ sees. Upstream declares a
    function with three `int` parameters for C++, one for each `Call` parameter
    (`toolchain/docs/check/pattern_matching.md`), but the call that it builds
    from them is an error.
-   Decision: keep this signature, and make the call work. C++ has a parameter
    for each part that is no tuple or struct pattern itself, in the order in
    which they are written, with the type and the kind that a parameter of its
    own has. A pattern without parts, such as `()`, has none, and Carbon gets
    the empty tuple or struct.
-   Alternatives: one parameter for the pattern, a `std::tuple` or a class that
    C++ initializes with `{3, 4}` as proposal #5545 considers. A `std::tuple`
    can't have a `ref` part that an lvalue binds to by itself, the fields of a
    struct would lose their names all the same, and each call would make an
    object that the Carbon function doesn't have. A parameter that isn't a
    pattern, such as `size: (i32, i32)`, still has no C++ type.
-   Limits: C++ has no default value for a part of a tuple or struct pattern, or
    for a whole one, so it has to pass them. A `var` in front of a whole
    pattern, `var (a: i32, b: i32)`, is one parameter with a tuple type, which
    C++ doesn't have.
-   Prune when upstream says how C++ passes a tuple form.
