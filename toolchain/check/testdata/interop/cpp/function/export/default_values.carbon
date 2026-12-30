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

// --- empty_aggregate_param.carbon

library "[[@TEST_NAME]]";

import Cpp;

// These patterns have no parameter in C++, so the others keep their default
// values.
fn Tuple(unused a: i32, unused b: i32 = 7, () = ()) {}
fn Struct(unused a: i32 = 7, {} = {}) {}
fn Nested(unused a: i32 = 7, ((), {.b = ()}) = ((), {.b = ()})) {}

inline Cpp '''
void G() {
  Carbon::Tuple(1);
  Carbon::Tuple(1, 2);
  Carbon::Struct();
  Carbon::Nested();
}
''';

// --- fail_todo_tuple_param.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Text { Text(int n); };
''';

// Each element of the tuple is a parameter in C++. The default value of the
// tuple is converted at run time, so its pattern isn't constant.
// TODO: Pass the elements on to the Carbon function as a tuple, and export the
// default value.
// CHECK:STDERR:        ╭─┤ fail_todo_tuple_param.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn F((unused a: i32, unused b: Cpp.Text) = (1, 5), unused c: i32 = 2) {}
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: 3 arguments passed to function expecting 2 arguments
// CHECK:STDERR:        ·                    ┃        [CallArgCountMismatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F((unused a: i32, unused b: Cpp.Text) = (1, 5), unused c: i32 = 2) {}

inline Cpp '''
void WithDefault() { Carbon::F(1, 5); }
// CHECK:STDERR:        ╭─┤ fail_todo_tuple_param.carbon:[[@LINE+13]]:33
// CHECK:STDERR:        │ fn F((unused a: i32, unused b: Cpp.Text) = (1, 5), unused c: i32 = 2) {}
// CHECK:STDERR:        ·                                                                       ┬
// CHECK:STDERR:        · ╭─────────────────────────────────────────────────────────────────────╯
// CHECK:STDERR:        · │ 'F' declared here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void WithoutTuple() { Carbon::F(); }
// CHECK:STDERR:        ·                       ━━━━━━━━━ ┳
// CHECK:STDERR:        ·                                 ┗━━┫ error: too few arguments to function call,
// CHECK:STDERR:        ·                                    ┃        expected at least 2, have 0
// CHECK:STDERR:        ·                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void WithoutTuple() { Carbon::F(); }
''';

// --- fail_todo_struct_param.carbon

library "[[@TEST_NAME]]";

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_todo_struct_param.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn F(unused a: i32,
// CHECK:STDERR:        · ━━━━━━━━━┳━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: 5 arguments passed to function expecting 3 arguments
// CHECK:STDERR:        ·             ┃        [CallArgCountMismatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(unused a: i32,
     {.b = unused b: i32, .c = (unused c: i32, var unused d: i32)},
     unused e: i32 = 2) {}

inline Cpp '''
void G() { Carbon::F(1, 2, 3, 4); }
''';

// --- tuple_param_library.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_import_tuple_param.carbon [InImport]
// CHECK:STDERR:        ├─┤ tuple_param_library.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn F((unused a: i32, unused b: i32), unused c: i32 = 2) {}
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: 3 arguments passed to function expecting 2 arguments
// CHECK:STDERR:        ·                    ┃        [CallArgCountMismatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F((unused a: i32, unused b: i32), unused c: i32 = 2) {}
fn Empty(unused a: i32 = 7, () = ()) {}

// --- fail_todo_import_tuple_param.carbon

library "[[@TEST_NAME]]";

import library "tuple_param_library";
import Cpp;

inline Cpp '''
void CallEmpty() { Carbon::Empty(); }
void CallF() { Carbon::F(1, 5); }
''';

// --- fail_error_in_library.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_error_in_library.carbon:[[@LINE+17]]:43
// CHECK:STDERR: ->     │ fn F((unused a: i32, unused b: i32) = (1, "x"), unused c: i32 = 2) {}
// CHECK:STDERR:        ·                                           ┳━━
// CHECK:STDERR:        ·                                           ┗━━┫ error: name `Core.String`
// CHECK:STDERR:        ·                                              ┃        implicitly referenced
// CHECK:STDERR:        ·                                              ┃        here, but not found
// CHECK:STDERR:        ·                                              ┃        [CoreNameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_import_error.carbon [InImport]
// CHECK:STDERR:        ├─┤ fail_error_in_library.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn F((unused a: i32, unused b: i32) = (1, "x"), unused c: i32 = 2) {}
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: 3 arguments passed to function expecting 2 arguments
// CHECK:STDERR:        ·                    ┃        [CallArgCountMismatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F((unused a: i32, unused b: i32) = (1, "x"), unused c: i32 = 2) {}

// --- fail_import_error.carbon

library "[[@TEST_NAME]]";

import library "error_in_library";
import Cpp;

// The imported pattern is an error, and doesn't have the two parameters.
inline Cpp '''
void G() { Carbon::F(1, 5, 2); }
''';
