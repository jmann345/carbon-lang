// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
// EXTRA-ARGS: --clang-arg=--std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/template/fail_stringify.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/template/fail_stringify.carbon

// --- header.h

template <typename T>
struct S {};

int Overloaded(int);
double Overloaded(double);

// --- fail_stringify.carbon

library "[[@TEST_NAME]]";

import Cpp library "header.h";

fn TemplateType[T: type]() -> ();
// CHECK:STDERR:        ╭─┤ fail_stringify.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn TemplateType[T: type]() -> ();
// CHECK:STDERR:        · ────────────────┬────────────────
// CHECK:STDERR:        ·                 ╰──┤ previously declared with return type `()`
// CHECK:STDERR:        ·                    │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn TemplateType[T: type]() -> Cpp.S(T);
// CHECK:STDERR:        · ━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·     ┗━━┫ error: function redeclaration differs because return type is `Cpp.S(T)`
// CHECK:STDERR:        ·        ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn TemplateType[T: type]() -> Cpp.S(T);

// Two different deduced return types are an error, which prints the type of
// each returned expression.
fn OverloadCall[template T: type](x: T) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_stringify.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Cpp.Overloaded(x);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `typeof(Cpp.Overloaded(x))` does not
  // CHECK:STDERR:        ·             ┃        match return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.Overloaded(x);
}
