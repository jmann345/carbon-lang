// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/template/concept_export_cpp17.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/template/concept_export_cpp17.carbon

// --- fail_interface_before_cpp20.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
}
impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_interface_before_cpp20.carbon:[[@LINE+38]]:23
// CHECK:STDERR: ->     │ static_assert(Carbon::HasGet<Carbon::Val>);
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                          ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                          ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_interface_before_cpp20.carbon:[[@LINE+30]]:23
// CHECK:STDERR:        │ interface HasGet {
// CHECK:STDERR:        ·                  ┬
// CHECK:STDERR:        ·                  ╰──┤ 'HasGet' has been explicitly marked deleted here
// CHECK:STDERR:        ·                     │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(Carbon::HasGet<Carbon::Val>);
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                          ┃        declares this name for something that is not
// CHECK:STDERR:        ·                          ┃        supported in C++
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_interface_before_cpp20.carbon:[[@LINE+16]]:41
// CHECK:STDERR: ->     │ static_assert(Carbon::HasGet<Carbon::Val>);
// CHECK:STDERR:        ·                              ━━━━━━━━━━╸╻
// CHECK:STDERR:        ·                                         ┗━━┫ error: expected '(' for
// CHECK:STDERR:        ·                                            ┃        function-style cast or type
// CHECK:STDERR:        ·                                            ┃        construction
// CHECK:STDERR:        ·                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_interface_before_cpp20.carbon:[[@LINE+7]]:42
// CHECK:STDERR: ->     │ static_assert(Carbon::HasGet<Carbon::Val>);
// CHECK:STDERR:        ·                                          ┳
// CHECK:STDERR:        ·                                          ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                             ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(Carbon::HasGet<Carbon::Val>);
''';
