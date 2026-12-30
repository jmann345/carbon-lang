// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/aggregate_params.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/aggregate_params.carbon

// C++ has a parameter for each part of a tuple or struct pattern (F-085).

// --- call.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn F((unused a: i32, unused ref b: i32), {.c = unused c: i32}, unused d: i32) {}

inline Cpp '''c++
inline void Call(int& n) { Carbon::F(1, n, 3, 4); }
static_assert(__is_same(decltype(&Carbon::F), void (*)(int, int&, int, int)));
''';

// --- fail_wrong_arguments.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn TooFew((unused a: i32, unused b: i32)) {}
fn TooMany((unused a: i32,), ()) {}

inline Cpp '''c++
inline void Call() {
  // CHECK:STDERR:        ╭─┤ fail_wrong_arguments.carbon:[[@LINE+13]]:19
  // CHECK:STDERR:        │ fn TooFew((unused a: i32, unused b: i32)) {}
  // CHECK:STDERR:        ·                                           ┬
  // CHECK:STDERR:        ·                                           ╰──┤ 'TooFew' declared here
  // CHECK:STDERR:        ·                                              │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::TooFew(1);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━  ┳
  // CHECK:STDERR:        ·                   ┗━━┫ error: too few arguments to function call, expected 2,
  // CHECK:STDERR:        ·                      ┃        have 1
  // CHECK:STDERR:        ·                      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::TooFew(1);
  // CHECK:STDERR:        ╭─┤ fail_wrong_arguments.carbon:[[@LINE+13]]:22
  // CHECK:STDERR:        │ fn TooMany((unused a: i32,), ()) {}
  // CHECK:STDERR:        ·                                  ┬
  // CHECK:STDERR:        ·                                  ╰──┤ 'TooMany' declared here
  // CHECK:STDERR:        ·                                     │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::TooMany(1, 2);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━    ┳
  // CHECK:STDERR:        ·                      ┗━━┫ error: too many arguments to function call, expected
  // CHECK:STDERR:        ·                         ┃        1, have 2
  // CHECK:STDERR:        ·                         ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::TooMany(1, 2);
}
''';

// --- fail_no_default_value.carbon

library "[[@TEST_NAME]]";

import Cpp;

// TODO: Export the default values of tuple and struct patterns.
fn Whole((unused a: i32, unused b: i32) = (1, 2)) {}
fn Parts((unused a: i32 = 1, unused b: i32 = 2)) {}

inline Cpp '''c++
inline void Call() {
  Carbon::Whole(1, 2);
  // CHECK:STDERR:        ╭─┤ fail_no_default_value.carbon:[[@LINE+13]]:17
  // CHECK:STDERR:        │ fn Whole((unused a: i32, unused b: i32) = (1, 2)) {}
  // CHECK:STDERR:        ·                                                   ┬
  // CHECK:STDERR:        ·                                                   ╰──┤ 'Whole' declared here
  // CHECK:STDERR:        ·                                                      │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::Whole();
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━ ┳
  // CHECK:STDERR:        ·                 ┗━━┫ error: too few arguments to function call, expected 2, have
  // CHECK:STDERR:        ·                    ┃        0
  // CHECK:STDERR:        ·                    ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::Whole();
  // CHECK:STDERR:        ╭─┤ fail_no_default_value.carbon:[[@LINE+13]]:18
  // CHECK:STDERR:        │ fn Parts((unused a: i32 = 1, unused b: i32 = 2)) {}
  // CHECK:STDERR:        ·                                                  ┬
  // CHECK:STDERR:        ·                                                  ╰──┤ 'Parts' declared here
  // CHECK:STDERR:        ·                                                     │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::Parts(1);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━  ┳
  // CHECK:STDERR:        ·                  ┗━━┫ error: too few arguments to function call, expected 2,
  // CHECK:STDERR:        ·                     ┃        have 1
  // CHECK:STDERR:        ·                     ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::Parts(1);
}
''';

// --- fail_todo_var_pattern.carbon

library "[[@TEST_NAME]]";

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_todo_var_pattern.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn F(var (unused a: i32, unused b: i32)) {}
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `failed to map C++ type to Carbon`
// CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(var (unused a: i32, unused b: i32)) {}

inline Cpp '''c++
// CHECK:STDERR:        ╭─┤ fail_todo_var_pattern.carbon:[[@LINE+15]]:30
// CHECK:STDERR:        │ fn F(var (unused a: i32, unused b: i32)) {}
// CHECK:STDERR:        ·                                          ┬
// CHECK:STDERR:        ·                                          ╰──┤ 'F' has been explicitly marked
// CHECK:STDERR:        ·                                             │ deleted here
// CHECK:STDERR:        ·                                             │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void Call() { Carbon::F(1, 2); }
// CHECK:STDERR:        ·                              ┳
// CHECK:STDERR:        ·                              ┗━━┫ error: attempt to use a deleted function:
// CHECK:STDERR:        ·                                 ┃        Carbon declares this name for something
// CHECK:STDERR:        ·                                 ┃        that is not supported in C++
// CHECK:STDERR:        ·                                 ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void Call() { Carbon::F(1, 2); }
''';
