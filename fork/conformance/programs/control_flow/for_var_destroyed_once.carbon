// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: loops incl. range-based and C/C++ loop equivalents
// KNOWN-FAIL: OUTPUT-MISMATCH the variable of a `for` with a `var` pattern is destroyed when the loop ends, although the last pass did not initialize it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// A `for` over an empty range never initializes its variable, so no object
// exists and no destructor runs (docs/design/control_flow/loops.md, "Loop
// desugaring": the variable belongs to the pass that has an element). The
// destructor prints a constant, because the memory that it runs on holds
// anything.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.id = self.id}; }
  }
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { Core.Print(-1); }
  }
}

class Empty {
  impl as Core.Iterate where .ElementType = Object and .CursorType = i32 {
    fn NewCursor(unused self) -> i32 { return 0; }
    fn Next(unused self, unused ref cursor: i32) -> Core.Optional(Object) {
      return Core.Optional(Object).None();
    }
  }
}

fn Run() -> i32 {
  let empty: Empty = {};
  Core.Print(1);
  for (var unused object: Object in empty) {}
  Core.Print(2);
  return 0;
}
