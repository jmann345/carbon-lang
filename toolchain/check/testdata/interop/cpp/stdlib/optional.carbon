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
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.8eb: %Copy.type = facet_value %StdOptional.92e, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.ad5: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.8eb) [concrete]
// CHECK:STDOUT:   %.cca: type = fn_type_with_self_type %Copy.WithSelf.Op.type.ad5, %Copy.facet.8eb [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %StdOptional.val.7e8, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.687: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f: %SubobjectDestroy.WithSelf.Op.type.687 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e68: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80) [concrete]
// CHECK:STDOUT:   %optional.cpp_destructor.type: type = fn_type @optional.cpp_destructor [concrete]
// CHECK:STDOUT:   %optional.cpp_destructor: %optional.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.2b2: <witness> = custom_witness (%optional.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.86e: %SubobjectDestroy.type = facet_value %optional, (%custom_witness.2b2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e4b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.86e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c06: %Destroy.type = facet_value %optional, (%DestroyImpl.impl_witness.e4b, %custom_witness.2b2) [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.d4d: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.916: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.b10: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.02e: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.2ac: type = fn_type_with_self_type %Negate.WithSelf.Op.type.02e, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound.6a0: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6bf: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.b4c: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound.e21: <bound method> = bound_method %int_2, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-2.962: Core.IntLiteral = int_value -2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9a9: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.5e8: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.b85: @StdOptional.%StdOptional (%StdOptional.476) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.val (constants.%StdOptional.val.18b)]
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
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd9 = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd9, %Core.import_ref.9c3), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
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
// CHECK:STDOUT:   %.loc14_29.11: %StdOptional.92e = specific_constant imports.%Core.import_ref.b85, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   %None.ref.loc14: %StdOptional.92e = name_ref None, %.loc14_29.11 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc14: %.cca = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc14_29.3: <bound method> = bound_method %None.ref.loc14, %impl.elem0.loc14 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc14_29.12: ref %StdOptional.92e = splice_block %.loc14_29.1 {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %StdOptional.92e to %.loc14_29.12 = call %bound_method.loc14_29.3(%None.ref.loc14) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   assign %.loc14_29.1, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   br !.loc14_29.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_29.3:
// CHECK:STDOUT:   %.loc14_29.13: %StdOptional.92e = acquire_value %.loc14_29.1
// CHECK:STDOUT:   %Destroy.facet.loc14_29.1: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc14_29.14: %Destroy.type = converted bool, %Destroy.facet.loc14_29.1 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %Destroy.facet.loc14_29.2: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc14_29.15: %Destroy.type = converted bool, %Destroy.facet.loc14_29.2 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_29: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc14_29.4)
// CHECK:STDOUT:   %Destroy.facet.loc14_28.1: %Destroy.type = facet_value constants.%optional, (constants.%DestroyImpl.impl_witness.e4b, constants.%custom_witness.2b2) [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   %.loc14_28.5: %Destroy.type = converted constants.%optional, %Destroy.facet.loc14_28.1 [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   %Destroy.facet.loc14_28.2: %Destroy.type = facet_value constants.%optional, (constants.%DestroyImpl.impl_witness.e4b, constants.%custom_witness.2b2) [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   %.loc14_28.6: %Destroy.type = converted constants.%optional, %Destroy.facet.loc14_28.2 [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_28: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc14_28.3)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %.loc15_17: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete = constants.%.d4d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc15_24.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc15_24.1: <bound method> = bound_method %int_0, %impl.elem0.loc15_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc15_24.1: <specific function> = specific_function %impl.elem0.loc15_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc15_24.2: <bound method> = bound_method %int_0, %specific_fn.loc15_24.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15: init %u1 = call %bound_method.loc15_24.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_24.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_24.2: %u1 = converted %int_0, %.loc15_24.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_24.3: ref %u1 = class_element_access %.loc14_29.13, element0
// CHECK:STDOUT:   %impl.elem0.loc15_24.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc15_24.3: <bound method> = bound_method %.loc15_24.2, %impl.elem0.loc15_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.916]
// CHECK:STDOUT:   %specific_fn.loc15_24.2: <specific function> = specific_function %impl.elem0.loc15_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc15_24.4: <bound method> = bound_method %.loc15_24.2, %specific_fn.loc15_24.2 [concrete = constants.%bound_method.cee]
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
// CHECK:STDOUT:   %impl.elem0.loc16: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc16_14.1: <bound method> = bound_method %v.ref, %impl.elem0.loc16
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_14.2: <bound method> = bound_method %v.ref, %specific_fn.loc16
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc16_14.2(%v.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc15:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.f65 = expr_pattern %None.ref.loc18 in [concrete] {
// CHECK:STDOUT:       %.loc18_10.2: %StdOptional.92e = specific_constant imports.%Core.import_ref.b85, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:       %None.ref.loc18: %StdOptional.92e = name_ref None, %.loc18_10.2 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc18_10.1: %StdOptional.92e = splice_block %None.ref.loc18 [concrete = constants.%StdOptional.val.7e8] {
// CHECK:STDOUT:     %.loc18_10.2: %StdOptional.92e = specific_constant imports.%Core.import_ref.b85, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:     %None.ref.loc18: %StdOptional.92e = name_ref None, %.loc18_10.2 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc18: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc18_16.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc18_16.1: <bound method> = bound_method %int_1.loc18, %impl.elem0.loc18_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc18_16.1: <specific function> = specific_function %impl.elem0.loc18_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc18_16.2: <bound method> = bound_method %int_1.loc18, %specific_fn.loc18_16.1 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18: init %u1 = call %bound_method.loc18_16.2(%int_1.loc18) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc18_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc18_16.2: %u1 = converted %int_1.loc18, %.loc18_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc18_16.3: ref %u1 = class_element_access %.loc14_29.13, element0
// CHECK:STDOUT:   %impl.elem0.loc18_16.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc18_16.3: <bound method> = bound_method %.loc18_16.2, %impl.elem0.loc18_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc18_16.2: <specific function> = specific_function %impl.elem0.loc18_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc18_16.4: <bound method> = bound_method %.loc18_16.2, %specific_fn.loc18_16.2 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc18_16.4: %u1 = acquire_value %.loc18_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18: init bool = call %bound_method.loc18_16.4(%.loc18_16.2, %.loc18_16.4)
// CHECK:STDOUT:   %.loc18_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc18
// CHECK:STDOUT:   %.loc18_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc18, %.loc18_16.5
// CHECK:STDOUT:   if %.loc18_16.6 br !match.case.then.loc18 else br !match.case.else.loc18
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc18:
// CHECK:STDOUT:   %int_1.loc19: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc19: %.2ac = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc19_14: <bound method> = bound_method %int_1.loc19, %impl.elem1.loc19 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound.6a0]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call.loc19: init Core.IntLiteral = call %bound_method.loc19_14(%int_1.loc19) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc19: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc19_16.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc19, %impl.elem0.loc19 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6bf]
// CHECK:STDOUT:   %specific_fn.loc19: <specific function> = specific_function %impl.elem0.loc19, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc19_16.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc19, %specific_fn.loc19 [concrete = constants.%bound_method.b4c]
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
// CHECK:STDOUT:   %impl.elem1.loc22: %.2ac = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc22_10: <bound method> = bound_method %int_2, %impl.elem1.loc22 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound.e21]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call.loc22: init Core.IntLiteral = call %bound_method.loc22_10(%int_2) [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %impl.elem0.loc22: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc22_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc22, %impl.elem0.loc22 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9a9]
// CHECK:STDOUT:   %specific_fn.loc22: <specific function> = specific_function %impl.elem0.loc22, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc22_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc22, %specific_fn.loc22 [concrete = constants.%bound_method.5e8]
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
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.8eb: %Copy.type = facet_value %StdOptional.92e, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.ad5: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.8eb) [concrete]
// CHECK:STDOUT:   %.cca: type = fn_type_with_self_type %Copy.WithSelf.Op.type.ad5, %Copy.facet.8eb [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %StdOptional.val.7e8, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.687: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f: %SubobjectDestroy.WithSelf.Op.type.687 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e68: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80) [concrete]
// CHECK:STDOUT:   %optional.cpp_destructor.type: type = fn_type @optional.cpp_destructor [concrete]
// CHECK:STDOUT:   %optional.cpp_destructor: %optional.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.2b2: <witness> = custom_witness (%optional.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.86e: %SubobjectDestroy.type = facet_value %optional, (%custom_witness.2b2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e4b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.86e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c06: %Destroy.type = facet_value %optional, (%DestroyImpl.impl_witness.e4b, %custom_witness.2b2) [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.b85: @StdOptional.%StdOptional (%StdOptional.476) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.val (constants.%StdOptional.val.18b)]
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
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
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
// CHECK:STDOUT:   %.loc9_45.15: %StdOptional.92e = specific_constant imports.%Core.import_ref.b85, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   %None.ref: %StdOptional.92e = name_ref None, %.loc9_45.15 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc9_45: %.cca = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc9_45.3: <bound method> = bound_method %None.ref, %impl.elem0.loc9_45 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc9_45.16: ref %StdOptional.92e = splice_block %.loc9_45.5 {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %StdOptional.92e to %.loc9_45.16 = call %bound_method.loc9_45.3(%None.ref) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   assign %.loc9_45.5, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   br !.loc9_45.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_45.3:
// CHECK:STDOUT:   %.loc9_45.17: %StdOptional.92e = acquire_value %.loc9_45.5
// CHECK:STDOUT:   %Destroy.facet.loc9_45.1: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc9_45.18: %Destroy.type = converted bool, %Destroy.facet.loc9_45.1 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %Destroy.facet.loc9_45.2: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc9_45.19: %Destroy.type = converted bool, %Destroy.facet.loc9_45.2 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_45.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_45.8)
// CHECK:STDOUT:   %Destroy.facet.loc9_45.3: %Destroy.type = facet_value constants.%optional, (constants.%DestroyImpl.impl_witness.e4b, constants.%custom_witness.2b2) [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   %.loc9_45.20: %Destroy.type = converted constants.%optional, %Destroy.facet.loc9_45.3 [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   %Destroy.facet.loc9_45.4: %Destroy.type = facet_value constants.%optional, (constants.%DestroyImpl.impl_witness.e4b, constants.%custom_witness.2b2) [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   %.loc9_45.21: %Destroy.type = converted constants.%optional, %Destroy.facet.loc9_45.4 [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_45.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc9_45.3)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %.loc9_18: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete = constants.%.d4d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc9: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc9_46.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc9_46.1: <bound method> = bound_method %int_0.loc9, %impl.elem0.loc9_46.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc9_46.1: <specific function> = specific_function %impl.elem0.loc9_46.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc9_46.2: <bound method> = bound_method %int_0.loc9, %specific_fn.loc9_46.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %u1 = call %bound_method.loc9_46.2(%int_0.loc9) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc9_46.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc9_46.2: %u1 = converted %int_0.loc9, %.loc9_46.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc9_46.3: ref %u1 = class_element_access %.loc9_45.17, element0
// CHECK:STDOUT:   %impl.elem0.loc9_46.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc9_46.3: <bound method> = bound_method %.loc9_46.2, %impl.elem0.loc9_46.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc9_46.2: <specific function> = specific_function %impl.elem0.loc9_46.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc9_46.4: <bound method> = bound_method %.loc9_46.2, %specific_fn.loc9_46.2 [concrete = constants.%bound_method.cee]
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
// CHECK:STDOUT:   %impl.elem0.loc10: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc10_12.1: <bound method> = bound_method %v.ref, %impl.elem0.loc10
// CHECK:STDOUT:   %specific_fn.loc10: <specific function> = specific_function %impl.elem0.loc10, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_12.2: <bound method> = bound_method %v.ref, %specific_fn.loc10
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc10_12.2(%v.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else:
// CHECK:STDOUT:   %int_0.loc12: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc12_11.1: <bound method> = bound_method %int_0.loc12, %impl.elem0.loc12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc12: <specific function> = specific_function %impl.elem0.loc12, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc12_11.2: <bound method> = bound_method %int_0.loc12, %specific_fn.loc12 [concrete = constants.%bound_method.036]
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
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.8eb: %Copy.type = facet_value %StdOptional.92e, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.ad5: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.8eb) [concrete]
// CHECK:STDOUT:   %.cca: type = fn_type_with_self_type %Copy.WithSelf.Op.type.ad5, %Copy.facet.8eb [concrete]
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
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.type: type = cpp_overload_set_type @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.type: type = fn_type @emplace__carbon_thunk [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk: %emplace__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.type: type = cpp_overload_set_type @TakeRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.value: %TakeRef.cpp_overload_set.type = cpp_overload_set_value @TakeRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.333: type = const_type %optional [concrete]
// CHECK:STDOUT:   %ptr.39a: type = ptr_type %const.333 [concrete]
// CHECK:STDOUT:   %TakeRef__carbon_thunk.type: type = fn_type @TakeRef__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakeRef__carbon_thunk: %TakeRef__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e68: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %optional.cpp_destructor.type: type = fn_type @optional.cpp_destructor [concrete]
// CHECK:STDOUT:   %optional.cpp_destructor: %optional.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.2b2: <witness> = custom_witness (%optional.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.86e: %SubobjectDestroy.type = facet_value %optional, (%custom_witness.2b2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e4b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.86e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c06: %Destroy.type = facet_value %optional, (%DestroyImpl.impl_witness.e4b, %custom_witness.2b2) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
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
// CHECK:STDOUT:   %Core.import_ref.b85: @StdOptional.%StdOptional (%StdOptional.476) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.val (constants.%StdOptional.val.18b)]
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
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %emplace__carbon_thunk.decl: %emplace__carbon_thunk.type = fn_decl @emplace__carbon_thunk [concrete = constants.%emplace__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.value: %TakeRef.cpp_overload_set.type = cpp_overload_set_value @TakeRef.cpp_overload_set [concrete = constants.%TakeRef.cpp_overload_set.value]
// CHECK:STDOUT:   %TakeRef__carbon_thunk.decl: %TakeRef__carbon_thunk.type = fn_decl @TakeRef__carbon_thunk [concrete = constants.%TakeRef__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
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
// CHECK:STDOUT:   %.loc12_62.15: %StdOptional.92e = specific_constant imports.%Core.import_ref.b85, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   %None.ref.loc12: %StdOptional.92e = name_ref None, %.loc12_62.15 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc12: %.cca = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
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
// CHECK:STDOUT:   %.loc14: %StdOptional.92e = specific_constant imports.%Core.import_ref.b85, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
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
// CHECK:STDOUT:   %impl.elem0.loc15_19.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc15_19.1: <bound method> = bound_method %int_0.loc15_19, %impl.elem0.loc15_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc15_19.1: <specific function> = specific_function %impl.elem0.loc15_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_19.2: <bound method> = bound_method %int_0.loc15_19, %specific_fn.loc15_19.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_19: init %u1 = call %bound_method.loc15_19.2(%int_0.loc15_19) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_19.4: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_19 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_19.5: %u1 = converted %int_0.loc15_19, %.loc15_19.4 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_19.6: ref %u1 = class_element_access %s.ref.loc15_19, element0
// CHECK:STDOUT:   %impl.elem0.loc15_19.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc15_19.3: <bound method> = bound_method %.loc15_19.5, %impl.elem0.loc15_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc15_19.2: <specific function> = specific_function %impl.elem0.loc15_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc15_19.4: <bound method> = bound_method %.loc15_19.5, %specific_fn.loc15_19.2 [concrete = constants.%bound_method.cee]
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
// CHECK:STDOUT:   %impl.elem0.loc15_19.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc15_19.6: <bound method> = bound_method %.loc15_19.12, %impl.elem0.loc15_19.3
// CHECK:STDOUT:   %specific_fn.loc15_19.3: <specific function> = specific_function %impl.elem0.loc15_19.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_19.7: <bound method> = bound_method %.loc15_19.12, %specific_fn.loc15_19.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc15_19: init %i32 = call %bound_method.loc15_19.7(%.loc15_19.12)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc15_19.2: %ptr.a17 = addr_of %args.var.1
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc15_19: ref %i32 = call imports.%emplace__carbon_thunk.decl(%.loc15_19.13, %addr.loc15_19.2)
// CHECK:STDOUT:   <elided>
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
// CHECK:STDOUT:   %impl.elem0.loc15_36.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc15_36.1: <bound method> = bound_method %int_0.loc15_36, %impl.elem0.loc15_36.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc15_36.1: <specific function> = specific_function %impl.elem0.loc15_36.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_36.2: <bound method> = bound_method %int_0.loc15_36, %specific_fn.loc15_36.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_36: init %u1 = call %bound_method.loc15_36.2(%int_0.loc15_36) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_36.4: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_36 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_36.5: %u1 = converted %int_0.loc15_36, %.loc15_36.4 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_36.6: ref %u1 = class_element_access %s.ref.loc15_36, element0
// CHECK:STDOUT:   %impl.elem0.loc15_36.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc15_36.3: <bound method> = bound_method %.loc15_36.5, %impl.elem0.loc15_36.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc15_36.2: <specific function> = specific_function %impl.elem0.loc15_36.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc15_36.4: <bound method> = bound_method %.loc15_36.5, %specific_fn.loc15_36.2 [concrete = constants.%bound_method.cee]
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
// CHECK:STDOUT:   %impl.elem0.loc15_36.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc15_36.6: <bound method> = bound_method %.loc15_36.12, %impl.elem0.loc15_36.3
// CHECK:STDOUT:   %specific_fn.loc15_36.3: <specific function> = specific_function %impl.elem0.loc15_36.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_36.7: <bound method> = bound_method %.loc15_36.12, %specific_fn.loc15_36.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc15_36: init %i32 = call %bound_method.loc15_36.7(%.loc15_36.12)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc15_36.2: %ptr.a17 = addr_of %args.var.2
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc15_36: ref %i32 = call imports.%emplace__carbon_thunk.decl(%.loc15_36.13, %addr.loc15_36.2)
// CHECK:STDOUT:   <elided>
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
// CHECK:STDOUT:   %impl.elem1.loc15_22: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc15_22.1: <bound method> = bound_method %Take__carbon_thunk.call.loc15_20, %impl.elem1.loc15_22
// CHECK:STDOUT:   %specific_fn.loc15_22: <specific function> = specific_function %impl.elem1.loc15_22, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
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
// CHECK:STDOUT:   %impl.elem0.loc15_50.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc15_50.1: <bound method> = bound_method %int_0.loc15_50, %impl.elem0.loc15_50.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc15_50.1: <specific function> = specific_function %impl.elem0.loc15_50.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_50.2: <bound method> = bound_method %int_0.loc15_50, %specific_fn.loc15_50.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_50: init %u1 = call %bound_method.loc15_50.2(%int_0.loc15_50) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_50.4: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_50 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_50.5: %u1 = converted %int_0.loc15_50, %.loc15_50.4 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_50.6: ref %u1 = class_element_access %none.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc15_50.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc15_50.3: <bound method> = bound_method %.loc15_50.5, %impl.elem0.loc15_50.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc15_50.2: <specific function> = specific_function %impl.elem0.loc15_50.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc15_50.4: <bound method> = bound_method %.loc15_50.5, %specific_fn.loc15_50.2 [concrete = constants.%bound_method.cee]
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
// CHECK:STDOUT:   %impl.elem0.loc15_50.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc15_50.6: <bound method> = bound_method %.loc15_50.12, %impl.elem0.loc15_50.3
// CHECK:STDOUT:   %specific_fn.loc15_50.3: <specific function> = specific_function %impl.elem0.loc15_50.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_50.7: <bound method> = bound_method %.loc15_50.12, %specific_fn.loc15_50.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc15_50: init %i32 = call %bound_method.loc15_50.7(%.loc15_50.12)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc15_50.2: %ptr.a17 = addr_of %args.var.3
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc15_50: ref %i32 = call imports.%emplace__carbon_thunk.decl(%.loc15_50.13, %addr.loc15_50.2)
// CHECK:STDOUT:   <elided>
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
// CHECK:STDOUT:   %impl.elem1.loc15_39: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc15_39.1: <bound method> = bound_method %Int.as.AddWith.impl.Op.call.loc15_22, %impl.elem1.loc15_39
// CHECK:STDOUT:   %specific_fn.loc15_39: <specific function> = specific_function %impl.elem1.loc15_39, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc15_39.2: <bound method> = bound_method %Int.as.AddWith.impl.Op.call.loc15_22, %specific_fn.loc15_39
// CHECK:STDOUT:   %.loc15_22.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call.loc15_22
// CHECK:STDOUT:   %.loc15_22.2: %i32 = converted %Int.as.AddWith.impl.Op.call.loc15_22, %.loc15_22.1
// CHECK:STDOUT:   %.loc15_54.1: %i32 = value_of_initializer %Take__carbon_thunk.call.loc15_54
// CHECK:STDOUT:   %.loc15_54.2: %i32 = converted %Take__carbon_thunk.call.loc15_54, %.loc15_54.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc15_39: init %i32 = call %bound_method.loc15_39.2(%.loc15_22.2, %.loc15_54.2)
// CHECK:STDOUT:   %Destroy.facet.loc12_62.1: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc12_62.19: %Destroy.type = converted bool, %Destroy.facet.loc12_62.1 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %Destroy.facet.loc12_62.2: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc12_62.20: %Destroy.type = converted bool, %Destroy.facet.loc12_62.2 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc12_62.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc12_62.8)
// CHECK:STDOUT:   %Destroy.facet.loc12_62.3: %Destroy.type = facet_value constants.%optional, (constants.%DestroyImpl.impl_witness.e4b, constants.%custom_witness.2b2) [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   %.loc12_62.21: %Destroy.type = converted constants.%optional, %Destroy.facet.loc12_62.3 [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   %Destroy.facet.loc12_62.4: %Destroy.type = facet_value constants.%optional, (constants.%DestroyImpl.impl_witness.e4b, constants.%custom_witness.2b2) [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   %.loc12_62.22: %Destroy.type = converted constants.%optional, %Destroy.facet.loc12_62.4 [concrete = constants.%Destroy.facet.c06]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc12_62.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc12_62.3)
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
// CHECK:STDOUT:   %T.220e40.1: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.3ea: type = fn_type @Optional.HasValue, @Optional(%T.220e40.1) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.f2f: %Optional.HasValue.type.3ea = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.5f3: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.dac: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.5f3) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.be6: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.bff: %ptr.as.OptionalStorage.impl.Has.type.be6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.b0c: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.bf1: %ptr.as.OptionalStorage.impl.Some.type.b0c = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.b24: <witness> = lookup_impl_witness %MaybeUnformed.dac, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.9d7: <witness> = lookup_impl_witness %MaybeUnformed.dac, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.3db: %Destroy.type = facet_value %MaybeUnformed.dac, (%SubobjectDestroy.lookup_impl_witness.b24, %DestroyImpl.lookup_impl_witness.9d7) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.d72: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.110, @ptr.as.OptionalStorage.impl(%i32) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.3c0: %OptionalStorage.type = facet_value %ptr.a17, (%OptionalStorage.impl_witness.d72) [concrete]
// CHECK:STDOUT:   %Optional.785: type = class_type @Optional, @Optional(%OptionalStorage.facet.3c0) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.type.1ba: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.3c0) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.4cd: %Optional.HasValue.type.1ba = struct_value () [concrete]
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
// CHECK:STDOUT:   %StdOptional.a90: type = class_type @StdOptional, @StdOptional(%Optional.785) [concrete]
// CHECK:STDOUT:   %pattern_type.f33: type = pattern_type %Optional.785 [concrete]
// CHECK:STDOUT:   %tuple.type.c92: type = tuple_type (%Optional.785) [concrete]
// CHECK:STDOUT:   %.44e: type = custom_layout_type {size=8, align=8, .Some@0: %tuple.type.c92} [concrete]
// CHECK:STDOUT:   %StdOptional.Some.type.f67: type = fn_type @StdOptional.Some, @StdOptional(%Optional.785) [concrete]
// CHECK:STDOUT:   %StdOptional.Some.352: %StdOptional.Some.type.f67 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.500: %.44e = uninitialized_value [concrete]
// CHECK:STDOUT:   %StdOptional.val.5a2: %StdOptional.a90 = struct_value (%int_1.5c2, %uninit.500) [concrete]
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
// CHECK:STDOUT:   %pattern_type.fb8: type = pattern_type %StdOptional.a90 [concrete]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %StdOptional.Some.352, @StdOptional.Some(%Optional.785) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.51c: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.785)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.b02b67.2: type = facet_type <@ImplicitAs, @ImplicitAs(%T.67d)> [symbolic]
// CHECK:STDOUT:   %U.862: %ImplicitAs.type.b02b67.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.type.dba: type = fn_type @const.as.ImplicitAs.impl.Convert, @const.as.ImplicitAs.impl(%T.67d, %U.862) [symbolic]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.de3: %const.as.ImplicitAs.impl.Convert.type.dba = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.5bd: type = facet_type <@OptionalAs, @OptionalAs(%T.220e40.1)> [symbolic]
// CHECK:STDOUT:   %U.c66: %OptionalAs.type.5bd = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.c47: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.0c0(%T.220e40.1, %U.c66) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.f83: %U.as_type.as.ImplicitAs.impl.Convert.type.c47 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.987: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.3c0)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.type.b2a: type = fn_type @T.as_type.as.OptionalAs.impl.Convert, @T.as_type.as.OptionalAs.impl(%T.220e40.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.c36: %T.as_type.as.OptionalAs.impl.Convert.type.b2a = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.impl_witness.d02: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.98f, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.3c0) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet: %OptionalAs.type.987 = facet_value %ptr.a17, (%OptionalAs.impl_witness.d02) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.ec2: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.653, @U.as_type.as.ImplicitAs.impl.0c0(%OptionalStorage.facet.3c0, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.7a7: %ImplicitAs.type.51c = facet_value %ptr.a17, (%ImplicitAs.impl_witness.ec2) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.b21: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.c21, @const.as.ImplicitAs.impl(%Optional.785, %ImplicitAs.facet.7a7) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d8d: %ImplicitAs.type.51c = facet_value %const.f38, (%ImplicitAs.impl_witness.b21) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.5c2: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.785, %ImplicitAs.facet.d8d) [concrete]
// CHECK:STDOUT:   %.d85: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.5c2, %ImplicitAs.facet.d8d [concrete]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.type.d51: type = fn_type @const.as.ImplicitAs.impl.Convert, @const.as.ImplicitAs.impl(%Optional.785, %ImplicitAs.facet.7a7) [concrete]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.550: %const.as.ImplicitAs.impl.Convert.type.d51 = struct_value () [concrete]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %const.as.ImplicitAs.impl.Convert.550, @const.as.ImplicitAs.impl.Convert(%Optional.785, %ImplicitAs.facet.7a7) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_28.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b46: %SubobjectDestroy.type = facet_value %Optional.785, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.977: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b46) [concrete]
// CHECK:STDOUT:   %Destroy.facet.3a3: %Destroy.type = facet_value %Optional.785, (%custom_witness.b80ef6.4, %DestroyImpl.impl_witness.977) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.6d5: %Copy.type = facet_value %StdOptional.a90, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.e42: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.6d5) [concrete]
// CHECK:STDOUT:   %.f8ac: type = fn_type_with_self_type %Copy.WithSelf.Op.type.e42, %Copy.facet.6d5 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %StdOptional.val.5a2, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_28.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.5: %SubobjectDestroy.WithSelf.Op.type.6870fd.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Destroy.facet.80c: %Destroy.type = facet_value bool, (%custom_witness.b80ef6.5, %DestroyImpl.impl_witness.778) [concrete]
// CHECK:STDOUT:   %optional.cpp_destructor.type: type = fn_type @optional.cpp_destructor [concrete]
// CHECK:STDOUT:   %optional.cpp_destructor: %optional.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.2b2: <witness> = custom_witness (%optional.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e5d: %SubobjectDestroy.type = facet_value %optional, (%custom_witness.2b2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2a3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e5d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e2: %Destroy.type = facet_value %optional, (%custom_witness.2b2, %DestroyImpl.impl_witness.2a3) [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.f33 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %pattern_type.6c1: type = pattern_type %tuple.type.c92 [concrete]
// CHECK:STDOUT:   %.630: %pattern_type.6c1 = tuple_pattern (%p.patt) [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.916: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.87c: <specific function> = specific_function %Optional.HasValue.4cd, @Optional.HasValue(%OptionalStorage.facet.3c0) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.b10: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.5e1: <witness> = impl_witness imports.%Copy.impl_witness_table.bda [concrete]
// CHECK:STDOUT:   %Copy.facet.7af: %Copy.type = facet_value bool, (%Copy.impl_witness.5e1) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c98: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.7af) [concrete]
// CHECK:STDOUT:   %.68a: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c98, %Copy.facet.7af [concrete]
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
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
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
// CHECK:STDOUT:   %Core.import_ref.11c: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.3db)]
// CHECK:STDOUT:   %Core.import_ref.814 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.470: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.b0c) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.bf1)]
// CHECK:STDOUT:   %Core.import_ref.8ea: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.be6) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.bff)]
// CHECK:STDOUT:   %Core.import_ref.0e8 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.713 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.110 = impl_witness_table (%Core.import_ref.11c, %Core.import_ref.814, %Core.import_ref.470, %Core.import_ref.8ea, %Core.import_ref.0e8, %Core.import_ref.713), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6942: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.3ea) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.f2f)]
// CHECK:STDOUT:   %Core.import_ref.74d0: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d0), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .StdOptional = %Core.StdOptional
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.StdOptional: %StdOptional.type = import_ref Core//prelude/types/cpp/sum, StdOptional, loaded [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %Core.import_ref.457: @StdOptional.%StdOptional.Some.type (%StdOptional.Some.type.867) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.Some (constants.%StdOptional.Some.ed3)]
// CHECK:STDOUT:   %Core.import_ref.b85: @StdOptional.%StdOptional (%StdOptional.476) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.val (constants.%StdOptional.val.18b)]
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
// CHECK:STDOUT:   %Core.import_ref.caf: @const.as.ImplicitAs.impl.%const.as.ImplicitAs.impl.Convert.type (%const.as.ImplicitAs.impl.Convert.type.dba) = import_ref Core//prelude/types/int, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @const.as.ImplicitAs.impl.%const.as.ImplicitAs.impl.Convert (constants.%const.as.ImplicitAs.impl.Convert.de3)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.c21 = impl_witness_table (%Core.import_ref.caf), @const.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.098: @U.as_type.as.ImplicitAs.impl.0c0.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.c47) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.0c0.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.f83)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.653 = impl_witness_table (%Core.import_ref.098), @U.as_type.as.ImplicitAs.impl.0c0 [concrete]
// CHECK:STDOUT:   %Core.import_ref.49b: @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert.type (%T.as_type.as.OptionalAs.impl.Convert.type.b2a) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert (constants.%T.as_type.as.OptionalAs.impl.Convert.c36)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.98f = impl_witness_table (%Core.import_ref.49b), @T.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.9c3: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.bda = impl_witness_table (%Core.import_ref.9c3), @bool.as.Copy.impl [concrete]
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
// CHECK:STDOUT:   %OptionalStorage.facet.loc11: %OptionalStorage.type = facet_value constants.%ptr.a17, (constants.%OptionalStorage.impl_witness.d72) [concrete = constants.%OptionalStorage.facet.3c0]
// CHECK:STDOUT:   %.loc11_28.1: %OptionalStorage.type = converted constants.%ptr.a17, %OptionalStorage.facet.loc11 [concrete = constants.%OptionalStorage.facet.3c0]
// CHECK:STDOUT:   %Optional.loc11: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.3c0) [concrete = constants.%Optional.785]
// CHECK:STDOUT:   %StdOptional.ref: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional: type = class_type @StdOptional, @StdOptional(constants.%Optional.785) [concrete = constants.%StdOptional.a90]
// CHECK:STDOUT:   %.loc11_27.4: %optional = acquire_value %.loc11_27.3
// CHECK:STDOUT:   %.loc11_28.2: ref %StdOptional.a90 = temporary_storage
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
// CHECK:STDOUT:   %.loc11_28.7: %StdOptional.Some.type.f67 = specific_constant imports.%Core.import_ref.457, @StdOptional(constants.%Optional.785) [concrete = constants.%StdOptional.Some.352]
// CHECK:STDOUT:   %Some.ref: %StdOptional.Some.type.f67 = name_ref Some, %.loc11_28.7 [concrete = constants.%StdOptional.Some.352]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %Some.ref, @StdOptional.Some(constants.%Optional.785) [concrete = constants.%StdOptional.Some.specific_fn]
// CHECK:STDOUT:   %.loc11_28.8: ref %StdOptional.a90 = splice_block %.loc11_28.2 {}
// CHECK:STDOUT:   %impl.elem0.loc11_28.1: %.d85 = impl_witness_access constants.%ImplicitAs.impl_witness.b21, element0 [concrete = constants.%const.as.ImplicitAs.impl.Convert.550]
// CHECK:STDOUT:   %bound_method.loc11_28.3: <bound method> = bound_method %value__carbon_thunk.call, %impl.elem0.loc11_28.1
// CHECK:STDOUT:   %specific_fn.loc11: <specific function> = specific_function %impl.elem0.loc11_28.1, @const.as.ImplicitAs.impl.Convert(constants.%Optional.785, constants.%ImplicitAs.facet.7a7) [concrete = constants.%const.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_28.4: <bound method> = bound_method %value__carbon_thunk.call, %specific_fn.loc11
// CHECK:STDOUT:   %.loc11_28.9: %const.f38 = acquire_value %value__carbon_thunk.call
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.call: init %Optional.785 = call %bound_method.loc11_28.4(%.loc11_28.9)
// CHECK:STDOUT:   %.loc11_28.10: init %Optional.785 = converted %value__carbon_thunk.call, %const.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc11_28.11: ref %Optional.785 = temporary_storage
// CHECK:STDOUT:   %.loc11_28.12: ref %Optional.785 = temporary %.loc11_28.11, %.loc11_28.10
// CHECK:STDOUT:   %.loc11_28.13: %Optional.785 = acquire_value %.loc11_28.12
// CHECK:STDOUT:   %StdOptional.Some.call: init %StdOptional.a90 to %.loc11_28.8 = call %StdOptional.Some.specific_fn(%.loc11_28.13)
// CHECK:STDOUT:   assign %.loc11_28.2, %StdOptional.Some.call
// CHECK:STDOUT:   %Destroy.facet.loc11_28.1: %Destroy.type = facet_value constants.%Optional.785, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.977) [concrete = constants.%Destroy.facet.3a3]
// CHECK:STDOUT:   %.loc11_28.14: %Destroy.type = converted constants.%Optional.785, %Destroy.facet.loc11_28.1 [concrete = constants.%Destroy.facet.3a3]
// CHECK:STDOUT:   %Destroy.facet.loc11_28.2: %Destroy.type = facet_value constants.%Optional.785, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.977) [concrete = constants.%Destroy.facet.3a3]
// CHECK:STDOUT:   %.loc11_28.15: %Destroy.type = converted constants.%Optional.785, %Destroy.facet.loc11_28.2 [concrete = constants.%Destroy.facet.3a3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc11_28.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc11_28.12)
// CHECK:STDOUT:   br !.loc11_28.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc11_28.2:
// CHECK:STDOUT:   %.loc11_28.16: %StdOptional.a90 = specific_constant imports.%Core.import_ref.b85, @StdOptional(constants.%Optional.785) [concrete = constants.%StdOptional.val.5a2]
// CHECK:STDOUT:   %None.ref.loc11: %StdOptional.a90 = name_ref None, %.loc11_28.16 [concrete = constants.%StdOptional.val.5a2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc11_28.2: %.f8ac = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc11_28.5: <bound method> = bound_method %None.ref.loc11, %impl.elem0.loc11_28.2 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc11_28.17: ref %StdOptional.a90 = splice_block %.loc11_28.2 {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %StdOptional.a90 to %.loc11_28.17 = call %bound_method.loc11_28.5(%None.ref.loc11) [concrete = constants.%StdOptional.val.5a2]
// CHECK:STDOUT:   assign %.loc11_28.2, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   br !.loc11_28.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc11_28.3:
// CHECK:STDOUT:   %.loc11_28.18: %StdOptional.a90 = acquire_value %.loc11_28.2
// CHECK:STDOUT:   %Destroy.facet.loc11_28.3: %Destroy.type = facet_value bool, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.778) [concrete = constants.%Destroy.facet.80c]
// CHECK:STDOUT:   %.loc11_28.19: %Destroy.type = converted bool, %Destroy.facet.loc11_28.3 [concrete = constants.%Destroy.facet.80c]
// CHECK:STDOUT:   %Destroy.facet.loc11_28.4: %Destroy.type = facet_value bool, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.778) [concrete = constants.%Destroy.facet.80c]
// CHECK:STDOUT:   %.loc11_28.20: %Destroy.type = converted bool, %Destroy.facet.loc11_28.4 [concrete = constants.%Destroy.facet.80c]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc11_28.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc11_28.5)
// CHECK:STDOUT:   %Destroy.facet.loc11_27.1: %Destroy.type = facet_value constants.%optional, (constants.%custom_witness.2b2, constants.%DestroyImpl.impl_witness.2a3) [concrete = constants.%Destroy.facet.9e2]
// CHECK:STDOUT:   %.loc11_27.5: %Destroy.type = converted constants.%optional, %Destroy.facet.loc11_27.1 [concrete = constants.%Destroy.facet.9e2]
// CHECK:STDOUT:   %Destroy.facet.loc11_27.2: %Destroy.type = facet_value constants.%optional, (constants.%custom_witness.2b2, constants.%DestroyImpl.impl_witness.2a3) [concrete = constants.%Destroy.facet.9e2]
// CHECK:STDOUT:   %.loc11_27.6: %Destroy.type = converted constants.%optional, %Destroy.facet.loc11_27.2 [concrete = constants.%Destroy.facet.9e2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc11_27: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc11_27.3)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.f33 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:     %.loc12_17: %pattern_type.6c1 = tuple_pattern (%p.patt) [concrete = constants.%.630]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12_40.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc12_40.1: <bound method> = bound_method %int_0, %impl.elem0.loc12_40.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc12_40.1: <specific function> = specific_function %impl.elem0.loc12_40.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc12_40.2: <bound method> = bound_method %int_0, %specific_fn.loc12_40.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12: init %u1 = call %bound_method.loc12_40.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_40.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_40.2: %u1 = converted %int_0, %.loc12_40.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_40.3: ref %u1 = class_element_access %.loc11_28.18, element0
// CHECK:STDOUT:   %impl.elem0.loc12_40.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc12_40.3: <bound method> = bound_method %.loc12_40.2, %impl.elem0.loc12_40.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.916]
// CHECK:STDOUT:   %specific_fn.loc12_40.2: <specific function> = specific_function %impl.elem0.loc12_40.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc12_40.4: <bound method> = bound_method %.loc12_40.2, %specific_fn.loc12_40.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc12_40.4: %u1 = acquire_value %.loc12_40.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc12: init bool = call %bound_method.loc12_40.4(%.loc12_40.2, %.loc12_40.4)
// CHECK:STDOUT:   %.loc12_40.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc12
// CHECK:STDOUT:   %.loc12_40.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc12, %.loc12_40.5
// CHECK:STDOUT:   if %.loc12_40.6 br !match.case.then.loc12 else br !match.case.else.loc12
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc12:
// CHECK:STDOUT:   %.loc12_40.7: ref %.44e = class_element_access %.loc11_28.18, element1
// CHECK:STDOUT:   %.loc12_40.8: ref %tuple.type.c92 = class_element_access %.loc12_40.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %Optional.785 = tuple_access %.loc12_40.8, element0
// CHECK:STDOUT:   %.loc12_40.9: %Optional.785 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %.loc12_37.1: type = splice_block %Optional.loc12 [concrete = constants.%Optional.785] {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ptr: type = ptr_type %i32.loc12 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     %OptionalStorage.facet.loc12: %OptionalStorage.type = facet_value %ptr, (constants.%OptionalStorage.impl_witness.d72) [concrete = constants.%OptionalStorage.facet.3c0]
// CHECK:STDOUT:     %.loc12_37.2: %OptionalStorage.type = converted %ptr, %OptionalStorage.facet.loc12 [concrete = constants.%OptionalStorage.facet.3c0]
// CHECK:STDOUT:     %Optional.loc12: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.3c0) [concrete = constants.%Optional.785]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %p: %Optional.785 = wrapper_binding p, %.loc12_40.9
// CHECK:STDOUT:   %p.ref: %Optional.785 = name_ref p, %p
// CHECK:STDOUT:   %.loc13: %Optional.HasValue.type.1ba = specific_constant imports.%Core.import_ref.6942, @Optional(constants.%OptionalStorage.facet.3c0) [concrete = constants.%Optional.HasValue.4cd]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.1ba = name_ref HasValue, %.loc13 [concrete = constants.%Optional.HasValue.4cd]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %p.ref, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.3c0) [concrete = constants.%Optional.HasValue.specific_fn.87c]
// CHECK:STDOUT:   %bound_method.loc13: <bound method> = bound_method %p.ref, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc13(%p.ref)
// CHECK:STDOUT:   return %Optional.HasValue.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc12:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.fb8 = expr_pattern %None.ref.loc15 in [concrete] {
// CHECK:STDOUT:       %.loc15_10.2: %StdOptional.a90 = specific_constant imports.%Core.import_ref.b85, @StdOptional(constants.%Optional.785) [concrete = constants.%StdOptional.val.5a2]
// CHECK:STDOUT:       %None.ref.loc15: %StdOptional.a90 = name_ref None, %.loc15_10.2 [concrete = constants.%StdOptional.val.5a2]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc15_10.1: %StdOptional.a90 = splice_block %None.ref.loc15 [concrete = constants.%StdOptional.val.5a2] {
// CHECK:STDOUT:     %.loc15_10.2: %StdOptional.a90 = specific_constant imports.%Core.import_ref.b85, @StdOptional(constants.%Optional.785) [concrete = constants.%StdOptional.val.5a2]
// CHECK:STDOUT:     %None.ref.loc15: %StdOptional.a90 = name_ref None, %.loc15_10.2 [concrete = constants.%StdOptional.val.5a2]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc15_16.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc15_16.1: <bound method> = bound_method %int_1, %impl.elem0.loc15_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc15_16.1: <specific function> = specific_function %impl.elem0.loc15_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_16.2: <bound method> = bound_method %int_1, %specific_fn.loc15_16.1 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15: init %u1 = call %bound_method.loc15_16.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_16.2: %u1 = converted %int_1, %.loc15_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_16.3: ref %u1 = class_element_access %.loc11_28.18, element0
// CHECK:STDOUT:   %impl.elem0.loc15_16.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc15_16.3: <bound method> = bound_method %.loc15_16.2, %impl.elem0.loc15_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc15_16.2: <specific function> = specific_function %impl.elem0.loc15_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc15_16.4: <bound method> = bound_method %.loc15_16.2, %specific_fn.loc15_16.2 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc15_16.4: %u1 = acquire_value %.loc15_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc15: init bool = call %bound_method.loc15_16.4(%.loc15_16.2, %.loc15_16.4)
// CHECK:STDOUT:   %.loc15_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc15
// CHECK:STDOUT:   %.loc15_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc15, %.loc15_16.5
// CHECK:STDOUT:   if %.loc15_16.6 br !match.case.then.loc15 else br !match.case.else.loc15
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc15:
// CHECK:STDOUT:   %false.loc16: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc16: %.68a = impl_witness_access constants.%Copy.impl_witness.5e1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc16: <bound method> = bound_method %false.loc16, %impl.elem0.loc16 [concrete = constants.%bool.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc16: init bool = call %bound_method.loc16(%false.loc16) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc16
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc15:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %false.loc19: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0.loc19: %.68a = impl_witness_access constants.%Copy.impl_witness.5e1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc19: <bound method> = bound_method %false.loc19, %impl.elem0.loc19 [concrete = constants.%bool.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc19: init bool = call %bound_method.loc19(%false.loc19) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_28.1(%self.param: ref %Optional.785) = "no_op";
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
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.bd0: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f84392.1: %facet_type.bd0 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.476: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.f27: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.e40: %T.as_type.as.OptionalStorage.impl.Get.type.f27 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.18e: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.463: %T.as_type.as.OptionalStorage.impl.Has.type.18e = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.292: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.ae9: %T.as_type.as.OptionalStorage.impl.Some.type.292 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.b57: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.791: %T.as_type.as.OptionalStorage.impl.None.type.b57 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.74b: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.5f7: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.34d: %Destroy.type = facet_value %DefaultOptionalStorage.476, (%SubobjectDestroy.lookup_impl_witness.74b, %DestroyImpl.lookup_impl_witness.5f7) [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_27 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.bd0 = facet_value %i32, (%custom_witness.b80ef6.1, %DestroyImpl.impl_witness.077, %Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.af2: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.023: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.aee: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.023 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.9a3, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Destroy.facet.046: %Destroy.type = facet_value %i32, (%custom_witness.b80ef6.1, %DestroyImpl.impl_witness.077) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Destroy.facet.80c: %Destroy.type = facet_value bool, (%custom_witness.b80ef6.4, %DestroyImpl.impl_witness.778) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.8b4: %Destroy.type = facet_value %DefaultOptionalStorage.af2, (%custom_witness.b80ef6.6, %DestroyImpl.impl_witness.ac6) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.78c: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.1c4, @T.as_type.as.OptionalStorage.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.072: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.78c) [concrete]
// CHECK:STDOUT:   %Optional.561: type = class_type @Optional, @Optional(%OptionalStorage.facet.072) [concrete]
// CHECK:STDOUT:   %pattern_type.ac2: type = pattern_type %Optional.561 [concrete]
// CHECK:STDOUT:   %o.patt.64f: %pattern_type.ac2 = value_binding_pattern o [concrete]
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
// CHECK:STDOUT:   %Copy.facet.8eb: %Copy.type = facet_value %StdOptional.92e, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.ad5: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.8eb) [concrete]
// CHECK:STDOUT:   %.cca: type = fn_type_with_self_type %Copy.WithSelf.Op.type.ad5, %Copy.facet.8eb [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %StdOptional.val.7e8, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.cab: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.561)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.type.1b5: type = fn_type @StdOptional.as.ImplicitAs.impl.Convert, @StdOptional.as.ImplicitAs.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.e96: %StdOptional.as.ImplicitAs.impl.Convert.type.1b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.type.5a1: type = fn_type @Optional.as.ImplicitAs.impl.Convert, @Optional.as.ImplicitAs.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.e6c: %Optional.as.ImplicitAs.impl.Convert.type.5a1 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c99: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.bd9, @StdOptional.as.ImplicitAs.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.4ea: %ImplicitAs.type.cab = facet_value %StdOptional.92e, (%ImplicitAs.impl_witness.c99) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.f54: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.561, %ImplicitAs.facet.4ea) [concrete]
// CHECK:STDOUT:   %.b3f: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.f54, %ImplicitAs.facet.4ea [concrete]
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.type.d5c: type = fn_type @StdOptional.as.ImplicitAs.impl.Convert, @StdOptional.as.ImplicitAs.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.b79: %StdOptional.as.ImplicitAs.impl.Convert.type.d5c = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %StdOptional.as.ImplicitAs.impl.Convert.b79, @StdOptional.as.ImplicitAs.impl.Convert(%facet_value) [concrete]
// CHECK:STDOUT:   %Take.cpp_overload_set.type: type = cpp_overload_set_type @Take.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Take.cpp_overload_set.value: %Take.cpp_overload_set.type = cpp_overload_set_value @Take.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Take__carbon_thunk.type: type = fn_type @Take__carbon_thunk [concrete]
// CHECK:STDOUT:   %Take__carbon_thunk: %Take__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.34c: type = facet_type <@ImplicitAs, @ImplicitAs(%StdOptional.92e)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.047: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.3b8, @Optional.as.ImplicitAs.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.5d1: %ImplicitAs.type.34c = facet_value %Optional.561, (%ImplicitAs.impl_witness.047) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.68c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%StdOptional.92e, %ImplicitAs.facet.5d1) [concrete]
// CHECK:STDOUT:   %.2cd: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.68c, %ImplicitAs.facet.5d1 [concrete]
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.type.c40: type = fn_type @Optional.as.ImplicitAs.impl.Convert, @Optional.as.ImplicitAs.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.d76: %Optional.as.ImplicitAs.impl.Convert.type.c40 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Optional.as.ImplicitAs.impl.Convert.d76, @Optional.as.ImplicitAs.impl.Convert(%facet_value) [concrete]
// CHECK:STDOUT:   %optional.optional.cpp_overload_set.type: type = cpp_overload_set_type @optional.optional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.optional.cpp_overload_set.value: %optional.optional.cpp_overload_set.type = cpp_overload_set_value @optional.optional.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional__carbon_thunk.type: type = fn_type @optional__carbon_thunk [concrete]
// CHECK:STDOUT:   %optional__carbon_thunk: %optional__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.type: type = cpp_overload_set_type @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.type: type = fn_type @emplace__carbon_thunk [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk: %emplace__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.type: type = cpp_overload_set_type @TakeRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.value: %TakeRef.cpp_overload_set.type = cpp_overload_set_value @TakeRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.333: type = const_type %optional [concrete]
// CHECK:STDOUT:   %ptr.39a: type = ptr_type %const.333 [concrete]
// CHECK:STDOUT:   %TakeRef__carbon_thunk.type: type = fn_type @TakeRef__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakeRef__carbon_thunk: %TakeRef__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_36.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_36.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.af1: %SubobjectDestroy.type = facet_value %.ece, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.271: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.af1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4f4: %Destroy.type = facet_value %.ece, (%custom_witness.b80ef6.9, %DestroyImpl.impl_witness.271) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.42b: %Destroy.type = facet_value %u1, (%custom_witness.b80ef6.7, %DestroyImpl.impl_witness.1e5) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.11: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_36.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.11: %SubobjectDestroy.WithSelf.Op.type.6870fd.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ca: %SubobjectDestroy.type = facet_value %StdOptional.92e, (%custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.188: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ca) [concrete]
// CHECK:STDOUT:   %Destroy.facet.2fb: %Destroy.type = facet_value %StdOptional.92e, (%custom_witness.b80ef6.11, %DestroyImpl.impl_witness.188) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.12: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_49 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.12: %SubobjectDestroy.WithSelf.Op.type.6870fd.12 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.12: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.12), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.278: %SubobjectDestroy.type = facet_value %Optional.561, (%custom_witness.b80ef6.12) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dd0: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.278) [concrete]
// CHECK:STDOUT:   %Destroy.facet.58d: %Destroy.type = facet_value %Optional.561, (%custom_witness.b80ef6.12, %DestroyImpl.impl_witness.dd0) [concrete]
// CHECK:STDOUT:   %optional.cpp_destructor.type: type = fn_type @optional.cpp_destructor [concrete]
// CHECK:STDOUT:   %optional.cpp_destructor: %optional.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.2b2: <witness> = custom_witness (%optional.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.86e: %SubobjectDestroy.type = facet_value %optional, (%custom_witness.2b2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e4b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.86e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6c5: %Destroy.type = facet_value %optional, (%custom_witness.2b2, %DestroyImpl.impl_witness.e4b) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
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
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.e6b: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.34d)]
// CHECK:STDOUT:   %Core.import_ref.66d: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.b57) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.791)]
// CHECK:STDOUT:   %Core.import_ref.32c2: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.292) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.ae9)]
// CHECK:STDOUT:   %Core.import_ref.801: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.18e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.463)]
// CHECK:STDOUT:   %Core.import_ref.eec: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.f27) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.e40)]
// CHECK:STDOUT:   %Core.import_ref.a6a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.1c4 = impl_witness_table (%Core.import_ref.e6b, %Core.import_ref.66d, %Core.import_ref.32c2, %Core.import_ref.801, %Core.import_ref.eec, %Core.import_ref.a6a), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d0: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d0), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.06b: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.023) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.aee)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.9a3 = impl_witness_table (%Core.import_ref.06b), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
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
// CHECK:STDOUT:   %Core.import_ref.b85: @StdOptional.%StdOptional (%StdOptional.476) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.%StdOptional.val (constants.%StdOptional.val.18b)]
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
// CHECK:STDOUT:   %Core.import_ref.bf1: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/cpp/sum, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.bf1), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.532: @StdOptional.as.ImplicitAs.impl.%StdOptional.as.ImplicitAs.impl.Convert.type (%StdOptional.as.ImplicitAs.impl.Convert.type.1b5) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @StdOptional.as.ImplicitAs.impl.%StdOptional.as.ImplicitAs.impl.Convert (constants.%StdOptional.as.ImplicitAs.impl.Convert.e96)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.bd9 = impl_witness_table (%Core.import_ref.532), @StdOptional.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6ae1: @Optional.as.ImplicitAs.impl.%Optional.as.ImplicitAs.impl.Convert.type (%Optional.as.ImplicitAs.impl.Convert.type.5a1) = import_ref Core//prelude/types/cpp/sum, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.ImplicitAs.impl.%Optional.as.ImplicitAs.impl.Convert (constants.%Optional.as.ImplicitAs.impl.Convert.e6c)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.3b8 = impl_witness_table (%Core.import_ref.6ae1), @Optional.as.ImplicitAs.impl [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %emplace__carbon_thunk.decl: %emplace__carbon_thunk.type = fn_decl @emplace__carbon_thunk [concrete = constants.%emplace__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakeRef.cpp_overload_set.value: %TakeRef.cpp_overload_set.type = cpp_overload_set_value @TakeRef.cpp_overload_set [concrete = constants.%TakeRef.cpp_overload_set.value]
// CHECK:STDOUT:   %TakeRef__carbon_thunk.decl: %TakeRef__carbon_thunk.type = fn_decl @TakeRef__carbon_thunk [concrete = constants.%TakeRef__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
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
// CHECK:STDOUT:   %.loc12_49.15: %StdOptional.92e = specific_constant imports.%Core.import_ref.b85, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   %None.ref: %StdOptional.92e = name_ref None, %.loc12_49.15 [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc12_49.1: %.cca = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc12_49.3: <bound method> = bound_method %None.ref, %impl.elem0.loc12_49.1 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc12_49.16: ref %StdOptional.92e = splice_block %.loc12_49.5 {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %StdOptional.92e to %.loc12_49.16 = call %bound_method.loc12_49.3(%None.ref) [concrete = constants.%StdOptional.val.7e8]
// CHECK:STDOUT:   assign %.loc12_49.5, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   br !.loc12_49.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_49.3:
// CHECK:STDOUT:   %.loc12_49.17: %StdOptional.92e = acquire_value %.loc12_49.5
// CHECK:STDOUT:   %impl.elem0.loc12_49.2: %.b3f = impl_witness_access constants.%ImplicitAs.impl_witness.c99, element0 [concrete = constants.%StdOptional.as.ImplicitAs.impl.Convert.b79]
// CHECK:STDOUT:   %bound_method.loc12_49.4: <bound method> = bound_method %.loc12_49.17, %impl.elem0.loc12_49.2
// CHECK:STDOUT:   %facet_value.loc12_49.1: %facet_type.bd0 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc12_49.18: %facet_type.bd0 = converted constants.%i32, %facet_value.loc12_49.1 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %facet_value.loc12_49.2: %facet_type.bd0 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc12_49.19: %facet_type.bd0 = converted constants.%i32, %facet_value.loc12_49.2 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %specific_fn.loc12: <specific function> = specific_function %impl.elem0.loc12_49.2, @StdOptional.as.ImplicitAs.impl.Convert(constants.%facet_value) [concrete = constants.%StdOptional.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc12_49.5: <bound method> = bound_method %.loc12_49.17, %specific_fn.loc12
// CHECK:STDOUT:   %.loc12_49.20: ref %Optional.561 = temporary_storage
// CHECK:STDOUT:   %StdOptional.as.ImplicitAs.impl.Convert.call: init %Optional.561 to %.loc12_49.20 = call %bound_method.loc12_49.5(%.loc12_49.17)
// CHECK:STDOUT:   %.loc12_49.21: init %Optional.561 = converted %.loc12_49.17, %StdOptional.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc12_49.22: ref %Optional.561 = temporary %.loc12_49.20, %.loc12_49.21
// CHECK:STDOUT:   %.loc12_49.23: %Optional.561 = acquire_value %.loc12_49.22
// CHECK:STDOUT:   %.loc12_49.24: %Optional.561 = converted %.loc12_49.2, %.loc12_49.23
// CHECK:STDOUT:   %.loc12_27.1: type = splice_block %Optional [concrete = constants.%Optional.561] {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %OptionalStorage.facet: %OptionalStorage.type = facet_value %i32.loc12, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:     %.loc12_27.2: %OptionalStorage.type = converted %i32.loc12, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:     %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %o: %Optional.561 = wrapper_binding o, %.loc12_49.24
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %o.patt: %pattern_type.ac2 = value_binding_pattern o [concrete = constants.%o.patt.64f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc13_10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Take.ref: %Take.cpp_overload_set.type = name_ref Take, imports.%Take.cpp_overload_set.value [concrete = constants.%Take.cpp_overload_set.value]
// CHECK:STDOUT:   %o.ref.loc13_19: %Optional.561 = name_ref o, %o
// CHECK:STDOUT:   %StdOptional.ref.loc13_19.1: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc13_19.1: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %StdOptional.ref.loc13_19.2: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc13_19.2: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %impl.elem0.loc13_19.1: %.2cd = impl_witness_access constants.%ImplicitAs.impl_witness.047, element0 [concrete = constants.%Optional.as.ImplicitAs.impl.Convert.d76]
// CHECK:STDOUT:   %bound_method.loc13_19.1: <bound method> = bound_method %o.ref.loc13_19, %impl.elem0.loc13_19.1
// CHECK:STDOUT:   %facet_value.loc13_19.1: %facet_type.bd0 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc13_19.1: %facet_type.bd0 = converted constants.%i32, %facet_value.loc13_19.1 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %facet_value.loc13_19.2: %facet_type.bd0 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc13_19.2: %facet_type.bd0 = converted constants.%i32, %facet_value.loc13_19.2 [concrete = constants.%facet_value]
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
// CHECK:STDOUT:   %impl.elem0.loc13_19.2: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc13_19.3: <bound method> = bound_method %int_0.loc13_19, %impl.elem0.loc13_19.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc13_19.2: <specific function> = specific_function %impl.elem0.loc13_19.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_19.4: <bound method> = bound_method %int_0.loc13_19, %specific_fn.loc13_19.2 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19: init %u1 = call %bound_method.loc13_19.4(%int_0.loc13_19) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_19.10: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_19.11: %u1 = converted %int_0.loc13_19, %.loc13_19.10 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_19.12: ref %u1 = class_element_access %.loc13_19.6, element0
// CHECK:STDOUT:   %impl.elem0.loc13_19.3: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc13_19.5: <bound method> = bound_method %.loc13_19.11, %impl.elem0.loc13_19.3 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc13_19.3: <specific function> = specific_function %impl.elem0.loc13_19.3, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc13_19.6: <bound method> = bound_method %.loc13_19.11, %specific_fn.loc13_19.3 [concrete = constants.%bound_method.cee]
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
// CHECK:STDOUT:   %impl.elem0.loc13_19.4: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc13_19.8: <bound method> = bound_method %.loc13_19.18, %impl.elem0.loc13_19.4
// CHECK:STDOUT:   %specific_fn.loc13_19.4: <specific function> = specific_function %impl.elem0.loc13_19.4, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_19.9: <bound method> = bound_method %.loc13_19.18, %specific_fn.loc13_19.4
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc13_19: init %i32 = call %bound_method.loc13_19.9(%.loc13_19.18)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc13_19.2: %ptr.a17 = addr_of %args.var.1
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc13_19: ref %i32 = call imports.%emplace__carbon_thunk.decl(%.loc13_19.19, %addr.loc13_19.2)
// CHECK:STDOUT:   <elided>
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
// CHECK:STDOUT:   %o.ref.loc13_36: %Optional.561 = name_ref o, %o
// CHECK:STDOUT:   %StdOptional.ref.loc13_36.1: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc13_36.1: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %StdOptional.ref.loc13_36.2: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc13_36.2: type = class_type @StdOptional, @StdOptional(constants.%i32) [concrete = constants.%StdOptional.92e]
// CHECK:STDOUT:   %impl.elem0.loc13_36.1: %.2cd = impl_witness_access constants.%ImplicitAs.impl_witness.047, element0 [concrete = constants.%Optional.as.ImplicitAs.impl.Convert.d76]
// CHECK:STDOUT:   %bound_method.loc13_36.1: <bound method> = bound_method %o.ref.loc13_36, %impl.elem0.loc13_36.1
// CHECK:STDOUT:   %facet_value.loc13_36.1: %facet_type.bd0 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc13_36.1: %facet_type.bd0 = converted constants.%i32, %facet_value.loc13_36.1 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %facet_value.loc13_36.2: %facet_type.bd0 = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc13_36.2: %facet_type.bd0 = converted constants.%i32, %facet_value.loc13_36.2 [concrete = constants.%facet_value]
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
// CHECK:STDOUT:   %impl.elem0.loc13_36.2: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc13_36.3: <bound method> = bound_method %int_0.loc13_36, %impl.elem0.loc13_36.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc13_36.2: <specific function> = specific_function %impl.elem0.loc13_36.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_36.4: <bound method> = bound_method %int_0.loc13_36, %specific_fn.loc13_36.2 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_36: init %u1 = call %bound_method.loc13_36.4(%int_0.loc13_36) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_36.10: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_36 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_36.11: %u1 = converted %int_0.loc13_36, %.loc13_36.10 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_36.12: ref %u1 = class_element_access %.loc13_36.6, element0
// CHECK:STDOUT:   %impl.elem0.loc13_36.3: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc13_36.5: <bound method> = bound_method %.loc13_36.11, %impl.elem0.loc13_36.3 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc13_36.3: <specific function> = specific_function %impl.elem0.loc13_36.3, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc13_36.6: <bound method> = bound_method %.loc13_36.11, %specific_fn.loc13_36.3 [concrete = constants.%bound_method.cee]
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
// CHECK:STDOUT:   %impl.elem0.loc13_36.4: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc13_36.8: <bound method> = bound_method %.loc13_36.18, %impl.elem0.loc13_36.4
// CHECK:STDOUT:   %specific_fn.loc13_36.4: <specific function> = specific_function %impl.elem0.loc13_36.4, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_36.9: <bound method> = bound_method %.loc13_36.18, %specific_fn.loc13_36.4
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc13_36: init %i32 = call %bound_method.loc13_36.9(%.loc13_36.18)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc13_36.2: %ptr.a17 = addr_of %args.var.2
// CHECK:STDOUT:   %emplace__carbon_thunk.call.loc13_36: ref %i32 = call imports.%emplace__carbon_thunk.decl(%.loc13_36.19, %addr.loc13_36.2)
// CHECK:STDOUT:   <elided>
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
// CHECK:STDOUT:   %impl.elem1: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc13_22.1: <bound method> = bound_method %Take__carbon_thunk.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc13_22: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc13_22.2: <bound method> = bound_method %Take__carbon_thunk.call, %specific_fn.loc13_22
// CHECK:STDOUT:   %.loc13_20.1: %i32 = value_of_initializer %Take__carbon_thunk.call
// CHECK:STDOUT:   %.loc13_20.2: %i32 = converted %Take__carbon_thunk.call, %.loc13_20.1
// CHECK:STDOUT:   %.loc13_37.3: %i32 = value_of_initializer %TakeRef__carbon_thunk.call
// CHECK:STDOUT:   %.loc13_37.4: %i32 = converted %TakeRef__carbon_thunk.call, %.loc13_37.3
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc13_22.2(%.loc13_20.2, %.loc13_37.4)
// CHECK:STDOUT:   %Destroy.facet.loc13_36.1: %Destroy.type = facet_value constants.%StdOptional.92e, (constants.%custom_witness.b80ef6.11, constants.%DestroyImpl.impl_witness.188) [concrete = constants.%Destroy.facet.2fb]
// CHECK:STDOUT:   %.loc13_36.23: %Destroy.type = converted constants.%StdOptional.92e, %Destroy.facet.loc13_36.1 [concrete = constants.%Destroy.facet.2fb]
// CHECK:STDOUT:   %Destroy.facet.loc13_36.2: %Destroy.type = facet_value constants.%StdOptional.92e, (constants.%custom_witness.b80ef6.11, constants.%DestroyImpl.impl_witness.188) [concrete = constants.%Destroy.facet.2fb]
// CHECK:STDOUT:   %.loc13_36.24: %Destroy.type = converted constants.%StdOptional.92e, %Destroy.facet.loc13_36.2 [concrete = constants.%Destroy.facet.2fb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_36: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc13_36.5)
// CHECK:STDOUT:   %Destroy.facet.loc13_19.1: %Destroy.type = facet_value constants.%StdOptional.92e, (constants.%custom_witness.b80ef6.11, constants.%DestroyImpl.impl_witness.188) [concrete = constants.%Destroy.facet.2fb]
// CHECK:STDOUT:   %.loc13_19.23: %Destroy.type = converted constants.%StdOptional.92e, %Destroy.facet.loc13_19.1 [concrete = constants.%Destroy.facet.2fb]
// CHECK:STDOUT:   %Destroy.facet.loc13_19.2: %Destroy.type = facet_value constants.%StdOptional.92e, (constants.%custom_witness.b80ef6.11, constants.%DestroyImpl.impl_witness.188) [concrete = constants.%Destroy.facet.2fb]
// CHECK:STDOUT:   %.loc13_19.24: %Destroy.type = converted constants.%StdOptional.92e, %Destroy.facet.loc13_19.2 [concrete = constants.%Destroy.facet.2fb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_19: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc13_19.5)
// CHECK:STDOUT:   %Destroy.facet.loc12_49.1: %Destroy.type = facet_value constants.%Optional.561, (constants.%custom_witness.b80ef6.12, constants.%DestroyImpl.impl_witness.dd0) [concrete = constants.%Destroy.facet.58d]
// CHECK:STDOUT:   %.loc12_49.25: %Destroy.type = converted constants.%Optional.561, %Destroy.facet.loc12_49.1 [concrete = constants.%Destroy.facet.58d]
// CHECK:STDOUT:   %Destroy.facet.loc12_49.2: %Destroy.type = facet_value constants.%Optional.561, (constants.%custom_witness.b80ef6.12, constants.%DestroyImpl.impl_witness.dd0) [concrete = constants.%Destroy.facet.58d]
// CHECK:STDOUT:   %.loc12_49.26: %Destroy.type = converted constants.%Optional.561, %Destroy.facet.loc12_49.2 [concrete = constants.%Destroy.facet.58d]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc12_49.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc12_49.22)
// CHECK:STDOUT:   %Destroy.facet.loc12_49.3: %Destroy.type = facet_value bool, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.778) [concrete = constants.%Destroy.facet.80c]
// CHECK:STDOUT:   %.loc12_49.27: %Destroy.type = converted bool, %Destroy.facet.loc12_49.3 [concrete = constants.%Destroy.facet.80c]
// CHECK:STDOUT:   %Destroy.facet.loc12_49.4: %Destroy.type = facet_value bool, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.778) [concrete = constants.%Destroy.facet.80c]
// CHECK:STDOUT:   %.loc12_49.28: %Destroy.type = converted bool, %Destroy.facet.loc12_49.4 [concrete = constants.%Destroy.facet.80c]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc12_49.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%.loc12_49.8)
// CHECK:STDOUT:   %Destroy.facet.loc12_49.5: %Destroy.type = facet_value constants.%optional, (constants.%custom_witness.2b2, constants.%DestroyImpl.impl_witness.e4b) [concrete = constants.%Destroy.facet.6c5]
// CHECK:STDOUT:   %.loc12_49.29: %Destroy.type = converted constants.%optional, %Destroy.facet.loc12_49.5 [concrete = constants.%Destroy.facet.6c5]
// CHECK:STDOUT:   %Destroy.facet.loc12_49.6: %Destroy.type = facet_value constants.%optional, (constants.%custom_witness.2b2, constants.%DestroyImpl.impl_witness.e4b) [concrete = constants.%Destroy.facet.6c5]
// CHECK:STDOUT:   %.loc12_49.30: %Destroy.type = converted constants.%optional, %Destroy.facet.loc12_49.6 [concrete = constants.%Destroy.facet.6c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc12_49.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc12_49.3)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_27(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_36.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_36.2(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc13_36.1: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %.loc13_36.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc13_36.1 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %Destroy.facet.loc13_36.2: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %.loc13_36.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc13_36.2 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_36.3(%self.param: ref %.ece) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_36.4(%self.param: ref %struct_type.discriminant.payload.023) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc13_36.1: ref %.ece = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc13_36.1: %Destroy.type = facet_value constants.%.ece, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.271) [concrete = constants.%Destroy.facet.4f4]
// CHECK:STDOUT:   %.loc13_36.2: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc13_36.1 [concrete = constants.%Destroy.facet.4f4]
// CHECK:STDOUT:   %Destroy.facet.loc13_36.2: %Destroy.type = facet_value constants.%.ece, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.271) [concrete = constants.%Destroy.facet.4f4]
// CHECK:STDOUT:   %.loc13_36.3: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc13_36.2 [concrete = constants.%Destroy.facet.4f4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_36.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc13_36.1)
// CHECK:STDOUT:   %.loc13_36.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc13_36.3: %Destroy.type = facet_value constants.%u1, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.1e5) [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %.loc13_36.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc13_36.3 [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %Destroy.facet.loc13_36.4: %Destroy.type = facet_value constants.%u1, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.1e5) [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %.loc13_36.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc13_36.4 [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_36.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc13_36.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_36.5(%self.param: ref %StdOptional.92e) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_49(%self.param: ref %Optional.561) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc12_49.1: ref %DefaultOptionalStorage.af2 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc12_49.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.af2, (constants.%custom_witness.b80ef6.6, constants.%DestroyImpl.impl_witness.ac6) [concrete = constants.%Destroy.facet.8b4]
// CHECK:STDOUT:   %.loc12_49.2: %Destroy.type = converted constants.%DefaultOptionalStorage.af2, %Destroy.facet.loc12_49.1 [concrete = constants.%Destroy.facet.8b4]
// CHECK:STDOUT:   %Destroy.facet.loc12_49.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.af2, (constants.%custom_witness.b80ef6.6, constants.%DestroyImpl.impl_witness.ac6) [concrete = constants.%Destroy.facet.8b4]
// CHECK:STDOUT:   %.loc12_49.3: %Destroy.type = converted constants.%DefaultOptionalStorage.af2, %Destroy.facet.loc12_49.2 [concrete = constants.%Destroy.facet.8b4]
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
// CHECK:STDOUT:   %T.220: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.786: type = fn_type @Optional.Get, @Optional(%T.220) [symbolic]
// CHECK:STDOUT:   %Optional.Get.2d0: %Optional.Get.type.786 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.3ea: type = fn_type @Optional.HasValue, @Optional(%T.220) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.f2f: %Optional.HasValue.type.3ea = struct_value () [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.5f3: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.dac: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.5f3) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.type.790: type = fn_type @ptr.as.OptionalStorage.impl.Get, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.50b: %ptr.as.OptionalStorage.impl.Get.type.790 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.be6: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.bff: %ptr.as.OptionalStorage.impl.Has.type.be6 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.b24: <witness> = lookup_impl_witness %MaybeUnformed.dac, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.9d7: <witness> = lookup_impl_witness %MaybeUnformed.dac, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.3db: %Destroy.type = facet_value %MaybeUnformed.dac, (%SubobjectDestroy.lookup_impl_witness.b24, %DestroyImpl.lookup_impl_witness.9d7) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.d72: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.110, @ptr.as.OptionalStorage.impl(%i32) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr.a17, (%OptionalStorage.impl_witness.d72) [concrete]
// CHECK:STDOUT:   %Optional.785: type = class_type @Optional, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %pattern_type.f33: type = pattern_type %Optional.785 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.f33 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.f33 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %R.type: type = fn_type @R [concrete]
// CHECK:STDOUT:   %R: %R.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.type.1ba: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.4cd: %Optional.HasValue.type.1ba = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.696: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.Get.084: %Optional.Get.type.696 = struct_value () [concrete]
// CHECK:STDOUT:   %TakePointer.cpp_overload_set.type: type = cpp_overload_set_type @TakePointer.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakePointer.cpp_overload_set.value: %TakePointer.cpp_overload_set.type = cpp_overload_set_value @TakePointer.cpp_overload_set [concrete]
// CHECK:STDOUT:   %StdOptional.type: type = parameterized_class_name_type @StdOptional [concrete]
// CHECK:STDOUT:   %StdOptional.generic: %StdOptional.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %StdOptional.Some.type.867: type = fn_type @StdOptional.Some, @StdOptional(%T.67d) [symbolic]
// CHECK:STDOUT:   %StdOptional.Some.ed3: %StdOptional.Some.type.867 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %StdOptional.a90: type = class_type @StdOptional, @StdOptional(%Optional.785) [concrete]
// CHECK:STDOUT:   %tuple.type.c92: type = tuple_type (%Optional.785) [concrete]
// CHECK:STDOUT:   %.44e: type = custom_layout_type {size=8, align=8, .Some@0: %tuple.type.c92} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.078: type = struct_type {.discriminant: %u1, .payload: %.44e} [concrete]
// CHECK:STDOUT:   %StdOptional.Some.type.f67: type = fn_type @StdOptional.Some, @StdOptional(%Optional.785) [concrete]
// CHECK:STDOUT:   %StdOptional.Some.352: %StdOptional.Some.type.f67 = struct_value () [concrete]
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %StdOptional.Some.352, @StdOptional.Some(%Optional.785) [concrete]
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
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N.fe9, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.87c: <specific function> = specific_function %Optional.HasValue.4cd, @Optional.HasValue(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.084, @Optional.Get(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.type: type = cpp_overload_set_type @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.860: type = ptr_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.type.12b0d0.1: type = fn_type @emplace__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.8001d1.1: %emplace__carbon_thunk.type.12b0d0.1 = struct_value () [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.type.12b0d0.2: type = fn_type @emplace__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %emplace__carbon_thunk.8001d1.2: %emplace__carbon_thunk.type.12b0d0.2 = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_61.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_61.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.5: %SubobjectDestroy.WithSelf.Op.type.6870fd.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b46: %SubobjectDestroy.type = facet_value %Optional.785, (%custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.977: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b46) [concrete]
// CHECK:STDOUT:   %Destroy.facet.3a3: %Destroy.type = facet_value %Optional.785, (%custom_witness.b80ef6.5, %DestroyImpl.impl_witness.977) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_61.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f36: %SubobjectDestroy.type = facet_value %.44e, (%custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f51: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f36) [concrete]
// CHECK:STDOUT:   %Destroy.facet.34df8: %Destroy.type = facet_value %.44e, (%custom_witness.b80ef6.7, %DestroyImpl.impl_witness.f51) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.42b: %Destroy.type = facet_value %u1, (%custom_witness.b80ef6.4, %DestroyImpl.impl_witness.1e5) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_61.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49d: %SubobjectDestroy.type = facet_value %StdOptional.a90, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dd1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.051: %Destroy.type = facet_value %StdOptional.a90, (%custom_witness.b80ef6.9, %DestroyImpl.impl_witness.dd1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .TakePointer = %TakePointer.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.11c: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.3db)]
// CHECK:STDOUT:   %Core.import_ref.814 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.a1a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.8ea: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.be6) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.bff)]
// CHECK:STDOUT:   %Core.import_ref.5c0: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get.type (%ptr.as.OptionalStorage.impl.Get.type.790) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get (constants.%ptr.as.OptionalStorage.impl.Get.50b)]
// CHECK:STDOUT:   %Core.import_ref.713 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.110 = impl_witness_table (%Core.import_ref.11c, %Core.import_ref.814, %Core.import_ref.a1a, %Core.import_ref.8ea, %Core.import_ref.5c0, %Core.import_ref.713), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.694: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.3ea) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.f2f)]
// CHECK:STDOUT:   %Core.import_ref.e50: @Optional.%Optional.Get.type (%Optional.Get.type.786) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.2d0)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.74d0: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d0), @T.as_type.as.DestroyImpl.impl [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %optional.emplace.cpp_overload_set.value: %optional.emplace.cpp_overload_set.type = cpp_overload_set_value @optional.emplace.cpp_overload_set [concrete = constants.%optional.emplace.cpp_overload_set.value]
// CHECK:STDOUT:   %emplace__carbon_thunk.decl.b5d853.1: %emplace__carbon_thunk.type.12b0d0.1 = fn_decl @emplace__carbon_thunk.1 [concrete = constants.%emplace__carbon_thunk.8001d1.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %emplace__carbon_thunk.decl.b5d853.2: %emplace__carbon_thunk.type.12b0d0.2 = fn_decl @emplace__carbon_thunk.2 [concrete = constants.%emplace__carbon_thunk.8001d1.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %R.decl: %R.type = fn_decl @R [concrete = constants.%R] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.f33 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.f33 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc12_33 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc12_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc12_33: Core.Form = init_form %i32.loc12_33 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %Optional.785 = value_param call_param0
// CHECK:STDOUT:     %.loc12_27.1: type = splice_block %Optional.loc12 [concrete = constants.%Optional.785] {
// CHECK:STDOUT:       %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc12: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc12_23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc12: type = ptr_type %i32.loc12_23 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:       %OptionalStorage.facet.loc12: %OptionalStorage.type = facet_value %ptr.loc12, (constants.%OptionalStorage.impl_witness.d72) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:       %.loc12_27.2: %OptionalStorage.type = converted %ptr.loc12, %OptionalStorage.facet.loc12 [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:       %Optional.loc12: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.785]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %Optional.785 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @R(%p.param: %Optional.785) -> out %return.param: %i32 {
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
// CHECK:STDOUT:   %OptionalStorage.facet.loc14_52: %OptionalStorage.type = facet_value %ptr.loc14, (constants.%OptionalStorage.impl_witness.d72) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %.loc14_52: %OptionalStorage.type = converted %ptr.loc14, %OptionalStorage.facet.loc14_52 [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %Optional.loc14_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.785]
// CHECK:STDOUT:   %StdOptional.loc14_53: type = class_type @StdOptional, @StdOptional(constants.%Optional.785) [concrete = constants.%StdOptional.a90]
// CHECK:STDOUT:   %.loc14_54: %StdOptional.Some.type.f67 = specific_constant imports.%Core.import_ref.457, @StdOptional(constants.%Optional.785) [concrete = constants.%StdOptional.Some.352]
// CHECK:STDOUT:   %Some.ref: %StdOptional.Some.type.f67 = name_ref Some, %.loc14_54 [concrete = constants.%StdOptional.Some.352]
// CHECK:STDOUT:   %p.ref: %Optional.785 = name_ref p, %p
// CHECK:STDOUT:   %StdOptional.Some.specific_fn: <specific function> = specific_function %Some.ref, @StdOptional.Some(constants.%Optional.785) [concrete = constants.%StdOptional.Some.specific_fn]
// CHECK:STDOUT:   %.loc14_61.1: ref %StdOptional.a90 = temporary_storage
// CHECK:STDOUT:   %StdOptional.Some.call: init %StdOptional.a90 to %.loc14_61.1 = call %StdOptional.Some.specific_fn(%p.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %OptionalStorage.facet.loc14_61: %OptionalStorage.type = facet_value constants.%ptr.a17, (constants.%OptionalStorage.impl_witness.d72) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %.loc14_61.2: %OptionalStorage.type = converted constants.%ptr.a17, %OptionalStorage.facet.loc14_61 [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %Optional.loc14_61: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.785]
// CHECK:STDOUT:   %StdOptional.ref.loc14_61: %StdOptional.type = name_ref StdOptional, imports.%Core.StdOptional [concrete = constants.%StdOptional.generic]
// CHECK:STDOUT:   %StdOptional.loc14_61: type = class_type @StdOptional, @StdOptional(constants.%Optional.785) [concrete = constants.%StdOptional.a90]
// CHECK:STDOUT:   %.loc14_61.3: ref %StdOptional.a90 = temporary %.loc14_61.1, %StdOptional.Some.call
// CHECK:STDOUT:   %.loc14_61.4: %StdOptional.a90 = acquire_value %.loc14_61.3
// CHECK:STDOUT:   %.loc14_61.5: ref %optional = temporary_storage
// CHECK:STDOUT:   %optional.ref: %optional.optional.cpp_overload_set.type = name_ref optional, imports.%optional.optional.cpp_overload_set.value [concrete = constants.%optional.optional.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc14_61.6: ref %optional = splice_block %.loc14_61.5 {}
// CHECK:STDOUT:   %addr.loc14_61.1: %ptr.f7e = addr_of %.loc14_61.6
// CHECK:STDOUT:   %optional__carbon_thunk.call: init %empty_tuple.type = call imports.%optional__carbon_thunk.decl(%addr.loc14_61.1)
// CHECK:STDOUT:   %.loc14_61.7: init %optional to %.loc14_61.6 = mark_in_place_init %optional__carbon_thunk.call
// CHECK:STDOUT:   assign %.loc14_61.5, %.loc14_61.7
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc14_61.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc14_61.1: <bound method> = bound_method %int_0, %impl.elem0.loc14_61.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc14_61.1: <specific function> = specific_function %impl.elem0.loc14_61.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_61.2: <bound method> = bound_method %int_0, %specific_fn.loc14_61.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc14_61.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_61.8: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_61.9: %u1 = converted %int_0, %.loc14_61.8 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_61.10: ref %u1 = class_element_access %.loc14_61.4, element0
// CHECK:STDOUT:   %impl.elem0.loc14_61.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc14_61.3: <bound method> = bound_method %.loc14_61.9, %impl.elem0.loc14_61.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc14_61.2: <specific function> = specific_function %impl.elem0.loc14_61.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc14_61.4: <bound method> = bound_method %.loc14_61.9, %specific_fn.loc14_61.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc14_61.11: %u1 = acquire_value %.loc14_61.10
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc14_61.4(%.loc14_61.9, %.loc14_61.11)
// CHECK:STDOUT:   %.loc14_61.12: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc14_61.13: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc14_61.12
// CHECK:STDOUT:   if %.loc14_61.13 br !.loc14_61.1 else br !.loc14_61.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_61.1:
// CHECK:STDOUT:   %.loc14_61.14: ref %.44e = class_element_access %.loc14_61.4, element1
// CHECK:STDOUT:   %.loc14_61.15: ref %tuple.type.c92 = class_element_access %.loc14_61.14, element0
// CHECK:STDOUT:   %tuple.elem0: ref %Optional.785 = tuple_access %.loc14_61.15, element0
// CHECK:STDOUT:   %.loc14_61.16: %Optional.785 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %.loc14_61.17: %Optional.HasValue.type.1ba = specific_constant imports.%Core.import_ref.694, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.HasValue.4cd]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.1ba = name_ref HasValue, %.loc14_61.17 [concrete = constants.%Optional.HasValue.4cd]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc14_61.16, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet) [concrete = constants.%Optional.HasValue.specific_fn.87c]
// CHECK:STDOUT:   %bound_method.loc14_61.5: <bound method> = bound_method %.loc14_61.16, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc14_61.5(%.loc14_61.16)
// CHECK:STDOUT:   %.loc14_61.18: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc14_61.19: bool = converted %Optional.HasValue.call, %.loc14_61.18
// CHECK:STDOUT:   if %.loc14_61.19 br !.loc14_61.3 else br !.loc14_61.4
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_61.3:
// CHECK:STDOUT:   %.loc14_61.20: %Optional.Get.type.696 = specific_constant imports.%Core.import_ref.e50, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.Get.084]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.696 = name_ref Get, %.loc14_61.20 [concrete = constants.%Optional.Get.084]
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
// CHECK:STDOUT:   <elided>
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
// CHECK:STDOUT:   %Destroy.facet.loc14_61.1: %Destroy.type = facet_value constants.%StdOptional.a90, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.dd1) [concrete = constants.%Destroy.facet.051]
// CHECK:STDOUT:   %.loc14_61.26: %Destroy.type = converted constants.%StdOptional.a90, %Destroy.facet.loc14_61.1 [concrete = constants.%Destroy.facet.051]
// CHECK:STDOUT:   %Destroy.facet.loc14_61.2: %Destroy.type = facet_value constants.%StdOptional.a90, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.dd1) [concrete = constants.%Destroy.facet.051]
// CHECK:STDOUT:   %.loc14_61.27: %Destroy.type = converted constants.%StdOptional.a90, %Destroy.facet.loc14_61.2 [concrete = constants.%Destroy.facet.051]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc14_61.3)
// CHECK:STDOUT:   return %TakePointer__carbon_thunk.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.2(%self.param: ref %Optional.785) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.3(%self.param: ref %tuple.type.c92) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %Optional.785 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_61.1: %Destroy.type = facet_value constants.%Optional.785, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.977) [concrete = constants.%Destroy.facet.3a3]
// CHECK:STDOUT:   %.loc14_61.1: %Destroy.type = converted constants.%Optional.785, %Destroy.facet.loc14_61.1 [concrete = constants.%Destroy.facet.3a3]
// CHECK:STDOUT:   %Destroy.facet.loc14_61.2: %Destroy.type = facet_value constants.%Optional.785, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.977) [concrete = constants.%Destroy.facet.3a3]
// CHECK:STDOUT:   %.loc14_61.2: %Destroy.type = converted constants.%Optional.785, %Destroy.facet.loc14_61.2 [concrete = constants.%Destroy.facet.3a3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.4(%self.param: ref %.44e) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.5(%self.param: ref %struct_type.discriminant.payload.078) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc14_61.1: ref %.44e = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc14_61.1: %Destroy.type = facet_value constants.%.44e, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.f51) [concrete = constants.%Destroy.facet.34df8]
// CHECK:STDOUT:   %.loc14_61.2: %Destroy.type = converted constants.%.44e, %Destroy.facet.loc14_61.1 [concrete = constants.%Destroy.facet.34df8]
// CHECK:STDOUT:   %Destroy.facet.loc14_61.2: %Destroy.type = facet_value constants.%.44e, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.f51) [concrete = constants.%Destroy.facet.34df8]
// CHECK:STDOUT:   %.loc14_61.3: %Destroy.type = converted constants.%.44e, %Destroy.facet.loc14_61.2 [concrete = constants.%Destroy.facet.34df8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_61.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc14_61.1)
// CHECK:STDOUT:   %.loc14_61.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_61.3: %Destroy.type = facet_value constants.%u1, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.1e5) [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %.loc14_61.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc14_61.3 [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %Destroy.facet.loc14_61.4: %Destroy.type = facet_value constants.%u1, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.1e5) [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %.loc14_61.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc14_61.4 [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_61.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc14_61.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_61.6(%self.param: ref %StdOptional.a90) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
