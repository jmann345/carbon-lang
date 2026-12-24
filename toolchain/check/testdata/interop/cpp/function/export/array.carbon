// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/array.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/array.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/array.carbon

// --- array_value_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn FArrayValueParam(a: array(i32, 5)) -> i32 { return a[2]; }

inline Cpp '''
int GArrayValueParam() {
  int arr[5];
  //@dump-sem-ir-begin
  return Carbon::FArrayValueParam(arr);
  //@dump-sem-ir-end
}

int HArrayValueParam() {
  //@dump-sem-ir-begin
  return Carbon::FArrayValueParam({1, 2, 3, 4, 5});
  //@dump-sem-ir-end
}
''';

// --- fail_todo_array_var_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

// We do not currently support C++ calls to functions with by-var array
// parameters, as C++ does not have such parameters.
// TODO: Support this, perhaps using Clang's `ArrayParameterType`, which is an
// HLSL extension, or by mapping to a `std::array` parameter.

// TODO: These diagnostics are very bad.
// CHECK:STDERR:        ╭─┤ fail_todo_array_var_param.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ fn FArrayVarParam(var a: array(i32, 5)) -> i32 { return a[2]; }
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                         ┗━━┫ error: semantics TODO: `by-var array parameter`
// CHECK:STDERR:        ·                            ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_array_var_param.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn FArrayVarParam(var a: array(i32, 5)) -> i32 { return a[2]; }
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `failed to map C++ type to Carbon`
// CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn FArrayVarParam(var a: array(i32, 5)) -> i32 { return a[2]; }

inline Cpp '''
int GArrayVarParam() {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_todo_array_var_param.carbon:[[@LINE+16]]:18
  // CHECK:STDERR:        │ fn FArrayVarParam(var a: array(i32, 5)) -> i32 { return a[2]; }
  // CHECK:STDERR:        ·                                                ┬
  // CHECK:STDERR:        ·                                                ╰──┤ 'FArrayVarParam' has been
  // CHECK:STDERR:        ·                                                   │ explicitly marked deleted
  // CHECK:STDERR:        ·                                                   │ here
  // CHECK:STDERR:        ·                                                   │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Carbon::FArrayVarParam({1, 2, 3, 4, 5});
  // CHECK:STDERR:        ·                  ┳
  // CHECK:STDERR:        ·                  ┗━━┫ error: attempt to use a deleted function: Carbon declares
  // CHECK:STDERR:        ·                     ┃        this name for something that is not supported in
  // CHECK:STDERR:        ·                     ┃        C++
  // CHECK:STDERR:        ·                     ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Carbon::FArrayVarParam({1, 2, 3, 4, 5});
  //@dump-sem-ir-end
}
''';

// --- fail_todo_array_return.carbon
library "[[@TEST_NAME]]";

import Cpp;

// We do not currently support C++ calls to functions with array return
// types, as C++ does not have such return types.
// TODO: Support this, perhaps by returning a `std::array`.

// CHECK:STDERR:        ╭─┤ fail_todo_array_return.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn FArrayReturn() -> array(i32, 5) {
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `array return type`
// CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn FArrayReturn() -> array(i32, 5) {
  return (1, 2, 3, 4, 5);
}

inline Cpp '''
int GArrayReturn() {
  // CHECK:STDERR:        ╭─┤ fail_todo_array_return.carbon:[[@LINE+15]]:24
  // CHECK:STDERR:        │ fn FArrayReturn() -> array(i32, 5) {
  // CHECK:STDERR:        ·                                    ┬
  // CHECK:STDERR:        ·                                    ╰──┤ 'FArrayReturn' has been explicitly
  // CHECK:STDERR:        ·                                       │ marked deleted here
  // CHECK:STDERR:        ·                                       │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   auto &&arr = Carbon::FArrayReturn();
  // CHECK:STDERR:        ·                        ┳
  // CHECK:STDERR:        ·                        ┗━━┫ error: attempt to use a deleted function: Carbon
  // CHECK:STDERR:        ·                           ┃        declares this name for something that is not
  // CHECK:STDERR:        ·                           ┃        supported in C++
  // CHECK:STDERR:        ·                           ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto &&arr = Carbon::FArrayReturn();
  return arr[0];
}
''';
