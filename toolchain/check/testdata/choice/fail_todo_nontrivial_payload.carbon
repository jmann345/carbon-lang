// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/uint.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/fail_todo_nontrivial_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/fail_todo_nontrivial_payload.carbon

// --- fail_todo_class_payload.carbon
library "[[@TEST_NAME]]";

class Boxy {
  var x: i32;
}

// The payload restriction admits only scalar payload types and tuples and
// structs of them (decision F-070); class-typed payloads are rejected with a
// clean diagnostic.
choice C {
  // CHECK:STDERR:        ╭─┤ fail_todo_class_payload.carbon:[[@LINE+9]]:7
  // CHECK:STDERR: ->     │   Hold(b: Boxy),
  // CHECK:STDERR:        ·       ━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `choice alternative payload that is not trivially copyable and destructible`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Hold(b: Boxy),
  Nothing
}

// The rejected alternative must not vanish from the scope: a later reference
// resolves to an error binding, so no confusing member-not-found diagnostic
// is produced here.
fn F(b: Boxy) -> C {
  return C.Hold(b);
}

// --- struct_payload.carbon
library "[[@TEST_NAME]]";

// A struct of admitted payload types is admitted (decision F-070), and so is a
// tuple of them.
choice D {
  Pair(p: {.a: i32, .b: i32}),
  Point(at: (i32, (bool, u8))),
  Nothing
}
