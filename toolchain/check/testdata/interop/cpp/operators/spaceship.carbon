// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/spaceship.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/spaceship.carbon

// --- compare.h

namespace std {
  class partial_ordering {
  public:
    static const partial_ordering less;
    static const partial_ordering equivalent;
    static const partial_ordering greater;
    static const partial_ordering unordered;

    friend constexpr bool operator==(partial_ordering v, int) noexcept;
    friend constexpr bool operator==(partial_ordering v, partial_ordering w) noexcept = default;
    friend constexpr bool operator<(partial_ordering v, int) noexcept;
    friend constexpr bool operator>(partial_ordering v, int) noexcept;
    friend constexpr bool operator<=(partial_ordering v, int) noexcept;
    friend constexpr bool operator>=(partial_ordering v, int) noexcept;
    friend constexpr bool operator<(int, partial_ordering v) noexcept;
    friend constexpr bool operator>(int, partial_ordering v) noexcept;
    friend constexpr bool operator<=(int, partial_ordering v) noexcept;
    friend constexpr bool operator>=(int, partial_ordering v) noexcept;
    friend constexpr partial_ordering operator<=>(partial_ordering v, int) noexcept;
    friend constexpr partial_ordering operator<=>(int, partial_ordering v) noexcept;
  private:
    int value_;
    constexpr explicit partial_ordering(int x) noexcept : value_(x) {}
  };
  constexpr auto partial_ordering::less = partial_ordering(-1);
  constexpr auto partial_ordering::equivalent = partial_ordering(0);
  constexpr auto partial_ordering::greater = partial_ordering(1);
  constexpr auto partial_ordering::unordered = partial_ordering(2);

  class weak_ordering {
  public:
    static const weak_ordering less;
    static const weak_ordering equivalent;
    static const weak_ordering greater;

    friend constexpr bool operator==(weak_ordering v, int) noexcept;
    friend constexpr bool operator==(weak_ordering v, weak_ordering w) noexcept = default;
    friend constexpr bool operator<(weak_ordering v, int) noexcept;
    friend constexpr bool operator>(weak_ordering v, int) noexcept;
    friend constexpr bool operator<=(weak_ordering v, int) noexcept;
    friend constexpr bool operator>=(weak_ordering v, int) noexcept;
    friend constexpr bool operator<(int, weak_ordering v) noexcept;
    friend constexpr bool operator>(int, weak_ordering v) noexcept;
    friend constexpr bool operator<=(int, weak_ordering v) noexcept;
    friend constexpr bool operator>=(int, weak_ordering v) noexcept;
    friend constexpr weak_ordering operator<=>(weak_ordering v, int) noexcept;
    friend constexpr weak_ordering operator<=>(int, weak_ordering v) noexcept;
  private:
    int value_;
    constexpr explicit weak_ordering(int x) noexcept : value_(x) {}
  };
  constexpr auto weak_ordering::less = weak_ordering(-1);
  constexpr auto weak_ordering::equivalent = weak_ordering(0);
  constexpr auto weak_ordering::greater = weak_ordering(1);

  class strong_ordering {
  public:
    static const strong_ordering less;
    static const strong_ordering equal;
    static const strong_ordering equivalent;
    static const strong_ordering greater;

    friend constexpr bool operator==(strong_ordering v, int) noexcept;
    friend constexpr bool operator==(strong_ordering v, strong_ordering w) noexcept = default;
    friend constexpr bool operator<(strong_ordering v, int) noexcept;
    friend constexpr bool operator>(strong_ordering v, int) noexcept;
    friend constexpr bool operator<=(strong_ordering v, int) noexcept;
    friend constexpr bool operator>=(strong_ordering v, int) noexcept;
    friend constexpr bool operator<(int, strong_ordering v) noexcept;
    friend constexpr bool operator>(int, strong_ordering v) noexcept;
    friend constexpr bool operator<=(int, strong_ordering v) noexcept;
    friend constexpr bool operator>=(int, strong_ordering v) noexcept;
    friend constexpr strong_ordering operator<=>(strong_ordering v, int) noexcept;
    friend constexpr strong_ordering operator<=>(int, strong_ordering v) noexcept;
  private:
    int value_;
    constexpr explicit strong_ordering(int x) noexcept : value_(x) {}
  };
  constexpr auto strong_ordering::less = strong_ordering(-1);
  constexpr auto strong_ordering::equal = strong_ordering(0);
  constexpr auto strong_ordering::equivalent = strong_ordering(0);
  constexpr auto strong_ordering::greater = strong_ordering(1);
} // namespace std

// --- three_way_comparable_types.h

#include "compare.h"

struct DefaultSpaceshipOnly {
public:
  auto operator<=>(const DefaultSpaceshipOnly&) const = default;
};

struct ReturnsStrongOrdering {
  auto operator<=>(ReturnsStrongOrdering) const -> std::strong_ordering;
};

struct ReturnsWeakOrdering {
  auto operator<=>(ReturnsWeakOrdering) const -> std::weak_ordering;
};

struct ReturnsPartialOrdering {
  auto operator<=>(ReturnsPartialOrdering) const -> std::partial_ordering;
};

struct CrossTypeRhs;
struct CrossTypeLhs {
  auto operator<=>(CrossTypeRhs) const -> std::strong_ordering;
};
struct CrossTypeRhs {
  auto operator<=>(CrossTypeLhs) const -> std::strong_ordering;
};

// --- fail_todo_spaceship_rewrites.carbon

import Cpp library "three_way_comparable_types.h";

fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  //@dump-sem-ir-begin
  x == y;
  x != y;
  //@dump-sem-ir-end
}

fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  //@dump-sem-ir-begin
  x < y;
  x <= y;
  x > y;
  x >= y;
  //@dump-sem-ir-end
}

fn Test(default_spaceship_only: Cpp.DefaultSpaceshipOnly,
        returns_strong_ordering: Cpp.ReturnsStrongOrdering,
        returns_weak_ordering: Cpp.ReturnsWeakOrdering,
        returns_partial_ordering: Cpp.ReturnsPartialOrdering,
        cross_type_lhs: Cpp.CrossTypeLhs,
        cross_type_rhs: Cpp.CrossTypeRhs) {
  // CHECK:STDERR:        ╭─┤ fail_todo_spaceship_rewrites.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EqWith(default_spaceship_only, default_spaceship_only);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·      ┃        `Rewriting operator!= using operator== is not supported`
  // CHECK:STDERR:        ·      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(default_spaceship_only, default_spaceship_only);

  // CHECK:STDERR:        ╭─┤ fail_todo_spaceship_rewrites.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   OrderedWith(default_spaceship_only, default_spaceship_only);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·      ┃        `Rewriting operator< using operator<=> is not supported`
  // CHECK:STDERR:        ·      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  OrderedWith(default_spaceship_only, default_spaceship_only);
  // CHECK:STDERR:        ╭─┤ fail_todo_spaceship_rewrites.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   OrderedWith(returns_strong_ordering, returns_strong_ordering);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·      ┃        `Rewriting operator< using operator<=> is not supported`
  // CHECK:STDERR:        ·      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  OrderedWith(returns_strong_ordering, returns_strong_ordering);
  // CHECK:STDERR:        ╭─┤ fail_todo_spaceship_rewrites.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   OrderedWith(returns_partial_ordering, returns_partial_ordering);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·      ┃        `Rewriting operator< using operator<=> is not supported`
  // CHECK:STDERR:        ·      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  OrderedWith(returns_partial_ordering, returns_partial_ordering);
  // CHECK:STDERR:        ╭─┤ fail_todo_spaceship_rewrites.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   OrderedWith(cross_type_lhs, cross_type_rhs);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·      ┃        `Rewriting operator< using operator<=> is not supported`
  // CHECK:STDERR:        ·      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  OrderedWith(cross_type_lhs, cross_type_rhs);
  // CHECK:STDERR:        ╭─┤ fail_todo_spaceship_rewrites.carbon:[[@LINE+20]]:3
  // CHECK:STDERR:        │ fn OrderedWith[U: type, T: Core.OrderedWith(U)](x: T, y: U) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   OrderedWith(cross_type_rhs, cross_type_lhs);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·      ┃        `Rewriting operator< using operator<=> is not supported`
  // CHECK:STDERR:        ·      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_spaceship_rewrites.carbon:[[@LINE-88]]:9
  // CHECK:STDERR: ->     │         returns_weak_ordering: Cpp.ReturnsWeakOrdering,
  // CHECK:STDERR:        ·         ━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                             ┗━━┫ warning: binding `returns_weak_ordering` unused
  // CHECK:STDERR:        ·                                ┃          [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  OrderedWith(cross_type_rhs, cross_type_lhs);
}

// --- fail_never_valid.carbon
// CHECK:STDERR: fail_never_valid.carbon: error: `Main//default` previously provided by `fail_todo_spaceship_rewrites.carbon` [DuplicateMainApi]
// CHECK:STDERR:

import Cpp library "three_way_comparable_types.h";

fn EqWith[U: type, T: Core.EqWith(U)](unused x: T, unused y: U) {}

fn Test(returns_strong_ordering: Cpp.ReturnsStrongOrdering) {
  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn EqWith[U: type, T: Core.EqWith(U)](unused x: T, unused y: U) {}
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EqWith(returns_strong_ordering, returns_strong_ordering);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.ReturnsStrongOrdering` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.EqWith(Cpp.ReturnsStrongOrdering)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EqWith(returns_strong_ordering, returns_strong_ordering);
}

// CHECK:STDOUT: --- fail_todo_spaceship_rewrites.carbon = $fail_todo_spaceship_rewrites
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
// CHECK:STDOUT:   %T.as_type.00e: type = facet_access_type %T.cc6 [symbolic]
// CHECK:STDOUT:   %pattern_type.448d0a.2: type = pattern_type %T.as_type.00e [symbolic]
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
// CHECK:STDOUT:   %T.as_type.1ba: type = facet_access_type %T.ead [symbolic]
// CHECK:STDOUT:   %pattern_type.642f3f.2: type = pattern_type %T.as_type.1ba [symbolic]
// CHECK:STDOUT:   %x.param_patt.229: %pattern_type.642f3f.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.f77: %pattern_type.642f3f.2 = wrapper_binding_pattern x, %x.param_patt.229 [symbolic]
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
// CHECK:STDOUT:   %impl.elem1.66e: %.10c = impl_witness_access %OrderedWith.lookup_impl_witness.a1d, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.039: <specific function> = specific_impl_function %impl.elem1.66e, @OrderedWith.WithSelf.LessOrEquivalent(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %.8be: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.20c5fb.3, %T.ead [symbolic]
// CHECK:STDOUT:   %impl.elem2: %.8be = impl_witness_access %OrderedWith.lookup_impl_witness.a1d, element2 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.963: <specific function> = specific_impl_function %impl.elem2, @OrderedWith.WithSelf.Greater(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %.9b6: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.3, %T.ead [symbolic]
// CHECK:STDOUT:   %impl.elem3: %.9b6 = impl_witness_access %OrderedWith.lookup_impl_witness.a1d, element3 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.438: <specific function> = specific_impl_function %impl.elem3, @OrderedWith.WithSelf.GreaterOrEquivalent(%U, %T.ead) [symbolic]
// CHECK:STDOUT:   %DefaultSpaceshipOnly: type = class_type @DefaultSpaceshipOnly [concrete]
// CHECK:STDOUT:   %pattern_type.80f: type = pattern_type %DefaultSpaceshipOnly [concrete]
// CHECK:STDOUT:   %ReturnsStrongOrdering: type = class_type @ReturnsStrongOrdering [concrete]
// CHECK:STDOUT:   %pattern_type.37f: type = pattern_type %ReturnsStrongOrdering [concrete]
// CHECK:STDOUT:   %ReturnsPartialOrdering: type = class_type @ReturnsPartialOrdering [concrete]
// CHECK:STDOUT:   %pattern_type.9ae: type = pattern_type %ReturnsPartialOrdering [concrete]
// CHECK:STDOUT:   %CrossTypeLhs: type = class_type @CrossTypeLhs [concrete]
// CHECK:STDOUT:   %pattern_type.eb5: type = pattern_type %CrossTypeLhs [concrete]
// CHECK:STDOUT:   %CrossTypeRhs: type = class_type @CrossTypeRhs [concrete]
// CHECK:STDOUT:   %pattern_type.aac: type = pattern_type %CrossTypeRhs [concrete]
// CHECK:STDOUT:   %EqWith.type.c67: type = facet_type <@EqWith.1, @EqWith.1(%DefaultSpaceshipOnly)> [concrete]
// CHECK:STDOUT:   %pattern_type.0e4: type = pattern_type %EqWith.type.c67 [concrete]
// CHECK:STDOUT:   %T.patt.77c: %pattern_type.0e4 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %y.param_patt.62b: %pattern_type.80f = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.80c: %pattern_type.80f = wrapper_binding_pattern y, %y.param_patt.62b [concrete]
// CHECK:STDOUT:   %OrderedWith.type.9f0: type = facet_type <@OrderedWith.1, @OrderedWith.1(%DefaultSpaceshipOnly)> [concrete]
// CHECK:STDOUT:   %pattern_type.41c: type = pattern_type %OrderedWith.type.9f0 [concrete]
// CHECK:STDOUT:   %T.patt.248: %pattern_type.41c = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %OrderedWith.type.8f4: type = facet_type <@OrderedWith.1, @OrderedWith.1(%ReturnsStrongOrdering)> [concrete]
// CHECK:STDOUT:   %pattern_type.37a: type = pattern_type %OrderedWith.type.8f4 [concrete]
// CHECK:STDOUT:   %T.patt.09b: %pattern_type.37a = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %y.param_patt.794: %pattern_type.37f = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.d59: %pattern_type.37f = wrapper_binding_pattern y, %y.param_patt.794 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.b9f: type = facet_type <@OrderedWith.1, @OrderedWith.1(%ReturnsPartialOrdering)> [concrete]
// CHECK:STDOUT:   %pattern_type.ffe: type = pattern_type %OrderedWith.type.b9f [concrete]
// CHECK:STDOUT:   %T.patt.7ec: %pattern_type.ffe = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %y.param_patt.301: %pattern_type.9ae = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.f84: %pattern_type.9ae = wrapper_binding_pattern y, %y.param_patt.301 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.f8f: type = facet_type <@OrderedWith.1, @OrderedWith.1(%CrossTypeRhs)> [concrete]
// CHECK:STDOUT:   %pattern_type.418: type = pattern_type %OrderedWith.type.f8f [concrete]
// CHECK:STDOUT:   %T.patt.4c0: %pattern_type.418 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %y.param_patt.da2: %pattern_type.aac = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.b85: %pattern_type.aac = wrapper_binding_pattern y, %y.param_patt.da2 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.e5d: type = facet_type <@OrderedWith.1, @OrderedWith.1(%CrossTypeLhs)> [concrete]
// CHECK:STDOUT:   %pattern_type.99f: type = pattern_type %OrderedWith.type.e5d [concrete]
// CHECK:STDOUT:   %T.patt.0e7: %pattern_type.99f = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %y.param_patt.65d: %pattern_type.eb5 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.80b: %pattern_type.eb5 = wrapper_binding_pattern y, %y.param_patt.65d [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.266: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc0 (constants.%assoc0.9467a3.1)]
// CHECK:STDOUT:   %Core.import_ref.8697: @EqWith.WithSelf.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.1) = import_ref Core//prelude/operators/comparison, loc{{\d+_\d+}}, loaded [symbolic = @EqWith.WithSelf.%assoc1 (constants.%assoc1.89277e.1)]
// CHECK:STDOUT:   %Core.Equal: @EqWith.WithSelf.%EqWith.WithSelf.Equal.type (%EqWith.WithSelf.Equal.type.ccbc02.1) = import_ref Core//prelude/operators/comparison, Equal, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.Equal (constants.%EqWith.WithSelf.Equal.972ca2.1)]
// CHECK:STDOUT:   %Core.NotEqual: @EqWith.WithSelf.%EqWith.WithSelf.NotEqual.type (%EqWith.WithSelf.NotEqual.type.a5cf9e.1) = import_ref Core//prelude/operators/comparison, NotEqual, loaded [symbolic = @EqWith.WithSelf.%EqWith.WithSelf.NotEqual (constants.%EqWith.WithSelf.NotEqual.a81e2f.1)]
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
// CHECK:STDOUT: generic fn @EqWith.loc4(%U.loc4_12.2: type, %T.loc4_21.2: @EqWith.loc4.%EqWith.type.loc4_36.1 (%EqWith.type.189b78.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc6: <witness> = require_complete_type %EqWith.type.loc4_36.1 [symbolic = %require_complete.loc6 (constants.%require_complete.4e0263.2)]
// CHECK:STDOUT:   %EqWith.assoc_type: type = assoc_entity_type @EqWith.1, @EqWith.1(%U.loc4_12.1) [symbolic = %EqWith.assoc_type (constants.%EqWith.assoc_type.7bdd18.2)]
// CHECK:STDOUT:   %assoc0: @EqWith.loc4.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = assoc_entity element0, imports.%Core.Equal [symbolic = %assoc0 (constants.%assoc0.9467a3.2)]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%U.loc4_12.1, %T.loc4_21.1) [symbolic = %EqWith.WithSelf.Equal.type (constants.%EqWith.WithSelf.Equal.type.ccbc02.3)]
// CHECK:STDOUT:   %.loc6_5.2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type, %T.loc4_21.1 [symbolic = %.loc6_5.2 (constants.%.6b1d90.2)]
// CHECK:STDOUT:   %EqWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc4_21.1, @EqWith.1, @EqWith.1(%U.loc4_12.1) [symbolic = %EqWith.lookup_impl_witness (constants.%EqWith.lookup_impl_witness.89aa46.2)]
// CHECK:STDOUT:   %impl.elem0.loc6_5.2: @EqWith.loc4.%.loc6_5.2 (%.6b1d90.2) = impl_witness_access %EqWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc6_5.2 (constants.%impl.elem0.d91d1e.2)]
// CHECK:STDOUT:   %specific_impl_fn.loc6_5.2: <specific function> = specific_impl_function %impl.elem0.loc6_5.2, @EqWith.WithSelf.Equal(%U.loc4_12.1, %T.loc4_21.1) [symbolic = %specific_impl_fn.loc6_5.2 (constants.%specific_impl_fn.9a7512.2)]
// CHECK:STDOUT:   %assoc1: @EqWith.loc4.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = assoc_entity element1, imports.%Core.NotEqual [symbolic = %assoc1 (constants.%assoc1.89277e.2)]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(%U.loc4_12.1, %T.loc4_21.1) [symbolic = %EqWith.WithSelf.NotEqual.type (constants.%EqWith.WithSelf.NotEqual.type.a5cf9e.3)]
// CHECK:STDOUT:   %.loc7_5.2: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type, %T.loc4_21.1 [symbolic = %.loc7_5.2 (constants.%.e46)]
// CHECK:STDOUT:   %impl.elem1.loc7_5.2: @EqWith.loc4.%.loc7_5.2 (%.e46) = impl_witness_access %EqWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc7_5.2 (constants.%impl.elem1.a1a)]
// CHECK:STDOUT:   %specific_impl_fn.loc7_5.2: <specific function> = specific_impl_function %impl.elem1.loc7_5.2, @EqWith.WithSelf.NotEqual(%U.loc4_12.1, %T.loc4_21.1) [symbolic = %specific_impl_fn.loc7_5.2 (constants.%specific_impl_fn.316)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @EqWith.loc4.%T.as_type.loc4_42.1 (%T.as_type.00e), %y.param: @EqWith.loc4.%U.loc4_12.1 (%U)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref.loc6: @EqWith.loc4.%T.as_type.loc4_42.1 (%T.as_type.00e) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc6: @EqWith.loc4.%U.loc4_12.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %EqWith.type.loc6: type = facet_type <@EqWith.1, @EqWith.1(constants.%U)> [symbolic = %EqWith.type.loc4_36.1 (constants.%EqWith.type.189b78.2)]
// CHECK:STDOUT:     %.loc6_5.1: @EqWith.loc4.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = specific_constant imports.%Core.import_ref.266, @EqWith.WithSelf(constants.%U, constants.%Self.cc69f1.1) [symbolic = %assoc0 (constants.%assoc0.9467a3.2)]
// CHECK:STDOUT:     %Equal.ref: @EqWith.loc4.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = name_ref Equal, %.loc6_5.1 [symbolic = %assoc0 (constants.%assoc0.9467a3.2)]
// CHECK:STDOUT:     %impl.elem0.loc6_5.1: @EqWith.loc4.%.loc6_5.2 (%.6b1d90.2) = impl_witness_access constants.%EqWith.lookup_impl_witness.89aa46.2, element0 [symbolic = %impl.elem0.loc6_5.2 (constants.%impl.elem0.d91d1e.2)]
// CHECK:STDOUT:     %bound_method.loc6_5.1: <bound method> = bound_method %x.ref.loc6, %impl.elem0.loc6_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc6_5.1: <specific function> = specific_impl_function %impl.elem0.loc6_5.1, @EqWith.WithSelf.Equal(constants.%U, constants.%T.cc6) [symbolic = %specific_impl_fn.loc6_5.2 (constants.%specific_impl_fn.9a7512.2)]
// CHECK:STDOUT:     %bound_method.loc6_5.2: <bound method> = bound_method %x.ref.loc6, %specific_impl_fn.loc6_5.1
// CHECK:STDOUT:     %EqWith.WithSelf.Equal.call: init bool = call %bound_method.loc6_5.2(%x.ref.loc6, %y.ref.loc6)
// CHECK:STDOUT:     %x.ref.loc7: @EqWith.loc4.%T.as_type.loc4_42.1 (%T.as_type.00e) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc7: @EqWith.loc4.%U.loc4_12.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %EqWith.type.loc7: type = facet_type <@EqWith.1, @EqWith.1(constants.%U)> [symbolic = %EqWith.type.loc4_36.1 (constants.%EqWith.type.189b78.2)]
// CHECK:STDOUT:     %.loc7_5.1: @EqWith.loc4.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = specific_constant imports.%Core.import_ref.8697, @EqWith.WithSelf(constants.%U, constants.%Self.cc69f1.1) [symbolic = %assoc1 (constants.%assoc1.89277e.2)]
// CHECK:STDOUT:     %NotEqual.ref: @EqWith.loc4.%EqWith.assoc_type (%EqWith.assoc_type.7bdd18.2) = name_ref NotEqual, %.loc7_5.1 [symbolic = %assoc1 (constants.%assoc1.89277e.2)]
// CHECK:STDOUT:     %impl.elem1.loc7_5.1: @EqWith.loc4.%.loc7_5.2 (%.e46) = impl_witness_access constants.%EqWith.lookup_impl_witness.89aa46.2, element1 [symbolic = %impl.elem1.loc7_5.2 (constants.%impl.elem1.a1a)]
// CHECK:STDOUT:     %bound_method.loc7_5.1: <bound method> = bound_method %x.ref.loc7, %impl.elem1.loc7_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc7_5.1: <specific function> = specific_impl_function %impl.elem1.loc7_5.1, @EqWith.WithSelf.NotEqual(constants.%U, constants.%T.cc6) [symbolic = %specific_impl_fn.loc7_5.2 (constants.%specific_impl_fn.316)]
// CHECK:STDOUT:     %bound_method.loc7_5.2: <bound method> = bound_method %x.ref.loc7, %specific_impl_fn.loc7_5.1
// CHECK:STDOUT:     %EqWith.WithSelf.NotEqual.call: init bool = call %bound_method.loc7_5.2(%x.ref.loc7, %y.ref.loc7)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @OrderedWith.loc11(%U.loc11_17.2: type, %T.loc11_26.2: @OrderedWith.loc11.%OrderedWith.type.loc11_46.1 (%OrderedWith.type.e4079b.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc13: <witness> = require_complete_type %OrderedWith.type.loc11_46.1 [symbolic = %require_complete.loc13 (constants.%require_complete.b01)]
// CHECK:STDOUT:   %OrderedWith.assoc_type: type = assoc_entity_type @OrderedWith.1, @OrderedWith.1(%U.loc11_17.1) [symbolic = %OrderedWith.assoc_type (constants.%OrderedWith.assoc_type.c15305.2)]
// CHECK:STDOUT:   %assoc0: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element0, imports.%Core.Less [symbolic = %assoc0 (constants.%assoc0.5bc118.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Less.type: type = fn_type @OrderedWith.WithSelf.Less, @OrderedWith.WithSelf(%U.loc11_17.1, %T.loc11_26.1) [symbolic = %OrderedWith.WithSelf.Less.type (constants.%OrderedWith.WithSelf.Less.type.af2662.3)]
// CHECK:STDOUT:   %.loc13_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.Less.type, %T.loc11_26.1 [symbolic = %.loc13_5.2 (constants.%.e53)]
// CHECK:STDOUT:   %OrderedWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc11_26.1, @OrderedWith.1, @OrderedWith.1(%U.loc11_17.1) [symbolic = %OrderedWith.lookup_impl_witness (constants.%OrderedWith.lookup_impl_witness.a1d)]
// CHECK:STDOUT:   %impl.elem0.loc13_5.2: @OrderedWith.loc11.%.loc13_5.2 (%.e53) = impl_witness_access %OrderedWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc13_5.2 (constants.%impl.elem0.135)]
// CHECK:STDOUT:   %specific_impl_fn.loc13_5.2: <specific function> = specific_impl_function %impl.elem0.loc13_5.2, @OrderedWith.WithSelf.Less(%U.loc11_17.1, %T.loc11_26.1) [symbolic = %specific_impl_fn.loc13_5.2 (constants.%specific_impl_fn.ba6)]
// CHECK:STDOUT:   %assoc1: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element1, imports.%Core.LessOrEquivalent [symbolic = %assoc1 (constants.%assoc1.cba7b5.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.LessOrEquivalent.type: type = fn_type @OrderedWith.WithSelf.LessOrEquivalent, @OrderedWith.WithSelf(%U.loc11_17.1, %T.loc11_26.1) [symbolic = %OrderedWith.WithSelf.LessOrEquivalent.type (constants.%OrderedWith.WithSelf.LessOrEquivalent.type.f11395.3)]
// CHECK:STDOUT:   %.loc14_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.LessOrEquivalent.type, %T.loc11_26.1 [symbolic = %.loc14_5.2 (constants.%.10c)]
// CHECK:STDOUT:   %impl.elem1.loc14_5.2: @OrderedWith.loc11.%.loc14_5.2 (%.10c) = impl_witness_access %OrderedWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc14_5.2 (constants.%impl.elem1.66e)]
// CHECK:STDOUT:   %specific_impl_fn.loc14_5.2: <specific function> = specific_impl_function %impl.elem1.loc14_5.2, @OrderedWith.WithSelf.LessOrEquivalent(%U.loc11_17.1, %T.loc11_26.1) [symbolic = %specific_impl_fn.loc14_5.2 (constants.%specific_impl_fn.039)]
// CHECK:STDOUT:   %assoc2: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element2, imports.%Core.Greater [symbolic = %assoc2 (constants.%assoc2.840ec1.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(%U.loc11_17.1, %T.loc11_26.1) [symbolic = %OrderedWith.WithSelf.Greater.type (constants.%OrderedWith.WithSelf.Greater.type.20c5fb.3)]
// CHECK:STDOUT:   %.loc15_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type, %T.loc11_26.1 [symbolic = %.loc15_5.2 (constants.%.8be)]
// CHECK:STDOUT:   %impl.elem2.loc15_5.2: @OrderedWith.loc11.%.loc15_5.2 (%.8be) = impl_witness_access %OrderedWith.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc15_5.2 (constants.%impl.elem2)]
// CHECK:STDOUT:   %specific_impl_fn.loc15_5.2: <specific function> = specific_impl_function %impl.elem2.loc15_5.2, @OrderedWith.WithSelf.Greater(%U.loc11_17.1, %T.loc11_26.1) [symbolic = %specific_impl_fn.loc15_5.2 (constants.%specific_impl_fn.963)]
// CHECK:STDOUT:   %assoc3: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = assoc_entity element3, imports.%Core.GreaterOrEquivalent [symbolic = %assoc3 (constants.%assoc3.c39576.2)]
// CHECK:STDOUT:   %OrderedWith.WithSelf.GreaterOrEquivalent.type: type = fn_type @OrderedWith.WithSelf.GreaterOrEquivalent, @OrderedWith.WithSelf(%U.loc11_17.1, %T.loc11_26.1) [symbolic = %OrderedWith.WithSelf.GreaterOrEquivalent.type (constants.%OrderedWith.WithSelf.GreaterOrEquivalent.type.19bf32.3)]
// CHECK:STDOUT:   %.loc16_5.2: type = fn_type_with_self_type %OrderedWith.WithSelf.GreaterOrEquivalent.type, %T.loc11_26.1 [symbolic = %.loc16_5.2 (constants.%.9b6)]
// CHECK:STDOUT:   %impl.elem3.loc16_5.2: @OrderedWith.loc11.%.loc16_5.2 (%.9b6) = impl_witness_access %OrderedWith.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc16_5.2 (constants.%impl.elem3)]
// CHECK:STDOUT:   %specific_impl_fn.loc16_5.2: <specific function> = specific_impl_function %impl.elem3.loc16_5.2, @OrderedWith.WithSelf.GreaterOrEquivalent(%U.loc11_17.1, %T.loc11_26.1) [symbolic = %specific_impl_fn.loc16_5.2 (constants.%specific_impl_fn.438)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @OrderedWith.loc11.%T.as_type.loc11_52.1 (%T.as_type.1ba), %y.param: @OrderedWith.loc11.%U.loc11_17.1 (%U)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref.loc13: @OrderedWith.loc11.%T.as_type.loc11_52.1 (%T.as_type.1ba) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc13: @OrderedWith.loc11.%U.loc11_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc13: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc11_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc13_5.1: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.a80, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc0 (constants.%assoc0.5bc118.2)]
// CHECK:STDOUT:     %Less.ref: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref Less, %.loc13_5.1 [symbolic = %assoc0 (constants.%assoc0.5bc118.2)]
// CHECK:STDOUT:     %impl.elem0.loc13_5.1: @OrderedWith.loc11.%.loc13_5.2 (%.e53) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element0 [symbolic = %impl.elem0.loc13_5.2 (constants.%impl.elem0.135)]
// CHECK:STDOUT:     %bound_method.loc13_5.1: <bound method> = bound_method %x.ref.loc13, %impl.elem0.loc13_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc13_5.1: <specific function> = specific_impl_function %impl.elem0.loc13_5.1, @OrderedWith.WithSelf.Less(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc13_5.2 (constants.%specific_impl_fn.ba6)]
// CHECK:STDOUT:     %bound_method.loc13_5.2: <bound method> = bound_method %x.ref.loc13, %specific_impl_fn.loc13_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.Less.call: init bool = call %bound_method.loc13_5.2(%x.ref.loc13, %y.ref.loc13)
// CHECK:STDOUT:     %x.ref.loc14: @OrderedWith.loc11.%T.as_type.loc11_52.1 (%T.as_type.1ba) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc14: @OrderedWith.loc11.%U.loc11_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc14: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc11_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc14_5.1: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.455, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc1 (constants.%assoc1.cba7b5.2)]
// CHECK:STDOUT:     %LessOrEquivalent.ref: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref LessOrEquivalent, %.loc14_5.1 [symbolic = %assoc1 (constants.%assoc1.cba7b5.2)]
// CHECK:STDOUT:     %impl.elem1.loc14_5.1: @OrderedWith.loc11.%.loc14_5.2 (%.10c) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element1 [symbolic = %impl.elem1.loc14_5.2 (constants.%impl.elem1.66e)]
// CHECK:STDOUT:     %bound_method.loc14_5.1: <bound method> = bound_method %x.ref.loc14, %impl.elem1.loc14_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc14_5.1: <specific function> = specific_impl_function %impl.elem1.loc14_5.1, @OrderedWith.WithSelf.LessOrEquivalent(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc14_5.2 (constants.%specific_impl_fn.039)]
// CHECK:STDOUT:     %bound_method.loc14_5.2: <bound method> = bound_method %x.ref.loc14, %specific_impl_fn.loc14_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.LessOrEquivalent.call: init bool = call %bound_method.loc14_5.2(%x.ref.loc14, %y.ref.loc14)
// CHECK:STDOUT:     %x.ref.loc15: @OrderedWith.loc11.%T.as_type.loc11_52.1 (%T.as_type.1ba) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc15: @OrderedWith.loc11.%U.loc11_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc15: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc11_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc15_5.1: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.7c0, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc2 (constants.%assoc2.840ec1.2)]
// CHECK:STDOUT:     %Greater.ref: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref Greater, %.loc15_5.1 [symbolic = %assoc2 (constants.%assoc2.840ec1.2)]
// CHECK:STDOUT:     %impl.elem2.loc15_5.1: @OrderedWith.loc11.%.loc15_5.2 (%.8be) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element2 [symbolic = %impl.elem2.loc15_5.2 (constants.%impl.elem2)]
// CHECK:STDOUT:     %bound_method.loc15_5.1: <bound method> = bound_method %x.ref.loc15, %impl.elem2.loc15_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc15_5.1: <specific function> = specific_impl_function %impl.elem2.loc15_5.1, @OrderedWith.WithSelf.Greater(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc15_5.2 (constants.%specific_impl_fn.963)]
// CHECK:STDOUT:     %bound_method.loc15_5.2: <bound method> = bound_method %x.ref.loc15, %specific_impl_fn.loc15_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.Greater.call: init bool = call %bound_method.loc15_5.2(%x.ref.loc15, %y.ref.loc15)
// CHECK:STDOUT:     %x.ref.loc16: @OrderedWith.loc11.%T.as_type.loc11_52.1 (%T.as_type.1ba) = name_ref x, %x
// CHECK:STDOUT:     %y.ref.loc16: @OrderedWith.loc11.%U.loc11_17.1 (%U) = name_ref y, %y
// CHECK:STDOUT:     %OrderedWith.type.loc16: type = facet_type <@OrderedWith.1, @OrderedWith.1(constants.%U)> [symbolic = %OrderedWith.type.loc11_46.1 (constants.%OrderedWith.type.e4079b.2)]
// CHECK:STDOUT:     %.loc16_5.1: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = specific_constant imports.%Core.import_ref.67584, @OrderedWith.WithSelf(constants.%U, constants.%Self.ead3e4.1) [symbolic = %assoc3 (constants.%assoc3.c39576.2)]
// CHECK:STDOUT:     %GreaterOrEquivalent.ref: @OrderedWith.loc11.%OrderedWith.assoc_type (%OrderedWith.assoc_type.c15305.2) = name_ref GreaterOrEquivalent, %.loc16_5.1 [symbolic = %assoc3 (constants.%assoc3.c39576.2)]
// CHECK:STDOUT:     %impl.elem3.loc16_5.1: @OrderedWith.loc11.%.loc16_5.2 (%.9b6) = impl_witness_access constants.%OrderedWith.lookup_impl_witness.a1d, element3 [symbolic = %impl.elem3.loc16_5.2 (constants.%impl.elem3)]
// CHECK:STDOUT:     %bound_method.loc16_5.1: <bound method> = bound_method %x.ref.loc16, %impl.elem3.loc16_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc16_5.1: <specific function> = specific_impl_function %impl.elem3.loc16_5.1, @OrderedWith.WithSelf.GreaterOrEquivalent(constants.%U, constants.%T.ead) [symbolic = %specific_impl_fn.loc16_5.2 (constants.%specific_impl_fn.438)]
// CHECK:STDOUT:     %bound_method.loc16_5.2: <bound method> = bound_method %x.ref.loc16, %specific_impl_fn.loc16_5.1
// CHECK:STDOUT:     %OrderedWith.WithSelf.GreaterOrEquivalent.call: init bool = call %bound_method.loc16_5.2(%x.ref.loc16, %y.ref.loc16)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @EqWith.loc4(constants.%U, constants.%T.cc6) {
// CHECK:STDOUT:   %U.patt.loc4_12.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc4_12.1 => constants.%U
// CHECK:STDOUT:   %EqWith.type.loc4_36.1 => constants.%EqWith.type.189b78.2
// CHECK:STDOUT:   %pattern_type.loc4_21 => constants.%pattern_type.3ea
// CHECK:STDOUT:   %T.patt.loc4_21.2 => constants.%T.patt.3f1
// CHECK:STDOUT:   %T.loc4_21.1 => constants.%T.cc6
// CHECK:STDOUT:   %T.as_type.loc4_42.1 => constants.%T.as_type.00e
// CHECK:STDOUT:   %pattern_type.loc4_40 => constants.%pattern_type.448d0a.2
// CHECK:STDOUT:   %x.param_patt.loc4_40.2 => constants.%x.param_patt.0ce
// CHECK:STDOUT:   %x.patt.loc4_40.2 => constants.%x.patt.a23
// CHECK:STDOUT:   %pattern_type.loc4_46 => constants.%pattern_type.e6836e.2
// CHECK:STDOUT:   %y.param_patt.loc4_46.2 => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt.loc4_46.2 => constants.%y.patt.86c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc11(constants.%U, constants.%T.ead) {
// CHECK:STDOUT:   %U.patt.loc11_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc11_17.1 => constants.%U
// CHECK:STDOUT:   %OrderedWith.type.loc11_46.1 => constants.%OrderedWith.type.e4079b.2
// CHECK:STDOUT:   %pattern_type.loc11_26 => constants.%pattern_type.687
// CHECK:STDOUT:   %T.patt.loc11_26.2 => constants.%T.patt.f74
// CHECK:STDOUT:   %T.loc11_26.1 => constants.%T.ead
// CHECK:STDOUT:   %T.as_type.loc11_52.1 => constants.%T.as_type.1ba
// CHECK:STDOUT:   %pattern_type.loc11_50 => constants.%pattern_type.642f3f.2
// CHECK:STDOUT:   %x.param_patt.loc11_50.2 => constants.%x.param_patt.229
// CHECK:STDOUT:   %x.patt.loc11_50.2 => constants.%x.patt.f77
// CHECK:STDOUT:   %pattern_type.loc11_56 => constants.%pattern_type.e6836e.2
// CHECK:STDOUT:   %y.param_patt.loc11_56.2 => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt.loc11_56.2 => constants.%y.patt.86c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @EqWith.loc4(constants.%DefaultSpaceshipOnly, <error>) {
// CHECK:STDOUT:   %U.patt.loc4_12.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc4_12.1 => constants.%DefaultSpaceshipOnly
// CHECK:STDOUT:   %EqWith.type.loc4_36.1 => constants.%EqWith.type.c67
// CHECK:STDOUT:   %pattern_type.loc4_21 => constants.%pattern_type.0e4
// CHECK:STDOUT:   %T.patt.loc4_21.2 => constants.%T.patt.77c
// CHECK:STDOUT:   %T.loc4_21.1 => <error>
// CHECK:STDOUT:   %T.as_type.loc4_42.1 => <error>
// CHECK:STDOUT:   %pattern_type.loc4_40 => <error>
// CHECK:STDOUT:   %x.param_patt.loc4_40.2 => <error>
// CHECK:STDOUT:   %x.patt.loc4_40.2 => <error>
// CHECK:STDOUT:   %pattern_type.loc4_46 => constants.%pattern_type.80f
// CHECK:STDOUT:   %y.param_patt.loc4_46.2 => constants.%y.param_patt.62b
// CHECK:STDOUT:   %y.patt.loc4_46.2 => constants.%y.patt.80c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc11(constants.%DefaultSpaceshipOnly, <error>) {
// CHECK:STDOUT:   %U.patt.loc11_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc11_17.1 => constants.%DefaultSpaceshipOnly
// CHECK:STDOUT:   %OrderedWith.type.loc11_46.1 => constants.%OrderedWith.type.9f0
// CHECK:STDOUT:   %pattern_type.loc11_26 => constants.%pattern_type.41c
// CHECK:STDOUT:   %T.patt.loc11_26.2 => constants.%T.patt.248
// CHECK:STDOUT:   %T.loc11_26.1 => <error>
// CHECK:STDOUT:   %T.as_type.loc11_52.1 => <error>
// CHECK:STDOUT:   %pattern_type.loc11_50 => <error>
// CHECK:STDOUT:   %x.param_patt.loc11_50.2 => <error>
// CHECK:STDOUT:   %x.patt.loc11_50.2 => <error>
// CHECK:STDOUT:   %pattern_type.loc11_56 => constants.%pattern_type.80f
// CHECK:STDOUT:   %y.param_patt.loc11_56.2 => constants.%y.param_patt.62b
// CHECK:STDOUT:   %y.patt.loc11_56.2 => constants.%y.patt.80c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc11(constants.%ReturnsStrongOrdering, <error>) {
// CHECK:STDOUT:   %U.patt.loc11_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc11_17.1 => constants.%ReturnsStrongOrdering
// CHECK:STDOUT:   %OrderedWith.type.loc11_46.1 => constants.%OrderedWith.type.8f4
// CHECK:STDOUT:   %pattern_type.loc11_26 => constants.%pattern_type.37a
// CHECK:STDOUT:   %T.patt.loc11_26.2 => constants.%T.patt.09b
// CHECK:STDOUT:   %T.loc11_26.1 => <error>
// CHECK:STDOUT:   %T.as_type.loc11_52.1 => <error>
// CHECK:STDOUT:   %pattern_type.loc11_50 => <error>
// CHECK:STDOUT:   %x.param_patt.loc11_50.2 => <error>
// CHECK:STDOUT:   %x.patt.loc11_50.2 => <error>
// CHECK:STDOUT:   %pattern_type.loc11_56 => constants.%pattern_type.37f
// CHECK:STDOUT:   %y.param_patt.loc11_56.2 => constants.%y.param_patt.794
// CHECK:STDOUT:   %y.patt.loc11_56.2 => constants.%y.patt.d59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc11(constants.%ReturnsPartialOrdering, <error>) {
// CHECK:STDOUT:   %U.patt.loc11_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc11_17.1 => constants.%ReturnsPartialOrdering
// CHECK:STDOUT:   %OrderedWith.type.loc11_46.1 => constants.%OrderedWith.type.b9f
// CHECK:STDOUT:   %pattern_type.loc11_26 => constants.%pattern_type.ffe
// CHECK:STDOUT:   %T.patt.loc11_26.2 => constants.%T.patt.7ec
// CHECK:STDOUT:   %T.loc11_26.1 => <error>
// CHECK:STDOUT:   %T.as_type.loc11_52.1 => <error>
// CHECK:STDOUT:   %pattern_type.loc11_50 => <error>
// CHECK:STDOUT:   %x.param_patt.loc11_50.2 => <error>
// CHECK:STDOUT:   %x.patt.loc11_50.2 => <error>
// CHECK:STDOUT:   %pattern_type.loc11_56 => constants.%pattern_type.9ae
// CHECK:STDOUT:   %y.param_patt.loc11_56.2 => constants.%y.param_patt.301
// CHECK:STDOUT:   %y.patt.loc11_56.2 => constants.%y.patt.f84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc11(constants.%CrossTypeRhs, <error>) {
// CHECK:STDOUT:   %U.patt.loc11_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc11_17.1 => constants.%CrossTypeRhs
// CHECK:STDOUT:   %OrderedWith.type.loc11_46.1 => constants.%OrderedWith.type.f8f
// CHECK:STDOUT:   %pattern_type.loc11_26 => constants.%pattern_type.418
// CHECK:STDOUT:   %T.patt.loc11_26.2 => constants.%T.patt.4c0
// CHECK:STDOUT:   %T.loc11_26.1 => <error>
// CHECK:STDOUT:   %T.as_type.loc11_52.1 => <error>
// CHECK:STDOUT:   %pattern_type.loc11_50 => <error>
// CHECK:STDOUT:   %x.param_patt.loc11_50.2 => <error>
// CHECK:STDOUT:   %x.patt.loc11_50.2 => <error>
// CHECK:STDOUT:   %pattern_type.loc11_56 => constants.%pattern_type.aac
// CHECK:STDOUT:   %y.param_patt.loc11_56.2 => constants.%y.param_patt.da2
// CHECK:STDOUT:   %y.patt.loc11_56.2 => constants.%y.patt.b85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @OrderedWith.loc11(constants.%CrossTypeLhs, <error>) {
// CHECK:STDOUT:   %U.patt.loc11_17.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc11_17.1 => constants.%CrossTypeLhs
// CHECK:STDOUT:   %OrderedWith.type.loc11_46.1 => constants.%OrderedWith.type.e5d
// CHECK:STDOUT:   %pattern_type.loc11_26 => constants.%pattern_type.99f
// CHECK:STDOUT:   %T.patt.loc11_26.2 => constants.%T.patt.0e7
// CHECK:STDOUT:   %T.loc11_26.1 => <error>
// CHECK:STDOUT:   %T.as_type.loc11_52.1 => <error>
// CHECK:STDOUT:   %pattern_type.loc11_50 => <error>
// CHECK:STDOUT:   %x.param_patt.loc11_50.2 => <error>
// CHECK:STDOUT:   %x.patt.loc11_50.2 => <error>
// CHECK:STDOUT:   %pattern_type.loc11_56 => constants.%pattern_type.eb5
// CHECK:STDOUT:   %y.param_patt.loc11_56.2 => constants.%y.param_patt.65d
// CHECK:STDOUT:   %y.patt.loc11_56.2 => constants.%y.patt.80b
// CHECK:STDOUT: }
// CHECK:STDOUT:
