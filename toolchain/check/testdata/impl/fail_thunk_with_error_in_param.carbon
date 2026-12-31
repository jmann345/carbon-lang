// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/fail_thunk_with_error_in_param.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/fail_thunk_with_error_in_param.carbon

// --- fail_compile_time_param.carbon

library "[[@TEST_NAME]]";

interface I {
  // CHECK:STDERR:        ╭─┤ fail_compile_time_param.carbon:[[@LINE+7]]:25
  // CHECK:STDERR: ->     │   fn F(self, generic N: UndefinedInInterface, a: i32);
  // CHECK:STDERR:        ·                         ━━━━━━━┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·                                ┗━━┫ error: name `UndefinedInInterface` not found
  // CHECK:STDERR:        ·                                   ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F(self, generic N: UndefinedInInterface, a: i32);
}

class C {
  impl as I {
    // CHECK:STDERR:        ╭─┤ fail_compile_time_param.carbon:[[@LINE+8]]:41
    // CHECK:STDERR: ->     │     fn F(unused self, unused generic N: UndefinedInImpl, unused a: i64) {}
    // CHECK:STDERR:        ·                                         ┳━━━━━━━━━━━━━━
    // CHECK:STDERR:        ·                                         ┗━━┫ error: name `UndefinedInImpl` not
    // CHECK:STDERR:        ·                                            ┃        found
    // CHECK:STDERR:        ·                                            ┃        [NameNotFound]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn F(unused self, unused generic N: UndefinedInImpl, unused a: i64) {}
  }
}

// --- fail_default_value.carbon

library "[[@TEST_NAME]]";

interface I {
  // CHECK:STDERR:        ╭─┤ fail_default_value.carbon:[[@LINE+8]]:23
  // CHECK:STDERR: ->     │   fn F(self, a: i32 = true);
  // CHECK:STDERR:        ·                       ┳━━━
  // CHECK:STDERR:        ·                       ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                          ┃        `bool` to `i32`
  // CHECK:STDERR:        ·                          ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F(self, a: i32 = true);
}

class C {
  impl as I {
    fn F(unused self, unused a: i64) {}
  }
}
