// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/default_values.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/default_values.carbon

// --- generic_fn_concrete_default.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Z {};

class D { adapt {}; }
impl D as Z {}
fn MakeD() -> D { return {} as D; }

class E { adapt {}; }

class C(T: Z) {
  var e: E;
}

fn Make[T: Z](unused t: T, e: E = {} as E) -> C(T) {
  return {.e = e} as C(T);
}

inline Cpp '''
void CallMake() {
  Carbon::Make(Carbon::MakeD());
}
''';

// --- other.carbon
library "[[@TEST_NAME]]";

fn F(unused i: i32 = 0) {}

// --- import.carbon
library "[[@TEST_NAME]]";

import library "other";
import Cpp inline '''
void CallF() {
  Carbon::F();
}
''';

// --- fail_todo_aggregate_param.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Text { Text(int n); };
''';

// Each element of the tuple is a parameter in C++, so the parameters don't
// correspond to the patterns, and no default value is exported. The default
// value of the tuple is converted at run time, so its pattern isn't constant.
// TODO: Pass the elements on to the Carbon function as a tuple.
// CHECK:STDERR:        ╭─┤ fail_todo_aggregate_param.carbon:[[@LINE+26]]:7
// CHECK:STDERR: ->     │ fn F((a: i32, b: Cpp.Text) = (1, 5), c: i32 = 2) {}
// CHECK:STDERR:        ·       ━━━┳━━
// CHECK:STDERR:        ·          ┗━━┫ warning: binding `a` unused [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_aggregate_param.carbon:[[@LINE+20]]:15
// CHECK:STDERR: ->     │ fn F((a: i32, b: Cpp.Text) = (1, 5), c: i32 = 2) {}
// CHECK:STDERR:        ·               ━━━━━┳━━━━━
// CHECK:STDERR:        ·                    ┗━━┫ warning: binding `b` unused [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_aggregate_param.carbon:[[@LINE+14]]:38
// CHECK:STDERR: ->     │ fn F((a: i32, b: Cpp.Text) = (1, 5), c: i32 = 2) {}
// CHECK:STDERR:        ·                                      ━━━┳━━
// CHECK:STDERR:        ·                                         ┗━━┫ warning: binding `c` unused
// CHECK:STDERR:        ·                                            ┃          [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_aggregate_param.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn F((a: i32, b: Cpp.Text) = (1, 5), c: i32 = 2) {}
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: 3 arguments passed to function expecting 2 arguments
// CHECK:STDERR:        ·                    ┃        [CallArgCountMismatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F((a: i32, b: Cpp.Text) = (1, 5), c: i32 = 2) {}

inline Cpp '''
void G() { Carbon::F(1, 5, 2); }
// CHECK:STDERR:        ╭─┤ fail_todo_aggregate_param.carbon:[[@LINE+13]]:39
// CHECK:STDERR:        │ fn F((a: i32, b: Cpp.Text) = (1, 5), c: i32 = 2) {}
// CHECK:STDERR:        ·                                                  ┬
// CHECK:STDERR:        ·                                                  ╰──┤ 'F' declared here
// CHECK:STDERR:        ·                                                     │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void WithoutDefault() { Carbon::F(1, 5); }
// CHECK:STDERR:        ·                         ━━━━━━━━━     ┳
// CHECK:STDERR:        ·                                       ┗━━┫ error: too few arguments to function
// CHECK:STDERR:        ·                                          ┃        call, expected 3, have 2
// CHECK:STDERR:        ·                                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void WithoutDefault() { Carbon::F(1, 5); }
''';

