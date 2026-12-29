// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/exhaustive_return_value_scrutinee.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/exhaustive_return_value_scrutinee.carbon

// A write to the object a value was read from makes a later use of the value
// erroneous (docs/design/values.md, "Value expressions"). So when the
// scrutinee is a value, neither a guard nor a payload comparison can change
// what later arms test, and the unguarded arms' coverage holds.

// --- late_guard.carbon
library "[[@TEST_NAME]]";

choice Opt {
  Some(n: i32),
  None
}

fn F(o: Opt) -> i32 {
  match (o) {
    case .None => { return -1; }
    case .Some(n: i32) if (n < 0) => { return 10; }
    case .Some(n: i32) => { return n; }
  }
}

// --- payload_literal.carbon
library "[[@TEST_NAME]]";

choice Opt {
  Some(n: i32),
  None
}

fn F(o: Opt) -> i32 {
  match (o) {
    case .Some(0) => { return 100; }
    case .Some(n: i32) => { return n; }
    case .None => { return -1; }
  }
}

// --- fail_late_guard_reference.carbon
library "[[@TEST_NAME]]";

choice Opt {
  Some(n: i32),
  None
}

// A reference can observe a write through another alias, even if const, so
// the trailing `return` is still required.
fn F(ref o: const Opt) -> i32 {
  match (o) {
    case .None => { return -1; }
    case .Some(n: i32) if (n < 0) => { return 10; }
    case .Some(n: i32) => { return n; }
  }
// CHECK:STDERR:        ╭─┤ fail_late_guard_reference.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ }
// CHECK:STDERR:        · ┳
// CHECK:STDERR:        · ┗━━┫ error: missing `return` at end of function with declared return type
// CHECK:STDERR:        ·    ┃        [MissingReturnStatement]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
}
