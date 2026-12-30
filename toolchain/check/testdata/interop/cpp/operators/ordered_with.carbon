// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/ordered_with.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/ordered_with.carbon

// --- returns_bool.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Ordered {
  auto operator<(Ordered const&) const -> bool;
  auto operator<=(Ordered const&) const -> bool;
  auto operator>(Ordered const&) const -> bool;
  auto operator>=(Ordered const&) const -> bool;
};
''';

fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  //@dump-sem-ir-begin
  x < y;
  x <= y;
  x > y;
  x >= y;
  //@dump-sem-ir-end
}

fn Test(ordered: Cpp.Ordered) {
  OrderedWith(ordered, ordered);
}

// --- cross_type_ordering.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct B1;
struct A1 {
  auto operator<(B1) const -> bool;
  auto operator<=(B1) const -> bool;
  auto operator>(B1) const -> bool;
  auto operator>=(B1) const -> bool;
};
struct B1 {
  auto operator<(A1) const -> bool;
  auto operator<=(A1) const -> bool;
  auto operator>(A1) const -> bool;
  auto operator>=(A1) const -> bool;
};

struct B2;
struct A2 {};
struct B2 {
  auto operator<(A2) const -> bool;
  auto operator<=(A2) const -> bool;
  auto operator>(A2) const -> bool;
  auto operator>=(A2) const -> bool;
};

struct B3;
struct A3 {
  auto operator<(B3 b3) const -> bool;
  auto operator>(B3 b3) const -> bool;

  friend auto operator<(B3 const& b3, A3 a3) -> bool {
    return true;
  }
  friend auto operator>(B3 const& b3, A3 a3) -> bool {
    return false;
  }
};
struct B3 {
  auto operator<=(A3 a3) const -> bool;
  auto operator>=(A3 a3) const -> bool;

  friend auto operator<=(A3 const& a3, B3 b3) -> bool {
    return false;
  }

  friend auto operator>=(A3 const& a3, B3 b3) -> bool {
    return true;
  }
};
''';

fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  //@dump-sem-ir-begin
  x < y;
  x <= y;
  x > y;
  x >= y;
  //@dump-sem-ir-end
}

fn Test(a1: Cpp.A1, b1: Cpp.B1,
        a2: Cpp.A2, b2: Cpp.B2,
        a3: Cpp.A3, b3: Cpp.B3) {
  OrderedWith(a1, b1);
  OrderedWith(b1, a1);

  OrderedWith(b2, a2);

  OrderedWith(a3, b3);
  OrderedWith(b3, a3);
}

// --- fail_todo_returns_boolish.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct LessReturnsBoolish {
  // CHECK:STDERR:        ╭─┤ fail_todo_returns_boolish.carbon:[[@LINE+18]]:8
  // CHECK:STDERR: ->     │   auto operator<(LessReturnsBoolish) const -> int;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type `i32` to `bool`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn Less(self, other: Other) -> bool;
  // CHECK:STDERR:        ·   ─────────────┬──────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto operator<(LessReturnsBoolish) const -> int;
  auto operator<=(LessReturnsBoolish) const -> bool;
  auto operator>(LessReturnsBoolish) const -> bool;
  auto operator>=(LessReturnsBoolish) const -> bool;
};

struct LessEqualReturnsBoolish {
  auto operator<(LessEqualReturnsBoolish) const -> bool;
  // CHECK:STDERR:        ╭─┤ fail_todo_returns_boolish.carbon:[[@LINE+19]]:8
  // CHECK:STDERR: ->     │   auto operator<=(LessEqualReturnsBoolish) const -> int*;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·           ┃        `Core.Optional(i32* as Core.OptionalStorage)` to `bool`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn LessOrEquivalent(self, other: Other) -> bool;
  // CHECK:STDERR:        ·   ─────────────┬──────────────────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto operator<=(LessEqualReturnsBoolish) const -> int*;
  auto operator>(LessEqualReturnsBoolish) const -> bool;
  auto operator>=(LessEqualReturnsBoolish) const -> bool;
};

struct GreaterEqualReturnsBoolish {
  enum Result { False, True };
  auto operator<(GreaterEqualReturnsBoolish) const -> bool;
  auto operator<=(GreaterEqualReturnsBoolish) const -> bool;
  auto operator>(GreaterEqualReturnsBoolish) const -> bool;
  // CHECK:STDERR:        ╭─┤ fail_todo_returns_boolish.carbon:[[@LINE+19]]:8
  // CHECK:STDERR: ->     │   auto operator>=(GreaterEqualReturnsBoolish) const -> Result;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type `Cpp.Result` to
  // CHECK:STDERR:        ·           ┃        `bool`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn GreaterOrEquivalent(self, other: Other) -> bool;
  // CHECK:STDERR:        ·   ─────────────┬─────────────────────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto operator>=(GreaterEqualReturnsBoolish) const -> Result;
};

struct GreaterReturnsBoolish {
  struct BoolLike {
    BoolLike(bool);
    operator bool() const;
  };
  auto operator<(GreaterReturnsBoolish) const -> bool;
  auto operator<=(GreaterReturnsBoolish) const -> bool;
  auto operator>(GreaterReturnsBoolish) const -> BoolLike;
  auto operator>=(GreaterReturnsBoolish) const -> bool;
};

struct AllReturnBoolish {
  // CHECK:STDERR:        ╭─┤ fail_todo_returns_boolish.carbon:[[@LINE+18]]:8
  // CHECK:STDERR: ->     │   auto operator<(AllReturnBoolish) const -> double;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type `f64` to `bool`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn Less(self, other: Other) -> bool;
  // CHECK:STDERR:        ·   ─────────────┬──────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto operator<(AllReturnBoolish) const -> double;
  // CHECK:STDERR:        ╭─┤ fail_todo_returns_boolish.carbon:[[@LINE+18]]:8
  // CHECK:STDERR: ->     │   auto operator<=(AllReturnBoolish) const -> double;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type `f64` to `bool`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn LessOrEquivalent(self, other: Other) -> bool;
  // CHECK:STDERR:        ·   ─────────────┬──────────────────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto operator<=(AllReturnBoolish) const -> double;
  // CHECK:STDERR:        ╭─┤ fail_todo_returns_boolish.carbon:[[@LINE+18]]:8
  // CHECK:STDERR: ->     │   auto operator>(AllReturnBoolish) const -> double;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type `f64` to `bool`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn Greater(self, other: Other) -> bool;
  // CHECK:STDERR:        ·   ─────────────┬─────────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto operator>(AllReturnBoolish) const -> double;
  // CHECK:STDERR:        ╭─┤ fail_todo_returns_boolish.carbon:[[@LINE+18]]:8
  // CHECK:STDERR: ->     │   auto operator>=(AllReturnBoolish) const -> double;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type `f64` to `bool`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/comparison.carbon
  // CHECK:STDERR:        │   fn GreaterOrEquivalent(self, other: Other) -> bool;
  // CHECK:STDERR:        ·   ─────────────┬─────────────────────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto operator>=(AllReturnBoolish) const -> double;
};
''';

fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  x < y;
  x <= y;
  x > y;
  x >= y;
}

fn Test(less_returns_boolish: Cpp.LessReturnsBoolish,
        less_equal_returns_boolish: Cpp.LessEqualReturnsBoolish,
        greater_equal_returns_boolish: Cpp.GreaterEqualReturnsBoolish,
        greater_returns_boolish: Cpp.GreaterReturnsBoolish,
        all_return_boolish: Cpp.AllReturnBoolish) {
  OrderedWith(less_returns_boolish, less_returns_boolish);

  OrderedWith(less_equal_returns_boolish, less_equal_returns_boolish);

  OrderedWith(greater_equal_returns_boolish, greater_equal_returns_boolish);

  OrderedWith(greater_returns_boolish, greater_returns_boolish);

  OrderedWith(all_return_boolish, all_return_boolish);
}

// --- fail_never_valid.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct MissingLess {
  auto operator<=(MissingLess) const -> bool;
  auto operator>(MissingLess) const -> bool;
  auto operator>=(MissingLess) const -> bool;
};

struct MissingLessEqual {
  auto operator<(MissingLessEqual) const -> bool;
  auto operator>(MissingLessEqual) const -> bool;
  auto operator>=(MissingLessEqual) const -> bool;
};

struct MissingGreater {
  auto operator<(MissingGreater) const -> bool;
  auto operator<=(MissingGreater) const -> bool;
  auto operator>=(MissingGreater) const -> bool;
};

struct MissingGreaterEqual {
  auto operator<(MissingGreaterEqual) const -> bool;
  auto operator<=(MissingGreaterEqual) const -> bool;
  auto operator>(MissingGreaterEqual) const -> bool;
};

struct NoRelevantMembers {};

struct LessReturnsVoid {
  auto operator<(LessReturnsVoid) const -> void;
  auto operator<=(LessReturnsVoid) const -> bool;
  auto operator>(LessReturnsVoid) const -> bool;
  auto operator>=(LessReturnsVoid) const -> bool;
};

struct LessNonConst {
  auto operator<(LessNonConst) -> bool;
  auto operator<=(LessNonConst) const -> bool;
  auto operator>(LessNonConst) const -> bool;
  auto operator>=(LessNonConst) const -> bool;
};
''';

fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  x < y;
  x <= y;
  x > y;
  x >= y;
}

fn Test(missing_less: Cpp.MissingLess,
        missing_less_equal: Cpp.MissingLessEqual,
        missing_greater: Cpp.MissingGreater,
        missing_greater_equal: Cpp.MissingGreaterEqual,
        no_relevant_members: Cpp.NoRelevantMembers,
        less_returns_void: Cpp.LessReturnsVoid,
        less_non_const: Cpp.LessNonConst) {
  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   OrderedWith(missing_less, missing_less);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.MissingLess` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.OrderedWith(Cpp.MissingLess)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  OrderedWith(missing_less, missing_less);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   OrderedWith(missing_less_equal, missing_less_equal);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.MissingLessEqual` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.OrderedWith(Cpp.MissingLessEqual)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  OrderedWith(missing_less_equal, missing_less_equal);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   OrderedWith(missing_greater, missing_greater);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.MissingGreater` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.OrderedWith(Cpp.MissingGreater)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  OrderedWith(missing_greater, missing_greater);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   OrderedWith(missing_greater_equal, missing_greater_equal);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.MissingGreaterEqual` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.OrderedWith(Cpp.MissingGreaterEqual)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  OrderedWith(missing_greater_equal, missing_greater_equal);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   OrderedWith(no_relevant_members, no_relevant_members);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.NoRelevantMembers` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.OrderedWith(Cpp.NoRelevantMembers)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  OrderedWith(no_relevant_members, no_relevant_members);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   OrderedWith(less_returns_void, less_returns_void);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.LessReturnsVoid` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.OrderedWith(Cpp.LessReturnsVoid)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  OrderedWith(less_returns_void, less_returns_void);

  OrderedWith(less_non_const, less_non_const);
}

// CHECK:STDOUT: --- returns_bool.carbon = $returns_bool
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.e4079b.1: type = facet_type <@OrderedWith.1, @OrderedWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.ead3e4.1: %OrderedWith.type.e4079b.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.c15305.1: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc3.c39576.1: %OrderedWith.assoc_type.c15305.1 = assoc_entity element3, imports.%Core.GreaterOrEquivalent [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.1: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%Other, %Self.ead3e4.1) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.c27204.1: %OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %assoc2.840ec1.1: %OrderedWith.assoc_type.c15305.1 = assoc_entity element2, imports.%Core.Greater [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.20c5fb.1: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%Other, %Self.ead3e4.1) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.4397e4.1: %OrderedWith.WithSelf.Greater.type.20c5fb.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %assoc1.cba7b5.1: %OrderedWith.assoc_type.c15305.1 = assoc_entity element1, imports.%Core.LessOrEquivalent [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.f11395.1: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%Other, %Self.ead3e4.1) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.f0de9a.1: %OrderedWith.WithSelf.LessOrEquivalent.type.f11395.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %assoc0.5bc118.1: %OrderedWith.assoc_type.c15305.1 = assoc_entity element0, imports.%Core.Less [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.af2662.1: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Other, %Self.ead3e4.1) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.dc1c32.1: %OrderedWith.WithSelf.Less.type.af2662.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.e4079b.2: type = facet_type <@OrderedWith.1, @OrderedWith.1(%U)> [symbolic]
// CHECK:STDOUT:   %pattern_type.687: type = pattern_type %OrderedWith.type.e4079b.2 [symbolic]
// CHECK:STDOUT:   %T.patt.f74: %pattern_type.687 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.ead: %OrderedWith.type.e4079b.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.ead [symbolic]
// CHECK:STDOUT:   %pattern_type.642f3f.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %x.param_patt.229: %pattern_type.642f3f.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.f77: %pattern_type.642f3f.2 = wrapper_binding_pattern x, %x.param_patt.229 [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.2: type = pattern_type %U [symbolic]
// CHECK:STDOUT:   %y.param_patt.dea: %pattern_type.e6836e.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt.86c: %pattern_type.e6836e.2 = wrapper_binding_pattern y, %y.param_patt.dea [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.c15305.2: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%U) [symbolic]
// CHECK:STDOUT:   %assoc0.5bc118.2: %OrderedWith.assoc_type.c15305.2 = assoc_entity element0, imports.%Core.Less [symbolic]
// CHECK:STDOUT:   %assoc1.cba7b5.2: %OrderedWith.assoc_type.c15305.2 = assoc_entity element1, imports.%Core.LessOrEquivalent [symbolic]
// CHECK:STDOUT:   %assoc2.840ec1.2: %OrderedWith.assoc_type.c15305.2 = assoc_entity element2, imports.%Core.Greater [symbolic]
// CHECK:STDOUT:   %assoc3.c39576.2: %OrderedWith.assoc_type.c15305.2 = assoc_entity element3, imports.%Core.GreaterOrEquivalent [symbolic]
// CHECK:STDOUT:   %require_complete.b01: <witness> = require_complete_type %OrderedWith.type.e4079b.2 [symbolic]
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness.a1d: <witness> = lookup_impl_witness %T.ead, @OrderedWith.1, @OrderedWith.1(%U) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.af2662.3: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.f11395.3: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.20c5fb.3: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.3: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %.e53: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.af2662.3, %T.ead [symbolic]
// CHECK:STDOUT:   %impl.elem0.135: %.e53 = impl_witness_access %OrderedWith.lookup_impl_witness.a1d, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.ba6: <specific function> = specific_impl_function %impl.elem0.135, @OrderedWith.WithSelf.Less(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %.10c: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.f11395.3, %T.ead [symbolic]
// CHECK:STDOUT:   %impl.elem1: %.10c = impl_witness_access %OrderedWith.lookup_impl_witness.a1d, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.039: <specific function> = specific_impl_function %impl.elem1, @OrderedWith.WithSelf.LessOrEquivalent(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %.8be: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.20c5fb.3, %T.ead [symbolic]
// CHECK:STDOUT:   %impl.elem2: %.8be = impl_witness_access %OrderedWith.lookup_impl_witness.a1d, element2 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.963: <specific function> = specific_impl_function %impl.elem2, @OrderedWith.WithSelf.Greater(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %.9b6: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.3, %T.ead [symbolic]
// CHECK:STDOUT:   %impl.elem3: %.9b6 = impl_witness_access %OrderedWith.lookup_impl_witness.a1d, element3 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.438: <specific function> = specific_impl_function %impl.elem3, @OrderedWith.WithSelf.GreaterOrEquivalent(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %Ordered: type = class_type @Ordered.2 [concrete]
// CHECK:STDOUT:   %pattern_type.e66: type = pattern_type %Ordered [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.b2b: type = facet_type <@OrderedWith.1, @OrderedWith.1(%Ordered)> [concrete]
// CHECK:STDOUT:   %OrderedWith.assoc_type.e03: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%Ordered) [concrete]
// CHECK:STDOUT:   %assoc0.f22: %OrderedWith.assoc_type.e03 = assoc_entity element0, imports.%Core.Less [concrete]
// CHECK:STDOUT:   %assoc1.0c2: %OrderedWith.assoc_type.e03 = assoc_entity element1, imports.%Core.LessOrEquivalent [concrete]
// CHECK:STDOUT:   %assoc2.aa3: %OrderedWith.assoc_type.e03 = assoc_entity element2, imports.%Core.Greater [concrete]
// CHECK:STDOUT:   %assoc3.954: %OrderedWith.assoc_type.e03 = assoc_entity element3, imports.%Core.GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %Ordered.Less.type: type = fn_type @Ordered.Less [concrete]
// CHECK:STDOUT:   %Ordered.Less: %Ordered.Less.type = struct_value () [concrete]
// CHECK:STDOUT:   %Ordered.LessOrEquivalent.type: type = fn_type @Ordered.LessOrEquivalent [concrete]
// CHECK:STDOUT:   %Ordered.LessOrEquivalent: %Ordered.LessOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %Ordered.Greater.type: type = fn_type @Ordered.Greater [concrete]
// CHECK:STDOUT:   %Ordered.Greater: %Ordered.Greater.type = struct_value () [concrete]
// CHECK:STDOUT:   %Ordered.GreaterOrEquivalent.type: type = fn_type @Ordered.GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %Ordered.GreaterOrEquivalent: %Ordered.GreaterOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.821: <witness> = custom_witness (%Ordered.Less, %Ordered.LessOrEquivalent, %Ordered.Greater, %Ordered.GreaterOrEquivalent), @OrderedWith.1, @OrderedWith.1(%Ordered) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.368: %OrderedWith.type.b2b = facet_value %Ordered, (%custom_witness.821) [concrete]
// CHECK:STDOUT:   %pattern_type.853: type = pattern_type %OrderedWith.type.b2b [concrete]
// CHECK:STDOUT:   %T.patt.a19: %pattern_type.853 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.e3d: %pattern_type.e66 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.88c: %pattern_type.e66 = wrapper_binding_pattern x, %x.param_patt.e3d [concrete]
// CHECK:STDOUT:   %y.param_patt.4a3: %pattern_type.e66 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.68b: %pattern_type.e66 = wrapper_binding_pattern y, %y.param_patt.4a3 [concrete]
// CHECK:STDOUT:   %complete_type.ca6: <witness> = complete_type_witness %OrderedWith.type.b2b [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.35e: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Ordered, %OrderedWith.facet.368) [concrete]
// CHECK:STDOUT:   %.23b: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.35e, %OrderedWith.facet.368 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.b45: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%Ordered, %OrderedWith.facet.368) [concrete]
// CHECK:STDOUT:   %.c9a: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.b45, %OrderedWith.facet.368 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.000: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%Ordered, %OrderedWith.facet.368) [concrete]
// CHECK:STDOUT:   %.e9d: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.000, %OrderedWith.facet.368 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.cd2: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%Ordered, %OrderedWith.facet.368) [concrete]
// CHECK:STDOUT:   %.950: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.cd2, %OrderedWith.facet.368 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.a80: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc0 (constants.%assoc0.5bc118.1)]
// CHECK:STDOUT:   %Core.import_ref.455: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc1 (constants.%assoc1.cba7b5.1)]
// CHECK:STDOUT:   %Core.import_ref.7c0: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc2 (constants.%assoc2.840ec1.1)]
// CHECK:STDOUT:   %Core.import_ref.67584: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc3 (constants.%assoc3.c39576.1)]
// CHECK:STDOUT:   %Core.Less: @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less.type (%OrderedWith.WithSelf.Less.type.af2662.1) = import_ref Core//prelude/operators/comparison, Less, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less (constants.%OrderedWith.WithSelf.Less.dc1c32.1)]
// CHECK:STDOUT:   %Core.LessOrEquivalent: @OrderedWith.WithSelf.%OrderedWith.WithSelf.LessOrEquivalent.type (%OrderedWith.WithSelf.LessOrEquivalent.type.f11395.1) = import_ref Core//prelude/operators/comparison, LessOrEquivalent, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.LessOrEquivalent (constants.%OrderedWith.WithSelf.LessOrEquivalent.f0de9a.1)]
// CHECK:STDOUT:   %Core.Greater: @OrderedWith.WithSelf.%OrderedWith.WithSelf.Greater.type (%OrderedWith.WithSelf.Greater.type.20c5fb.1) = import_ref Core//prelude/operators/comparison, Greater, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.Greater (constants.%OrderedWith.WithSelf.Greater.4397e4.1)]
// CHECK:STDOUT:   %Core.GreaterOrEquivalent: @OrderedWith.WithSelf.%OrderedWith.WithSelf.GreaterOrEquivalent.type (%OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.1) = import_ref Core//prelude/operators/comparison, GreaterOrEquivalent, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.GreaterOrEquivalent (constants.%OrderedWith.WithSelf.GreaterOrEquivalent.c27204.1)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @OrderedWith.loc13(%U.loc13_17.2: type, %T.loc13_26.2: @OrderedWith.loc13.%OrderedWith.type.loc13_46.1 (%OrderedWith.type.e4079b.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc15: <witness> = require_complete_type %OrderedWith.type.loc13_46.1 [symbolic = %require_complete.loc15 (constants.%require_complete.b01)]
// CHECK:STDOUT:   %OrderedWith.assoc_type: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%U.loc13_17.1) [symbolic = %OrderedWith.assoc_type (constants.%OrderedWith.assoc_type.c15305.2)]
// CHECK:STDOUT:   %assoc0: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element0, imports.%Core.Less [symbolic = %assoc0 (constants.%assoc0.5bc118.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%U.loc13_17.1, %T.loc13_26.1) [symbolic = %OrderedWith.WithSelf.Less.type (constants.%OrderedWith.WithSelf.Less.type.af2662.3)]
// CHECK:STDOUT:   %.loc15_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type, %T.loc13_26.1 [symbolic = %.loc15_5.2 (constants.%.e53)]
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc13_26.1, @OrderedWith.1, @OrderedWith.1(%U.loc13_17.1) [symbolic = %OrderedWith.lookup_impl_witness (constants.%OrderedWith.lookup_impl_witness.a1d)]
// CHECK:STDOUT:   %impl.elem0.loc15_5.2: @OrderedWith.loc13.%.loc15_5.2 (%.e53) = impl_witness_access %OrderedWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc15_5.2 (constants.%impl.elem0.135)]
// CHECK:STDOUT:   %specific_impl_fn.loc15_5.2: <specific function> = specific_impl_function %impl.elem0.loc15_5.2, @OrderedWith.WithSelf.Less(%U.loc13_17.1, %T.loc13_26.1) [symbolic = %specific_impl_fn.loc15_5.2 (constants.%specific_impl_fn.ba6)]
// CHECK:STDOUT:   %assoc1: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element1, imports.%Core.LessOrEquivalent [symbolic = %assoc1 (constants.%assoc1.cba7b5.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%U.loc13_17.1, %T.loc13_26.1) [symbolic = %OrderedWith.WithSelf.LessOrEquivalent.type (constants.%OrderedWith.WithSelf.LessOrEquivalent.type.f11395.3)]
// CHECK:STDOUT:   %.loc16_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type, %T.loc13_26.1 [symbolic = %.loc16_5.2 (constants.%.10c)]
// CHECK:STDOUT:   %impl.elem1.loc16_5.2: @OrderedWith.loc13.%.loc16_5.2 (%.10c) = impl_witness_access %OrderedWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc16_5.2 (constants.%impl.elem1)]
// CHECK:STDOUT:   %specific_impl_fn.loc16_5.2: <specific function> = specific_impl_function %impl.elem1.loc16_5.2, @OrderedWith.WithSelf.LessOrEquivalent(%U.loc13_17.1, %T.loc13_26.1) [symbolic = %specific_impl_fn.loc16_5.2 (constants.%specific_impl_fn.039)]
// CHECK:STDOUT:   %assoc2: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element2, imports.%Core.Greater [symbolic = %assoc2 (constants.%assoc2.840ec1.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%U.loc13_17.1, %T.loc13_26.1) [symbolic = %OrderedWith.WithSelf.Greater.type (constants.%OrderedWith.WithSelf.Greater.type.20c5fb.3)]
// CHECK:STDOUT:   %.loc17_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type, %T.loc13_26.1 [symbolic = %.loc17_5.2 (constants.%.8be)]
// CHECK:STDOUT:   %impl.elem2.loc17_5.2: @OrderedWith.loc13.%.loc17_5.2 (%.8be) = impl_witness_access %OrderedWith.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc17_5.2 (constants.%impl.elem2)]
// CHECK:STDOUT:   %specific_impl_fn.loc17_5.2: <specific function> = specific_impl_function %impl.elem2.loc17_5.2, @OrderedWith.WithSelf.Greater(%U.loc13_17.1, %T.loc13_26.1) [symbolic = %specific_impl_fn.loc17_5.2 (constants.%specific_impl_fn.963)]
// CHECK:STDOUT:   %assoc3: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element3, imports.%Core.GreaterOrEquivalent [symbolic = %assoc3 (constants.%assoc3.c39576.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%U.loc13_17.1, %T.loc13_26.1) [symbolic = %OrderedWith.WithSelf.GreaterOrEquivalent.type (constants.%OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.3)]
// CHECK:STDOUT:   %.loc18_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type, %T.loc13_26.1 [symbolic = %.loc18_5.2 (constants.%.9b6)]
// CHECK:STDOUT:   %impl.elem3.loc18_5.2: @OrderedWith.loc13.%.loc18_5.2 (%.9b6) = impl_witness_access %OrderedWith.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc18_5.2 (constants.%impl.elem3)]
// CHECK:STDOUT:   %specific_impl_fn.loc18_5.2: <specific function> = specific_impl_function %impl.elem3.loc18_5.2, @OrderedWith.WithSelf.GreaterOrEquivalent(%U.loc13_17.1, %T.loc13_26.1) [symbolic = %specific_impl_fn.loc18_5.2 (constants.%specific_impl_fn.438)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @OrderedWith.loc13.%T.as_type.loc13_52.1 (%T.as_type), %y.param: @OrderedWith.loc13.%U.loc13_17.1 (%U)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref.loc15: @OrderedWith.loc13.%T.as_type.loc13_52.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc15: @OrderedWith.loc13.%U.loc13_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc15: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc13_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc15_5.1: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.a80, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc0 (constants.%assoc0.5bc118.2)]
// CHECK:STDOUT:     %Less.ref: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref Less, %.loc15_5.1 [symbolic = %assoc0 (constants.%assoc0.5bc118.2)]
// CHECK:STDOUT:     %impl.elem0.loc15_5.1: @OrderedWith.loc13.%.loc15_5.2 (%.e53) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element0 [symbolic = %impl.elem0.loc15_5.2 (constants.%impl.elem0.135)]
// CHECK:STDOUT:     %bound_method.loc15_5.1: <bound method> = bound_method %x.ref.loc15, %impl.elem0.loc15_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc15_5.1: <specific function> = specific_impl_function %impl.elem0.loc15_5.1, @OrderedWith.WithSelf.Less(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc15_5.2 (constants.%specific_impl_fn.ba6)]
// CHECK:STDOUT:     %bound_method.loc15_5.2: <bound method> = bound_method %x.ref.loc15, %specific_impl_fn.loc15_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.Less.call: init bool = call %bound_method.loc15_5.2(%x.ref.loc15, %y.ref.loc15)
// CHECK:STDOUT:     %x.ref.loc16: @OrderedWith.loc13.%T.as_type.loc13_52.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc16: @OrderedWith.loc13.%U.loc13_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc16: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc13_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc16_5.1: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.455, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc1 (constants.%assoc1.cba7b5.2)]
// CHECK:STDOUT:     %LessOrEquivalent.ref: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref LessOrEquivalent, %.loc16_5.1 [symbolic = %assoc1 (constants.%assoc1.cba7b5.2)]
// CHECK:STDOUT:     %impl.elem1.loc16_5.1: @OrderedWith.loc13.%.loc16_5.2 (%.10c) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element1 [symbolic = %impl.elem1.loc16_5.2 (constants.%impl.elem1)]
// CHECK:STDOUT:     %bound_method.loc16_5.1: <bound method> = bound_method %x.ref.loc16, %impl.elem1.loc16_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc16_5.1: <specific function> = specific_impl_function %impl.elem1.loc16_5.1, @OrderedWith.WithSelf.LessOrEquivalent(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc16_5.2 (constants.%specific_impl_fn.039)]
// CHECK:STDOUT:     %bound_method.loc16_5.2: <bound method> = bound_method %x.ref.loc16, %specific_impl_fn.loc16_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.LessOrEquivalent.call: init bool = call %bound_method.loc16_5.2(%x.ref.loc16, %y.ref.loc16)
// CHECK:STDOUT:     %x.ref.loc17: @OrderedWith.loc13.%T.as_type.loc13_52.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc17: @OrderedWith.loc13.%U.loc13_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc17: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc13_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc17_5.1: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.7c0, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc2 (constants.%assoc2.840ec1.2)]
// CHECK:STDOUT:     %Greater.ref: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref Greater, %.loc17_5.1 [symbolic = %assoc2 (constants.%assoc2.840ec1.2)]
// CHECK:STDOUT:     %impl.elem2.loc17_5.1: @OrderedWith.loc13.%.loc17_5.2 (%.8be) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element2 [symbolic = %impl.elem2.loc17_5.2 (constants.%impl.elem2)]
// CHECK:STDOUT:     %bound_method.loc17_5.1: <bound method> = bound_method %x.ref.loc17, %impl.elem2.loc17_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc17_5.1: <specific function> = specific_impl_function %impl.elem2.loc17_5.1, @OrderedWith.WithSelf.Greater(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc17_5.2 (constants.%specific_impl_fn.963)]
// CHECK:STDOUT:     %bound_method.loc17_5.2: <bound method> = bound_method %x.ref.loc17, %specific_impl_fn.loc17_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.Greater.call: init bool = call %bound_method.loc17_5.2(%x.ref.loc17, %y.ref.loc17)
// CHECK:STDOUT:     %x.ref.loc18: @OrderedWith.loc13.%T.as_type.loc13_52.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc18: @OrderedWith.loc13.%U.loc13_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc18: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc13_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc18_5.1: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.67584, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc3 (constants.%assoc3.c39576.2)]
// CHECK:STDOUT:     %GreaterOrEquivalent.ref: @OrderedWith.loc13.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref GreaterOrEquivalent, %.loc18_5.1 [symbolic = %assoc3 (constants.%assoc3.c39576.2)]
// CHECK:STDOUT:     %impl.elem3.loc18_5.1: @OrderedWith.loc13.%.loc18_5.2 (%.9b6) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element3 [symbolic = %impl.elem3.loc18_5.2 (constants.%impl.elem3)]
// CHECK:STDOUT:     %bound_method.loc18_5.1: <bound method> = bound_method %x.ref.loc18, %impl.elem3.loc18_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc18_5.1: <specific function> = specific_impl_function %impl.elem3.loc18_5.1, @OrderedWith.WithSelf.GreaterOrEquivalent(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc18_5.2 (constants.%specific_impl_fn.438)]
// CHECK:STDOUT:     %bound_method.loc18_5.2: <bound method> = bound_method %x.ref.loc18, %specific_impl_fn.loc18_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.GreaterOrEquivalent.call: init bool = call %bound_method.loc18_5.2(%x.ref.loc18, %y.ref.loc18)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc13(constants.%U, constants.%T.ead) {
// CHECK:STDOUT:   %U.patt.loc13_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc13_17.1 => constants.%U
// CHECK:STDOUT:   %OrderedWith.type.loc13_46.1 => constants.%OrderedWith.type.e4079b.2
// CHECK:STDOUT:   %pattern_type.loc13_26 => constants.%pattern_type.687
// CHECK:STDOUT:   %T.patt.loc13_26.2 => constants.%T.patt.f74
// CHECK:STDOUT:   %T.loc13_26.1 => constants.%T.ead
// CHECK:STDOUT:   %T.as_type.loc13_52.1 => constants.%T.as_type
// CHECK:STDOUT:   %pattern_type.loc13_50 => constants.%pattern_type.642f3f.2
// CHECK:STDOUT:   %x.param_patt.loc13_50.2 => constants.%x.param_patt.229
// CHECK:STDOUT:   %x.patt.loc13_50.2 => constants.%x.patt.f77
// CHECK:STDOUT:   %pattern_type.loc13_56 => constants.%pattern_type.e6836e.2
// CHECK:STDOUT:   %y.param_patt.loc13_56.2 => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt.loc13_56.2 => constants.%y.patt.86c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc13(constants.%Ordered, constants.%OrderedWith.facet.368) {
// CHECK:STDOUT:   %U.patt.loc13_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc13_17.1 => constants.%Ordered
// CHECK:STDOUT:   %OrderedWith.type.loc13_46.1 => constants.%OrderedWith.type.b2b
// CHECK:STDOUT:   %pattern_type.loc13_26 => constants.%pattern_type.853
// CHECK:STDOUT:   %T.patt.loc13_26.2 => constants.%T.patt.a19
// CHECK:STDOUT:   %T.loc13_26.1 => constants.%OrderedWith.facet.368
// CHECK:STDOUT:   %T.as_type.loc13_52.1 => constants.%Ordered
// CHECK:STDOUT:   %pattern_type.loc13_50 => constants.%pattern_type.e66
// CHECK:STDOUT:   %x.param_patt.loc13_50.2 => constants.%x.param_patt.e3d
// CHECK:STDOUT:   %x.patt.loc13_50.2 => constants.%x.patt.88c
// CHECK:STDOUT:   %pattern_type.loc13_56 => constants.%pattern_type.e66
// CHECK:STDOUT:   %y.param_patt.loc13_56.2 => constants.%y.param_patt.4a3
// CHECK:STDOUT:   %y.patt.loc13_56.2 => constants.%y.patt.68b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc13_50 => constants.%complete_type.d47
// CHECK:STDOUT:   %require_complete.loc13_56 => constants.%complete_type.d47
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.ca6
// CHECK:STDOUT:   %OrderedWith.assoc_type => constants.%OrderedWith.assoc_type.e03
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.f22
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type => constants.%OrderedWith.WithSelf.Less.type.35e
// CHECK:STDOUT:   %.loc15_5.2 => constants.%.23b
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness => constants.%custom_witness.821
// CHECK:STDOUT:   %impl.elem0.loc15_5.2 => constants.%Ordered.Less
// CHECK:STDOUT:   %specific_impl_fn.loc15_5.2 => constants.%Ordered.Less
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.0c2
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type => constants.%OrderedWith.WithSelf.LessOrEquivalent.type.b45
// CHECK:STDOUT:   %.loc16_5.2 => constants.%.c9a
// CHECK:STDOUT:   %impl.elem1.loc16_5.2 => constants.%Ordered.LessOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc16_5.2 => constants.%Ordered.LessOrEquivalent
// CHECK:STDOUT:   %assoc2 => constants.%assoc2.aa3
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type => constants.%OrderedWith.WithSelf.Greater.type.000
// CHECK:STDOUT:   %.loc17_5.2 => constants.%.e9d
// CHECK:STDOUT:   %impl.elem2.loc17_5.2 => constants.%Ordered.Greater
// CHECK:STDOUT:   %specific_impl_fn.loc17_5.2 => constants.%Ordered.Greater
// CHECK:STDOUT:   %assoc3 => constants.%assoc3.954
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type => constants.%OrderedWith.WithSelf.GreaterOrEquivalent.type.cd2
// CHECK:STDOUT:   %.loc18_5.2 => constants.%.950
// CHECK:STDOUT:   %impl.elem3.loc18_5.2 => constants.%Ordered.GreaterOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc18_5.2 => constants.%Ordered.GreaterOrEquivalent
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- cross_type_ordering.carbon = $cross_type_ordering
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.e4079b.1: type = facet_type <@OrderedWith.1, @OrderedWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.ead3e4.1: %OrderedWith.type.e4079b.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.c15305.1: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc3.c39576.1: %OrderedWith.assoc_type.c15305.1 = assoc_entity element3, imports.%Core.GreaterOrEquivalent [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.1: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%Other, %Self.ead3e4.1) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.c27204.1: %OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %assoc2.840ec1.1: %OrderedWith.assoc_type.c15305.1 = assoc_entity element2, imports.%Core.Greater [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.20c5fb.1: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%Other, %Self.ead3e4.1) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.4397e4.1: %OrderedWith.WithSelf.Greater.type.20c5fb.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %assoc1.cba7b5.1: %OrderedWith.assoc_type.c15305.1 = assoc_entity element1, imports.%Core.LessOrEquivalent [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.f11395.1: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%Other, %Self.ead3e4.1) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.f0de9a.1: %OrderedWith.WithSelf.LessOrEquivalent.type.f11395.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %assoc0.5bc118.1: %OrderedWith.assoc_type.c15305.1 = assoc_entity element0, imports.%Core.Less [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.af2662.1: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%Other, %Self.ead3e4.1) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.dc1c32.1: %OrderedWith.WithSelf.Less.type.af2662.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.e4079b.2: type = facet_type <@OrderedWith.1, @OrderedWith.1(%U)> [symbolic]
// CHECK:STDOUT:   %pattern_type.687: type = pattern_type %OrderedWith.type.e4079b.2 [symbolic]
// CHECK:STDOUT:   %T.patt.f74: %pattern_type.687 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.ead: %OrderedWith.type.e4079b.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.ead [symbolic]
// CHECK:STDOUT:   %pattern_type.642f3f.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %x.param_patt.229: %pattern_type.642f3f.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.f77: %pattern_type.642f3f.2 = wrapper_binding_pattern x, %x.param_patt.229 [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.2: type = pattern_type %U [symbolic]
// CHECK:STDOUT:   %y.param_patt.dea: %pattern_type.e6836e.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt.86c: %pattern_type.e6836e.2 = wrapper_binding_pattern y, %y.param_patt.dea [symbolic]
// CHECK:STDOUT:   %OrderedWith.assoc_type.c15305.2: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%U) [symbolic]
// CHECK:STDOUT:   %assoc0.5bc118.2: %OrderedWith.assoc_type.c15305.2 = assoc_entity element0, imports.%Core.Less [symbolic]
// CHECK:STDOUT:   %assoc1.cba7b5.2: %OrderedWith.assoc_type.c15305.2 = assoc_entity element1, imports.%Core.LessOrEquivalent [symbolic]
// CHECK:STDOUT:   %assoc2.840ec1.2: %OrderedWith.assoc_type.c15305.2 = assoc_entity element2, imports.%Core.Greater [symbolic]
// CHECK:STDOUT:   %assoc3.c39576.2: %OrderedWith.assoc_type.c15305.2 = assoc_entity element3, imports.%Core.GreaterOrEquivalent [symbolic]
// CHECK:STDOUT:   %require_complete.b01: <witness> = require_complete_type %OrderedWith.type.e4079b.2 [symbolic]
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness.a1d: <witness> = lookup_impl_witness %T.ead, @OrderedWith.1, @OrderedWith.1(%U) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.af2662.3: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.f11395.3: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.20c5fb.3: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.3: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %.e53: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.af2662.3, %T.ead [symbolic]
// CHECK:STDOUT:   %impl.elem0.135: %.e53 = impl_witness_access %OrderedWith.lookup_impl_witness.a1d, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.ba6: <specific function> = specific_impl_function %impl.elem0.135, @OrderedWith.WithSelf.Less(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %.10c: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.f11395.3, %T.ead [symbolic]
// CHECK:STDOUT:   %impl.elem1: %.10c = impl_witness_access %OrderedWith.lookup_impl_witness.a1d, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.039: <specific function> = specific_impl_function %impl.elem1, @OrderedWith.WithSelf.LessOrEquivalent(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %.8be: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.20c5fb.3, %T.ead [symbolic]
// CHECK:STDOUT:   %impl.elem2: %.8be = impl_witness_access %OrderedWith.lookup_impl_witness.a1d, element2 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.963: <specific function> = specific_impl_function %impl.elem2, @OrderedWith.WithSelf.Greater(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %.9b6: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.3, %T.ead [symbolic]
// CHECK:STDOUT:   %impl.elem3: %.9b6 = impl_witness_access %OrderedWith.lookup_impl_witness.a1d, element3 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.438: <specific function> = specific_impl_function %impl.elem3, @OrderedWith.WithSelf.GreaterOrEquivalent(%U, %T.ead) [symbolic]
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
// CHECK:STDOUT:   %OrderedWith.type.330: type = facet_type <@OrderedWith.1, @OrderedWith.1(%B1)> [concrete]
// CHECK:STDOUT:   %OrderedWith.assoc_type.b71: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%B1) [concrete]
// CHECK:STDOUT:   %assoc0.209: %OrderedWith.assoc_type.b71 = assoc_entity element0, imports.%Core.Less [concrete]
// CHECK:STDOUT:   %assoc1.6ce: %OrderedWith.assoc_type.b71 = assoc_entity element1, imports.%Core.LessOrEquivalent [concrete]
// CHECK:STDOUT:   %assoc2.6a0: %OrderedWith.assoc_type.b71 = assoc_entity element2, imports.%Core.Greater [concrete]
// CHECK:STDOUT:   %assoc3.729: %OrderedWith.assoc_type.b71 = assoc_entity element3, imports.%Core.GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %A1.Less.type: type = fn_type @A1.Less [concrete]
// CHECK:STDOUT:   %A1.Less: %A1.Less.type = struct_value () [concrete]
// CHECK:STDOUT:   %A1.LessOrEquivalent.type: type = fn_type @A1.LessOrEquivalent [concrete]
// CHECK:STDOUT:   %A1.LessOrEquivalent: %A1.LessOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %A1.Greater.type: type = fn_type @A1.Greater [concrete]
// CHECK:STDOUT:   %A1.Greater: %A1.Greater.type = struct_value () [concrete]
// CHECK:STDOUT:   %A1.GreaterOrEquivalent.type: type = fn_type @A1.GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %A1.GreaterOrEquivalent: %A1.GreaterOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5ba: <witness> = custom_witness (%A1.Less, %A1.LessOrEquivalent, %A1.Greater, %A1.GreaterOrEquivalent), @OrderedWith.1, @OrderedWith.1(%B1) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.348: %OrderedWith.type.330 = facet_value %A1, (%custom_witness.5ba) [concrete]
// CHECK:STDOUT:   %pattern_type.4a5: type = pattern_type %OrderedWith.type.330 [concrete]
// CHECK:STDOUT:   %T.patt.eaf: %pattern_type.4a5 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.c7f: %pattern_type.3b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.efd: %pattern_type.3b4 = wrapper_binding_pattern x, %x.param_patt.c7f [concrete]
// CHECK:STDOUT:   %y.param_patt.9d7: %pattern_type.5b2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.9fc: %pattern_type.5b2 = wrapper_binding_pattern y, %y.param_patt.9d7 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.e1a: type = facet_type <@OrderedWith.1, @OrderedWith.1(%A1)> [concrete]
// CHECK:STDOUT:   %OrderedWith.assoc_type.808: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%A1) [concrete]
// CHECK:STDOUT:   %assoc0.385: %OrderedWith.assoc_type.808 = assoc_entity element0, imports.%Core.Less [concrete]
// CHECK:STDOUT:   %assoc1.eb4: %OrderedWith.assoc_type.808 = assoc_entity element1, imports.%Core.LessOrEquivalent [concrete]
// CHECK:STDOUT:   %assoc2.a3b: %OrderedWith.assoc_type.808 = assoc_entity element2, imports.%Core.Greater [concrete]
// CHECK:STDOUT:   %assoc3.58e: %OrderedWith.assoc_type.808 = assoc_entity element3, imports.%Core.GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %B1.Less.type: type = fn_type @B1.Less [concrete]
// CHECK:STDOUT:   %B1.Less: %B1.Less.type = struct_value () [concrete]
// CHECK:STDOUT:   %B1.LessOrEquivalent.type: type = fn_type @B1.LessOrEquivalent [concrete]
// CHECK:STDOUT:   %B1.LessOrEquivalent: %B1.LessOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %B1.Greater.type: type = fn_type @B1.Greater [concrete]
// CHECK:STDOUT:   %B1.Greater: %B1.Greater.type = struct_value () [concrete]
// CHECK:STDOUT:   %B1.GreaterOrEquivalent.type: type = fn_type @B1.GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %B1.GreaterOrEquivalent: %B1.GreaterOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0f0: <witness> = custom_witness (%B1.Less, %B1.LessOrEquivalent, %B1.Greater, %B1.GreaterOrEquivalent), @OrderedWith.1, @OrderedWith.1(%A1) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.fab: %OrderedWith.type.e1a = facet_value %B1, (%custom_witness.0f0) [concrete]
// CHECK:STDOUT:   %pattern_type.840: type = pattern_type %OrderedWith.type.e1a [concrete]
// CHECK:STDOUT:   %T.patt.f9b: %pattern_type.840 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.bff: %pattern_type.5b2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.033: %pattern_type.5b2 = wrapper_binding_pattern x, %x.param_patt.bff [concrete]
// CHECK:STDOUT:   %y.param_patt.257: %pattern_type.3b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.ab9: %pattern_type.3b4 = wrapper_binding_pattern y, %y.param_patt.257 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.f7a: type = facet_type <@OrderedWith.1, @OrderedWith.1(%A2)> [concrete]
// CHECK:STDOUT:   %OrderedWith.assoc_type.e02: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%A2) [concrete]
// CHECK:STDOUT:   %assoc0.dcf: %OrderedWith.assoc_type.e02 = assoc_entity element0, imports.%Core.Less [concrete]
// CHECK:STDOUT:   %assoc1.33c: %OrderedWith.assoc_type.e02 = assoc_entity element1, imports.%Core.LessOrEquivalent [concrete]
// CHECK:STDOUT:   %assoc2.5f1: %OrderedWith.assoc_type.e02 = assoc_entity element2, imports.%Core.Greater [concrete]
// CHECK:STDOUT:   %assoc3.eee: %OrderedWith.assoc_type.e02 = assoc_entity element3, imports.%Core.GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %B2.Less.type: type = fn_type @B2.Less [concrete]
// CHECK:STDOUT:   %B2.Less: %B2.Less.type = struct_value () [concrete]
// CHECK:STDOUT:   %B2.LessOrEquivalent.type: type = fn_type @B2.LessOrEquivalent [concrete]
// CHECK:STDOUT:   %B2.LessOrEquivalent: %B2.LessOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %B2.Greater.type: type = fn_type @B2.Greater [concrete]
// CHECK:STDOUT:   %B2.Greater: %B2.Greater.type = struct_value () [concrete]
// CHECK:STDOUT:   %B2.GreaterOrEquivalent.type: type = fn_type @B2.GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %B2.GreaterOrEquivalent: %B2.GreaterOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.9dc: <witness> = custom_witness (%B2.Less, %B2.LessOrEquivalent, %B2.Greater, %B2.GreaterOrEquivalent), @OrderedWith.1, @OrderedWith.1(%A2) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.399: %OrderedWith.type.f7a = facet_value %B2, (%custom_witness.9dc) [concrete]
// CHECK:STDOUT:   %pattern_type.2d1: type = pattern_type %OrderedWith.type.f7a [concrete]
// CHECK:STDOUT:   %T.patt.fe3: %pattern_type.2d1 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.0e6: %pattern_type.d1e = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.d0b: %pattern_type.d1e = wrapper_binding_pattern x, %x.param_patt.0e6 [concrete]
// CHECK:STDOUT:   %y.param_patt.a4f: %pattern_type.9f0 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.a96: %pattern_type.9f0 = wrapper_binding_pattern y, %y.param_patt.a4f [concrete]
// CHECK:STDOUT:   %OrderedWith.type.691: type = facet_type <@OrderedWith.1, @OrderedWith.1(%B3)> [concrete]
// CHECK:STDOUT:   %OrderedWith.assoc_type.655: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%B3) [concrete]
// CHECK:STDOUT:   %assoc0.955: %OrderedWith.assoc_type.655 = assoc_entity element0, imports.%Core.Less [concrete]
// CHECK:STDOUT:   %assoc1.d23: %OrderedWith.assoc_type.655 = assoc_entity element1, imports.%Core.LessOrEquivalent [concrete]
// CHECK:STDOUT:   %assoc2.cee: %OrderedWith.assoc_type.655 = assoc_entity element2, imports.%Core.Greater [concrete]
// CHECK:STDOUT:   %assoc3.7f6: %OrderedWith.assoc_type.655 = assoc_entity element3, imports.%Core.GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %A3.Less.type: type = fn_type @A3.Less [concrete]
// CHECK:STDOUT:   %A3.Less: %A3.Less.type = struct_value () [concrete]
// CHECK:STDOUT:   %LessOrEquivalent.type: type = fn_type @LessOrEquivalent [concrete]
// CHECK:STDOUT:   %LessOrEquivalent: %LessOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %A3.Greater.type: type = fn_type @A3.Greater [concrete]
// CHECK:STDOUT:   %A3.Greater: %A3.Greater.type = struct_value () [concrete]
// CHECK:STDOUT:   %GreaterOrEquivalent.type: type = fn_type @GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %GreaterOrEquivalent: %GreaterOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.1ea: <witness> = custom_witness (%A3.Less, %LessOrEquivalent, %A3.Greater, %GreaterOrEquivalent), @OrderedWith.1, @OrderedWith.1(%B3) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.be4: %OrderedWith.type.691 = facet_value %A3, (%custom_witness.1ea) [concrete]
// CHECK:STDOUT:   %pattern_type.aca: type = pattern_type %OrderedWith.type.691 [concrete]
// CHECK:STDOUT:   %T.patt.e43: %pattern_type.aca = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.429: %pattern_type.7fe = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.39e: %pattern_type.7fe = wrapper_binding_pattern x, %x.param_patt.429 [concrete]
// CHECK:STDOUT:   %y.param_patt.b51: %pattern_type.2dd = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.e2b: %pattern_type.2dd = wrapper_binding_pattern y, %y.param_patt.b51 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.a16: type = facet_type <@OrderedWith.1, @OrderedWith.1(%A3)> [concrete]
// CHECK:STDOUT:   %OrderedWith.assoc_type.4ba: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%A3) [concrete]
// CHECK:STDOUT:   %assoc0.5cc: %OrderedWith.assoc_type.4ba = assoc_entity element0, imports.%Core.Less [concrete]
// CHECK:STDOUT:   %assoc1.2b6: %OrderedWith.assoc_type.4ba = assoc_entity element1, imports.%Core.LessOrEquivalent [concrete]
// CHECK:STDOUT:   %assoc2.29d: %OrderedWith.assoc_type.4ba = assoc_entity element2, imports.%Core.Greater [concrete]
// CHECK:STDOUT:   %assoc3.503: %OrderedWith.assoc_type.4ba = assoc_entity element3, imports.%Core.GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %Less.type: type = fn_type @Less [concrete]
// CHECK:STDOUT:   %Less: %Less.type = struct_value () [concrete]
// CHECK:STDOUT:   %B3.LessOrEquivalent.type: type = fn_type @B3.LessOrEquivalent [concrete]
// CHECK:STDOUT:   %B3.LessOrEquivalent: %B3.LessOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %Greater.type: type = fn_type @Greater [concrete]
// CHECK:STDOUT:   %Greater: %Greater.type = struct_value () [concrete]
// CHECK:STDOUT:   %B3.GreaterOrEquivalent.type: type = fn_type @B3.GreaterOrEquivalent [concrete]
// CHECK:STDOUT:   %B3.GreaterOrEquivalent: %B3.GreaterOrEquivalent.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.cf6: <witness> = custom_witness (%Less, %B3.LessOrEquivalent, %Greater, %B3.GreaterOrEquivalent), @OrderedWith.1, @OrderedWith.1(%A3) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.de5: %OrderedWith.type.a16 = facet_value %B3, (%custom_witness.cf6) [concrete]
// CHECK:STDOUT:   %pattern_type.e7b: type = pattern_type %OrderedWith.type.a16 [concrete]
// CHECK:STDOUT:   %T.patt.185: %pattern_type.e7b = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.param_patt.074: %pattern_type.2dd = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.9ae: %pattern_type.2dd = wrapper_binding_pattern x, %x.param_patt.074 [concrete]
// CHECK:STDOUT:   %y.param_patt.d86: %pattern_type.7fe = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.426: %pattern_type.7fe = wrapper_binding_pattern y, %y.param_patt.d86 [concrete]
// CHECK:STDOUT:   %complete_type.129: <witness> = complete_type_witness %OrderedWith.type.330 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.489: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%B1, %OrderedWith.facet.348) [concrete]
// CHECK:STDOUT:   %.d58: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.489, %OrderedWith.facet.348 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.b93: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%B1, %OrderedWith.facet.348) [concrete]
// CHECK:STDOUT:   %.a8c: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.b93, %OrderedWith.facet.348 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.4f2: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%B1, %OrderedWith.facet.348) [concrete]
// CHECK:STDOUT:   %.b4c: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.4f2, %OrderedWith.facet.348 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.bd5: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%B1, %OrderedWith.facet.348) [concrete]
// CHECK:STDOUT:   %.15f: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.bd5, %OrderedWith.facet.348 [concrete]
// CHECK:STDOUT:   %complete_type.570: <witness> = complete_type_witness %OrderedWith.type.e1a [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.b6f: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%A1, %OrderedWith.facet.fab) [concrete]
// CHECK:STDOUT:   %.2ac: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.b6f, %OrderedWith.facet.fab [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.0f1: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%A1, %OrderedWith.facet.fab) [concrete]
// CHECK:STDOUT:   %.cb9: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.0f1, %OrderedWith.facet.fab [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.609: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%A1, %OrderedWith.facet.fab) [concrete]
// CHECK:STDOUT:   %.ae8: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.609, %OrderedWith.facet.fab [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.bb9: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%A1, %OrderedWith.facet.fab) [concrete]
// CHECK:STDOUT:   %.dda: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.bb9, %OrderedWith.facet.fab [concrete]
// CHECK:STDOUT:   %complete_type.638: <witness> = complete_type_witness %OrderedWith.type.f7a [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.3da: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%A2, %OrderedWith.facet.399) [concrete]
// CHECK:STDOUT:   %.5ff: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.3da, %OrderedWith.facet.399 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.28e: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%A2, %OrderedWith.facet.399) [concrete]
// CHECK:STDOUT:   %.cd6: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.28e, %OrderedWith.facet.399 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.c1e: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%A2, %OrderedWith.facet.399) [concrete]
// CHECK:STDOUT:   %.cba: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.c1e, %OrderedWith.facet.399 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.66a: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%A2, %OrderedWith.facet.399) [concrete]
// CHECK:STDOUT:   %.9ed: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.66a, %OrderedWith.facet.399 [concrete]
// CHECK:STDOUT:   %complete_type.8bb: <witness> = complete_type_witness %OrderedWith.type.691 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.167: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%B3, %OrderedWith.facet.be4) [concrete]
// CHECK:STDOUT:   %.6f0: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.167, %OrderedWith.facet.be4 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.d6d: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%B3, %OrderedWith.facet.be4) [concrete]
// CHECK:STDOUT:   %.0f7: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.d6d, %OrderedWith.facet.be4 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.2cb: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%B3, %OrderedWith.facet.be4) [concrete]
// CHECK:STDOUT:   %.d21: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.2cb, %OrderedWith.facet.be4 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.85c: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%B3, %OrderedWith.facet.be4) [concrete]
// CHECK:STDOUT:   %.bf5: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.85c, %OrderedWith.facet.be4 [concrete]
// CHECK:STDOUT:   %complete_type.cdd: <witness> = complete_type_witness %OrderedWith.type.a16 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type.050: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%A3, %OrderedWith.facet.de5) [concrete]
// CHECK:STDOUT:   %.ac8: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type.050, %OrderedWith.facet.de5 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type.569: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%A3, %OrderedWith.facet.de5) [concrete]
// CHECK:STDOUT:   %.ac2: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type.569, %OrderedWith.facet.de5 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.ab9: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%A3, %OrderedWith.facet.de5) [concrete]
// CHECK:STDOUT:   %.e8a: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.ab9, %OrderedWith.facet.de5 [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type.d1b: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%A3, %OrderedWith.facet.de5) [concrete]
// CHECK:STDOUT:   %.ab0: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.d1b, %OrderedWith.facet.de5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.a80: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc0 (constants.%assoc0.5bc118.1)]
// CHECK:STDOUT:   %Core.import_ref.455: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc1 (constants.%assoc1.cba7b5.1)]
// CHECK:STDOUT:   %Core.import_ref.7c0: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc2 (constants.%assoc2.840ec1.1)]
// CHECK:STDOUT:   %Core.import_ref.67584: @OrderedWith.WithSelf.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @OrderedWith.WithSelf.%assoc3 (constants.%assoc3.c39576.1)]
// CHECK:STDOUT:   %Core.Less: @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less.type (%OrderedWith.WithSelf.Less.type.af2662.1) = import_ref Core//prelude/operators/comparison, Less, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.Less (constants.%OrderedWith.WithSelf.Less.dc1c32.1)]
// CHECK:STDOUT:   %Core.LessOrEquivalent: @OrderedWith.WithSelf.%OrderedWith.WithSelf.LessOrEquivalent.type (%OrderedWith.WithSelf.LessOrEquivalent.type.f11395.1) = import_ref Core//prelude/operators/comparison, LessOrEquivalent, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.LessOrEquivalent (constants.%OrderedWith.WithSelf.LessOrEquivalent.f0de9a.1)]
// CHECK:STDOUT:   %Core.Greater: @OrderedWith.WithSelf.%OrderedWith.WithSelf.Greater.type (%OrderedWith.WithSelf.Greater.type.20c5fb.1) = import_ref Core//prelude/operators/comparison, Greater, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.Greater (constants.%OrderedWith.WithSelf.Greater.4397e4.1)]
// CHECK:STDOUT:   %Core.GreaterOrEquivalent: @OrderedWith.WithSelf.%OrderedWith.WithSelf.GreaterOrEquivalent.type (%OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.1) = import_ref Core//prelude/operators/comparison, GreaterOrEquivalent, loaded [symbolic = @OrderedWith.WithSelf.%OrderedWith.WithSelf.GreaterOrEquivalent (constants.%OrderedWith.WithSelf.GreaterOrEquivalent.c27204.1)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @OrderedWith.loc54(%U.loc54_17.2: type, %T.loc54_26.2: @OrderedWith.loc54.%OrderedWith.type.loc54_46.1 (%OrderedWith.type.e4079b.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc56: <witness> = require_complete_type %OrderedWith.type.loc54_46.1 [symbolic = %require_complete.loc56 (constants.%require_complete.b01)]
// CHECK:STDOUT:   %OrderedWith.assoc_type: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%U.loc54_17.1) [symbolic = %OrderedWith.assoc_type (constants.%OrderedWith.assoc_type.c15305.2)]
// CHECK:STDOUT:   %assoc0: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element0, imports.%Core.Less [symbolic = %assoc0 (constants.%assoc0.5bc118.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%U.loc54_17.1, %T.loc54_26.1) [symbolic = %OrderedWith.WithSelf.Less.type (constants.%OrderedWith.WithSelf.Less.type.af2662.3)]
// CHECK:STDOUT:   %.loc56_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type, %T.loc54_26.1 [symbolic = %.loc56_5.2 (constants.%.e53)]
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc54_26.1, @OrderedWith.1, @OrderedWith.1(%U.loc54_17.1) [symbolic = %OrderedWith.lookup_impl_witness (constants.%OrderedWith.lookup_impl_witness.a1d)]
// CHECK:STDOUT:   %impl.elem0.loc56_5.2: @OrderedWith.loc54.%.loc56_5.2 (%.e53) = impl_witness_access %OrderedWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc56_5.2 (constants.%impl.elem0.135)]
// CHECK:STDOUT:   %specific_impl_fn.loc56_5.2: <specific function> = specific_impl_function %impl.elem0.loc56_5.2, @OrderedWith.WithSelf.Less(%U.loc54_17.1, %T.loc54_26.1) [symbolic = %specific_impl_fn.loc56_5.2 (constants.%specific_impl_fn.ba6)]
// CHECK:STDOUT:   %assoc1: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element1, imports.%Core.LessOrEquivalent [symbolic = %assoc1 (constants.%assoc1.cba7b5.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%U.loc54_17.1, %T.loc54_26.1) [symbolic = %OrderedWith.WithSelf.LessOrEquivalent.type (constants.%OrderedWith.WithSelf.LessOrEquivalent.type.f11395.3)]
// CHECK:STDOUT:   %.loc57_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type, %T.loc54_26.1 [symbolic = %.loc57_5.2 (constants.%.10c)]
// CHECK:STDOUT:   %impl.elem1.loc57_5.2: @OrderedWith.loc54.%.loc57_5.2 (%.10c) = impl_witness_access %OrderedWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc57_5.2 (constants.%impl.elem1)]
// CHECK:STDOUT:   %specific_impl_fn.loc57_5.2: <specific function> = specific_impl_function %impl.elem1.loc57_5.2, @OrderedWith.WithSelf.LessOrEquivalent(%U.loc54_17.1, %T.loc54_26.1) [symbolic = %specific_impl_fn.loc57_5.2 (constants.%specific_impl_fn.039)]
// CHECK:STDOUT:   %assoc2: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element2, imports.%Core.Greater [symbolic = %assoc2 (constants.%assoc2.840ec1.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%U.loc54_17.1, %T.loc54_26.1) [symbolic = %OrderedWith.WithSelf.Greater.type (constants.%OrderedWith.WithSelf.Greater.type.20c5fb.3)]
// CHECK:STDOUT:   %.loc58_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type, %T.loc54_26.1 [symbolic = %.loc58_5.2 (constants.%.8be)]
// CHECK:STDOUT:   %impl.elem2.loc58_5.2: @OrderedWith.loc54.%.loc58_5.2 (%.8be) = impl_witness_access %OrderedWith.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc58_5.2 (constants.%impl.elem2)]
// CHECK:STDOUT:   %specific_impl_fn.loc58_5.2: <specific function> = specific_impl_function %impl.elem2.loc58_5.2, @OrderedWith.WithSelf.Greater(%U.loc54_17.1, %T.loc54_26.1) [symbolic = %specific_impl_fn.loc58_5.2 (constants.%specific_impl_fn.963)]
// CHECK:STDOUT:   %assoc3: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element3, imports.%Core.GreaterOrEquivalent [symbolic = %assoc3 (constants.%assoc3.c39576.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%U.loc54_17.1, %T.loc54_26.1) [symbolic = %OrderedWith.WithSelf.GreaterOrEquivalent.type (constants.%OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.3)]
// CHECK:STDOUT:   %.loc59_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type, %T.loc54_26.1 [symbolic = %.loc59_5.2 (constants.%.9b6)]
// CHECK:STDOUT:   %impl.elem3.loc59_5.2: @OrderedWith.loc54.%.loc59_5.2 (%.9b6) = impl_witness_access %OrderedWith.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc59_5.2 (constants.%impl.elem3)]
// CHECK:STDOUT:   %specific_impl_fn.loc59_5.2: <specific function> = specific_impl_function %impl.elem3.loc59_5.2, @OrderedWith.WithSelf.GreaterOrEquivalent(%U.loc54_17.1, %T.loc54_26.1) [symbolic = %specific_impl_fn.loc59_5.2 (constants.%specific_impl_fn.438)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @OrderedWith.loc54.%T.as_type.loc54_52.1 (%T.as_type), %y.param: @OrderedWith.loc54.%U.loc54_17.1 (%U)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref.loc56: @OrderedWith.loc54.%T.as_type.loc54_52.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc56: @OrderedWith.loc54.%U.loc54_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc56: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc54_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc56_5.1: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.a80, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc0 (constants.%assoc0.5bc118.2)]
// CHECK:STDOUT:     %Less.ref: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref Less, %.loc56_5.1 [symbolic = %assoc0 (constants.%assoc0.5bc118.2)]
// CHECK:STDOUT:     %impl.elem0.loc56_5.1: @OrderedWith.loc54.%.loc56_5.2 (%.e53) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element0 [symbolic = %impl.elem0.loc56_5.2 (constants.%impl.elem0.135)]
// CHECK:STDOUT:     %bound_method.loc56_5.1: <bound method> = bound_method %x.ref.loc56, %impl.elem0.loc56_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc56_5.1: <specific function> = specific_impl_function %impl.elem0.loc56_5.1, @OrderedWith.WithSelf.Less(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc56_5.2 (constants.%specific_impl_fn.ba6)]
// CHECK:STDOUT:     %bound_method.loc56_5.2: <bound method> = bound_method %x.ref.loc56, %specific_impl_fn.loc56_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.Less.call: init bool = call %bound_method.loc56_5.2(%x.ref.loc56, %y.ref.loc56)
// CHECK:STDOUT:     %x.ref.loc57: @OrderedWith.loc54.%T.as_type.loc54_52.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc57: @OrderedWith.loc54.%U.loc54_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc57: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc54_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc57_5.1: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.455, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc1 (constants.%assoc1.cba7b5.2)]
// CHECK:STDOUT:     %LessOrEquivalent.ref: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref LessOrEquivalent, %.loc57_5.1 [symbolic = %assoc1 (constants.%assoc1.cba7b5.2)]
// CHECK:STDOUT:     %impl.elem1.loc57_5.1: @OrderedWith.loc54.%.loc57_5.2 (%.10c) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element1 [symbolic = %impl.elem1.loc57_5.2 (constants.%impl.elem1)]
// CHECK:STDOUT:     %bound_method.loc57_5.1: <bound method> = bound_method %x.ref.loc57, %impl.elem1.loc57_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc57_5.1: <specific function> = specific_impl_function %impl.elem1.loc57_5.1, @OrderedWith.WithSelf.LessOrEquivalent(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc57_5.2 (constants.%specific_impl_fn.039)]
// CHECK:STDOUT:     %bound_method.loc57_5.2: <bound method> = bound_method %x.ref.loc57, %specific_impl_fn.loc57_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.LessOrEquivalent.call: init bool = call %bound_method.loc57_5.2(%x.ref.loc57, %y.ref.loc57)
// CHECK:STDOUT:     %x.ref.loc58: @OrderedWith.loc54.%T.as_type.loc54_52.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc58: @OrderedWith.loc54.%U.loc54_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc58: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc54_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc58_5.1: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.7c0, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc2 (constants.%assoc2.840ec1.2)]
// CHECK:STDOUT:     %Greater.ref: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref Greater, %.loc58_5.1 [symbolic = %assoc2 (constants.%assoc2.840ec1.2)]
// CHECK:STDOUT:     %impl.elem2.loc58_5.1: @OrderedWith.loc54.%.loc58_5.2 (%.8be) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element2 [symbolic = %impl.elem2.loc58_5.2 (constants.%impl.elem2)]
// CHECK:STDOUT:     %bound_method.loc58_5.1: <bound method> = bound_method %x.ref.loc58, %impl.elem2.loc58_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc58_5.1: <specific function> = specific_impl_function %impl.elem2.loc58_5.1, @OrderedWith.WithSelf.Greater(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc58_5.2 (constants.%specific_impl_fn.963)]
// CHECK:STDOUT:     %bound_method.loc58_5.2: <bound method> = bound_method %x.ref.loc58, %specific_impl_fn.loc58_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.Greater.call: init bool = call %bound_method.loc58_5.2(%x.ref.loc58, %y.ref.loc58)
// CHECK:STDOUT:     %x.ref.loc59: @OrderedWith.loc54.%T.as_type.loc54_52.1 (%T.as_type) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc59: @OrderedWith.loc54.%U.loc54_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc59: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc54_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc59_5.1: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.67584, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc3 (constants.%assoc3.c39576.2)]
// CHECK:STDOUT:     %GreaterOrEquivalent.ref: @OrderedWith.loc54.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref GreaterOrEquivalent, %.loc59_5.1 [symbolic = %assoc3 (constants.%assoc3.c39576.2)]
// CHECK:STDOUT:     %impl.elem3.loc59_5.1: @OrderedWith.loc54.%.loc59_5.2 (%.9b6) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element3 [symbolic = %impl.elem3.loc59_5.2 (constants.%impl.elem3)]
// CHECK:STDOUT:     %bound_method.loc59_5.1: <bound method> = bound_method %x.ref.loc59, %impl.elem3.loc59_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc59_5.1: <specific function> = specific_impl_function %impl.elem3.loc59_5.1, @OrderedWith.WithSelf.GreaterOrEquivalent(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc59_5.2 (constants.%specific_impl_fn.438)]
// CHECK:STDOUT:     %bound_method.loc59_5.2: <bound method> = bound_method %x.ref.loc59, %specific_impl_fn.loc59_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.GreaterOrEquivalent.call: init bool = call %bound_method.loc59_5.2(%x.ref.loc59, %y.ref.loc59)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc54(constants.%U, constants.%T.ead) {
// CHECK:STDOUT:   %U.patt.loc54_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc54_17.1 => constants.%U
// CHECK:STDOUT:   %OrderedWith.type.loc54_46.1 => constants.%OrderedWith.type.e4079b.2
// CHECK:STDOUT:   %pattern_type.loc54_26 => constants.%pattern_type.687
// CHECK:STDOUT:   %T.patt.loc54_26.2 => constants.%T.patt.f74
// CHECK:STDOUT:   %T.loc54_26.1 => constants.%T.ead
// CHECK:STDOUT:   %T.as_type.loc54_52.1 => constants.%T.as_type
// CHECK:STDOUT:   %pattern_type.loc54_50 => constants.%pattern_type.642f3f.2
// CHECK:STDOUT:   %x.param_patt.loc54_50.2 => constants.%x.param_patt.229
// CHECK:STDOUT:   %x.patt.loc54_50.2 => constants.%x.patt.f77
// CHECK:STDOUT:   %pattern_type.loc54_56 => constants.%pattern_type.e6836e.2
// CHECK:STDOUT:   %y.param_patt.loc54_56.2 => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt.loc54_56.2 => constants.%y.patt.86c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc54(constants.%B1, constants.%OrderedWith.facet.348) {
// CHECK:STDOUT:   %U.patt.loc54_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc54_17.1 => constants.%B1
// CHECK:STDOUT:   %OrderedWith.type.loc54_46.1 => constants.%OrderedWith.type.330
// CHECK:STDOUT:   %pattern_type.loc54_26 => constants.%pattern_type.4a5
// CHECK:STDOUT:   %T.patt.loc54_26.2 => constants.%T.patt.eaf
// CHECK:STDOUT:   %T.loc54_26.1 => constants.%OrderedWith.facet.348
// CHECK:STDOUT:   %T.as_type.loc54_52.1 => constants.%A1
// CHECK:STDOUT:   %pattern_type.loc54_50 => constants.%pattern_type.3b4
// CHECK:STDOUT:   %x.param_patt.loc54_50.2 => constants.%x.param_patt.c7f
// CHECK:STDOUT:   %x.patt.loc54_50.2 => constants.%x.patt.efd
// CHECK:STDOUT:   %pattern_type.loc54_56 => constants.%pattern_type.5b2
// CHECK:STDOUT:   %y.param_patt.loc54_56.2 => constants.%y.param_patt.9d7
// CHECK:STDOUT:   %y.patt.loc54_56.2 => constants.%y.patt.9fc
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc54_50 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc54_56 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc56 => constants.%complete_type.129
// CHECK:STDOUT:   %OrderedWith.assoc_type => constants.%OrderedWith.assoc_type.b71
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.209
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type => constants.%OrderedWith.WithSelf.Less.type.489
// CHECK:STDOUT:   %.loc56_5.2 => constants.%.d58
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness => constants.%custom_witness.5ba
// CHECK:STDOUT:   %impl.elem0.loc56_5.2 => constants.%A1.Less
// CHECK:STDOUT:   %specific_impl_fn.loc56_5.2 => constants.%A1.Less
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.6ce
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type => constants.%OrderedWith.WithSelf.LessOrEquivalent.type.b93
// CHECK:STDOUT:   %.loc57_5.2 => constants.%.a8c
// CHECK:STDOUT:   %impl.elem1.loc57_5.2 => constants.%A1.LessOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc57_5.2 => constants.%A1.LessOrEquivalent
// CHECK:STDOUT:   %assoc2 => constants.%assoc2.6a0
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type => constants.%OrderedWith.WithSelf.Greater.type.4f2
// CHECK:STDOUT:   %.loc58_5.2 => constants.%.b4c
// CHECK:STDOUT:   %impl.elem2.loc58_5.2 => constants.%A1.Greater
// CHECK:STDOUT:   %specific_impl_fn.loc58_5.2 => constants.%A1.Greater
// CHECK:STDOUT:   %assoc3 => constants.%assoc3.729
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type => constants.%OrderedWith.WithSelf.GreaterOrEquivalent.type.bd5
// CHECK:STDOUT:   %.loc59_5.2 => constants.%.15f
// CHECK:STDOUT:   %impl.elem3.loc59_5.2 => constants.%A1.GreaterOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc59_5.2 => constants.%A1.GreaterOrEquivalent
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc54(constants.%A1, constants.%OrderedWith.facet.fab) {
// CHECK:STDOUT:   %U.patt.loc54_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc54_17.1 => constants.%A1
// CHECK:STDOUT:   %OrderedWith.type.loc54_46.1 => constants.%OrderedWith.type.e1a
// CHECK:STDOUT:   %pattern_type.loc54_26 => constants.%pattern_type.840
// CHECK:STDOUT:   %T.patt.loc54_26.2 => constants.%T.patt.f9b
// CHECK:STDOUT:   %T.loc54_26.1 => constants.%OrderedWith.facet.fab
// CHECK:STDOUT:   %T.as_type.loc54_52.1 => constants.%B1
// CHECK:STDOUT:   %pattern_type.loc54_50 => constants.%pattern_type.5b2
// CHECK:STDOUT:   %x.param_patt.loc54_50.2 => constants.%x.param_patt.bff
// CHECK:STDOUT:   %x.patt.loc54_50.2 => constants.%x.patt.033
// CHECK:STDOUT:   %pattern_type.loc54_56 => constants.%pattern_type.3b4
// CHECK:STDOUT:   %y.param_patt.loc54_56.2 => constants.%y.param_patt.257
// CHECK:STDOUT:   %y.patt.loc54_56.2 => constants.%y.patt.ab9
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc54_50 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc54_56 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc56 => constants.%complete_type.570
// CHECK:STDOUT:   %OrderedWith.assoc_type => constants.%OrderedWith.assoc_type.808
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.385
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type => constants.%OrderedWith.WithSelf.Less.type.b6f
// CHECK:STDOUT:   %.loc56_5.2 => constants.%.2ac
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness => constants.%custom_witness.0f0
// CHECK:STDOUT:   %impl.elem0.loc56_5.2 => constants.%B1.Less
// CHECK:STDOUT:   %specific_impl_fn.loc56_5.2 => constants.%B1.Less
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.eb4
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type => constants.%OrderedWith.WithSelf.LessOrEquivalent.type.0f1
// CHECK:STDOUT:   %.loc57_5.2 => constants.%.cb9
// CHECK:STDOUT:   %impl.elem1.loc57_5.2 => constants.%B1.LessOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc57_5.2 => constants.%B1.LessOrEquivalent
// CHECK:STDOUT:   %assoc2 => constants.%assoc2.a3b
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type => constants.%OrderedWith.WithSelf.Greater.type.609
// CHECK:STDOUT:   %.loc58_5.2 => constants.%.ae8
// CHECK:STDOUT:   %impl.elem2.loc58_5.2 => constants.%B1.Greater
// CHECK:STDOUT:   %specific_impl_fn.loc58_5.2 => constants.%B1.Greater
// CHECK:STDOUT:   %assoc3 => constants.%assoc3.58e
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type => constants.%OrderedWith.WithSelf.GreaterOrEquivalent.type.bb9
// CHECK:STDOUT:   %.loc59_5.2 => constants.%.dda
// CHECK:STDOUT:   %impl.elem3.loc59_5.2 => constants.%B1.GreaterOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc59_5.2 => constants.%B1.GreaterOrEquivalent
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc54(constants.%A2, constants.%OrderedWith.facet.399) {
// CHECK:STDOUT:   %U.patt.loc54_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc54_17.1 => constants.%A2
// CHECK:STDOUT:   %OrderedWith.type.loc54_46.1 => constants.%OrderedWith.type.f7a
// CHECK:STDOUT:   %pattern_type.loc54_26 => constants.%pattern_type.2d1
// CHECK:STDOUT:   %T.patt.loc54_26.2 => constants.%T.patt.fe3
// CHECK:STDOUT:   %T.loc54_26.1 => constants.%OrderedWith.facet.399
// CHECK:STDOUT:   %T.as_type.loc54_52.1 => constants.%B2
// CHECK:STDOUT:   %pattern_type.loc54_50 => constants.%pattern_type.d1e
// CHECK:STDOUT:   %x.param_patt.loc54_50.2 => constants.%x.param_patt.0e6
// CHECK:STDOUT:   %x.patt.loc54_50.2 => constants.%x.patt.d0b
// CHECK:STDOUT:   %pattern_type.loc54_56 => constants.%pattern_type.9f0
// CHECK:STDOUT:   %y.param_patt.loc54_56.2 => constants.%y.param_patt.a4f
// CHECK:STDOUT:   %y.patt.loc54_56.2 => constants.%y.patt.a96
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc54_50 => constants.%complete_type.d4708f.4
// CHECK:STDOUT:   %require_complete.loc54_56 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc56 => constants.%complete_type.638
// CHECK:STDOUT:   %OrderedWith.assoc_type => constants.%OrderedWith.assoc_type.e02
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.dcf
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type => constants.%OrderedWith.WithSelf.Less.type.3da
// CHECK:STDOUT:   %.loc56_5.2 => constants.%.5ff
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness => constants.%custom_witness.9dc
// CHECK:STDOUT:   %impl.elem0.loc56_5.2 => constants.%B2.Less
// CHECK:STDOUT:   %specific_impl_fn.loc56_5.2 => constants.%B2.Less
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.33c
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type => constants.%OrderedWith.WithSelf.LessOrEquivalent.type.28e
// CHECK:STDOUT:   %.loc57_5.2 => constants.%.cd6
// CHECK:STDOUT:   %impl.elem1.loc57_5.2 => constants.%B2.LessOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc57_5.2 => constants.%B2.LessOrEquivalent
// CHECK:STDOUT:   %assoc2 => constants.%assoc2.5f1
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type => constants.%OrderedWith.WithSelf.Greater.type.c1e
// CHECK:STDOUT:   %.loc58_5.2 => constants.%.cba
// CHECK:STDOUT:   %impl.elem2.loc58_5.2 => constants.%B2.Greater
// CHECK:STDOUT:   %specific_impl_fn.loc58_5.2 => constants.%B2.Greater
// CHECK:STDOUT:   %assoc3 => constants.%assoc3.eee
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type => constants.%OrderedWith.WithSelf.GreaterOrEquivalent.type.66a
// CHECK:STDOUT:   %.loc59_5.2 => constants.%.9ed
// CHECK:STDOUT:   %impl.elem3.loc59_5.2 => constants.%B2.GreaterOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc59_5.2 => constants.%B2.GreaterOrEquivalent
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc54(constants.%B3, constants.%OrderedWith.facet.be4) {
// CHECK:STDOUT:   %U.patt.loc54_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc54_17.1 => constants.%B3
// CHECK:STDOUT:   %OrderedWith.type.loc54_46.1 => constants.%OrderedWith.type.691
// CHECK:STDOUT:   %pattern_type.loc54_26 => constants.%pattern_type.aca
// CHECK:STDOUT:   %T.patt.loc54_26.2 => constants.%T.patt.e43
// CHECK:STDOUT:   %T.loc54_26.1 => constants.%OrderedWith.facet.be4
// CHECK:STDOUT:   %T.as_type.loc54_52.1 => constants.%A3
// CHECK:STDOUT:   %pattern_type.loc54_50 => constants.%pattern_type.7fe
// CHECK:STDOUT:   %x.param_patt.loc54_50.2 => constants.%x.param_patt.429
// CHECK:STDOUT:   %x.patt.loc54_50.2 => constants.%x.patt.39e
// CHECK:STDOUT:   %pattern_type.loc54_56 => constants.%pattern_type.2dd
// CHECK:STDOUT:   %y.param_patt.loc54_56.2 => constants.%y.param_patt.b51
// CHECK:STDOUT:   %y.patt.loc54_56.2 => constants.%y.patt.e2b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc54_50 => constants.%complete_type.d4708f.5
// CHECK:STDOUT:   %require_complete.loc54_56 => constants.%complete_type.d4708f.6
// CHECK:STDOUT:   %require_complete.loc56 => constants.%complete_type.8bb
// CHECK:STDOUT:   %OrderedWith.assoc_type => constants.%OrderedWith.assoc_type.655
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.955
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type => constants.%OrderedWith.WithSelf.Less.type.167
// CHECK:STDOUT:   %.loc56_5.2 => constants.%.6f0
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness => constants.%custom_witness.1ea
// CHECK:STDOUT:   %impl.elem0.loc56_5.2 => constants.%A3.Less
// CHECK:STDOUT:   %specific_impl_fn.loc56_5.2 => constants.%A3.Less
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.d23
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type => constants.%OrderedWith.WithSelf.LessOrEquivalent.type.d6d
// CHECK:STDOUT:   %.loc57_5.2 => constants.%.0f7
// CHECK:STDOUT:   %impl.elem1.loc57_5.2 => constants.%LessOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc57_5.2 => constants.%LessOrEquivalent
// CHECK:STDOUT:   %assoc2 => constants.%assoc2.cee
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type => constants.%OrderedWith.WithSelf.Greater.type.2cb
// CHECK:STDOUT:   %.loc58_5.2 => constants.%.d21
// CHECK:STDOUT:   %impl.elem2.loc58_5.2 => constants.%A3.Greater
// CHECK:STDOUT:   %specific_impl_fn.loc58_5.2 => constants.%A3.Greater
// CHECK:STDOUT:   %assoc3 => constants.%assoc3.7f6
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type => constants.%OrderedWith.WithSelf.GreaterOrEquivalent.type.85c
// CHECK:STDOUT:   %.loc59_5.2 => constants.%.bf5
// CHECK:STDOUT:   %impl.elem3.loc59_5.2 => constants.%GreaterOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc59_5.2 => constants.%GreaterOrEquivalent
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc54(constants.%A3, constants.%OrderedWith.facet.de5) {
// CHECK:STDOUT:   %U.patt.loc54_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc54_17.1 => constants.%A3
// CHECK:STDOUT:   %OrderedWith.type.loc54_46.1 => constants.%OrderedWith.type.a16
// CHECK:STDOUT:   %pattern_type.loc54_26 => constants.%pattern_type.e7b
// CHECK:STDOUT:   %T.patt.loc54_26.2 => constants.%T.patt.185
// CHECK:STDOUT:   %T.loc54_26.1 => constants.%OrderedWith.facet.de5
// CHECK:STDOUT:   %T.as_type.loc54_52.1 => constants.%B3
// CHECK:STDOUT:   %pattern_type.loc54_50 => constants.%pattern_type.2dd
// CHECK:STDOUT:   %x.param_patt.loc54_50.2 => constants.%x.param_patt.074
// CHECK:STDOUT:   %x.patt.loc54_50.2 => constants.%x.patt.9ae
// CHECK:STDOUT:   %pattern_type.loc54_56 => constants.%pattern_type.7fe
// CHECK:STDOUT:   %y.param_patt.loc54_56.2 => constants.%y.param_patt.d86
// CHECK:STDOUT:   %y.patt.loc54_56.2 => constants.%y.patt.426
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc54_50 => constants.%complete_type.d4708f.6
// CHECK:STDOUT:   %require_complete.loc54_56 => constants.%complete_type.d4708f.5
// CHECK:STDOUT:   %require_complete.loc56 => constants.%complete_type.cdd
// CHECK:STDOUT:   %OrderedWith.assoc_type => constants.%OrderedWith.assoc_type.4ba
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.5cc
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type => constants.%OrderedWith.WithSelf.Less.type.050
// CHECK:STDOUT:   %.loc56_5.2 => constants.%.ac8
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness => constants.%custom_witness.cf6
// CHECK:STDOUT:   %impl.elem0.loc56_5.2 => constants.%Less
// CHECK:STDOUT:   %specific_impl_fn.loc56_5.2 => constants.%Less
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.2b6
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type => constants.%OrderedWith.WithSelf.LessOrEquivalent.type.569
// CHECK:STDOUT:   %.loc57_5.2 => constants.%.ac2
// CHECK:STDOUT:   %impl.elem1.loc57_5.2 => constants.%B3.LessOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc57_5.2 => constants.%B3.LessOrEquivalent
// CHECK:STDOUT:   %assoc2 => constants.%assoc2.29d
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type => constants.%OrderedWith.WithSelf.Greater.type.ab9
// CHECK:STDOUT:   %.loc58_5.2 => constants.%.e8a
// CHECK:STDOUT:   %impl.elem2.loc58_5.2 => constants.%Greater
// CHECK:STDOUT:   %specific_impl_fn.loc58_5.2 => constants.%Greater
// CHECK:STDOUT:   %assoc3 => constants.%assoc3.503
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type => constants.%OrderedWith.WithSelf.GreaterOrEquivalent.type.d1b
// CHECK:STDOUT:   %.loc59_5.2 => constants.%.ab0
// CHECK:STDOUT:   %impl.elem3.loc59_5.2 => constants.%B3.GreaterOrEquivalent
// CHECK:STDOUT:   %specific_impl_fn.loc59_5.2 => constants.%B3.GreaterOrEquivalent
// CHECK:STDOUT: }
// CHECK:STDOUT:
