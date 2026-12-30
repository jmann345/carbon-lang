// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/eq_with.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/eq_with.carbon

// --- returns_bool.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct EqualityComparable {
  auto operator==(EqualityComparable const&) const -> bool;
  auto operator!=(EqualityComparable const&) const -> bool;
};
''';

fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  //@dump-sem-ir-begin
  x == y;
  x != y;
  //@dump-sem-ir-end
}

fn Test(equality_comparable: Cpp.EqualityComparable) {
  EqWith(equality_comparable, equality_comparable);
}

// --- cross_type_equality.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct B1;
struct A1 {
  auto operator==(B1) const -> bool;
  auto operator!=(B1) const -> bool;
};
struct B1 {
  auto operator==(A1) const -> bool;
  auto operator!=(A1) const -> bool;
};

struct B2;
struct A2 {
};
struct B2 {
  auto operator==(A2) const -> bool;
  auto operator!=(A2) const -> bool;
};

struct B3;
struct A3 {
  auto operator==(B3) const -> bool;
  friend auto operator==(B3, A3) -> bool;
};
struct B3 {
  auto operator!=(A3) const -> bool;
  friend auto operator!=(A3, B3) -> bool;
};
''';

fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  //@dump-sem-ir-begin
  x == y;
  x != y;
  //@dump-sem-ir-end
}

fn Test(a1: Cpp.A1, b1: Cpp.B1,
        a2: Cpp.A2, b2: Cpp.B2,
        a3: Cpp.A3, b3: Cpp.B3) {
  EqWith(a1, b1);
  EqWith(b1, a1);

  EqWith(b2, a2);

  EqWith(a3, b3);
  EqWith(b3, a3);
}

// --- fail_todo_returns_boolish.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct NeqBoolish {
  auto operator==(NeqBoolish) const -> bool;
  // CHECK:STDERR:        ╭─┤ fail_todo_returns_boolish.carbon:[[@LINE+18]]:8
  // CHECK:STDERR: ->     │   auto operator!=(NeqBoolish) const -> int;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type `i32` to `bool`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   default fn NotEqual(self, other: Other) -> bool {
  // CHECK:STDERR:        ·   ─────────────┬───────────────────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto operator!=(NeqBoolish) const -> int;
};

struct EqBoolish {
  // CHECK:STDERR:        ╭─┤ fail_todo_returns_boolish.carbon:[[@LINE+19]]:8
  // CHECK:STDERR: ->     │   auto operator==(EqBoolish) const -> int*;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·           ┃        `Core.Optional(i32* as Core.OptionalStorage)` to `bool`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn Equal(self, other: Other) -> bool;
  // CHECK:STDERR:        ·   ─────────────┬───────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto operator==(EqBoolish) const -> int*;
  auto operator!=(EqBoolish) const -> bool;
};

struct BothBoolish {
  enum Result {
    False,
    True,
  };
  // CHECK:STDERR:        ╭─┤ fail_todo_returns_boolish.carbon:[[@LINE+19]]:8
  // CHECK:STDERR: ->     │   auto operator==(BothBoolish) const -> Result;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type `Cpp.Result` to
  // CHECK:STDERR:        ·           ┃        `bool`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn Equal(self, other: Other) -> bool;
  // CHECK:STDERR:        ·   ─────────────┬───────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto operator==(BothBoolish) const -> Result;
  // CHECK:STDERR:        ╭─┤ fail_todo_returns_boolish.carbon:[[@LINE+19]]:8
  // CHECK:STDERR: ->     │   auto operator!=(BothBoolish) const -> Result;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type `Cpp.Result` to
  // CHECK:STDERR:        ·           ┃        `bool`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   default fn NotEqual(self, other: Other) -> bool {
  // CHECK:STDERR:        ·   ─────────────┬───────────────────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto operator!=(BothBoolish) const -> Result;
};
''';

fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  x == y;
  x != y;
}

fn Test(neq_boolish: Cpp.NeqBoolish,
        eq_boolish: Cpp.EqBoolish,
        both_boolish: Cpp.BothBoolish) {
  EqWith(neq_boolish, neq_boolish);

  EqWith(eq_boolish, eq_boolish);

  EqWith(both_boolish, both_boolish);
}

// --- fail_todo_comparison_rewrites.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct DefaultEqOnly {
public:
  auto operator==(const DefaultEqOnly&) const -> bool = default;
};

struct OnlyEqDeclared {
public:
  auto operator==(OnlyEqDeclared) const -> bool;
};
''';

fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  x == y;
  x != y;
}

fn Test(default_eq_only: Cpp.DefaultEqOnly,
        // CHECK:STDERR:        ╭─┤ fail_todo_comparison_rewrites.carbon:[[@LINE+8]]:33
        // CHECK:STDERR: ->     │         default_spaceship_only: Cpp.DefaultSpaceshipOnly,
        // CHECK:STDERR:        ·                                 ┳━━━━━━━━━━━━━━━━━━━━━━━
        // CHECK:STDERR:        ·                                 ┗━━┫ error: member name `DefaultSpaceshipOnly`
        // CHECK:STDERR:        ·                                    ┃        not found in `Cpp`
        // CHECK:STDERR:        ·                                    ┃        [MemberNameNotFoundInInstScope]
        // CHECK:STDERR:        ╰────
        // CHECK:STDERR:
        default_spaceship_only: Cpp.DefaultSpaceshipOnly,
        only_eq_declared: Cpp.OnlyEqDeclared) {
  // CHECK:STDERR:        ╭─┤ fail_todo_comparison_rewrites.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EqWith(default_eq_only, default_eq_only);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·      ┃        `Rewriting operator!= using operator== is not supported`
  // CHECK:STDERR:        ·      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(default_eq_only, default_eq_only);

  EqWith(default_spaceship_only, default_spaceship_only);

  // CHECK:STDERR:        ╭─┤ fail_todo_comparison_rewrites.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EqWith(only_eq_declared, only_eq_declared);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·      ┃        `Rewriting operator!= using operator== is not supported`
  // CHECK:STDERR:        ·      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(only_eq_declared, only_eq_declared);
}

// --- fail_never_valid.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct OnlyNeq {
  auto operator!=(OnlyNeq) const -> bool;
};

struct NoRelevantMembers {};

struct EqReturnsVoid {
  auto operator==(EqReturnsVoid) const -> void;
  auto operator!=(EqReturnsVoid) const -> bool;
};

struct NeqReturnsVoid {
  auto operator==(NeqReturnsVoid) const -> bool;
  auto operator!=(NeqReturnsVoid) const -> void;
};

struct DeletedNeq {
  auto operator==(DeletedNeq) const -> bool;
  auto operator!=(DeletedNeq) const -> bool = delete;
};

struct NonConstEq {
  auto operator==(NonConstEq) -> bool;
  auto operator!=(NonConstEq) const -> bool;
};

struct A2 {};
struct B2 {
  auto operator==(A2) const -> bool;
  auto operator!=(A2) const -> bool;
};
''';

fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  x == y;
  x != y;
}

fn Test(only_neq: Cpp.OnlyNeq,
        no_relevant_members: Cpp.NoRelevantMembers,
        eq_returns_void: Cpp.EqReturnsVoid,
        neq_returns_void: Cpp.NeqReturnsVoid,
        deleted_neq: Cpp.DeletedNeq,
        non_const_eq: Cpp.NonConstEq,
        a2: Cpp.A2, b2: Cpp.B2) {
  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EqWith(only_neq, only_neq);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.OnlyNeq` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.EqWith(Cpp.OnlyNeq)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(only_neq, only_neq);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+16]]:10
  // CHECK:STDERR: ->     │   EqWith(only_non_default_spaceship, only_non_default_spaceship);
  // CHECK:STDERR:        ·          ━━━━━━━━━━━━━┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·                       ┗━━┫ error: name `only_non_default_spaceship` not found
  // CHECK:STDERR:        ·                          ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+9]]:38
  // CHECK:STDERR: ->     │   EqWith(only_non_default_spaceship, only_non_default_spaceship);
  // CHECK:STDERR:        ·                                      ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                                      ┗━━┫ error: name
  // CHECK:STDERR:        ·                                         ┃        `only_non_default_spaceship`
  // CHECK:STDERR:        ·                                         ┃        not found
  // CHECK:STDERR:        ·                                         ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(only_non_default_spaceship, only_non_default_spaceship);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EqWith(no_relevant_members, no_relevant_members);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.NoRelevantMembers` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.EqWith(Cpp.NoRelevantMembers)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(no_relevant_members, no_relevant_members);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EqWith(eq_returns_void, eq_returns_void);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.EqReturnsVoid` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.EqWith(Cpp.EqReturnsVoid)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(eq_returns_void, eq_returns_void);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EqWith(neq_returns_void, neq_returns_void);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.NeqReturnsVoid` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.EqWith(Cpp.NeqReturnsVoid)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(neq_returns_void, neq_returns_void);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+20]]:34
  // CHECK:STDERR:        │   auto operator==(DeletedNeq) const -> bool;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   auto operator!=(DeletedNeq) const -> bool = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EqWith(deleted_neq, deleted_neq);
  // CHECK:STDERR:        ·                                  ┳
  // CHECK:STDERR:        ·                                  ┗━━┫ error: overload resolution selected
  // CHECK:STDERR:        ·                                     ┃        deleted operator '!='
  // CHECK:STDERR:        ·                                     ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(deleted_neq, deleted_neq);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EqWith(non_const_eq, non_const_eq);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·      ┃        `Rewriting operator!= using operator== is not supported`
  // CHECK:STDERR:        ·      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(non_const_eq, non_const_eq);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EqWith(a2, b2);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.A2` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.EqWith(Cpp.B2)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(a2, b2);
}

// CHECK:STDOUT: --- returns_bool.carbon = $returns_bool
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %EqWith.type.189b78.1: type = facet_type <@EqWith.1, @EqWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.cc69f1.1: %EqWith.type.189b78.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.7bdd18.1: type = assoc_entity_type @EqWith.1, @EqWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.89277e.1: %EqWith.assoc_type.7bdd18.1 = assoc_entity element1, imports.%Core.NotEqual [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.a5cf9e.1: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%Other, %Self.cc69f1.1) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.a81e2f.1: %EqWith.WithSelf.NotEqual.type.a5cf9e.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %assoc0.9467a3.1: %EqWith.assoc_type.7bdd18.1 = assoc_entity element0, imports.%Core.Equal [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ccbc02.1: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.cc69f1.1) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.972ca2.1: %EqWith.WithSelf.Equal.type.ccbc02.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.type.189b78.2: type = facet_type <@EqWith.1, @EqWith.1(%U)> [symbolic]
// CHECK:STDOUT:   %pattern_type.3ea: type = pattern_type %EqWith.type.189b78.2 [symbolic]
// CHECK:STDOUT:   %T.patt.3f1: %pattern_type.3ea = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.cc6: %EqWith.type.189b78.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.cc6 [symbolic]
// CHECK:STDOUT:   %pattern_type.448d0a.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %x.param_patt.0ce: %pattern_type.448d0a.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.a23: %pattern_type.448d0a.2 = wrapper_binding_pattern x, %x.param_patt.0ce [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.2: type = pattern_type %U [symbolic]
// CHECK:STDOUT:   %y.param_patt.dea: %pattern_type.e6836e.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt.86c: %pattern_type.e6836e.2 = wrapper_binding_pattern y, %y.param_patt.dea [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.7bdd18.2: type = assoc_entity_type @EqWith.1, @EqWith.1(%U) [symbolic]
// CHECK:STDOUT:   %assoc0.9467a3.2: %EqWith.assoc_type.7bdd18.2 = assoc_entity element0, imports.%Core.Equal [symbolic]
// CHECK:STDOUT:   %assoc1.89277e.2: %EqWith.assoc_type.7bdd18.2 = assoc_entity element1, imports.%Core.NotEqual [symbolic]
// CHECK:STDOUT:   %require_complete.4e0263.2: <witness> = require_complete_type %EqWith.type.189b78.2 [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.89aa46.2: <witness> = lookup_impl_witness %T.cc6, @EqWith.1, @EqWith.1(%U) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ccbc02.3: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%U, %T.cc6) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.a5cf9e.3: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%U, %T.cc6) [symbolic]
// CHECK:STDOUT:   %.6b1d90.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ccbc02.3, %T.cc6 [symbolic]
// CHECK:STDOUT:   %impl.elem0.d91d1e.2: %.6b1d90.2 = impl_witness_access %EqWith.lookup_impl_witness.89aa46.2, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.9a7512.2: <specific function> = specific_impl_function %impl.elem0.d91d1e.2, @EqWith.WithSelf.Equal(%U, %T.cc6) [symbolic]
// CHECK:STDOUT:   %.e46: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.a5cf9e.3, %T.cc6 [symbolic]
// CHECK:STDOUT:   %impl.elem1.a1a: %.e46 = impl_witness_access %EqWith.lookup_impl_witness.89aa46.2, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.316: <specific function> = specific_impl_function %impl.elem1.a1a, @EqWith.WithSelf.NotEqual(%U, %T.cc6) [symbolic]
// CHECK:STDOUT:   %EqualityComparable: type = class_type @EqualityComparable [concrete]
// CHECK:STDOUT:   %pattern_type.73b: type = pattern_type %EqualityComparable [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %EqWith.type.8d3: type = facet_type <@EqWith.1, @EqWith.1(%EqualityComparable)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.fed: type = assoc_entity_type @EqWith.1, @EqWith.1(%EqualityComparable) [concrete]
// CHECK:STDOUT:   %assoc0.229: %EqWith.assoc_type.fed = assoc_entity element0, imports.%Core.Equal [concrete]
// CHECK:STDOUT:   %assoc1.a11: %EqWith.assoc_type.fed = assoc_entity element1, imports.%Core.NotEqual [concrete]
// CHECK:STDOUT:   %EqualityComparable.Equal.type: type = fn_type @EqualityComparable.Equal [concrete]
// CHECK:STDOUT:   %EqualityComparable.Equal: %EqualityComparable.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqualityComparable.NotEqual.type: type = fn_type @EqualityComparable.NotEqual [concrete]
// CHECK:STDOUT:   %EqualityComparable.NotEqual: %EqualityComparable.NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.6a6: <witness> = custom_witness (%EqualityComparable.Equal, %EqualityComparable.NotEqual), @EqWith.1, @EqWith.1(%EqualityComparable) [concrete]
// CHECK:STDOUT:   %EqWith.facet.b1b: %EqWith.type.8d3 = facet_value %EqualityComparable, (%custom_witness.6a6) [concrete]
// CHECK:STDOUT:   %pattern_type.4ea: type = pattern_type %EqWith.type.8d3 [concrete]
// CHECK:STDOUT:   %T.patt.58e: %pattern_type.4ea = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.427: %pattern_type.73b = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.e43: %pattern_type.73b = wrapper_binding_pattern x, %x.param_patt.427 [concrete]
// CHECK:STDOUT:   %y.param_patt.464: %pattern_type.73b = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.522: %pattern_type.73b = wrapper_binding_pattern y, %y.param_patt.464 [concrete]
// CHECK:STDOUT:   %complete_type.688: <witness> = complete_type_witness %EqWith.type.8d3 [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ee2: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%EqualityComparable, %EqWith.facet.b1b) [concrete]
// CHECK:STDOUT:   %.a15: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ee2, %EqWith.facet.b1b [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.5b3: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%EqualityComparable, %EqWith.facet.b1b) [concrete]
// CHECK:STDOUT:   %.954: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.5b3, %EqWith.facet.b1b [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.266: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.9467a3.1)]
// CHECK:STDOUT:   %Core.import_ref.8697: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc1 (constants.%assoc1.89277e.1)]
// CHECK:STDOUT:   %Core.Equal: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.ccbc02.1) = import_ref Core//prelude/operators/comparison, Equal, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.972ca2.1)]
// CHECK:STDOUT:   %Core.NotEqual: @EqWith.WithSelf.%EqWith.WithSelf.NotEqual.type (%EqWith.WithSelf.NotEqual.type.a5cf9e.1) = import_ref Core//prelude/operators/comparison, NotEqual, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.NotEqual (constants.%EqWith.WithSelf.NotEqual.a81e2f.1)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @EqWith.loc11(%U.loc11_12.2: type, %T.loc11_21.2: @EqWith.loc11.%EqWith.type.loc11_36.1 (%EqWith.type.189b78.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc13: <witness> = require_complete_type %EqWith.type.loc11_36.1 [symbolic = %require_complete.loc13 (constants.%require_complete.4e0263.2)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith.1, @EqWith.1(%U.loc11_12.1) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.7bdd18.2)]
// CHECK:STDOUT:   %assoc0: @EqWith.loc11.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = assoc_entity element0, imports.%Core.Equal [symbolic = %assoc0 (constants.%assoc0.9467a3.2)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%U.loc11_12.1, %T.loc11_21.1) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.ccbc02.3)]
// CHECK:STDOUT:   %.loc13_5.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %T.loc11_21.1 [symbolic = %.loc13_5.2 (constants.%.6b1d90.2)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc11_21.1, @EqWith.1, @EqWith.1(%U.loc11_12.1) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.89aa46.2)]
// CHECK:STDOUT:   %impl.elem0.loc13_5.2: @EqWith.loc11.%.loc13_5.2 (%.6b1d90.2) = impl_witness_access %EqWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc13_5.2 (constants.%impl.elem0.d91d1e.2)]
// CHECK:STDOUT:   %specific_impl_fn.loc13_5.2: <specific function> = specific_impl_function %impl.elem0.loc13_5.2, @EqWith.WithSelf.Equal(%U.loc11_12.1, %T.loc11_21.1) [symbolic = %specific_impl_fn.loc13_5.2 (constants.%specific_impl_fn.9a7512.2)]
// CHECK:STDOUT:   %assoc1: @EqWith.loc11.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = assoc_entity element1, imports.%Core.NotEqual [symbolic = %assoc1 (constants.%assoc1.89277e.2)]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%U.loc11_12.1, %T.loc11_21.1) [symbolic = %EqWith.WithSelf.NotEqual.type (constants.%EqWith.WithSelf.NotEqual.type.a5cf9e.3)]
// CHECK:STDOUT:   %.loc14_5.2: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type, %T.loc11_21.1 [symbolic = %.loc14_5.2 (constants.%.e46)]
// CHECK:STDOUT:   %impl.elem1.loc14_5.2: @EqWith.loc11.%.loc14_5.2 (%.e46) = impl_witness_access %EqWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc14_5.2 (constants.%impl.elem1.a1a)]
// CHECK:STDOUT:   %specific_impl_fn.loc14_5.2: <specific function> = specific_impl_function %impl.elem1.loc14_5.2, @EqWith.WithSelf.NotEqual(%U.loc11_12.1, %T.loc11_21.1) [symbolic = %specific_impl_fn.loc14_5.2 (constants.%specific_impl_fn.316)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @EqWith.loc11.%T.as_type.loc11_42.1 (%T.as_type), %y.param: @EqWith.loc11.%U.loc11_12.1 (%U)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref.loc13: @EqWith.loc11.%T.as_type.loc11_42.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc13: @EqWith.loc11.%U.loc11_12.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %EqWith.type.loc13: type = facet_type <@EqWith.1, @EqWith.1(constants.%U)> [symbolic = %EqWith.type.loc11_36.1 (constants.%EqWith.type.189b78.2)]
// CHECK:STDOUT:     %.loc13_5.1: @EqWith.loc11.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = specific_constant imports.%Core.import_ref.266, @EqWith.WithSelf(constants.%U, constants.%Self.cc69f1.1) [symbolic = %assoc0 (constants.%assoc0.9467a3.2)]
// CHECK:STDOUT:     %Equal.ref: @EqWith.loc11.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = name_ref Equal, %.loc13_5.1 [symbolic = %assoc0 (constants.%assoc0.9467a3.2)]
// CHECK:STDOUT:     %impl.elem0.loc13_5.1: @EqWith.loc11.%.loc13_5.2 (%.6b1d90.2) = impl_witness_access constants.%EqWith.lookup_impl_witness.89aa46.2, element0 [symbolic = %impl.elem0.loc13_5.2 (constants.%impl.elem0.d91d1e.2)]
// CHECK:STDOUT:     %bound_method.loc13_5.1: <bound method> = bound_method %x.ref.loc13, %impl.elem0.loc13_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc13_5.1: <specific function> = specific_impl_function %impl.elem0.loc13_5.1, @EqWith.WithSelf.Equal(constants.%U, constants.%T.cc6) [symbolic = %specific_impl_fn.loc13_5.2 (constants.%specific_impl_fn.9a7512.2)]
// CHECK:STDOUT:     %bound_method.loc13_5.2: <bound method> = bound_method %x.ref.loc13, %specific_impl_fn.loc13_5.1
// CHECK:STDOUT:     %EqWith.WithSelf.Equal.call: init bool = call %bound_method.loc13_5.2(%x.ref.loc13, %y.ref.loc13)
// CHECK:STDOUT:     %x.ref.loc14: @EqWith.loc11.%T.as_type.loc11_42.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc14: @EqWith.loc11.%U.loc11_12.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %EqWith.type.loc14: type = facet_type <@EqWith.1, @EqWith.1(constants.%U)> [symbolic = %EqWith.type.loc11_36.1 (constants.%EqWith.type.189b78.2)]
// CHECK:STDOUT:     %.loc14_5.1: @EqWith.loc11.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = specific_constant imports.%Core.import_ref.8697, @EqWith.WithSelf(constants.%U, constants.%Self.cc69f1.1) [symbolic = %assoc1 (constants.%assoc1.89277e.2)]
// CHECK:STDOUT:     %NotEqual.ref: @EqWith.loc11.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = name_ref NotEqual, %.loc14_5.1 [symbolic = %assoc1 (constants.%assoc1.89277e.2)]
// CHECK:STDOUT:     %impl.elem1.loc14_5.1: @EqWith.loc11.%.loc14_5.2 (%.e46) = impl_witness_access constants.%EqWith.lookup_impl_witness.89aa46.2, element1 [symbolic = %impl.elem1.loc14_5.2 (constants.%impl.elem1.a1a)]
// CHECK:STDOUT:     %bound_method.loc14_5.1: <bound method> = bound_method %x.ref.loc14, %impl.elem1.loc14_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc14_5.1: <specific function> = specific_impl_function %impl.elem1.loc14_5.1, @EqWith.WithSelf.NotEqual(constants.%U, constants.%T.cc6) [symbolic = %specific_impl_fn.loc14_5.2 (constants.%specific_impl_fn.316)]
// CHECK:STDOUT:     %bound_method.loc14_5.2: <bound method> = bound_method %x.ref.loc14, %specific_impl_fn.loc14_5.1
// CHECK:STDOUT:     %EqWith.WithSelf.NotEqual.call: init bool = call %bound_method.loc14_5.2(%x.ref.loc14, %y.ref.loc14)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @EqWith.loc11(constants.%U, constants.%T.cc6) {
// CHECK:STDOUT:   %U.patt.loc11_12.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc11_12.1 => constants.%U
// CHECK:STDOUT:   %EqWith.type.loc11_36.1 => constants.%EqWith.type.189b78.2
// CHECK:STDOUT:   %pattern_type.loc11_21 => constants.%pattern_type.3ea
// CHECK:STDOUT:   %T.patt.loc11_21.2 => constants.%T.patt.3f1
// CHECK:STDOUT:   %T.loc11_21.1 => constants.%T.cc6
// CHECK:STDOUT:   %T.as_type.loc11_42.1 => constants.%T.as_type
// CHECK:STDOUT:   %pattern_type.loc11_40 => constants.%pattern_type.448d0a.2
// CHECK:STDOUT:   %x.param_patt.loc11_40.2 => constants.%x.param_patt.0ce
// CHECK:STDOUT:   %x.patt.loc11_40.2 => constants.%x.patt.a23
// CHECK:STDOUT:   %pattern_type.loc11_46 => constants.%pattern_type.e6836e.2
// CHECK:STDOUT:   %y.param_patt.loc11_46.2 => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt.loc11_46.2 => constants.%y.patt.86c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @EqWith.loc11(constants.%EqualityComparable, constants.%EqWith.facet.b1b) {
// CHECK:STDOUT:   %U.patt.loc11_12.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc11_12.1 => constants.%EqualityComparable
// CHECK:STDOUT:   %EqWith.type.loc11_36.1 => constants.%EqWith.type.8d3
// CHECK:STDOUT:   %pattern_type.loc11_21 => constants.%pattern_type.4ea
// CHECK:STDOUT:   %T.patt.loc11_21.2 => constants.%T.patt.58e
// CHECK:STDOUT:   %T.loc11_21.1 => constants.%EqWith.facet.b1b
// CHECK:STDOUT:   %T.as_type.loc11_42.1 => constants.%EqualityComparable
// CHECK:STDOUT:   %pattern_type.loc11_40 => constants.%pattern_type.73b
// CHECK:STDOUT:   %x.param_patt.loc11_40.2 => constants.%x.param_patt.427
// CHECK:STDOUT:   %x.patt.loc11_40.2 => constants.%x.patt.e43
// CHECK:STDOUT:   %pattern_type.loc11_46 => constants.%pattern_type.73b
// CHECK:STDOUT:   %y.param_patt.loc11_46.2 => constants.%y.param_patt.464
// CHECK:STDOUT:   %y.patt.loc11_46.2 => constants.%y.patt.522
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc11_40 => constants.%complete_type.d47
// CHECK:STDOUT:   %require_complete.loc11_46 => constants.%complete_type.d47
// CHECK:STDOUT:   %require_complete.loc13 => constants.%complete_type.688
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.fed
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.229
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.ee2
// CHECK:STDOUT:   %.loc13_5.2 => constants.%.a15
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%custom_witness.6a6
// CHECK:STDOUT:   %impl.elem0.loc13_5.2 => constants.%EqualityComparable.Equal
// CHECK:STDOUT:   %specific_impl_fn.loc13_5.2 => constants.%EqualityComparable.Equal
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.a11
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type => constants.%EqWith.WithSelf.NotEqual.type.5b3
// CHECK:STDOUT:   %.loc14_5.2 => constants.%.954
// CHECK:STDOUT:   %impl.elem1.loc14_5.2 => constants.%EqualityComparable.NotEqual
// CHECK:STDOUT:   %specific_impl_fn.loc14_5.2 => constants.%EqualityComparable.NotEqual
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- cross_type_equality.carbon = $cross_type_equality
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %EqWith.type.189b78.1: type = facet_type <@EqWith.1, @EqWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.cc69f1.1: %EqWith.type.189b78.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.7bdd18.1: type = assoc_entity_type @EqWith.1, @EqWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.89277e.1: %EqWith.assoc_type.7bdd18.1 = assoc_entity element1, imports.%Core.NotEqual [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.a5cf9e.1: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%Other, %Self.cc69f1.1) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.a81e2f.1: %EqWith.WithSelf.NotEqual.type.a5cf9e.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %assoc0.9467a3.1: %EqWith.assoc_type.7bdd18.1 = assoc_entity element0, imports.%Core.Equal [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ccbc02.1: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Other, %Self.cc69f1.1) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.972ca2.1: %EqWith.WithSelf.Equal.type.ccbc02.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.type.189b78.2: type = facet_type <@EqWith.1, @EqWith.1(%U)> [symbolic]
// CHECK:STDOUT:   %pattern_type.3ea: type = pattern_type %EqWith.type.189b78.2 [symbolic]
// CHECK:STDOUT:   %T.patt.3f1: %pattern_type.3ea = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.cc6: %EqWith.type.189b78.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.cc6 [symbolic]
// CHECK:STDOUT:   %pattern_type.448d0a.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %x.param_patt.0ce: %pattern_type.448d0a.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.a23: %pattern_type.448d0a.2 = wrapper_binding_pattern x, %x.param_patt.0ce [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.2: type = pattern_type %U [symbolic]
// CHECK:STDOUT:   %y.param_patt.dea: %pattern_type.e6836e.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt.86c: %pattern_type.e6836e.2 = wrapper_binding_pattern y, %y.param_patt.dea [symbolic]
// CHECK:STDOUT:   %EqWith.assoc_type.7bdd18.2: type = assoc_entity_type @EqWith.1, @EqWith.1(%U) [symbolic]
// CHECK:STDOUT:   %assoc0.9467a3.2: %EqWith.assoc_type.7bdd18.2 = assoc_entity element0, imports.%Core.Equal [symbolic]
// CHECK:STDOUT:   %assoc1.89277e.2: %EqWith.assoc_type.7bdd18.2 = assoc_entity element1, imports.%Core.NotEqual [symbolic]
// CHECK:STDOUT:   %require_complete.4e0263.2: <witness> = require_complete_type %EqWith.type.189b78.2 [symbolic]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness.89aa46.2: <witness> = lookup_impl_witness %T.cc6, @EqWith.1, @EqWith.1(%U) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ccbc02.3: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%U, %T.cc6) [symbolic]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.a5cf9e.3: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%U, %T.cc6) [symbolic]
// CHECK:STDOUT:   %.6b1d90.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ccbc02.3, %T.cc6 [symbolic]
// CHECK:STDOUT:   %impl.elem0.d91d1e.2: %.6b1d90.2 = impl_witness_access %EqWith.lookup_impl_witness.89aa46.2, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.9a7512.2: <specific function> = specific_impl_function %impl.elem0.d91d1e.2, @EqWith.WithSelf.Equal(%U, %T.cc6) [symbolic]
// CHECK:STDOUT:   %.e46: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.a5cf9e.3, %T.cc6 [symbolic]
// CHECK:STDOUT:   %impl.elem1.a1a: %.e46 = impl_witness_access %EqWith.lookup_impl_witness.89aa46.2, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.316: <specific function> = specific_impl_function %impl.elem1.a1a, @EqWith.WithSelf.NotEqual(%U, %T.cc6) [symbolic]
// CHECK:STDOUT:   %A1: type = class_type @A1 [concrete]
// CHECK:STDOUT:   %pattern_type.3b4: type = pattern_type %A1 [concrete]
// CHECK:STDOUT:   %B1: type = class_type @B1 [concrete]
// CHECK:STDOUT:   %pattern_type.5b2: type = pattern_type %B1 [concrete]
// CHECK:STDOUT:   %A2: type = class_type @A2 [concrete]
// CHECK:STDOUT:   %pattern_type.9f0: type = pattern_type %A2 [concrete]
// CHECK:STDOUT:   %B2: type = class_type @B2 [concrete]
// CHECK:STDOUT:   %pattern_type.d1e: type = pattern_type %B2 [concrete]
// CHECK:STDOUT:   %A3: type = class_type @A3 [concrete]
// CHECK:STDOUT:   %pattern_type.7fe: type = pattern_type %A3 [concrete]
// CHECK:STDOUT:   %B3: type = class_type @B3 [concrete]
// CHECK:STDOUT:   %pattern_type.2dd: type = pattern_type %B3 [concrete]
// CHECK:STDOUT:   %.26519c.1: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.1: <witness> = complete_type_witness %.26519c.1 [concrete]
// CHECK:STDOUT:   %.26519c.2: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.2: <witness> = complete_type_witness %.26519c.2 [concrete]
// CHECK:STDOUT:   %.26519c.3: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.3: <witness> = complete_type_witness %.26519c.3 [concrete]
// CHECK:STDOUT:   %.26519c.4: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.4: <witness> = complete_type_witness %.26519c.4 [concrete]
// CHECK:STDOUT:   %.26519c.5: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.5: <witness> = complete_type_witness %.26519c.5 [concrete]
// CHECK:STDOUT:   %.26519c.6: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.6: <witness> = complete_type_witness %.26519c.6 [concrete]
// CHECK:STDOUT:   %EqWith.type.253: type = facet_type <@EqWith.1, @EqWith.1(%B1)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.d5f: type = assoc_entity_type @EqWith.1, @EqWith.1(%B1) [concrete]
// CHECK:STDOUT:   %assoc0.45d: %EqWith.assoc_type.d5f = assoc_entity element0, imports.%Core.Equal [concrete]
// CHECK:STDOUT:   %assoc1.62d: %EqWith.assoc_type.d5f = assoc_entity element1, imports.%Core.NotEqual [concrete]
// CHECK:STDOUT:   %A1.Equal.type: type = fn_type @A1.Equal [concrete]
// CHECK:STDOUT:   %A1.Equal: %A1.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %A1.NotEqual.type: type = fn_type @A1.NotEqual [concrete]
// CHECK:STDOUT:   %A1.NotEqual: %A1.NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.869: <witness> = custom_witness (%A1.Equal, %A1.NotEqual), @EqWith.1, @EqWith.1(%B1) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a20: %EqWith.type.253 = facet_value %A1, (%custom_witness.869) [concrete]
// CHECK:STDOUT:   %pattern_type.d3f: type = pattern_type %EqWith.type.253 [concrete]
// CHECK:STDOUT:   %T.patt.da3: %pattern_type.d3f = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.c7f: %pattern_type.3b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.efd: %pattern_type.3b4 = wrapper_binding_pattern x, %x.param_patt.c7f [concrete]
// CHECK:STDOUT:   %y.param_patt.9d7: %pattern_type.5b2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.9fc: %pattern_type.5b2 = wrapper_binding_pattern y, %y.param_patt.9d7 [concrete]
// CHECK:STDOUT:   %EqWith.type.4f1: type = facet_type <@EqWith.1, @EqWith.1(%A1)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.e22: type = assoc_entity_type @EqWith.1, @EqWith.1(%A1) [concrete]
// CHECK:STDOUT:   %assoc0.c14: %EqWith.assoc_type.e22 = assoc_entity element0, imports.%Core.Equal [concrete]
// CHECK:STDOUT:   %assoc1.fbf: %EqWith.assoc_type.e22 = assoc_entity element1, imports.%Core.NotEqual [concrete]
// CHECK:STDOUT:   %B1.Equal.type: type = fn_type @B1.Equal [concrete]
// CHECK:STDOUT:   %B1.Equal: %B1.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %B1.NotEqual.type: type = fn_type @B1.NotEqual [concrete]
// CHECK:STDOUT:   %B1.NotEqual: %B1.NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.7f2: <witness> = custom_witness (%B1.Equal, %B1.NotEqual), @EqWith.1, @EqWith.1(%A1) [concrete]
// CHECK:STDOUT:   %EqWith.facet.08f: %EqWith.type.4f1 = facet_value %B1, (%custom_witness.7f2) [concrete]
// CHECK:STDOUT:   %pattern_type.be9: type = pattern_type %EqWith.type.4f1 [concrete]
// CHECK:STDOUT:   %T.patt.5b3: %pattern_type.be9 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.bff: %pattern_type.5b2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.033: %pattern_type.5b2 = wrapper_binding_pattern x, %x.param_patt.bff [concrete]
// CHECK:STDOUT:   %y.param_patt.257: %pattern_type.3b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.ab9: %pattern_type.3b4 = wrapper_binding_pattern y, %y.param_patt.257 [concrete]
// CHECK:STDOUT:   %EqWith.type.23a: type = facet_type <@EqWith.1, @EqWith.1(%A2)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.491: type = assoc_entity_type @EqWith.1, @EqWith.1(%A2) [concrete]
// CHECK:STDOUT:   %assoc0.798: %EqWith.assoc_type.491 = assoc_entity element0, imports.%Core.Equal [concrete]
// CHECK:STDOUT:   %assoc1.95f: %EqWith.assoc_type.491 = assoc_entity element1, imports.%Core.NotEqual [concrete]
// CHECK:STDOUT:   %B2.Equal.type: type = fn_type @B2.Equal [concrete]
// CHECK:STDOUT:   %B2.Equal: %B2.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %B2.NotEqual.type: type = fn_type @B2.NotEqual [concrete]
// CHECK:STDOUT:   %B2.NotEqual: %B2.NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.677: <witness> = custom_witness (%B2.Equal, %B2.NotEqual), @EqWith.1, @EqWith.1(%A2) [concrete]
// CHECK:STDOUT:   %EqWith.facet.88d: %EqWith.type.23a = facet_value %B2, (%custom_witness.677) [concrete]
// CHECK:STDOUT:   %pattern_type.077: type = pattern_type %EqWith.type.23a [concrete]
// CHECK:STDOUT:   %T.patt.ce8: %pattern_type.077 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.0e6: %pattern_type.d1e = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.d0b: %pattern_type.d1e = wrapper_binding_pattern x, %x.param_patt.0e6 [concrete]
// CHECK:STDOUT:   %y.param_patt.a4f: %pattern_type.9f0 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.a96: %pattern_type.9f0 = wrapper_binding_pattern y, %y.param_patt.a4f [concrete]
// CHECK:STDOUT:   %EqWith.type.ef6: type = facet_type <@EqWith.1, @EqWith.1(%B3)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.a72: type = assoc_entity_type @EqWith.1, @EqWith.1(%B3) [concrete]
// CHECK:STDOUT:   %assoc0.d4d: %EqWith.assoc_type.a72 = assoc_entity element0, imports.%Core.Equal [concrete]
// CHECK:STDOUT:   %assoc1.a6f: %EqWith.assoc_type.a72 = assoc_entity element1, imports.%Core.NotEqual [concrete]
// CHECK:STDOUT:   %A3.Equal.type: type = fn_type @A3.Equal [concrete]
// CHECK:STDOUT:   %A3.Equal: %A3.Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.2e7: <witness> = custom_witness (%A3.Equal, %NotEqual), @EqWith.1, @EqWith.1(%B3) [concrete]
// CHECK:STDOUT:   %EqWith.facet.dbd: %EqWith.type.ef6 = facet_value %A3, (%custom_witness.2e7) [concrete]
// CHECK:STDOUT:   %pattern_type.3c2: type = pattern_type %EqWith.type.ef6 [concrete]
// CHECK:STDOUT:   %T.patt.139: %pattern_type.3c2 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.429: %pattern_type.7fe = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.39e: %pattern_type.7fe = wrapper_binding_pattern x, %x.param_patt.429 [concrete]
// CHECK:STDOUT:   %y.param_patt.b51: %pattern_type.2dd = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.e2b: %pattern_type.2dd = wrapper_binding_pattern y, %y.param_patt.b51 [concrete]
// CHECK:STDOUT:   %EqWith.type.fdd: type = facet_type <@EqWith.1, @EqWith.1(%A3)> [concrete]
// CHECK:STDOUT:   %EqWith.assoc_type.532: type = assoc_entity_type @EqWith.1, @EqWith.1(%A3) [concrete]
// CHECK:STDOUT:   %assoc0.3aa: %EqWith.assoc_type.532 = assoc_entity element0, imports.%Core.Equal [concrete]
// CHECK:STDOUT:   %assoc1.9a4: %EqWith.assoc_type.532 = assoc_entity element1, imports.%Core.NotEqual [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %B3.NotEqual.type: type = fn_type @B3.NotEqual [concrete]
// CHECK:STDOUT:   %B3.NotEqual: %B3.NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.1cb: <witness> = custom_witness (%Equal, %B3.NotEqual), @EqWith.1, @EqWith.1(%A3) [concrete]
// CHECK:STDOUT:   %EqWith.facet.c0e: %EqWith.type.fdd = facet_value %B3, (%custom_witness.1cb) [concrete]
// CHECK:STDOUT:   %pattern_type.c27: type = pattern_type %EqWith.type.fdd [concrete]
// CHECK:STDOUT:   %T.patt.f78: %pattern_type.c27 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.074: %pattern_type.2dd = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.9ae: %pattern_type.2dd = wrapper_binding_pattern x, %x.param_patt.074 [concrete]
// CHECK:STDOUT:   %y.param_patt.d86: %pattern_type.7fe = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.426: %pattern_type.7fe = wrapper_binding_pattern y, %y.param_patt.d86 [concrete]
// CHECK:STDOUT:   %complete_type.b62: <witness> = complete_type_witness %EqWith.type.253 [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.a0d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%B1, %EqWith.facet.a20) [concrete]
// CHECK:STDOUT:   %.0ea: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.a0d, %EqWith.facet.a20 [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.6e0: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%B1, %EqWith.facet.a20) [concrete]
// CHECK:STDOUT:   %.646: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.6e0, %EqWith.facet.a20 [concrete]
// CHECK:STDOUT:   %complete_type.69c: <witness> = complete_type_witness %EqWith.type.4f1 [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.a54: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%A1, %EqWith.facet.08f) [concrete]
// CHECK:STDOUT:   %.d80: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.a54, %EqWith.facet.08f [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.de86: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%A1, %EqWith.facet.08f) [concrete]
// CHECK:STDOUT:   %.a90: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.de86, %EqWith.facet.08f [concrete]
// CHECK:STDOUT:   %complete_type.89a: <witness> = complete_type_witness %EqWith.type.23a [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.a00: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%A2, %EqWith.facet.88d) [concrete]
// CHECK:STDOUT:   %.eb0: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.a00, %EqWith.facet.88d [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.acc: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%A2, %EqWith.facet.88d) [concrete]
// CHECK:STDOUT:   %.e84: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.acc, %EqWith.facet.88d [concrete]
// CHECK:STDOUT:   %complete_type.e44: <witness> = complete_type_witness %EqWith.type.ef6 [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.9ba: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%B3, %EqWith.facet.dbd) [concrete]
// CHECK:STDOUT:   %.4e7: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.9ba, %EqWith.facet.dbd [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.21d: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%B3, %EqWith.facet.dbd) [concrete]
// CHECK:STDOUT:   %.2da: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.21d, %EqWith.facet.dbd [concrete]
// CHECK:STDOUT:   %complete_type.3b9: <witness> = complete_type_witness %EqWith.type.fdd [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.a19: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%A3, %EqWith.facet.c0e) [concrete]
// CHECK:STDOUT:   %.bbbe: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.a19, %EqWith.facet.c0e [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.2fe: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%A3, %EqWith.facet.c0e) [concrete]
// CHECK:STDOUT:   %.bbb9: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.2fe, %EqWith.facet.c0e [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.266: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.9467a3.1)]
// CHECK:STDOUT:   %Core.import_ref.8697: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc1 (constants.%assoc1.89277e.1)]
// CHECK:STDOUT:   %Core.Equal: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.ccbc02.1) = import_ref Core//prelude/operators/comparison, Equal, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.972ca2.1)]
// CHECK:STDOUT:   %Core.NotEqual: @EqWith.WithSelf.%EqWith.WithSelf.NotEqual.type (%EqWith.WithSelf.NotEqual.type.a5cf9e.1) = import_ref Core//prelude/operators/comparison, NotEqual, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.NotEqual (constants.%EqWith.WithSelf.NotEqual.a81e2f.1)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @EqWith.loc34(%U.loc34_12.2: type, %T.loc34_21.2: @EqWith.loc34.%EqWith.type.loc34_36.1 (%EqWith.type.189b78.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc36: <witness> = require_complete_type %EqWith.type.loc34_36.1 [symbolic = %require_complete.loc36 (constants.%require_complete.4e0263.2)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith.1, @EqWith.1(%U.loc34_12.1) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.7bdd18.2)]
// CHECK:STDOUT:   %assoc0: @EqWith.loc34.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = assoc_entity element0, imports.%Core.Equal [symbolic = %assoc0 (constants.%assoc0.9467a3.2)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%U.loc34_12.1, %T.loc34_21.1) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.ccbc02.3)]
// CHECK:STDOUT:   %.loc36_5.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %T.loc34_21.1 [symbolic = %.loc36_5.2 (constants.%.6b1d90.2)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc34_21.1, @EqWith.1, @EqWith.1(%U.loc34_12.1) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.89aa46.2)]
// CHECK:STDOUT:   %impl.elem0.loc36_5.2: @EqWith.loc34.%.loc36_5.2 (%.6b1d90.2) = impl_witness_access %EqWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc36_5.2 (constants.%impl.elem0.d91d1e.2)]
// CHECK:STDOUT:   %specific_impl_fn.loc36_5.2: <specific function> = specific_impl_function %impl.elem0.loc36_5.2, @EqWith.WithSelf.Equal(%U.loc34_12.1, %T.loc34_21.1) [symbolic = %specific_impl_fn.loc36_5.2 (constants.%specific_impl_fn.9a7512.2)]
// CHECK:STDOUT:   %assoc1: @EqWith.loc34.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = assoc_entity element1, imports.%Core.NotEqual [symbolic = %assoc1 (constants.%assoc1.89277e.2)]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%U.loc34_12.1, %T.loc34_21.1) [symbolic = %EqWith.WithSelf.NotEqual.type (constants.%EqWith.WithSelf.NotEqual.type.a5cf9e.3)]
// CHECK:STDOUT:   %.loc37_5.2: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type, %T.loc34_21.1 [symbolic = %.loc37_5.2 (constants.%.e46)]
// CHECK:STDOUT:   %impl.elem1.loc37_5.2: @EqWith.loc34.%.loc37_5.2 (%.e46) = impl_witness_access %EqWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc37_5.2 (constants.%impl.elem1.a1a)]
// CHECK:STDOUT:   %specific_impl_fn.loc37_5.2: <specific function> = specific_impl_function %impl.elem1.loc37_5.2, @EqWith.WithSelf.NotEqual(%U.loc34_12.1, %T.loc34_21.1) [symbolic = %specific_impl_fn.loc37_5.2 (constants.%specific_impl_fn.316)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @EqWith.loc34.%T.as_type.loc34_42.1 (%T.as_type), %y.param: @EqWith.loc34.%U.loc34_12.1 (%U)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref.loc36: @EqWith.loc34.%T.as_type.loc34_42.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc36: @EqWith.loc34.%U.loc34_12.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %EqWith.type.loc36: type = facet_type <@EqWith.1, @EqWith.1(constants.%U)> [symbolic = %EqWith.type.loc34_36.1 (constants.%EqWith.type.189b78.2)]
// CHECK:STDOUT:     %.loc36_5.1: @EqWith.loc34.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = specific_constant imports.%Core.import_ref.266, @EqWith.WithSelf(constants.%U, constants.%Self.cc69f1.1) [symbolic = %assoc0 (constants.%assoc0.9467a3.2)]
// CHECK:STDOUT:     %Equal.ref: @EqWith.loc34.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = name_ref Equal, %.loc36_5.1 [symbolic = %assoc0 (constants.%assoc0.9467a3.2)]
// CHECK:STDOUT:     %impl.elem0.loc36_5.1: @EqWith.loc34.%.loc36_5.2 (%.6b1d90.2) = impl_witness_access constants.%EqWith.lookup_impl_witness.89aa46.2, element0 [symbolic = %impl.elem0.loc36_5.2 (constants.%impl.elem0.d91d1e.2)]
// CHECK:STDOUT:     %bound_method.loc36_5.1: <bound method> = bound_method %x.ref.loc36, %impl.elem0.loc36_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc36_5.1: <specific function> = specific_impl_function %impl.elem0.loc36_5.1, @EqWith.WithSelf.Equal(constants.%U, constants.%T.cc6) [symbolic = %specific_impl_fn.loc36_5.2 (constants.%specific_impl_fn.9a7512.2)]
// CHECK:STDOUT:     %bound_method.loc36_5.2: <bound method> = bound_method %x.ref.loc36, %specific_impl_fn.loc36_5.1
// CHECK:STDOUT:     %EqWith.WithSelf.Equal.call: init bool = call %bound_method.loc36_5.2(%x.ref.loc36, %y.ref.loc36)
// CHECK:STDOUT:     %x.ref.loc37: @EqWith.loc34.%T.as_type.loc34_42.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc37: @EqWith.loc34.%U.loc34_12.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %EqWith.type.loc37: type = facet_type <@EqWith.1, @EqWith.1(constants.%U)> [symbolic = %EqWith.type.loc34_36.1 (constants.%EqWith.type.189b78.2)]
// CHECK:STDOUT:     %.loc37_5.1: @EqWith.loc34.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = specific_constant imports.%Core.import_ref.8697, @EqWith.WithSelf(constants.%U, constants.%Self.cc69f1.1) [symbolic = %assoc1 (constants.%assoc1.89277e.2)]
// CHECK:STDOUT:     %NotEqual.ref: @EqWith.loc34.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = name_ref NotEqual, %.loc37_5.1 [symbolic = %assoc1 (constants.%assoc1.89277e.2)]
// CHECK:STDOUT:     %impl.elem1.loc37_5.1: @EqWith.loc34.%.loc37_5.2 (%.e46) = impl_witness_access constants.%EqWith.lookup_impl_witness.89aa46.2, element1 [symbolic = %impl.elem1.loc37_5.2 (constants.%impl.elem1.a1a)]
// CHECK:STDOUT:     %bound_method.loc37_5.1: <bound method> = bound_method %x.ref.loc37, %impl.elem1.loc37_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc37_5.1: <specific function> = specific_impl_function %impl.elem1.loc37_5.1, @EqWith.WithSelf.NotEqual(constants.%U, constants.%T.cc6) [symbolic = %specific_impl_fn.loc37_5.2 (constants.%specific_impl_fn.316)]
// CHECK:STDOUT:     %bound_method.loc37_5.2: <bound method> = bound_method %x.ref.loc37, %specific_impl_fn.loc37_5.1
// CHECK:STDOUT:     %EqWith.WithSelf.NotEqual.call: init bool = call %bound_method.loc37_5.2(%x.ref.loc37, %y.ref.loc37)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @EqWith.loc34(constants.%U, constants.%T.cc6) {
// CHECK:STDOUT:   %U.patt.loc34_12.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc34_12.1 => constants.%U
// CHECK:STDOUT:   %EqWith.type.loc34_36.1 => constants.%EqWith.type.189b78.2
// CHECK:STDOUT:   %pattern_type.loc34_21 => constants.%pattern_type.3ea
// CHECK:STDOUT:   %T.patt.loc34_21.2 => constants.%T.patt.3f1
// CHECK:STDOUT:   %T.loc34_21.1 => constants.%T.cc6
// CHECK:STDOUT:   %T.as_type.loc34_42.1 => constants.%T.as_type
// CHECK:STDOUT:   %pattern_type.loc34_40 => constants.%pattern_type.448d0a.2
// CHECK:STDOUT:   %x.param_patt.loc34_40.2 => constants.%x.param_patt.0ce
// CHECK:STDOUT:   %x.patt.loc34_40.2 => constants.%x.patt.a23
// CHECK:STDOUT:   %pattern_type.loc34_46 => constants.%pattern_type.e6836e.2
// CHECK:STDOUT:   %y.param_patt.loc34_46.2 => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt.loc34_46.2 => constants.%y.patt.86c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @EqWith.loc34(constants.%B1, constants.%EqWith.facet.a20) {
// CHECK:STDOUT:   %U.patt.loc34_12.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc34_12.1 => constants.%B1
// CHECK:STDOUT:   %EqWith.type.loc34_36.1 => constants.%EqWith.type.253
// CHECK:STDOUT:   %pattern_type.loc34_21 => constants.%pattern_type.d3f
// CHECK:STDOUT:   %T.patt.loc34_21.2 => constants.%T.patt.da3
// CHECK:STDOUT:   %T.loc34_21.1 => constants.%EqWith.facet.a20
// CHECK:STDOUT:   %T.as_type.loc34_42.1 => constants.%A1
// CHECK:STDOUT:   %pattern_type.loc34_40 => constants.%pattern_type.3b4
// CHECK:STDOUT:   %x.param_patt.loc34_40.2 => constants.%x.param_patt.c7f
// CHECK:STDOUT:   %x.patt.loc34_40.2 => constants.%x.patt.efd
// CHECK:STDOUT:   %pattern_type.loc34_46 => constants.%pattern_type.5b2
// CHECK:STDOUT:   %y.param_patt.loc34_46.2 => constants.%y.param_patt.9d7
// CHECK:STDOUT:   %y.patt.loc34_46.2 => constants.%y.patt.9fc
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc34_40 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc34_46 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc36 => constants.%complete_type.b62
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.d5f
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.45d
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.a0d
// CHECK:STDOUT:   %.loc36_5.2 => constants.%.0ea
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%custom_witness.869
// CHECK:STDOUT:   %impl.elem0.loc36_5.2 => constants.%A1.Equal
// CHECK:STDOUT:   %specific_impl_fn.loc36_5.2 => constants.%A1.Equal
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.62d
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type => constants.%EqWith.WithSelf.NotEqual.type.6e0
// CHECK:STDOUT:   %.loc37_5.2 => constants.%.646
// CHECK:STDOUT:   %impl.elem1.loc37_5.2 => constants.%A1.NotEqual
// CHECK:STDOUT:   %specific_impl_fn.loc37_5.2 => constants.%A1.NotEqual
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @EqWith.loc34(constants.%A1, constants.%EqWith.facet.08f) {
// CHECK:STDOUT:   %U.patt.loc34_12.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc34_12.1 => constants.%A1
// CHECK:STDOUT:   %EqWith.type.loc34_36.1 => constants.%EqWith.type.4f1
// CHECK:STDOUT:   %pattern_type.loc34_21 => constants.%pattern_type.be9
// CHECK:STDOUT:   %T.patt.loc34_21.2 => constants.%T.patt.5b3
// CHECK:STDOUT:   %T.loc34_21.1 => constants.%EqWith.facet.08f
// CHECK:STDOUT:   %T.as_type.loc34_42.1 => constants.%B1
// CHECK:STDOUT:   %pattern_type.loc34_40 => constants.%pattern_type.5b2
// CHECK:STDOUT:   %x.param_patt.loc34_40.2 => constants.%x.param_patt.bff
// CHECK:STDOUT:   %x.patt.loc34_40.2 => constants.%x.patt.033
// CHECK:STDOUT:   %pattern_type.loc34_46 => constants.%pattern_type.3b4
// CHECK:STDOUT:   %y.param_patt.loc34_46.2 => constants.%y.param_patt.257
// CHECK:STDOUT:   %y.patt.loc34_46.2 => constants.%y.patt.ab9
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc34_40 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc34_46 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc36 => constants.%complete_type.69c
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.e22
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.c14
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.a54
// CHECK:STDOUT:   %.loc36_5.2 => constants.%.d80
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%custom_witness.7f2
// CHECK:STDOUT:   %impl.elem0.loc36_5.2 => constants.%B1.Equal
// CHECK:STDOUT:   %specific_impl_fn.loc36_5.2 => constants.%B1.Equal
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.fbf
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type => constants.%EqWith.WithSelf.NotEqual.type.de86
// CHECK:STDOUT:   %.loc37_5.2 => constants.%.a90
// CHECK:STDOUT:   %impl.elem1.loc37_5.2 => constants.%B1.NotEqual
// CHECK:STDOUT:   %specific_impl_fn.loc37_5.2 => constants.%B1.NotEqual
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @EqWith.loc34(constants.%A2, constants.%EqWith.facet.88d) {
// CHECK:STDOUT:   %U.patt.loc34_12.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc34_12.1 => constants.%A2
// CHECK:STDOUT:   %EqWith.type.loc34_36.1 => constants.%EqWith.type.23a
// CHECK:STDOUT:   %pattern_type.loc34_21 => constants.%pattern_type.077
// CHECK:STDOUT:   %T.patt.loc34_21.2 => constants.%T.patt.ce8
// CHECK:STDOUT:   %T.loc34_21.1 => constants.%EqWith.facet.88d
// CHECK:STDOUT:   %T.as_type.loc34_42.1 => constants.%B2
// CHECK:STDOUT:   %pattern_type.loc34_40 => constants.%pattern_type.d1e
// CHECK:STDOUT:   %x.param_patt.loc34_40.2 => constants.%x.param_patt.0e6
// CHECK:STDOUT:   %x.patt.loc34_40.2 => constants.%x.patt.d0b
// CHECK:STDOUT:   %pattern_type.loc34_46 => constants.%pattern_type.9f0
// CHECK:STDOUT:   %y.param_patt.loc34_46.2 => constants.%y.param_patt.a4f
// CHECK:STDOUT:   %y.patt.loc34_46.2 => constants.%y.patt.a96
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc34_40 => constants.%complete_type.d4708f.4
// CHECK:STDOUT:   %require_complete.loc34_46 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc36 => constants.%complete_type.89a
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.491
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.798
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.a00
// CHECK:STDOUT:   %.loc36_5.2 => constants.%.eb0
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%custom_witness.677
// CHECK:STDOUT:   %impl.elem0.loc36_5.2 => constants.%B2.Equal
// CHECK:STDOUT:   %specific_impl_fn.loc36_5.2 => constants.%B2.Equal
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.95f
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type => constants.%EqWith.WithSelf.NotEqual.type.acc
// CHECK:STDOUT:   %.loc37_5.2 => constants.%.e84
// CHECK:STDOUT:   %impl.elem1.loc37_5.2 => constants.%B2.NotEqual
// CHECK:STDOUT:   %specific_impl_fn.loc37_5.2 => constants.%B2.NotEqual
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @EqWith.loc34(constants.%B3, constants.%EqWith.facet.dbd) {
// CHECK:STDOUT:   %U.patt.loc34_12.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc34_12.1 => constants.%B3
// CHECK:STDOUT:   %EqWith.type.loc34_36.1 => constants.%EqWith.type.ef6
// CHECK:STDOUT:   %pattern_type.loc34_21 => constants.%pattern_type.3c2
// CHECK:STDOUT:   %T.patt.loc34_21.2 => constants.%T.patt.139
// CHECK:STDOUT:   %T.loc34_21.1 => constants.%EqWith.facet.dbd
// CHECK:STDOUT:   %T.as_type.loc34_42.1 => constants.%A3
// CHECK:STDOUT:   %pattern_type.loc34_40 => constants.%pattern_type.7fe
// CHECK:STDOUT:   %x.param_patt.loc34_40.2 => constants.%x.param_patt.429
// CHECK:STDOUT:   %x.patt.loc34_40.2 => constants.%x.patt.39e
// CHECK:STDOUT:   %pattern_type.loc34_46 => constants.%pattern_type.2dd
// CHECK:STDOUT:   %y.param_patt.loc34_46.2 => constants.%y.param_patt.b51
// CHECK:STDOUT:   %y.patt.loc34_46.2 => constants.%y.patt.e2b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc34_40 => constants.%complete_type.d4708f.5
// CHECK:STDOUT:   %require_complete.loc34_46 => constants.%complete_type.d4708f.6
// CHECK:STDOUT:   %require_complete.loc36 => constants.%complete_type.e44
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.a72
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.d4d
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.9ba
// CHECK:STDOUT:   %.loc36_5.2 => constants.%.4e7
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%custom_witness.2e7
// CHECK:STDOUT:   %impl.elem0.loc36_5.2 => constants.%A3.Equal
// CHECK:STDOUT:   %specific_impl_fn.loc36_5.2 => constants.%A3.Equal
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.a6f
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type => constants.%EqWith.WithSelf.NotEqual.type.21d
// CHECK:STDOUT:   %.loc37_5.2 => constants.%.2da
// CHECK:STDOUT:   %impl.elem1.loc37_5.2 => constants.%NotEqual
// CHECK:STDOUT:   %specific_impl_fn.loc37_5.2 => constants.%NotEqual
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @EqWith.loc34(constants.%A3, constants.%EqWith.facet.c0e) {
// CHECK:STDOUT:   %U.patt.loc34_12.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc34_12.1 => constants.%A3
// CHECK:STDOUT:   %EqWith.type.loc34_36.1 => constants.%EqWith.type.fdd
// CHECK:STDOUT:   %pattern_type.loc34_21 => constants.%pattern_type.c27
// CHECK:STDOUT:   %T.patt.loc34_21.2 => constants.%T.patt.f78
// CHECK:STDOUT:   %T.loc34_21.1 => constants.%EqWith.facet.c0e
// CHECK:STDOUT:   %T.as_type.loc34_42.1 => constants.%B3
// CHECK:STDOUT:   %pattern_type.loc34_40 => constants.%pattern_type.2dd
// CHECK:STDOUT:   %x.param_patt.loc34_40.2 => constants.%x.param_patt.074
// CHECK:STDOUT:   %x.patt.loc34_40.2 => constants.%x.patt.9ae
// CHECK:STDOUT:   %pattern_type.loc34_46 => constants.%pattern_type.7fe
// CHECK:STDOUT:   %y.param_patt.loc34_46.2 => constants.%y.param_patt.d86
// CHECK:STDOUT:   %y.patt.loc34_46.2 => constants.%y.patt.426
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc34_40 => constants.%complete_type.d4708f.6
// CHECK:STDOUT:   %require_complete.loc34_46 => constants.%complete_type.d4708f.5
// CHECK:STDOUT:   %require_complete.loc36 => constants.%complete_type.3b9
// CHECK:STDOUT:   %EqWith.assoc_type => constants.%EqWith.assoc_type.532
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.3aa
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type => constants.%EqWith.WithSelf.Equal.type.a19
// CHECK:STDOUT:   %.loc36_5.2 => constants.%.bbbe
// CHECK:STDOUT:   %EqWith.lookup_impl_witness => constants.%custom_witness.1cb
// CHECK:STDOUT:   %impl.elem0.loc36_5.2 => constants.%Equal
// CHECK:STDOUT:   %specific_impl_fn.loc36_5.2 => constants.%Equal
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.9a4
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type => constants.%EqWith.WithSelf.NotEqual.type.2fe
// CHECK:STDOUT:   %.loc37_5.2 => constants.%.bbb9
// CHECK:STDOUT:   %impl.elem1.loc37_5.2 => constants.%B3.NotEqual
// CHECK:STDOUT:   %specific_impl_fn.loc37_5.2 => constants.%B3.NotEqual
// CHECK:STDOUT: }
// CHECK:STDOUT:
