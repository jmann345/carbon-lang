// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/stdlib/fail_sum_types.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/stdlib/fail_sum_types.carbon

// Fork (SV-1, fork/sumtype-interop/plan.md §1.11): the shapes outside the
// `std::optional`/`std::variant` mapping, each diagnosed, none a crash.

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
      template <typename U>
      optional(const optional<U>& other) : value_(), engaged_(false) {
        if (other.has_value()) emplace(other.value());
      }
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
inline auto MakeOptional(int n) -> std::optional<int> {
  if (n > 0) return std::optional<int>(n);
  return std::optional<int>();
}

inline auto MakeConst() -> std::optional<const int> {
  return std::optional<const int>();
}

struct NonTrivial {
  ~NonTrivial() {}
  int n;
};

inline auto MakeNonTrivial() -> std::optional<NonTrivial> {
  return std::optional<NonTrivial>();
}

inline auto Take(std::optional<int> o) -> int {
  return o.has_value() ? o.value() : -1;
}

inline auto TakeLong(std::optional<long> o) -> long {
  return o.has_value() ? o.value() : -1;
}

struct Wrapper {
  Wrapper(std::optional<int> o) : n(o.has_value() ? o.value() : -1) {}
  int n;
};

inline auto TakeWrapper(Wrapper w) -> int { return w.n; }

// --- fail_todo_qualified_alternative.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// The mock `optional<const int>` is trivially copyable, so the qualified
// alternative is the rule that fails (§1.3 rule 3).
fn F() {
  // CHECK:STDERR:        ╭─┤ fail_todo_qualified_alternative.carbon:[[@LINE+9]]:9
  // CHECK:STDERR: ->     │   match (Cpp.MakeConst()) {
  // CHECK:STDERR:        ·         ━━┳━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: C++ type `std::optional<const int>` has no Carbon sum type
  // CHECK:STDERR:        ·           │  ┃        [CppSumTypeNotMapped]
  // CHECK:STDERR:        ·           ╰────┤ alternative 0 has qualified or reference type `const int`
  // CHECK:STDERR:        ·                │ [CppSumTypeQualifiedAlternative]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (Cpp.MakeConst()) {
    default => {}
  }
}

// --- fail_todo_non_trivial.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A class with a non-trivial destructor (§1.3 rule 1).
fn N() {
  // CHECK:STDERR:        ╭─┤ fail_todo_non_trivial.carbon:[[@LINE+10]]:9
  // CHECK:STDERR: ->     │   match (Cpp.MakeNonTrivial()) {
  // CHECK:STDERR:        ·         ┳━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: C++ type `std::optional<NonTrivial>` has no Carbon sum type
  // CHECK:STDERR:        ·         │  ┃        [CppSumTypeNotMapped]
  // CHECK:STDERR:        ·         ╰────┤ `std::optional<NonTrivial>` is not trivially copyable and
  // CHECK:STDERR:        ·              │ trivially destructible
  // CHECK:STDERR:        ·              │ [CppSumTypeNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (Cpp.MakeNonTrivial()) {
    default => {}
  }
}

// --- fail_conversion_mismatch.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A C++ sum type converts only to its own Carbon sum type.
fn G() {
  // CHECK:STDERR:        ╭─┤ fail_conversion_mismatch.carbon:[[@LINE+10]]:51
  // CHECK:STDERR: ->     │   let unused s: Core.CppCompat.StdOptional(i64) = Cpp.MakeOptional(1);
  // CHECK:STDERR:        ·                                                   ━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: C++ type `std::optional<int>` converts only to its own Carbon sum type
  // CHECK:STDERR:        · ┃        `Core.CppCompat.StdOptional(i32)` or to the `Core.Optional` of its
  // CHECK:STDERR:        · ┃        payload, not to `Core.CppCompat.StdOptional(i64)`
  // CHECK:STDERR:        · ┃        [CppSumTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused s: Core.CppCompat.StdOptional(i64) = Cpp.MakeOptional(1);
}

// --- fail_core_optional_mismatch.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A `std::optional<int>` converts in one step to `Core.Optional(i32)` only.
fn H() {
  // CHECK:STDERR:        ╭─┤ fail_core_optional_mismatch.carbon:[[@LINE+17]]:38
  // CHECK:STDERR: ->     │   let unused o: Core.Optional(i64) = Cpp.MakeOptional(1);
  // CHECK:STDERR:        ·                                      ━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: C++ type `std::optional<int>` converts only to its own Carbon sum type
  // CHECK:STDERR:        · ┃        `Core.CppCompat.StdOptional(i32)` or to the `Core.Optional` of its
  // CHECK:STDERR:        · ┃        payload, not to `Core.Optional(i64 as Core.OptionalStorage)`
  // CHECK:STDERR:        · ┃        [CppSumTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/cpp/sum.carbon:30:1
  // CHECK:STDERR: ->     │ choice CppCompat.StdOptional(T: type) {
  // CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused o: Core.Optional(i64) = Cpp.MakeOptional(1);
}

// --- core_optional_argument_as.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

fn K() -> i32 {
  return Cpp.Take(Core.Optional(i32).Some(3) as Core.CppCompat.StdOptional(i32));
}

// --- fail_todo_export_sum_type.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A `Core.CppCompat` sum type in a signature that C++ calls is not exported;
// the C++ class is the exportable spelling.
// CHECK:STDERR:        ╭─┤ fail_todo_export_sum_type.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn MakeView(x: i32) -> Core.CppCompat.StdOptional(i32) {
// CHECK:STDERR:        · ━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·       ┗━━┫ error: semantics TODO: `failed to map Carbon return type to C++ type`
// CHECK:STDERR:        ·          ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn MakeView(x: i32) -> Core.CppCompat.StdOptional(i32) {
  return Core.CppCompat.StdOptional(i32).Some(x);
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_export_sum_type.carbon:[[@LINE+8]]:28
// CHECK:STDERR: ->     │ inline int Use() { Carbon::MakeView(3); return 1; }
// CHECK:STDERR:        ·                            ┳━━━━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: no member named 'MakeView' in namespace
// CHECK:STDERR:        ·                               ┃        'Carbon'
// CHECK:STDERR:        ·                               ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline int Use() { Carbon::MakeView(3); return 1; }
''';

// --- fail_reverse_other_specialization.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A Carbon sum value converts only to the C++ class whose sum type it is, not
// to another specialization through C++'s converting constructor, which would
// narrow or widen the payload silently (§1.5).
fn L() -> i64 {
  // CHECK:STDERR:        ╭─┤ fail_reverse_other_specialization.carbon:[[@LINE+16]]:23
  // CHECK:STDERR: ->     │   return Cpp.TakeLong(Core.CppCompat.StdOptional(i32).Some(3));
  // CHECK:STDERR:        ·                       ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                       ┗━━┫ error: `Core.CppCompat.StdOptional(i32)` converts to
  // CHECK:STDERR:        ·                          ┃        C++ only as the `std::optional` or
  // CHECK:STDERR:        ·                          ┃        `std::variant` whose Carbon sum type it is,
  // CHECK:STDERR:        ·                          ┃        not to `std::optional<long>`
  // CHECK:STDERR:        ·                          ┃        [CppSumTypeReverseMismatch]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./sum.h
  // CHECK:STDERR:        │ inline auto TakeLong(std::optional<long> o) -> long {
  // CHECK:STDERR:        ·                                          ┬
  // CHECK:STDERR:        ·                                          ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                             │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.TakeLong(Core.CppCompat.StdOptional(i32).Some(3));
}

// --- fail_reverse_converting_class.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// Nor to a class with a converting constructor from that class.
fn W() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_reverse_converting_class.carbon:[[@LINE+16]]:26
  // CHECK:STDERR: ->     │   return Cpp.TakeWrapper(Core.CppCompat.StdOptional(i32).Some(3));
  // CHECK:STDERR:        ·                          ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                          ┗━━┫ error: `Core.CppCompat.StdOptional(i32)` converts
  // CHECK:STDERR:        ·                             ┃        to C++ only as the `std::optional` or
  // CHECK:STDERR:        ·                             ┃        `std::variant` whose Carbon sum type it is,
  // CHECK:STDERR:        ·                             ┃        not to `Wrapper`
  // CHECK:STDERR:        ·                             ┃        [CppSumTypeReverseMismatch]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./sum.h
  // CHECK:STDERR:        │ inline auto TakeWrapper(Wrapper w) -> int { return w.n; }
  // CHECK:STDERR:        ·                                 ┬
  // CHECK:STDERR:        ·                                 ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                    │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.TakeWrapper(Core.CppCompat.StdOptional(i32).Some(3));
}

// --- fail_todo_tuple_scrutinee.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A C++ sum class inside a tuple scrutinee is not converted (§1.11).
fn T() {
  let t: (Cpp.std.optional(i32), i32) = (Cpp.MakeOptional(1), 2);
  // CHECK:STDERR:        ╭─┤ fail_todo_tuple_scrutinee.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (t) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (t) {
    default => {}
  }
}

// --- fail_todo_if_arm.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A conversion inside an `if`-expression arm makes temporaries that the arm
// must destroy before yielding a value whose representation is not a copy: the
// existing conditional-operand cleanup TODO (§1.11).
fn I(c: bool) {
  let unused s: Core.CppCompat.StdOptional(i32) =
      // CHECK:STDERR:        ╭─┤ fail_todo_if_arm.carbon:[[@LINE+9]]:12
      // CHECK:STDERR: ->     │       if c then Cpp.MakeOptional(1) else Cpp.MakeOptional(0);
      // CHECK:STDERR:        ·            ━━━━━━━━━━━━┳━━━━━━━━━━━
      // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━┛
      // CHECK:STDERR:        · ┃ error: semantics TODO:
      // CHECK:STDERR:        · ┃        `destroying temporaries of a conditionally evaluated operand whose value is not passed by copy`
      // CHECK:STDERR:        · ┃        [SemanticsTodo]
      // CHECK:STDERR:        ╰────
      // CHECK:STDERR:
      if c then Cpp.MakeOptional(1) else Cpp.MakeOptional(0);
}

// --- fail_todo_template_conversion.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A template defers the conversion of its dependent value to instantiation,
// where no control flow can be built (§1.10).
fn Pass[template T: type](x: T) -> Core.CppCompat.StdOptional(i32) {
  return x;
}

fn U() {
  // CHECK:STDERR:        ╭─┤ fail_todo_template_conversion.carbon:[[@LINE+15]]:51
  // CHECK:STDERR:        │   return x;
  // CHECK:STDERR:        ·   ────┬────
  // CHECK:STDERR:        · ╭─────╯
  // CHECK:STDERR:        · │ semantics TODO:
  // CHECK:STDERR:        · │ `conversion of a C++ `std::optional` or `std::variant` outside a function body (at file scope, or deferred to a template's instantiation)`
  // CHECK:STDERR:        · │ [SemanticsTodo]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   let unused s: Core.CppCompat.StdOptional(i32) = Pass(Cpp.MakeOptional(1));
  // CHECK:STDERR:        ·                                                   ━━┳━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: unable to monomorphize specific `Pass(Cpp.std.__1.optional)`
  // CHECK:STDERR:        · ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused s: Core.CppCompat.StdOptional(i32) = Pass(Cpp.MakeOptional(1));
}

// --- sink.h

#include "sum.h"

// CHECK:STDERR:        ╷ ╭── included from: fail_todo_rvalue_ref_param.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./sink.h:[[@LINE+17]]:45
// CHECK:STDERR: ->     │ inline auto TakeRvalue(std::optional<int>&& o) -> int {
// CHECK:STDERR:        ·                                             ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` with no source expression`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ·                                             ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                                                │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_todo_rvalue_ref_param.carbon
// CHECK:STDERR:        │   return Cpp.TakeRvalue(Core.CppCompat.StdOptional(i32).Some(5));
// CHECK:STDERR:        ·                         ───────────────────┬───────────────────
// CHECK:STDERR:        ·                                            ╰──┤ argument passed here
// CHECK:STDERR:        ·                                               │ [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline auto TakeRvalue(std::optional<int>&& o) -> int {
  return o.has_value() ? o.value() : -1;
}

inline auto Put(const std::optional<int>& o) -> int {
  return o.has_value() ? 100 + o.value() : -100;
}

// CHECK:STDERR:        ╷ ╭── included from: fail_todo_rvalue_ref_param.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./sink.h:[[@LINE+16]]:38
// CHECK:STDERR: ->     │ inline auto Put(std::optional<int>&& o) -> int {
// CHECK:STDERR:        ·                                      ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` with no source expression`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ·                                      ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                                         │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_todo_rvalue_ref_param.carbon
// CHECK:STDERR:        │   return Cpp.Put(Core.Optional(i32).Some(6));
// CHECK:STDERR:        ·                  ─────────────┬────────────
// CHECK:STDERR:        ·                               ╰──┤ argument passed here [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline auto Put(std::optional<int>&& o) -> int {
  return o.has_value() ? 200 + o.value() : -200;
}

// --- fail_todo_rvalue_ref_param.carbon

library "[[@TEST_NAME]]";

import Cpp library "sink.h";

// A sum value or `Core.Optional` passed to a C++ `T&&` parameter, alone or the
// member C++ selects from a `const T&` and `T&&` pair, initializes the
// parameter at its C++ declaration, which gives the conversion no parse node
// for its branches (§1.5, §1.11).
fn R() -> i32 {
  return Cpp.TakeRvalue(Core.CppCompat.StdOptional(i32).Some(5));
}

fn P() -> i32 {
  return Cpp.Put(Core.Optional(i32).Some(6));
}

// A value, such as a parameter, selects the `const&` member, which converts.
fn V(o: Core.CppCompat.StdOptional(i32)) -> i32 {
  return Cpp.Put(o);
}

// --- incomplete.h

// `std::optional` and `std::variant` declared and not defined. The functions
// are `noexcept`, so a call's thunk needs no exception fence.
namespace std {
  template <typename T>
  class optional;

  template <typename... Ts>
  class variant;
}

// CHECK:STDERR:        ╷ ╭── included from: fail_incomplete_specialization.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./incomplete.h:[[@LINE+17]]:6
// CHECK:STDERR:        │   class optional;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ template is declared here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ auto Take(std::optional<int> o) noexcept -> int;
// CHECK:STDERR:        ·      ┳
// CHECK:STDERR:        ·      ┗━━┫ error: implicit instantiation of undefined template
// CHECK:STDERR:        ·         ┃        'std::optional<int>'
// CHECK:STDERR:        ·         ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_incomplete_specialization.carbon
// CHECK:STDERR:        │   return Cpp.Take(*p);
// CHECK:STDERR:        ·          ──────┬─────
// CHECK:STDERR:        ·                ╰──┤ in thunk for C++ function used here [InCppThunk]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
auto Take(std::optional<int> o) noexcept -> int;
auto TakeRef(const std::optional<int>& o) noexcept -> int;
auto TakeVariant(std::variant<int, short> v) noexcept -> int;

// --- fail_incomplete_specialization.carbon

library "[[@TEST_NAME]]";

import Cpp library "incomplete.h";

// No specialization of a template that C++ declares and does not define can be
// instantiated, so C++ cannot pass a value of one (`Twin`), a sum value or
// `Core.Optional` is not offered to C++ as one (§1.5), and a C++ value of one
// has no Carbon sum type (§1.11).
fn Twin(p: Cpp.std.optional(i32)*) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_specialization.carbon:[[@LINE+26]]:19
  // CHECK:STDERR: ->     │   return Cpp.Take(*p);
  // CHECK:STDERR:        ·                   ┳━
  // CHECK:STDERR:        ·                   ┗━━┫ error: forming value of incomplete type
  // CHECK:STDERR:        ·                      ┃        `Cpp.std.optional`
  // CHECK:STDERR:        ·                      ┃        [IncompleteTypeInValueConversion]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ ╭── included from: fail_incomplete_specialization.carbon [InCppInclude]
  // CHECK:STDERR:        ├─┤ ./incomplete.h
  // CHECK:STDERR:        │   class optional;
  // CHECK:STDERR:        ·         ┬
  // CHECK:STDERR:        ·         ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ auto Take(std::optional<int> o) noexcept -> int;
  // CHECK:STDERR:        ·                              ┬
  // CHECK:STDERR:        ·                              ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                 │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/cpp/sum.carbon:30:1
  // CHECK:STDERR: ->     │ choice CppCompat.StdOptional(T: type) {
  // CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.Take(*p);
}

fn F() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_specialization.carbon:[[@LINE+15]]:19
  // CHECK:STDERR: ->     │   return Cpp.Take(Core.CppCompat.StdOptional(i32).Some(1));
  // CHECK:STDERR:        ·                   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: call argument of type
  // CHECK:STDERR:        ·                      ┃        `Core.CppCompat.StdOptional(i32)` is not supported
  // CHECK:STDERR:        ·                      ┃        [CppCallArgTypeNotSupported]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/optional.carbon:30:1
  // CHECK:STDERR: ->     │ class Optional(T: OptionalStorage) {
  // CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.Take(Core.CppCompat.StdOptional(i32).Some(1));
}

fn G() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_specialization.carbon:[[@LINE+16]]:19
  // CHECK:STDERR: ->     │   return Cpp.Take(Core.Optional(i32).Some(2));
  // CHECK:STDERR:        ·                   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: call argument of type
  // CHECK:STDERR:        ·                      ┃        `Core.Optional(i32 as Core.OptionalStorage)` is
  // CHECK:STDERR:        ·                      ┃        not supported
  // CHECK:STDERR:        ·                      ┃        [CppCallArgTypeNotSupported]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/cpp/sum.carbon:30:1
  // CHECK:STDERR: ->     │ choice CppCompat.StdOptional(T: type) {
  // CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.Take(Core.Optional(i32).Some(2));
}

fn H() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_specialization.carbon:[[@LINE+16]]:22
  // CHECK:STDERR: ->     │   return Cpp.TakeRef(Core.CppCompat.StdOptional(i32).Some(3));
  // CHECK:STDERR:        ·                      ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                      ┗━━┫ error: call argument of type
  // CHECK:STDERR:        ·                         ┃        `Core.CppCompat.StdOptional(i32)` is not
  // CHECK:STDERR:        ·                         ┃        supported
  // CHECK:STDERR:        ·                         ┃        [CppCallArgTypeNotSupported]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/cpp/sum.carbon:39:1
  // CHECK:STDERR: ->     │ choice CppCompat.StdVariant2(T0: type, T1: type) {
  // CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.TakeRef(Core.CppCompat.StdOptional(i32).Some(3));
}

fn V() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_specialization.carbon:[[@LINE+16]]:26
  // CHECK:STDERR: ->     │   return Cpp.TakeVariant(Core.CppCompat.StdVariant2(i32, i16).Alt0(4));
  // CHECK:STDERR:        ·                          ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                          ┗━━┫ error: call argument of type
  // CHECK:STDERR:        ·                             ┃        `Core.CppCompat.StdVariant2(i32, i16)` is
  // CHECK:STDERR:        ·                             ┃        not supported
  // CHECK:STDERR:        ·                             ┃        [CppCallArgTypeNotSupported]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/cpp/sum.carbon:30:1
  // CHECK:STDERR: ->     │ choice CppCompat.StdOptional(T: type) {
  // CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.TakeVariant(Core.CppCompat.StdVariant2(i32, i16).Alt0(4));
}

fn Back(p: Cpp.std.optional(i32)*) -> Core.CppCompat.StdOptional(i32) {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_specialization.carbon:[[@LINE+31]]:3
  // CHECK:STDERR: ->     │   return *p;
  // CHECK:STDERR:        ·   ━━━━━┳━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: argument to C++ call has incomplete type `Cpp.std.optional`
  // CHECK:STDERR:        ·           ┃        [IncompleteTypeInCopyWitness]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ ╭── included from: fail_incomplete_specialization.carbon [InCppInclude]
  // CHECK:STDERR:        ├─┤ ./incomplete.h
  // CHECK:STDERR:        │   class optional;
  // CHECK:STDERR:        ·         ┬
  // CHECK:STDERR:        ·         ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_incomplete_specialization.carbon:[[@LINE+18]]:3
  // CHECK:STDERR: ->     │   return *p;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `Cpp.std.optional` to
  // CHECK:STDERR:        ·   │  ┃        `Core.CppCompat.StdOptional(i32)`
  // CHECK:STDERR:        ·   │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·   ╰────┤ type `Cpp.std.optional` does not implement interface
  // CHECK:STDERR:        ·        │ `Core.ImplicitAs(Core.CppCompat.StdOptional(i32))`
  // CHECK:STDERR:        ·        │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/cpp/sum.carbon:39:1
  // CHECK:STDERR: ->     │ choice CppCompat.StdVariant2(T0: type, T1: type) {
  // CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return *p;
}

fn BackVariant(p: Cpp.std.variant(i32, i16)*)
    -> Core.CppCompat.StdVariant2(i32, i16) {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_specialization.carbon:[[@LINE+24]]:3
  // CHECK:STDERR: ->     │   return *p;
  // CHECK:STDERR:        ·   ━━━━━┳━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: argument to C++ call has incomplete type `Cpp.std.variant`
  // CHECK:STDERR:        ·           ┃        [IncompleteTypeInCopyWitness]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ ╭── included from: fail_incomplete_specialization.carbon [InCppInclude]
  // CHECK:STDERR:        ├─┤ ./incomplete.h
  // CHECK:STDERR:        │   class variant;
  // CHECK:STDERR:        ·         ┬
  // CHECK:STDERR:        ·         ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_incomplete_specialization.carbon:[[@LINE+11]]:3
  // CHECK:STDERR: ->     │   return *p;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `Cpp.std.variant` to
  // CHECK:STDERR:        ·   │  ┃        `Core.CppCompat.StdVariant2(i32, i16)`
  // CHECK:STDERR:        ·   │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·   ╰────┤ type `Cpp.std.variant` does not implement interface
  // CHECK:STDERR:        ·        │ `Core.ImplicitAs(Core.CppCompat.StdVariant2(i32, i16))`
  // CHECK:STDERR:        ·        │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return *p;
}

// --- declared_specialization.h

#include "sum.h"

// Explicit specializations declared and not defined.
namespace std {
  inline namespace __1 {
    template <>
    class optional<short>;

    template <>
    class variant<int, short>;
  }
}

// CHECK:STDERR:        ╷ ╭── included from: fail_undefined_explicit_specialization.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./declared_specialization.h:[[@LINE+17]]:6
// CHECK:STDERR:        │     class optional<short>;
// CHECK:STDERR:        ·           ┬
// CHECK:STDERR:        ·           ╰──┤ forward declaration of 'std::optional<short>'
// CHECK:STDERR:        ·              │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ auto TakeShort(std::optional<short> o) noexcept -> int;
// CHECK:STDERR:        ·      ━━━━┳━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: argument type 'std::optional<short>' is incomplete
// CHECK:STDERR:        ·             ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_undefined_explicit_specialization.carbon
// CHECK:STDERR:        │   return Cpp.TakeShort(*p);
// CHECK:STDERR:        ·          ────────┬────────
// CHECK:STDERR:        ·                  ╰──┤ in thunk for C++ function used here [InCppThunk]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
auto TakeShort(std::optional<short> o) noexcept -> int;
auto TakeIntOrShort(std::variant<int, short> v) noexcept -> int;

// --- fail_undefined_explicit_specialization.carbon

library "[[@TEST_NAME]]";

import Cpp library "declared_specialization.h";

// The same for a specialization of a defined template that C++ declares and
// does not define (§1.5, §1.11).
fn Twin(p: Cpp.std.optional(i16)*) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_undefined_explicit_specialization.carbon:[[@LINE+26]]:24
  // CHECK:STDERR: ->     │   return Cpp.TakeShort(*p);
  // CHECK:STDERR:        ·                        ┳━
  // CHECK:STDERR:        ·                        ┗━━┫ error: forming value of incomplete type
  // CHECK:STDERR:        ·                           ┃        `Cpp.std.__1.optional`
  // CHECK:STDERR:        ·                           ┃        [IncompleteTypeInValueConversion]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ ╭── included from: fail_undefined_explicit_specialization.carbon [InCppInclude]
  // CHECK:STDERR:        ├─┤ ./declared_specialization.h
  // CHECK:STDERR:        │     class optional<short>;
  // CHECK:STDERR:        ·           ┬
  // CHECK:STDERR:        ·           ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ auto TakeShort(std::optional<short> o) noexcept -> int;
  // CHECK:STDERR:        ·                                     ┬
  // CHECK:STDERR:        ·                                     ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                        │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/cpp/sum.carbon:30:1
  // CHECK:STDERR: ->     │ choice CppCompat.StdOptional(T: type) {
  // CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.TakeShort(*p);
}

fn F() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_undefined_explicit_specialization.carbon:[[@LINE+16]]:24
  // CHECK:STDERR: ->     │   return Cpp.TakeShort(Core.CppCompat.StdOptional(i16).Some(1));
  // CHECK:STDERR:        ·                        ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                        ┗━━┫ error: call argument of type
  // CHECK:STDERR:        ·                           ┃        `Core.CppCompat.StdOptional(i16)` is not
  // CHECK:STDERR:        ·                           ┃        supported
  // CHECK:STDERR:        ·                           ┃        [CppCallArgTypeNotSupported]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/optional.carbon:30:1
  // CHECK:STDERR: ->     │ class Optional(T: OptionalStorage) {
  // CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.TakeShort(Core.CppCompat.StdOptional(i16).Some(1));
}

fn G() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_undefined_explicit_specialization.carbon:[[@LINE+16]]:24
  // CHECK:STDERR: ->     │   return Cpp.TakeShort(Core.Optional(i16).Some(2));
  // CHECK:STDERR:        ·                        ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                        ┗━━┫ error: call argument of type
  // CHECK:STDERR:        ·                           ┃        `Core.Optional(i16 as Core.OptionalStorage)`
  // CHECK:STDERR:        ·                           ┃        is not supported
  // CHECK:STDERR:        ·                           ┃        [CppCallArgTypeNotSupported]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/cpp/sum.carbon:39:1
  // CHECK:STDERR: ->     │ choice CppCompat.StdVariant2(T0: type, T1: type) {
  // CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.TakeShort(Core.Optional(i16).Some(2));
}

fn V() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_undefined_explicit_specialization.carbon:[[@LINE+16]]:29
  // CHECK:STDERR: ->     │   return Cpp.TakeIntOrShort(Core.CppCompat.StdVariant2(i32, i16).Alt1(3));
  // CHECK:STDERR:        ·                             ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                             ┗━━┫ error: call argument of type
  // CHECK:STDERR:        ·                                ┃        `Core.CppCompat.StdVariant2(i32, i16)`
  // CHECK:STDERR:        ·                                ┃        is not supported
  // CHECK:STDERR:        ·                                ┃        [CppCallArgTypeNotSupported]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/cpp/sum.carbon:30:1
  // CHECK:STDERR: ->     │ choice CppCompat.StdOptional(T: type) {
  // CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.TakeIntOrShort(Core.CppCompat.StdVariant2(i32, i16).Alt1(3));
}

fn Back(p: Cpp.std.optional(i16)*) -> Core.CppCompat.StdOptional(i16) {
  // CHECK:STDERR:        ╭─┤ fail_undefined_explicit_specialization.carbon:[[@LINE+24]]:3
  // CHECK:STDERR: ->     │   return *p;
  // CHECK:STDERR:        ·   ━━━┳━━━━━━
  // CHECK:STDERR:        ·      ┗━━┫ error: argument to C++ call has incomplete type `Cpp.std.__1.optional`
  // CHECK:STDERR:        ·         ┃        [IncompleteTypeInCopyWitness]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ ╭── included from: fail_undefined_explicit_specialization.carbon [InCppInclude]
  // CHECK:STDERR:        ├─┤ ./declared_specialization.h
  // CHECK:STDERR:        │     class optional<short>;
  // CHECK:STDERR:        ·           ┬
  // CHECK:STDERR:        ·           ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_undefined_explicit_specialization.carbon:[[@LINE+11]]:3
  // CHECK:STDERR: ->     │   return *p;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·   │  ┃        `Cpp.std.__1.optional` to `Core.CppCompat.StdOptional(i16)`
  // CHECK:STDERR:        ·   │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·   ╰────┤ type `Cpp.std.__1.optional` does not implement interface
  // CHECK:STDERR:        ·        │ `Core.ImplicitAs(Core.CppCompat.StdOptional(i16))`
  // CHECK:STDERR:        ·        │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return *p;
}

// --- fail_todo_pack_element.carbon

library "[[@TEST_NAME]]";

import Cpp library "sum.h";

// A pack element is converted in one straight-line block per element, which
// cannot hold the conversion's branches (§1.11, the land-time rule of §3 item
// 8): forwarding a pack of C++ optionals to a pack of their sum type, and back;
// and the same for a pack whose element is a tuple, struct, array or class
// holding one, whose conversion converts what it projects from the element.
fn Each(... unused each o: Core.CppCompat.StdOptional(i32)) {}

fn Forward(... each c: Cpp.std.optional(i32)) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pack_element.carbon:[[@LINE+14]]:8
  // CHECK:STDERR:        │ fn Each(... unused each o: Core.CppCompat.StdOptional(i32)) {}
  // CHECK:STDERR:        ·         ─────────────────────────┬────────────────────────
  // CHECK:STDERR:        ·                                  ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                     │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Each(... each c);
  // CHECK:STDERR:        ·        ━━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` for a pack element`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Each(... each c);
}

fn TakeEach(... unused each c: Cpp.std.optional(i32)) {}

fn Back(... each o: Core.CppCompat.StdOptional(i32)) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pack_element.carbon:[[@LINE+14]]:12
  // CHECK:STDERR:        │ fn TakeEach(... unused each c: Cpp.std.optional(i32)) {}
  // CHECK:STDERR:        ·             ────────────────────┬───────────────────
  // CHECK:STDERR:        ·                                 ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                    │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   TakeEach(... each o);
  // CHECK:STDERR:        ·            ━━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` for a pack element`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  TakeEach(... each o);
}

fn EachTuple(... unused each t: (Core.CppCompat.StdOptional(i32), i32)) {}

fn ForwardTuple(... each t: (Cpp.std.optional(i32), i32)) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pack_element.carbon:[[@LINE+14]]:13
  // CHECK:STDERR:        │ fn EachTuple(... unused each t: (Core.CppCompat.StdOptional(i32), i32)) {}
  // CHECK:STDERR:        ·              ────────────────────────────┬────────────────────────────
  // CHECK:STDERR:        ·                                          ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                             │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EachTuple(... each t);
  // CHECK:STDERR:        ·             ━━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` for a pack element`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EachTuple(... each t);
}

fn TakeEachTuple(... unused each t: (Cpp.std.optional(i32), i32)) {}

fn BackTuple(... each t: (Core.CppCompat.StdOptional(i32), i32)) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pack_element.carbon:[[@LINE+14]]:17
  // CHECK:STDERR:        │ fn TakeEachTuple(... unused each t: (Cpp.std.optional(i32), i32)) {}
  // CHECK:STDERR:        ·                  ───────────────────────┬───────────────────────
  // CHECK:STDERR:        ·                                         ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                            │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   TakeEachTuple(... each t);
  // CHECK:STDERR:        ·                 ━━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` for a pack element`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  TakeEachTuple(... each t);
}

fn EachStruct(... unused each s: {.o: Core.CppCompat.StdOptional(i32)}) {}

fn ForwardStruct(... each s: {.o: Cpp.std.optional(i32)}) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pack_element.carbon:[[@LINE+14]]:14
  // CHECK:STDERR:        │ fn EachStruct(... unused each s: {.o: Core.CppCompat.StdOptional(i32)}) {}
  // CHECK:STDERR:        ·               ────────────────────────────┬───────────────────────────
  // CHECK:STDERR:        ·                                           ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                              │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EachStruct(... each s);
  // CHECK:STDERR:        ·              ━━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` for a pack element`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EachStruct(... each s);
}

fn TakeEachStruct(... unused each s: {.o: Cpp.std.optional(i32)}) {}

fn BackStruct(... each s: {.o: Core.CppCompat.StdOptional(i32)}) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pack_element.carbon:[[@LINE+14]]:18
  // CHECK:STDERR:        │ fn TakeEachStruct(... unused each s: {.o: Cpp.std.optional(i32)}) {}
  // CHECK:STDERR:        ·                   ───────────────────────┬──────────────────────
  // CHECK:STDERR:        ·                                          ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                             │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   TakeEachStruct(... each s);
  // CHECK:STDERR:        ·                  ━━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` for a pack element`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  TakeEachStruct(... each s);
}

fn EachArray(... unused each a: array(Core.CppCompat.StdOptional(i32), 1)) {}

fn ForwardArray(... each t: (Cpp.std.optional(i32),)) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pack_element.carbon:[[@LINE+14]]:13
  // CHECK:STDERR:        │ fn EachArray(... unused each a: array(Core.CppCompat.StdOptional(i32), 1)) {}
  // CHECK:STDERR:        ·              ──────────────────────────────┬─────────────────────────────
  // CHECK:STDERR:        ·                                            ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                               │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EachArray(... each t);
  // CHECK:STDERR:        ·             ━━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` for a pack element`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EachArray(... each t);
}

fn TakeEachArray(... unused each a: array(Cpp.std.optional(i32), 1)) {}

fn BackArray(... each t: (Core.CppCompat.StdOptional(i32),)) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pack_element.carbon:[[@LINE+14]]:17
  // CHECK:STDERR:        │ fn TakeEachArray(... unused each a: array(Cpp.std.optional(i32), 1)) {}
  // CHECK:STDERR:        ·                  ─────────────────────────┬────────────────────────
  // CHECK:STDERR:        ·                                           ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                              │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   TakeEachArray(... each t);
  // CHECK:STDERR:        ·                 ━━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` for a pack element`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  TakeEachArray(... each t);
}

class SumHolder {
  var o: Core.CppCompat.StdOptional(i32);
}

fn EachSumHolder(... unused each h: SumHolder) {}

fn ForwardClass(... each s: {.o: Cpp.std.optional(i32)}) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pack_element.carbon:[[@LINE+14]]:17
  // CHECK:STDERR:        │ fn EachSumHolder(... unused each h: SumHolder) {}
  // CHECK:STDERR:        ·                  ──────────────┬─────────────
  // CHECK:STDERR:        ·                                ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                   │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EachSumHolder(... each s);
  // CHECK:STDERR:        ·                 ━━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` for a pack element`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EachSumHolder(... each s);
}

class CppHolder {
  var o: Cpp.std.optional(i32);
}

fn EachCppHolder(... unused each h: CppHolder) {}

fn BackClass(... each s: {.o: Core.CppCompat.StdOptional(i32)}) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pack_element.carbon:[[@LINE+14]]:17
  // CHECK:STDERR:        │ fn EachCppHolder(... unused each h: CppHolder) {}
  // CHECK:STDERR:        ·                  ──────────────┬─────────────
  // CHECK:STDERR:        ·                                ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                   │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   EachCppHolder(... each s);
  // CHECK:STDERR:        ·                 ━━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `conversion of a C++ `std::optional` or `std::variant` for a pack element`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  EachCppHolder(... each s);
}
