// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/import/pointer.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/import/pointer.carbon

// ============================================================================
// Non-nullable pointer as a parameter type
// ============================================================================

// --- non_nullable_pointer_param.h

struct NonNullableParamS {};

auto non_nullable_param_foo(NonNullableParamS* _Nonnull) -> void;

// --- import_non_nullable_pointer_param.carbon

library "[[@TEST_NAME]]";

import Cpp library "non_nullable_pointer_param.h";

fn F() {
  //@dump-sem-ir-begin
  var s: Cpp.NonNullableParamS = {};
  Cpp.non_nullable_param_foo(&s);
  //@dump-sem-ir-end
}

// --- fail_import_non_nullable_pointer_param_using_const_value.carbon

library "[[@TEST_NAME]]";

import Cpp library "non_nullable_pointer_param.h";

fn G() -> const Cpp.NonNullableParamS;

fn F() {
  var s: const Cpp.NonNullableParamS = G();
  // CHECK:STDERR:        ╭─┤ fail_import_non_nullable_pointer_param_using_const_value.carbon:[[@LINE+16]]:3
  // CHECK:STDERR: ->     │   Cpp.non_nullable_param_foo(&s);
  // CHECK:STDERR:        ·   ━━━━━━━━━┳━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·            ┗━━┫ error: no matching function for call to 'non_nullable_param_foo'
  // CHECK:STDERR:        ·               ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./non_nullable_pointer_param.h
  // CHECK:STDERR:        │ auto non_nullable_param_foo(NonNullableParamS* _Nonnull) -> void;
  // CHECK:STDERR:        ·      ┬                      ┬──────────────────────────
  // CHECK:STDERR:        ·      ╰─────────────────────────┤ candidate function not viable
  // CHECK:STDERR:        ·                             │  │ [CppInteropParseNote]
  // CHECK:STDERR:        ·                             ╰────┤ 1st argument ('const NonNullableParamS *
  // CHECK:STDERR:        ·                                  │ _Nonnull') would lose const qualifier
  // CHECK:STDERR:        ·                                  │ [CppInteropParseNoteReason]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.non_nullable_param_foo(&s);
}

// --- import_non_nullable_pointer_param_using_const_pointer.carbon

library "[[@TEST_NAME]]";

import Cpp library "non_nullable_pointer_param.h";

fn G() -> const (Cpp.NonNullableParamS*);

fn F() {
  //@dump-sem-ir-begin
  var p: const (Cpp.NonNullableParamS*) = G();
  Cpp.non_nullable_param_foo(p);
  //@dump-sem-ir-end
}

// ============================================================================
// Double non-nullable pointer as a parameter type
// ============================================================================

// --- double_non_nullable_pointer_param.h

struct DoubleNonNullableParamS {};

auto double_non_nullable_param_foo(DoubleNonNullableParamS* _Nonnull * _Nonnull) -> void;

// --- import_double_non_nullable_pointer_param.carbon

library "[[@TEST_NAME]]";

import Cpp library "double_non_nullable_pointer_param.h";

fn F() {
  //@dump-sem-ir-begin
  var s: Cpp.DoubleNonNullableParamS = {};
  var p: Cpp.DoubleNonNullableParamS* = &s;
  Cpp.double_non_nullable_param_foo(&p);
  //@dump-sem-ir-end
}

// ============================================================================
// Non-nullable pointer to const as a parameter type
// ============================================================================

// --- non_nullable_pointer_to_const_param.h

struct NonNullablePointerToConstParamS {};

auto non_nullable_to_const_foo(const NonNullablePointerToConstParamS* _Nonnull) -> void;

// --- import_non_nullable_pointer_to_const_param_using_const.carbon

library "[[@TEST_NAME]]";

import Cpp library "non_nullable_pointer_to_const_param.h";

fn G() -> const Cpp.NonNullablePointerToConstParamS;

fn F() {
  //@dump-sem-ir-begin
  var s: const Cpp.NonNullablePointerToConstParamS = G();
  Cpp.non_nullable_to_const_foo(&s);
  //@dump-sem-ir-end
}

// --- import_non_nullable_pointer_to_const_param_using_non_const.carbon

import Cpp library "non_nullable_pointer_to_const_param.h";

fn G() -> Cpp.NonNullablePointerToConstParamS;

fn F() {
  //@dump-sem-ir-begin
  var s: Cpp.NonNullablePointerToConstParamS = G();
  Cpp.non_nullable_to_const_foo(&s);
  //@dump-sem-ir-end
}

// ============================================================================
// Const non-nullable pointer as a parameter type
// ============================================================================

// --- const_non_nullable_pointer_param.h

struct ConstNonNullableParamS {};

auto const_non_nullable_foo(ConstNonNullableParamS* _Nonnull const) -> void;

// --- import_const_non_nullable_pointer_param_using_const.carbon

library "[[@TEST_NAME]]";

import Cpp library "const_non_nullable_pointer_param.h";

fn G() -> const (Cpp.ConstNonNullableParamS*);

fn F() {
  //@dump-sem-ir-begin
  var p: const (Cpp.ConstNonNullableParamS*) = G();
  Cpp.const_non_nullable_foo(p);
  //@dump-sem-ir-end
}

// --- import_const_non_nullable_pointer_param_using_non_const.carbon

library "[[@TEST_NAME]]";

import Cpp library "const_non_nullable_pointer_param.h";

fn G() -> Cpp.ConstNonNullableParamS*;

fn F() {
  //@dump-sem-ir-begin
  var p: Cpp.ConstNonNullableParamS* = G();
  Cpp.const_non_nullable_foo(p);
  //@dump-sem-ir-end
}

// ============================================================================
// Const nullable pointer as a parameter type
// ============================================================================

// --- const_nullable_pointer_param.h

struct ConstNullableParamS {};

auto const_nullable_foo(ConstNullableParamS* const) -> void;

// --- import_const_nullable_pointer_param_using_const.carbon

library "[[@TEST_NAME]]";

import Cpp library "const_nullable_pointer_param.h";

fn G() -> const (Cpp.ConstNullableParamS*);

fn F() {
  //@dump-sem-ir-begin
  var p: const (Cpp.ConstNullableParamS*) = G();
  Cpp.const_nullable_foo(p);
  //@dump-sem-ir-end
}

// --- import_const_nullable_pointer_param_using_non_const.carbon

library "[[@TEST_NAME]]";

import Cpp library "const_nullable_pointer_param.h";

fn G() -> Cpp.ConstNullableParamS*;

fn F() {
  //@dump-sem-ir-begin
  var p: Cpp.ConstNullableParamS* = G();
  Cpp.const_nullable_foo(p);
  //@dump-sem-ir-end
}

// ============================================================================
// Non-nullable pointer as a return value
// ============================================================================

// --- non_nullable_pointer_return.h

struct NonNullableReturnS {};

auto non_nullable_return_foo() -> NonNullableReturnS* _Nonnull;

// --- import_non_nullable_pointer_return.carbon

library "[[@TEST_NAME]]";

import Cpp library "non_nullable_pointer_return.h";

fn IngestDoublePointer(s: Cpp.NonNullableReturnS*);

fn F() {
  //@dump-sem-ir-begin
  IngestDoublePointer(Cpp.non_nullable_return_foo());
  Cpp.non_nullable_return_foo();
  //@dump-sem-ir-end
}

// ============================================================================
// Double non-nullable pointer as a return value
// ============================================================================

// --- double_non_nullable_pointer_return.h

struct DoubleNonNullableReturnS {};

auto double_non_nullable_return_foo() -> DoubleNonNullableReturnS* _Nonnull * _Nonnull;

// --- import_double_pointer_return.carbon

library "[[@TEST_NAME]]";

import Cpp library "double_non_nullable_pointer_return.h";

fn IngestDoublePointer(s: Cpp.DoubleNonNullableReturnS**);

fn F() {
  //@dump-sem-ir-begin
  IngestDoublePointer(Cpp.double_non_nullable_return_foo());
  Cpp.double_non_nullable_return_foo();
  //@dump-sem-ir-end
}

// ============================================================================
// Const non-nullable pointer as a return value
// ============================================================================

// --- const_non_nullable_pointer_return.h

struct ConstNonNullableReturnS {};

auto const_non_nullable_return_foo() -> const ConstNonNullableReturnS* _Nonnull;

// --- import_const_non_nullable_pointer_return.carbon

library "[[@TEST_NAME]]";

import Cpp library "const_non_nullable_pointer_return.h";

fn IngestConstPointer(s: const Cpp.ConstNonNullableReturnS*);

fn F() {
  //@dump-sem-ir-begin
  IngestConstPointer(Cpp.const_non_nullable_return_foo());
  Cpp.const_non_nullable_return_foo();
  //@dump-sem-ir-end
}

// ============================================================================
// Nullable pointer
// ============================================================================

// --- nullable_pointer_param.h

struct NullableParamS {};

auto nullable_param_foo(NullableParamS*) -> void;

auto nullable_param_get() -> NullableParamS*;

// --- non_nullable_pointer_arg_to_pointer_param.carbon

library "[[@TEST_NAME]]";

import Cpp library "nullable_pointer_param.h";

fn F() {
  //@dump-sem-ir-begin
  var s: Cpp.NullableParamS = {};
  Cpp.nullable_param_foo(&s);
  //@dump-sem-ir-end
}

// --- null_pointer_arg_to_pointer_param.carbon

library "[[@TEST_NAME]]";

import Cpp library "nullable_pointer_param.h";

fn F() {
  //@dump-sem-ir-begin
  Cpp.nullable_param_foo(Core.Optional(Cpp.NullableParamS*).None());
  //@dump-sem-ir-end
}

// --- nonnull_pointer_arg_to_pointer_param.carbon

library "[[@TEST_NAME]]";

import Cpp library "nullable_pointer_param.h";

fn F() {
  //@dump-sem-ir-begin
  var s: Cpp.NullableParamS = {};
  Cpp.nullable_param_foo(Core.Optional(Cpp.NullableParamS*).Some(&s));
  //@dump-sem-ir-end
}

// --- forward_nullable_pointer.carbon

library "[[@TEST_NAME]]";

import Cpp library "nullable_pointer_param.h";

fn F() {
  //@dump-sem-ir-begin
  Cpp.nullable_param_foo(Cpp.nullable_param_get());
  //@dump-sem-ir-end
}

// ============================================================================
// Deduced pointer type as template argument
// ============================================================================

// --- deduced_any_param.h

struct DeducedAnyS {};

template<typename T>
auto deduced_any_foo(T) -> T;

// --- import_deduced_any_param_as_pointer.carbon

library "[[@TEST_NAME]]";

import Cpp library "deduced_any_param.h";

fn F() {
  //@dump-sem-ir-begin
  var s: Cpp.DeducedAnyS = {};

  // We assume that this cannot return a null pointer, because the function is
  // generic in the type `T`.
  // TODO: This isn't guaranteed; is this the behavior we want?
  let unused p: Cpp.DeducedAnyS* = Cpp.deduced_any_foo(&s);
  //@dump-sem-ir-end
}

// --- deduced_pointer_param.h

struct DeducedPointerS {};

template<typename T>
auto Direct(T*) -> T*;

template<typename T>
using Wrap = T;

template<typename U>
using AddPointer = Wrap<U*>;

template<typename V>
auto Indirect(V) -> AddPointer<V>;

// --- import_deduced_pointer_param_as_pointer.carbon

library "[[@TEST_NAME]]";

import Cpp library "deduced_pointer_param.h";

fn F() {
  // These pass or return an Optional(DeducedPointerS*), not a DeducedPointerS*.

  //@dump-sem-ir-begin
  var s: Cpp.DeducedPointerS = {};
  Cpp.Direct(&s);

  let unused a: Core.Optional(Cpp.DeducedPointerS*) = Cpp.Indirect({} as Cpp.DeducedPointerS);
  //@dump-sem-ir-end
}

// --- fail_import_deduced_pointer_param_as_optional_pointer.carbon

library "[[@TEST_NAME]]";

import Cpp library "deduced_pointer_param.h";

fn F() {
  // This could return a null pointer, so should not be given the type `Cpp.DeducedPointerS*`.
  // CHECK:STDERR:        ╭─┤ fail_import_deduced_pointer_param_as_optional_pointer.carbon:[[@LINE+10]]:40
  // CHECK:STDERR: ->     │   let unused a: Cpp.DeducedPointerS* = Cpp.Indirect({} as Cpp.DeducedPointerS);
  // CHECK:STDERR:        ·                                        ━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        · ┃        `Core.Optional(Cpp.DeducedPointerS* as Core.OptionalStorage)` to
  // CHECK:STDERR:        · ┃        `Cpp.DeducedPointerS*`
  // CHECK:STDERR:        · ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused a: Cpp.DeducedPointerS* = Cpp.Indirect({} as Cpp.DeducedPointerS);
}

// ============================================================================
// Reference to a pointer
// ============================================================================

// --- pointer_ref.h

// CHECK:STDERR:        ╷ ╭── included from: pass_pointer_ref.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./pointer_ref.h:[[@LINE+56]]:24
// CHECK:STDERR: ->     │ auto TakePointerRef(int*& p) -> void;
// CHECK:STDERR:        ·                        ╻╷
// CHECK:STDERR:        ·                        ┗━━━┫ warning: pointer is missing a nullability type
// CHECK:STDERR:        ·                        ││  ┃          specifier (_Nonnull, _Nullable, or
// CHECK:STDERR:        ·                        ││  ┃          _Null_unspecified)
// CHECK:STDERR:        ·                        ││  ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ·                        ╰─────┤ insert '_Nullable' if the pointer may be null
// CHECK:STDERR:        ·                        ││    │ [CppInteropParseNote]
// CHECK:STDERR:        ·                        ╰───────┤ insert '_Nonnull' if the pointer should never
// CHECK:STDERR:        ·                         │      │ be null
// CHECK:STDERR:        ·                         │      │ [CppInteropParseNote]
// CHECK:STDERR:        ·                         ╰────────┤ insert `_Nullable` here
// CHECK:STDERR:        ·                         │        │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ·                         ╰──────────┤ insert `_Nonnull` here
// CHECK:STDERR:        ·                                    │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── included from: todo_fail_pass_copy_of_pointer.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./pointer_ref.h:[[@LINE+37]]:24
// CHECK:STDERR: ->     │ auto TakePointerRef(int*& p) -> void;
// CHECK:STDERR:        ·                        ╻╷
// CHECK:STDERR:        ·                        ┗━━━┫ warning: pointer is missing a nullability type
// CHECK:STDERR:        ·                        ││  ┃          specifier (_Nonnull, _Nullable, or
// CHECK:STDERR:        ·                        ││  ┃          _Null_unspecified)
// CHECK:STDERR:        ·                        ││  ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ·                        ╰─────┤ insert '_Nullable' if the pointer may be null
// CHECK:STDERR:        ·                        ││    │ [CppInteropParseNote]
// CHECK:STDERR:        ·                        ╰───────┤ insert '_Nonnull' if the pointer should never
// CHECK:STDERR:        ·                         │      │ be null
// CHECK:STDERR:        ·                         │      │ [CppInteropParseNote]
// CHECK:STDERR:        ·                         ╰────────┤ insert `_Nullable` here
// CHECK:STDERR:        ·                         │        │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ·                         ╰──────────┤ insert `_Nonnull` here
// CHECK:STDERR:        ·                                    │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── included from: fail_pass_temporary_pointer.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./pointer_ref.h:[[@LINE+18]]:24
// CHECK:STDERR: ->     │ auto TakePointerRef(int*& p) -> void;
// CHECK:STDERR:        ·                        ╻╷
// CHECK:STDERR:        ·                        ┗━━━┫ warning: pointer is missing a nullability type
// CHECK:STDERR:        ·                        ││  ┃          specifier (_Nonnull, _Nullable, or
// CHECK:STDERR:        ·                        ││  ┃          _Null_unspecified)
// CHECK:STDERR:        ·                        ││  ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ·                        ╰─────┤ insert '_Nullable' if the pointer may be null
// CHECK:STDERR:        ·                        ││    │ [CppInteropParseNote]
// CHECK:STDERR:        ·                        ╰───────┤ insert '_Nonnull' if the pointer should never
// CHECK:STDERR:        ·                         │      │ be null
// CHECK:STDERR:        ·                         │      │ [CppInteropParseNote]
// CHECK:STDERR:        ·                         ╰────────┤ insert `_Nullable` here
// CHECK:STDERR:        ·                         │        │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ·                         ╰──────────┤ insert `_Nonnull` here
// CHECK:STDERR:        ·                                    │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
auto TakePointerRef(int*& p) -> void;
template <typename T> auto Forward(T&& p) -> void;
template <> auto Forward<int*&>(int*& p) -> void;

struct S {};
template <typename T> auto operator<<(S& s, T&& p) -> S&;

struct ToPointerRef { operator int* _Nonnull&(); };

template <typename T> struct Holder {
  Holder();
  auto Take(T& p) -> void;
};

// --- pass_pointer_ref.carbon

library "[[@TEST_NAME]]";

import Cpp library "pointer_ref.h";

fn F(ref nullable: Core.Optional(i32*)) {
  Cpp.TakePointerRef(ref nullable);
  Cpp.Forward(ref nullable);
}

// The conversion function returns a reference to the pointer to pass.
fn Conversion(ref c: Cpp.ToPointerRef) {
  //@dump-sem-ir-begin
  Cpp.TakePointerRef(ref c);
  //@dump-sem-ir-end
}

// The type of `p` is `Core.Optional(i32*)*`, which gives a reference to `q`
// itself.
fn PointerToPointer(ref q: i32**) {
  var h: Cpp.Holder(i32**) = Cpp.Holder(i32**).Holder();
  //@dump-sem-ir-begin
  h.Take(ref q);
  //@dump-sem-ir-end
}

// --- todo_fail_pass_copy_of_pointer.carbon

library "[[@TEST_NAME]]";

import Cpp library "pointer_ref.h";

fn F(ref p: i32*, ref s: Cpp.S) {
  // TODO: `p` can't be null, so this should be rejected. The parameter is bound
  // to a converted copy of `p`.
  //@dump-sem-ir-begin
  Cpp.TakePointerRef(ref p);

  // A forwarding reference binds to the pointer variable itself, including
  // through an explicit specialization and a desugared operator call.
  Cpp.Forward(ref p);
  s << p;
  //@dump-sem-ir-end
}

// --- fail_pass_temporary_pointer.carbon

library "[[@TEST_NAME]]";

import Cpp library "pointer_ref.h";

fn MakePointer() -> i32*;

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_pass_temporary_pointer.carbon:[[@LINE+34]]:22
  // CHECK:STDERR: ->     │   Cpp.TakePointerRef(ref MakePointer());
  // CHECK:STDERR:        ·                      ┳━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                      ┗━━┫ error: cannot bind reference of type
  // CHECK:STDERR:        ·                         ┃        `Core.Optional(i32* as Core.OptionalStorage)`
  // CHECK:STDERR:        ·                         ┃        to expression of type `i32*`
  // CHECK:STDERR:        ·                         ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./pointer_ref.h
  // CHECK:STDERR:        │ auto TakePointerRef(int*& p) -> void;
  // CHECK:STDERR:        ·                           ┬
  // CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╷ ╭── included from: fail_pass_copy_of_pointer_to_carbon_function.carbon [InCppInclude]
  // CHECK:STDERR:        ├─┤ ./pointer_ref.h:59:24
  // CHECK:STDERR: ->     │ auto TakePointerRef(int*& p) -> void;
  // CHECK:STDERR:        ·                        ╻╷
  // CHECK:STDERR:        ·                        ┗━━━┫ warning: pointer is missing a nullability type
  // CHECK:STDERR:        ·                        ││  ┃          specifier (_Nonnull, _Nullable, or
  // CHECK:STDERR:        ·                        ││  ┃          _Null_unspecified)
  // CHECK:STDERR:        ·                        ││  ┃          [CppInteropParseWarning]
  // CHECK:STDERR:        ·                        ╰─────┤ insert '_Nullable' if the pointer may be null
  // CHECK:STDERR:        ·                        ││    │ [CppInteropParseNote]
  // CHECK:STDERR:        ·                        ╰───────┤ insert '_Nonnull' if the pointer should never
  // CHECK:STDERR:        ·                         │      │ be null
  // CHECK:STDERR:        ·                         │      │ [CppInteropParseNote]
  // CHECK:STDERR:        ·                         ╰────────┤ insert `_Nullable` here
  // CHECK:STDERR:        ·                         │        │ [CppInteropFixItInsertion]
  // CHECK:STDERR:        ·                         ╰──────────┤ insert `_Nonnull` here
  // CHECK:STDERR:        ·                                    │ [CppInteropFixItInsertion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.TakePointerRef(ref MakePointer());
}

// --- fail_pass_copy_of_pointer_to_carbon_function.carbon

library "[[@TEST_NAME]]";

import Cpp library "pointer_ref.h";

fn TakeOptionalPointer(ref p: Core.Optional(i32*));

fn F(ref p: i32*) {
  // CHECK:STDERR:        ╭─┤ fail_pass_copy_of_pointer_to_carbon_function.carbon:[[@LINE+14]]:23
  // CHECK:STDERR:        │ fn TakeOptionalPointer(ref p: Core.Optional(i32*));
  // CHECK:STDERR:        ·                        ─────────────┬────────────
  // CHECK:STDERR:        ·                                     ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                        │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   TakeOptionalPointer(ref p);
  // CHECK:STDERR:        ·                       ┳━━━━
  // CHECK:STDERR:        ·                       ┗━━┫ error: cannot bind reference of type
  // CHECK:STDERR:        ·                          ┃        `Core.Optional(i32* as Core.OptionalStorage)`
  // CHECK:STDERR:        ·                          ┃        to expression of type `i32*`
  // CHECK:STDERR:        ·                          ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  TakeOptionalPointer(ref p);
}

// CHECK:STDOUT: --- import_non_nullable_pointer_param.carbon = $import_non_nullable_pointer_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %NonNullableParamS: type = class_type @NonNullableParamS [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %pattern_type.3b5: type = pattern_type %NonNullableParamS [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.3b5 = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.3b5 = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %NonNullableParamS.val: %NonNullableParamS = struct_value () [concrete]
// CHECK:STDOUT:   %non_nullable_param_foo.cpp_overload_set.type: type = cpp_overload_set_type @non_nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %non_nullable_param_foo.cpp_overload_set.value: %non_nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @non_nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.1dc: type = ptr_type %NonNullableParamS [concrete]
// CHECK:STDOUT:   %non_nullable_param_foo__carbon_thunk.type: type = fn_type @non_nullable_param_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %non_nullable_param_foo__carbon_thunk: %non_nullable_param_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .NonNullableParamS = %NonNullableParamS.decl
// CHECK:STDOUT:     .non_nullable_param_foo = %non_nullable_param_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %NonNullableParamS.decl: type = class_decl @NonNullableParamS [concrete = constants.%NonNullableParamS] {} {}
// CHECK:STDOUT:   %non_nullable_param_foo.cpp_overload_set.value: %non_nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @non_nullable_param_foo.cpp_overload_set [concrete = constants.%non_nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %non_nullable_param_foo__carbon_thunk.decl: %non_nullable_param_foo__carbon_thunk.type = fn_decl @non_nullable_param_foo__carbon_thunk [concrete = constants.%non_nullable_param_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.var: ref %NonNullableParamS = var_storage %s.var_patt
// CHECK:STDOUT:   %.loc8_35.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc8_35.2: init %NonNullableParamS to %s.var = class_init () [concrete = constants.%NonNullableParamS.val]
// CHECK:STDOUT:   %.loc8_3: init %NonNullableParamS = converted %.loc8_35.1, %.loc8_35.2 [concrete = constants.%NonNullableParamS.val]
// CHECK:STDOUT:   assign %s.var, %.loc8_3
// CHECK:STDOUT:   %.loc8_13: type = splice_block %NonNullableParamS.ref [concrete = constants.%NonNullableParamS] {
// CHECK:STDOUT:     %Cpp.ref.loc8: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %NonNullableParamS.ref: type = name_ref NonNullableParamS, imports.%NonNullableParamS.decl [concrete = constants.%NonNullableParamS]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: ref %NonNullableParamS = wrapper_binding s, %s.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.3b5 = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:     %s.var_patt: %pattern_type.3b5 = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc9: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %non_nullable_param_foo.ref: %non_nullable_param_foo.cpp_overload_set.type = name_ref non_nullable_param_foo, imports.%non_nullable_param_foo.cpp_overload_set.value [concrete = constants.%non_nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %s.ref: ref %NonNullableParamS = name_ref s, %s
// CHECK:STDOUT:   %addr: %ptr.1dc = addr_of %s.ref
// CHECK:STDOUT:   %non_nullable_param_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%non_nullable_param_foo__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_non_nullable_pointer_param_using_const_pointer.carbon = $import_non_nullable_pointer_param_using_const_pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NonNullableParamS: type = class_type @NonNullableParamS [concrete]
// CHECK:STDOUT:   %ptr.1dc: type = ptr_type %NonNullableParamS [concrete]
// CHECK:STDOUT:   %const.9f3: type = const_type %ptr.1dc [concrete]
// CHECK:STDOUT:   %pattern_type.937: type = pattern_type %const.9f3 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.937 = ref_binding_pattern p [concrete]
// CHECK:STDOUT:   %p.var_patt: %pattern_type.937 = var_pattern %p.patt [concrete]
// CHECK:STDOUT:   %non_nullable_param_foo.cpp_overload_set.type: type = cpp_overload_set_type @non_nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %non_nullable_param_foo.cpp_overload_set.value: %non_nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @non_nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %non_nullable_param_foo__carbon_thunk.type: type = fn_type @non_nullable_param_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %non_nullable_param_foo__carbon_thunk: %non_nullable_param_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .NonNullableParamS = %NonNullableParamS.decl
// CHECK:STDOUT:     .non_nullable_param_foo = %non_nullable_param_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %NonNullableParamS.decl: type = class_decl @NonNullableParamS [concrete = constants.%NonNullableParamS] {} {}
// CHECK:STDOUT:   %non_nullable_param_foo.cpp_overload_set.value: %non_nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @non_nullable_param_foo.cpp_overload_set [concrete = constants.%non_nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %non_nullable_param_foo__carbon_thunk.decl: %non_nullable_param_foo__carbon_thunk.type = fn_decl @non_nullable_param_foo__carbon_thunk [concrete = constants.%non_nullable_param_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.var: ref %const.9f3 = var_storage %p.var_patt
// CHECK:STDOUT:   %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:   %G.call: init %const.9f3 = call %G.ref()
// CHECK:STDOUT:   assign %p.var, %G.call
// CHECK:STDOUT:   %.loc10: type = splice_block %const [concrete = constants.%const.9f3] {
// CHECK:STDOUT:     %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %NonNullableParamS.ref: type = name_ref NonNullableParamS, imports.%NonNullableParamS.decl [concrete = constants.%NonNullableParamS]
// CHECK:STDOUT:     %ptr: type = ptr_type %NonNullableParamS.ref [concrete = constants.%ptr.1dc]
// CHECK:STDOUT:     %const: type = const_type %ptr [concrete = constants.%const.9f3]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %p: ref %const.9f3 = wrapper_binding p, %p.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.937 = ref_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:     %p.var_patt: %pattern_type.937 = var_pattern %p.patt [concrete = constants.%p.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %non_nullable_param_foo.ref: %non_nullable_param_foo.cpp_overload_set.type = name_ref non_nullable_param_foo, imports.%non_nullable_param_foo.cpp_overload_set.value [concrete = constants.%non_nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %p.ref: ref %const.9f3 = name_ref p, %p
// CHECK:STDOUT:   %.loc11_30.1: ref %ptr.1dc = as_compatible %p.ref
// CHECK:STDOUT:   %.loc11_30.2: ref %ptr.1dc = converted %p.ref, %.loc11_30.1
// CHECK:STDOUT:   %.loc11_30.3: %ptr.1dc = acquire_value %.loc11_30.2
// CHECK:STDOUT:   %non_nullable_param_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%non_nullable_param_foo__carbon_thunk.decl(%.loc11_30.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_3.1(%self.param: ref %ptr.1dc) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_3.2(%self.param: ref %const.9f3) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_double_non_nullable_pointer_param.carbon = $import_double_non_nullable_pointer_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %DoubleNonNullableParamS: type = class_type @DoubleNonNullableParamS [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %pattern_type.cb19: type = pattern_type %DoubleNonNullableParamS [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.cb19 = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.cb19 = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %DoubleNonNullableParamS.val: %DoubleNonNullableParamS = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.40d: type = ptr_type %DoubleNonNullableParamS [concrete]
// CHECK:STDOUT:   %pattern_type.4da: type = pattern_type %ptr.40d [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.4da = ref_binding_pattern p [concrete]
// CHECK:STDOUT:   %p.var_patt: %pattern_type.4da = var_pattern %p.patt [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.b65: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%DoubleNonNullableParamS) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.40d, (%Copy.impl_witness.b65) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.be6: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.fd8: type = fn_type_with_self_type %Copy.WithSelf.Op.type.be6, %Copy.facet [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.870: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%DoubleNonNullableParamS) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.710: %ptr.as.Copy.impl.Op.type.870 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.710, @ptr.as.Copy.impl.Op(%DoubleNonNullableParamS) [concrete]
// CHECK:STDOUT:   %double_non_nullable_param_foo.cpp_overload_set.type: type = cpp_overload_set_type @double_non_nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %double_non_nullable_param_foo.cpp_overload_set.value: %double_non_nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @double_non_nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.2a5: type = ptr_type %ptr.40d [concrete]
// CHECK:STDOUT:   %double_non_nullable_param_foo__carbon_thunk.type: type = fn_type @double_non_nullable_param_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %double_non_nullable_param_foo__carbon_thunk: %double_non_nullable_param_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .DoubleNonNullableParamS = %DoubleNonNullableParamS.decl
// CHECK:STDOUT:     .double_non_nullable_param_foo = %double_non_nullable_param_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DoubleNonNullableParamS.decl: type = class_decl @DoubleNonNullableParamS [concrete = constants.%DoubleNonNullableParamS] {} {}
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT:   %double_non_nullable_param_foo.cpp_overload_set.value: %double_non_nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @double_non_nullable_param_foo.cpp_overload_set [concrete = constants.%double_non_nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %double_non_nullable_param_foo__carbon_thunk.decl: %double_non_nullable_param_foo__carbon_thunk.type = fn_decl @double_non_nullable_param_foo__carbon_thunk [concrete = constants.%double_non_nullable_param_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.var: ref %DoubleNonNullableParamS = var_storage %s.var_patt
// CHECK:STDOUT:   %.loc8_41.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc8_41.2: init %DoubleNonNullableParamS to %s.var = class_init () [concrete = constants.%DoubleNonNullableParamS.val]
// CHECK:STDOUT:   %.loc8_3: init %DoubleNonNullableParamS = converted %.loc8_41.1, %.loc8_41.2 [concrete = constants.%DoubleNonNullableParamS.val]
// CHECK:STDOUT:   assign %s.var, %.loc8_3
// CHECK:STDOUT:   %.loc8_13: type = splice_block %DoubleNonNullableParamS.ref.loc8 [concrete = constants.%DoubleNonNullableParamS] {
// CHECK:STDOUT:     %Cpp.ref.loc8: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %DoubleNonNullableParamS.ref.loc8: type = name_ref DoubleNonNullableParamS, imports.%DoubleNonNullableParamS.decl [concrete = constants.%DoubleNonNullableParamS]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: ref %DoubleNonNullableParamS = wrapper_binding s, %s.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.cb19 = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:     %s.var_patt: %pattern_type.cb19 = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %p.var: ref %ptr.40d = var_storage %p.var_patt
// CHECK:STDOUT:   %s.ref: ref %DoubleNonNullableParamS = name_ref s, %s
// CHECK:STDOUT:   %addr.loc9: %ptr.40d = addr_of %s.ref
// CHECK:STDOUT:   %impl.elem0: %.fd8 = impl_witness_access constants.%Copy.impl_witness.b65, element0 [concrete = constants.%ptr.as.Copy.impl.Op.710]
// CHECK:STDOUT:   %bound_method.loc9_41.1: <bound method> = bound_method %addr.loc9, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%DoubleNonNullableParamS) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_41.2: <bound method> = bound_method %addr.loc9, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.40d = call %bound_method.loc9_41.2(%addr.loc9)
// CHECK:STDOUT:   assign %p.var, %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc9: type = splice_block %ptr [concrete = constants.%ptr.40d] {
// CHECK:STDOUT:     %Cpp.ref.loc9: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %DoubleNonNullableParamS.ref.loc9: type = name_ref DoubleNonNullableParamS, imports.%DoubleNonNullableParamS.decl [concrete = constants.%DoubleNonNullableParamS]
// CHECK:STDOUT:     %ptr: type = ptr_type %DoubleNonNullableParamS.ref.loc9 [concrete = constants.%ptr.40d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %p: ref %ptr.40d = wrapper_binding p, %p.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.4da = ref_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:     %p.var_patt: %pattern_type.4da = var_pattern %p.patt [concrete = constants.%p.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %double_non_nullable_param_foo.ref: %double_non_nullable_param_foo.cpp_overload_set.type = name_ref double_non_nullable_param_foo, imports.%double_non_nullable_param_foo.cpp_overload_set.value [concrete = constants.%double_non_nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %p.ref: ref %ptr.40d = name_ref p, %p
// CHECK:STDOUT:   %addr.loc10: %ptr.2a5 = addr_of %p.ref
// CHECK:STDOUT:   %double_non_nullable_param_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%double_non_nullable_param_foo__carbon_thunk.decl(%addr.loc10)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9(%self.param: ref %ptr.40d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_non_nullable_pointer_to_const_param_using_const.carbon = $import_non_nullable_pointer_to_const_param_using_const
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NonNullablePointerToConstParamS: type = class_type @NonNullablePointerToConstParamS [concrete]
// CHECK:STDOUT:   %const.d20: type = const_type %NonNullablePointerToConstParamS [concrete]
// CHECK:STDOUT:   %pattern_type.291: type = pattern_type %const.d20 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.291 = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.291 = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %non_nullable_to_const_foo.cpp_overload_set.type: type = cpp_overload_set_type @non_nullable_to_const_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %non_nullable_to_const_foo.cpp_overload_set.value: %non_nullable_to_const_foo.cpp_overload_set.type = cpp_overload_set_value @non_nullable_to_const_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.62c: type = ptr_type %const.d20 [concrete]
// CHECK:STDOUT:   %non_nullable_to_const_foo__carbon_thunk.type: type = fn_type @non_nullable_to_const_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %non_nullable_to_const_foo__carbon_thunk: %non_nullable_to_const_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .NonNullablePointerToConstParamS = %NonNullablePointerToConstParamS.decl
// CHECK:STDOUT:     .non_nullable_to_const_foo = %non_nullable_to_const_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %NonNullablePointerToConstParamS.decl: type = class_decl @NonNullablePointerToConstParamS [concrete = constants.%NonNullablePointerToConstParamS] {} {}
// CHECK:STDOUT:   %non_nullable_to_const_foo.cpp_overload_set.value: %non_nullable_to_const_foo.cpp_overload_set.type = cpp_overload_set_value @non_nullable_to_const_foo.cpp_overload_set [concrete = constants.%non_nullable_to_const_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %non_nullable_to_const_foo__carbon_thunk.decl: %non_nullable_to_const_foo__carbon_thunk.type = fn_decl @non_nullable_to_const_foo__carbon_thunk [concrete = constants.%non_nullable_to_const_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.var: ref %const.d20 = var_storage %s.var_patt
// CHECK:STDOUT:   %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:   %.loc10_3: ref %const.d20 = splice_block %s.var {}
// CHECK:STDOUT:   %G.call: init %const.d20 to %.loc10_3 = call %G.ref()
// CHECK:STDOUT:   assign %s.var, %G.call
// CHECK:STDOUT:   %.loc10_10: type = splice_block %const [concrete = constants.%const.d20] {
// CHECK:STDOUT:     %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %NonNullablePointerToConstParamS.ref: type = name_ref NonNullablePointerToConstParamS, imports.%NonNullablePointerToConstParamS.decl [concrete = constants.%NonNullablePointerToConstParamS]
// CHECK:STDOUT:     %const: type = const_type %NonNullablePointerToConstParamS.ref [concrete = constants.%const.d20]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: ref %const.d20 = wrapper_binding s, %s.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.291 = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:     %s.var_patt: %pattern_type.291 = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %non_nullable_to_const_foo.ref: %non_nullable_to_const_foo.cpp_overload_set.type = name_ref non_nullable_to_const_foo, imports.%non_nullable_to_const_foo.cpp_overload_set.value [concrete = constants.%non_nullable_to_const_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %s.ref: ref %const.d20 = name_ref s, %s
// CHECK:STDOUT:   %addr: %ptr.62c = addr_of %s.ref
// CHECK:STDOUT:   %non_nullable_to_const_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%non_nullable_to_const_foo__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10(%self.param: ref %const.d20) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_non_nullable_pointer_to_const_param_using_non_const.carbon = $import_non_nullable_pointer_to_const_param_using_non_const
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NonNullablePointerToConstParamS: type = class_type @NonNullablePointerToConstParamS [concrete]
// CHECK:STDOUT:   %pattern_type.2f7: type = pattern_type %NonNullablePointerToConstParamS [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.2f7 = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.2f7 = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %non_nullable_to_const_foo.cpp_overload_set.type: type = cpp_overload_set_type @non_nullable_to_const_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %non_nullable_to_const_foo.cpp_overload_set.value: %non_nullable_to_const_foo.cpp_overload_set.type = cpp_overload_set_value @non_nullable_to_const_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.faa: type = ptr_type %NonNullablePointerToConstParamS [concrete]
// CHECK:STDOUT:   %const.d20: type = const_type %NonNullablePointerToConstParamS [concrete]
// CHECK:STDOUT:   %ptr.62c: type = ptr_type %const.d20 [concrete]
// CHECK:STDOUT:   %non_nullable_to_const_foo__carbon_thunk.type: type = fn_type @non_nullable_to_const_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %non_nullable_to_const_foo__carbon_thunk: %non_nullable_to_const_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .NonNullablePointerToConstParamS = %NonNullablePointerToConstParamS.decl
// CHECK:STDOUT:     .non_nullable_to_const_foo = %non_nullable_to_const_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %NonNullablePointerToConstParamS.decl: type = class_decl @NonNullablePointerToConstParamS [concrete = constants.%NonNullablePointerToConstParamS] {} {}
// CHECK:STDOUT:   %non_nullable_to_const_foo.cpp_overload_set.value: %non_nullable_to_const_foo.cpp_overload_set.type = cpp_overload_set_value @non_nullable_to_const_foo.cpp_overload_set [concrete = constants.%non_nullable_to_const_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %non_nullable_to_const_foo__carbon_thunk.decl: %non_nullable_to_const_foo__carbon_thunk.type = fn_decl @non_nullable_to_const_foo__carbon_thunk [concrete = constants.%non_nullable_to_const_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.var: ref %NonNullablePointerToConstParamS = var_storage %s.var_patt
// CHECK:STDOUT:   %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:   %.loc8_3: ref %NonNullablePointerToConstParamS = splice_block %s.var {}
// CHECK:STDOUT:   %G.call: init %NonNullablePointerToConstParamS to %.loc8_3 = call %G.ref()
// CHECK:STDOUT:   assign %s.var, %G.call
// CHECK:STDOUT:   %.loc8_13: type = splice_block %NonNullablePointerToConstParamS.ref [concrete = constants.%NonNullablePointerToConstParamS] {
// CHECK:STDOUT:     %Cpp.ref.loc8: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %NonNullablePointerToConstParamS.ref: type = name_ref NonNullablePointerToConstParamS, imports.%NonNullablePointerToConstParamS.decl [concrete = constants.%NonNullablePointerToConstParamS]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: ref %NonNullablePointerToConstParamS = wrapper_binding s, %s.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.2f7 = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:     %s.var_patt: %pattern_type.2f7 = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc9: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %non_nullable_to_const_foo.ref: %non_nullable_to_const_foo.cpp_overload_set.type = name_ref non_nullable_to_const_foo, imports.%non_nullable_to_const_foo.cpp_overload_set.value [concrete = constants.%non_nullable_to_const_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %s.ref: ref %NonNullablePointerToConstParamS = name_ref s, %s
// CHECK:STDOUT:   %addr: %ptr.faa = addr_of %s.ref
// CHECK:STDOUT:   %.loc9_33.1: %ptr.62c = as_compatible %addr
// CHECK:STDOUT:   %.loc9_33.2: %ptr.62c = converted %addr, %.loc9_33.1
// CHECK:STDOUT:   %non_nullable_to_const_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%non_nullable_to_const_foo__carbon_thunk.decl(%.loc9_33.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_const_non_nullable_pointer_param_using_const.carbon = $import_const_non_nullable_pointer_param_using_const
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %ConstNonNullableParamS: type = class_type @ConstNonNullableParamS [concrete]
// CHECK:STDOUT:   %ptr.42f: type = ptr_type %ConstNonNullableParamS [concrete]
// CHECK:STDOUT:   %const.3f9: type = const_type %ptr.42f [concrete]
// CHECK:STDOUT:   %pattern_type.6b4: type = pattern_type %const.3f9 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.6b4 = ref_binding_pattern p [concrete]
// CHECK:STDOUT:   %p.var_patt: %pattern_type.6b4 = var_pattern %p.patt [concrete]
// CHECK:STDOUT:   %const_non_nullable_foo.cpp_overload_set.type: type = cpp_overload_set_type @const_non_nullable_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const_non_nullable_foo.cpp_overload_set.value: %const_non_nullable_foo.cpp_overload_set.type = cpp_overload_set_value @const_non_nullable_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const_non_nullable_foo__carbon_thunk.type: type = fn_type @const_non_nullable_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %const_non_nullable_foo__carbon_thunk: %const_non_nullable_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .ConstNonNullableParamS = %ConstNonNullableParamS.decl
// CHECK:STDOUT:     .const_non_nullable_foo = %const_non_nullable_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ConstNonNullableParamS.decl: type = class_decl @ConstNonNullableParamS [concrete = constants.%ConstNonNullableParamS] {} {}
// CHECK:STDOUT:   %const_non_nullable_foo.cpp_overload_set.value: %const_non_nullable_foo.cpp_overload_set.type = cpp_overload_set_value @const_non_nullable_foo.cpp_overload_set [concrete = constants.%const_non_nullable_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %const_non_nullable_foo__carbon_thunk.decl: %const_non_nullable_foo__carbon_thunk.type = fn_decl @const_non_nullable_foo__carbon_thunk [concrete = constants.%const_non_nullable_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.var: ref %const.3f9 = var_storage %p.var_patt
// CHECK:STDOUT:   %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:   %G.call: init %const.3f9 = call %G.ref()
// CHECK:STDOUT:   assign %p.var, %G.call
// CHECK:STDOUT:   %.loc10: type = splice_block %const [concrete = constants.%const.3f9] {
// CHECK:STDOUT:     %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %ConstNonNullableParamS.ref: type = name_ref ConstNonNullableParamS, imports.%ConstNonNullableParamS.decl [concrete = constants.%ConstNonNullableParamS]
// CHECK:STDOUT:     %ptr: type = ptr_type %ConstNonNullableParamS.ref [concrete = constants.%ptr.42f]
// CHECK:STDOUT:     %const: type = const_type %ptr [concrete = constants.%const.3f9]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %p: ref %const.3f9 = wrapper_binding p, %p.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.6b4 = ref_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:     %p.var_patt: %pattern_type.6b4 = var_pattern %p.patt [concrete = constants.%p.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %const_non_nullable_foo.ref: %const_non_nullable_foo.cpp_overload_set.type = name_ref const_non_nullable_foo, imports.%const_non_nullable_foo.cpp_overload_set.value [concrete = constants.%const_non_nullable_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %p.ref: ref %const.3f9 = name_ref p, %p
// CHECK:STDOUT:   %.loc11_30.1: ref %ptr.42f = as_compatible %p.ref
// CHECK:STDOUT:   %.loc11_30.2: ref %ptr.42f = converted %p.ref, %.loc11_30.1
// CHECK:STDOUT:   %.loc11_30.3: %ptr.42f = acquire_value %.loc11_30.2
// CHECK:STDOUT:   %const_non_nullable_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%const_non_nullable_foo__carbon_thunk.decl(%.loc11_30.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_3.1(%self.param: ref %ptr.42f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_3.2(%self.param: ref %const.3f9) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_const_non_nullable_pointer_param_using_non_const.carbon = $import_const_non_nullable_pointer_param_using_non_const
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %ConstNonNullableParamS: type = class_type @ConstNonNullableParamS [concrete]
// CHECK:STDOUT:   %ptr.42f: type = ptr_type %ConstNonNullableParamS [concrete]
// CHECK:STDOUT:   %pattern_type.c28: type = pattern_type %ptr.42f [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.c28 = ref_binding_pattern p [concrete]
// CHECK:STDOUT:   %p.var_patt: %pattern_type.c28 = var_pattern %p.patt [concrete]
// CHECK:STDOUT:   %const_non_nullable_foo.cpp_overload_set.type: type = cpp_overload_set_type @const_non_nullable_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const_non_nullable_foo.cpp_overload_set.value: %const_non_nullable_foo.cpp_overload_set.type = cpp_overload_set_value @const_non_nullable_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const_non_nullable_foo__carbon_thunk.type: type = fn_type @const_non_nullable_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %const_non_nullable_foo__carbon_thunk: %const_non_nullable_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .ConstNonNullableParamS = %ConstNonNullableParamS.decl
// CHECK:STDOUT:     .const_non_nullable_foo = %const_non_nullable_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ConstNonNullableParamS.decl: type = class_decl @ConstNonNullableParamS [concrete = constants.%ConstNonNullableParamS] {} {}
// CHECK:STDOUT:   %const_non_nullable_foo.cpp_overload_set.value: %const_non_nullable_foo.cpp_overload_set.type = cpp_overload_set_value @const_non_nullable_foo.cpp_overload_set [concrete = constants.%const_non_nullable_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %const_non_nullable_foo__carbon_thunk.decl: %const_non_nullable_foo__carbon_thunk.type = fn_decl @const_non_nullable_foo__carbon_thunk [concrete = constants.%const_non_nullable_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.var: ref %ptr.42f = var_storage %p.var_patt
// CHECK:STDOUT:   %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:   %G.call: init %ptr.42f = call %G.ref()
// CHECK:STDOUT:   assign %p.var, %G.call
// CHECK:STDOUT:   %.loc10: type = splice_block %ptr [concrete = constants.%ptr.42f] {
// CHECK:STDOUT:     %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %ConstNonNullableParamS.ref: type = name_ref ConstNonNullableParamS, imports.%ConstNonNullableParamS.decl [concrete = constants.%ConstNonNullableParamS]
// CHECK:STDOUT:     %ptr: type = ptr_type %ConstNonNullableParamS.ref [concrete = constants.%ptr.42f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %p: ref %ptr.42f = wrapper_binding p, %p.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.c28 = ref_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:     %p.var_patt: %pattern_type.c28 = var_pattern %p.patt [concrete = constants.%p.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %const_non_nullable_foo.ref: %const_non_nullable_foo.cpp_overload_set.type = name_ref const_non_nullable_foo, imports.%const_non_nullable_foo.cpp_overload_set.value [concrete = constants.%const_non_nullable_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %p.ref: ref %ptr.42f = name_ref p, %p
// CHECK:STDOUT:   %.loc11: %ptr.42f = acquire_value %p.ref
// CHECK:STDOUT:   %const_non_nullable_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%const_non_nullable_foo__carbon_thunk.decl(%.loc11)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10(%self.param: ref %ptr.42f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_const_nullable_pointer_param_using_const.carbon = $import_const_nullable_pointer_param_using_const
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %ConstNullableParamS: type = class_type @ConstNullableParamS [concrete]
// CHECK:STDOUT:   %ptr.13b: type = ptr_type %ConstNullableParamS [concrete]
// CHECK:STDOUT:   %const.2f4: type = const_type %ptr.13b [concrete]
// CHECK:STDOUT:   %pattern_type.170: type = pattern_type %const.2f4 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.170 = ref_binding_pattern p [concrete]
// CHECK:STDOUT:   %p.var_patt: %pattern_type.170 = var_pattern %p.patt [concrete]
// CHECK:STDOUT:   %const_nullable_foo.cpp_overload_set.type: type = cpp_overload_set_type @const_nullable_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const_nullable_foo.cpp_overload_set.value: %const_nullable_foo.cpp_overload_set.type = cpp_overload_set_value @const_nullable_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.0ec: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.28a: %ptr.as.OptionalStorage.impl.Some.type.0ec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.c17: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%ConstNullableParamS) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.7e2: %OptionalStorage.type = facet_value %ptr.13b, (%OptionalStorage.impl_witness.c17) [concrete]
// CHECK:STDOUT:   %Optional.b55: type = class_type @Optional, @Optional(%OptionalStorage.facet.7e2) [concrete]
// CHECK:STDOUT:   %const_nullable_foo__carbon_thunk.type: type = fn_type @const_nullable_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %const_nullable_foo__carbon_thunk: %const_nullable_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.9b9: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.b55)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.39eb5b.2: type = facet_type <@ImplicitAs, @ImplicitAs(%T.d9f)> [symbolic]
// CHECK:STDOUT:   %U.b47: %ImplicitAs.type.39eb5b.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.type.c1b: type = fn_type @const.as.ImplicitAs.impl.Convert, @const.as.ImplicitAs.impl(%T.d9f, %U.b47) [symbolic]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.42d: %const.as.ImplicitAs.impl.Convert.type.c1b = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.ac5: type = facet_type <@OptionalAs, @OptionalAs(%T.b64)> [symbolic]
// CHECK:STDOUT:   %U.61c: %OptionalAs.type.ac5 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.737: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%T.b64, %U.61c) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.644: %U.as_type.as.ImplicitAs.impl.Convert.type.737 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.e0d: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.7e2)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.type.61b: type = fn_type @T.as_type.as.OptionalAs.impl.Convert, @T.as_type.as.OptionalAs.impl(%T.b64) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.33d: %T.as_type.as.OptionalAs.impl.Convert.type.61b = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.impl_witness.7d8: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.867, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.7e2) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet: %OptionalAs.type.e0d = facet_value %ptr.13b, (%OptionalAs.impl_witness.7d8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.847: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.ee9, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.7e2, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.617: %ImplicitAs.type.9b9 = facet_value %ptr.13b, (%ImplicitAs.impl_witness.847) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.2bc: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.361, @const.as.ImplicitAs.impl(%Optional.b55, %ImplicitAs.facet.617) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.177: %ImplicitAs.type.9b9 = facet_value %const.2f4, (%ImplicitAs.impl_witness.2bc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.21e: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.b55, %ImplicitAs.facet.177) [concrete]
// CHECK:STDOUT:   %.b39: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.21e, %ImplicitAs.facet.177 [concrete]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.type.ac1: type = fn_type @const.as.ImplicitAs.impl.Convert, @const.as.ImplicitAs.impl(%Optional.b55, %ImplicitAs.facet.617) [concrete]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.d42: %const.as.ImplicitAs.impl.Convert.type.ac1 = struct_value () [concrete]
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %const.as.ImplicitAs.impl.Convert.d42, @const.as.ImplicitAs.impl.Convert(%Optional.b55, %ImplicitAs.facet.617) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .ConstNullableParamS = %ConstNullableParamS.decl
// CHECK:STDOUT:     .const_nullable_foo = %const_nullable_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ConstNullableParamS.decl: type = class_decl @ConstNullableParamS [concrete = constants.%ConstNullableParamS] {} {}
// CHECK:STDOUT:   %const_nullable_foo.cpp_overload_set.value: %const_nullable_foo.cpp_overload_set.type = cpp_overload_set_value @const_nullable_foo.cpp_overload_set [concrete = constants.%const_nullable_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e848 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b2b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.0ec) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.28a)]
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d72 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e848, %Core.import_ref.b2b, %Core.import_ref.f17, %Core.import_ref.85d72, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %const_nullable_foo__carbon_thunk.decl: %const_nullable_foo__carbon_thunk.type = fn_decl @const_nullable_foo__carbon_thunk [concrete = constants.%const_nullable_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc11_27.1: type = splice_block %Optional [concrete = constants.%Optional.b55] {
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.13b, (constants.%OptionalStorage.impl_witness.c17) [concrete = constants.%OptionalStorage.facet.7e2]
// CHECK:STDOUT:       %.loc11_27.2: %OptionalStorage.type = converted constants.%ptr.13b, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.7e2]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7e2) [concrete = constants.%Optional.b55]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.b00: @const.as.ImplicitAs.impl.%const.as.ImplicitAs.impl.Convert.type (%const.as.ImplicitAs.impl.Convert.type.c1b) = import_ref Core//prelude/types/optional, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @const.as.ImplicitAs.impl.%const.as.ImplicitAs.impl.Convert (constants.%const.as.ImplicitAs.impl.Convert.42d)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.361 = impl_witness_table (%Core.import_ref.b00), @const.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.19a: @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.737) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.644)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.ee9 = impl_witness_table (%Core.import_ref.19a), @U.as_type.as.ImplicitAs.impl.1f3 [concrete]
// CHECK:STDOUT:   %Core.import_ref.3ef: @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert.type (%T.as_type.as.OptionalAs.impl.Convert.type.61b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert (constants.%T.as_type.as.OptionalAs.impl.Convert.33d)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.867 = impl_witness_table (%Core.import_ref.3ef), @T.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.var: ref %const.2f4 = var_storage %p.var_patt
// CHECK:STDOUT:   %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:   %G.call: init %const.2f4 = call %G.ref()
// CHECK:STDOUT:   assign %p.var, %G.call
// CHECK:STDOUT:   %.loc10: type = splice_block %const [concrete = constants.%const.2f4] {
// CHECK:STDOUT:     %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %ConstNullableParamS.ref: type = name_ref ConstNullableParamS, imports.%ConstNullableParamS.decl [concrete = constants.%ConstNullableParamS]
// CHECK:STDOUT:     %ptr: type = ptr_type %ConstNullableParamS.ref [concrete = constants.%ptr.13b]
// CHECK:STDOUT:     %const: type = const_type %ptr [concrete = constants.%const.2f4]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %p: ref %const.2f4 = wrapper_binding p, %p.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.170 = ref_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:     %p.var_patt: %pattern_type.170 = var_pattern %p.patt [concrete = constants.%p.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %const_nullable_foo.ref: %const_nullable_foo.cpp_overload_set.type = name_ref const_nullable_foo, imports.%const_nullable_foo.cpp_overload_set.value [concrete = constants.%const_nullable_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %p.ref: ref %const.2f4 = name_ref p, %p
// CHECK:STDOUT:   %impl.elem0: %.b39 = impl_witness_access constants.%ImplicitAs.impl_witness.2bc, element0 [concrete = constants.%const.as.ImplicitAs.impl.Convert.d42]
// CHECK:STDOUT:   %bound_method.loc11_26.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @const.as.ImplicitAs.impl.Convert(constants.%Optional.b55, constants.%ImplicitAs.facet.617) [concrete = constants.%const.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_26.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %.loc11_26.1: %const.2f4 = acquire_value %p.ref
// CHECK:STDOUT:   %const.as.ImplicitAs.impl.Convert.call: init %Optional.b55 = call %bound_method.loc11_26.2(%.loc11_26.1)
// CHECK:STDOUT:   %.loc11_26.2: init %Optional.b55 = converted %p.ref, %const.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc11_26.3: ref %Optional.b55 = temporary_storage
// CHECK:STDOUT:   %.loc11_26.4: ref %Optional.b55 = temporary %.loc11_26.3, %.loc11_26.2
// CHECK:STDOUT:   %.loc11_26.5: %Optional.b55 = acquire_value %.loc11_26.4
// CHECK:STDOUT:   %const_nullable_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%const_nullable_foo__carbon_thunk.decl(%.loc11_26.5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_27(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_26(%self.param: ref %Optional.b55) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10(%self.param: ref %const.2f4) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_const_nullable_pointer_param_using_non_const.carbon = $import_const_nullable_pointer_param_using_non_const
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %ConstNullableParamS: type = class_type @ConstNullableParamS [concrete]
// CHECK:STDOUT:   %ptr.13b: type = ptr_type %ConstNullableParamS [concrete]
// CHECK:STDOUT:   %pattern_type.550: type = pattern_type %ptr.13b [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.550 = ref_binding_pattern p [concrete]
// CHECK:STDOUT:   %p.var_patt: %pattern_type.550 = var_pattern %p.patt [concrete]
// CHECK:STDOUT:   %const_nullable_foo.cpp_overload_set.type: type = cpp_overload_set_type @const_nullable_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const_nullable_foo.cpp_overload_set.value: %const_nullable_foo.cpp_overload_set.type = cpp_overload_set_value @const_nullable_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.0ec: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.28a: %ptr.as.OptionalStorage.impl.Some.type.0ec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.c17: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%ConstNullableParamS) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.7e2: %OptionalStorage.type = facet_value %ptr.13b, (%OptionalStorage.impl_witness.c17) [concrete]
// CHECK:STDOUT:   %Optional.b55: type = class_type @Optional, @Optional(%OptionalStorage.facet.7e2) [concrete]
// CHECK:STDOUT:   %const_nullable_foo__carbon_thunk.type: type = fn_type @const_nullable_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %const_nullable_foo__carbon_thunk: %const_nullable_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.9b9: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.b55)> [concrete]
// CHECK:STDOUT:   %OptionalAs.type.ac5: type = facet_type <@OptionalAs, @OptionalAs(%T.b64)> [symbolic]
// CHECK:STDOUT:   %U.61c: %OptionalAs.type.ac5 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.737: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%T.b64, %U.61c) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.644: %U.as_type.as.ImplicitAs.impl.Convert.type.737 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.e0d: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.7e2)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.type.61b: type = fn_type @T.as_type.as.OptionalAs.impl.Convert, @T.as_type.as.OptionalAs.impl(%T.b64) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.33d: %T.as_type.as.OptionalAs.impl.Convert.type.61b = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.impl_witness.7d8: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.867, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.7e2) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet: %OptionalAs.type.e0d = facet_value %ptr.13b, (%OptionalAs.impl_witness.7d8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.847: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.ee9, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.7e2, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.617: %ImplicitAs.type.9b9 = facet_value %ptr.13b, (%ImplicitAs.impl_witness.847) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.ef0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.b55, %ImplicitAs.facet.617) [concrete]
// CHECK:STDOUT:   %.f44: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.ef0, %ImplicitAs.facet.617 [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.c62: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.7e2, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.08e: %U.as_type.as.ImplicitAs.impl.Convert.type.c62 = struct_value () [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %U.as_type.as.ImplicitAs.impl.Convert.08e, @U.as_type.as.ImplicitAs.impl.Convert.2(%OptionalStorage.facet.7e2, %OptionalAs.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .ConstNullableParamS = %ConstNullableParamS.decl
// CHECK:STDOUT:     .const_nullable_foo = %const_nullable_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ConstNullableParamS.decl: type = class_decl @ConstNullableParamS [concrete = constants.%ConstNullableParamS] {} {}
// CHECK:STDOUT:   %const_nullable_foo.cpp_overload_set.value: %const_nullable_foo.cpp_overload_set.type = cpp_overload_set_value @const_nullable_foo.cpp_overload_set [concrete = constants.%const_nullable_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e848 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b2b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.0ec) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.28a)]
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d72 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e848, %Core.import_ref.b2b, %Core.import_ref.f17, %Core.import_ref.85d72, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %const_nullable_foo__carbon_thunk.decl: %const_nullable_foo__carbon_thunk.type = fn_decl @const_nullable_foo__carbon_thunk [concrete = constants.%const_nullable_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc11_27.1: type = splice_block %Optional [concrete = constants.%Optional.b55] {
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.13b, (constants.%OptionalStorage.impl_witness.c17) [concrete = constants.%OptionalStorage.facet.7e2]
// CHECK:STDOUT:       %.loc11_27.2: %OptionalStorage.type = converted constants.%ptr.13b, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.7e2]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7e2) [concrete = constants.%Optional.b55]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.19a: @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.737) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.644)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.ee9 = impl_witness_table (%Core.import_ref.19a), @U.as_type.as.ImplicitAs.impl.1f3 [concrete]
// CHECK:STDOUT:   %Core.import_ref.3ef: @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert.type (%T.as_type.as.OptionalAs.impl.Convert.type.61b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert (constants.%T.as_type.as.OptionalAs.impl.Convert.33d)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.867 = impl_witness_table (%Core.import_ref.3ef), @T.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.var: ref %ptr.13b = var_storage %p.var_patt
// CHECK:STDOUT:   %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:   %G.call: init %ptr.13b = call %G.ref()
// CHECK:STDOUT:   assign %p.var, %G.call
// CHECK:STDOUT:   %.loc10: type = splice_block %ptr [concrete = constants.%ptr.13b] {
// CHECK:STDOUT:     %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %ConstNullableParamS.ref: type = name_ref ConstNullableParamS, imports.%ConstNullableParamS.decl [concrete = constants.%ConstNullableParamS]
// CHECK:STDOUT:     %ptr: type = ptr_type %ConstNullableParamS.ref [concrete = constants.%ptr.13b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %p: ref %ptr.13b = wrapper_binding p, %p.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.550 = ref_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:     %p.var_patt: %pattern_type.550 = var_pattern %p.patt [concrete = constants.%p.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %const_nullable_foo.ref: %const_nullable_foo.cpp_overload_set.type = name_ref const_nullable_foo, imports.%const_nullable_foo.cpp_overload_set.value [concrete = constants.%const_nullable_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %p.ref: ref %ptr.13b = name_ref p, %p
// CHECK:STDOUT:   %impl.elem0: %.f44 = impl_witness_access constants.%ImplicitAs.impl_witness.847, element0 [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.08e]
// CHECK:STDOUT:   %bound_method.loc11_26.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @U.as_type.as.ImplicitAs.impl.Convert.2(constants.%OptionalStorage.facet.7e2, constants.%OptionalAs.facet) [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_26.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %.loc11_26.1: %ptr.13b = acquire_value %p.ref
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call: init %Optional.b55 = call %bound_method.loc11_26.2(%.loc11_26.1)
// CHECK:STDOUT:   %.loc11_26.2: init %Optional.b55 = converted %p.ref, %U.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc11_26.3: ref %Optional.b55 = temporary_storage
// CHECK:STDOUT:   %.loc11_26.4: ref %Optional.b55 = temporary %.loc11_26.3, %.loc11_26.2
// CHECK:STDOUT:   %.loc11_26.5: %Optional.b55 = acquire_value %.loc11_26.4
// CHECK:STDOUT:   %const_nullable_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%const_nullable_foo__carbon_thunk.decl(%.loc11_26.5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_27(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_26(%self.param: ref %Optional.b55) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_non_nullable_pointer_return.carbon = $import_non_nullable_pointer_return
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NonNullableReturnS: type = class_type @NonNullableReturnS [concrete]
// CHECK:STDOUT:   %ptr.6a0: type = ptr_type %NonNullableReturnS [concrete]
// CHECK:STDOUT:   %IngestDoublePointer.type: type = fn_type @IngestDoublePointer [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %IngestDoublePointer: %IngestDoublePointer.type = struct_value () [concrete]
// CHECK:STDOUT:   %non_nullable_return_foo.cpp_overload_set.type: type = cpp_overload_set_type @non_nullable_return_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %non_nullable_return_foo.cpp_overload_set.value: %non_nullable_return_foo.cpp_overload_set.type = cpp_overload_set_value @non_nullable_return_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %non_nullable_return_foo__carbon_thunk.type: type = fn_type @non_nullable_return_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %non_nullable_return_foo__carbon_thunk: %non_nullable_return_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .NonNullableReturnS = %NonNullableReturnS.decl
// CHECK:STDOUT:     .non_nullable_return_foo = %non_nullable_return_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %NonNullableReturnS.decl: type = class_decl @NonNullableReturnS [concrete = constants.%NonNullableReturnS] {} {}
// CHECK:STDOUT:   %non_nullable_return_foo.cpp_overload_set.value: %non_nullable_return_foo.cpp_overload_set.type = cpp_overload_set_value @non_nullable_return_foo.cpp_overload_set [concrete = constants.%non_nullable_return_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %non_nullable_return_foo__carbon_thunk.decl: %non_nullable_return_foo__carbon_thunk.type = fn_decl @non_nullable_return_foo__carbon_thunk [concrete = constants.%non_nullable_return_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %IngestDoublePointer.ref: %IngestDoublePointer.type = name_ref IngestDoublePointer, file.%IngestDoublePointer.decl [concrete = constants.%IngestDoublePointer]
// CHECK:STDOUT:   %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %non_nullable_return_foo.ref.loc10: %non_nullable_return_foo.cpp_overload_set.type = name_ref non_nullable_return_foo, imports.%non_nullable_return_foo.cpp_overload_set.value [concrete = constants.%non_nullable_return_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %non_nullable_return_foo__carbon_thunk.call.loc10: init %ptr.6a0 = call imports.%non_nullable_return_foo__carbon_thunk.decl()
// CHECK:STDOUT:   %.loc10_51.1: %ptr.6a0 = value_of_initializer %non_nullable_return_foo__carbon_thunk.call.loc10
// CHECK:STDOUT:   %.loc10_51.2: %ptr.6a0 = converted %non_nullable_return_foo__carbon_thunk.call.loc10, %.loc10_51.1
// CHECK:STDOUT:   %IngestDoublePointer.call: init %empty_tuple.type = call %IngestDoublePointer.ref(%.loc10_51.2)
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %non_nullable_return_foo.ref.loc11: %non_nullable_return_foo.cpp_overload_set.type = name_ref non_nullable_return_foo, imports.%non_nullable_return_foo.cpp_overload_set.value [concrete = constants.%non_nullable_return_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %non_nullable_return_foo__carbon_thunk.call.loc11: init %ptr.6a0 = call imports.%non_nullable_return_foo__carbon_thunk.decl()
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_51(%self.param: ref %ptr.6a0) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_52(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_double_pointer_return.carbon = $import_double_pointer_return
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %DoubleNonNullableReturnS: type = class_type @DoubleNonNullableReturnS [concrete]
// CHECK:STDOUT:   %ptr.33a: type = ptr_type %DoubleNonNullableReturnS [concrete]
// CHECK:STDOUT:   %ptr.297: type = ptr_type %ptr.33a [concrete]
// CHECK:STDOUT:   %IngestDoublePointer.type: type = fn_type @IngestDoublePointer [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %IngestDoublePointer: %IngestDoublePointer.type = struct_value () [concrete]
// CHECK:STDOUT:   %double_non_nullable_return_foo.cpp_overload_set.type: type = cpp_overload_set_type @double_non_nullable_return_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %double_non_nullable_return_foo.cpp_overload_set.value: %double_non_nullable_return_foo.cpp_overload_set.type = cpp_overload_set_value @double_non_nullable_return_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %double_non_nullable_return_foo__carbon_thunk.type: type = fn_type @double_non_nullable_return_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %double_non_nullable_return_foo__carbon_thunk: %double_non_nullable_return_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .DoubleNonNullableReturnS = %DoubleNonNullableReturnS.decl
// CHECK:STDOUT:     .double_non_nullable_return_foo = %double_non_nullable_return_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DoubleNonNullableReturnS.decl: type = class_decl @DoubleNonNullableReturnS [concrete = constants.%DoubleNonNullableReturnS] {} {}
// CHECK:STDOUT:   %double_non_nullable_return_foo.cpp_overload_set.value: %double_non_nullable_return_foo.cpp_overload_set.type = cpp_overload_set_value @double_non_nullable_return_foo.cpp_overload_set [concrete = constants.%double_non_nullable_return_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %double_non_nullable_return_foo__carbon_thunk.decl: %double_non_nullable_return_foo__carbon_thunk.type = fn_decl @double_non_nullable_return_foo__carbon_thunk [concrete = constants.%double_non_nullable_return_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %IngestDoublePointer.ref: %IngestDoublePointer.type = name_ref IngestDoublePointer, file.%IngestDoublePointer.decl [concrete = constants.%IngestDoublePointer]
// CHECK:STDOUT:   %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %double_non_nullable_return_foo.ref.loc10: %double_non_nullable_return_foo.cpp_overload_set.type = name_ref double_non_nullable_return_foo, imports.%double_non_nullable_return_foo.cpp_overload_set.value [concrete = constants.%double_non_nullable_return_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %double_non_nullable_return_foo__carbon_thunk.call.loc10: init %ptr.297 = call imports.%double_non_nullable_return_foo__carbon_thunk.decl()
// CHECK:STDOUT:   %.loc10_58.1: %ptr.297 = value_of_initializer %double_non_nullable_return_foo__carbon_thunk.call.loc10
// CHECK:STDOUT:   %.loc10_58.2: %ptr.297 = converted %double_non_nullable_return_foo__carbon_thunk.call.loc10, %.loc10_58.1
// CHECK:STDOUT:   %IngestDoublePointer.call: init %empty_tuple.type = call %IngestDoublePointer.ref(%.loc10_58.2)
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %double_non_nullable_return_foo.ref.loc11: %double_non_nullable_return_foo.cpp_overload_set.type = name_ref double_non_nullable_return_foo, imports.%double_non_nullable_return_foo.cpp_overload_set.value [concrete = constants.%double_non_nullable_return_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %double_non_nullable_return_foo__carbon_thunk.call.loc11: init %ptr.297 = call imports.%double_non_nullable_return_foo__carbon_thunk.decl()
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_58(%self.param: ref %ptr.297) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_59(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_const_non_nullable_pointer_return.carbon = $import_const_non_nullable_pointer_return
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %ConstNonNullableReturnS: type = class_type @ConstNonNullableReturnS [concrete]
// CHECK:STDOUT:   %const.80d: type = const_type %ConstNonNullableReturnS [concrete]
// CHECK:STDOUT:   %ptr.488: type = ptr_type %const.80d [concrete]
// CHECK:STDOUT:   %IngestConstPointer.type: type = fn_type @IngestConstPointer [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %IngestConstPointer: %IngestConstPointer.type = struct_value () [concrete]
// CHECK:STDOUT:   %const_non_nullable_return_foo.cpp_overload_set.type: type = cpp_overload_set_type @const_non_nullable_return_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const_non_nullable_return_foo.cpp_overload_set.value: %const_non_nullable_return_foo.cpp_overload_set.type = cpp_overload_set_value @const_non_nullable_return_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const_non_nullable_return_foo__carbon_thunk.type: type = fn_type @const_non_nullable_return_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %const_non_nullable_return_foo__carbon_thunk: %const_non_nullable_return_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .ConstNonNullableReturnS = %ConstNonNullableReturnS.decl
// CHECK:STDOUT:     .const_non_nullable_return_foo = %const_non_nullable_return_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ConstNonNullableReturnS.decl: type = class_decl @ConstNonNullableReturnS [concrete = constants.%ConstNonNullableReturnS] {} {}
// CHECK:STDOUT:   %const_non_nullable_return_foo.cpp_overload_set.value: %const_non_nullable_return_foo.cpp_overload_set.type = cpp_overload_set_value @const_non_nullable_return_foo.cpp_overload_set [concrete = constants.%const_non_nullable_return_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %const_non_nullable_return_foo__carbon_thunk.decl: %const_non_nullable_return_foo__carbon_thunk.type = fn_decl @const_non_nullable_return_foo__carbon_thunk [concrete = constants.%const_non_nullable_return_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %IngestConstPointer.ref: %IngestConstPointer.type = name_ref IngestConstPointer, file.%IngestConstPointer.decl [concrete = constants.%IngestConstPointer]
// CHECK:STDOUT:   %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %const_non_nullable_return_foo.ref.loc10: %const_non_nullable_return_foo.cpp_overload_set.type = name_ref const_non_nullable_return_foo, imports.%const_non_nullable_return_foo.cpp_overload_set.value [concrete = constants.%const_non_nullable_return_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %const_non_nullable_return_foo__carbon_thunk.call.loc10: init %ptr.488 = call imports.%const_non_nullable_return_foo__carbon_thunk.decl()
// CHECK:STDOUT:   %.loc10_56.1: %ptr.488 = value_of_initializer %const_non_nullable_return_foo__carbon_thunk.call.loc10
// CHECK:STDOUT:   %.loc10_56.2: %ptr.488 = converted %const_non_nullable_return_foo__carbon_thunk.call.loc10, %.loc10_56.1
// CHECK:STDOUT:   %IngestConstPointer.call: init %empty_tuple.type = call %IngestConstPointer.ref(%.loc10_56.2)
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %const_non_nullable_return_foo.ref.loc11: %const_non_nullable_return_foo.cpp_overload_set.type = name_ref const_non_nullable_return_foo, imports.%const_non_nullable_return_foo.cpp_overload_set.value [concrete = constants.%const_non_nullable_return_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %const_non_nullable_return_foo__carbon_thunk.call.loc11: init %ptr.488 = call imports.%const_non_nullable_return_foo__carbon_thunk.decl()
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_56(%self.param: ref %ptr.488) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_57(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- non_nullable_pointer_arg_to_pointer_param.carbon = $non_nullable_pointer_arg_to_pointer_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %NullableParamS: type = class_type @NullableParamS [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %pattern_type.c3f: type = pattern_type %NullableParamS [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.c3f = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.c3f = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %NullableParamS.val: %NullableParamS = struct_value () [concrete]
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.type: type = cpp_overload_set_type @nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.value: %nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.1f0: type = ptr_type %NullableParamS [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.0ec: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.28a: %ptr.as.OptionalStorage.impl.Some.type.0ec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.661: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%NullableParamS) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.368: %OptionalStorage.type = facet_value %ptr.1f0, (%OptionalStorage.impl_witness.661) [concrete]
// CHECK:STDOUT:   %Optional.542: type = class_type @Optional, @Optional(%OptionalStorage.facet.368) [concrete]
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.type: type = fn_type @nullable_param_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk: %nullable_param_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.121: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.542)> [concrete]
// CHECK:STDOUT:   %OptionalAs.type.ac5: type = facet_type <@OptionalAs, @OptionalAs(%T.b64)> [symbolic]
// CHECK:STDOUT:   %U.61c: %OptionalAs.type.ac5 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.737: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%T.b64, %U.61c) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.644: %U.as_type.as.ImplicitAs.impl.Convert.type.737 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.3fe: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.368)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.type.61b: type = fn_type @T.as_type.as.OptionalAs.impl.Convert, @T.as_type.as.OptionalAs.impl(%T.b64) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.33d: %T.as_type.as.OptionalAs.impl.Convert.type.61b = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.impl_witness.414: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.867, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.368) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet: %OptionalAs.type.3fe = facet_value %ptr.1f0, (%OptionalAs.impl_witness.414) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.6e9: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.ee9, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.368, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.81a: %ImplicitAs.type.121 = facet_value %ptr.1f0, (%ImplicitAs.impl_witness.6e9) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.0bd: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.542, %ImplicitAs.facet.81a) [concrete]
// CHECK:STDOUT:   %.ff1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.0bd, %ImplicitAs.facet.81a [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.645: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.368, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.ced: %U.as_type.as.ImplicitAs.impl.Convert.type.645 = struct_value () [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %U.as_type.as.ImplicitAs.impl.Convert.ced, @U.as_type.as.ImplicitAs.impl.Convert.2(%OptionalStorage.facet.368, %OptionalAs.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .NullableParamS = %NullableParamS.decl
// CHECK:STDOUT:     .nullable_param_foo = %nullable_param_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %NullableParamS.decl: type = class_decl @NullableParamS [concrete = constants.%NullableParamS] {} {}
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.value: %nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @nullable_param_foo.cpp_overload_set [concrete = constants.%nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e848 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b2b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.0ec) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.28a)]
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d72 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e848, %Core.import_ref.b2b, %Core.import_ref.f17, %Core.import_ref.85d72, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.decl: %nullable_param_foo__carbon_thunk.type = fn_decl @nullable_param_foo__carbon_thunk [concrete = constants.%nullable_param_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc9_28.1: type = splice_block %Optional [concrete = constants.%Optional.542] {
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.1f0, (constants.%OptionalStorage.impl_witness.661) [concrete = constants.%OptionalStorage.facet.368]
// CHECK:STDOUT:       %.loc9_28.2: %OptionalStorage.type = converted constants.%ptr.1f0, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.368]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.368) [concrete = constants.%Optional.542]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.19a: @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.737) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.644)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.ee9 = impl_witness_table (%Core.import_ref.19a), @U.as_type.as.ImplicitAs.impl.1f3 [concrete]
// CHECK:STDOUT:   %Core.import_ref.3ef: @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert.type (%T.as_type.as.OptionalAs.impl.Convert.type.61b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert (constants.%T.as_type.as.OptionalAs.impl.Convert.33d)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.867 = impl_witness_table (%Core.import_ref.3ef), @T.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.var: ref %NullableParamS = var_storage %s.var_patt
// CHECK:STDOUT:   %.loc8_32.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc8_32.2: init %NullableParamS to %s.var = class_init () [concrete = constants.%NullableParamS.val]
// CHECK:STDOUT:   %.loc8_3: init %NullableParamS = converted %.loc8_32.1, %.loc8_32.2 [concrete = constants.%NullableParamS.val]
// CHECK:STDOUT:   assign %s.var, %.loc8_3
// CHECK:STDOUT:   %.loc8_13: type = splice_block %NullableParamS.ref [concrete = constants.%NullableParamS] {
// CHECK:STDOUT:     %Cpp.ref.loc8: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %NullableParamS.ref: type = name_ref NullableParamS, imports.%NullableParamS.decl [concrete = constants.%NullableParamS]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: ref %NullableParamS = wrapper_binding s, %s.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.c3f = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:     %s.var_patt: %pattern_type.c3f = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc9: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %nullable_param_foo.ref: %nullable_param_foo.cpp_overload_set.type = name_ref nullable_param_foo, imports.%nullable_param_foo.cpp_overload_set.value [concrete = constants.%nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %s.ref: ref %NullableParamS = name_ref s, %s
// CHECK:STDOUT:   %addr: %ptr.1f0 = addr_of %s.ref
// CHECK:STDOUT:   %impl.elem0: %.ff1 = impl_witness_access constants.%ImplicitAs.impl_witness.6e9, element0 [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.ced]
// CHECK:STDOUT:   %bound_method.loc9_26.1: <bound method> = bound_method %addr, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @U.as_type.as.ImplicitAs.impl.Convert.2(constants.%OptionalStorage.facet.368, constants.%OptionalAs.facet) [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_26.2: <bound method> = bound_method %addr, %specific_fn
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call: init %Optional.542 = call %bound_method.loc9_26.2(%addr)
// CHECK:STDOUT:   %.loc9_26.1: init %Optional.542 = converted %addr, %U.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc9_26.2: ref %Optional.542 = temporary_storage
// CHECK:STDOUT:   %.loc9_26.3: ref %Optional.542 = temporary %.loc9_26.2, %.loc9_26.1
// CHECK:STDOUT:   %.loc9_26.4: %Optional.542 = acquire_value %.loc9_26.3
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%nullable_param_foo__carbon_thunk.decl(%.loc9_26.4)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_28(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_26(%self.param: ref %Optional.542) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- null_pointer_arg_to_pointer_param.carbon = $null_pointer_arg_to_pointer_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.type: type = cpp_overload_set_type @nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.value: %nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.None.type.4a4: type = fn_type @Optional.None, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.None.c6c: %Optional.None.type.4a4 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.None.type.e6b: type = fn_type @ptr.as.OptionalStorage.impl.None, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.None.01b: %ptr.as.OptionalStorage.impl.None.type.e6b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %NullableParamS: type = class_type @NullableParamS [concrete]
// CHECK:STDOUT:   %ptr.1f0: type = ptr_type %NullableParamS [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.661: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%NullableParamS) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr.1f0, (%OptionalStorage.impl_witness.661) [concrete]
// CHECK:STDOUT:   %Optional.542: type = class_type @Optional, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.None.type.7dd: type = fn_type @Optional.None, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.None.cc0: %Optional.None.type.7dd = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.None.specific_fn: <specific function> = specific_function %Optional.None.cc0, @Optional.None(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.type: type = fn_type @nullable_param_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk: %nullable_param_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .nullable_param_foo = %nullable_param_foo.cpp_overload_set.value
// CHECK:STDOUT:     .NullableParamS = %NullableParamS.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.value: %nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @nullable_param_foo.cpp_overload_set [concrete = constants.%nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.d18: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.None.type (%ptr.as.OptionalStorage.impl.None.type.e6b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.None (constants.%ptr.as.OptionalStorage.impl.None.01b)]
// CHECK:STDOUT:   %Core.import_ref.48b = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.d18, %Core.import_ref.48b, %Core.import_ref.f17, %Core.import_ref.85d, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.9c93: @Optional.%Optional.None.type (%Optional.None.type.4a4) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.None (constants.%Optional.None.c6c)]
// CHECK:STDOUT:   %NullableParamS.decl: type = class_decl @NullableParamS [concrete = constants.%NullableParamS] {} {}
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.decl: %nullable_param_foo__carbon_thunk.type = fn_decl @nullable_param_foo__carbon_thunk [concrete = constants.%nullable_param_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc8_67.1: type = splice_block %Optional [concrete = constants.%Optional.542] {
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.1f0, (constants.%OptionalStorage.impl_witness.661) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:       %.loc8_67.2: %OptionalStorage.type = converted constants.%ptr.1f0, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.542]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc8_3: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %nullable_param_foo.ref: %nullable_param_foo.cpp_overload_set.type = name_ref nullable_param_foo, imports.%nullable_param_foo.cpp_overload_set.value [concrete = constants.%nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Cpp.ref.loc8_40: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %NullableParamS.ref: type = name_ref NullableParamS, imports.%NullableParamS.decl [concrete = constants.%NullableParamS]
// CHECK:STDOUT:   %ptr: type = ptr_type %NullableParamS.ref [concrete = constants.%ptr.1f0]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr, (constants.%OptionalStorage.impl_witness.661) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %.loc8_59: %OptionalStorage.type = converted %ptr, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.542]
// CHECK:STDOUT:   %.loc8_60: %Optional.None.type.7dd = specific_constant imports.%Core.import_ref.9c93, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.None.cc0]
// CHECK:STDOUT:   %None.ref: %Optional.None.type.7dd = name_ref None, %.loc8_60 [concrete = constants.%Optional.None.cc0]
// CHECK:STDOUT:   %Optional.None.specific_fn: <specific function> = specific_function %None.ref, @Optional.None(constants.%OptionalStorage.facet) [concrete = constants.%Optional.None.specific_fn]
// CHECK:STDOUT:   %Optional.None.call: init %Optional.542 = call %Optional.None.specific_fn()
// CHECK:STDOUT:   %.loc8_66.1: ref %Optional.542 = temporary_storage
// CHECK:STDOUT:   %.loc8_66.2: ref %Optional.542 = temporary %.loc8_66.1, %Optional.None.call
// CHECK:STDOUT:   %.loc8_66.3: %Optional.542 = acquire_value %.loc8_66.2
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%nullable_param_foo__carbon_thunk.decl(%.loc8_66.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_67(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_66(%self.param: ref %Optional.542) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- nonnull_pointer_arg_to_pointer_param.carbon = $nonnull_pointer_arg_to_pointer_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %NullableParamS: type = class_type @NullableParamS [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %pattern_type.c3f: type = pattern_type %NullableParamS [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.c3f = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.c3f = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %NullableParamS.val: %NullableParamS = struct_value () [concrete]
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.type: type = cpp_overload_set_type @nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.value: %nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.ce0: type = fn_type @Optional.Some, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Some.1a9: %Optional.Some.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.0ec: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.28a: %ptr.as.OptionalStorage.impl.Some.type.0ec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %ptr.1f0: type = ptr_type %NullableParamS [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.661: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%NullableParamS) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr.1f0, (%OptionalStorage.impl_witness.661) [concrete]
// CHECK:STDOUT:   %Optional.542: type = class_type @Optional, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.Some.type.0e5: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.Some.54d: %Optional.Some.type.0e5 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Optional.Some.54d, @Optional.Some(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.type: type = fn_type @nullable_param_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk: %nullable_param_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .NullableParamS = %NullableParamS.decl
// CHECK:STDOUT:     .nullable_param_foo = %nullable_param_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %NullableParamS.decl: type = class_decl @NullableParamS [concrete = constants.%NullableParamS] {} {}
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.value: %nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @nullable_param_foo.cpp_overload_set [concrete = constants.%nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e84 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b2b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.0ec) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.28a)]
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e84, %Core.import_ref.b2b, %Core.import_ref.f17, %Core.import_ref.85d, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.29d: @Optional.%Optional.Some.type (%Optional.Some.type.ce0) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.1a9)]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.decl: %nullable_param_foo__carbon_thunk.type = fn_decl @nullable_param_foo__carbon_thunk [concrete = constants.%nullable_param_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc9_69.1: type = splice_block %Optional [concrete = constants.%Optional.542] {
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.1f0, (constants.%OptionalStorage.impl_witness.661) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:       %.loc9_69.2: %OptionalStorage.type = converted constants.%ptr.1f0, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.542]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.var: ref %NullableParamS = var_storage %s.var_patt
// CHECK:STDOUT:   %.loc8_32.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc8_32.2: init %NullableParamS to %s.var = class_init () [concrete = constants.%NullableParamS.val]
// CHECK:STDOUT:   %.loc8_3: init %NullableParamS = converted %.loc8_32.1, %.loc8_32.2 [concrete = constants.%NullableParamS.val]
// CHECK:STDOUT:   assign %s.var, %.loc8_3
// CHECK:STDOUT:   %.loc8_13: type = splice_block %NullableParamS.ref.loc8 [concrete = constants.%NullableParamS] {
// CHECK:STDOUT:     %Cpp.ref.loc8: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %NullableParamS.ref.loc8: type = name_ref NullableParamS, imports.%NullableParamS.decl [concrete = constants.%NullableParamS]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: ref %NullableParamS = wrapper_binding s, %s.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.c3f = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:     %s.var_patt: %pattern_type.c3f = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc9_3: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %nullable_param_foo.ref: %nullable_param_foo.cpp_overload_set.type = name_ref nullable_param_foo, imports.%nullable_param_foo.cpp_overload_set.value [concrete = constants.%nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Cpp.ref.loc9_40: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %NullableParamS.ref.loc9: type = name_ref NullableParamS, imports.%NullableParamS.decl [concrete = constants.%NullableParamS]
// CHECK:STDOUT:   %ptr: type = ptr_type %NullableParamS.ref.loc9 [concrete = constants.%ptr.1f0]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr, (constants.%OptionalStorage.impl_witness.661) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %.loc9_59: %OptionalStorage.type = converted %ptr, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.542]
// CHECK:STDOUT:   %.loc9_60: %Optional.Some.type.0e5 = specific_constant imports.%Core.import_ref.29d, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.Some.54d]
// CHECK:STDOUT:   %Some.ref: %Optional.Some.type.0e5 = name_ref Some, %.loc9_60 [concrete = constants.%Optional.Some.54d]
// CHECK:STDOUT:   %s.ref: ref %NullableParamS = name_ref s, %s
// CHECK:STDOUT:   %addr: %ptr.1f0 = addr_of %s.ref
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%OptionalStorage.facet) [concrete = constants.%Optional.Some.specific_fn]
// CHECK:STDOUT:   %Optional.Some.call: init %Optional.542 = call %Optional.Some.specific_fn(%addr)
// CHECK:STDOUT:   %.loc9_68.1: ref %Optional.542 = temporary_storage
// CHECK:STDOUT:   %.loc9_68.2: ref %Optional.542 = temporary %.loc9_68.1, %Optional.Some.call
// CHECK:STDOUT:   %.loc9_68.3: %Optional.542 = acquire_value %.loc9_68.2
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%nullable_param_foo__carbon_thunk.decl(%.loc9_68.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_69(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_68(%self.param: ref %Optional.542) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- forward_nullable_pointer.carbon = $forward_nullable_pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.type: type = cpp_overload_set_type @nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.value: %nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @nullable_param_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %nullable_param_get.cpp_overload_set.type: type = cpp_overload_set_type @nullable_param_get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %nullable_param_get.cpp_overload_set.value: %nullable_param_get.cpp_overload_set.type = cpp_overload_set_value @nullable_param_get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %NullableParamS: type = class_type @NullableParamS [concrete]
// CHECK:STDOUT:   %ptr.1f0: type = ptr_type %NullableParamS [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.661: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%NullableParamS) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr.1f0, (%OptionalStorage.impl_witness.661) [concrete]
// CHECK:STDOUT:   %Optional.542: type = class_type @Optional, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %nullable_param_get__carbon_thunk.type: type = fn_type @nullable_param_get__carbon_thunk [concrete]
// CHECK:STDOUT:   %nullable_param_get__carbon_thunk: %nullable_param_get__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.type: type = fn_type @nullable_param_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk: %nullable_param_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .nullable_param_foo = %nullable_param_foo.cpp_overload_set.value
// CHECK:STDOUT:     .nullable_param_get = %nullable_param_get.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %nullable_param_foo.cpp_overload_set.value: %nullable_param_foo.cpp_overload_set.type = cpp_overload_set_value @nullable_param_foo.cpp_overload_set [concrete = constants.%nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %nullable_param_get.cpp_overload_set.value: %nullable_param_get.cpp_overload_set.type = cpp_overload_set_value @nullable_param_get.cpp_overload_set [concrete = constants.%nullable_param_get.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e84 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.48b = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e84, %Core.import_ref.48b, %Core.import_ref.f17, %Core.import_ref.85d, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %nullable_param_get__carbon_thunk.decl: %nullable_param_get__carbon_thunk.type = fn_decl @nullable_param_get__carbon_thunk [concrete = constants.%nullable_param_get__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.1f0, (constants.%OptionalStorage.impl_witness.661) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:     %.loc8: %OptionalStorage.type = converted constants.%ptr.1f0, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:     %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.542]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.decl: %nullable_param_foo__carbon_thunk.type = fn_decl @nullable_param_foo__carbon_thunk [concrete = constants.%nullable_param_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc8_50.1: type = splice_block %Optional [concrete = constants.%Optional.542] {
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.1f0, (constants.%OptionalStorage.impl_witness.661) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:       %.loc8_50.2: %OptionalStorage.type = converted constants.%ptr.1f0, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.542]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc8_3: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %nullable_param_foo.ref: %nullable_param_foo.cpp_overload_set.type = name_ref nullable_param_foo, imports.%nullable_param_foo.cpp_overload_set.value [concrete = constants.%nullable_param_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %Cpp.ref.loc8_26: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %nullable_param_get.ref: %nullable_param_get.cpp_overload_set.type = name_ref nullable_param_get, imports.%nullable_param_get.cpp_overload_set.value [concrete = constants.%nullable_param_get.cpp_overload_set.value]
// CHECK:STDOUT:   %nullable_param_get__carbon_thunk.call: init %Optional.542 = call imports.%nullable_param_get__carbon_thunk.decl()
// CHECK:STDOUT:   %.loc8_49.1: ref %Optional.542 = temporary_storage
// CHECK:STDOUT:   %.loc8_49.2: ref %Optional.542 = temporary %.loc8_49.1, %nullable_param_get__carbon_thunk.call
// CHECK:STDOUT:   %.loc8_49.3: %Optional.542 = acquire_value %.loc8_49.2
// CHECK:STDOUT:   %nullable_param_foo__carbon_thunk.call: init %empty_tuple.type = call imports.%nullable_param_foo__carbon_thunk.decl(%.loc8_49.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_50(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_49(%self.param: ref %Optional.542) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_deduced_any_param_as_pointer.carbon = $import_deduced_any_param_as_pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %DeducedAnyS: type = class_type @DeducedAnyS [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %pattern_type.1ad: type = pattern_type %DeducedAnyS [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.1ad = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.1ad = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %DeducedAnyS.val: %DeducedAnyS = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.7e6: type = ptr_type %DeducedAnyS [concrete]
// CHECK:STDOUT:   %pattern_type.060: type = pattern_type %ptr.7e6 [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.060 = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %deduced_any_foo.cpp_overload_set.type: type = cpp_overload_set_type @deduced_any_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %deduced_any_foo.cpp_overload_set.value: %deduced_any_foo.cpp_overload_set.type = cpp_overload_set_value @deduced_any_foo.cpp_overload_set [concrete]
// CHECK:STDOUT:   %deduced_any_foo__carbon_thunk.type: type = fn_type @deduced_any_foo__carbon_thunk [concrete]
// CHECK:STDOUT:   %deduced_any_foo__carbon_thunk: %deduced_any_foo__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .DeducedAnyS = %DeducedAnyS.decl
// CHECK:STDOUT:     .deduced_any_foo = %deduced_any_foo.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DeducedAnyS.decl: type = class_decl @DeducedAnyS [concrete = constants.%DeducedAnyS] {} {}
// CHECK:STDOUT:   %deduced_any_foo.cpp_overload_set.value: %deduced_any_foo.cpp_overload_set.type = cpp_overload_set_value @deduced_any_foo.cpp_overload_set [concrete = constants.%deduced_any_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %deduced_any_foo__carbon_thunk.decl: %deduced_any_foo__carbon_thunk.type = fn_decl @deduced_any_foo__carbon_thunk [concrete = constants.%deduced_any_foo__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.var: ref %DeducedAnyS = var_storage %s.var_patt
// CHECK:STDOUT:   %.loc8_29.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc8_29.2: init %DeducedAnyS to %s.var = class_init () [concrete = constants.%DeducedAnyS.val]
// CHECK:STDOUT:   %.loc8_3: init %DeducedAnyS = converted %.loc8_29.1, %.loc8_29.2 [concrete = constants.%DeducedAnyS.val]
// CHECK:STDOUT:   assign %s.var, %.loc8_3
// CHECK:STDOUT:   %.loc8_13: type = splice_block %DeducedAnyS.ref.loc8 [concrete = constants.%DeducedAnyS] {
// CHECK:STDOUT:     %Cpp.ref.loc8: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %DeducedAnyS.ref.loc8: type = name_ref DeducedAnyS, imports.%DeducedAnyS.decl [concrete = constants.%DeducedAnyS]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: ref %DeducedAnyS = wrapper_binding s, %s.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.1ad = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:     %s.var_patt: %pattern_type.1ad = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc13_36: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %deduced_any_foo.ref: %deduced_any_foo.cpp_overload_set.type = name_ref deduced_any_foo, imports.%deduced_any_foo.cpp_overload_set.value [concrete = constants.%deduced_any_foo.cpp_overload_set.value]
// CHECK:STDOUT:   %s.ref: ref %DeducedAnyS = name_ref s, %s
// CHECK:STDOUT:   %addr: %ptr.7e6 = addr_of %s.ref
// CHECK:STDOUT:   %deduced_any_foo__carbon_thunk.call: init %ptr.7e6 = call imports.%deduced_any_foo__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   %.loc13_58.1: %ptr.7e6 = value_of_initializer %deduced_any_foo__carbon_thunk.call
// CHECK:STDOUT:   %.loc13_58.2: %ptr.7e6 = converted %deduced_any_foo__carbon_thunk.call, %.loc13_58.1
// CHECK:STDOUT:   %.loc13_32: type = splice_block %ptr [concrete = constants.%ptr.7e6] {
// CHECK:STDOUT:     %Cpp.ref.loc13_17: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %DeducedAnyS.ref.loc13: type = name_ref DeducedAnyS, imports.%DeducedAnyS.decl [concrete = constants.%DeducedAnyS]
// CHECK:STDOUT:     %ptr: type = ptr_type %DeducedAnyS.ref.loc13 [concrete = constants.%ptr.7e6]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %p: %ptr.7e6 = wrapper_binding p, %.loc13_58.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %p.patt: %pattern_type.060 = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13(%self.param: ref %ptr.7e6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- import_deduced_pointer_param_as_pointer.carbon = $import_deduced_pointer_param_as_pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %DeducedPointerS: type = class_type @DeducedPointerS [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %pattern_type.36d: type = pattern_type %DeducedPointerS [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.36d = ref_binding_pattern s [concrete]
// CHECK:STDOUT:   %s.var_patt: %pattern_type.36d = var_pattern %s.patt [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %DeducedPointerS.val: %DeducedPointerS = struct_value () [concrete]
// CHECK:STDOUT:   %Direct.cpp_overload_set.type: type = cpp_overload_set_type @Direct.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Direct.cpp_overload_set.value: %Direct.cpp_overload_set.type = cpp_overload_set_value @Direct.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.6cb: type = ptr_type %DeducedPointerS [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.0ec: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.28a: %ptr.as.OptionalStorage.impl.Some.type.0ec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.4e7: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%DeducedPointerS) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.8a5: %OptionalStorage.type = facet_value %ptr.6cb, (%OptionalStorage.impl_witness.4e7) [concrete]
// CHECK:STDOUT:   %Optional.83a: type = class_type @Optional, @Optional(%OptionalStorage.facet.8a5) [concrete]
// CHECK:STDOUT:   %pattern_type.f86: type = pattern_type %Optional.83a [concrete]
// CHECK:STDOUT:   %Direct__carbon_thunk.type: type = fn_type @Direct__carbon_thunk [concrete]
// CHECK:STDOUT:   %Direct__carbon_thunk: %Direct__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.56f: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.83a)> [concrete]
// CHECK:STDOUT:   %OptionalAs.type.ac5: type = facet_type <@OptionalAs, @OptionalAs(%T.b64)> [symbolic]
// CHECK:STDOUT:   %U.61c: %OptionalAs.type.ac5 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.737: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%T.b64, %U.61c) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.644: %U.as_type.as.ImplicitAs.impl.Convert.type.737 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.6a6: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.8a5)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.type.61b: type = fn_type @T.as_type.as.OptionalAs.impl.Convert, @T.as_type.as.OptionalAs.impl(%T.b64) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.33d: %T.as_type.as.OptionalAs.impl.Convert.type.61b = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.impl_witness.ec1: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.867, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.8a5) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet: %OptionalAs.type.6a6 = facet_value %ptr.6cb, (%OptionalAs.impl_witness.ec1) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.2fc: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.ee9, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.8a5, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.8c9: %ImplicitAs.type.56f = facet_value %ptr.6cb, (%ImplicitAs.impl_witness.2fc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.022: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.83a, %ImplicitAs.facet.8c9) [concrete]
// CHECK:STDOUT:   %.4f6: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.022, %ImplicitAs.facet.8c9 [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.6d1: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.8a5, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.419: %U.as_type.as.ImplicitAs.impl.Convert.type.6d1 = struct_value () [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %U.as_type.as.ImplicitAs.impl.Convert.419, @U.as_type.as.ImplicitAs.impl.Convert.2(%OptionalStorage.facet.8a5, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.f86 = value_binding_pattern a [concrete]
// CHECK:STDOUT:   %Indirect.cpp_overload_set.type: type = cpp_overload_set_type @Indirect.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Indirect.cpp_overload_set.value: %Indirect.cpp_overload_set.type = cpp_overload_set_value @Indirect.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Indirect__carbon_thunk.type: type = fn_type @Indirect__carbon_thunk [concrete]
// CHECK:STDOUT:   %Indirect__carbon_thunk: %Indirect__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %.dc4: ref %DeducedPointerS = temporary invalid, %DeducedPointerS.val [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .DeducedPointerS = %DeducedPointerS.decl
// CHECK:STDOUT:     .Direct = %Direct.cpp_overload_set.value
// CHECK:STDOUT:     .Indirect = %Indirect.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DeducedPointerS.decl: type = class_decl @DeducedPointerS [concrete = constants.%DeducedPointerS] {} {}
// CHECK:STDOUT:   %Direct.cpp_overload_set.value: %Direct.cpp_overload_set.type = cpp_overload_set_value @Direct.cpp_overload_set [concrete = constants.%Direct.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e848 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b2b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.0ec) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.28a)]
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d72 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e848, %Core.import_ref.b2b, %Core.import_ref.f17, %Core.import_ref.85d72, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Direct__carbon_thunk.decl: %Direct__carbon_thunk.type = fn_decl @Direct__carbon_thunk [concrete = constants.%Direct__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %OptionalStorage.facet.loc11_16.1: %OptionalStorage.type = facet_value constants.%ptr.6cb, (constants.%OptionalStorage.impl_witness.4e7) [concrete = constants.%OptionalStorage.facet.8a5]
// CHECK:STDOUT:     %.loc11_16.1: %OptionalStorage.type = converted constants.%ptr.6cb, %OptionalStorage.facet.loc11_16.1 [concrete = constants.%OptionalStorage.facet.8a5]
// CHECK:STDOUT:     %Optional.loc11_16.1: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.8a5) [concrete = constants.%Optional.83a]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc11_16.2: type = splice_block %Optional.loc11_16.2 [concrete = constants.%Optional.83a] {
// CHECK:STDOUT:       %OptionalStorage.facet.loc11_16.2: %OptionalStorage.type = facet_value constants.%ptr.6cb, (constants.%OptionalStorage.impl_witness.4e7) [concrete = constants.%OptionalStorage.facet.8a5]
// CHECK:STDOUT:       %.loc11_16.3: %OptionalStorage.type = converted constants.%ptr.6cb, %OptionalStorage.facet.loc11_16.2 [concrete = constants.%OptionalStorage.facet.8a5]
// CHECK:STDOUT:       %Optional.loc11_16.2: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.8a5) [concrete = constants.%Optional.83a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.19a: @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.737) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.644)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.ee9 = impl_witness_table (%Core.import_ref.19a), @U.as_type.as.ImplicitAs.impl.1f3 [concrete]
// CHECK:STDOUT:   %Core.import_ref.3ef: @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert.type (%T.as_type.as.OptionalAs.impl.Convert.type.61b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert (constants.%T.as_type.as.OptionalAs.impl.Convert.33d)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.867 = impl_witness_table (%Core.import_ref.3ef), @T.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Indirect.cpp_overload_set.value: %Indirect.cpp_overload_set.type = cpp_overload_set_value @Indirect.cpp_overload_set [concrete = constants.%Indirect.cpp_overload_set.value]
// CHECK:STDOUT:   %Indirect__carbon_thunk.decl: %Indirect__carbon_thunk.type = fn_decl @Indirect__carbon_thunk [concrete = constants.%Indirect__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.6cb, (constants.%OptionalStorage.impl_witness.4e7) [concrete = constants.%OptionalStorage.facet.8a5]
// CHECK:STDOUT:     %.loc13: %OptionalStorage.type = converted constants.%ptr.6cb, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.8a5]
// CHECK:STDOUT:     %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.8a5) [concrete = constants.%Optional.83a]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.var: ref %DeducedPointerS = var_storage %s.var_patt
// CHECK:STDOUT:   %.loc10_33.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc10_33.2: init %DeducedPointerS to %s.var = class_init () [concrete = constants.%DeducedPointerS.val]
// CHECK:STDOUT:   %.loc10_3: init %DeducedPointerS = converted %.loc10_33.1, %.loc10_33.2 [concrete = constants.%DeducedPointerS.val]
// CHECK:STDOUT:   assign %s.var, %.loc10_3
// CHECK:STDOUT:   %.loc10_13: type = splice_block %DeducedPointerS.ref.loc10 [concrete = constants.%DeducedPointerS] {
// CHECK:STDOUT:     %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %DeducedPointerS.ref.loc10: type = name_ref DeducedPointerS, imports.%DeducedPointerS.decl [concrete = constants.%DeducedPointerS]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: ref %DeducedPointerS = wrapper_binding s, %s.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.36d = ref_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:     %s.var_patt: %pattern_type.36d = var_pattern %s.patt [concrete = constants.%s.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Direct.ref: %Direct.cpp_overload_set.type = name_ref Direct, imports.%Direct.cpp_overload_set.value [concrete = constants.%Direct.cpp_overload_set.value]
// CHECK:STDOUT:   %s.ref: ref %DeducedPointerS = name_ref s, %s
// CHECK:STDOUT:   %addr.loc11: %ptr.6cb = addr_of %s.ref
// CHECK:STDOUT:   %impl.elem0: %.4f6 = impl_witness_access constants.%ImplicitAs.impl_witness.2fc, element0 [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.419]
// CHECK:STDOUT:   %bound_method.loc11_14.1: <bound method> = bound_method %addr.loc11, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @U.as_type.as.ImplicitAs.impl.Convert.2(constants.%OptionalStorage.facet.8a5, constants.%OptionalAs.facet) [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_14.2: <bound method> = bound_method %addr.loc11, %specific_fn
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call: init %Optional.83a = call %bound_method.loc11_14.2(%addr.loc11)
// CHECK:STDOUT:   %.loc11_14.1: init %Optional.83a = converted %addr.loc11, %U.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc11_14.2: ref %Optional.83a = temporary_storage
// CHECK:STDOUT:   %.loc11_14.3: ref %Optional.83a = temporary %.loc11_14.2, %.loc11_14.1
// CHECK:STDOUT:   %.loc11_14.4: %Optional.83a = acquire_value %.loc11_14.3
// CHECK:STDOUT:   %Direct__carbon_thunk.call: init %Optional.83a = call imports.%Direct__carbon_thunk.decl(%.loc11_14.4)
// CHECK:STDOUT:   %Cpp.ref.loc13_55: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Indirect.ref: %Indirect.cpp_overload_set.type = name_ref Indirect, imports.%Indirect.cpp_overload_set.value [concrete = constants.%Indirect.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc13_69.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %Cpp.ref.loc13_74: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %DeducedPointerS.ref.loc13_77: type = name_ref DeducedPointerS, imports.%DeducedPointerS.decl [concrete = constants.%DeducedPointerS]
// CHECK:STDOUT:   %.loc13_69.2: ref %DeducedPointerS = temporary_storage
// CHECK:STDOUT:   %.loc13_69.3: init %DeducedPointerS to %.loc13_69.2 = class_init () [concrete = constants.%DeducedPointerS.val]
// CHECK:STDOUT:   %.loc13_71.1: init %DeducedPointerS = converted %.loc13_69.1, %.loc13_69.3 [concrete = constants.%DeducedPointerS.val]
// CHECK:STDOUT:   %.loc13_71.2: ref %DeducedPointerS = temporary %.loc13_69.2, %.loc13_71.1 [concrete = constants.%.dc4]
// CHECK:STDOUT:   %.loc13_71.3: %DeducedPointerS = acquire_value %.loc13_71.2 [concrete = constants.%DeducedPointerS.val]
// CHECK:STDOUT:   %.loc13_71.4: ref %DeducedPointerS = value_as_ref %.loc13_71.3
// CHECK:STDOUT:   %addr.loc13: %ptr.6cb = addr_of %.loc13_71.4
// CHECK:STDOUT:   %Indirect__carbon_thunk.call: init %Optional.83a = call imports.%Indirect__carbon_thunk.decl(%addr.loc13)
// CHECK:STDOUT:   %.loc13_93.1: ref %Optional.83a = temporary_storage
// CHECK:STDOUT:   %.loc13_93.2: ref %Optional.83a = temporary %.loc13_93.1, %Indirect__carbon_thunk.call
// CHECK:STDOUT:   %.loc13_93.3: %Optional.83a = acquire_value %.loc13_93.2
// CHECK:STDOUT:   %.loc13_51.1: type = splice_block %Optional [concrete = constants.%Optional.83a] {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %Cpp.ref.loc13_31: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %DeducedPointerS.ref.loc13_34: type = name_ref DeducedPointerS, imports.%DeducedPointerS.decl [concrete = constants.%DeducedPointerS]
// CHECK:STDOUT:     %ptr: type = ptr_type %DeducedPointerS.ref.loc13_34 [concrete = constants.%ptr.6cb]
// CHECK:STDOUT:     %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr, (constants.%OptionalStorage.impl_witness.4e7) [concrete = constants.%OptionalStorage.facet.8a5]
// CHECK:STDOUT:     %.loc13_51.2: %OptionalStorage.type = converted %ptr, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.8a5]
// CHECK:STDOUT:     %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.8a5) [concrete = constants.%Optional.83a]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a: %Optional.83a = wrapper_binding a, %.loc13_93.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.f86 = value_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %Optional.83a) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- pass_pointer_ref.carbon = $pass_pointer_ref
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.cde: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%i32) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr.a17, (%OptionalStorage.impl_witness.cde) [concrete]
// CHECK:STDOUT:   %Optional.ceb: type = class_type @Optional, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %TakePointerRef.cpp_overload_set.type: type = cpp_overload_set_type @TakePointerRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakePointerRef.cpp_overload_set.value: %TakePointerRef.cpp_overload_set.type = cpp_overload_set_value @TakePointerRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakePointerRef__carbon_thunk.type: type = fn_type @TakePointerRef__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakePointerRef__carbon_thunk: %TakePointerRef__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Forward.cpp_overload_set.type: type = cpp_overload_set_type @Forward.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Forward.cpp_overload_set.value: %Forward.cpp_overload_set.type = cpp_overload_set_value @Forward.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ToPointerRef: type = class_type @ToPointerRef [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type: type = fn_type @__carbon_thunk [concrete]
// CHECK:STDOUT:   %__carbon_thunk: %__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.860: type = ptr_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %Holder.type: type = cpp_type_template_type Holder [concrete]
// CHECK:STDOUT:   %Holder.template: %Holder.type = struct_value () [concrete]
// CHECK:STDOUT:   %Holder: type = class_type @Holder [concrete]
// CHECK:STDOUT:   %Holder.Take.cpp_overload_set.type: type = cpp_overload_set_type @Holder.Take.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Holder.Take.cpp_overload_set.value: %Holder.Take.cpp_overload_set.type = cpp_overload_set_value @Holder.Take.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.a06: type = ptr_type %Optional.ceb [concrete]
// CHECK:STDOUT:   %Take__carbon_thunk.type: type = fn_type @Take__carbon_thunk [concrete]
// CHECK:STDOUT:   %Take__carbon_thunk: %Take__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .TakePointerRef = %TakePointerRef.cpp_overload_set.value
// CHECK:STDOUT:     .Forward = %Forward.cpp_overload_set.value
// CHECK:STDOUT:     .ToPointerRef = %ToPointerRef.decl
// CHECK:STDOUT:     .Holder = %Holder.template
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e84 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.48b = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e84, %Core.import_ref.48b, %Core.import_ref.f17, %Core.import_ref.85d, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %TakePointerRef.cpp_overload_set.value: %TakePointerRef.cpp_overload_set.type = cpp_overload_set_value @TakePointerRef.cpp_overload_set [concrete = constants.%TakePointerRef.cpp_overload_set.value]
// CHECK:STDOUT:   %TakePointerRef__carbon_thunk.decl: %TakePointerRef__carbon_thunk.type = fn_decl @TakePointerRef__carbon_thunk [concrete = constants.%TakePointerRef__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Forward.cpp_overload_set.value: %Forward.cpp_overload_set.type = cpp_overload_set_value @Forward.cpp_overload_set [concrete = constants.%Forward.cpp_overload_set.value]
// CHECK:STDOUT:   %ToPointerRef.decl: type = class_decl @ToPointerRef [concrete = constants.%ToPointerRef] {} {}
// CHECK:STDOUT:   %__carbon_thunk.decl: %__carbon_thunk.type = fn_decl @__carbon_thunk [concrete = constants.%__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Holder.template: %Holder.type = struct_value () [concrete = constants.%Holder.template]
// CHECK:STDOUT:   %Holder.Take.cpp_overload_set.value: %Holder.Take.cpp_overload_set.type = cpp_overload_set_value @Holder.Take.cpp_overload_set [concrete = constants.%Holder.Take.cpp_overload_set.value]
// CHECK:STDOUT:   %Take__carbon_thunk.decl: %Take__carbon_thunk.type = fn_decl @Take__carbon_thunk [concrete = constants.%Take__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Conversion(%c.param: ref %ToPointerRef) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc14: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakePointerRef.ref: %TakePointerRef.cpp_overload_set.type = name_ref TakePointerRef, imports.%TakePointerRef.cpp_overload_set.value [concrete = constants.%TakePointerRef.cpp_overload_set.value]
// CHECK:STDOUT:   %c.ref: ref %ToPointerRef = name_ref c, %c
// CHECK:STDOUT:   %.loc14_22.1: %ToPointerRef = ref_tag %c.ref
// CHECK:STDOUT:   %__carbon_thunk.call: ref %ptr.a17 = call imports.%__carbon_thunk.decl(%c.ref)
// CHECK:STDOUT:   %.loc14_22.2: ref %Optional.ceb = converted %.loc14_22.1, %__carbon_thunk.call
// CHECK:STDOUT:   %TakePointerRef__carbon_thunk.call: init %empty_tuple.type = call imports.%TakePointerRef__carbon_thunk.decl(%.loc14_22.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @PointerToPointer(%q.param: ref %ptr.860) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %h.ref: ref %Holder = name_ref h, %h
// CHECK:STDOUT:   %Take.ref: %Holder.Take.cpp_overload_set.type = name_ref Take, imports.%Holder.Take.cpp_overload_set.value [concrete = constants.%Holder.Take.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %h.ref, %Take.ref
// CHECK:STDOUT:   %q.ref: ref %ptr.860 = name_ref q, %q
// CHECK:STDOUT:   %.loc23_10.1: %ptr.860 = ref_tag %q.ref
// CHECK:STDOUT:   %.loc23_10.2: ref %ptr.a06 = as_compatible %q.ref
// CHECK:STDOUT:   %.loc23_10.3: ref %ptr.a06 = converted %.loc23_10.1, %.loc23_10.2
// CHECK:STDOUT:   %Take__carbon_thunk.call: init %empty_tuple.type = call imports.%Take__carbon_thunk.decl(%h.ref, %.loc23_10.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- todo_fail_pass_copy_of_pointer.carbon = $todo_fail_pass_copy_of_pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %S: type = class_type @S [concrete]
// CHECK:STDOUT:   %TakePointerRef.cpp_overload_set.type: type = cpp_overload_set_type @TakePointerRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakePointerRef.cpp_overload_set.value: %TakePointerRef.cpp_overload_set.type = cpp_overload_set_value @TakePointerRef.cpp_overload_set [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.0ec: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.28a: %ptr.as.OptionalStorage.impl.Some.type.0ec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.cde: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%i32) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.297: %OptionalStorage.type = facet_value %ptr.a17, (%OptionalStorage.impl_witness.cde) [concrete]
// CHECK:STDOUT:   %Optional.ceb: type = class_type @Optional, @Optional(%OptionalStorage.facet.297) [concrete]
// CHECK:STDOUT:   %TakePointerRef__carbon_thunk.type: type = fn_type @TakePointerRef__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakePointerRef__carbon_thunk: %TakePointerRef__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.e2a: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.ceb)> [concrete]
// CHECK:STDOUT:   %OptionalAs.type.ac5: type = facet_type <@OptionalAs, @OptionalAs(%T.b64)> [symbolic]
// CHECK:STDOUT:   %U.61c: %OptionalAs.type.ac5 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.737: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%T.b64, %U.61c) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.644: %U.as_type.as.ImplicitAs.impl.Convert.type.737 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.454: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.297)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.type.61b: type = fn_type @T.as_type.as.OptionalAs.impl.Convert, @T.as_type.as.OptionalAs.impl(%T.b64) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.33d: %T.as_type.as.OptionalAs.impl.Convert.type.61b = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.impl_witness.9a8: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.867, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.297) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet: %OptionalAs.type.454 = facet_value %ptr.a17, (%OptionalAs.impl_witness.9a8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.696: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.ee9, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.297, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f8f: %ImplicitAs.type.e2a = facet_value %ptr.a17, (%ImplicitAs.impl_witness.696) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.ea8: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.ceb, %ImplicitAs.facet.f8f) [concrete]
// CHECK:STDOUT:   %.de8: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.ea8, %ImplicitAs.facet.f8f [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.c19: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.297, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.4e0: %U.as_type.as.ImplicitAs.impl.Convert.type.c19 = struct_value () [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %U.as_type.as.ImplicitAs.impl.Convert.4e0, @U.as_type.as.ImplicitAs.impl.Convert.2(%OptionalStorage.facet.297, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %Forward.cpp_overload_set.type: type = cpp_overload_set_type @Forward.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Forward.cpp_overload_set.value: %Forward.cpp_overload_set.type = cpp_overload_set_value @Forward.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Forward__carbon_thunk.type: type = fn_type @Forward__carbon_thunk [concrete]
// CHECK:STDOUT:   %Forward__carbon_thunk: %Forward__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %operator_LessLess__carbon_thunk.type: type = fn_type @operator_LessLess__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_LessLess__carbon_thunk: %operator_LessLess__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .S = %S.decl
// CHECK:STDOUT:     .TakePointerRef = %TakePointerRef.cpp_overload_set.value
// CHECK:STDOUT:     .Forward = %Forward.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %S.decl: type = class_decl @S [concrete = constants.%S] {} {}
// CHECK:STDOUT:   %TakePointerRef.cpp_overload_set.value: %TakePointerRef.cpp_overload_set.type = cpp_overload_set_value @TakePointerRef.cpp_overload_set [concrete = constants.%TakePointerRef.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e848 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b2b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.0ec) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.28a)]
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d72 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e848, %Core.import_ref.b2b, %Core.import_ref.f17, %Core.import_ref.85d72, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %TakePointerRef__carbon_thunk.decl: %TakePointerRef__carbon_thunk.type = fn_decl @TakePointerRef__carbon_thunk [concrete = constants.%TakePointerRef__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc10_27.1: type = splice_block %Optional [concrete = constants.%Optional.ceb] {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.a17, (constants.%OptionalStorage.impl_witness.cde) [concrete = constants.%OptionalStorage.facet.297]
// CHECK:STDOUT:       %.loc10_27.2: %OptionalStorage.type = converted constants.%ptr.a17, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.297]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.297) [concrete = constants.%Optional.ceb]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.19a: @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.737) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.644)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.ee9 = impl_witness_table (%Core.import_ref.19a), @U.as_type.as.ImplicitAs.impl.1f3 [concrete]
// CHECK:STDOUT:   %Core.import_ref.3ef: @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert.type (%T.as_type.as.OptionalAs.impl.Convert.type.61b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert (constants.%T.as_type.as.OptionalAs.impl.Convert.33d)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.867 = impl_witness_table (%Core.import_ref.3ef), @T.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT:   %Forward.cpp_overload_set.value: %Forward.cpp_overload_set.type = cpp_overload_set_value @Forward.cpp_overload_set [concrete = constants.%Forward.cpp_overload_set.value]
// CHECK:STDOUT:   %Forward__carbon_thunk.decl: %Forward__carbon_thunk.type = fn_decl @Forward__carbon_thunk [concrete = constants.%Forward__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc14_20.1: type = splice_block %Optional [concrete = constants.%Optional.ceb] {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.a17, (constants.%OptionalStorage.impl_witness.cde) [concrete = constants.%OptionalStorage.facet.297]
// CHECK:STDOUT:       %.loc14_20.2: %OptionalStorage.type = converted constants.%ptr.a17, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.297]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.297) [concrete = constants.%Optional.ceb]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_LessLess__carbon_thunk.decl: %operator_LessLess__carbon_thunk.type = fn_decl @operator_LessLess__carbon_thunk [concrete = constants.%operator_LessLess__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc15_5.1: type = splice_block %Optional [concrete = constants.%Optional.ceb] {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.a17, (constants.%OptionalStorage.impl_witness.cde) [concrete = constants.%OptionalStorage.facet.297]
// CHECK:STDOUT:       %.loc15_5.2: %OptionalStorage.type = converted constants.%ptr.a17, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.297]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.297) [concrete = constants.%Optional.ceb]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: ref %ptr.a17, %s.param: ref %S) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakePointerRef.ref: %TakePointerRef.cpp_overload_set.type = name_ref TakePointerRef, imports.%TakePointerRef.cpp_overload_set.value [concrete = constants.%TakePointerRef.cpp_overload_set.value]
// CHECK:STDOUT:   %p.ref.loc10: ref %ptr.a17 = name_ref p, %p
// CHECK:STDOUT:   %.loc10_22.1: %ptr.a17 = ref_tag %p.ref.loc10
// CHECK:STDOUT:   %impl.elem0: %.de8 = impl_witness_access constants.%ImplicitAs.impl_witness.696, element0 [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.4e0]
// CHECK:STDOUT:   %bound_method.loc10_22.1: <bound method> = bound_method %p.ref.loc10, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @U.as_type.as.ImplicitAs.impl.Convert.2(constants.%OptionalStorage.facet.297, constants.%OptionalAs.facet) [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_22.2: <bound method> = bound_method %p.ref.loc10, %specific_fn
// CHECK:STDOUT:   %.loc10_26: %ptr.a17 = acquire_value %p.ref.loc10
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call: init %Optional.ceb = call %bound_method.loc10_22.2(%.loc10_26)
// CHECK:STDOUT:   %.loc10_22.2: init %Optional.ceb = converted %.loc10_22.1, %U.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc10_22.3: ref %Optional.ceb = temporary_storage
// CHECK:STDOUT:   %.loc10_22.4: ref %Optional.ceb = temporary %.loc10_22.3, %.loc10_22.2
// CHECK:STDOUT:   %TakePointerRef__carbon_thunk.call: init %empty_tuple.type = call imports.%TakePointerRef__carbon_thunk.decl(%.loc10_22.4)
// CHECK:STDOUT:   %Cpp.ref.loc14: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Forward.ref: %Forward.cpp_overload_set.type = name_ref Forward, imports.%Forward.cpp_overload_set.value [concrete = constants.%Forward.cpp_overload_set.value]
// CHECK:STDOUT:   %p.ref.loc14: ref %ptr.a17 = name_ref p, %p
// CHECK:STDOUT:   %.loc14_15.1: %ptr.a17 = ref_tag %p.ref.loc14
// CHECK:STDOUT:   %.loc14_15.2: ref %Optional.ceb = as_compatible %p.ref.loc14
// CHECK:STDOUT:   %Forward__carbon_thunk.call: init %empty_tuple.type = call imports.%Forward__carbon_thunk.decl(%.loc14_15.2)
// CHECK:STDOUT:   %s.ref: ref %S = name_ref s, %s
// CHECK:STDOUT:   %p.ref.loc15: ref %ptr.a17 = name_ref p, %p
// CHECK:STDOUT:   %.loc15: ref %Optional.ceb = as_compatible %p.ref.loc15
// CHECK:STDOUT:   %operator_LessLess__carbon_thunk.call: ref %S = call imports.%operator_LessLess__carbon_thunk.decl(%s.ref, %.loc15)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_27(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_22(%self.param: ref %Optional.ceb) = "no_op";
// CHECK:STDOUT:
