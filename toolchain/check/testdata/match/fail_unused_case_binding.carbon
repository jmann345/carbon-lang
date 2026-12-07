// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/fail_unused_case_binding.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/fail_unused_case_binding.carbon

// The `unused` pattern modifier behaves under the case arm's implicit `let`
// introducer the same way it does in a `let` declaration: using a binding
// marked `unused` is an error (re-platform plan §3.2(a) modifier behavior).

fn F(x: i32) -> i32 {
  match (x) {
    // CHECK:STDERR:        ╭─┤ fail_unused_case_binding.carbon:[[@LINE+9]]:17
    // CHECK:STDERR: ->     │     case unused a: i32 => { return a; }
    // CHECK:STDERR:        ·                 ━━━┳━━             ┬
    // CHECK:STDERR:        ·                    ┗━━━━━━━━━━━━━━━━━━┫ error: variable `a` marked `unused` but
    // CHECK:STDERR:        ·                                    │  ┃        used
    // CHECK:STDERR:        ·                                    │  ┃        [UnusedButUsed]
    // CHECK:STDERR:        ·                                    ╰────┤ usage here [UnusedButUsedHere]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case unused a: i32 => { return a; }
  }
  return -1;
}
