// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/fail_todo_point_without_copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/fail_todo_point_without_copy.carbon

// --- fail_todo_point.carbon
library "[[@TEST_NAME]]";

class Point {
  var x: i32;
  var y: i32;
}

// The literal in Make initializes the argument. The alternative still
// needs a copy operation to initialize the Point it owns.
choice Shape {
  // CHECK:STDERR:        ╭─┤ fail_todo_point.carbon:[[@LINE+8]]:5
  // CHECK:STDERR: ->     │   At(p: Point),
  // CHECK:STDERR:        ·     ┳━━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·        ┃        `choice alternative payload that cannot be copied`
  // CHECK:STDERR:        ·        ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  At(p: Point),
  Nowhere
}

fn Make() -> Shape { return Shape.At({.x = 1, .y = 3}); }
