// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/value_qualification.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/value_qualification.carbon

// --- todo_fail_mutable_operator_on_value.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Counter {
  int hits;
  int operator+(int k) { ++hits; return k; }
};
''';

// A value cannot supply the mutable object parameter of operator+.
// CHECK:STDERR:        ╭─┤ todo_fail_mutable_operator_on_value.carbon:[[@LINE+11]]:41
// CHECK:STDERR: ->     │ fn Peek(c: Cpp.Counter) -> i32 { return c + (3 as i32); }
// CHECK:STDERR:        ·                                         ┳━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                         ┗━━┫ error: cannot access member of
// CHECK:STDERR:        ·                                            ┃        interface
// CHECK:STDERR:        ·                                            ┃        `Core.AddWith(i32)` in type
// CHECK:STDERR:        ·                                            ┃        `Cpp.Counter` that does not
// CHECK:STDERR:        ·                                            ┃        implement that interface
// CHECK:STDERR:        ·                                            ┃        [MissingImplInMemberAccess]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Peek(c: Cpp.Counter) -> i32 { return c + (3 as i32); }
