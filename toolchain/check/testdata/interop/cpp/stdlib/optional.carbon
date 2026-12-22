// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/stdlib/optional.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/stdlib/optional.carbon

// Fork (SV-1, fork/sumtype-interop/plan.md §1, F-020): a `std::optional<T>`
// specialization stays an imported C++ class; where a Carbon sum type is
// expected -- a `match`, `if`-`let` or `let`-`else` scrutinee, or a
// conversion to `Core.CppCompat.StdOptional(T)` -- it converts by value
// through `has_value()` and `value()`, and a `StdOptional(T)` converts back
// through the class's default constructor and `emplace`.

// --- sum.h

// Mocks of libc++'s `std::optional` and `std::variant`, as string_view.carbon
// and span.carbon mock theirs, so the goldens are hermetic: the members the
// conversions call (`has_value`, `value`, `emplace`, `index`, `std::get`),
// libc++'s inline namespace, and `size_t` pinned by `--target`.
namespace std {
  using size_t = __SIZE_TYPE__;

  inline namespace __1 {
    template <typename T>
    class optional {
     public:
      optional() : value_(), engaged_(false) {}
      optional(T value) : value_(value), engaged_(true) {}
      bool has_value() const { return engaged_; }
      const T& value() const { return value_; }
      template <typename... A>
      T& emplace(A&&... args) {
        value_ = T(args...);
        engaged_ = true;
        return value_;
      }

     private:
      T value_;
      bool engaged_;
    };

    struct monostate {};

    template <typename... Ts>
    class variant {
     public:
      variant() : index_(0) { emplace<0>(); }
      size_t index() const { return index_; }
      template <size_t I, typename... A>
      __type_pack_element<I, Ts...>& emplace(A&&... args) {
        index_ = I;
        auto* p = reinterpret_cast<__type_pack_element<I, Ts...>*>(storage_);
        *p = __type_pack_element<I, Ts...>(args...);
        return *p;
      }
      alignas(8) unsigned char storage_[8];
      size_t index_;
    };

    template <size_t I, typename... Ts>
    const __type_pack_element<I, Ts...>& get(const variant<Ts...>& v) {
      return *reinterpret_cast<const __type_pack_element<I, Ts...>*>(
          v.storage_);
    }
  }
}

struct Point {
  int x;
  int y;
};

inline auto MakeOptional(int n) -> std::optional<int> {
  if (n > 0) return std::optional<int>(n);
  return std::optional<int>();
}

inline int cell = 0;

inline auto MakePointer(int n) -> std::optional<int*> {
  if (n > 0) return std::optional<int*>(&cell);
  return std::optional<int*>();
}

inline auto MakePoint() -> std::optional<Point> {
  return std::optional<Point>(Point{1, 2});
}

inline auto Take(std::optional<int> o) -> int {
  return o.has_value() ? o.value() : -1;
}

inline auto TakeRef(const std::optional<int>& o) -> int {
  return o.has_value() ? o.value() : -2;
}

inline auto MakeMono(int n) -> std::optional<std::monostate> {
  if (n > 0) return std::optional<std::monostate>(std::monostate());
  return std::optional<std::monostate>();
}

inline auto TakeMono(std::optional<std::monostate> o) -> bool {
  return o.has_value();
}

inline auto TakePointer(std::optional<int*> o) -> int {
  return o.has_value() ? (o.value() ? *o.value() : 0) : -1;
}

// --- declared.h

#include "sum.h"

// Declared and not defined: nothing in the translation unit instantiates
// `std::optional<short>`.
auto TakeShort(std::optional<short> o) -> int;

// --- match.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// Predicted: the scrutinee converts once, before the arms: a call of
// `has_value`'s thunk, a branch, `value`'s thunk call and
// `StdOptional(i32).Some` in one block, the `None` constant's copy in the
// other, each assigned to one `temporary_storage` of the sum type; the arms
// then test its `.discriminant` as for any `choice`. Exhaustive without
// `default` (SF-7).
//@dump-sem-ir-begin
fn F(n: i32) -> i32 {
  match (Cpp.MakeOptional(n)) {
    case .Some(v: i32) => {
      return v;
    }
    case .None => {
      return -1;
    }
  }
  return -2;
}
//@dump-sem-ir-end

// --- if_let.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// `if`-`let` shares the scrutinee gate (refutable_binding.cpp).
//@dump-sem-ir-begin
fn G(n: i32) -> i32 {
  if (let .Some(v: i32) = Cpp.MakeOptional(n)) {
    return v;
  }
  return 0;
}
//@dump-sem-ir-end

// --- convert.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// Both directions as implicit conversions: the C++ class to the sum type, and
// the sum type -- computed or the `None` constant -- to a by-value and a
// `const&` parameter. Overload resolution sees a `StdOptional(i32)` argument
// as the C++ class.
//@dump-sem-ir-begin
fn H(n: i32) -> i32 {
  let s: Core.CppCompat.StdOptional(i32) = Cpp.MakeOptional(n);
  let none: Core.CppCompat.StdOptional(i32) =
      Core.CppCompat.StdOptional(i32).None;
  return Cpp.Take(s) + Cpp.TakeRef(s) + Cpp.Take(none);
}
//@dump-sem-ir-end

// --- pointer_payload.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A nullable C++ `int*` payload is `Core.Optional(i32*)`, which D-SV-8
// admits as a choice payload, so an engaged null pointer is
// `.Some(<None pointer>)`, distinct from `.None`.
//@dump-sem-ir-begin
fn P(n: i32) -> bool {
  match (Cpp.MakePointer(n)) {
    case .Some(p: Core.Optional(i32*)) => {
      return p.HasValue();
    }
    case .None => {
      return false;
    }
  }
  return false;
}
//@dump-sem-ir-end

// --- bridge.carbon

library "[[@TEST_NAME]]";

// `StdOptional(T)` and `Core.Optional(T)` convert to each other implicitly,
// through `Optional`'s public API.
fn B(s: Core.CppCompat.StdOptional(i32)) -> Core.CppCompat.StdOptional(i32) {
  let o: Core.Optional(i32) = s;
  return o;
}

// --- one_step_core_optional.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A `std::optional<T>` converts to `Core.Optional(T')` in one implicit step,
// through its sum type and the bridge; a `Core.Optional(T')` whose payload is
// not a pointer is offered to C++ as `std::optional<T>` and converted back the
// same way (fork/sumtype-interop/plan.md §1.7).
//@dump-sem-ir-begin
fn O(n: i32) -> i32 {
  let o: Core.Optional(i32) = Cpp.MakeOptional(n);
  return Cpp.Take(o) + Cpp.TakeRef(o);
}
//@dump-sem-ir-end

// --- monostate_payload.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// `std::optional<std::monostate>`'s `Some` carries `()`, in both directions.
fn M(n: i32) -> bool {
  match (Cpp.MakeMono(n)) {
    case .Some(_: ()) => {
      return Cpp.TakeMono(Core.CppCompat.StdOptional(()).Some(()));
    }
    case .None => {
      return false;
    }
  }
  return false;
}

// --- pointer_reverse.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A `StdOptional(Core.Optional(i32*))` converts back to `std::optional<int*>`.
// `emplace` deduces its parameter, and a deduced C++ pointer imports as the
// non-null `i32*`, so the nullable payload is passed as its `Get()` when it
// holds a pointer and as no argument when it is null, which value-initializes
// the pointer (fork/sumtype-interop/plan.md §1.5).
//@dump-sem-ir-begin
fn R(p: Core.Optional(i32*)) -> i32 {
  return Cpp.TakePointer(
      Core.CppCompat.StdOptional(Core.Optional(i32*)).Some(p));
}
//@dump-sem-ir-end

fn N() -> i32 {
  return Cpp.TakePointer(Core.CppCompat.StdOptional(Core.Optional(i32*)).None);
}

// --- declared_by_value.carbon

library "[[@TEST_NAME]]";

import Cpp library "declared.h";

// A by-value parameter whose specialization nothing else instantiates: the
// class offered to overload resolution is instantiated first, as a C++ caller
// passing it would instantiate it (fork/sumtype-interop/plan.md §1.5).
fn D() -> i32 {
  return Cpp.TakeShort(Core.CppCompat.StdOptional(i16).Some(2)) +
         Cpp.TakeShort(Core.Optional(i16).Some(3));
}

// --- fail_todo_struct_payload.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// SF-6: a class payload has no Carbon sum type in 0.1 (plan §1.3); the class
// import is unaffected, only the `match` is diagnosed.
fn S() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_struct_payload.carbon:[[@LINE+10]]:9
  // CHECK:STDERR: ->     │   match (Cpp.MakePoint()) {
  // CHECK:STDERR:        ·         ┳━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: C++ type `std::optional<Point>` has no Carbon sum type
  // CHECK:STDERR:        ·         │  ┃        [CppSumTypeNotMapped]
  // CHECK:STDERR:        ·         ╰────┤ alternative 0 has type `Point`, which is not a choice payload
  // CHECK:STDERR:        ·              │ type in 0.1
  // CHECK:STDERR:        ·              │ [CppSumTypeAlternativeNotAdmitted]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (Cpp.MakePoint()) {
    case .None => {
      return 0;
    }
    default => {
      return 1;
    }
  }
  return 2;
}

// --- fail_dead_default.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// The sum type's closed alternative set makes a trailing `default` dead
// (`MatchDefaultNeverMatches`), as for any `choice`.
fn D(n: i32) -> i32 {
  match (Cpp.MakeOptional(n)) {
    case .Some(v: i32) => {
      return v;
    }
    case .None => {
      return -1;
    }
    // CHECK:STDERR:        ╭─┤ fail_dead_default.carbon:[[@LINE+14]]:5
    // CHECK:STDERR:        │   match (Cpp.MakeOptional(n)) {
    // CHECK:STDERR:        ·         ┬────────────────────
    // CHECK:STDERR:        ·         ╰──┤ all alternatives of `Core.CppCompat.StdOptional(i32)` are matched
    // CHECK:STDERR:        ·            │ by prior arms
    // CHECK:STDERR:        ·            │ [MatchDefaultNeverMatchesFullCoverage]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default => {
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default => {
      return -2;
    }
  }
  return -3;
}

// --- fail_unknown_alternative.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// The alternatives are the sum type's, `Some` and `None`.
fn U(n: i32) -> i32 {
  match (Cpp.MakeOptional(n)) {
    // CHECK:STDERR:        ╭─┤ fail_unknown_alternative.carbon:[[@LINE+8]]:10
    // CHECK:STDERR: ->     │     case .Success(v: i32) => {
    // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━
    // CHECK:STDERR:        ·          ┗━━┫ error: member name `Success` not found in
    // CHECK:STDERR:        ·             ┃        `Core.CppCompat.StdOptional(i32)`
    // CHECK:STDERR:        ·             ┃        [MemberNameNotFoundInSpecificScope]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Success(v: i32) => {
      return v;
    }
    default => {
      return -1;
    }
  }
  return -2;
}

// --- fail_todo_outside_function.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// The conversion branches, and control flow outside a function is not
// supported in 0.1 (plan §1.4).
// CHECK:STDERR:        ╭─┤ fail_todo_outside_function.carbon:[[@LINE+9]]:47
// CHECK:STDERR: ->     │ let global: Core.CppCompat.StdOptional(i32) = Cpp.MakeOptional(1);
// CHECK:STDERR:        ·                                               ━━━━━━━━━┳━━━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` outside a function body (at file scope, or deferred to a template's instantiation)`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
let global: Core.CppCompat.StdOptional(i32) = Cpp.MakeOptional(1);

// --- fail_todo_ref_binding.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// The scrutinee is the by-value conversion of the C++ object, not the object,
// so a `ref` payload binding has no durable reference to bind (§1.6).
fn R() {
  var o: Cpp.std.optional(i32) = Cpp.MakeOptional(1);
  match (o) {
    // CHECK:STDERR:        ╭─┤ fail_todo_ref_binding.carbon:[[@LINE+8]]:5
    // CHECK:STDERR: ->     │     case .Some(ref n: i32) => {
    // CHECK:STDERR:        ·     ┳━━━━━━━━━━━━━━━━━━━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: cannot bind durable reference to non-reference value of type
    // CHECK:STDERR:        ·        ┃        `i32`
    // CHECK:STDERR:        ·        ┃        [ConversionFailureNonRefToRef]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Some(ref n: i32) => {
      n = 2;
    }
    case .None => {}
  }
}

// CHECK:STDOUT: --- match.carbon = $match
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.type: type = cpp_overload_set_type @MakeOptional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.value: %MakeOptional.cpp_overload_set.type = cpp_overload_set_value @MakeOptional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional: type = class_type @optional [concrete]
// CHECK:STDOUT:   %ptr.e48: type = ptr_type %optional [concrete]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.type: type = fn_type @MakeOptional__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk: %MakeOptional__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.type: type = parameterized_class_name_type @StdOptional [concrete]
// CHECK:STDOUT:   %StdOptional.generic: %StdOptional.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %tuple.type.026: type = tuple_type (%T.67d) [symbolic]
// CHECK:STDOUT:   %.a2d: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.026} [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %StdOptional.476: type = class_type @StdOptional, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %uninit.37a: %.a2d = uninitialized_value [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %StdOptional.val.18b: %StdOptional.476 = struct_value (%int_1.5c2, %uninit.37a) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.type.867: type = fn_type @StdOptional.Some, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.ed3: %StdOptional.Some.type.867 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %StdOptional.92e: type = class_type @StdOptional, @StdOptional(%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %StdOptional.Some.type.051: type = fn_type @StdOptional.Some, @StdOptional(%i32) [concrete]
// CHECK:STDOUT:   %StdOptional.Some.415: %StdOptional.Some.type.051 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %StdOptional.val.7e8: %StdOptional.92e = struct_value (%int_1.5c2, %uninit.96b) [concrete]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.type: type = cpp_overload_set_type @optional.has_value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.value: %optional.has_value.cpp_overload_set.type = cpp_overload_set_value @optional.has_value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %has_value__carbon_thunk.type: type = fn_type @has_value__carbon_thunk [concrete]
// CHECK:STDOUT:   %has_value__carbon_thunk: %has_value__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %optional.value.cpp_overload_set.type: type = cpp_overload_set_type @optional.value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.value.cpp_overload_set.value: %optional.value.cpp_overload_set.type = cpp_overload_set_value @optional.value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %value__carbon_thunk.type: type = fn_type @value__carbon_thunk [concrete]
// CHECK:STDOUT:   %value__carbon_thunk: %value__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.f65: type = pattern_type %StdOptional.92e [concrete]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %StdOptional.Some.415, @StdOptional.Some(%i32) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.775: %Copy.type = facet_value %StdOptional.92e, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.946: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.775) [concrete]
// CHECK:STDOUT:   %.cb2: type = fn_type_with_self_type %Copy.WithSelf.Op.type.946, %Copy.facet.775 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %StdOptional.val.7e8, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.d4d: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.178: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.178) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet.178 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.2a1: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014 [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.be4: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.183: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %bound_method.564: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.f9d: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %bound_method.1d9: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.5f5: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.59d: type = fn_type_with_self_type %Negate.WithSelf.Op.type.5f5, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound.6a0: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.480: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.fc4: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound.e21: <bound method> = bound_method %int_2, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-2.962: Core.IntLiteral = int_value -2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e58: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.ca5: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_-2.4dd: %i32 = int_value -2 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .MakeOptional = %MakeOptional.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.value: %MakeOptional.cpp_overload_set.type = cpp_overload_set_value @MakeOptional.cpp_overload_set [concrete = constants.%MakeOptional.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.decl: %MakeOptional__carbon_thunk.type = fn_decl @MakeOptional__carbon_thunk [concrete = constants.%MakeOptional__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.StdOptional: %StdOptional.type = import_ref Core//prelude/types/cpp/sum, StdOptional, loaded [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %Core.import_ref.457: @StdOptional.%StdOptional.Some.type (%StdOptional.Some.type.867) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.Some (constants.%StdOptional.Some.ed3)]
// CHECK:STDOUT:   %Core.import_ref.7768c: @StdOptional.%StdOptional (%StdOptional.476) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.val (constants.%StdOptional.val.18b)]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.value: %optional.has_value.cpp_overload_set.type = cpp_overload_set_value @optional.has_value.cpp_overload_set [concrete = constants.%optional.has_value.cpp_overload_set.value]
// CHECK:STDOUT:   %has_value__carbon_thunk.decl: %has_value__carbon_thunk.type = fn_decl @has_value__carbon_thunk [concrete = constants.%has_value__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %optional.value.cpp_overload_set.value: %optional.value.cpp_overload_set.type = cpp_overload_set_value @optional.value.cpp_overload_set [concrete = constants.%optional.value.cpp_overload_set.value]
// CHECK:STDOUT:   %value__carbon_thunk.decl: %value__carbon_thunk.type = fn_decl @value__carbon_thunk [concrete = constants.%value__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9c3), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc13_17 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc13_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc13: Core.Form = init_form %i32.loc13_17 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc13_9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%n.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeOptional.ref: %MakeOptional.cpp_overload_set.type = name_ref MakeOptional, imports.%MakeOptional.cpp_overload_set.value [concrete = constants.%MakeOptional.cpp_overload_set.value]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc14_28.1: ref %optional = temporary_storage
// CHECK:STDOUT:   %addr.loc14_28: %ptr.e48 = addr_of %.loc14_28.1
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeOptional__carbon_thunk.decl(%n.ref, %addr.loc14_28)
// CHECK:STDOUT:   %.loc14_28.2: init %optional to %.loc14_28.1 = mark_in_place_init %MakeOptional__carbon_thunk.call
// CHECK:STDOUT:   %.loc14_28.3: ref %optional = temporary %.loc14_28.1, %.loc14_28.2
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %StdOptional.ref: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %.loc14_28.4: %optional = acquire_value %.loc14_28.3
// CHECK:STDOUT:   %.loc14_29.1: ref %StdOptional.92e = temporary_storage
// CHECK:STDOUT:   %has_value.ref: %optional.has_value.cpp_overload_set.type = name_ref has_value, imports.%optional.has_value.cpp_overload_set.value [concrete = constants.%optional.has_value.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc14_29.1: <bound method> = bound_method %.loc14_28.4, %has_value.ref
// CHECK:STDOUT:   %.loc14_29.2: ref bool = temporary_storage
// CHECK:STDOUT:   %addr.loc14_29: %ptr.bb2 = addr_of %.loc14_29.2
// CHECK:STDOUT:   %has_value__carbon_thunk.call: init %empty_tuple.type = call imports.%has_value__carbon_thunk.decl(%.loc14_28.4, %addr.loc14_29)
// CHECK:STDOUT:   %.loc14_29.3: init bool to %.loc14_29.2 = mark_in_place_init %has_value__carbon_thunk.call
// CHECK:STDOUT:   %.loc14_29.4: ref bool = temporary %.loc14_29.2, %.loc14_29.3
// CHECK:STDOUT:   %.loc14_29.5: bool = acquire_value %.loc14_29.4
// CHECK:STDOUT:   if %.loc14_29.5 br !.loc14_29.1 else br !.loc14_29.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_29.1:
// CHECK:STDOUT:   %value.ref: %optional.value.cpp_overload_set.type = name_ref value, imports.%optional.value.cpp_overload_set.value [concrete = constants.%optional.value.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc14_29.2: <bound method> = bound_method %.loc14_28.4, %value.ref
// CHECK:STDOUT:   %value__carbon_thunk.call: ref %const.003 = call imports.%value__carbon_thunk.decl(%.loc14_28.4)
// CHECK:STDOUT:   %.loc14_29.6: %StdOptional.Some.type.051 = specific_constant imports.%Core.import_ref.457, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.Some.415]
// CHECK:STDOUT:   %Some.ref: %StdOptional.Some.type.051 = name_ref Some, %.loc14_29.6 [concrete = constants.%StdOptional.Some.415]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %Some.ref, @StdOptional.Some(constants.%i32) [concrete = constants.%StdOptional.Some.specific_fn]
// CHECK:STDOUT:   %.loc14_29.7: ref %StdOptional.92e = splice_block %.loc14_29.1 {}
// CHECK:STDOUT:   %.loc14_29.8: ref %i32 = as_compatible %value__carbon_thunk.call
// CHECK:STDOUT:   %.loc14_29.9: ref %i32 = converted %value__carbon_thunk.call, %.loc14_29.8
// CHECK:STDOUT:   %.loc14_29.10: %i32 = acquire_value %.loc14_29.9
// CHECK:STDOUT:   %StdOptional.Some.call: init %StdOptional.92e to %.loc14_29.7 = call %StdOptional.Some.specific_fn(%.loc14_29.10)
// CHECK:STDOUT:   assign %.loc14_29.1, %StdOptional.Some.call
// CHECK:STDOUT:   br !.loc14_29.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_29.2:
// CHECK:STDOUT:   %.loc14_29.11: %StdOptional.92e = specific_constant imports.%Core.import_ref.7768c, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   %None.ref.loc14: %StdOptional.92e = name_ref None, %.loc14_29.11 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc14: %.cb2 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc14_29.3: <bound method> = bound_method %None.ref.loc14, %impl.elem0.loc14 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc14_29.12: ref %StdOptional.92e = splice_block %.loc14_29.1 {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %StdOptional.92e to %.loc14_29.12 = call %bound_method.loc14_29.3(%None.ref.loc14) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   assign %.loc14_29.1, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   br !.loc14_29.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_29.3:
// CHECK:STDOUT:   %.loc14_29.13: %StdOptional.92e = acquire_value %.loc14_29.1
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %.loc15_17: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete = constants.%.d4d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc15_24.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc15_24.1: <bound method> = bound_method %int_0, %impl.elem0.loc15_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4]
// CHECK:STDOUT:   %specific_fn.loc15_24.1: <specific function> = specific_function %impl.elem0.loc15_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc15_24.2: <bound method> = bound_method %int_0, %specific_fn.loc15_24.1 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15: init %u1 = call %bound_method.loc15_24.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_24.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_24.2: %u1 = converted %int_0, %.loc15_24.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_24.3: ref %u1 = class_element_access %.loc14_29.13, element0
// CHECK:STDOUT:   %impl.elem0.loc15_24.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc15_24.3: <bound method> = bound_method %.loc15_24.2, %impl.elem0.loc15_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.be4]
// CHECK:STDOUT:   %specific_fn.loc15_24.2: <specific function> = specific_function %impl.elem0.loc15_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc15_24.4: <bound method> = bound_method %.loc15_24.2, %specific_fn.loc15_24.2 [concrete = constants.%bound_method.183]
// CHECK:STDOUT:   %.loc15_24.4: %u1 = acquire_value %.loc15_24.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc15: init bool = call %bound_method.loc15_24.4(%.loc15_24.2, %.loc15_24.4)
// CHECK:STDOUT:   %.loc15_24.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc15
// CHECK:STDOUT:   %.loc15_24.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc15, %.loc15_24.5
// CHECK:STDOUT:   if %.loc15_24.6 br !match.case.then.loc15 else br !match.case.else.loc15
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc15:
// CHECK:STDOUT:   %.loc15_24.7: ref %.ece = class_element_access %.loc14_29.13, element1
// CHECK:STDOUT:   %.loc15_24.8: ref %tuple.type.294 = class_element_access %.loc15_24.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc15_24.8, element0
// CHECK:STDOUT:   %.loc15_24.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i32.loc15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: %i32 = wrapper_binding v, %.loc15_24.9
// CHECK:STDOUT:   %v.ref: %i32 = name_ref v, %v
// CHECK:STDOUT:   %impl.elem0.loc16: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc16_14.1: <bound method> = bound_method %v.ref, %impl.elem0.loc16
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_14.2: <bound method> = bound_method %v.ref, %specific_fn.loc16
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc16_14.2(%v.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc15:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.f65 = expr_pattern %None.ref.loc18 in [concrete] {
// CHECK:STDOUT:       %.loc18_10.2: %StdOptional.92e = specific_constant imports.%Core.import_ref.7768c, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:       %None.ref.loc18: %StdOptional.92e = name_ref None, %.loc18_10.2 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc18_10.1: %StdOptional.92e = splice_block %None.ref.loc18 [concrete = constants.%StdOptional.val.7e8] {
// CHECK:STDOUT:     %.loc18_10.2: %StdOptional.92e = specific_constant imports.%Core.import_ref.7768c, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:     %None.ref.loc18: %StdOptional.92e = name_ref None, %.loc18_10.2 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc18: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc18_16.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc18_16.1: <bound method> = bound_method %int_1.loc18, %impl.elem0.loc18_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f]
// CHECK:STDOUT:   %specific_fn.loc18_16.1: <specific function> = specific_function %impl.elem0.loc18_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc18_16.2: <bound method> = bound_method %int_1.loc18, %specific_fn.loc18_16.1 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18: init %u1 = call %bound_method.loc18_16.2(%int_1.loc18) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc18_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc18_16.2: %u1 = converted %int_1.loc18, %.loc18_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc18_16.3: ref %u1 = class_element_access %.loc14_29.13, element0
// CHECK:STDOUT:   %impl.elem0.loc18_16.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc18_16.3: <bound method> = bound_method %.loc18_16.2, %impl.elem0.loc18_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.f9d]
// CHECK:STDOUT:   %specific_fn.loc18_16.2: <specific function> = specific_function %impl.elem0.loc18_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc18_16.4: <bound method> = bound_method %.loc18_16.2, %specific_fn.loc18_16.2 [concrete = constants.%bound_method.1d9]
// CHECK:STDOUT:   %.loc18_16.4: %u1 = acquire_value %.loc18_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18: init bool = call %bound_method.loc18_16.4(%.loc18_16.2, %.loc18_16.4)
// CHECK:STDOUT:   %.loc18_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc18
// CHECK:STDOUT:   %.loc18_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc18, %.loc18_16.5
// CHECK:STDOUT:   if %.loc18_16.6 br !match.case.then.loc18 else br !match.case.else.loc18
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc18:
// CHECK:STDOUT:   %int_1.loc19: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc19: %.59d = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc19_14: <bound method> = bound_method %int_1.loc19, %impl.elem1.loc19 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound.6a0]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call.loc19: init Core.IntLiteral = call %bound_method.loc19_14(%int_1.loc19) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc19: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc19_16.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc19, %impl.elem0.loc19 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.480]
// CHECK:STDOUT:   %specific_fn.loc19: <specific function> = specific_function %impl.elem0.loc19, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc19_16.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc19, %specific_fn.loc19 [concrete = constants.%bound_method.fc4]
// CHECK:STDOUT:   %.loc19_14.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call.loc19 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc19_14.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc19, %.loc19_14.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19: init %i32 = call %bound_method.loc19_16.2(%.loc19_14.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc19_16: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc19, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc19_16
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc18:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %impl.elem1.loc22: %.59d = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc22_10: <bound method> = bound_method %int_2, %impl.elem1.loc22 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound.e21]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call.loc22: init Core.IntLiteral = call %bound_method.loc22_10(%int_2) [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %impl.elem0.loc22: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc22_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc22, %impl.elem0.loc22 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e58]
// CHECK:STDOUT:   %specific_fn.loc22: <specific function> = specific_function %impl.elem0.loc22, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc22_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc22, %specific_fn.loc22 [concrete = constants.%bound_method.ca5]
// CHECK:STDOUT:   %.loc22_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call.loc22 [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %.loc22_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc22, %.loc22_10.1 [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22: init %i32 = call %bound_method.loc22_12.2(%.loc22_10.2) [concrete = constants.%int_-2.4dd]
// CHECK:STDOUT:   %.loc22_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc22, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22 [concrete = constants.%int_-2.4dd]
// CHECK:STDOUT:   return %.loc22_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- if_let.carbon = $if_let
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.d4d: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete]
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.type: type = cpp_overload_set_type @MakeOptional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.value: %MakeOptional.cpp_overload_set.type = cpp_overload_set_value @MakeOptional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional: type = class_type @optional [concrete]
// CHECK:STDOUT:   %ptr.e48: type = ptr_type %optional [concrete]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.type: type = fn_type @MakeOptional__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk: %MakeOptional__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.type: type = parameterized_class_name_type @StdOptional [concrete]
// CHECK:STDOUT:   %StdOptional.generic: %StdOptional.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %tuple.type.026: type = tuple_type (%T.67d) [symbolic]
// CHECK:STDOUT:   %.a2d: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.026} [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %StdOptional.476: type = class_type @StdOptional, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %uninit.37a: %.a2d = uninitialized_value [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %StdOptional.val.18b: %StdOptional.476 = struct_value (%int_1.5c2, %uninit.37a) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.type.867: type = fn_type @StdOptional.Some, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.ed3: %StdOptional.Some.type.867 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %StdOptional.92e: type = class_type @StdOptional, @StdOptional(%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %StdOptional.Some.type.051: type = fn_type @StdOptional.Some, @StdOptional(%i32) [concrete]
// CHECK:STDOUT:   %StdOptional.Some.415: %StdOptional.Some.type.051 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %StdOptional.val.7e8: %StdOptional.92e = struct_value (%int_1.5c2, %uninit.96b) [concrete]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.type: type = cpp_overload_set_type @optional.has_value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.value: %optional.has_value.cpp_overload_set.type = cpp_overload_set_value @optional.has_value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %has_value__carbon_thunk.type: type = fn_type @has_value__carbon_thunk [concrete]
// CHECK:STDOUT:   %has_value__carbon_thunk: %has_value__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %optional.value.cpp_overload_set.type: type = cpp_overload_set_type @optional.value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.value.cpp_overload_set.value: %optional.value.cpp_overload_set.type = cpp_overload_set_value @optional.value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %value__carbon_thunk.type: type = fn_type @value__carbon_thunk [concrete]
// CHECK:STDOUT:   %value__carbon_thunk: %value__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %StdOptional.Some.415, @StdOptional.Some(%i32) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.775: %Copy.type = facet_value %StdOptional.92e, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.946: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.775) [concrete]
// CHECK:STDOUT:   %.cb2: type = fn_type_with_self_type %Copy.WithSelf.Op.type.946, %Copy.facet.775 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %StdOptional.val.7e8, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.178: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.178) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet.178 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.2a1: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014 [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.183: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.79d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .MakeOptional = %MakeOptional.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.value: %MakeOptional.cpp_overload_set.type = cpp_overload_set_value @MakeOptional.cpp_overload_set [concrete = constants.%MakeOptional.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.decl: %MakeOptional__carbon_thunk.type = fn_decl @MakeOptional__carbon_thunk [concrete = constants.%MakeOptional__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.StdOptional: %StdOptional.type = import_ref Core//prelude/types/cpp/sum, StdOptional, loaded [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %Core.import_ref.457: @StdOptional.%StdOptional.Some.type (%StdOptional.Some.type.867) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.Some (constants.%StdOptional.Some.ed3)]
// CHECK:STDOUT:   %Core.import_ref.7768c: @StdOptional.%StdOptional (%StdOptional.476) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.val (constants.%StdOptional.val.18b)]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.value: %optional.has_value.cpp_overload_set.type = cpp_overload_set_value @optional.has_value.cpp_overload_set [concrete = constants.%optional.has_value.cpp_overload_set.value]
// CHECK:STDOUT:   %has_value__carbon_thunk.decl: %has_value__carbon_thunk.type = fn_decl @has_value__carbon_thunk [concrete = constants.%has_value__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %optional.value.cpp_overload_set.value: %optional.value.cpp_overload_set.type = cpp_overload_set_value @optional.value.cpp_overload_set [concrete = constants.%optional.value.cpp_overload_set.value]
// CHECK:STDOUT:   %value__carbon_thunk.decl: %value__carbon_thunk.type = fn_decl @value__carbon_thunk [concrete = constants.%value__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc8_17 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc8_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc8: Core.Form = init_form %i32.loc8_17 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc8_9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%n.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeOptional.ref: %MakeOptional.cpp_overload_set.type = name_ref MakeOptional, imports.%MakeOptional.cpp_overload_set.value [concrete = constants.%MakeOptional.cpp_overload_set.value]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc9_45.1: ref %optional = temporary_storage
// CHECK:STDOUT:   %addr.loc9_45.1: %ptr.e48 = addr_of %.loc9_45.1
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeOptional__carbon_thunk.decl(%n.ref, %addr.loc9_45.1)
// CHECK:STDOUT:   %.loc9_45.2: init %optional to %.loc9_45.1 = mark_in_place_init %MakeOptional__carbon_thunk.call
// CHECK:STDOUT:   %.loc9_45.3: ref %optional = temporary %.loc9_45.1, %.loc9_45.2
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %StdOptional.ref: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %.loc9_45.4: %optional = acquire_value %.loc9_45.3
// CHECK:STDOUT:   %.loc9_45.5: ref %StdOptional.92e = temporary_storage
// CHECK:STDOUT:   %has_value.ref: %optional.has_value.cpp_overload_set.type = name_ref has_value, imports.%optional.has_value.cpp_overload_set.value [concrete = constants.%optional.has_value.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc9_45.1: <bound method> = bound_method %.loc9_45.4, %has_value.ref
// CHECK:STDOUT:   %.loc9_45.6: ref bool = temporary_storage
// CHECK:STDOUT:   %addr.loc9_45.2: %ptr.bb2 = addr_of %.loc9_45.6
// CHECK:STDOUT:   %has_value__carbon_thunk.call: init %empty_tuple.type = call imports.%has_value__carbon_thunk.decl(%.loc9_45.4, %addr.loc9_45.2)
// CHECK:STDOUT:   %.loc9_45.7: init bool to %.loc9_45.6 = mark_in_place_init %has_value__carbon_thunk.call
// CHECK:STDOUT:   %.loc9_45.8: ref bool = temporary %.loc9_45.6, %.loc9_45.7
// CHECK:STDOUT:   %.loc9_45.9: bool = acquire_value %.loc9_45.8
// CHECK:STDOUT:   if %.loc9_45.9 br !.loc9_45.1 else br !.loc9_45.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_45.1:
// CHECK:STDOUT:   %value.ref: %optional.value.cpp_overload_set.type = name_ref value, imports.%optional.value.cpp_overload_set.value [concrete = constants.%optional.value.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc9_45.2: <bound method> = bound_method %.loc9_45.4, %value.ref
// CHECK:STDOUT:   %value__carbon_thunk.call: ref %const.003 = call imports.%value__carbon_thunk.decl(%.loc9_45.4)
// CHECK:STDOUT:   %.loc9_45.10: %StdOptional.Some.type.051 = specific_constant imports.%Core.import_ref.457, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.Some.415]
// CHECK:STDOUT:   %Some.ref: %StdOptional.Some.type.051 = name_ref Some, %.loc9_45.10 [concrete = constants.%StdOptional.Some.415]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %Some.ref, @StdOptional.Some(constants.%i32) [concrete = constants.%StdOptional.Some.specific_fn]
// CHECK:STDOUT:   %.loc9_45.11: ref %StdOptional.92e = splice_block %.loc9_45.5 {}
// CHECK:STDOUT:   %.loc9_45.12: ref %i32 = as_compatible %value__carbon_thunk.call
// CHECK:STDOUT:   %.loc9_45.13: ref %i32 = converted %value__carbon_thunk.call, %.loc9_45.12
// CHECK:STDOUT:   %.loc9_45.14: %i32 = acquire_value %.loc9_45.13
// CHECK:STDOUT:   %StdOptional.Some.call: init %StdOptional.92e to %.loc9_45.11 = call %StdOptional.Some.specific_fn(%.loc9_45.14)
// CHECK:STDOUT:   assign %.loc9_45.5, %StdOptional.Some.call
// CHECK:STDOUT:   br !.loc9_45.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_45.2:
// CHECK:STDOUT:   %.loc9_45.15: %StdOptional.92e = specific_constant imports.%Core.import_ref.7768c, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   %None.ref: %StdOptional.92e = name_ref None, %.loc9_45.15 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc9_45: %.cb2 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc9_45.3: <bound method> = bound_method %None.ref, %impl.elem0.loc9_45 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc9_45.16: ref %StdOptional.92e = splice_block %.loc9_45.5 {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %StdOptional.92e to %.loc9_45.16 = call %bound_method.loc9_45.3(%None.ref) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   assign %.loc9_45.5, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   br !.loc9_45.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_45.3:
// CHECK:STDOUT:   %.loc9_45.17: %StdOptional.92e = acquire_value %.loc9_45.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %.loc9_18: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete = constants.%.d4d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc9: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc9_46.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc9_46.1: <bound method> = bound_method %int_0.loc9, %impl.elem0.loc9_46.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4]
// CHECK:STDOUT:   %specific_fn.loc9_46.1: <specific function> = specific_function %impl.elem0.loc9_46.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc9_46.2: <bound method> = bound_method %int_0.loc9, %specific_fn.loc9_46.1 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %u1 = call %bound_method.loc9_46.2(%int_0.loc9) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc9_46.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc9_46.2: %u1 = converted %int_0.loc9, %.loc9_46.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc9_46.3: ref %u1 = class_element_access %.loc9_45.17, element0
// CHECK:STDOUT:   %impl.elem0.loc9_46.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc9_46.3: <bound method> = bound_method %.loc9_46.2, %impl.elem0.loc9_46.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc9_46.2: <specific function> = specific_function %impl.elem0.loc9_46.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc9_46.4: <bound method> = bound_method %.loc9_46.2, %specific_fn.loc9_46.2 [concrete = constants.%bound_method.183]
// CHECK:STDOUT:   %.loc9_46.4: %u1 = acquire_value %.loc9_46.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc9_46.4(%.loc9_46.2, %.loc9_46.4)
// CHECK:STDOUT:   %.loc9_46.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc9_46.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc9_46.5
// CHECK:STDOUT:   if %.loc9_46.6 br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then:
// CHECK:STDOUT:   %.loc9_46.7: ref %.ece = class_element_access %.loc9_45.17, element1
// CHECK:STDOUT:   %.loc9_46.8: ref %tuple.type.294 = class_element_access %.loc9_46.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc9_46.8, element0
// CHECK:STDOUT:   %.loc9_46.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i32.loc9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: %i32 = wrapper_binding v, %.loc9_46.9
// CHECK:STDOUT:   %v.ref: %i32 = name_ref v, %v
// CHECK:STDOUT:   %impl.elem0.loc10: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc10_12.1: <bound method> = bound_method %v.ref, %impl.elem0.loc10
// CHECK:STDOUT:   %specific_fn.loc10: <specific function> = specific_function %impl.elem0.loc10, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_12.2: <bound method> = bound_method %v.ref, %specific_fn.loc10
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc10_12.2(%v.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else:
// CHECK:STDOUT:   %int_0.loc12: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc12_11.1: <bound method> = bound_method %int_0.loc12, %impl.elem0.loc12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6]
// CHECK:STDOUT:   %specific_fn.loc12: <specific function> = specific_function %impl.elem0.loc12, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc12_11.2: <bound method> = bound_method %int_0.loc12, %specific_fn.loc12 [concrete = constants.%bound_method.79d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12: init %i32 = call %bound_method.loc12_11.2(%int_0.loc12) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc12: init %i32 = converted %int_0.loc12, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- convert.carbon = $convert
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.type: type = parameterized_class_name_type @StdOptional [concrete]
// CHECK:STDOUT:   %StdOptional.generic: %StdOptional.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %tuple.type.026: type = tuple_type (%T.67d) [symbolic]
// CHECK:STDOUT:   %.a2d: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.026} [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %StdOptional.476: type = class_type @StdOptional, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %uninit.37a: %.a2d = uninitialized_value [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %StdOptional.val.18b: %StdOptional.476 = struct_value (%int_1.5c2, %uninit.37a) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.type.867: type = fn_type @StdOptional.Some, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.ed3: %StdOptional.Some.type.867 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %StdOptional.92e: type = class_type @StdOptional, @StdOptional(%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %StdOptional.Some.type.051: type = fn_type @StdOptional.Some, @StdOptional(%i32) [concrete]
// CHECK:STDOUT:   %StdOptional.Some.415: %StdOptional.Some.type.051 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %StdOptional.val.7e8: %StdOptional.92e = struct_value (%int_1.5c2, %uninit.96b) [concrete]
// CHECK:STDOUT:   %pattern_type.f65: type = pattern_type %StdOptional.92e [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.f65 = value_binding_pattern s [concrete]
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.type: type = cpp_overload_set_type @MakeOptional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.value: %MakeOptional.cpp_overload_set.type = cpp_overload_set_value @MakeOptional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional: type = class_type @optional [concrete]
// CHECK:STDOUT:   %ptr.e48: type = ptr_type %optional [concrete]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.type: type = fn_type @MakeOptional__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk: %MakeOptional__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.type: type = cpp_overload_set_type @optional.has_value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.value: %optional.has_value.cpp_overload_set.type = cpp_overload_set_value @optional.has_value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %has_value__carbon_thunk.type: type = fn_type @has_value__carbon_thunk [concrete]
// CHECK:STDOUT:   %has_value__carbon_thunk: %has_value__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %optional.value.cpp_overload_set.type: type = cpp_overload_set_type @optional.value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.value.cpp_overload_set.value: %optional.value.cpp_overload_set.type = cpp_overload_set_value @optional.value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %value__carbon_thunk.type: type = fn_type @value__carbon_thunk [concrete]
// CHECK:STDOUT:   %value__carbon_thunk: %value__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %StdOptional.Some.415, @StdOptional.Some(%i32) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.775: %Copy.type = facet_value %StdOptional.92e, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.946: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.775) [concrete]
// CHECK:STDOUT:   %.cb2: type = fn_type_with_self_type %Copy.WithSelf.Op.type.946, %Copy.facet.775 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %StdOptional.val.7e8, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %none.patt: %pattern_type.f65 = value_binding_pattern none [concrete]
// CHECK:STDOUT:   %Take.cpp_overload_set.type: type = cpp_overload_set_type @Take.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Take.cpp_overload_set.value: %Take.cpp_overload_set.type = cpp_overload_set_value @Take.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Take__carbon_thunk.type: type = fn_type @Take__carbon_thunk [concrete]
// CHECK:STDOUT:   %Take__carbon_thunk: %Take__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %optional.optional.cpp_overload_set.type: type = cpp_overload_set_type @optional.optional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.optional.cpp_overload_set.value: %optional.optional.cpp_overload_set.type = cpp_overload_set_value @optional.optional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional__carbon_thunk.type: type = fn_type @optional__carbon_thunk [concrete]
// CHECK:STDOUT:   %optional__carbon_thunk: %optional__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.2a1: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.183: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.type: type = cpp_overload_set_type @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.type: type = fn_type @emplace__carbon_thunk [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk: %emplace__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.type: type = cpp_overload_set_type @TakeRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.value: %TakeRef.cpp_overload_set.type = cpp_overload_set_value @TakeRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.333: type = const_type %optional [concrete]
// CHECK:STDOUT:   %ptr.39a: type = ptr_type %const.333 [concrete]
// CHECK:STDOUT:   %TakeRef__carbon_thunk.type: type = fn_type @TakeRef__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakeRef__carbon_thunk: %TakeRef__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.7bd: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.651: %Int.as.AddWith.impl.Op.type.7bd = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.3ca: <witness> = impl_witness imports.%AddWith.impl_witness_table.6b9, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c3c: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.3ca) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.80c: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c3c) [concrete]
// CHECK:STDOUT:   %.f5a: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.80c, %AddWith.facet.c3c [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.73f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.2f9: %Int.as.AddWith.impl.Op.type.73f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.1d6: <specific function> = specific_function %Int.as.AddWith.impl.Op.2f9, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .MakeOptional = %MakeOptional.cpp_overload_set.value
// CHECK:STDOUT:     .Take = %Take.cpp_overload_set.value
// CHECK:STDOUT:     .TakeRef = %TakeRef.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .StdOptional = %Core.StdOptional
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.StdOptional: %StdOptional.type = import_ref Core//prelude/types/cpp/sum, StdOptional, loaded [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %Core.import_ref.457: @StdOptional.%StdOptional.Some.type (%StdOptional.Some.type.867) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.Some (constants.%StdOptional.Some.ed3)]
// CHECK:STDOUT:   %Core.import_ref.7768c: @StdOptional.%StdOptional (%StdOptional.476) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.val (constants.%StdOptional.val.18b)]
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.value: %MakeOptional.cpp_overload_set.type = cpp_overload_set_value @MakeOptional.cpp_overload_set [concrete = constants.%MakeOptional.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.decl: %MakeOptional__carbon_thunk.type = fn_decl @MakeOptional__carbon_thunk [concrete = constants.%MakeOptional__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.value: %optional.has_value.cpp_overload_set.type = cpp_overload_set_value @optional.has_value.cpp_overload_set [concrete = constants.%optional.has_value.cpp_overload_set.value]
// CHECK:STDOUT:   %has_value__carbon_thunk.decl: %has_value__carbon_thunk.type = fn_decl @has_value__carbon_thunk [concrete = constants.%has_value__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %optional.value.cpp_overload_set.value: %optional.value.cpp_overload_set.type = cpp_overload_set_value @optional.value.cpp_overload_set [concrete = constants.%optional.value.cpp_overload_set.value]
// CHECK:STDOUT:   %value__carbon_thunk.decl: %value__carbon_thunk.type = fn_decl @value__carbon_thunk [concrete = constants.%value__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.69bc: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69bc), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Take.cpp_overload_set.value: %Take.cpp_overload_set.type = cpp_overload_set_value @Take.cpp_overload_set [concrete = constants.%Take.cpp_overload_set.value]
// CHECK:STDOUT:   %Take__carbon_thunk.decl: %Take__carbon_thunk.type = fn_decl @Take__carbon_thunk [concrete = constants.%Take__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %optional.optional.cpp_overload_set.value: %optional.optional.cpp_overload_set.type = cpp_overload_set_value @optional.optional.cpp_overload_set [concrete = constants.%optional.optional.cpp_overload_set.value]
// CHECK:STDOUT:   %optional__carbon_thunk.decl: %optional__carbon_thunk.type = fn_decl @optional__carbon_thunk [concrete = constants.%optional__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %emplace__carbon_thunk.decl: %emplace__carbon_thunk.type = fn_decl @emplace__carbon_thunk [concrete = constants.%emplace__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.value: %TakeRef.cpp_overload_set.type = cpp_overload_set_value @TakeRef.cpp_overload_set [concrete = constants.%TakeRef.cpp_overload_set.value]
// CHECK:STDOUT:   %TakeRef__carbon_thunk.decl: %TakeRef__carbon_thunk.type = fn_decl @TakeRef__carbon_thunk [concrete = constants.%TakeRef__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.efa: @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.7bd) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.651)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.6b9 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.efa), @Int.as.AddWith.impl.3ed [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %H.decl: %H.type = fn_decl @H [concrete = constants.%H] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc11_17 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc11_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11: Core.Form = init_form %i32.loc11_17 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc11_9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @H(%n.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc12: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeOptional.ref: %MakeOptional.cpp_overload_set.type = name_ref MakeOptional, imports.%MakeOptional.cpp_overload_set.value [concrete = constants.%MakeOptional.cpp_overload_set.value]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc12_62.1: ref %optional = temporary_storage
// CHECK:STDOUT:   %addr.loc12_62.1: %ptr.e48 = addr_of %.loc12_62.1
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeOptional__carbon_thunk.decl(%n.ref, %addr.loc12_62.1)
// CHECK:STDOUT:   %.loc12_62.2: init %optional to %.loc12_62.1 = mark_in_place_init %MakeOptional__carbon_thunk.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %StdOptional.ref.loc12_62: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc12_62: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %.loc12_62.3: ref %optional = temporary %.loc12_62.1, %.loc12_62.2
// CHECK:STDOUT:   %.loc12_62.4: %optional = acquire_value %.loc12_62.3
// CHECK:STDOUT:   %.loc12_62.5: ref %StdOptional.92e = temporary_storage
// CHECK:STDOUT:   %has_value.ref: %optional.has_value.cpp_overload_set.type = name_ref has_value, imports.%optional.has_value.cpp_overload_set.value [concrete = constants.%optional.has_value.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc12_62.1: <bound method> = bound_method %.loc12_62.4, %has_value.ref
// CHECK:STDOUT:   %.loc12_62.6: ref bool = temporary_storage
// CHECK:STDOUT:   %addr.loc12_62.2: %ptr.bb2 = addr_of %.loc12_62.6
// CHECK:STDOUT:   %has_value__carbon_thunk.call: init %empty_tuple.type = call imports.%has_value__carbon_thunk.decl(%.loc12_62.4, %addr.loc12_62.2)
// CHECK:STDOUT:   %.loc12_62.7: init bool to %.loc12_62.6 = mark_in_place_init %has_value__carbon_thunk.call
// CHECK:STDOUT:   %.loc12_62.8: ref bool = temporary %.loc12_62.6, %.loc12_62.7
// CHECK:STDOUT:   %.loc12_62.9: bool = acquire_value %.loc12_62.8
// CHECK:STDOUT:   if %.loc12_62.9 br !.loc12_62.1 else br !.loc12_62.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_62.1:
// CHECK:STDOUT:   %value.ref: %optional.value.cpp_overload_set.type = name_ref value, imports.%optional.value.cpp_overload_set.value [concrete = constants.%optional.value.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc12_62.2: <bound method> = bound_method %.loc12_62.4, %value.ref
// CHECK:STDOUT:   %value__carbon_thunk.call: ref %const.003 = call imports.%value__carbon_thunk.decl(%.loc12_62.4)
// CHECK:STDOUT:   %.loc12_62.10: %StdOptional.Some.type.051 = specific_constant imports.%Core.import_ref.457, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.Some.415]
// CHECK:STDOUT:   %Some.ref: %StdOptional.Some.type.051 = name_ref Some, %.loc12_62.10 [concrete = constants.%StdOptional.Some.415]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %Some.ref, @StdOptional.Some(constants.%i32) [concrete = constants.%StdOptional.Some.specific_fn]
// CHECK:STDOUT:   %.loc12_62.11: ref %StdOptional.92e = splice_block %.loc12_62.5 {}
// CHECK:STDOUT:   %.loc12_62.12: ref %i32 = as_compatible %value__carbon_thunk.call
// CHECK:STDOUT:   %.loc12_62.13: ref %i32 = converted %value__carbon_thunk.call, %.loc12_62.12
// CHECK:STDOUT:   %.loc12_62.14: %i32 = acquire_value %.loc12_62.13
// CHECK:STDOUT:   %StdOptional.Some.call: init %StdOptional.92e to %.loc12_62.11 = call %StdOptional.Some.specific_fn(%.loc12_62.14)
// CHECK:STDOUT:   assign %.loc12_62.5, %StdOptional.Some.call
// CHECK:STDOUT:   br !.loc12_62.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_62.2:
// CHECK:STDOUT:   %.loc12_62.15: %StdOptional.92e = specific_constant imports.%Core.import_ref.7768c, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   %None.ref.loc12: %StdOptional.92e = name_ref None, %.loc12_62.15 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc12: %.cb2 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc12_62.3: <bound method> = bound_method %None.ref.loc12, %impl.elem0.loc12 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc12_62.16: ref %StdOptional.92e = splice_block %.loc12_62.5 {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %StdOptional.92e to %.loc12_62.16 = call %bound_method.loc12_62.3(%None.ref.loc12) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   assign %.loc12_62.5, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   br !.loc12_62.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_62.3:
// CHECK:STDOUT:   %.loc12_62.17: %StdOptional.92e = acquire_value %.loc12_62.5
// CHECK:STDOUT:   %.loc12_62.18: %StdOptional.92e = converted %.loc12_62.2, %.loc12_62.17
// CHECK:STDOUT:   %.loc12_40: type = splice_block %StdOptional.loc12_40 [concrete = constants.%StdOptional.92e] {
// CHECK:STDOUT:     %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %CppCompat.ref.loc12: <namespace> = name_ref CppCompat, imports.%CppCompat.f0dbf9.1 [concrete = imports.%CppCompat.f0dbf9.1]
// CHECK:STDOUT:     %StdOptional.ref.loc12_24: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:     %i32.loc12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %StdOptional.loc12_40: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: %StdOptional.92e = wrapper_binding s, %.loc12_62.18
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.f65 = value_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ref.loc14: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %CppCompat.ref.loc14: <namespace> = name_ref CppCompat, imports.%CppCompat.f0dbf9.1 [concrete = imports.%CppCompat.f0dbf9.1]
// CHECK:STDOUT:   %StdOptional.ref.loc14: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %i32.loc14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %StdOptional.loc14: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %.loc14: %StdOptional.92e = specific_constant imports.%Core.import_ref.7768c, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   %None.ref.loc14: %StdOptional.92e = name_ref None, %.loc14 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   %.loc13: type = splice_block %StdOptional.loc13 [concrete = constants.%StdOptional.92e] {
// CHECK:STDOUT:     %Core.ref.loc13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %CppCompat.ref.loc13: <namespace> = name_ref CppCompat, imports.%CppCompat.f0dbf9.1 [concrete = imports.%CppCompat.f0dbf9.1]
// CHECK:STDOUT:     %StdOptional.ref.loc13: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:     %i32.loc13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %StdOptional.loc13: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %none: %StdOptional.92e = wrapper_binding none, %None.ref.loc14
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %none.patt: %pattern_type.f65 = value_binding_pattern none [concrete = constants.%none.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc15_10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Take.ref.loc15_13: %Take.cpp_overload_set.type = name_ref Take, imports.%Take.cpp_overload_set.value [concrete = constants.%Take.cpp_overload_set.value]
// CHECK:STDOUT:   %s.ref.loc15_19: %StdOptional.92e = name_ref s, %s
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %StdOptional.ref.loc15_19: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc15_19: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %.loc15_19.1: ref %optional = temporary_storage
// CHECK:STDOUT:   %optional.ref.loc15_19: %optional.optional.cpp_overload_set.type = name_ref optional, imports.%optional.optional.cpp_overload_set.value [concrete = constants.%optional.optional.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc15_19.2: ref %optional = splice_block %.loc15_19.1 {}
// CHECK:STDOUT:   %addr.loc15_19.1: %ptr.e48 = addr_of %.loc15_19.2
// CHECK:STDOUT:   %optional__carbon_thunk.call.loc15_19: init %empty_tuple.type = call imports.%optional__carbon_thunk.decl(%addr.loc15_19.1)
// CHECK:STDOUT:   %.loc15_19.3: init %optional to %.loc15_19.2 = mark_in_place_init %optional__carbon_thunk.call.loc15_19
// CHECK:STDOUT:   assign %.loc15_19.1, %.loc15_19.3
// CHECK:STDOUT:   %int_0.loc15_19: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc15_19.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc15_19.1: <bound method> = bound_method %int_0.loc15_19, %impl.elem0.loc15_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc15_19.1: <specific function> = specific_function %impl.elem0.loc15_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_19.2: <bound method> = bound_method %int_0.loc15_19, %specific_fn.loc15_19.1 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_19: init %u1 = call %bound_method.loc15_19.2(%int_0.loc15_19) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_19.4: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_19 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_19.5: %u1 = converted %int_0.loc15_19, %.loc15_19.4 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_19.6: ref %u1 = class_element_access %s.ref.loc15_19, element0
// CHECK:STDOUT:   %impl.elem0.loc15_19.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc15_19.3: <bound method> = bound_method %.loc15_19.5, %impl.elem0.loc15_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc15_19.2: <specific function> = specific_function %impl.elem0.loc15_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc15_19.4: <bound method> = bound_method %.loc15_19.5, %specific_fn.loc15_19.2 [concrete = constants.%bound_method.183]
// CHECK:STDOUT:   %.loc15_19.7: %u1 = acquire_value %.loc15_19.6
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc15_19: init bool = call %bound_method.loc15_19.4(%.loc15_19.5, %.loc15_19.7)
// CHECK:STDOUT:   %.loc15_19.8: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc15_19
// CHECK:STDOUT:   %.loc15_19.9: bool = converted %UInt.as.EqWith.impl.Equal.call.loc15_19, %.loc15_19.8
// CHECK:STDOUT:   if %.loc15_19.9 br !.loc15_19.1 else br !.loc15_19.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_19.1:
// CHECK:STDOUT:   %.loc15_19.10: ref %.ece = class_element_access %s.ref.loc15_19, element1
// CHECK:STDOUT:   %.loc15_19.11: ref %tuple.type.294 = class_element_access %.loc15_19.10, element0
// CHECK:STDOUT:   %tuple.elem0.loc15_19: ref %i32 = tuple_access %.loc15_19.11, element0
// CHECK:STDOUT:   %.loc15_19.12: %i32 = acquire_value %tuple.elem0.loc15_19
// CHECK:STDOUT:   %emplace.ref.loc15_19: %optional.emplace.cpp_overload_set.type = name_ref emplace, imports.%optional.emplace.cpp_overload_set.value [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc15_19.5: <bound method> = bound_method %.loc15_19.1, %emplace.ref.loc15_19
// CHECK:STDOUT:   %.loc15_19.13: %optional = acquire_value %.loc15_19.1
// CHECK:STDOUT:   %impl.elem0.loc15_19.3: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc15_19.6: <bound method> = bound_method %.loc15_19.12, %impl.elem0.loc15_19.3
// CHECK:STDOUT:   %specific_fn.loc15_19.3: <specific function> = specific_function %impl.elem0.loc15_19.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_19.7: <bound method> = bound_method %.loc15_19.12, %specific_fn.loc15_19.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc15_19: init %i32 = call %bound_method.loc15_19.7(%.loc15_19.12)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc15_19.2: %ptr.a17 = addr_of %args.var.1
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc15_19: ref %i32 = call imports.%emplace__carbon_thunk.decl(%.loc15_19.13, %addr.loc15_19.2)
// CHECK:STDOUT:   br !.loc15_19.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_19.2:
// CHECK:STDOUT:   br !.loc15_19.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_19.3:
// CHECK:STDOUT:   %.loc15_19.14: %optional = acquire_value %.loc15_19.1
// CHECK:STDOUT:   %.loc15_19.15: %optional = converted %s.ref.loc15_19, %.loc15_19.14
// CHECK:STDOUT:   %.loc15_19.16: ref %optional = value_as_ref %.loc15_19.15
// CHECK:STDOUT:   %addr.loc15_20: %ptr.e48 = addr_of %.loc15_19.16
// CHECK:STDOUT:   %Take__carbon_thunk.call.loc15_20: init %i32 = call imports.%Take__carbon_thunk.decl(%addr.loc15_20)
// CHECK:STDOUT:   %Cpp.ref.loc15_24: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakeRef.ref: %TakeRef.cpp_overload_set.type = name_ref TakeRef, imports.%TakeRef.cpp_overload_set.value [concrete = constants.%TakeRef.cpp_overload_set.value]
// CHECK:STDOUT:   %s.ref.loc15_36: %StdOptional.92e = name_ref s, %s
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %StdOptional.ref.loc15_36: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc15_36: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %.loc15_36.1: ref %optional = temporary_storage
// CHECK:STDOUT:   %optional.ref.loc15_36: %optional.optional.cpp_overload_set.type = name_ref optional, imports.%optional.optional.cpp_overload_set.value [concrete = constants.%optional.optional.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc15_36.2: ref %optional = splice_block %.loc15_36.1 {}
// CHECK:STDOUT:   %addr.loc15_36.1: %ptr.e48 = addr_of %.loc15_36.2
// CHECK:STDOUT:   %optional__carbon_thunk.call.loc15_36: init %empty_tuple.type = call imports.%optional__carbon_thunk.decl(%addr.loc15_36.1)
// CHECK:STDOUT:   %.loc15_36.3: init %optional to %.loc15_36.2 = mark_in_place_init %optional__carbon_thunk.call.loc15_36
// CHECK:STDOUT:   assign %.loc15_36.1, %.loc15_36.3
// CHECK:STDOUT:   %int_0.loc15_36: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc15_36.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc15_36.1: <bound method> = bound_method %int_0.loc15_36, %impl.elem0.loc15_36.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc15_36.1: <specific function> = specific_function %impl.elem0.loc15_36.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_36.2: <bound method> = bound_method %int_0.loc15_36, %specific_fn.loc15_36.1 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_36: init %u1 = call %bound_method.loc15_36.2(%int_0.loc15_36) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_36.4: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_36 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_36.5: %u1 = converted %int_0.loc15_36, %.loc15_36.4 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_36.6: ref %u1 = class_element_access %s.ref.loc15_36, element0
// CHECK:STDOUT:   %impl.elem0.loc15_36.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc15_36.3: <bound method> = bound_method %.loc15_36.5, %impl.elem0.loc15_36.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc15_36.2: <specific function> = specific_function %impl.elem0.loc15_36.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc15_36.4: <bound method> = bound_method %.loc15_36.5, %specific_fn.loc15_36.2 [concrete = constants.%bound_method.183]
// CHECK:STDOUT:   %.loc15_36.7: %u1 = acquire_value %.loc15_36.6
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc15_36: init bool = call %bound_method.loc15_36.4(%.loc15_36.5, %.loc15_36.7)
// CHECK:STDOUT:   %.loc15_36.8: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc15_36
// CHECK:STDOUT:   %.loc15_36.9: bool = converted %UInt.as.EqWith.impl.Equal.call.loc15_36, %.loc15_36.8
// CHECK:STDOUT:   if %.loc15_36.9 br !.loc15_36.1 else br !.loc15_36.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_36.1:
// CHECK:STDOUT:   %.loc15_36.10: ref %.ece = class_element_access %s.ref.loc15_36, element1
// CHECK:STDOUT:   %.loc15_36.11: ref %tuple.type.294 = class_element_access %.loc15_36.10, element0
// CHECK:STDOUT:   %tuple.elem0.loc15_36: ref %i32 = tuple_access %.loc15_36.11, element0
// CHECK:STDOUT:   %.loc15_36.12: %i32 = acquire_value %tuple.elem0.loc15_36
// CHECK:STDOUT:   %emplace.ref.loc15_36: %optional.emplace.cpp_overload_set.type = name_ref emplace, imports.%optional.emplace.cpp_overload_set.value [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc15_36.5: <bound method> = bound_method %.loc15_36.1, %emplace.ref.loc15_36
// CHECK:STDOUT:   %.loc15_36.13: %optional = acquire_value %.loc15_36.1
// CHECK:STDOUT:   %impl.elem0.loc15_36.3: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc15_36.6: <bound method> = bound_method %.loc15_36.12, %impl.elem0.loc15_36.3
// CHECK:STDOUT:   %specific_fn.loc15_36.3: <specific function> = specific_function %impl.elem0.loc15_36.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_36.7: <bound method> = bound_method %.loc15_36.12, %specific_fn.loc15_36.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc15_36: init %i32 = call %bound_method.loc15_36.7(%.loc15_36.12)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc15_36.2: %ptr.a17 = addr_of %args.var.2
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc15_36: ref %i32 = call imports.%emplace__carbon_thunk.decl(%.loc15_36.13, %addr.loc15_36.2)
// CHECK:STDOUT:   br !.loc15_36.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_36.2:
// CHECK:STDOUT:   br !.loc15_36.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_36.3:
// CHECK:STDOUT:   %.loc15_36.14: %optional = acquire_value %.loc15_36.1
// CHECK:STDOUT:   %.loc15_36.15: %optional = converted %s.ref.loc15_36, %.loc15_36.14
// CHECK:STDOUT:   %.loc15_36.16: ref %optional = value_as_ref %.loc15_36.15
// CHECK:STDOUT:   %addr.loc15_37: %ptr.e48 = addr_of %.loc15_36.16
// CHECK:STDOUT:   %.loc15_37.1: %ptr.39a = as_compatible %addr.loc15_37
// CHECK:STDOUT:   %.loc15_37.2: %ptr.39a = converted %addr.loc15_37, %.loc15_37.1
// CHECK:STDOUT:   %TakeRef__carbon_thunk.call: init %i32 = call imports.%TakeRef__carbon_thunk.decl(%.loc15_37.2)
// CHECK:STDOUT:   %impl.elem1.loc15_22: %.f5a = impl_witness_access constants.%AddWith.impl_witness.3ca, element1 [concrete = constants.%Int.as.AddWith.impl.Op.2f9]
// CHECK:STDOUT:   %bound_method.loc15_22.1: <bound method> = bound_method %Take__carbon_thunk.call.loc15_20, %impl.elem1.loc15_22
// CHECK:STDOUT:   %specific_fn.loc15_22: <specific function> = specific_function %impl.elem1.loc15_22, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc15_22.2: <bound method> = bound_method %Take__carbon_thunk.call.loc15_20, %specific_fn.loc15_22
// CHECK:STDOUT:   %.loc15_20.1: %i32 = value_of_initializer %Take__carbon_thunk.call.loc15_20
// CHECK:STDOUT:   %.loc15_20.2: %i32 = converted %Take__carbon_thunk.call.loc15_20, %.loc15_20.1
// CHECK:STDOUT:   %.loc15_37.3: %i32 = value_of_initializer %TakeRef__carbon_thunk.call
// CHECK:STDOUT:   %.loc15_37.4: %i32 = converted %TakeRef__carbon_thunk.call, %.loc15_37.3
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc15_22: init %i32 = call %bound_method.loc15_22.2(%.loc15_20.2, %.loc15_37.4)
// CHECK:STDOUT:   %Cpp.ref.loc15_41: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Take.ref.loc15_44: %Take.cpp_overload_set.type = name_ref Take, imports.%Take.cpp_overload_set.value [concrete = constants.%Take.cpp_overload_set.value]
// CHECK:STDOUT:   %none.ref: %StdOptional.92e = name_ref none, %none
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %StdOptional.ref.loc15_50: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc15_50: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %.loc15_50.1: ref %optional = temporary_storage
// CHECK:STDOUT:   %optional.ref.loc15_50: %optional.optional.cpp_overload_set.type = name_ref optional, imports.%optional.optional.cpp_overload_set.value [concrete = constants.%optional.optional.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc15_50.2: ref %optional = splice_block %.loc15_50.1 {}
// CHECK:STDOUT:   %addr.loc15_50.1: %ptr.e48 = addr_of %.loc15_50.2
// CHECK:STDOUT:   %optional__carbon_thunk.call.loc15_50: init %empty_tuple.type = call imports.%optional__carbon_thunk.decl(%addr.loc15_50.1)
// CHECK:STDOUT:   %.loc15_50.3: init %optional to %.loc15_50.2 = mark_in_place_init %optional__carbon_thunk.call.loc15_50
// CHECK:STDOUT:   assign %.loc15_50.1, %.loc15_50.3
// CHECK:STDOUT:   %int_0.loc15_50: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc15_50.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc15_50.1: <bound method> = bound_method %int_0.loc15_50, %impl.elem0.loc15_50.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc15_50.1: <specific function> = specific_function %impl.elem0.loc15_50.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_50.2: <bound method> = bound_method %int_0.loc15_50, %specific_fn.loc15_50.1 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_50: init %u1 = call %bound_method.loc15_50.2(%int_0.loc15_50) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_50.4: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_50 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_50.5: %u1 = converted %int_0.loc15_50, %.loc15_50.4 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_50.6: ref %u1 = class_element_access %none.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc15_50.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc15_50.3: <bound method> = bound_method %.loc15_50.5, %impl.elem0.loc15_50.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc15_50.2: <specific function> = specific_function %impl.elem0.loc15_50.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc15_50.4: <bound method> = bound_method %.loc15_50.5, %specific_fn.loc15_50.2 [concrete = constants.%bound_method.183]
// CHECK:STDOUT:   %.loc15_50.7: %u1 = acquire_value %.loc15_50.6
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc15_50: init bool = call %bound_method.loc15_50.4(%.loc15_50.5, %.loc15_50.7)
// CHECK:STDOUT:   %.loc15_50.8: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc15_50
// CHECK:STDOUT:   %.loc15_50.9: bool = converted %UInt.as.EqWith.impl.Equal.call.loc15_50, %.loc15_50.8
// CHECK:STDOUT:   if %.loc15_50.9 br !.loc15_50.1 else br !.loc15_50.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_50.1:
// CHECK:STDOUT:   %.loc15_50.10: ref %.ece = class_element_access %none.ref, element1
// CHECK:STDOUT:   %.loc15_50.11: ref %tuple.type.294 = class_element_access %.loc15_50.10, element0
// CHECK:STDOUT:   %tuple.elem0.loc15_50: ref %i32 = tuple_access %.loc15_50.11, element0
// CHECK:STDOUT:   %.loc15_50.12: %i32 = acquire_value %tuple.elem0.loc15_50
// CHECK:STDOUT:   %emplace.ref.loc15_50: %optional.emplace.cpp_overload_set.type = name_ref emplace, imports.%optional.emplace.cpp_overload_set.value [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc15_50.5: <bound method> = bound_method %.loc15_50.1, %emplace.ref.loc15_50
// CHECK:STDOUT:   %.loc15_50.13: %optional = acquire_value %.loc15_50.1
// CHECK:STDOUT:   %impl.elem0.loc15_50.3: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc15_50.6: <bound method> = bound_method %.loc15_50.12, %impl.elem0.loc15_50.3
// CHECK:STDOUT:   %specific_fn.loc15_50.3: <specific function> = specific_function %impl.elem0.loc15_50.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_50.7: <bound method> = bound_method %.loc15_50.12, %specific_fn.loc15_50.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc15_50: init %i32 = call %bound_method.loc15_50.7(%.loc15_50.12)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc15_50.2: %ptr.a17 = addr_of %args.var.3
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc15_50: ref %i32 = call imports.%emplace__carbon_thunk.decl(%.loc15_50.13, %addr.loc15_50.2)
// CHECK:STDOUT:   br !.loc15_50.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_50.2:
// CHECK:STDOUT:   br !.loc15_50.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_50.3:
// CHECK:STDOUT:   %.loc15_50.14: %optional = acquire_value %.loc15_50.1
// CHECK:STDOUT:   %.loc15_50.15: %optional = converted %none.ref, %.loc15_50.14
// CHECK:STDOUT:   %.loc15_50.16: ref %optional = value_as_ref %.loc15_50.15
// CHECK:STDOUT:   %addr.loc15_54: %ptr.e48 = addr_of %.loc15_50.16
// CHECK:STDOUT:   %Take__carbon_thunk.call.loc15_54: init %i32 = call imports.%Take__carbon_thunk.decl(%addr.loc15_54)
// CHECK:STDOUT:   %impl.elem1.loc15_39: %.f5a = impl_witness_access constants.%AddWith.impl_witness.3ca, element1 [concrete = constants.%Int.as.AddWith.impl.Op.2f9]
// CHECK:STDOUT:   %bound_method.loc15_39.1: <bound method> = bound_method %Int.as.AddWith.impl.Op.call.loc15_22, %impl.elem1.loc15_39
// CHECK:STDOUT:   %specific_fn.loc15_39: <specific function> = specific_function %impl.elem1.loc15_39, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc15_39.2: <bound method> = bound_method %Int.as.AddWith.impl.Op.call.loc15_22, %specific_fn.loc15_39
// CHECK:STDOUT:   %.loc15_22.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call.loc15_22
// CHECK:STDOUT:   %.loc15_22.2: %i32 = converted %Int.as.AddWith.impl.Op.call.loc15_22, %.loc15_22.1
// CHECK:STDOUT:   %.loc15_54.1: %i32 = value_of_initializer %Take__carbon_thunk.call.loc15_54
// CHECK:STDOUT:   %.loc15_54.2: %i32 = converted %Take__carbon_thunk.call.loc15_54, %.loc15_54.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc15_39: init %i32 = call %bound_method.loc15_39.2(%.loc15_22.2, %.loc15_54.2)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call.loc15_39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- pointer_payload.carbon = $pointer_payload
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %P.type: type = fn_type @P [concrete]
// CHECK:STDOUT:   %P: %P.type = struct_value () [concrete]
// CHECK:STDOUT:   %MakePointer.cpp_overload_set.type: type = cpp_overload_set_type @MakePointer.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakePointer.cpp_overload_set.value: %MakePointer.cpp_overload_set.type = cpp_overload_set_value @MakePointer.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional: type = class_type @optional [concrete]
// CHECK:STDOUT:   %ptr.f7e: type = ptr_type %optional [concrete]
// CHECK:STDOUT:   %MakePointer__carbon_thunk.type: type = fn_type @MakePointer__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakePointer__carbon_thunk: %MakePointer__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %T.1e3: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.6f9: type = fn_type @Optional.HasValue, @Optional(%T.1e3) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.bae: %Optional.HasValue.type.6f9 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.f86: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.3ba: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.f86) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.a44: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.203: %ptr.as.OptionalStorage.impl.Has.type.a44 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.e8f: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.fe1: %ptr.as.OptionalStorage.impl.Some.type.e8f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.4d5: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.43d: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.06d: %Destroy.type = facet_value %MaybeUnformed.3ba, (%SubobjectDestroy.lookup_impl_witness.4d5, %DestroyImpl.lookup_impl_witness.43d) [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.db5: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.e91, @ptr.as.OptionalStorage.impl(%i32) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.0bd: %OptionalStorage.type = facet_value %ptr.a17, (%OptionalStorage.impl_witness.db5) [concrete]
// CHECK:STDOUT:   %Optional.6e0: type = class_type @Optional, @Optional(%OptionalStorage.facet.0bd) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.type.034: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.0bd) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.6dc: %Optional.HasValue.type.034 = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.type: type = parameterized_class_name_type @StdOptional [concrete]
// CHECK:STDOUT:   %StdOptional.generic: %StdOptional.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.026: type = tuple_type (%T.67d) [symbolic]
// CHECK:STDOUT:   %.a2d: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.026} [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %StdOptional.476: type = class_type @StdOptional, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %uninit.37a: %.a2d = uninitialized_value [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %StdOptional.val.18b: %StdOptional.476 = struct_value (%int_1.5c2, %uninit.37a) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.type.867: type = fn_type @StdOptional.Some, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.ed3: %StdOptional.Some.type.867 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %StdOptional.c9d: type = class_type @StdOptional, @StdOptional(%Optional.6e0) [concrete]
// CHECK:STDOUT:   %pattern_type.ca8: type = pattern_type %Optional.6e0 [concrete]
// CHECK:STDOUT:   %tuple.type.d2f: type = tuple_type (%Optional.6e0) [concrete]
// CHECK:STDOUT:   %.d9e: type = custom_layout_type {size=8, align=8, .Some@0: %tuple.type.d2f} [concrete]
// CHECK:STDOUT:   %StdOptional.Some.type.c45: type = fn_type @StdOptional.Some, @StdOptional(%Optional.6e0) [concrete]
// CHECK:STDOUT:   %StdOptional.Some.e7c: %StdOptional.Some.type.c45 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.719: %.d9e = uninitialized_value [concrete]
// CHECK:STDOUT:   %StdOptional.val.ba3: %StdOptional.c9d = struct_value (%int_1.5c2, %uninit.719) [concrete]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.type: type = cpp_overload_set_type @optional.has_value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.value: %optional.has_value.cpp_overload_set.type = cpp_overload_set_value @optional.has_value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %has_value__carbon_thunk.type: type = fn_type @has_value__carbon_thunk [concrete]
// CHECK:STDOUT:   %has_value__carbon_thunk: %has_value__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %optional.value.cpp_overload_set.type: type = cpp_overload_set_type @optional.value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.value.cpp_overload_set.value: %optional.value.cpp_overload_set.type = cpp_overload_set_value @optional.value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.f38: type = const_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %value__carbon_thunk.type: type = fn_type @value__carbon_thunk [concrete]
// CHECK:STDOUT:   %value__carbon_thunk: %value__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.4da: type = pattern_type %StdOptional.c9d [concrete]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %StdOptional.Some.e7c, @StdOptional.Some(%Optional.6e0) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.06e: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.6e0)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.ac707f.2: type = facet_type <@ImplicitAs, @ImplicitAs(%T.67d)> [symbolic]
// CHECK:STDOUT:   %U.ccc: %ImplicitAs.type.ac707f.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.type.7e7: type = fn_type @const.as.ImplicitAs.impl.Convert, @const.as.ImplicitAs.impl(%T.67d, %U.ccc) [symbolic]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.64c: %const.as.ImplicitAs.impl.Convert.type.7e7 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.6e3: type = facet_type <@OptionalAs, @OptionalAs(%T.1e3)> [symbolic]
// CHECK:STDOUT:   %U.3ba: %OptionalAs.type.6e3 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.f8f: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.4be(%T.1e3, %U.3ba) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.31a: %U.as_type.as.ImplicitAs.impl.Convert.type.f8f = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.85f: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.0bd)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.type.21e: type = fn_type @T.as_type.as.OptionalAs.impl.Convert, @T.as_type.as.OptionalAs.impl(%T.1e3) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.6d0: %T.as_type.as.OptionalAs.impl.Convert.type.21e = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.impl_witness.ab4: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.3e8, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.0bd) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet: %OptionalAs.type.85f = facet_value %ptr.a17, (%OptionalAs.impl_witness.ab4) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.91f: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.cdc, @U.as_type.as.ImplicitAs.impl.4be(%OptionalStorage.facet.0bd, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.df9: %ImplicitAs.type.06e = facet_value %ptr.a17, (%ImplicitAs.impl_witness.91f) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.69c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.8b0, @const.as.ImplicitAs.impl(%Optional.6e0, %ImplicitAs.facet.df9) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.e8f: %ImplicitAs.type.06e = facet_value %const.f38, (%ImplicitAs.impl_witness.69c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.bd0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.6e0, %ImplicitAs.facet.e8f) [concrete]
// CHECK:STDOUT:   %.b0d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.bd0, %ImplicitAs.facet.e8f [concrete]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.type.482: type = fn_type @const.as.ImplicitAs.impl.Convert, @const.as.ImplicitAs.impl(%Optional.6e0, %ImplicitAs.facet.df9) [concrete]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.482: %const.as.ImplicitAs.impl.Convert.type.482 = struct_value () [concrete]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %const.as.ImplicitAs.impl.Convert.482, @const.as.ImplicitAs.impl.Convert(%Optional.6e0, %ImplicitAs.facet.df9) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.f02: %Copy.type = facet_value %StdOptional.c9d, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.042: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.f02) [concrete]
// CHECK:STDOUT:   %.a08: type = fn_type_with_self_type %Copy.WithSelf.Op.type.042, %Copy.facet.f02 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %StdOptional.val.ba3, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.ca8 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %pattern_type.e8a: type = pattern_type %tuple.type.d2f [concrete]
// CHECK:STDOUT:   %.aae: %pattern_type.e8a = tuple_pattern (%p.patt) [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.178: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.178) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet.178 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.2a1: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.be4: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.183: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.6e0: <specific function> = specific_function %Optional.HasValue.6dc, @Optional.HasValue(%OptionalStorage.facet.0bd) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %bound_method.564: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.f9d: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %bound_method.1d9: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.9c1: <witness> = impl_witness imports.%Copy.impl_witness_table.296 [concrete]
// CHECK:STDOUT:   %Copy.facet.767: %Copy.type = facet_value bool, (%Copy.impl_witness.9c1) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.93a: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.767) [concrete]
// CHECK:STDOUT:   %.41c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.93a, %Copy.facet.767 [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound: <bound method> = bound_method %false, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .MakePointer = %MakePointer.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %MakePointer.cpp_overload_set.value: %MakePointer.cpp_overload_set.type = cpp_overload_set_value @MakePointer.cpp_overload_set [concrete = constants.%MakePointer.cpp_overload_set.value]
// CHECK:STDOUT:   %MakePointer__carbon_thunk.decl: %MakePointer__carbon_thunk.type = fn_decl @MakePointer__carbon_thunk [concrete = constants.%MakePointer__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.25a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.06d)]
// CHECK:STDOUT:   %Core.import_ref.f36 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.ecb4: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.e8f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.fe1)]
// CHECK:STDOUT:   %Core.import_ref.0dc: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.a44) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.203)]
// CHECK:STDOUT:   %Core.import_ref.fbe = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.76a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.e91 = impl_witness_table (%Core.import_ref.25a, %Core.import_ref.f36, %Core.import_ref.ecb4, %Core.import_ref.0dc, %Core.import_ref.fbe, %Core.import_ref.76a), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cdf: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.6f9) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.bae)]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .StdOptional = %Core.StdOptional
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.StdOptional: %StdOptional.type = import_ref Core//prelude/types/cpp/sum, StdOptional, loaded [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %Core.import_ref.457: @StdOptional.%StdOptional.Some.type (%StdOptional.Some.type.867) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.Some (constants.%StdOptional.Some.ed3)]
// CHECK:STDOUT:   %Core.import_ref.7768: @StdOptional.%StdOptional (%StdOptional.476) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.val (constants.%StdOptional.val.18b)]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.value: %optional.has_value.cpp_overload_set.type = cpp_overload_set_value @optional.has_value.cpp_overload_set [concrete = constants.%optional.has_value.cpp_overload_set.value]
// CHECK:STDOUT:   %has_value__carbon_thunk.decl: %has_value__carbon_thunk.type = fn_decl @has_value__carbon_thunk [concrete = constants.%has_value__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %optional.value.cpp_overload_set.value: %optional.value.cpp_overload_set.type = cpp_overload_set_value @optional.value.cpp_overload_set [concrete = constants.%optional.value.cpp_overload_set.value]
// CHECK:STDOUT:   %value__carbon_thunk.decl: %value__carbon_thunk.type = fn_decl @value__carbon_thunk [concrete = constants.%value__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.16f: @const.as.ImplicitAs.impl.%const.as.ImplicitAs.impl.Convert.type (%const.as.ImplicitAs.impl.Convert.type.7e7) = import_ref Core//prelude/types/int, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @const.as.ImplicitAs.impl.%const.as.ImplicitAs.impl.Convert (constants.%const.as.ImplicitAs.impl.Convert.64c)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.8b0 = impl_witness_table (%Core.import_ref.16f), @const.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.563: @U.as_type.as.ImplicitAs.impl.4be.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.f8f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.4be.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.31a)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.cdc = impl_witness_table (%Core.import_ref.563), @U.as_type.as.ImplicitAs.impl.4be [concrete]
// CHECK:STDOUT:   %Core.import_ref.734: @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert.type (%T.as_type.as.OptionalAs.impl.Convert.type.21e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert (constants.%T.as_type.as.OptionalAs.impl.Convert.6d0)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.3e8 = impl_witness_table (%Core.import_ref.734), @T.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.9c3: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.296 = impl_witness_table (%Core.import_ref.9c3), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %P.decl: %P.type = fn_decl @P [concrete = constants.%P] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_17.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_17.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_17.2: Core.Form = init_form %.loc10_17.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc10: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @P(%n.param: %i32) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakePointer.ref: %MakePointer.cpp_overload_set.type = name_ref MakePointer, imports.%MakePointer.cpp_overload_set.value [concrete = constants.%MakePointer.cpp_overload_set.value]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc11_27.1: ref %optional = temporary_storage
// CHECK:STDOUT:   %addr.loc11_27: %ptr.f7e = addr_of %.loc11_27.1
// CHECK:STDOUT:   %MakePointer__carbon_thunk.call: init %empty_tuple.type = call imports.%MakePointer__carbon_thunk.decl(%n.ref, %addr.loc11_27)
// CHECK:STDOUT:   %.loc11_27.2: init %optional to %.loc11_27.1 = mark_in_place_init %MakePointer__carbon_thunk.call
// CHECK:STDOUT:   %.loc11_27.3: ref %optional = temporary %.loc11_27.1, %.loc11_27.2
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %OptionalStorage.facet.loc11: %OptionalStorage.type = facet_value constants.%ptr.a17, (constants.%OptionalStorage.impl_witness.db5) [concrete = constants.%OptionalStorage.facet.0bd]
// CHECK:STDOUT:   %.loc11_28.1: %OptionalStorage.type = converted constants.%ptr.a17, %OptionalStorage.facet.loc11 [concrete = constants.%OptionalStorage.facet.0bd]
// CHECK:STDOUT:   %Optional.loc11: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.0bd) [concrete = constants.%Optional.6e0]
// CHECK:STDOUT:   %StdOptional.ref: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional: type = class_type @StdOptional, @StdOptional(constants.%Optional.6e0) [concrete = constants.%StdOptional.c9d]
// CHECK:STDOUT:   %.loc11_27.4: %optional = acquire_value %.loc11_27.3
// CHECK:STDOUT:   %.loc11_28.2: ref %StdOptional.c9d = temporary_storage
// CHECK:STDOUT:   %has_value.ref: %optional.has_value.cpp_overload_set.type = name_ref has_value, imports.%optional.has_value.cpp_overload_set.value [concrete = constants.%optional.has_value.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc11_28.1: <bound method> = bound_method %.loc11_27.4, %has_value.ref
// CHECK:STDOUT:   %.loc11_28.3: ref bool = temporary_storage
// CHECK:STDOUT:   %addr.loc11_28: %ptr.bb2 = addr_of %.loc11_28.3
// CHECK:STDOUT:   %has_value__carbon_thunk.call: init %empty_tuple.type = call imports.%has_value__carbon_thunk.decl(%.loc11_27.4, %addr.loc11_28)
// CHECK:STDOUT:   %.loc11_28.4: init bool to %.loc11_28.3 = mark_in_place_init %has_value__carbon_thunk.call
// CHECK:STDOUT:   %.loc11_28.5: ref bool = temporary %.loc11_28.3, %.loc11_28.4
// CHECK:STDOUT:   %.loc11_28.6: bool = acquire_value %.loc11_28.5
// CHECK:STDOUT:   if %.loc11_28.6 br !.loc11_28.1 else br !.loc11_28.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc11_28.1:
// CHECK:STDOUT:   %value.ref: %optional.value.cpp_overload_set.type = name_ref value, imports.%optional.value.cpp_overload_set.value [concrete = constants.%optional.value.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc11_28.2: <bound method> = bound_method %.loc11_27.4, %value.ref
// CHECK:STDOUT:   %value__carbon_thunk.call: ref %const.f38 = call imports.%value__carbon_thunk.decl(%.loc11_27.4)
// CHECK:STDOUT:   %.loc11_28.7: %StdOptional.Some.type.c45 = specific_constant imports.%Core.import_ref.457, @StdOptional(constants.%Optional.6e0) [concrete = constants.%StdOptional.Some.e7c]
// CHECK:STDOUT:   %Some.ref: %StdOptional.Some.type.c45 = name_ref Some, %.loc11_28.7 [concrete = constants.%StdOptional.Some.e7c]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %Some.ref, @StdOptional.Some(constants.%Optional.6e0) [concrete = constants.%StdOptional.Some.specific_fn]
// CHECK:STDOUT:   %.loc11_28.8: ref %StdOptional.c9d = splice_block %.loc11_28.2 {}
// CHECK:STDOUT:   %impl.elem0.loc11_28.1: %.b0d = impl_witness_access constants.%ImplicitAs.impl_witness.69c, element0 [concrete = constants.%const.as.ImplicitAs.impl.Convert.482]
// CHECK:STDOUT:   %bound_method.loc11_28.3: <bound method> = bound_method %value__carbon_thunk.call, %impl.elem0.loc11_28.1
// CHECK:STDOUT:   %specific_fn.loc11: <specific function> = specific_function %impl.elem0.loc11_28.1, @const.as.ImplicitAs.impl.Convert(constants.%Optional.6e0, constants.%ImplicitAs.facet.df9) [concrete = constants.%const.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_28.4: <bound method> = bound_method %value__carbon_thunk.call, %specific_fn.loc11
// CHECK:STDOUT:   %.loc11_28.9: %const.f38 = acquire_value %value__carbon_thunk.call
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.call: init %Optional.6e0 = call %bound_method.loc11_28.4(%.loc11_28.9)
// CHECK:STDOUT:   %.loc11_28.10: init %Optional.6e0 = converted %value__carbon_thunk.call, %const.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc11_28.11: ref %Optional.6e0 = temporary_storage
// CHECK:STDOUT:   %.loc11_28.12: ref %Optional.6e0 = temporary %.loc11_28.11, %.loc11_28.10
// CHECK:STDOUT:   %.loc11_28.13: %Optional.6e0 = acquire_value %.loc11_28.12
// CHECK:STDOUT:   %StdOptional.Some.call: init %StdOptional.c9d to %.loc11_28.8 = call %StdOptional.Some.specific_fn(%.loc11_28.13)
// CHECK:STDOUT:   assign %.loc11_28.2, %StdOptional.Some.call
// CHECK:STDOUT:   br !.loc11_28.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc11_28.2:
// CHECK:STDOUT:   %.loc11_28.14: %StdOptional.c9d = specific_constant imports.%Core.import_ref.7768, @StdOptional(constants.%Optional.6e0) [concrete = constants.%StdOptional.val.ba3]
// CHECK:STDOUT:   %None.ref.loc11: %StdOptional.c9d = name_ref None, %.loc11_28.14 [concrete = constants.%StdOptional.val.ba3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc11_28.2: %.a08 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc11_28.5: <bound method> = bound_method %None.ref.loc11, %impl.elem0.loc11_28.2 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc11_28.15: ref %StdOptional.c9d = splice_block %.loc11_28.2 {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %StdOptional.c9d to %.loc11_28.15 = call %bound_method.loc11_28.5(%None.ref.loc11) [concrete = constants.%StdOptional.val.ba3]
// CHECK:STDOUT:   assign %.loc11_28.2, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   br !.loc11_28.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc11_28.3:
// CHECK:STDOUT:   %.loc11_28.16: %StdOptional.c9d = acquire_value %.loc11_28.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.ca8 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:     %.loc12_17: %pattern_type.e8a = tuple_pattern (%p.patt) [concrete = constants.%.aae]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12_40.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc12_40.1: <bound method> = bound_method %int_0, %impl.elem0.loc12_40.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4]
// CHECK:STDOUT:   %specific_fn.loc12_40.1: <specific function> = specific_function %impl.elem0.loc12_40.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc12_40.2: <bound method> = bound_method %int_0, %specific_fn.loc12_40.1 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12: init %u1 = call %bound_method.loc12_40.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_40.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_40.2: %u1 = converted %int_0, %.loc12_40.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_40.3: ref %u1 = class_element_access %.loc11_28.16, element0
// CHECK:STDOUT:   %impl.elem0.loc12_40.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc12_40.3: <bound method> = bound_method %.loc12_40.2, %impl.elem0.loc12_40.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.be4]
// CHECK:STDOUT:   %specific_fn.loc12_40.2: <specific function> = specific_function %impl.elem0.loc12_40.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc12_40.4: <bound method> = bound_method %.loc12_40.2, %specific_fn.loc12_40.2 [concrete = constants.%bound_method.183]
// CHECK:STDOUT:   %.loc12_40.4: %u1 = acquire_value %.loc12_40.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc12: init bool = call %bound_method.loc12_40.4(%.loc12_40.2, %.loc12_40.4)
// CHECK:STDOUT:   %.loc12_40.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc12
// CHECK:STDOUT:   %.loc12_40.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc12, %.loc12_40.5
// CHECK:STDOUT:   if %.loc12_40.6 br !match.case.then.loc12 else br !match.case.else.loc12
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc12:
// CHECK:STDOUT:   %.loc12_40.7: ref %.d9e = class_element_access %.loc11_28.16, element1
// CHECK:STDOUT:   %.loc12_40.8: ref %tuple.type.d2f = class_element_access %.loc12_40.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %Optional.6e0 = tuple_access %.loc12_40.8, element0
// CHECK:STDOUT:   %.loc12_40.9: %Optional.6e0 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %.loc12_37.1: type = splice_block %Optional.loc12 [concrete = constants.%Optional.6e0] {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ptr: type = ptr_type %i32.loc12 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     %OptionalStorage.facet.loc12: %OptionalStorage.type = facet_value %ptr, (constants.%OptionalStorage.impl_witness.db5) [concrete = constants.%OptionalStorage.facet.0bd]
// CHECK:STDOUT:     %.loc12_37.2: %OptionalStorage.type = converted %ptr, %OptionalStorage.facet.loc12 [concrete = constants.%OptionalStorage.facet.0bd]
// CHECK:STDOUT:     %Optional.loc12: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.0bd) [concrete = constants.%Optional.6e0]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %p: %Optional.6e0 = wrapper_binding p, %.loc12_40.9
// CHECK:STDOUT:   %p.ref: %Optional.6e0 = name_ref p, %p
// CHECK:STDOUT:   %.loc13: %Optional.HasValue.type.034 = specific_constant imports.%Core.import_ref.cdf, @Optional(constants.%OptionalStorage.facet.0bd) [concrete = constants.%Optional.HasValue.6dc]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.034 = name_ref HasValue, %.loc13 [concrete = constants.%Optional.HasValue.6dc]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %p.ref, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.0bd) [concrete = constants.%Optional.HasValue.specific_fn.6e0]
// CHECK:STDOUT:   %bound_method.loc13: <bound method> = bound_method %p.ref, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc13(%p.ref)
// CHECK:STDOUT:   return %Optional.HasValue.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc12:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.4da = expr_pattern %None.ref.loc15 in [concrete] {
// CHECK:STDOUT:       %.loc15_10.2: %StdOptional.c9d = specific_constant imports.%Core.import_ref.7768, @StdOptional(constants.%Optional.6e0) [concrete = constants.%StdOptional.val.ba3]
// CHECK:STDOUT:       %None.ref.loc15: %StdOptional.c9d = name_ref None, %.loc15_10.2 [concrete = constants.%StdOptional.val.ba3]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc15_10.1: %StdOptional.c9d = splice_block %None.ref.loc15 [concrete = constants.%StdOptional.val.ba3] {
// CHECK:STDOUT:     %.loc15_10.2: %StdOptional.c9d = specific_constant imports.%Core.import_ref.7768, @StdOptional(constants.%Optional.6e0) [concrete = constants.%StdOptional.val.ba3]
// CHECK:STDOUT:     %None.ref.loc15: %StdOptional.c9d = name_ref None, %.loc15_10.2 [concrete = constants.%StdOptional.val.ba3]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc15_16.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc15_16.1: <bound method> = bound_method %int_1, %impl.elem0.loc15_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f]
// CHECK:STDOUT:   %specific_fn.loc15_16.1: <specific function> = specific_function %impl.elem0.loc15_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_16.2: <bound method> = bound_method %int_1, %specific_fn.loc15_16.1 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15: init %u1 = call %bound_method.loc15_16.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_16.2: %u1 = converted %int_1, %.loc15_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_16.3: ref %u1 = class_element_access %.loc11_28.16, element0
// CHECK:STDOUT:   %impl.elem0.loc15_16.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc15_16.3: <bound method> = bound_method %.loc15_16.2, %impl.elem0.loc15_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.f9d]
// CHECK:STDOUT:   %specific_fn.loc15_16.2: <specific function> = specific_function %impl.elem0.loc15_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc15_16.4: <bound method> = bound_method %.loc15_16.2, %specific_fn.loc15_16.2 [concrete = constants.%bound_method.1d9]
// CHECK:STDOUT:   %.loc15_16.4: %u1 = acquire_value %.loc15_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc15: init bool = call %bound_method.loc15_16.4(%.loc15_16.2, %.loc15_16.4)
// CHECK:STDOUT:   %.loc15_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc15
// CHECK:STDOUT:   %.loc15_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc15, %.loc15_16.5
// CHECK:STDOUT:   if %.loc15_16.6 br !match.case.then.loc15 else br !match.case.else.loc15
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc15:
// CHECK:STDOUT:   %false.loc16: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc16: %.41c = impl_witness_access constants.%Copy.impl_witness.9c1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc16: <bound method> = bound_method %false.loc16, %impl.elem0.loc16 [concrete = constants.%bool.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc16: init bool = call %bound_method.loc16(%false.loc16) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc16
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc15:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %false.loc19: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc19: %.41c = impl_witness_access constants.%Copy.impl_witness.9c1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc19: <bound method> = bound_method %false.loc19, %impl.elem0.loc19 [concrete = constants.%bool.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc19: init bool = call %bound_method.loc19(%false.loc19) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_28.1(%self.param: ref %Optional.6e0) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_28.2(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- one_step_core_optional.carbon = $one_step_core_optional
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %O.type: type = fn_type @O [concrete]
// CHECK:STDOUT:   %O: %O.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.0b9: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.f57: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.8f0: %T.as_type.as.OptionalStorage.impl.Get.type.f57 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.579: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.6a5: %T.as_type.as.OptionalStorage.impl.Has.type.579 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.8f3: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.d6c: %T.as_type.as.OptionalStorage.impl.Some.type.8f3 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.a87: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.e22: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.dd6: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.75f: %Destroy.type = facet_value %DefaultOptionalStorage.0b9, (%SubobjectDestroy.lookup_impl_witness.e22, %DestroyImpl.lookup_impl_witness.dd6) [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_27.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.af2: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.625: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.e0e: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.625 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.647: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.b69, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.0cc: %Destroy.type = facet_value %DefaultOptionalStorage.af2, (%custom_witness.b80ef6.7, %DestroyImpl.impl_witness.647) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.617: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.36f, @T.as_type.as.OptionalStorage.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.fef: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.617) [concrete]
// CHECK:STDOUT:   %Optional.23a: type = class_type @Optional, @Optional(%OptionalStorage.facet.fef) [concrete]
// CHECK:STDOUT:   %pattern_type.84d: type = pattern_type %Optional.23a [concrete]
// CHECK:STDOUT:   %o.patt.1cf: %pattern_type.84d = value_binding_pattern o [concrete]
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.type: type = cpp_overload_set_type @MakeOptional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.value: %MakeOptional.cpp_overload_set.type = cpp_overload_set_value @MakeOptional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional: type = class_type @optional [concrete]
// CHECK:STDOUT:   %ptr.e48: type = ptr_type %optional [concrete]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.type: type = fn_type @MakeOptional__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk: %MakeOptional__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.type: type = parameterized_class_name_type @StdOptional [concrete]
// CHECK:STDOUT:   %StdOptional.generic: %StdOptional.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.026: type = tuple_type (%T.67d) [symbolic]
// CHECK:STDOUT:   %.a2d: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.026} [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %StdOptional.476: type = class_type @StdOptional, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %uninit.37a: %.a2d = uninitialized_value [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %StdOptional.val.18b: %StdOptional.476 = struct_value (%int_1.5c2, %uninit.37a) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.type.867: type = fn_type @StdOptional.Some, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.ed3: %StdOptional.Some.type.867 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %StdOptional.92e: type = class_type @StdOptional, @StdOptional(%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece} [concrete]
// CHECK:STDOUT:   %StdOptional.Some.type.051: type = fn_type @StdOptional.Some, @StdOptional(%i32) [concrete]
// CHECK:STDOUT:   %StdOptional.Some.415: %StdOptional.Some.type.051 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %StdOptional.val.7e8: %StdOptional.92e = struct_value (%int_1.5c2, %uninit.96b) [concrete]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.type: type = cpp_overload_set_type @optional.has_value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.value: %optional.has_value.cpp_overload_set.type = cpp_overload_set_value @optional.has_value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %has_value__carbon_thunk.type: type = fn_type @has_value__carbon_thunk [concrete]
// CHECK:STDOUT:   %has_value__carbon_thunk: %has_value__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %optional.value.cpp_overload_set.type: type = cpp_overload_set_type @optional.value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.value.cpp_overload_set.value: %optional.value.cpp_overload_set.type = cpp_overload_set_value @optional.value.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %value__carbon_thunk.type: type = fn_type @value__carbon_thunk [concrete]
// CHECK:STDOUT:   %value__carbon_thunk: %value__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn.61f: <specific function> = specific_function %StdOptional.Some.415, @StdOptional.Some(%i32) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.775: %Copy.type = facet_value %StdOptional.92e, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.946: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.775) [concrete]
// CHECK:STDOUT:   %.cb2: type = fn_type_with_self_type %Copy.WithSelf.Op.type.946, %Copy.facet.775 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %StdOptional.val.7e8, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.23c: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.23a)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.type.14d: type = fn_type @StdOptional.as.ImplicitAs.impl.Convert, @StdOptional.as.ImplicitAs.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.357: %StdOptional.as.ImplicitAs.impl.Convert.type.14d = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.type.328: type = fn_type @Optional.as.ImplicitAs.impl.Convert, @Optional.as.ImplicitAs.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.a31: %Optional.as.ImplicitAs.impl.Convert.type.328 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.56c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.4cb, @StdOptional.as.ImplicitAs.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.858: %ImplicitAs.type.23c = facet_value %StdOptional.92e, (%ImplicitAs.impl_witness.56c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.38c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.23a, %ImplicitAs.facet.858) [concrete]
// CHECK:STDOUT:   %.1f3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.38c, %ImplicitAs.facet.858 [concrete]
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.type.6d5: type = fn_type @StdOptional.as.ImplicitAs.impl.Convert, @StdOptional.as.ImplicitAs.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.4a3: %StdOptional.as.ImplicitAs.impl.Convert.type.6d5 = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %StdOptional.as.ImplicitAs.impl.Convert.4a3, @StdOptional.as.ImplicitAs.impl.Convert(%facet_value) [concrete]
// CHECK:STDOUT:   %Take.cpp_overload_set.type: type = cpp_overload_set_type @Take.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Take.cpp_overload_set.value: %Take.cpp_overload_set.type = cpp_overload_set_value @Take.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Take__carbon_thunk.type: type = fn_type @Take__carbon_thunk [concrete]
// CHECK:STDOUT:   %Take__carbon_thunk: %Take__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.f2a: type = facet_type <@ImplicitAs, @ImplicitAs(%StdOptional.92e)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.098: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.c09, @Optional.as.ImplicitAs.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.e62: %ImplicitAs.type.f2a = facet_value %Optional.23a, (%ImplicitAs.impl_witness.098) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cf5: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%StdOptional.92e, %ImplicitAs.facet.e62) [concrete]
// CHECK:STDOUT:   %.a90: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cf5, %ImplicitAs.facet.e62 [concrete]
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.type.ade: type = fn_type @Optional.as.ImplicitAs.impl.Convert, @Optional.as.ImplicitAs.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.9a4: %Optional.as.ImplicitAs.impl.Convert.type.ade = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Optional.as.ImplicitAs.impl.Convert.9a4, @Optional.as.ImplicitAs.impl.Convert(%facet_value) [concrete]
// CHECK:STDOUT:   %optional.optional.cpp_overload_set.type: type = cpp_overload_set_type @optional.optional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.optional.cpp_overload_set.value: %optional.optional.cpp_overload_set.type = cpp_overload_set_value @optional.optional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional__carbon_thunk.type: type = fn_type @optional__carbon_thunk [concrete]
// CHECK:STDOUT:   %optional__carbon_thunk: %optional__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.178: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.178) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet.178 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.2a1: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.183: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.type: type = cpp_overload_set_type @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.type: type = fn_type @emplace__carbon_thunk [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk: %emplace__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.type: type = cpp_overload_set_type @TakeRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.value: %TakeRef.cpp_overload_set.type = cpp_overload_set_value @TakeRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.333: type = const_type %optional [concrete]
// CHECK:STDOUT:   %ptr.39a: type = ptr_type %const.333 [concrete]
// CHECK:STDOUT:   %TakeRef__carbon_thunk.type: type = fn_type @TakeRef__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakeRef__carbon_thunk: %TakeRef__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.7bd: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.651: %Int.as.AddWith.impl.Op.type.7bd = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.3ca: <witness> = impl_witness imports.%AddWith.impl_witness_table.6b9, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c3c: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.3ca) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.80c: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c3c) [concrete]
// CHECK:STDOUT:   %.f5a: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.80c, %AddWith.facet.c3c [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.73f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.2f9: %Int.as.AddWith.impl.Op.type.73f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.1d6: <specific function> = specific_function %Int.as.AddWith.impl.Op.2f9, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.14: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_49 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.14: %SubobjectDestroy.WithSelf.Op.type.6870fd.14 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.14: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.14), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.053: %SubobjectDestroy.type = facet_value %Optional.23a, (%custom_witness.b80ef6.14) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.4f2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.053) [concrete]
// CHECK:STDOUT:   %Destroy.facet.bd6: %Destroy.type = facet_value %Optional.23a, (%custom_witness.b80ef6.14, %DestroyImpl.impl_witness.4f2) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .MakeOptional = %MakeOptional.cpp_overload_set.value
// CHECK:STDOUT:     .Take = %Take.cpp_overload_set.value
// CHECK:STDOUT:     .TakeRef = %TakeRef.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.75f)]
// CHECK:STDOUT:   %Core.import_ref.bce: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.a87)]
// CHECK:STDOUT:   %Core.import_ref.738: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.8f3) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.d6c)]
// CHECK:STDOUT:   %Core.import_ref.1ea: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.579) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.6a5)]
// CHECK:STDOUT:   %Core.import_ref.90c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.f57) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.8f0)]
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.36f = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.bce, %Core.import_ref.738, %Core.import_ref.1ea, %Core.import_ref.90c, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69bc: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69bc), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.4eb: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.625) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.e0e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.b69 = impl_witness_table (%Core.import_ref.4eb), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %MakeOptional.cpp_overload_set.value: %MakeOptional.cpp_overload_set.type = cpp_overload_set_value @MakeOptional.cpp_overload_set [concrete = constants.%MakeOptional.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.decl: %MakeOptional__carbon_thunk.type = fn_decl @MakeOptional__carbon_thunk [concrete = constants.%MakeOptional__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .StdOptional = %Core.StdOptional
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.StdOptional: %StdOptional.type = import_ref Core//prelude/types/cpp/sum, StdOptional, loaded [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %Core.import_ref.457: @StdOptional.%StdOptional.Some.type (%StdOptional.Some.type.867) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.Some (constants.%StdOptional.Some.ed3)]
// CHECK:STDOUT:   %Core.import_ref.7768: @StdOptional.%StdOptional (%StdOptional.476) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.val (constants.%StdOptional.val.18b)]
// CHECK:STDOUT:   %optional.has_value.cpp_overload_set.value: %optional.has_value.cpp_overload_set.type = cpp_overload_set_value @optional.has_value.cpp_overload_set [concrete = constants.%optional.has_value.cpp_overload_set.value]
// CHECK:STDOUT:   %has_value__carbon_thunk.decl: %has_value__carbon_thunk.type = fn_decl @has_value__carbon_thunk [concrete = constants.%has_value__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %optional.value.cpp_overload_set.value: %optional.value.cpp_overload_set.type = cpp_overload_set_value @optional.value.cpp_overload_set [concrete = constants.%optional.value.cpp_overload_set.value]
// CHECK:STDOUT:   %value__carbon_thunk.decl: %value__carbon_thunk.type = fn_decl @value__carbon_thunk [concrete = constants.%value__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.0d2: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/cpp/sum, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.0d2), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.cbe: @StdOptional.as.ImplicitAs.impl.%StdOptional.as.ImplicitAs.impl.Convert.type (%StdOptional.as.ImplicitAs.impl.Convert.type.14d) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.as.ImplicitAs.impl.%StdOptional.as.ImplicitAs.impl.Convert (constants.%StdOptional.as.ImplicitAs.impl.Convert.357)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.4cb = impl_witness_table (%Core.import_ref.cbe), @StdOptional.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.c27: @Optional.as.ImplicitAs.impl.%Optional.as.ImplicitAs.impl.Convert.type (%Optional.as.ImplicitAs.impl.Convert.type.328) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.ImplicitAs.impl.%Optional.as.ImplicitAs.impl.Convert (constants.%Optional.as.ImplicitAs.impl.Convert.a31)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.c09 = impl_witness_table (%Core.import_ref.c27), @Optional.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Take.cpp_overload_set.value: %Take.cpp_overload_set.type = cpp_overload_set_value @Take.cpp_overload_set [concrete = constants.%Take.cpp_overload_set.value]
// CHECK:STDOUT:   %Take__carbon_thunk.decl: %Take__carbon_thunk.type = fn_decl @Take__carbon_thunk [concrete = constants.%Take__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %optional.optional.cpp_overload_set.value: %optional.optional.cpp_overload_set.type = cpp_overload_set_value @optional.optional.cpp_overload_set [concrete = constants.%optional.optional.cpp_overload_set.value]
// CHECK:STDOUT:   %optional__carbon_thunk.decl: %optional__carbon_thunk.type = fn_decl @optional__carbon_thunk [concrete = constants.%optional__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %emplace__carbon_thunk.decl: %emplace__carbon_thunk.type = fn_decl @emplace__carbon_thunk [concrete = constants.%emplace__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.value: %TakeRef.cpp_overload_set.type = cpp_overload_set_value @TakeRef.cpp_overload_set [concrete = constants.%TakeRef.cpp_overload_set.value]
// CHECK:STDOUT:   %TakeRef__carbon_thunk.decl: %TakeRef__carbon_thunk.type = fn_decl @TakeRef__carbon_thunk [concrete = constants.%TakeRef__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.efa: @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.7bd) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.651)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.6b9 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.efa), @Int.as.AddWith.impl.3ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %O.decl: %O.type = fn_decl @O [concrete = constants.%O] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc11_17 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc11_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11: Core.Form = init_form %i32.loc11_17 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc11_9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @O(%n.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc12: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeOptional.ref: %MakeOptional.cpp_overload_set.type = name_ref MakeOptional, imports.%MakeOptional.cpp_overload_set.value [concrete = constants.%MakeOptional.cpp_overload_set.value]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc12_49.1: ref %optional = temporary_storage
// CHECK:STDOUT:   %addr.loc12_49.1: %ptr.e48 = addr_of %.loc12_49.1
// CHECK:STDOUT:   %MakeOptional__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeOptional__carbon_thunk.decl(%n.ref, %addr.loc12_49.1)
// CHECK:STDOUT:   %.loc12_49.2: init %optional to %.loc12_49.1 = mark_in_place_init %MakeOptional__carbon_thunk.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %StdOptional.ref.loc12_49.1: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc12_49.1: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %StdOptional.ref.loc12_49.2: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc12_49.2: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %.loc12_49.3: ref %optional = temporary %.loc12_49.1, %.loc12_49.2
// CHECK:STDOUT:   %.loc12_49.4: %optional = acquire_value %.loc12_49.3
// CHECK:STDOUT:   %.loc12_49.5: ref %StdOptional.92e = temporary_storage
// CHECK:STDOUT:   %has_value.ref: %optional.has_value.cpp_overload_set.type = name_ref has_value, imports.%optional.has_value.cpp_overload_set.value [concrete = constants.%optional.has_value.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc12_49.1: <bound method> = bound_method %.loc12_49.4, %has_value.ref
// CHECK:STDOUT:   %.loc12_49.6: ref bool = temporary_storage
// CHECK:STDOUT:   %addr.loc12_49.2: %ptr.bb2 = addr_of %.loc12_49.6
// CHECK:STDOUT:   %has_value__carbon_thunk.call: init %empty_tuple.type = call imports.%has_value__carbon_thunk.decl(%.loc12_49.4, %addr.loc12_49.2)
// CHECK:STDOUT:   %.loc12_49.7: init bool to %.loc12_49.6 = mark_in_place_init %has_value__carbon_thunk.call
// CHECK:STDOUT:   %.loc12_49.8: ref bool = temporary %.loc12_49.6, %.loc12_49.7
// CHECK:STDOUT:   %.loc12_49.9: bool = acquire_value %.loc12_49.8
// CHECK:STDOUT:   if %.loc12_49.9 br !.loc12_49.1 else br !.loc12_49.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_49.1:
// CHECK:STDOUT:   %value.ref: %optional.value.cpp_overload_set.type = name_ref value, imports.%optional.value.cpp_overload_set.value [concrete = constants.%optional.value.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc12_49.2: <bound method> = bound_method %.loc12_49.4, %value.ref
// CHECK:STDOUT:   %value__carbon_thunk.call: ref %const.003 = call imports.%value__carbon_thunk.decl(%.loc12_49.4)
// CHECK:STDOUT:   %.loc12_49.10: %StdOptional.Some.type.051 = specific_constant imports.%Core.import_ref.457, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.Some.415]
// CHECK:STDOUT:   %Some.ref: %StdOptional.Some.type.051 = name_ref Some, %.loc12_49.10 [concrete = constants.%StdOptional.Some.415]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %Some.ref, @StdOptional.Some(constants.%i32) [concrete = constants.%StdOptional.Some.specific_fn.61f]
// CHECK:STDOUT:   %.loc12_49.11: ref %StdOptional.92e = splice_block %.loc12_49.5 {}
// CHECK:STDOUT:   %.loc12_49.12: ref %i32 = as_compatible %value__carbon_thunk.call
// CHECK:STDOUT:   %.loc12_49.13: ref %i32 = converted %value__carbon_thunk.call, %.loc12_49.12
// CHECK:STDOUT:   %.loc12_49.14: %i32 = acquire_value %.loc12_49.13
// CHECK:STDOUT:   %StdOptional.Some.call: init %StdOptional.92e to %.loc12_49.11 = call %StdOptional.Some.specific_fn(%.loc12_49.14)
// CHECK:STDOUT:   assign %.loc12_49.5, %StdOptional.Some.call
// CHECK:STDOUT:   br !.loc12_49.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_49.2:
// CHECK:STDOUT:   %.loc12_49.15: %StdOptional.92e = specific_constant imports.%Core.import_ref.7768, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   %None.ref: %StdOptional.92e = name_ref None, %.loc12_49.15 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc12_49.1: %.cb2 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc12_49.3: <bound method> = bound_method %None.ref, %impl.elem0.loc12_49.1 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc12_49.16: ref %StdOptional.92e = splice_block %.loc12_49.5 {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %StdOptional.92e to %.loc12_49.16 = call %bound_method.loc12_49.3(%None.ref) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   assign %.loc12_49.5, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   br !.loc12_49.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_49.3:
// CHECK:STDOUT:   %.loc12_49.17: %StdOptional.92e = acquire_value %.loc12_49.5
// CHECK:STDOUT:   %impl.elem0.loc12_49.2: %.1f3 = impl_witness_access constants.%ImplicitAs.impl_witness.56c, element0 [concrete = constants.%StdOptional.as.ImplicitAs.impl.Convert.4a3]
// CHECK:STDOUT:   %bound_method.loc12_49.4: <bound method> = bound_method %.loc12_49.17, %impl.elem0.loc12_49.2
// CHECK:STDOUT:   %facet_value.loc12_49.1: %facet_type.130 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc12_49.18: %facet_type.130 = converted constants.%i32, %facet_value.loc12_49.1 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %facet_value.loc12_49.2: %facet_type.130 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc12_49.19: %facet_type.130 = converted constants.%i32, %facet_value.loc12_49.2 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %specific_fn.loc12: <specific function> = specific_function %impl.elem0.loc12_49.2, @StdOptional.as.ImplicitAs.impl.Convert(constants.%facet_value) [concrete = constants.%StdOptional.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc12_49.5: <bound method> = bound_method %.loc12_49.17, %specific_fn.loc12
// CHECK:STDOUT:   %.loc12_49.20: ref %Optional.23a = temporary_storage
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.call: init %Optional.23a to %.loc12_49.20 = call %bound_method.loc12_49.5(%.loc12_49.17)
// CHECK:STDOUT:   %.loc12_49.21: init %Optional.23a = converted %.loc12_49.17, %StdOptional.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc12_49.22: ref %Optional.23a = temporary %.loc12_49.20, %.loc12_49.21
// CHECK:STDOUT:   %.loc12_49.23: %Optional.23a = acquire_value %.loc12_49.22
// CHECK:STDOUT:   %.loc12_49.24: %Optional.23a = converted %.loc12_49.2, %.loc12_49.23
// CHECK:STDOUT:   %.loc12_27.1: type = splice_block %Optional [concrete = constants.%Optional.23a] {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %OptionalStorage.facet: %OptionalStorage.type = facet_value %i32.loc12, (constants.%OptionalStorage.impl_witness.617) [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:     %.loc12_27.2: %OptionalStorage.type = converted %i32.loc12, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.fef]
// CHECK:STDOUT:     %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.fef) [concrete = constants.%Optional.23a]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %o: %Optional.23a = wrapper_binding o, %.loc12_49.24
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %o.patt: %pattern_type.84d = value_binding_pattern o [concrete = constants.%o.patt.1cf]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc13_10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Take.ref: %Take.cpp_overload_set.type = name_ref Take, imports.%Take.cpp_overload_set.value [concrete = constants.%Take.cpp_overload_set.value]
// CHECK:STDOUT:   %o.ref.loc13_19: %Optional.23a = name_ref o, %o
// CHECK:STDOUT:   %StdOptional.ref.loc13_19.1: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc13_19.1: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %StdOptional.ref.loc13_19.2: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc13_19.2: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %impl.elem0.loc13_19.1: %.a90 = impl_witness_access constants.%ImplicitAs.impl_witness.098, element0 [concrete = constants.%Optional.as.ImplicitAs.impl.Convert.9a4]
// CHECK:STDOUT:   %bound_method.loc13_19.1: <bound method> = bound_method %o.ref.loc13_19, %impl.elem0.loc13_19.1
// CHECK:STDOUT:   %facet_value.loc13_19.1: %facet_type.130 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc13_19.1: %facet_type.130 = converted constants.%i32, %facet_value.loc13_19.1 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %facet_value.loc13_19.2: %facet_type.130 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc13_19.2: %facet_type.130 = converted constants.%i32, %facet_value.loc13_19.2 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %specific_fn.loc13_19.1: <specific function> = specific_function %impl.elem0.loc13_19.1, @Optional.as.ImplicitAs.impl.Convert(constants.%facet_value) [concrete = constants.%Optional.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_19.2: <bound method> = bound_method %o.ref.loc13_19, %specific_fn.loc13_19.1
// CHECK:STDOUT:   %.loc13_19.3: ref %StdOptional.92e = temporary_storage
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.call.loc13_19: init %StdOptional.92e to %.loc13_19.3 = call %bound_method.loc13_19.2(%o.ref.loc13_19)
// CHECK:STDOUT:   %.loc13_19.4: init %StdOptional.92e = converted %o.ref.loc13_19, %Optional.as.ImplicitAs.impl.Convert.call.loc13_19
// CHECK:STDOUT:   %.loc13_19.5: ref %StdOptional.92e = temporary %.loc13_19.3, %.loc13_19.4
// CHECK:STDOUT:   %.loc13_19.6: %StdOptional.92e = acquire_value %.loc13_19.5
// CHECK:STDOUT:   %.loc13_19.7: ref %optional = temporary_storage
// CHECK:STDOUT:   %optional.ref.loc13_19: %optional.optional.cpp_overload_set.type = name_ref optional, imports.%optional.optional.cpp_overload_set.value [concrete = constants.%optional.optional.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc13_19.8: ref %optional = splice_block %.loc13_19.7 {}
// CHECK:STDOUT:   %addr.loc13_19.1: %ptr.e48 = addr_of %.loc13_19.8
// CHECK:STDOUT:   %optional__carbon_thunk.call.loc13_19: init %empty_tuple.type = call imports.%optional__carbon_thunk.decl(%addr.loc13_19.1)
// CHECK:STDOUT:   %.loc13_19.9: init %optional to %.loc13_19.8 = mark_in_place_init %optional__carbon_thunk.call.loc13_19
// CHECK:STDOUT:   assign %.loc13_19.7, %.loc13_19.9
// CHECK:STDOUT:   %int_0.loc13_19: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc13_19.2: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc13_19.3: <bound method> = bound_method %int_0.loc13_19, %impl.elem0.loc13_19.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc13_19.2: <specific function> = specific_function %impl.elem0.loc13_19.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_19.4: <bound method> = bound_method %int_0.loc13_19, %specific_fn.loc13_19.2 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19: init %u1 = call %bound_method.loc13_19.4(%int_0.loc13_19) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_19.10: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_19.11: %u1 = converted %int_0.loc13_19, %.loc13_19.10 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_19.12: ref %u1 = class_element_access %.loc13_19.6, element0
// CHECK:STDOUT:   %impl.elem0.loc13_19.3: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc13_19.5: <bound method> = bound_method %.loc13_19.11, %impl.elem0.loc13_19.3 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc13_19.3: <specific function> = specific_function %impl.elem0.loc13_19.3, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc13_19.6: <bound method> = bound_method %.loc13_19.11, %specific_fn.loc13_19.3 [concrete = constants.%bound_method.183]
// CHECK:STDOUT:   %.loc13_19.13: %u1 = acquire_value %.loc13_19.12
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13_19: init bool = call %bound_method.loc13_19.6(%.loc13_19.11, %.loc13_19.13)
// CHECK:STDOUT:   %.loc13_19.14: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc13_19
// CHECK:STDOUT:   %.loc13_19.15: bool = converted %UInt.as.EqWith.impl.Equal.call.loc13_19, %.loc13_19.14
// CHECK:STDOUT:   if %.loc13_19.15 br !.loc13_19.1 else br !.loc13_19.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_19.1:
// CHECK:STDOUT:   %.loc13_19.16: ref %.ece = class_element_access %.loc13_19.6, element1
// CHECK:STDOUT:   %.loc13_19.17: ref %tuple.type.294 = class_element_access %.loc13_19.16, element0
// CHECK:STDOUT:   %tuple.elem0.loc13_19: ref %i32 = tuple_access %.loc13_19.17, element0
// CHECK:STDOUT:   %.loc13_19.18: %i32 = acquire_value %tuple.elem0.loc13_19
// CHECK:STDOUT:   %emplace.ref.loc13_19: %optional.emplace.cpp_overload_set.type = name_ref emplace, imports.%optional.emplace.cpp_overload_set.value [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc13_19.7: <bound method> = bound_method %.loc13_19.7, %emplace.ref.loc13_19
// CHECK:STDOUT:   %.loc13_19.19: %optional = acquire_value %.loc13_19.7
// CHECK:STDOUT:   %impl.elem0.loc13_19.4: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc13_19.8: <bound method> = bound_method %.loc13_19.18, %impl.elem0.loc13_19.4
// CHECK:STDOUT:   %specific_fn.loc13_19.4: <specific function> = specific_function %impl.elem0.loc13_19.4, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_19.9: <bound method> = bound_method %.loc13_19.18, %specific_fn.loc13_19.4
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc13_19: init %i32 = call %bound_method.loc13_19.9(%.loc13_19.18)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc13_19.2: %ptr.a17 = addr_of %args.var.1
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc13_19: ref %i32 = call imports.%emplace__carbon_thunk.decl(%.loc13_19.19, %addr.loc13_19.2)
// CHECK:STDOUT:   br !.loc13_19.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_19.2:
// CHECK:STDOUT:   br !.loc13_19.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_19.3:
// CHECK:STDOUT:   %.loc13_19.20: %optional = acquire_value %.loc13_19.7
// CHECK:STDOUT:   %.loc13_19.21: %optional = converted %o.ref.loc13_19, %.loc13_19.20
// CHECK:STDOUT:   %.loc13_19.22: ref %optional = value_as_ref %.loc13_19.21
// CHECK:STDOUT:   %addr.loc13_20: %ptr.e48 = addr_of %.loc13_19.22
// CHECK:STDOUT:   %Take__carbon_thunk.call: init %i32 = call imports.%Take__carbon_thunk.decl(%addr.loc13_20)
// CHECK:STDOUT:   %Cpp.ref.loc13_24: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakeRef.ref: %TakeRef.cpp_overload_set.type = name_ref TakeRef, imports.%TakeRef.cpp_overload_set.value [concrete = constants.%TakeRef.cpp_overload_set.value]
// CHECK:STDOUT:   %o.ref.loc13_36: %Optional.23a = name_ref o, %o
// CHECK:STDOUT:   %StdOptional.ref.loc13_36.1: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc13_36.1: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %StdOptional.ref.loc13_36.2: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc13_36.2: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %impl.elem0.loc13_36.1: %.a90 = impl_witness_access constants.%ImplicitAs.impl_witness.098, element0 [concrete = constants.%Optional.as.ImplicitAs.impl.Convert.9a4]
// CHECK:STDOUT:   %bound_method.loc13_36.1: <bound method> = bound_method %o.ref.loc13_36, %impl.elem0.loc13_36.1
// CHECK:STDOUT:   %facet_value.loc13_36.1: %facet_type.130 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc13_36.1: %facet_type.130 = converted constants.%i32, %facet_value.loc13_36.1 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %facet_value.loc13_36.2: %facet_type.130 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc13_36.2: %facet_type.130 = converted constants.%i32, %facet_value.loc13_36.2 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %specific_fn.loc13_36.1: <specific function> = specific_function %impl.elem0.loc13_36.1, @Optional.as.ImplicitAs.impl.Convert(constants.%facet_value) [concrete = constants.%Optional.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_36.2: <bound method> = bound_method %o.ref.loc13_36, %specific_fn.loc13_36.1
// CHECK:STDOUT:   %.loc13_36.3: ref %StdOptional.92e = temporary_storage
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.call.loc13_36: init %StdOptional.92e to %.loc13_36.3 = call %bound_method.loc13_36.2(%o.ref.loc13_36)
// CHECK:STDOUT:   %.loc13_36.4: init %StdOptional.92e = converted %o.ref.loc13_36, %Optional.as.ImplicitAs.impl.Convert.call.loc13_36
// CHECK:STDOUT:   %.loc13_36.5: ref %StdOptional.92e = temporary %.loc13_36.3, %.loc13_36.4
// CHECK:STDOUT:   %.loc13_36.6: %StdOptional.92e = acquire_value %.loc13_36.5
// CHECK:STDOUT:   %.loc13_36.7: ref %optional = temporary_storage
// CHECK:STDOUT:   %optional.ref.loc13_36: %optional.optional.cpp_overload_set.type = name_ref optional, imports.%optional.optional.cpp_overload_set.value [concrete = constants.%optional.optional.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc13_36.8: ref %optional = splice_block %.loc13_36.7 {}
// CHECK:STDOUT:   %addr.loc13_36.1: %ptr.e48 = addr_of %.loc13_36.8
// CHECK:STDOUT:   %optional__carbon_thunk.call.loc13_36: init %empty_tuple.type = call imports.%optional__carbon_thunk.decl(%addr.loc13_36.1)
// CHECK:STDOUT:   %.loc13_36.9: init %optional to %.loc13_36.8 = mark_in_place_init %optional__carbon_thunk.call.loc13_36
// CHECK:STDOUT:   assign %.loc13_36.7, %.loc13_36.9
// CHECK:STDOUT:   %int_0.loc13_36: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc13_36.2: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc13_36.3: <bound method> = bound_method %int_0.loc13_36, %impl.elem0.loc13_36.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc13_36.2: <specific function> = specific_function %impl.elem0.loc13_36.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_36.4: <bound method> = bound_method %int_0.loc13_36, %specific_fn.loc13_36.2 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_36: init %u1 = call %bound_method.loc13_36.4(%int_0.loc13_36) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_36.10: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_36 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_36.11: %u1 = converted %int_0.loc13_36, %.loc13_36.10 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_36.12: ref %u1 = class_element_access %.loc13_36.6, element0
// CHECK:STDOUT:   %impl.elem0.loc13_36.3: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc13_36.5: <bound method> = bound_method %.loc13_36.11, %impl.elem0.loc13_36.3 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc13_36.3: <specific function> = specific_function %impl.elem0.loc13_36.3, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc13_36.6: <bound method> = bound_method %.loc13_36.11, %specific_fn.loc13_36.3 [concrete = constants.%bound_method.183]
// CHECK:STDOUT:   %.loc13_36.13: %u1 = acquire_value %.loc13_36.12
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13_36: init bool = call %bound_method.loc13_36.6(%.loc13_36.11, %.loc13_36.13)
// CHECK:STDOUT:   %.loc13_36.14: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc13_36
// CHECK:STDOUT:   %.loc13_36.15: bool = converted %UInt.as.EqWith.impl.Equal.call.loc13_36, %.loc13_36.14
// CHECK:STDOUT:   if %.loc13_36.15 br !.loc13_36.1 else br !.loc13_36.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_36.1:
// CHECK:STDOUT:   %.loc13_36.16: ref %.ece = class_element_access %.loc13_36.6, element1
// CHECK:STDOUT:   %.loc13_36.17: ref %tuple.type.294 = class_element_access %.loc13_36.16, element0
// CHECK:STDOUT:   %tuple.elem0.loc13_36: ref %i32 = tuple_access %.loc13_36.17, element0
// CHECK:STDOUT:   %.loc13_36.18: %i32 = acquire_value %tuple.elem0.loc13_36
// CHECK:STDOUT:   %emplace.ref.loc13_36: %optional.emplace.cpp_overload_set.type = name_ref emplace, imports.%optional.emplace.cpp_overload_set.value [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc13_36.7: <bound method> = bound_method %.loc13_36.7, %emplace.ref.loc13_36
// CHECK:STDOUT:   %.loc13_36.19: %optional = acquire_value %.loc13_36.7
// CHECK:STDOUT:   %impl.elem0.loc13_36.4: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc13_36.8: <bound method> = bound_method %.loc13_36.18, %impl.elem0.loc13_36.4
// CHECK:STDOUT:   %specific_fn.loc13_36.4: <specific function> = specific_function %impl.elem0.loc13_36.4, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_36.9: <bound method> = bound_method %.loc13_36.18, %specific_fn.loc13_36.4
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc13_36: init %i32 = call %bound_method.loc13_36.9(%.loc13_36.18)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc13_36.2: %ptr.a17 = addr_of %args.var.2
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc13_36: ref %i32 = call imports.%emplace__carbon_thunk.decl(%.loc13_36.19, %addr.loc13_36.2)
// CHECK:STDOUT:   br !.loc13_36.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_36.2:
// CHECK:STDOUT:   br !.loc13_36.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_36.3:
// CHECK:STDOUT:   %.loc13_36.20: %optional = acquire_value %.loc13_36.7
// CHECK:STDOUT:   %.loc13_36.21: %optional = converted %o.ref.loc13_36, %.loc13_36.20
// CHECK:STDOUT:   %.loc13_36.22: ref %optional = value_as_ref %.loc13_36.21
// CHECK:STDOUT:   %addr.loc13_37: %ptr.e48 = addr_of %.loc13_36.22
// CHECK:STDOUT:   %.loc13_37.1: %ptr.39a = as_compatible %addr.loc13_37
// CHECK:STDOUT:   %.loc13_37.2: %ptr.39a = converted %addr.loc13_37, %.loc13_37.1
// CHECK:STDOUT:   %TakeRef__carbon_thunk.call: init %i32 = call imports.%TakeRef__carbon_thunk.decl(%.loc13_37.2)
// CHECK:STDOUT:   %impl.elem1: %.f5a = impl_witness_access constants.%AddWith.impl_witness.3ca, element1 [concrete = constants.%Int.as.AddWith.impl.Op.2f9]
// CHECK:STDOUT:   %bound_method.loc13_22.1: <bound method> = bound_method %Take__carbon_thunk.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc13_22: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc13_22.2: <bound method> = bound_method %Take__carbon_thunk.call, %specific_fn.loc13_22
// CHECK:STDOUT:   %.loc13_20.1: %i32 = value_of_initializer %Take__carbon_thunk.call
// CHECK:STDOUT:   %.loc13_20.2: %i32 = converted %Take__carbon_thunk.call, %.loc13_20.1
// CHECK:STDOUT:   %.loc13_37.3: %i32 = value_of_initializer %TakeRef__carbon_thunk.call
// CHECK:STDOUT:   %.loc13_37.4: %i32 = converted %TakeRef__carbon_thunk.call, %.loc13_37.3
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc13_22.2(%.loc13_20.2, %.loc13_37.4)
// CHECK:STDOUT:   %Destroy.facet.loc12_49.1: %Destroy.type = facet_value constants.%Optional.23a, (constants.%custom_witness.b80ef6.14, constants.%DestroyImpl.impl_witness.4f2) [concrete = constants.%Destroy.facet.bd6]
// CHECK:STDOUT:   %.loc12_49.25: %Destroy.type = converted constants.%Optional.23a, %Destroy.facet.loc12_49.1 [concrete = constants.%Destroy.facet.bd6]
// CHECK:STDOUT:   %Destroy.facet.loc12_49.2: %Destroy.type = facet_value constants.%Optional.23a, (constants.%custom_witness.b80ef6.14, constants.%DestroyImpl.impl_witness.4f2) [concrete = constants.%Destroy.facet.bd6]
// CHECK:STDOUT:   %.loc12_49.26: %Destroy.type = converted constants.%Optional.23a, %Destroy.facet.loc12_49.2 [concrete = constants.%Destroy.facet.bd6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc12_49.22)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_27.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_27.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_36.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_36.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_36.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_36.4(%self.param: ref %.ece) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_36.5(%self.param: ref %struct_type.discriminant.payload.023) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_36.6(%self.param: ref %StdOptional.92e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_49(%self.param: ref %Optional.23a) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc12_49.1: ref %DefaultOptionalStorage.af2 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc12_49.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.af2, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.647) [concrete = constants.%Destroy.facet.0cc]
// CHECK:STDOUT:   %.loc12_49.2: %Destroy.type = converted constants.%DefaultOptionalStorage.af2, %Destroy.facet.loc12_49.1 [concrete = constants.%Destroy.facet.0cc]
// CHECK:STDOUT:   %Destroy.facet.loc12_49.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.af2, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.647) [concrete = constants.%Destroy.facet.0cc]
// CHECK:STDOUT:   %.loc12_49.3: %Destroy.type = converted constants.%DefaultOptionalStorage.af2, %Destroy.facet.loc12_49.2 [concrete = constants.%Destroy.facet.0cc]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc12_49.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- pointer_reverse.carbon = $pointer_reverse
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %T.1e3: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.b85: type = fn_type @Optional.Get, @Optional(%T.1e3) [symbolic]
// CHECK:STDOUT:   %Optional.Get.615: %Optional.Get.type.b85 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.6f9: type = fn_type @Optional.HasValue, @Optional(%T.1e3) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.bae: %Optional.HasValue.type.6f9 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.f86: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.3ba: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.f86) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.type.42a: type = fn_type @ptr.as.OptionalStorage.impl.Get, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.2b0: %ptr.as.OptionalStorage.impl.Get.type.42a = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.a44: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.203: %ptr.as.OptionalStorage.impl.Has.type.a44 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.4d5: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.43d: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.06d: %Destroy.type = facet_value %MaybeUnformed.3ba, (%SubobjectDestroy.lookup_impl_witness.4d5, %DestroyImpl.lookup_impl_witness.43d) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.db5: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.e91, @ptr.as.OptionalStorage.impl(%i32) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr.a17, (%OptionalStorage.impl_witness.db5) [concrete]
// CHECK:STDOUT:   %Optional.6e0: type = class_type @Optional, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %pattern_type.ca8: type = pattern_type %Optional.6e0 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.ca8 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.ca8 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %R.type: type = fn_type @R [concrete]
// CHECK:STDOUT:   %R: %R.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.type.034: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.6dc: %Optional.HasValue.type.034 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.e95: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.Get.e83: %Optional.Get.type.e95 = struct_value () [concrete]
// CHECK:STDOUT:   %TakePointer.cpp_overload_set.type: type = cpp_overload_set_type @TakePointer.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakePointer.cpp_overload_set.value: %TakePointer.cpp_overload_set.type = cpp_overload_set_value @TakePointer.cpp_overload_set [concrete]
// CHECK:STDOUT:   %StdOptional.type: type = parameterized_class_name_type @StdOptional [concrete]
// CHECK:STDOUT:   %StdOptional.generic: %StdOptional.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %StdOptional.Some.type.867: type = fn_type @StdOptional.Some, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.ed3: %StdOptional.Some.type.867 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %StdOptional.c9d: type = class_type @StdOptional, @StdOptional(%Optional.6e0) [concrete]
// CHECK:STDOUT:   %tuple.type.d2f: type = tuple_type (%Optional.6e0) [concrete]
// CHECK:STDOUT:   %.d9e: type = custom_layout_type {size=8, align=8, .Some@0: %tuple.type.d2f} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e9a: type = struct_type {.discriminant: %u1, .payload: %.d9e} [concrete]
// CHECK:STDOUT:   %StdOptional.Some.type.c45: type = fn_type @StdOptional.Some, @StdOptional(%Optional.6e0) [concrete]
// CHECK:STDOUT:   %StdOptional.Some.e7c: %StdOptional.Some.type.c45 = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %StdOptional.Some.e7c, @StdOptional.Some(%Optional.6e0) [concrete]
// CHECK:STDOUT:   %optional: type = class_type @optional [concrete]
// CHECK:STDOUT:   %ptr.f7e: type = ptr_type %optional [concrete]
// CHECK:STDOUT:   %TakePointer__carbon_thunk.type: type = fn_type @TakePointer__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakePointer__carbon_thunk: %TakePointer__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %optional.optional.cpp_overload_set.type: type = cpp_overload_set_type @optional.optional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.optional.cpp_overload_set.value: %optional.optional.cpp_overload_set.type = cpp_overload_set_value @optional.optional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional__carbon_thunk.type: type = fn_type @optional__carbon_thunk [concrete]
// CHECK:STDOUT:   %optional__carbon_thunk: %optional__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.2a1: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N.fe9, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.183: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.6e0: <specific function> = specific_function %Optional.HasValue.6dc, @Optional.HasValue(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.e83, @Optional.Get(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.type: type = cpp_overload_set_type @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.860: type = ptr_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.type.12b0d0.1: type = fn_type @emplace__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.8001d1.1: %emplace__carbon_thunk.type.12b0d0.1 = struct_value () [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.type.12b0d0.2: type = fn_type @emplace__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.8001d1.2: %emplace__carbon_thunk.type.12b0d0.2 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .TakePointer = %TakePointer.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.25a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.06d)]
// CHECK:STDOUT:   %Core.import_ref.f36 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.5704 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.0dc: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.a44) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.203)]
// CHECK:STDOUT:   %Core.import_ref.0ae: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get.type (%ptr.as.OptionalStorage.impl.Get.type.42a) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get (constants.%ptr.as.OptionalStorage.impl.Get.2b0)]
// CHECK:STDOUT:   %Core.import_ref.76a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.e91 = impl_witness_table (%Core.import_ref.25a, %Core.import_ref.f36, %Core.import_ref.5704, %Core.import_ref.0dc, %Core.import_ref.0ae, %Core.import_ref.76a), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cdf: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.6f9) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.bae)]
// CHECK:STDOUT:   %Core.import_ref.c35: @Optional.%Optional.Get.type (%Optional.Get.type.b85) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.615)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %TakePointer.cpp_overload_set.value: %TakePointer.cpp_overload_set.type = cpp_overload_set_value @TakePointer.cpp_overload_set [concrete = constants.%TakePointer.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .StdOptional = %Core.StdOptional
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.StdOptional: %StdOptional.type = import_ref Core//prelude/types/cpp/sum, StdOptional, loaded [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %Core.import_ref.457: @StdOptional.%StdOptional.Some.type (%StdOptional.Some.type.867) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.Some (constants.%StdOptional.Some.ed3)]
// CHECK:STDOUT:   %TakePointer__carbon_thunk.decl: %TakePointer__carbon_thunk.type = fn_decl @TakePointer__carbon_thunk [concrete = constants.%TakePointer__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %optional.optional.cpp_overload_set.value: %optional.optional.cpp_overload_set.type = cpp_overload_set_value @optional.optional.cpp_overload_set [concrete = constants.%optional.optional.cpp_overload_set.value]
// CHECK:STDOUT:   %optional__carbon_thunk.decl: %optional__carbon_thunk.type = fn_decl @optional__carbon_thunk [concrete = constants.%optional__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %emplace__carbon_thunk.decl.b5d853.1: %emplace__carbon_thunk.type.12b0d0.1 = fn_decl @emplace__carbon_thunk.1 [concrete = constants.%emplace__carbon_thunk.8001d1.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %emplace__carbon_thunk.decl.b5d853.2: %emplace__carbon_thunk.type.12b0d0.2 = fn_decl @emplace__carbon_thunk.2 [concrete = constants.%emplace__carbon_thunk.8001d1.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %R.decl: %R.type = fn_decl @R [concrete = constants.%R] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.ca8 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.ca8 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc12_33 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc12_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc12_33: Core.Form = init_form %i32.loc12_33 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %Optional.6e0 = value_param call_param0
// CHECK:STDOUT:     %.loc12_27.1: type = splice_block %Optional.loc12 [concrete = constants.%Optional.6e0] {
// CHECK:STDOUT:       %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc12: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc12_23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc12: type = ptr_type %i32.loc12_23 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:       %OptionalStorage.facet.loc12: %OptionalStorage.type = facet_value %ptr.loc12, (constants.%OptionalStorage.impl_witness.db5) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:       %.loc12_27.2: %OptionalStorage.type = converted %ptr.loc12, %OptionalStorage.facet.loc12 [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:       %Optional.loc12: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.6e0]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %Optional.6e0 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @R(%p.param: %Optional.6e0) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakePointer.ref: %TakePointer.cpp_overload_set.type = name_ref TakePointer, imports.%TakePointer.cpp_overload_set.value [concrete = constants.%TakePointer.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.ref.loc14_7: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %CppCompat.ref: <namespace> = name_ref CppCompat, imports.%CppCompat.f0dbf9.1 [concrete = imports.%CppCompat.f0dbf9.1]
// CHECK:STDOUT:   %StdOptional.ref.loc14_21: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %Core.ref.loc14_34: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref.loc14: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %ptr.loc14: type = ptr_type %i32.loc14 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:   %OptionalStorage.facet.loc14_52: %OptionalStorage.type = facet_value %ptr.loc14, (constants.%OptionalStorage.impl_witness.db5) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %.loc14_52: %OptionalStorage.type = converted %ptr.loc14, %OptionalStorage.facet.loc14_52 [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %Optional.loc14_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.6e0]
// CHECK:STDOUT:   %StdOptional.loc14_53: type = class_type @StdOptional, @StdOptional(constants.%Optional.6e0) [concrete = constants.%StdOptional.c9d]
// CHECK:STDOUT:   %.loc14_54: %StdOptional.Some.type.c45 = specific_constant imports.%Core.import_ref.457, @StdOptional(constants.%Optional.6e0) [concrete = constants.%StdOptional.Some.e7c]
// CHECK:STDOUT:   %Some.ref: %StdOptional.Some.type.c45 = name_ref Some, %.loc14_54 [concrete = constants.%StdOptional.Some.e7c]
// CHECK:STDOUT:   %p.ref: %Optional.6e0 = name_ref p, %p
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %Some.ref, @StdOptional.Some(constants.%Optional.6e0) [concrete = constants.%StdOptional.Some.specific_fn]
// CHECK:STDOUT:   %.loc14_61.1: ref %StdOptional.c9d = temporary_storage
// CHECK:STDOUT:   %StdOptional.Some.call: init %StdOptional.c9d to %.loc14_61.1 = call %StdOptional.Some.specific_fn(%p.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %OptionalStorage.facet.loc14_61: %OptionalStorage.type = facet_value constants.%ptr.a17, (constants.%OptionalStorage.impl_witness.db5) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %.loc14_61.2: %OptionalStorage.type = converted constants.%ptr.a17, %OptionalStorage.facet.loc14_61 [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %Optional.loc14_61: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.6e0]
// CHECK:STDOUT:   %StdOptional.ref.loc14_61: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc14_61: type = class_type @StdOptional, @StdOptional(constants.%Optional.6e0) [concrete = constants.%StdOptional.c9d]
// CHECK:STDOUT:   %.loc14_61.3: ref %StdOptional.c9d = temporary %.loc14_61.1, %StdOptional.Some.call
// CHECK:STDOUT:   %.loc14_61.4: %StdOptional.c9d = acquire_value %.loc14_61.3
// CHECK:STDOUT:   %.loc14_61.5: ref %optional = temporary_storage
// CHECK:STDOUT:   %optional.ref: %optional.optional.cpp_overload_set.type = name_ref optional, imports.%optional.optional.cpp_overload_set.value [concrete = constants.%optional.optional.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc14_61.6: ref %optional = splice_block %.loc14_61.5 {}
// CHECK:STDOUT:   %addr.loc14_61.1: %ptr.f7e = addr_of %.loc14_61.6
// CHECK:STDOUT:   %optional__carbon_thunk.call: init %empty_tuple.type = call imports.%optional__carbon_thunk.decl(%addr.loc14_61.1)
// CHECK:STDOUT:   %.loc14_61.7: init %optional to %.loc14_61.6 = mark_in_place_init %optional__carbon_thunk.call
// CHECK:STDOUT:   assign %.loc14_61.5, %.loc14_61.7
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc14_61.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc14_61.1: <bound method> = bound_method %int_0, %impl.elem0.loc14_61.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc14_61.1: <specific function> = specific_function %impl.elem0.loc14_61.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_61.2: <bound method> = bound_method %int_0, %specific_fn.loc14_61.1 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc14_61.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_61.8: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_61.9: %u1 = converted %int_0, %.loc14_61.8 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_61.10: ref %u1 = class_element_access %.loc14_61.4, element0
// CHECK:STDOUT:   %impl.elem0.loc14_61.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc14_61.3: <bound method> = bound_method %.loc14_61.9, %impl.elem0.loc14_61.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc14_61.2: <specific function> = specific_function %impl.elem0.loc14_61.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc14_61.4: <bound method> = bound_method %.loc14_61.9, %specific_fn.loc14_61.2 [concrete = constants.%bound_method.183]
// CHECK:STDOUT:   %.loc14_61.11: %u1 = acquire_value %.loc14_61.10
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc14_61.4(%.loc14_61.9, %.loc14_61.11)
// CHECK:STDOUT:   %.loc14_61.12: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc14_61.13: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc14_61.12
// CHECK:STDOUT:   if %.loc14_61.13 br !.loc14_61.1 else br !.loc14_61.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_61.1:
// CHECK:STDOUT:   %.loc14_61.14: ref %.d9e = class_element_access %.loc14_61.4, element1
// CHECK:STDOUT:   %.loc14_61.15: ref %tuple.type.d2f = class_element_access %.loc14_61.14, element0
// CHECK:STDOUT:   %tuple.elem0: ref %Optional.6e0 = tuple_access %.loc14_61.15, element0
// CHECK:STDOUT:   %.loc14_61.16: %Optional.6e0 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %.loc14_61.17: %Optional.HasValue.type.034 = specific_constant imports.%Core.import_ref.cdf, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.HasValue.6dc]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.034 = name_ref HasValue, %.loc14_61.17 [concrete = constants.%Optional.HasValue.6dc]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc14_61.16, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet) [concrete = constants.%Optional.HasValue.specific_fn.6e0]
// CHECK:STDOUT:   %bound_method.loc14_61.5: <bound method> = bound_method %.loc14_61.16, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc14_61.5(%.loc14_61.16)
// CHECK:STDOUT:   %.loc14_61.18: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc14_61.19: bool = converted %Optional.HasValue.call, %.loc14_61.18
// CHECK:STDOUT:   if %.loc14_61.19 br !.loc14_61.3 else br !.loc14_61.4
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_61.3:
// CHECK:STDOUT:   %.loc14_61.20: %Optional.Get.type.e95 = specific_constant imports.%Core.import_ref.c35, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.Get.e83]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.e95 = name_ref Get, %.loc14_61.20 [concrete = constants.%Optional.Get.e83]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc14_61.16, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet) [concrete = constants.%Optional.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_61.6: <bound method> = bound_method %.loc14_61.16, %Optional.Get.specific_fn
// CHECK:STDOUT:   %Optional.Get.call: init %ptr.a17 = call %bound_method.loc14_61.6(%.loc14_61.16)
// CHECK:STDOUT:   %emplace.ref.loc14_61.1: %optional.emplace.cpp_overload_set.type = name_ref emplace, imports.%optional.emplace.cpp_overload_set.value [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc14_61.7: <bound method> = bound_method %.loc14_61.5, %emplace.ref.loc14_61.1
// CHECK:STDOUT:   %.loc14_61.21: %optional = acquire_value %.loc14_61.5
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc14_61.2: %ptr.860 = addr_of %args.var
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc14_61.1: ref %ptr.a17 = call imports.%emplace__carbon_thunk.decl.b5d853.1(%.loc14_61.21, %addr.loc14_61.2)
// CHECK:STDOUT:   br !.loc14_61.5
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_61.4:
// CHECK:STDOUT:   %emplace.ref.loc14_61.2: %optional.emplace.cpp_overload_set.type = name_ref emplace, imports.%optional.emplace.cpp_overload_set.value [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc14_61.8: <bound method> = bound_method %.loc14_61.5, %emplace.ref.loc14_61.2
// CHECK:STDOUT:   %.loc14_61.22: %optional = acquire_value %.loc14_61.5
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc14_61.2: ref %ptr.a17 = call imports.%emplace__carbon_thunk.decl.b5d853.2(%.loc14_61.22)
// CHECK:STDOUT:   br !.loc14_61.5
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_61.5:
// CHECK:STDOUT:   br !.loc14_61.6
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_61.2:
// CHECK:STDOUT:   br !.loc14_61.6
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_61.6:
// CHECK:STDOUT:   %.loc14_61.23: %optional = acquire_value %.loc14_61.5
// CHECK:STDOUT:   %.loc14_61.24: %optional = converted %StdOptional.Some.call, %.loc14_61.23
// CHECK:STDOUT:   %.loc14_61.25: ref %optional = value_as_ref %.loc14_61.24
// CHECK:STDOUT:   %addr.loc14_62: %ptr.f7e = addr_of %.loc14_61.25
// CHECK:STDOUT:   %TakePointer__carbon_thunk.call: init %i32 = call imports.%TakePointer__carbon_thunk.decl(%addr.loc14_62)
// CHECK:STDOUT:   return %TakePointer__carbon_thunk.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.3(%self.param: ref %Optional.6e0) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.4(%self.param: ref %tuple.type.d2f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.5(%self.param: ref %.d9e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.6(%self.param: ref %struct_type.discriminant.payload.e9a) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.7(%self.param: ref %StdOptional.c9d) = "no_op";
// CHECK:STDOUT:
