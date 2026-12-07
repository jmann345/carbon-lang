// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/exceptions/fail_catching.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/exceptions/fail_catching.carbon

// The boundaries of the catching import (docs/design/error_handling.md,
// "Catching imports"; fork/eh/plan.md §1.B.1, §4.B): a `noexcept` callee never
// gets a catching thunk, so `?` diagnoses the usual non-`Try` operand; a break
// type that rejects `Cpp.Exception` fails the `FromBreak` argument conversion
// with the catching-import context line; `?` on a binding holding the call's
// value is not the direct-call form (D-EH-4); and a callee returning a class by
// value — including a constructor, spelled in this tree's static-member form
// `Cpp.Widget.Widget(1)` — fails the SF-6 scalar payload bound BEFORE the
// `Core.Result(S, Cpp.Exception)` specific is formed: exactly one error,
// `CppCatchingImportNonScalarSuccess`, naming the C++ callee
// (`may_throw_class` / `Widget::Widget`) and `Cpp.Widget`, and nothing else —
// no specific is formed, so no monomorphization cascade follows. The `none`
// mode arm lives in fail_catching_none_mode.carbon (its `EXTRA-ARGS` is
// file-wide).

// --- fail_noexcept_callee.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
int cannot_throw() noexcept;
''';

fn F() -> Core.Result(i32, Cpp.Exception) {
  // CHECK:STDERR:        ╭─┤ fail_noexcept_callee.carbon:[[@LINE+13]]:50
  // CHECK:STDERR: ->     │   return Core.Result(i32, Cpp.Exception).Success(Cpp.cannot_throw()?);
  // CHECK:STDERR:        ·                                                  ┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                                                  ┗━━┫ error: operand of `?` does
  // CHECK:STDERR:        ·                                                  │  ┃        not implement
  // CHECK:STDERR:        ·                                                  │  ┃        `Core.Try`
  // CHECK:STDERR:        ·                                                  │  ┃        [QuestionOperandNotTry]
  // CHECK:STDERR:        ·                                                  ╰────┤ type `i32` does not
  // CHECK:STDERR:        ·                                                       │ implement interface
  // CHECK:STDERR:        ·                                                       │ `Core.Try`
  // CHECK:STDERR:        ·                                                       │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Core.Result(i32, Cpp.Exception).Success(Cpp.cannot_throw()?);
}

// --- fail_break_type_mismatch.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
int may_throw_int();
''';

fn F() -> Core.Result(i32, i32) {
  // CHECK:STDERR:        ╭─┤ fail_break_type_mismatch.carbon:[[@LINE+24]]:40
  // CHECK:STDERR: ->     │   return Core.Result(i32, i32).Success(Cpp.may_throw_int()?);
  // CHECK:STDERR:        ·                                        ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                                        ┗━━┫ error: operand of `?` is a call to
  // CHECK:STDERR:        ·                                        │  ┃        potentially-throwing C++
  // CHECK:STDERR:        ·                                        │  ┃        function `may_throw_int`; a
  // CHECK:STDERR:        ·                                        │  ┃        thrown exception propagates
  // CHECK:STDERR:        ·                                        │  ┃        as `Cpp.Exception`
  // CHECK:STDERR:        ·                                        │  ┃        [QuestionCppCatchingImportNote]
  // CHECK:STDERR:        ·                                        ╰────┤ cannot implicitly convert
  // CHECK:STDERR:        ·                                        │    │ expression of type `Cpp.Exception`
  // CHECK:STDERR:        ·                                        │    │ to `i32`
  // CHECK:STDERR:        ·                                        │    │ [ConversionFailure]
  // CHECK:STDERR:        ·                                        ╰──────┤ type `Cpp.Exception` does not
  // CHECK:STDERR:        ·                                               │ implement interface
  // CHECK:STDERR:        ·                                               │ `Core.ImplicitAs(i32)`
  // CHECK:STDERR:        ·                                               │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/result.carbon
  // CHECK:STDERR:        │   fn FromBreak(b: E) -> Self { return Result(T, E).Failure(b); }
  // CHECK:STDERR:        ·                ──┬─
  // CHECK:STDERR:        ·                  ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Core.Result(i32, i32).Success(Cpp.may_throw_int()?);
}

// --- fail_not_direct.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
int may_throw_int();
''';

fn F() -> Core.Result(i32, Cpp.Exception) {
  let x: i32 = Cpp.may_throw_int();
  // CHECK:STDERR:        ╭─┤ fail_not_direct.carbon:[[@LINE+13]]:50
  // CHECK:STDERR: ->     │   return Core.Result(i32, Cpp.Exception).Success(x?);
  // CHECK:STDERR:        ·                                                  ┳━
  // CHECK:STDERR:        ·                                                  ┗━━┫ error: operand of `?` does
  // CHECK:STDERR:        ·                                                  │  ┃        not implement
  // CHECK:STDERR:        ·                                                  │  ┃        `Core.Try`
  // CHECK:STDERR:        ·                                                  │  ┃        [QuestionOperandNotTry]
  // CHECK:STDERR:        ·                                                  ╰────┤ type `i32` does not
  // CHECK:STDERR:        ·                                                       │ implement interface
  // CHECK:STDERR:        ·                                                       │ `Core.Try`
  // CHECK:STDERR:        ·                                                       │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Core.Result(i32, Cpp.Exception).Success(x?);
}

// --- fail_class_return.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Widget {
  int n;
};
Widget may_throw_class();
''';

fn F() -> Core.Result(i32, Cpp.Exception) {
  // CHECK:STDERR:        ╭─┤ fail_class_return.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.may_throw_class()?;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: catching import of `may_throw_class` requires a scalar success
  // CHECK:STDERR:        ·      ┃        type in 0.1; `Cpp.Widget` is not one
  // CHECK:STDERR:        ·      ┃        [CppCatchingImportNonScalarSuccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.may_throw_class()?;
  return Core.Result(i32, Cpp.Exception).Success(0);
}

// --- fail_ctor_return.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Widget {
  Widget(int n);
  int n;
};
''';

fn F() -> Core.Result(i32, Cpp.Exception) {
  // CHECK:STDERR:        ╭─┤ fail_ctor_return.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.Widget.Widget(1)?;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: catching import of `Widget::Widget` requires a scalar success type
  // CHECK:STDERR:        ·      ┃        in 0.1; `Cpp.Widget` is not one
  // CHECK:STDERR:        ·      ┃        [CppCatchingImportNonScalarSuccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Widget.Widget(1)?;
  return Core.Result(i32, Cpp.Exception).Success(0);
}

// --- fail_todo_fn_pointer_catching.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
using IntFnPtr = int (*)();
IntFnPtr get_fn_ptr() noexcept;
''';

// A call THROUGH a C++ function pointer under `?`: the catching thunk is built
// from the callee's Clang declaration, which the pointer's `__invoke` function
// has none of, so a catching call through a pointer is a 0.1 gate (fork
// D-UA-7). The call falls through to the FENCED thunk, and `?` then diagnoses
// its `i32` operand.
fn F() -> Core.Result(i32, Cpp.Exception) {
  // CHECK:STDERR:        ╭─┤ fail_todo_fn_pointer_catching.carbon:[[@LINE+22]]:50
  // CHECK:STDERR: ->     │   return Core.Result(i32, Cpp.Exception).Success(Cpp.get_fn_ptr()()?);
  // CHECK:STDERR:        ·                                                  ━━━━━━━━━┳━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `Unsupported: catching thunk for a C++ function pointer`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_fn_pointer_catching.carbon:[[@LINE+13]]:50
  // CHECK:STDERR: ->     │   return Core.Result(i32, Cpp.Exception).Success(Cpp.get_fn_ptr()()?);
  // CHECK:STDERR:        ·                                                  ┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                                                  ┗━━┫ error: operand of `?` does
  // CHECK:STDERR:        ·                                                  │  ┃        not implement
  // CHECK:STDERR:        ·                                                  │  ┃        `Core.Try`
  // CHECK:STDERR:        ·                                                  │  ┃        [QuestionOperandNotTry]
  // CHECK:STDERR:        ·                                                  ╰────┤ type `i32` does not
  // CHECK:STDERR:        ·                                                       │ implement interface
  // CHECK:STDERR:        ·                                                       │ `Core.Try`
  // CHECK:STDERR:        ·                                                       │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Core.Result(i32, Cpp.Exception).Success(Cpp.get_fn_ptr()()?);
}

// --- fail_nullptr_return.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
decltype(nullptr) may_throw_null();
''';

// `Cpp.nullptr_t` adapts `MaybeUnformed(VoidBase*)`, a qualified adapter that
// the SF-6 predicate does not admit, so it is not a scalar success type
// (fork/sumtype-interop/plan.md D-SV-8 admits only `Core.Optional(T*)`).
fn F() -> Core.Result(i32, Cpp.Exception) {
  // CHECK:STDERR:        ╭─┤ fail_nullptr_return.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.may_throw_null()?;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: catching import of `may_throw_null` requires a scalar success type
  // CHECK:STDERR:        ·      ┃        in 0.1; `Cpp.nullptr_t` is not one
  // CHECK:STDERR:        ·      ┃        [CppCatchingImportNonScalarSuccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.may_throw_null()?;
  return Core.Result(i32, Cpp.Exception).Success(0);
}
