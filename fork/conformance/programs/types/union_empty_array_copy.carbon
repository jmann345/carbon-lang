// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Unions (un-discriminated) + C++ union mapping
// KNOWN-FAIL: COMPILE-FAIL the union field check counts Cell's Copy even though the array has no elements
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17

import Core library "io";

class Cell {
  var n: i32;

  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 1}; }
  }
}

union U {
  var rows: array(Cell, 0);
  var n: i32;
}

fn Run() {
  var source: U = {.n = 17};
  var copy: U = source;
  Core.Print(copy.n);
}
