// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/var/export/var.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/var/export/var.carbon

// --- var.carbon
library "[[@TEST_NAME]]";

import Cpp;

var x: i32 = 123;

inline Cpp '''
int Get() {
  return Carbon::x;
}
''';

// --- fail_var_unsupported_type.carbon
library "[[@TEST_NAME]]";

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_var_unsupported_type.carbon:[[@LINE+7]]:5
// CHECK:STDERR: ->     │ var unsupported_x: () = ();
// CHECK:STDERR:        ·     ━━━━━━━━┳━━━━━━━━
// CHECK:STDERR:        ·             ┗━━┫ error: semantics TODO: `failed to map Carbon type to C++`
// CHECK:STDERR:        ·                ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
var unsupported_x: () = ();

inline Cpp '''
void F() {
  // CHECK:STDERR:        ╭─┤ fail_var_unsupported_type.carbon:[[@LINE+13]]:11
  // CHECK:STDERR:        │ var unsupported_x: () = ();
  // CHECK:STDERR:        ·                  ┬
  // CHECK:STDERR:        ·                  ╰──┤ 'unsupported_x' has been explicitly marked deleted here
  // CHECK:STDERR:        ·                     │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::unsupported_x;
  // CHECK:STDERR:        ·           ┳
  // CHECK:STDERR:        ·           ┗━━┫ error: attempt to use a deleted function: Carbon declares this
  // CHECK:STDERR:        ·              ┃        name for something that is not supported in C++
  // CHECK:STDERR:        ·              ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::unsupported_x;
}
''';
