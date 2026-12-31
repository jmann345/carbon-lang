// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/import/builtin.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/import/builtin.carbon

// --- fail_caller_frame.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
extern "C" int vfork();
''';

// A call of a builtin goes through a thunk, whose frame ends with the call:
// memory from `alloca` would be released, and a returns-twice builtin such as
// `vfork` would return to a frame that has ended.
fn CallAlloca() {
  // CHECK:STDERR:        ╭─┤ fail_caller_frame.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.__builtin_alloca(16);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: C++ builtin `__builtin_alloca` acts on the frame of its caller, so
  // CHECK:STDERR:        ·      ┃        it can't be called from Carbon
  // CHECK:STDERR:        ·      ┃        [CppBuiltinUsesCallerFrame]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.__builtin_alloca(16);
}

fn CallVfork() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_caller_frame.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return Cpp.vfork();
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: C++ builtin `vfork` acts on the frame of its caller, so it
  // CHECK:STDERR:        ·             ┃        can't be called from Carbon
  // CHECK:STDERR:        ·             ┃        [CppBuiltinUsesCallerFrame]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.vfork();
}
