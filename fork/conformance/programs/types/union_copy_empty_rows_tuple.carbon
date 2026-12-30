// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Unions (un-discriminated) + C++ union mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   19
//   91
//
// Both rows are empty. Copying the active tuple must preserve the integers
// on either side. There is no Cell on which to call the custom copy.

import Core library "io";

class Cell {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(99);
      return {.n = self.n + 1};
    }
  }
}

union Packet {
  var entry: (i32, array(array(Cell, 0), 2), i32);
  var code: i32;
}

fn Run() {
  var source: Packet = {.entry = (13, ((), ()), 19)};
  var saved: Packet = source;
  source.code = 91;
  Core.Print(saved.entry.0);
  Core.Print(saved.entry.2);
  Core.Print(source.code);
}
