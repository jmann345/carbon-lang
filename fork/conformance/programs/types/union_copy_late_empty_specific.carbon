// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Unions (un-discriminated) + C++ union mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   41
//   52
//   53
//
// A later copy for Box(i32) affects neither Box(i64) nor a zero count of
// Box(i32). The first live Box(i32) copy below must still select that impl.

import Core library "io";

class Box(T: type) { var value: T; }

union Packet {
  var reserved: array(Box(i32), 0);
  var wide: Box(i64);
  var code: i32;
}

impl Box(i32) as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(self.value);
    return {.value = self.value + 1};
  }
}

fn Run() {
  var source: Packet = {.code = 41};
  var saved: Packet = source;
  Core.Print(saved.code);
  var box: Box(i32) = {.value = 52};
  var copied: Box(i32) = box;
  Core.Print(copied.value);
}
